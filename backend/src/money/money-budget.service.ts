import {
  BadRequestException,
  ConflictException,
  Inject,
  Injectable,
  NotFoundException,
} from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { AuthenticatedUser } from "../modules/identity/public/identity-session.types";
import { TASKS_PORT, type TasksPort } from "../modules/tasks/public/tasks.port";
import { requiredMoneyAmount } from "../shared-kernel/money/money";
import {
  allocationRoomViolation,
  budgetAllocationViolation,
} from "../modules/finance/domain/budget-allocation-policy";
import {
  budgetIncludesMahrViolation,
  mahrCountsInBudget,
} from "../modules/finance/domain/mahr-policy";
import {
  BUDGET_CHANGED_ELSEWHERE,
  budgetVersionOf,
} from "../modules/finance/public/budget-version";
import { financeConflict, raiseFinanceViolation } from "../modules/finance/internal/finance-violation.http";
import { runSerializableTransaction } from "../platform/database/serializable-transaction";
import { PrismaService } from "../platform/database/prisma.service";
import {
  COLLABORATION_PERMISSION_PORT,
  type CollaborationPermissionPort as PermissionService,
} from "../modules/collaboration/public/collaboration-permission.port";
import {
  PLANNING_BUDGET_WRITE_PORT,
  type PlanningBudgetWritePort,
} from "../modules/planning/public/planning-budget-write.port";
import {
  PLAN_READ_PORT,
  type PlanReadPort,
} from "../modules/planning/public/plan-read.port";
import {
  CATALOG_READ_PORT,
  type CatalogReadPort,
} from "../modules/catalog/public/catalog-read.port";
import {
  MoneyBudgetCategoryDto,
  ReplaceMoneyBudgetDto,
} from "./dto/replace-money-budget.dto";
import { RecordMahrDto } from "./dto/record-mahr.dto";
import { parseMahrAgreement } from "../modules/finance/public/mahr-agreement";
import {
  type MahrRecording,
  mahrKeptItemAgreements,
  recordPlanMahrInTransaction,
} from "../modules/finance/infrastructure/mahr.repository";
import {
  buildMoneySummaryInTransaction,
  MoneySummaryResult,
} from "./money-summary.service";
import {
  isPlanCurrencyLocked,
  createReplacementBudgetCategory,
  deleteOmittedBudgetCategories,
  findBudgetCategoriesForReplacement,
  listReplacedBudgetCategories,
  readMahrExpectedCost,
  replaceBudgetCategoryValues,
  temporarilyRekeyBudgetCategory,
} from '../modules/finance/infrastructure/budget-category.repository';

export interface MoneyBudgetCategoryResult {
  id: string;
  weddingPlanId: string;
  name: string;
  allocatedAmount: string | null;
  /** D109. */
  estimatedAmount: string | null;
  costsCount: number;
  createdAt: Date;
  updatedAt: Date;
}

export interface MoneyBudgetReplaceResult {
  summary: MoneySummaryResult;
  categories: MoneyBudgetCategoryResult[];
  idMap: Record<string, string>;
}

@Injectable()
export class MoneyBudgetService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(COLLABORATION_PERMISSION_PORT)
    private readonly permissions: PermissionService,
    @Inject(PLANNING_BUDGET_WRITE_PORT)
    private readonly planningBudgetWriter: PlanningBudgetWritePort,
    @Inject(PLAN_READ_PORT)
    private readonly plans: PlanReadPort,
    @Inject(CATALOG_READ_PORT)
    private readonly catalog: CatalogReadPort,
    @Inject(TASKS_PORT)
    private readonly tasks?: TasksPort,
  ) {}

  async replace(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    dto: ReplaceMoneyBudgetDto,
  ): Promise<MoneyBudgetReplaceResult> {
    const totalBudget = this.totalBudget(dto.totalBudget);
    const currency = this.currency(dto.currency);
    const categories = dto.categories.map((item) => this.category(item));
    this.assertUniqueCategories(categories);
    const allocated = categories.reduce(
      (sum, item) => sum.plus(item.allocatedAmount ?? 0),
      new Prisma.Decimal(0),
    );
    raiseFinanceViolation(budgetAllocationViolation(totalBudget, allocated));

    try {
      return await runSerializableTransaction(this.prisma, async (tx) => {
        const context =
          await this.permissions.assertMoneyManageableForUpdateInTransaction(
            tx,
            weddingPlanId,
            currentUser,
          );
        if (!context.isOwner) {
          throw new NotFoundException("Wedding plan not found");
        }
        if (
          currency !== context.plan.currency.toUpperCase() &&
          (await isPlanCurrencyLocked(tx, weddingPlanId))
        ) {
          throw financeConflict("Currency cannot be changed after the first cost is created");
        }

        const existing = await findBudgetCategoriesForReplacement(tx, weddingPlanId);
        // D112 (Q-4): a save made from an older read of the budget is
        // refused before anything is written. The plan row is locked by the
        // permission check above, so the budget read here is the one this
        // save would replace.
        if (
          dto.expectedBudgetVersion &&
          dto.expectedBudgetVersion !==
            budgetVersionOf({
              totalBudget: context.plan.estimatedBudget?.toString() ?? null,
              currency: context.plan.currency,
              budgetIncludesMahr: context.plan.budgetIncludesMahr,
              categories: existing.map((item) => ({
                id: item.id,
                name: item.name,
                allocatedAmount: item.allocatedAmount?.toString() ?? null,
                estimatedAmount: item.estimatedAmount?.toString() ?? null,
              })),
            })
        ) {
          throw new ConflictException({
            statusCode: 409,
            code: BUDGET_CHANGED_ELSEWHERE,
            message: "تغيّرت الميزانية من جهاز آخر. بعد تحديث الشاشة يمكن التعديل من جديد.",
          });
        }
        // D114: the mahr inside the budget is the groom's choice only, and
        // the items are not given what it takes of the budget. An omitted
        // choice keeps the saved one.
        raiseFinanceViolation(
          budgetIncludesMahrViolation(context.plan.persona, dto.budgetIncludesMahr),
        );
        if (
          mahrCountsInBudget(
            context.plan.persona,
            dto.budgetIncludesMahr ?? context.plan.budgetIncludesMahr,
          )
        ) {
          raiseFinanceViolation(
            allocationRoomViolation(
              totalBudget,
              await readMahrExpectedCost(tx, weddingPlanId),
              allocated,
              existing.reduce(
                (sum, item) => sum.plus(item.allocatedAmount ?? 0),
                new Prisma.Decimal(0),
              ),
            ),
          );
        }
        const existingById = new Map(existing.map((item) => [item.id, item]));
        const submittedIds = new Set(
          categories.flatMap((item) => (item.id ? [item.id] : [])),
        );
        for (const item of categories) {
          if (item.id && !existingById.has(item.id)) {
            throw new BadRequestException(
              "Every category id must belong to this wedding plan",
            );
          }
        }
        const idMap: Record<string, string> = {};
        const omitted = existing.filter((item) => !submittedIds.has(item.id));
        const usedOmitted = omitted.find(
          (item) => item._count.weddingCosts > 0,
        );
        if (usedOmitted) {
          throw financeConflict(`Category "${usedOmitted.name}" has costs and cannot be omitted`);
        }
        if (omitted.length > 0) {
          await deleteOmittedBudgetCategories(tx, omitted.map((item) => item.id));
          // RA-BE-28: as deleting one item does (budget-categories.service),
          // its tasks no longer wait on an item that is gone.
          for (const item of omitted) {
            await this.tasks?.unlinkTasks(tx, weddingPlanId, {
              budgetCategoryId: item.id,
            });
          }
        }

        // Temporary unique keys allow atomic name swaps such as Hall <-> Dress.
        const existingSubmitted = categories.filter(
          (item): item is typeof item & { id: string } => Boolean(item.id),
        );
        for (const item of existingSubmitted) {
          await temporarilyRekeyBudgetCategory(tx, item.id);
        }
        for (const item of existingSubmitted) {
          await replaceBudgetCategoryValues(
            tx,
            item.id,
            item.name,
            item.normalizedName,
            item.allocatedAmount,
            item.estimatedAmount,
          );
        }
        for (const item of categories.filter((category) => !category.id)) {
          const created = await createReplacementBudgetCategory(
            tx,
            weddingPlanId,
            item.name,
            item.normalizedName,
            item.allocatedAmount,
            item.estimatedAmount ?? null,
          );
          idMap[item.clientId!] = created.id;
        }
        await this.planningBudgetWriter.updateBudgetInTransaction(tx, {
          weddingPlanId,
          estimatedBudget: totalBudget,
          currency,
          budgetIncludesMahr: dto.budgetIncludesMahr,
        });
        const savedCategories = await listReplacedBudgetCategories(
          tx,
          weddingPlanId,
          currentUser.id,
        );
        const summary = await buildMoneySummaryInTransaction(
          tx,
          this.permissions,
          this.plans,
          this.catalog,
          context,
        );
        return {
          summary,
          categories: savedCategories.map((category) => ({
            id: category.id,
            weddingPlanId: category.weddingPlanId,
            name: category.name,
            allocatedAmount: category.allocatedAmount?.toString() ?? null,
            estimatedAmount: category.estimatedAmount?.toString() ?? null,
            costsCount: category._count.weddingCosts,
            createdAt: category.createdAt,
            updatedAt: category.updatedAt,
          })),
          idMap,
        };
      });
    } catch (error) {
      if (
        error instanceof BadRequestException ||
        error instanceof ConflictException ||
        error instanceof NotFoundException
      ) {
        throw error;
      }
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === "P2002") {
          throw financeConflict("Category names must be unique in the plan");
        }
        if (error.code === "P2003") {
          throw financeConflict("A category still has dependent records");
        }
      }
      throw error;
    }
  }

  /**
   * a06 after the plan exists (b01's mahr step): the owner records the mahr
   * once; later changes go through the item and its payments (the groom) or
   * the funding sources (the bride). Returns the money summary with it.
   */
  async recordMahr(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    dto: RecordMahrDto,
  ): Promise<MoneySummaryResult> {
    const agreement = parseMahrAgreement(dto);
    let recording: MahrRecording = "RECORDED";
    const summary = await runSerializableTransaction(this.prisma, async (tx) => {
      const context =
        await this.permissions.assertMoneyManageableForUpdateInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
      if (!context.isOwner) {
        throw new NotFoundException("Wedding plan not found");
      }
      recording = await recordPlanMahrInTransaction(
        tx,
        weddingPlanId,
        context.plan.persona,
        agreement,
        new Date(),
      );
      return buildMoneySummaryInTransaction(
        tx,
        this.permissions,
        this.plans,
        this.catalog,
        context,
      );
    });
    // D112 (Q-27): the item named «المهر» and its agreements became the
    // mahr, and that is kept; the amounts typed were not recorded, and the
    // person is told instead of being sent on as if they were.
    if ((recording as MahrRecording) === "KEPT_ITEM_AGREEMENTS") {
      throw mahrKeptItemAgreements();
    }
    return summary;
  }

  private totalBudget(value: string | number | null | undefined) {
    if (
      value === null ||
      value === undefined ||
      (typeof value === "string" && value.trim() === "")
    )
      return null;
    const amount = new Prisma.Decimal(
      requiredMoneyAmount(value, "totalBudget"),
    );
    if (!amount.gt(0)) {
      throw new BadRequestException(
        "totalBudget must be greater than zero when set",
      );
    }
    return amount;
  }

  private currency(value: string) {
    const currency = value.trim().toUpperCase();
    if (!/^[A-Z]{3}$/.test(currency)) {
      throw new BadRequestException("currency must be a three-letter ISO code");
    }
    return currency;
  }

  private category(item: MoneyBudgetCategoryDto) {
    const name = item.name.trim().replace(/\s+/gu, " ");
    if (!name) throw new BadRequestException("Category name must not be empty");
    const rawAllocation = item.allocatedAmount;
    const parsed =
      rawAllocation === null ||
      rawAllocation === undefined ||
      (typeof rawAllocation === "string" && rawAllocation.trim() === "")
        ? null
        : new Prisma.Decimal(
            requiredMoneyAmount(rawAllocation, "allocatedAmount"),
          );
    return {
      id: item.id?.trim() || null,
      clientId: item.clientId?.trim() || null,
      name,
      normalizedName: name.toLocaleLowerCase("ar"),
      allocatedAmount: parsed?.isZero() ? null : parsed,
      // D109: a phone that does not send it keeps what is saved.
      estimatedAmount:
        item.estimatedAmount === undefined
          ? undefined
          : item.estimatedAmount === null ||
              (typeof item.estimatedAmount === "string" &&
                item.estimatedAmount.trim() === "")
            ? null
            : new Prisma.Decimal(
                requiredMoneyAmount(item.estimatedAmount, "estimatedAmount"),
              ),
    };
  }

  private assertUniqueCategories(
    categories: Array<{
      id: string | null;
      clientId: string | null;
      normalizedName: string;
    }>,
  ) {
    for (const item of categories) {
      if (Boolean(item.id) === Boolean(item.clientId)) {
        throw new BadRequestException(
          "Every category must have either id or clientId, but not both",
        );
      }
    }
    const ids = categories.flatMap((item) => (item.id ? [item.id] : []));
    if (new Set(ids).size !== ids.length) {
      throw new BadRequestException("Category ids must not be repeated");
    }
    const clientIds = categories.flatMap((item) =>
      item.clientId ? [item.clientId] : [],
    );
    if (new Set(clientIds).size !== clientIds.length) {
      throw new BadRequestException("Category clientIds must not be repeated");
    }
    const names = categories.map((item) => item.normalizedName);
    if (new Set(names).size !== names.length) {
      throw new BadRequestException(
        "Category names must be unique in the plan",
      );
    }
  }
}
