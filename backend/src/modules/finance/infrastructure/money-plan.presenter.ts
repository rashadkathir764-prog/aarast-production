import type { CostPayer, Prisma } from '@prisma/client';
import type { ExpectedTotals } from '../domain/expected-cost-policy';
import type { Contributor } from '../domain/family-contributions-policy';
import type { MoneyPlan } from '../domain/money-plan-policy';
import {
  type Coverage,
  type CoverageRun,
  type CoverageShort,
  type DuesByMonth,
  type Obligation,
  coverageVerdict,
} from '../domain/money-timeline-policy';

/**
 * The money tab's answers as `money-summary` serves them (D102-D109), every
 * amount an exact decimal string. The money read and the phone fixtures
 * (`scripts/contracts/money-plan-fixtures.ts`) present a plan this one way.
 */
export function presentMoneyPlan(plan: MoneyPlan) {
  const { budget } = plan;
  return {
    /**
     * The budget (C1): the wedding items, and the mahr with them when the
     * owner counts it inside the budget (D114, `includesMahr`). `count` is
     * the wedding agreements, the mahr's never among them.
     */
    budget: {
      total: budget.total?.toString() ?? null,
      includesMahr: budget.includesMahr,
      /** D170 (MODEL R4): never with the mahr; null while the mahr inside it is not agreed. */
      prepBudget: budget.prepBudget?.toString() ?? null,
      /** The prep budget and the mahr; null while either is unknown. */
      marriageBudget: budget.marriageBudget?.toString() ?? null,
      allocated: budget.allocated.toString(),
      unallocated: budget.unallocated?.toString() ?? null,
      confirmedCost: budget.confirmedCost.toString(),
      paid: budget.paid.toString(),
      paidByOwner: budget.paidByOwner.toString(),
      paidByOthers: budget.paidByOthers.toString(),
      outstanding: budget.outstanding.toString(),
      count: budget.count,
      /** Kept for apps before contract 2; `expected.prepLeft` is the figure. */
      remaining: budget.remaining?.toString() ?? null,
    },
    /**
     * D105, D109: what the wedding is expected to cost: agreements plus the
     * estimates no agreement settled. The budget is the wedding items' (C1);
     * the mahr is apart. «المسجّلة»: never final while `unknownCount` > 0.
     */
    expected: {
      wedding: presentExpected(plan.wedding),
      mahr: presentExpected(plan.mahr),
      total: plan.wedding.expected.plus(plan.mahr.expected).toString(),
      /** Kept for apps before contract 2; `prepLeft` is the figure. */
      budgetLeft: plan.budgetLeft?.toString() ?? null,
      /** «تحت الميزانية بـ / فوقها بـ» (R4), never with the mahr. */
      prepLeft: plan.prepLeft?.toString() ?? null,
    },
    /** D102, D174-1: what is left to pay, and on whom, by the wedding and after it. */
    outstanding: {
      total: plan.outstanding.total.toString(),
      owner: plan.outstanding.owner.toString(),
      ownerMahr: plan.outstanding.ownerMahr.toString(),
      ownerByWedding: plan.outstanding.ownerByWedding.toString(),
      ownerAfterWedding: plan.outstanding.ownerAfterWedding.toString(),
      others: plan.outstanding.others.toString(),
    },
    /** D102, D106: everything still to pay, one line each (loans: the owner's only). */
    obligations: plan.obligations.map(presentObligation),
    /** D102: the wedding's dues by month (loans apart). */
    duesByMonth: presentDues(plan.dues),
    /**
     * D103, D174 (MODEL R3): will the owner's money cover what is on him by
     * the wedding, in time. Null for anyone but the owner; and with no
     * source recorded, while something is on him.
     */
    coverage: plan.coverage ? presentCoverage(plan.coverage) : null,
    /** D108: the family, person by person (the owner's only). */
    family: plan.family ? plan.family.map(presentContributor) : null,
    /** Every live agreement, the mahr's included (D59, MODEL R1). */
    costs: {
      total: plan.costs.total.toString(),
      paid: plan.costs.paid.toString(),
      paidByOwner: plan.costs.paidByOwner.toString(),
      paidByOthers: plan.costs.paidByOthers.toString(),
      paidOnCancelled: plan.costs.paidOnCancelled.toString(),
      outstanding: plan.costs.outstanding.toString(),
      count: plan.costs.count,
    },
    /**
     * R1, R2, R7: the owner's money as the plan's rows say it (the picture's
     * `funding` adds the sources' own totals). Null for anyone but the owner.
     */
    funding: plan.funds
      ? {
          availableCash: plan.funds.cash.toString(),
          unrecordedSpend: plan.funds.unrecordedSpend.toString(),
          // MODEL R1 (V2-5): what his money paid, on a cancelled agreement
          // too; «معك = وصلك − دفعت − سددت» holds (`costs.paidOnCancelled`
          // says how much of it).
          spent: plan.costs.paidByOwner.plus(plan.costs.paidOnCancelled).toString(),
          loanDebt: plan.funds.loanDebt.toString(),
          loanUnplanned: plan.funds.loanUnplanned.map((loan) => ({
            sourceId: loan.sourceId,
            amount: loan.amount.toString(),
          })),
          shortfall: plan.coverage?.shortfall?.toString() ?? null,
        }
      : null,
    /** R8: «قد يكون مكررًا», until the owner answers «نفس المال؟». */
    duplicateSuspects: plan.duplicateSuspects.map((pair) => ({
      sourceId: pair.sourceId,
      paymentId: pair.paymentId,
      amount: pair.amount.toString(),
    })),
  };
}

/** D105, D109: each item's answer, as the summary's categories carry it. */
export function presentPlanItem(
  plan: MoneyPlan,
  item: { id: string; allocatedAmount: Prisma.Decimal | null },
) {
  const expected = plan.items.get(item.id);
  if (!expected) throw new Error(`no plan item ${item.id}`);
  return {
    id: item.id,
    estimate: expected.estimate?.toString() ?? null,
    estimateSource: expected.estimateSource,
    expectedCost: expected.expected.toString(),
    estimateLeft: expected.estimateLeft.toString(),
    costKnown: expected.costKnown,
    overBudget:
      item.allocatedAmount === null ? null : expected.expected.gt(item.allocatedAmount),
  };
}

export function presentExpected(total: ExpectedTotals) {
  return {
    agreed: total.agreed.toString(),
    estimateLeft: total.estimateLeft.toString(),
    expected: total.expected.toString(),
    unknownCount: total.unknownCount,
  };
}

export function presentObligation(line: Obligation) {
  return {
    kind: line.kind,
    id: line.id,
    weddingCostId: line.weddingCostId,
    budgetCategoryId: line.budgetCategoryId,
    fundingSourceId: line.fundingSourceId,
    title: line.title,
    note: line.note,
    amount: line.amount.toString(),
    scheduledAmount: line.scheduledAmount.toString(),
    paidTowards: line.paidTowards.toString(),
    dueDate: line.dueDate,
    isOverdue: line.isOverdue,
    remindAt: line.remindAt,
    rescheduledFrom: line.rescheduledFrom,
    payer: line.payer as CostPayer | null,
    payerName: line.payerName,
    ownerMoney: line.ownerMoney,
    mahr: line.mahr,
    /** D174-1: by the wedding, after it, or after it with no day (in no walk). */
    horizon: line.horizon,
  };
}

export function presentDues(dues: DuesByMonth) {
  const bucket = (value: { amount: Prisma.Decimal; ownerAmount: Prisma.Decimal; count: number }) => ({
    amount: value.amount.toString(),
    ownerAmount: value.ownerAmount.toString(),
    count: value.count,
  });
  return {
    months: dues.months.map((month) => ({ month: month.month, ...bucket(month) })),
    overdue: bucket(dues.overdue),
    undated: bucket(dues.undated),
  };
}

export function presentShort(value: CoverageShort | null) {
  return value
    ? {
        date: value.date,
        amount: value.amount.toString(),
        title: value.title,
        id: value.id,
        kind: value.kind,
      }
    : null;
}

export function presentRun(run: CoverageRun) {
  return {
    firstShort: presentShort(run.firstShort),
    deepest: presentShort(run.deepest),
    end: run.end.toString(),
  };
}

export function presentCoverage(coverage: Coverage) {
  const pledge = (value: Coverage['pledgesCounted'][number]) => ({
    id: value.id,
    sourceName: value.sourceName,
    amount: value.amount.toString(),
    expectedAt: value.expectedAt,
  });
  return {
    /** The one verdict every screen and the assistant say (MODEL R3). */
    verdict: coverageVerdict(coverage),
    cash: coverage.cash.toString(),
    total: coverage.total.toString(),
    undated: coverage.undated.toString(),
    lastDate: coverage.lastDate,
    hasLoan: coverage.hasLoan,
    /**
     * D174-1: horizon A, the money in hand through the wedding day (its
     * `firstShort` is «أول نقص»: its day, null for «قبل العرس», and what the
     * money lacks at the end of that day).
     */
    withoutPledges: presentRun(coverage.horizonA),
    /** Horizon A with the promised money that has a day still to come. */
    withPledges: presentRun(coverage.pledgeA),
    /** Horizon B: the money in hand on through the lines after the wedding. */
    afterWedding: presentRun(coverage.horizonB),
    /** D174-3: «ينقصك», the money in hand only; with SHORT and COVERED_IF_PLEDGES. */
    shortfall: coverage.shortfall?.toString() ?? null,
    /** With SHORT: «إن وصل الموعود في موعده ينقصك». */
    shortfallIfPledges: coverage.shortfallIfPledges?.toString() ?? null,
    /** «وبعد العرس يصير النقص»: the deepest point after the wedding, with its day and line. */
    afterWeddingShortfall: presentShort(coverage.afterWeddingShortfall),
    /** «يبقى معك بعد آخر دفعة قبل العرس»: with COVERED only. */
    endBeforeWedding: coverage.endBeforeWedding?.toString() ?? null,
    /** «كيف حسبناها؟»: the account through the wedding with the promised money that counts. */
    steps: coverage.pledgeA.steps.map((step) => ({
      kind: step.kind,
      id: step.id,
      date: step.date,
      late: step.late,
      title: step.title,
      note: step.note,
      amount: step.amount.toString(),
      inflow: step.inflow,
      balance: step.balance.toString(),
    })),
    pledgesCounted: coverage.pledgesCounted.map(pledge),
    pledgesIgnored: coverage.pledgesIgnored.map((value) => ({
      ...pledge(value),
      reason: value.reason,
    })),
    /**
     * An «if», not a commitment (MODEL R3): the wedding items' estimates still
     * expected (X), what the money in hand would lack by the wedding if they
     * were agreed (Z), and what would be left after them.
     */
    estimates: {
      left: coverage.estimatesLeft.toString(),
      shortfall: coverage.shortfallIfEstimates.toString(),
      endAfter: coverage.endAfterEstimates.toString(),
    },
  };
}

export function presentContributor(person: Contributor) {
  return {
    name: person.name,
    payer: person.payer as CostPayer | null,
    gave: person.gave.toString(),
    promised: person.promised.toString(),
    paid: person.paid.toString(),
    left: person.left.toString(),
    costsCount: person.costsCount,
  };
}
