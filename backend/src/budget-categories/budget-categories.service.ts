import { excludeOthersPrivateCosts } from "../modules/finance/infrastructure/cost-privacy.repository";
import {
  BadRequestException,
  ConflictException,
  Inject,
  Injectable,
  NotFoundException,
} from "@nestjs/common";
import {
  BudgetCategory,
  BudgetCategoryKind,
  ContributionAction,
  ContributionEntityType,
  ContributionPermission,
  ContributionSection,
  Prisma,
} from "@prisma/client";
import { AuthenticatedUser } from "../modules/identity/public/identity-session.types";
import {
  COLLABORATION_HISTORY_PORT,
  type CollaborationHistoryPort as ContributionHistoryService,
} from "../modules/collaboration/public/collaboration-history.port";
import { buildContributionSnapshot } from "../modules/collaboration/public/contribution-snapshot.builder";
import {
  COLLABORATION_SCOPE_PORT,
  type CollaborationScopePort as ContributorScopeService,
} from "../modules/collaboration/public/collaboration-scope.port";
import { TASKS_PORT, type TasksPort } from "../modules/tasks/public/tasks.port";
import { requiredMoneyAmount } from "../shared-kernel/money/money";
import {
  allocationRoomViolation,
  allocationWithinBudgetViolation,
} from "../modules/finance/domain/budget-allocation-policy";
import { mahrCountsInBudget } from "../modules/finance/domain/mahr-policy";
import { raiseFinanceViolation } from "../modules/finance/internal/finance-violation.http";
import {
  runRetryableTransaction,
  runSerializableTransaction,
} from "../platform/database/serializable-transaction";
import { PrismaService } from "../platform/database/prisma.service";
import {
  countBudgetCategoryCosts,
  createBudgetCategory,
  deleteBudgetCategory,
  findBudgetCategory,
  listBudgetCategories,
  readMahrExpectedCost,
  setBudgetCategorySuggestion,
  sumOtherBudgetCategoryAllocations,
  updateBudgetCategory,
} from "../modules/finance/infrastructure/budget-category.repository";
import { budgetItemSuggestionAnswer } from "../modules/finance/domain/budget-item-suggestion-policy";
import {
  COLLABORATION_PERMISSION_PORT,
  type CollaborationPermissionPort as PermissionService,
  type PlanAccessContext,
  seesWholePlan,
} from "../modules/collaboration/public/collaboration-permission.port";
import { CreateBudgetCategoryDto } from "./dto/create-budget-category.dto";
import { UpdateBudgetCategoryDto } from "./dto/update-budget-category.dto";
import { SetBudgetItemSuggestionDto } from "./dto/set-budget-item-suggestion.dto";

type CategoryWithCount = BudgetCategory & { _count: { weddingCosts: number } };

export interface BudgetCategoryResponse {
  id: string;
  weddingPlanId: string;
  name: string;
  /** MAHR is the groom's mahr item, outside the wedding budget (C1). */
  kind: BudgetCategoryKind;
  allocatedAmount: string | null;
  /** D109: the owner's own estimate of the item. */
  estimatedAmount: string | null;
  costsCount: number;
  /** The owner's answer to the home suggesting it: «ما أحتاجها» or «بعدين». */
  suggestion: "NOT_NEEDED" | "LATER" | null;
  /** Until when «بعدين» keeps it off the home. */
  suggestionUntil: Date | null;
  createdAt: Date;
  updatedAt: Date;
}

@Injectable()
export class BudgetCategoriesService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(COLLABORATION_PERMISSION_PORT)
    private readonly permissions: PermissionService,
    @Inject(COLLABORATION_SCOPE_PORT)
    private readonly contributorScope?: ContributorScopeService,
    @Inject(COLLABORATION_HISTORY_PORT)
    private readonly contributionHistory?: ContributionHistoryService,
    @Inject(TASKS_PORT)
    private readonly tasks?: TasksPort,
  ) {}

  async create(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    dto: CreateBudgetCategoryDto,
  ): Promise<BudgetCategoryResponse> {
    const name = this.requiredText(dto.name, "name");
    const allocation = this.optionalAllocation(dto.allocatedAmount);
    const estimate = this.optionalEstimate(dto.estimatedAmount) ?? null;
    try {
      return await runSerializableTransaction(this.prisma, async (tx) => {
        const context =
          await this.permissions.assertMoneyManageableForUpdateInTransaction(
            tx,
            weddingPlanId,
            currentUser,
          );
        await this.assertAllocationFits(
          tx,
          weddingPlanId,
          context.plan,
          allocation,
        );
        const category = await createBudgetCategory(
          tx, weddingPlanId, name, this.normalizedName(name), allocation, estimate,
        );
        const history = this.historyForContext(context);
        if (history) await history.recordForContextInTransaction(
          tx,
          context,
          {
            section: ContributionSection.MONEY,
            entityType: ContributionEntityType.BUDGET_CATEGORY,
            entityId: category.id,
            action: ContributionAction.CREATED,
            snapshot: buildContributionSnapshot(
              ContributionEntityType.BUDGET_CATEGORY,
              { title: category.name },
            ),
            dedupeKey: `money:budget-category:${category.id}:created`,
            requiredPermission: ContributionPermission.MANAGE_MONEY,
            occurredAt: category.createdAt,
          },
        );
        return this.toResponse(category);
      });
    } catch (error) {
      this.rethrowCategoryError(error);
    }
  }

  async findForPlan(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
  ): Promise<BudgetCategoryResponse[]> {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const access =
          await this.permissions.assertMoneyReadableInTransaction(
            tx,
            weddingPlanId,
            currentUser,
          );
        const [categoryIds, costIds] = seesWholePlan(access)
          ? [null, null]
          : await Promise.all([
              this.requiredContributorScope().qualifyingEntityIdsInTransaction(
                tx,
                weddingPlanId,
                currentUser.id,
                [ContributionEntityType.BUDGET_CATEGORY],
                [ContributionAction.CREATED],
              ),
              this.requiredContributorScope().qualifyingEntityIdsInTransaction(
                tx,
                weddingPlanId,
                currentUser.id,
                [ContributionEntityType.WEDDING_COST],
                [
                  ContributionAction.CREATED,
                  ContributionAction.COMPLETED,
                  ContributionAction.PAYMENT_RECORDED,
                ],
              ),
            ]);
        // V1 checklist 4.10: another account's private costs count nowhere.
        const visibleCostIds = await excludeOthersPrivateCosts(
          tx, weddingPlanId, currentUser.id, costIds,
        );
        const categories = await listBudgetCategories(
          tx, weddingPlanId, categoryIds, visibleCostIds,
        );
        return categories.map((category) => this.toResponse(category));
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  async update(
    currentUser: AuthenticatedUser,
    id: string,
    dto: UpdateBudgetCategoryDto,
  ): Promise<BudgetCategoryResponse> {
    const existing = await this.findCategoryOrThrow(id);
    await this.assertScopedCategory(
      currentUser,
      existing.weddingPlanId,
      id,
    );
    try {
      return await runSerializableTransaction(this.prisma, async (tx) => {
        const context =
          await this.permissions.assertMoneyManageableForUpdateInTransaction(
            tx,
            existing.weddingPlanId,
            currentUser,
          );
        await this.assertScopedCategoryInTransaction(tx, context, id);
        const locked = await findBudgetCategory(tx, id);
        if (!locked || locked.weddingPlanId !== existing.weddingPlanId) {
          throw new NotFoundException("Budget category not found");
        }
        const allocation =
          dto.allocatedAmount === undefined
            ? locked.allocatedAmount
            : this.optionalAllocation(dto.allocatedAmount);
        if (locked.kind === BudgetCategoryKind.MAHR && allocation !== null) {
          // C1: the mahr's amount is its agreement, never a share given to
          // it from the budget; so too when the plan counts it in the budget
          // (D114), which is why the words do not say «خارج الميزانية».
          throw new BadRequestException({
            code: "MAHR_OUTSIDE_BUDGET",
            message: "مبلغ المهر من اتفاقه، فلا يُخصَّص له مبلغ من الميزانية.",
          });
        }
        await this.assertAllocationFits(
          tx,
          locked.weddingPlanId,
          context.plan,
          allocation,
          locked,
        );
        const name =
          dto.name === undefined
            ? locked.name
            : this.requiredText(dto.name, "name");
        const scopedCostIds = seesWholePlan(context)
          ? null
          : await this.requiredContributorScope().qualifyingEntityIdsInTransaction(
              tx,
              locked.weddingPlanId,
              currentUser.id,
              [ContributionEntityType.WEDDING_COST],
              [
                ContributionAction.CREATED,
                ContributionAction.COMPLETED,
                ContributionAction.PAYMENT_RECORDED,
              ],
            );
        const category = await updateBudgetCategory(
          tx, id, name, this.normalizedName(name), allocation,
          await excludeOthersPrivateCosts(
            tx, locked.weddingPlanId, currentUser.id, scopedCostIds,
          ),
          this.optionalEstimate(dto.estimatedAmount),
        );
        const history = this.historyForContext(context);
        if (history) await history.recordForContextInTransaction(
          tx,
          context,
          {
            section: ContributionSection.MONEY,
            entityType: ContributionEntityType.BUDGET_CATEGORY,
            entityId: category.id,
            action: ContributionAction.UPDATED,
            snapshot: buildContributionSnapshot(
              ContributionEntityType.BUDGET_CATEGORY,
              {
                title: category.name,
                amount: category.allocatedAmount,
              },
            ),
            dedupeKey: `money:budget-category:${category.id}:updated:${category.updatedAt.toISOString()}`,
            requiredPermission: ContributionPermission.MANAGE_MONEY,
            occurredAt: category.updatedAt,
          },
        );
        return this.toResponse(category);
      });
    } catch (error) {
      this.rethrowCategoryError(error);
    }
  }

  /**
   * The owner answers the home suggesting this item: «ما أحتاجها» keeps it
   * off this plan's home, «بعدين» for a week; null suggests it again. Only
   * whoever manages the money answers; the item itself does not change.
   */
  async setSuggestion(
    currentUser: AuthenticatedUser,
    id: string,
    dto: SetBudgetItemSuggestionDto,
    now: Date = new Date(),
  ): Promise<BudgetCategoryResponse> {
    const existing = await this.findCategoryOrThrow(id);
    await this.assertScopedCategory(currentUser, existing.weddingPlanId, id);
    const answer = budgetItemSuggestionAnswer(dto.choice ?? null, now);
    try {
      return await runSerializableTransaction(this.prisma, async (tx) => {
        const context =
          await this.permissions.assertMoneyManageableForUpdateInTransaction(
            tx,
            existing.weddingPlanId,
            currentUser,
          );
        await this.assertScopedCategoryInTransaction(tx, context, id);
        const locked = await findBudgetCategory(tx, id);
        if (!locked || locked.weddingPlanId !== existing.weddingPlanId) {
          throw new NotFoundException("Budget category not found");
        }
        const scopedCostIds = seesWholePlan(context)
          ? null
          : await this.requiredContributorScope().qualifyingEntityIdsInTransaction(
              tx,
              locked.weddingPlanId,
              currentUser.id,
              [ContributionEntityType.WEDDING_COST],
              [
                ContributionAction.CREATED,
                ContributionAction.COMPLETED,
                ContributionAction.PAYMENT_RECORDED,
              ],
            );
        const category = await setBudgetCategorySuggestion(
          tx,
          id,
          answer.suggestion,
          answer.suggestionUntil,
          await excludeOthersPrivateCosts(
            tx, locked.weddingPlanId, currentUser.id, scopedCostIds,
          ),
        );
        const history = this.historyForContext(context);
        if (history) await history.recordForContextInTransaction(
          tx,
          context,
          {
            section: ContributionSection.MONEY,
            entityType: ContributionEntityType.BUDGET_CATEGORY,
            entityId: category.id,
            action: ContributionAction.UPDATED,
            snapshot: buildContributionSnapshot(
              ContributionEntityType.BUDGET_CATEGORY,
              {
                title: category.name,
                amount: category.allocatedAmount,
              },
            ),
            dedupeKey: `money:budget-category:${category.id}:suggestion:${category.updatedAt.toISOString()}`,
            requiredPermission: ContributionPermission.MANAGE_MONEY,
            occurredAt: category.updatedAt,
          },
        );
        return this.toResponse(category);
      });
    } catch (error) {
      this.rethrowCategoryError(error);
    }
  }

  async remove(
    currentUser: AuthenticatedUser,
    id: string,
  ): Promise<{ id: string; deleted: true }> {
    const category = await this.findCategoryOrThrow(id);
    await this.assertScopedCategory(
      currentUser,
      category.weddingPlanId,
      id,
    );
    await runSerializableTransaction(this.prisma, async (tx) => {
      const context = await this.permissions.assertMoneyManageableForUpdateInTransaction(
        tx,
        category.weddingPlanId,
        currentUser,
      );
      await this.assertScopedCategoryInTransaction(tx, context, id);
      const locked = await findBudgetCategory(tx, id);
      if (!locked || locked.weddingPlanId !== category.weddingPlanId) {
        throw new NotFoundException("Budget category not found");
      }
      const costsCount = await countBudgetCategoryCosts(tx, id);
      if (costsCount > 0) {
        throw new ConflictException(
          "Move or delete this category costs before deleting the category",
        );
      }
      const history = this.historyForContext(context);
      if (history) await history.recordForContextInTransaction(
        tx,
        context,
        {
          section: ContributionSection.MONEY,
          entityType: ContributionEntityType.BUDGET_CATEGORY,
          entityId: locked.id,
          action: ContributionAction.DELETED,
          snapshot: buildContributionSnapshot(
            ContributionEntityType.BUDGET_CATEGORY,
            { title: locked.name, amount: locked.allocatedAmount },
          ),
          dedupeKey: `money:budget-category:${locked.id}:deleted`,
          requiredPermission: ContributionPermission.MANAGE_MONEY,
        },
      );
      await deleteBudgetCategory(tx, id);
      await this.tasks?.unlinkTasks(tx, category.weddingPlanId, {
        budgetCategoryId: id,
      });
    });
    return { id, deleted: true };
  }

  private async assertAllocationFits(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    plan: {
      estimatedBudget: Prisma.Decimal | null;
      persona: string | null;
      budgetIncludesMahr: boolean;
    },
    allocation: Prisma.Decimal | null,
    existing?: { id: string; allocatedAmount: Prisma.Decimal | null },
  ) {
    const totalBudget = plan.estimatedBudget;
    if (allocation?.gt(0) && totalBudget === null) {
      throw new BadRequestException(
        "Set the general budget before allocating money to categories",
      );
    }
    const others =
      (await sumOtherBudgetCategoryAllocations(tx, weddingPlanId, existing?.id)) ??
      new Prisma.Decimal(0);
    const sum = others.plus(allocation ?? 0);
    // D114: with the mahr inside the budget, the items are not given what
    // it takes; an item that is given no more than it had stays editable.
    if (mahrCountsInBudget(plan.persona, plan.budgetIncludesMahr)) {
      raiseFinanceViolation(
        allocationRoomViolation(
          totalBudget,
          await readMahrExpectedCost(tx, weddingPlanId),
          sum,
          others.plus(existing?.allocatedAmount ?? 0),
        ),
      );
      return;
    }
    raiseFinanceViolation(allocationWithinBudgetViolation(totalBudget, sum));
  }

  private async findCategoryOrThrow(id: string) {
    const category = await findBudgetCategory(this.prisma, id);
    if (!category) throw new NotFoundException("Budget category not found");
    return category;
  }

  private requiredContributorScope(): ContributorScopeService {
    if (!this.contributorScope) {
      throw new Error(
        "ContributorScopeService is required for contributor category access",
      );
    }
    return this.contributorScope;
  }

  private historyForContext(
    context: PlanAccessContext,
  ): ContributionHistoryService | null {
    if (context.isOwner) return null;
    if (!this.contributionHistory) {
      throw new Error(
        "ContributionHistoryService is required for contributor category writes",
      );
    }
    return this.contributionHistory;
  }

  private async assertScopedCategory(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    categoryId: string,
  ): Promise<void> {
    const access = await this.permissions.assertMoneyReadable(
      weddingPlanId,
      currentUser,
    );
    if (seesWholePlan(access)) return;
    const categoryIds =
      await this.requiredContributorScope().qualifyingEntityIds(
        weddingPlanId,
        currentUser.id,
        [ContributionEntityType.BUDGET_CATEGORY],
        [ContributionAction.CREATED],
      );
    if (categoryIds.includes(categoryId)) return;
    throw new NotFoundException("Budget category not found");
  }

  private async assertScopedCategoryInTransaction(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    categoryId: string,
  ): Promise<void> {
    if (seesWholePlan(context) || !context.sharedMember) return;
    const categoryIds =
      await this.requiredContributorScope().qualifyingEntityIdsInTransaction(
        tx,
        context.plan.id,
        context.sharedMember.userId,
        [ContributionEntityType.BUDGET_CATEGORY],
        [ContributionAction.CREATED],
      );
    if (categoryIds.includes(categoryId)) return;
    throw new NotFoundException("Budget category not found");
  }

  private requiredText(value: string, field: string) {
    const trimmed = value.trim().replace(/\s+/gu, " ");
    if (!trimmed) throw new BadRequestException(`${field} must not be empty`);
    return trimmed;
  }

  private normalizedName(value: string) {
    return value.trim().replace(/\s+/gu, " ").toLocaleLowerCase("ar");
  }

  private optionalAllocation(value: string | number | null | undefined) {
    if (
      value === undefined ||
      value === null ||
      (typeof value === "string" && value.trim() === "")
    )
      return null;
    // RA-BE-29: «0» is no allocation, as in the budget replace; stored as a
    // zero one it read the item over budget as soon as it held anything.
    const amount = new Prisma.Decimal(requiredMoneyAmount(value, "allocatedAmount"));
    return amount.isZero() ? null : amount;
  }

  /**
   * D109: undefined keeps the estimate; null or empty clears it; zero is an
   * answer («ما بيكلف شي»), unlike an allocation (RA-BE-29).
   */
  private optionalEstimate(value: string | number | null | undefined) {
    if (value === undefined) return undefined;
    if (value === null || (typeof value === "string" && value.trim() === "")) {
      return null;
    }
    return new Prisma.Decimal(requiredMoneyAmount(value, "estimatedAmount"));
  }

  private toResponse(category: CategoryWithCount): BudgetCategoryResponse {
    return {
      id: category.id,
      weddingPlanId: category.weddingPlanId,
      name: category.name,
      kind: category.kind,
      allocatedAmount: category.allocatedAmount?.toString() ?? null,
      estimatedAmount: category.estimatedAmount?.toString() ?? null,
      costsCount: category._count.weddingCosts,
      suggestion: category.suggestion,
      suggestionUntil: category.suggestionUntil,
      createdAt: category.createdAt,
      updatedAt: category.updatedAt,
    };
  }

  private rethrowCategoryError(error: unknown): never {
    if (
      error instanceof BadRequestException ||
      error instanceof ConflictException ||
      error instanceof NotFoundException
    ) {
      throw error;
    }
    if (error instanceof Prisma.PrismaClientKnownRequestError) {
      if (error.code === "P2002") {
        throw new ConflictException("A category with this name already exists");
      }
      if (error.code === "P2003") {
        throw new ConflictException("This category is still in use");
      }
    }
    throw error;
  }
}
