import {
  BudgetCategoryKind,
  BudgetItemSuggestion,
  CostPayer,
  CostPaymentType,
  FundingSourceKind,
  FundingSourceStatus,
  LoanRepaymentStatus,
  PaymentScheduleStatus,
  Prisma,
} from '@prisma/client';
import {
  type MahrPicture,
  type MahrSide,
  mahrCountsInBudget,
  mahrPicture,
  mahrSideOf,
} from '../domain/mahr-policy';
import { paidFromOwnerMoney } from '../domain/payer-policy';
import { paymentDueSoonEnd } from '../../../shared-kernel/time/business-day';
import { listOthersPrivateCostIds } from './cost-privacy.repository';
import {
  type FundingSourceWithRepayments,
  listFundingSources,
} from './funding-sources.repository';
import { loadMoneySummaryRows } from './money-summary.repository';
import type {
  MoneyPicture,
  MoneyPictureQuery,
  MoneyWarningType as WarningType,
} from '../public/money-picture';
import { isBudgetItemSuggestionHidden } from '../domain/budget-item-suggestion-policy';
import { composeMoneyPlan } from '../domain/money-plan-policy';
import { coverageShortfall } from '../domain/money-timeline-policy';
import { presentMoneyPlan, presentPlanItem } from './money-plan.presenter';

/**
 * The plan's money in one read (C1, C2, D59): the wedding budget (WEDDING
 * items only), every agreement, the mahr on its own, who paid what, and the
 * owner's money in and in hand. `money-summary`, the dashboards and the
 * assistant all read it, so no screen or prompt works the money out again.
 */
export async function readMoneyPicture(
  tx: Prisma.TransactionClient,
  query: MoneyPictureQuery,
): Promise<MoneyPicture> {
  const { weddingPlanId } = query;
  const [
    [categories, scopedCosts, scopedPayments, scopedSchedules, scopedCancelled],
    fundingSources,
    hidden,
  ] = await Promise.all([
    loadMoneySummaryRows(tx, weddingPlanId, query.scope),
    query.fundingVisible ? listFundingSources(tx, weddingPlanId, true) : null,
    listOthersPrivateCostIds(tx, weddingPlanId, query.readerUserId),
  ]);
  const costs = scopedCosts.filter((cost) => !hidden.has(cost.id));
  const cancelledCosts = scopedCancelled.filter((cost) => !hidden.has(cost.id));
  const payments = scopedPayments.filter(
    (payment) => !hidden.has(payment.weddingCostId),
  );
  const schedules = scopedSchedules.filter(
    (schedule) => !hidden.has(schedule.weddingCostId),
  );

  const zero = () => new Prisma.Decimal(0);
  const sum = <T>(rows: readonly T[], of: (row: T) => Prisma.Decimal) =>
    rows.reduce((total, row) => total.plus(of(row)), zero());
  // C1: the groom's mahr item is outside the wedding budget unless he counts
  // it inside (D114, money-plan-policy). Its costs count in what he agreed,
  // paid and owes either way.
  const mahrCategoryIds = new Set(
    categories
      .filter((category) => category.kind === BudgetCategoryKind.MAHR)
      .map((category) => category.id),
  );
  const netPaidByCost = new Map<string, Prisma.Decimal>();
  for (const payment of payments) {
    const signed =
      payment.entryType === CostPaymentType.REVERSAL
        ? payment.amount.negated()
        : payment.amount;
    netPaidByCost.set(
      payment.weddingCostId,
      (netPaidByCost.get(payment.weddingCostId) ?? zero()).plus(signed),
    );
  }
  const paidOf = (cost: { id: string }) => netPaidByCost.get(cost.id) ?? zero();
  // D59: whose money paid it, from the agreement's payer.
  const ownerMoney = (cost: { payer: CostPayer | null }) =>
    paidFromOwnerMoney(cost.payer, query.persona);

  // D106: what live partial payments took off each date (a reversal of one
  // gives it back, and its row stays in the ledger).
  const reversedIds = new Set(
    payments
      .filter((payment) => payment.entryType === CostPaymentType.REVERSAL)
      .map((payment) => payment.reversalOfId),
  );
  const partlyPaid = new Map<string, Prisma.Decimal>();
  for (const payment of payments) {
    if (
      payment.entryType !== CostPaymentType.PAYMENT ||
      !payment.lowersScheduleId ||
      reversedIds.has(payment.id)
    ) {
      continue;
    }
    partlyPaid.set(
      payment.lowersScheduleId,
      (partlyPaid.get(payment.lowersScheduleId) ?? zero()).plus(payment.amount),
    );
  }

  const totalBudget = query.totalBudget;
  const clock = query.now ?? new Date();
  const today = startOfTodayInRiyadh(clock);
  // D102-D109, D174: the money tab's answers, composed once
  // (money-plan-policy), as the phone composes them for a plan kept on the
  // phone. «معك» is the plan's (MODEL R1).
  const plan = composeMoneyPlan({
    today,
    zero: zero(),
    // D174-1: the wedding day, read through the planning contract by the
    // caller; none set: one horizon (F7).
    weddingDate: query.weddingDate ?? null,
    budget: totalBudget,
    mahrPays: mahrSideOf(query.persona) === 'PAYS',
    budgetIncludesMahr: mahrCountsInBudget(query.persona, query.budgetIncludesMahr),
    items: categories.map((category) => ({
      id: category.id,
      kind: category.kind,
      allocatedAmount: category.allocatedAmount,
      estimatedAmount: category.estimatedAmount,
      notNeeded: category.suggestion === BudgetItemSuggestion.NOT_NEEDED,
    })),
    costs: [
      ...costs.map((cost) => ({
        id: cost.id,
        budgetCategoryId: cost.budgetCategoryId,
        title: cost.title,
        totalAmount: cost.totalAmount,
        paid: paidOf(cost),
        payer: cost.payer,
        payerName: cost.payerName,
        ownerMoney: ownerMoney(cost),
        estimateCover: cost.estimateCover,
        estimatePart: cost.estimatePart,
        mahrDeferred:
          cost.mahrDeferredAmount == null
            ? null
            : { amount: cost.mahrDeferredAmount, dueDate: cost.mahrDeferredDueDate ?? null },
      })),
      ...cancelledCosts.map((cost) => ({
        id: cost.id,
        budgetCategoryId: cost.budgetCategoryId,
        title: cost.title,
        totalAmount: cost.totalAmount,
        paid: cost.payments.reduce(
          (total, payment) =>
            payment.entryType === CostPaymentType.REVERSAL
              ? total.minus(payment.amount)
              : total.plus(payment.amount),
          zero(),
        ),
        payer: cost.payer,
        payerName: cost.payerName,
        ownerMoney: ownerMoney(cost),
        cancelled: true,
      })),
    ],
    // R8: the live payments, for «نفس المال؟».
    payments: payments
      .filter(
        (payment) =>
          payment.entryType === CostPaymentType.PAYMENT && !reversedIds.has(payment.id),
      )
      .map((payment) => ({
        id: payment.id,
        weddingCostId: payment.weddingCostId,
        amount: payment.amount,
        paidAt: payment.paidAt,
        viaOwnerSourceId: payment.viaOwnerSourceId ?? null,
        duplicateCheckedAt: payment.duplicateCheckedAt ?? null,
      })),
    schedules: schedules.map((schedule) => ({
      id: schedule.id,
      weddingCostId: schedule.weddingCostId,
      amount: schedule.amount,
      dueDate: schedule.dueDate,
      status: schedule.status,
      note: schedule.note,
      remindAt: schedule.remindAt,
      rescheduledFrom: schedule.rescheduledFrom,
      partlyPaid: partlyPaid.get(schedule.id) ?? zero(),
      createdAt: schedule.createdAt,
    })),
    sources:
      fundingSources?.map((source) => ({
        id: source.id,
        kind: source.kind,
        sourceName: source.sourceName,
        contributorName: source.contributorName,
        amount: source.amount,
        status: source.status,
        expectedAt: source.expectedAt,
        receivedAt: source.receivedAt,
        repayments: source.repayments.map((repayment) => ({
          id: repayment.id,
          amount: repayment.amount,
          dueDate: repayment.dueDate,
          status: repayment.status,
          note: repayment.note,
        })),
      })) ?? null,
  });
  // The sources' own totals; «معك» and what he paid are the plan's (R1).
  const fundingTotals = fundingSources ? summarizeFunding(fundingSources, { today }) : null;
  // CODE-04: the home's window, the seventh day whole (shared-kernel/time).
  const dueSoonEnd = paymentDueSoonEnd(today);
  // D174 (MODEL R2, L5), D171: each pending date's open part, as the money
  // tab says it (`openAmountsOfAgreement`, through the plan's obligations):
  // the excess comes off the earliest dates, the mahr's dates are its
  // advance's. A date left with nothing is no payment: it is not `next`, not
  // counted as late or soon, and not the mahr's next day.
  const openDates = new Map(
    plan.obligations
      .filter((line) => line.kind === 'DUE')
      .map((line) => [line.id, line.amount]),
  );
  const pendingSchedules = schedules.filter(
    (schedule) =>
      schedule.status === PaymentScheduleStatus.PENDING && openDates.has(schedule.id),
  );
  const overdueSchedules = pendingSchedules.filter(
    (schedule) => schedule.dueDate < today,
  );
  const upcomingSchedules = pendingSchedules.filter(
    (schedule) => schedule.dueDate >= today,
  );
  const dueSoonSchedules = upcomingSchedules.filter(
    (schedule) => schedule.dueDate <= dueSoonEnd,
  );

  const categoryRows = categories.map((category) => {
    const categoryCosts = costs.filter(
      (cost) => cost.budgetCategoryId === category.id,
    );
    const confirmedCost = sum(categoryCosts, (cost) => cost.totalAmount);
    const categoryPaid = sum(categoryCosts, paidOf);
    const categorySchedules = schedules.filter(
      (schedule) => schedule.weddingCost.budgetCategoryId === category.id,
    );
    // D105, D109: the item's expected cost, presented by the one function
    // the phone's copy is held to (money_plan_fixtures.json).
    const { id: _id, ...expected } = presentPlanItem(plan, category);
    return {
      categoryId: category.id,
      name: category.name,
      kind: category.kind,
      allocatedAmount: category.allocatedAmount?.toString() ?? null,
      confirmedCost: confirmedCost.toString(),
      paid: categoryPaid.toString(),
      outstanding: confirmedCost.minus(categoryPaid).toString(),
      remainingAllocation:
        category.allocatedAmount?.minus(confirmedCost).toString() ?? null,
      // D109: the owner's own estimate; `estimate` is the one the rule uses
      // (his, else the allocation). D105: `expectedCost` is agreements plus
      // the estimate no agreement settled yet, and `overBudget` is over the
      // allocation by it.
      estimatedAmount: category.estimatedAmount?.toString() ?? null,
      ...expected,
      costsCount: categoryCosts.length,
      paymentSchedulesCount: categorySchedules.length,
      suggestion: category.suggestion,
      suggestionUntil: category.suggestionUntil,
      suggestionHidden: isBudgetItemSuggestionHidden(category, clock),
    };
  });

  const warnings: Array<{
    type: WarningType;
    severity: 'WARNING' | 'DANGER';
    categoryId?: string;
    count: number | null;
    amount: string | null;
  }> = [];
  // D105: the early warning is the expected cost, not the agreements alone;
  // D170 (MODEL R4): against the prep budget, never with the mahr.
  if (plan.prepLeft !== null && plan.prepLeft.isNegative()) {
    warnings.push({
      type: 'BUDGET_EXCEEDED',
      severity: 'DANGER',
      count: null,
      amount: plan.prepLeft.negated().toString(),
    });
  }
  for (const category of categoryRows) {
    if (category.overBudget && category.allocatedAmount !== null) {
      warnings.push({
        type: 'CATEGORY_EXCEEDED',
        severity: 'DANGER',
        categoryId: category.categoryId,
        count: category.costsCount,
        amount: new Prisma.Decimal(category.expectedCost)
          .minus(category.allocatedAmount)
          .toString(),
      });
    }
  }
  if (overdueSchedules.length > 0) {
    warnings.push({
      type: 'PAYMENT_SCHEDULE_OVERDUE',
      severity: 'DANGER',
      count: overdueSchedules.length,
      amount: null,
    });
  }
  if (dueSoonSchedules.length > 0) {
    warnings.push({
      type: 'PAYMENT_SCHEDULE_DUE_SOON',
      severity: 'WARNING',
      count: dueSoonSchedules.length,
      amount: null,
    });
  }
  // R1, R2, R7 (the plan's) beside the sources' totals; D174-3: the
  // shortfall is the money in hand's, by the wedding.
  const presented = presentMoneyPlan(plan);
  const funding =
    fundingTotals && presented.funding
      ? {
          ...fundingTotals,
          spent: presented.funding.spent,
          availableCash: presented.funding.availableCash,
          unrecordedSpend: presented.funding.unrecordedSpend,
          loanDebt: presented.funding.loanDebt,
          loanUnplanned: presented.funding.loanUnplanned,
          shortfall: plan.coverage
            ? (coverageShortfall(plan.coverage)?.toString() ?? null)
            : null,
        }
      : null;
  if (funding && funding.shortfall !== null) {
    warnings.push({
      type: 'FUNDING_SHORTFALL',
      severity: 'WARNING',
      count: null,
      amount: funding.shortfall,
    });
  }
  if (funding && funding.overdueLoanRepayments > 0) {
    warnings.push({
      type: 'LOAN_REPAYMENT_OVERDUE',
      severity: 'DANGER',
      count: funding.overdueLoanRepayments,
      amount: null,
    });
  }

  const next = pendingSchedules[0] ?? null;
  // RA-BE-53, D174: «the next payment» asks for its open part.
  const costById = new Map(costs.map((cost) => [cost.id, cost]));
  const nextCost = next ? costById.get(next.weddingCostId) : undefined;
  const nextAmountDue = next ? (openDates.get(next.id) ?? null) : null;
  const mahr = summarizeMahr({
    side: mahrSideOf(query.persona),
    costs: costs.filter((cost) => mahrCategoryIds.has(cost.budgetCategoryId)),
    netPaidByCost,
    pendingSchedules: pendingSchedules.filter((schedule) =>
      mahrCategoryIds.has(schedule.weddingCost.budgetCategoryId),
    ),
    fundingSources,
  });
  return {
    // D102-D109, D174: budget (C1, D170), expected, outstanding,
    // obligations, duesByMonth, coverage, family, costs (every agreement,
    // the mahr's included) and duplicateSuspects (money-plan.presenter).
    ...presented,
    paymentSchedules: {
      totalCount: schedules.length,
      upcomingCount: upcomingSchedules.length,
      overdueCount: overdueSchedules.length,
      paidCount: schedules.filter(
        (schedule) => schedule.status === PaymentScheduleStatus.PAID,
      ).length,
      next: next
        ? {
            id: next.id,
            weddingCostId: next.weddingCostId,
            // RA-MO-38: «الدفعة الجاية» names its agreement («القاعة: ...»),
            // not «دفعة».
            costTitle: nextCost?.title ?? null,
            amount: (nextAmountDue ?? next.amount).toString(),
            dueDate: next.dueDate,
            status: next.status,
            isOverdue: next.dueDate < today,
          }
        : null,
    },
    categories: categoryRows,
    /**
     * The plan's mahr (a06): the groom's agreement with the bride's family
     * (PAYS, from his MAHR item) or the bride's mahr coming in (RECEIVES,
     * from her MAHR funding sources, so the owner's only). Null before it is
     * recorded, on a plan without a persona, or for a reader who may not see it.
     */
    mahr,
    /** G14: who pays what, by each agreement's payer; D59: whose money it is. */
    payers: summarizePayers(costs, netPaidByCost, query.persona),
    /** Owner only; null for anyone else. */
    funding,
    warnings,
    bookingFellThrough: costs
      .filter((cost) => cost.bookingFellThroughAt)
      .map((cost) => ({
        weddingCostId: cost.id,
        budgetCategoryId: cost.budgetCategoryId,
        title: cost.title,
        amount: cost.totalAmount.toString(),
      })),
  };
}

export type { MoneyPicture, MoneyPictureQuery };

export function summarizeMahr(input: {
  side: MahrSide | null;
  costs: ReadonlyArray<{
    id: string;
    totalAmount: Prisma.Decimal;
    mahrDeferredAmount?: Prisma.Decimal | null;
    mahrDeferredDueDate?: Date | null;
  }>;
  netPaidByCost: ReadonlyMap<string, Prisma.Decimal>;
  pendingSchedules: ReadonlyArray<{ dueDate: Date }>;
  fundingSources: readonly FundingSourceWithRepayments[] | null;
}): MahrPicture | null {
  const zero = new Prisma.Decimal(0);
  if (input.side === 'PAYS') {
    if (input.costs.length === 0) return null;
    const total = input.costs.reduce(
      (sum, cost) => sum.plus(cost.totalAmount),
      zero,
    );
    const settled = input.costs.reduce(
      (sum, cost) => sum.plus(input.netPaidByCost.get(cost.id) ?? zero),
      zero,
    );
    // D171, D174-2: the deferred part as it was agreed, with its one day.
    const deferred = input.costs.find(
      (cost) => cost.mahrDeferredAmount !== null && cost.mahrDeferredAmount !== undefined,
    );
    return mahrPicture(
      'PAYS',
      total,
      settled,
      input.pendingSchedules[0]?.dueDate ?? null,
      deferred
        ? {
            amount: deferred.mahrDeferredAmount as Prisma.Decimal,
            dueDate: deferred.mahrDeferredDueDate ?? null,
          }
        : null,
    );
  }
  if (input.side === 'RECEIVES' && input.fundingSources) {
    const sources = input.fundingSources.filter(
      (source) => source.kind === FundingSourceKind.MAHR,
    );
    if (sources.length === 0) return null;
    const total = sources.reduce((sum, source) => sum.plus(source.amount), zero);
    const received = sources
      .filter((source) => source.status === FundingSourceStatus.RECEIVED)
      .reduce((sum, source) => sum.plus(source.amount), zero);
    const expected = sources
      .filter(
        (source) =>
          source.status === FundingSourceStatus.PLEDGED &&
          source.expectedAt !== null,
      )
      .map((source) => source.expectedAt as Date)
      .sort((a, b) => a.getTime() - b.getTime());
    return mahrPicture('RECEIVES', total, received, expected[0] ?? null);
  }
  return null;
}

const PAYER_ORDER: ReadonlyArray<CostPayer | null> = [
  CostPayer.GROOM,
  CostPayer.BRIDE,
  CostPayer.FAMILY,
  CostPayer.SHARED,
  CostPayer.OTHER,
  null,
];

/**
 * G14: what each payer agreed to and paid, grouped by the agreement's payer
 * and the name written with it («الوالد», «خالي أحمد»); agreements without
 * a payer are one group with `payer: null`. D59: `ownerMoney` says whether
 * the group's payments came out of the owner's own money.
 */
function summarizePayers(
  costs: ReadonlyArray<{
    id: string;
    totalAmount: Prisma.Decimal;
    payer: CostPayer | null;
    payerName: string | null;
  }>,
  netPaidByCost: ReadonlyMap<string, Prisma.Decimal>,
  persona: string | null,
) {
  const groups = new Map<
    string,
    {
      payer: CostPayer | null;
      payerName: string | null;
      agreed: Prisma.Decimal;
      paid: Prisma.Decimal;
      costsCount: number;
    }
  >();
  for (const cost of costs) {
    const payerName = cost.payerName?.trim() || null;
    const key = `${cost.payer ?? ''}|${payerName ?? ''}`;
    const group = groups.get(key) ?? {
      payer: cost.payer,
      payerName,
      agreed: new Prisma.Decimal(0),
      paid: new Prisma.Decimal(0),
      costsCount: 0,
    };
    group.agreed = group.agreed.plus(cost.totalAmount);
    group.paid = group.paid.plus(netPaidByCost.get(cost.id) ?? 0);
    group.costsCount += 1;
    groups.set(key, group);
  }
  return [...groups.values()]
    .sort(
      (a, b) =>
        PAYER_ORDER.indexOf(a.payer) - PAYER_ORDER.indexOf(b.payer) ||
        (a.payerName ?? '').localeCompare(b.payerName ?? '', 'ar'),
    )
    .map((group) => ({
      payer: group.payer,
      payerName: group.payerName,
      ownerMoney: paidFromOwnerMoney(group.payer, persona),
      agreed: group.agreed.toString(),
      paid: group.paid.toString(),
      outstanding: group.agreed.minus(group.paid).toString(),
      costsCount: group.costsCount,
    }));
}

/**
 * The owner's sources of money as they stand (D59): received, promised, his
 * loans and their repayments. «معك» (`availableCash`), what his money paid
 * (`spent`), what was recorded beyond it, his loan debt and the shortfall
 * are the plan's (money-plan-policy, MODEL R1-R3), set by the caller.
 */
export function summarizeFunding(
  sources: readonly FundingSourceWithRepayments[],
  spent: { today: Date },
) {
  const zero = () => new Prisma.Decimal(0);
  let received = zero();
  let pledged = zero();
  let loanTotal = zero();
  let loanRepaid = zero();
  let overdueLoanRepayments = 0;
  let overduePledges = 0;
  let nextRepayment: {
    id: string;
    fundingSourceId: string;
    sourceName: string;
    amount: string;
    dueDate: Date;
    isOverdue: boolean;
  } | null = null;
  for (const source of sources) {
    if (source.status === FundingSourceStatus.RECEIVED) {
      received = received.plus(source.amount);
    } else {
      pledged = pledged.plus(source.amount);
      if (isPledgeOverdue(source, spent.today)) overduePledges += 1;
    }
    // G33: a promised loan is owed only once it arrived.
    if (
      source.kind !== FundingSourceKind.LOAN ||
      source.status !== FundingSourceStatus.RECEIVED
    ) {
      continue;
    }
    loanTotal = loanTotal.plus(source.amount);
    for (const repayment of source.repayments) {
      if (repayment.status === LoanRepaymentStatus.PAID) {
        loanRepaid = loanRepaid.plus(repayment.amount);
        continue;
      }
      if (repayment.status !== LoanRepaymentStatus.PLANNED || !repayment.dueDate) {
        continue;
      }
      const isOverdue = repayment.dueDate < spent.today;
      if (isOverdue) overdueLoanRepayments += 1;
      if (!nextRepayment || repayment.dueDate < nextRepayment.dueDate) {
        nextRepayment = {
          id: repayment.id,
          fundingSourceId: source.id,
          sourceName: source.sourceName,
          amount: repayment.amount.toString(),
          dueDate: repayment.dueDate,
          isOverdue,
        };
      }
    }
  }
  const total = received.plus(pledged);
  return {
    total: total.toString(),
    received: received.toString(),
    pledged: pledged.toString(),
    loanTotal: loanTotal.toString(),
    loanRepaid: loanRepaid.toString(),
    loanOutstanding: loanTotal.minus(loanRepaid).toString(),
    overdueLoanRepayments,
    /** Promised money whose expected day passed without it arriving. */
    overduePledges,
    nextLoanRepayment: nextRepayment,
    sourcesCount: sources.length,
  };
}

/** Promised money whose expected day is before today («متأخر»). */
export function isPledgeOverdue(
  source: { status: FundingSourceStatus; expectedAt: Date | null },
  today: Date,
): boolean {
  return (
    source.status === FundingSourceStatus.PLEDGED &&
    source.expectedAt !== null &&
    source.expectedAt < today
  );
}

export function startOfTodayInRiyadh(now: Date) {
  const riyadh = new Date(now.getTime() + 3 * 60 * 60 * 1000);
  return new Date(
    Date.UTC(
      riyadh.getUTCFullYear(),
      riyadh.getUTCMonth(),
      riyadh.getUTCDate(),
    ) -
      3 * 60 * 60 * 1000,
  );
}
