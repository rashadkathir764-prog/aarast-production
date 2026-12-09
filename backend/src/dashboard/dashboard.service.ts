import { Inject, Injectable } from "@nestjs/common";
import { Prisma, SharedMemberRole } from "@prisma/client";
import { AuthenticatedUser } from "../modules/identity/public/identity-session.types";
import {
  COLLABORATION_HISTORY_PORT,
  type CollaborationHistoryPort as ContributionHistoryService,
} from "../modules/collaboration/public/collaboration-history.port";
import type { ContributionHistorySummaryResponse } from "../modules/collaboration/public/collaboration-history.port";
import {
  COLLABORATION_SCOPE_PORT,
  type CollaborationScopePort as ContributorScopeService,
} from "../modules/collaboration/public/collaboration-scope.port";
import { runRetryableTransaction } from "../platform/database/serializable-transaction";
import {
  endOfRiyadhDay,
  paymentDueSoonEnd,
  startOfRiyadhDay,
} from "../shared-kernel/time/business-day";
import {
  NOTIFICATIONS_PORT,
  type NotificationsPort,
} from "../modules/notifications/public/notifications.port";
import { PrismaService } from "../platform/database/prisma.service";
import { InsightsReadPorts } from "./insights-read-ports";
import type { DashboardSummaryWithSetupResponse } from "./dashboard-setup.contracts";
import { planEssentials } from "./plan-essentials";
import { VENUE_PROVIDER_CATEGORY_SLUG } from "../modules/catalog/public/catalog-read.port";
import {
  COLLABORATION_PERMISSION_PORT,
  type CollaborationPermissionPort as PermissionService,
  PlanAccessContext,
  planWriteRights,
  readerAddressForm,
  seesWholePlan,
} from "../modules/collaboration/public/collaboration-permission.port";
import { weddingLocationResponse } from "../modules/planning/public/wedding-location";
import { DashboardPermissionSummary } from "./dashboard.contracts";
import {
  dashboardQuoteIds,
  dashboardTaskReadScope,
  resolveDashboardContributorDataScope,
} from "./dashboard-contributor-scope";
import { loadPlanReadView, type PlanReadViewResponse } from "./plan-read-view";
import { readPlanBookedServices } from "../modules/marketplace/public/plan-booked-services";
import { buildImportantItems } from "./dashboard-next-steps";
import {
  lateTaskWindowStart,
  NEXT_STEP_LIMIT,
  UNCONFIRMED_BOOKING_WINDOW_DAYS,
} from "./dashboard-priority";
import {
  buildFinancialWarnings,
  compareDates,
  daysRemaining,
  moneyOrNull,
  nextProviderAction,
  progressPercentage,
  resolveBudgetDecimal,
  toPaymentScheduleDueMoneyItem,
  toNotificationPreview,
  toProviderPreviewResponse,
} from "./dashboard-summary.presenter";

export type {
  DashboardImportantItemResponse,
  DashboardImportantItemType,
  DashboardNotificationPreviewResponse,
  DashboardPermissionSummary,
  DashboardProviderPreviewResponse,
  WeddingPlanDashboardSummaryResponse,
} from "./dashboard.contracts";

@Injectable()
export class DashboardService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(COLLABORATION_PERMISSION_PORT)
    private readonly permissions: PermissionService,
    @Inject(NOTIFICATIONS_PORT)
    private readonly notifications: NotificationsPort,
    private readonly owners: InsightsReadPorts,
    @Inject(COLLABORATION_SCOPE_PORT)
    private readonly contributorScope?: ContributorScopeService,
    @Inject(COLLABORATION_HISTORY_PORT)
    private readonly contributionHistory?: ContributionHistoryService,
  ) {}

  /**
   * D52: what every member of the plan reads, whatever their role: the
   * tasks, the guests by name and reply, and the bookings, without money or
   * phones. Membership is proved on the same snapshot as the read.
   */
  async getPlanReadView(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
  ): Promise<PlanReadViewResponse> {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const context = await this.permissions.assertPlanReadableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        return loadPlanReadView(tx, this.owners, context, currentUser.id);
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  async getWeddingPlanDashboardSummary(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
  ): Promise<DashboardSummaryWithSetupResponse> {
    const { summary, readsContributions } = await runRetryableTransaction(
      this.prisma,
      (tx) =>
        this.getWeddingPlanDashboardSummaryInTransaction(
          tx,
          currentUser,
          weddingPlanId,
        ),
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
    // A member's own contributions are read after the summary's transaction
    // has given its connection back: read inside it, every member's home held
    // one connection and waited for a second (the history opens its own
    // transaction), so as many members as the pool has connections opening
    // the app at once waited on each other until the pool timed out.
    if (!readsContributions) return summary;
    return {
      ...summary,
      contributionHistory: await this.requiredContributionHistory().summary(
        currentUser,
        weddingPlanId,
      ),
    };
  }

  private async getWeddingPlanDashboardSummaryInTransaction(
    tx: Prisma.TransactionClient,
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
  ): Promise<{
    summary: DashboardSummaryWithSetupResponse;
    readsContributions: boolean;
  }> {
    const context = await this.permissions.assertPlanReadableInTransaction(
      tx,
      weddingPlanId,
      currentUser,
    );
    const now = new Date();
    const today = startOfRiyadhDay(now);
    const endOfToday = endOfRiyadhDay(today);
    const dueSoonEnd = paymentDueSoonEnd(today);
    const canViewMoney = this.permissions.canViewMoney(context);
    const writeRights = planWriteRights(context, this.permissions);
    const daysToWedding = daysRemaining(context.plan.weddingDate, today);
    const contributorIds = seesWholePlan(context)
      ? null
      : await resolveDashboardContributorDataScope({
          tx,
          context,
          weddingPlanId,
          actorUserId: currentUser.id,
          canViewMoney,
          contributorScope: this.requiredContributorScope(),
        });
    // Every figure below is its owner's read on this repeatable-read
    // transaction, narrowed to the contributor's own work where the reader
    // is a contributor (collaboration's history qualified the ids).
    const taskScope = dashboardTaskReadScope(contributorIds, currentUser.id);
    const quoteIds = dashboardQuoteIds(contributorIds);
    // V1 checklist 4.10: another account's private costs count nowhere.
    const costIds = canViewMoney
      ? await this.owners.finance.excludeOthersPrivateCosts(
          tx,
          weddingPlanId,
          currentUser.id,
          contributorIds ? contributorIds.costIds : null,
        )
      : null;

    const [
      money,
      paymentSchedules,
      taskDashboard,
      guestCounters,
      providerCount,
      planProviderLinkRows,
      quoteCounters,
      participantMembersCount,
      pendingInvites,
      notificationDashboard,
    ] = await Promise.all([
      // D59: finance's one money read; the home adds nothing up itself.
      canViewMoney
        ? this.owners.finance.readMoneyPicture(tx, {
            weddingPlanId,
            persona: context.plan.persona,
            totalBudget: seesWholePlan(context)
              ? resolveBudgetDecimal(context.plan)
              : null,
            // D114: the groom's mahr inside his budget, when he chose so.
            budgetIncludesMahr: context.plan.budgetIncludesMahr,
            // D174-1: the money's horizons turn on the wedding day.
            weddingDate: context.plan.weddingDate,
            scope: contributorIds
              ? { costIds: contributorIds.costIds, categoryIds: [] }
              : null,
            readerUserId: currentUser.id,
            // The bride's mahr is her funding (C1): read for the owner, who
            // alone records the mahr, so the home knows whether to ask for it.
            fundingVisible: context.isOwner,
          })
        : Promise.resolve(null),
      canViewMoney
        ? this.owners.finance.listPendingPaymentSchedules(
            tx,
            weddingPlanId,
            costIds,
          )
        : Promise.resolve([]),
      this.owners.tasks.getPlanTaskDashboard(tx, {
        weddingPlanId,
        scope: taskScope,
        today,
        endOfToday,
        lateFrom: lateTaskWindowStart(today),
      }),
      this.owners.guests.getPlanGuestCounters(
        tx,
        weddingPlanId,
        contributorIds ? contributorIds.guestIds : null,
      ),
      this.owners.providers.countActivePlanProviderLinks(
        tx,
        weddingPlanId,
        quoteIds,
      ),
      this.owners.providers.listActivePlanProviderLinks(
        tx,
        weddingPlanId,
        quoteIds,
        3,
      ),
      this.owners.quotes.getPlanQuoteCounters(tx, weddingPlanId, quoteIds),
      this.permissions.countPlanMembers(
        tx,
        weddingPlanId,
        contributorIds
          ? { userId: currentUser.id, memberIds: contributorIds.memberIds }
          : null,
      ),
      this.permissions.countLivePlanInvites(
        tx,
        weddingPlanId,
        new Date(),
        contributorIds ? contributorIds.inviteIds : null,
      ),
      this.notifications.getPlanNotificationDashboard(
        tx,
        currentUser.id,
        weddingPlanId,
      ),
    ]);
    const {
      actionableTasks,
      upcomingTask,
      nextTask,
      totalTasks,
      completedTasks,
      openTasks,
      overdueTasks,
      todayTasks,
    } = taskDashboard;
    const {
      total: guestCount,
      confirmed: confirmedGuests,
      pending: pendingGuests,
      awaitingReply: awaitingReplyGuests,
      declined: declinedGuests,
      incomplete: incompleteGuestsCount,
    } = guestCounters;
    const {
      total: quoteRequestsCount,
      pending: pendingQuoteRequests,
      received: receivedQuotes,
      accepted: acceptedQuoteRequests,
      closed: rejectedClosedQuoteRequests,
    } = quoteCounters;
    const {
      unreadCount: unreadNotificationsCount,
      highPriorityCount: highPriorityNotificationsCount,
      latest: latestNotifications,
      latestImportant: latestImportantNotification,
    } = notificationDashboard;
    // The provider's primary category is catalog's row.
    const categories = new Map(
      (
        await this.owners.catalog.getCategories(tx, [
          ...new Set(
            planProviderLinkRows.flatMap((link) =>
              link.provider.primaryCategoryId
                ? [link.provider.primaryCategoryId]
                : [],
            ),
          ),
        ])
      ).map((category) => [category.id, category]),
    );
    const planProviderLinks = planProviderLinkRows.map((link) => ({
      ...link,
      provider: {
        ...link.provider,
        primaryCategory: link.provider.primaryCategoryId
          ? (categories.get(link.provider.primaryCategoryId) ?? null)
          : null,
      },
    }));

    // C24: a venue is secured by a confirmed booking with a venue provider,
    // or by a recorded agreement (a cost in a venue budget category). Each
    // owner answers for its own rows; catalog names the venue category.
    const [venueCost, bookedCategoryIds, unconfirmedBookings, providersToRate] =
      await Promise.all([
        canViewMoney
          ? this.owners.finance.hasVenueCost(tx, weddingPlanId, costIds)
          : Promise.resolve(false),
        this.owners.quotes.listConfirmedBookingCategoryIds(
          tx,
          weddingPlanId,
          quoteIds,
        ),
        // REFINEMENT_SPEC 2.1 (2): a booking still unconfirmed matters only
        // in the wedding's last week, and only to whoever follows it up.
        writeRights.canManageProviders &&
        daysToWedding !== null &&
        daysToWedding >= 0 &&
        daysToWedding <= UNCONFIRMED_BOOKING_WINDOW_DAYS
          ? this.owners.providers.listPlanUnconfirmedBookings(
              tx,
              weddingPlanId,
              quoteIds,
              now,
              NEXT_STEP_LIMIT,
            )
          : Promise.resolve([]),
        // After the wedding: «قيّم المزوّدين» only while the reader has a
        // provider he may rate and has not rated.
        daysToWedding !== null && daysToWedding < 0
          ? this.owners.providers.countPlanProvidersToRate(
              tx,
              weddingPlanId,
              currentUser.id,
              now,
            )
          : Promise.resolve(0),
      ]);
    // D60: «محجوز», the one definition the providers board reads too. No
    // amount is read; another account's private costs count nowhere.
    // REFINEMENT_SPEC 2.4: a reader who may not see the money sees no
    // agreement either, so his «محجوز» is read from the confirmed bookings
    // alone (`costIds: []`): no item an outside agreement booked, and no
    // money item a booking's cost was filed under.
    const bookedServices = await readPlanBookedServices(
      tx,
      this.owners,
      weddingPlanId,
      {
        quoteRequestIds: quoteIds,
        costIds: canViewMoney ? costIds : [],
      },
    );
    const venueBooked =
      bookedCategoryIds.length > 0 &&
      (await this.owners.catalog.getCategories(tx, bookedCategoryIds)).some(
        (category) => category.slug === VENUE_PROVIDER_CATEGORY_SLUG,
      );

    const dueSoonSchedules = paymentSchedules.filter(
      (schedule) => schedule.dueDate >= today && schedule.dueDate <= dueSoonEnd,
    );
    const overdueSchedules = paymentSchedules.filter(
      (schedule) => schedule.dueDate < today,
    );
    const actionableSchedules = paymentSchedules
      .filter((schedule) => schedule.dueDate <= dueSoonEnd)
      .map(toPaymentScheduleDueMoneyItem)
      .sort((a, b) => compareDates(a.dueDate, b.dueDate));
    const nextPaymentSchedule = paymentSchedules[0]
      ? toPaymentScheduleDueMoneyItem(paymentSchedules[0])
      : null;
    // A contributor's picture holds their own costs, never the plan's items.
    const planItems = money && seesWholePlan(context) ? money.categories : null;
    // D205 (NEW-981): a service is a money item that takes a provider; the
    // home says how many of them are booked, «4 من 7», as the board does.
    const providerItemIds = planItems
      ? new Set(
          await this.owners.finance.listProviderItemIds(
            tx,
            weddingPlanId,
            context.plan.persona,
          ),
        )
      : null;
    const providerItems = providerItemIds
      ? {
          total: providerItemIds.size,
          booked: bookedServices.budgetCategoryIds.filter((id) =>
            providerItemIds.has(id),
          ).length,
        }
      : null;
    const effectiveDuePaymentSchedulesCount = canViewMoney
      ? actionableSchedules.length
      : null;

    // Exact decimal sums: the dashboard must agree with Finance to the cent.
    const budgetTotalNumber =
      canViewMoney && seesWholePlan(context)
        ? resolveBudgetDecimal(context.plan)
        : null;
    const decimalOrNull = (value: string | null | undefined) =>
      value === null || value === undefined ? null : new Prisma.Decimal(value);
    // Every agreement (the mahr's included) and what was paid of it; D59:
    // what the owner's own money paid and what others paid for him.
    const confirmedCostNumber = decimalOrNull(money?.costs.total);
    const paidNumber = decimalOrNull(money?.costs.paid);
    const paidByOwnerNumber = decimalOrNull(money?.costs.paidByOwner);
    const paidByOthersNumber = decimalOrNull(money?.costs.paidByOthers);
    const outstandingNumber = decimalOrNull(money?.costs.outstanding);
    // C1: the budget is the wedding's; the groom's mahr item is outside it,
    // unless he counts it inside (D114: finance's figures then hold it).
    const remainingBudgetNumber = decimalOrNull(money?.budget.remaining);
    // D105: «over the budget» is by the expected cost (agreements and the
    // estimates they have not settled), as in the money tab. D170 (MODEL
    // R4, B11): against the prep budget, the mahr never in it; unknown
    // (null) while the mahr counts inside and is not agreed yet. The
    // deprecated `budgetLeft` is read no more.
    const expectedBudgetLeftNumber = decimalOrNull(money?.expected.prepLeft);
    const location = weddingLocationResponse(
      context.plan.location,
      context.plan.city,
    );
    const nextProviderActionValue = nextProviderAction(
      pendingQuoteRequests,
      receivedQuotes,
      providerCount,
    );
    const financialWarnings = buildFinancialWarnings({
      remainingBudget: expectedBudgetLeftNumber,
      overdueCount: canViewMoney ? overdueSchedules.length : null,
      dueSoonCount: canViewMoney ? dueSoonSchedules.length : null,
    });
    const essentials = planItems
      ? planEssentials({
          persona: context.plan.persona,
          categories: planItems,
          bookedCategoryIds: bookedServices.budgetCategoryIds,
          venueSecured: venueCost || venueBooked,
        })
      : null;
    const missing =
      essentials?.find(
        (item) =>
          item.status === "MISSING" &&
          !item.hidden &&
          item.budgetCategoryId !== null,
      ) ?? null;
    // REFINEMENT_SPEC 2.1: the order of the home's next steps is decided
    // there alone, from the facts read here.
    const importantItems = buildImportantItems({
      weddingPlanId,
      weddingDate: context.plan.weddingDate,
      tasks: actionableTasks,
      // Rashad 2026-11-17: with nothing late or due, the next step is the
      // nearest task to come, then the first essential still open.
      nextTask: upcomingTask,
      // Review 2026-11-18: named by the plan's own item, not a fixed word
      // («فستان» in a helper's plan was called «البدلة والكسوة»).
      missingEssential: missing
        ? {
            ...missing,
            name:
              planItems?.find(
                (category) => category.categoryId === missing.budgetCategoryId,
              )?.name ?? null,
          }
        : null,
      // Every pending date the reader may see: after the wedding the
      // nearest one to come is a step, whatever its day.
      paymentSchedules: paymentSchedules.map(toPaymentScheduleDueMoneyItem),
      unconfirmedBookings,
      today,
      receivedQuotes,
      hasLocation: location !== null,
      // A contributor must not learn whether the owner configured a plan-wide
      // budget, nor receive a misleading SET_BUDGET action for a value they
      // are not allowed to inspect.
      hasBudget:
        !seesWholePlan(context) ||
        (budgetTotalNumber !== null && budgetTotalNumber.greaterThan(0)),
      guestCount,
      quoteRequestsCount,
      acceptedProviders: providerCount,
      providersToRate,
      // D112 (Q-21): an archived plan is asked for no next step that
      // changes it.
      canManagePlan: writeRights.canManagePlan,
      canManageMoney: writeRights.canManageMoney,
      canManageGuests: writeRights.canManageGuests,
      canManageProviders: writeRights.canManageProviders,
      form: readerAddressForm(currentUser, context),
      planPersona: context.plan.persona,
      // J1-04: the mahr step is the owner's (only he records it); the first
      // agreement is asked of a reader who sees the plan's whole money.
      mahrRecorded: money && context.isOwner ? money.mahr !== null : null,
      weddingCostsCount:
        money && seesWholePlan(context) ? money.budget.count : null,
      // D114: the mahr step says where the mahr is counted.
      mahrInsideBudget: money?.budget.includesMahr === true,
      // After the wedding: the owner's dues with no day (finance's undated
      // bucket, his part), for a reader who sees the plan's whole money.
      undatedOwnerDebt:
        money && seesWholePlan(context)
          ? money.duesByMonth.undated.ownerAmount
          : null,
      // The funding is the owner's alone (null for anyone else).
      loan: money?.funding
        ? {
            outstanding: money.funding.loanOutstanding,
            fundingSourceId:
              money.funding.nextLoanRepayment?.fundingSourceId ?? null,
            nextDueDate: money.funding.nextLoanRepayment?.dueDate ?? null,
          }
        : null,
    });
    const currentUserRole = this.currentUserRole(context);
    const notificationPreviews = latestNotifications.map((notification) =>
      toNotificationPreview(notification),
    );
    // Filled after the transaction, for a member (see the caller).
    const contributionHistory: ContributionHistorySummaryResponse | null = null;

    const summary: DashboardSummaryWithSetupResponse = {
      dataScope: "ACCOUNT_BACKED",
      accountBacked: true,
      planId: context.plan.id,
      membershipId: context.sharedMember?.id ?? null,
      membershipAuthorityVersion:
        context.sharedMember?.authorityVersion ?? null,
      title: context.plan.title,
      currency: context.plan.currency,
      weddingDate: context.plan.weddingDate,
      city: context.plan.city,
      location,
      status: context.plan.status,
      daysRemaining: daysToWedding,
      progressPercentage: progressPercentage(totalTasks, completedTasks),
      budgetTotal: moneyOrNull(budgetTotalNumber),
      confirmedCostTotal: moneyOrNull(confirmedCostNumber),
      paidTotal: moneyOrNull(paidNumber),
      outstandingTotal: moneyOrNull(outstandingNumber),
      remainingBudget: moneyOrNull(remainingBudgetNumber),
      duePaymentSchedulesCount: effectiveDuePaymentSchedulesCount,
      totalTasks,
      completedTasks,
      overdueTasks,
      todayTasks,
      guestCount,
      confirmedGuests,
      pendingGuests,
      awaitingReplyGuests,
      declinedGuests,
      incompleteGuestsCount,
      providerCount,
      quoteRequestsCount,
      pendingQuoteRequests,
      receivedQuotes,
      acceptedProviders: providerCount,
      acceptedProvidersCount: providerCount,
      quoteStatusBreakdown: {
        pending: pendingQuoteRequests,
        offered: receivedQuotes,
        accepted: acceptedQuoteRequests,
        rejectedClosed: rejectedClosedQuoteRequests,
      },
      nextProviderAction: nextProviderActionValue,
      participantCount: participantMembersCount + 1,
      pendingInvites,
      unreadNotificationsCount,
      highPriorityNotificationsCount,
      importantItems,
      nextBestActions: importantItems,
      planProviders: planProviderLinks.map((link) =>
        toProviderPreviewResponse(link),
      ),
      importantNotifications: notificationPreviews,
      latestImportantNotification: latestImportantNotification
        ? toNotificationPreview(latestImportantNotification)
        : null,
      nextTask: nextTask
        ? {
            id: nextTask.id,
            title: nextTask.title,
            dueAt: nextTask.dueDate,
            status: nextTask.status,
          }
        : null,
      nextPaymentScheduleDue: nextPaymentSchedule
        ? {
            id: nextPaymentSchedule.id,
            weddingCostId: nextPaymentSchedule.weddingCostId,
            title: nextPaymentSchedule.title,
            amount: nextPaymentSchedule.amount.toString(),
            dueDate: nextPaymentSchedule.dueDate,
            status: nextPaymentSchedule.status,
          }
        : null,
      venueSecured: venueCost || venueBooked,
      bookedServices,
      essentials,
      budgetItemsCount: planItems
        ? planItems.filter((category) => category.kind !== "MAHR").length
        : null,
      providerItems,
      // D59: beside the closed summary contract (R12B), whose money paid.
      paidByOwner: moneyOrNull(paidByOwnerNumber),
      paidByOthers: moneyOrNull(paidByOthersNumber),
      // D114: whether the budget holds the mahr, for the reader who sees the
      // budget: the plan's own choice, a budget typed or not, as the money
      // tab reads it (the home said nothing of it before a budget was typed
      // and the two screens placed the mahr differently).
      budgetIncludesMahr:
        money && seesWholePlan(context) ? money.budget.includesMahr : null,
      moneySummary: {
        totalBudget: moneyOrNull(budgetTotalNumber),
        confirmedCost: moneyOrNull(confirmedCostNumber),
        paid: moneyOrNull(paidNumber),
        outstanding: moneyOrNull(outstandingNumber),
        remainingBudget: moneyOrNull(remainingBudgetNumber),
        budgetLeft: moneyOrNull(expectedBudgetLeftNumber),
        overBudget:
          expectedBudgetLeftNumber === null
            ? null
            : expectedBudgetLeftNumber.isNegative(),
      },
      financialWarnings,
      taskSummary: {
        total: totalTasks,
        completed: completedTasks,
        pendingInProgress: openTasks,
        overdue: overdueTasks,
        dueToday: todayTasks,
      },
      guestSummary: {
        total: guestCount,
        confirmed: confirmedGuests,
        pending: pendingGuests,
        awaitingReply: awaitingReplyGuests,
        declined: declinedGuests,
        incompleteGuestsCount,
      },
      providerQuoteSummary: {
        pending: pendingQuoteRequests,
        received: receivedQuotes,
        offered: receivedQuotes,
        accepted: providerCount,
        rejectedClosed: rejectedClosedQuoteRequests,
        nextAction: nextProviderActionValue,
      },
      participantSummary: {
        count: participantMembersCount + 1,
        pendingInvites,
        currentUserRole,
      },
      notificationSummary: {
        unread: unreadNotificationsCount,
        highPriority: highPriorityNotificationsCount,
      },
      generatedAt: new Date(),
      currentUserRole,
      permissions: this.permissionSummary(context),
      contributionHistory,
    };
    return { summary, readsContributions: !context.isOwner };
  }

  private requiredContributorScope(): ContributorScopeService {
    if (!this.contributorScope) {
      throw new Error(
        "ContributorScopeService is required for contributor dashboard access",
      );
    }
    return this.contributorScope;
  }

  private requiredContributionHistory(): ContributionHistoryService {
    if (!this.contributionHistory) {
      throw new Error(
        "ContributionHistoryService is required for contributor dashboard access",
      );
    }
    return this.contributionHistory;
  }

  private currentUserRole(
    context: PlanAccessContext,
  ): "OWNER" | SharedMemberRole | null {
    if (context.isOwner) return "OWNER";
    return context.sharedMember?.role ?? null;
  }

  private permissionSummary(
    context: PlanAccessContext,
  ): DashboardPermissionSummary {
    const role = this.currentUserRole(context);
    return {
      isOwner: context.isOwner,
      role,
      canViewMoney: this.permissions.canViewMoney(context),
      // D112 (Q-21): none of these on an archived plan.
      ...planWriteRights(context, this.permissions),
    };
  }
}
