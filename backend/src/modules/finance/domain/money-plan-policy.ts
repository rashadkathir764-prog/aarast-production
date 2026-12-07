import type { Prisma } from '@prisma/client';
import {
  type ExpectedItem,
  type ExpectedTotals,
  expectedItem,
  sumExpected,
} from './expected-cost-policy';
import {
  type Contributor,
  familyContributions,
} from './family-contributions-policy';
import {
  type Coverage,
  type DuesByMonth,
  type Obligation,
  type TimelineCost,
  type TimelineSchedule,
  type TimelineSource,
  coverageOf,
  listObligations,
  riyadhDay,
  weddingDuesByMonth,
} from './money-timeline-policy';

type Amount = Prisma.Decimal;

/**
 * The money tab's answers for one plan (D102-D109), from its rows as read:
 * what each item and the wedding are expected to cost, what is left and on
 * whom, every obligation on its day and the dues by month, whether the
 * owner's money covers what is on him in time, and the family person by
 * person. The money read (`readMoneyPicture`) and the phone's copy for a
 * plan kept on the phone (`finance_local_money_plan.dart`) compose the rules
 * this one way; `money-plan-fixtures` holds the two to the same answers.
 */
export interface MoneyPlanItem {
  id: string;
  kind: 'WEDDING' | 'MAHR';
  allocatedAmount: Amount | null;
  estimatedAmount: Amount | null;
  /** «ما أحتاجها». */
  notNeeded: boolean;
}

export interface MoneyPlanCost {
  id: string;
  budgetCategoryId: string;
  title: string;
  totalAmount: Amount;
  /** Net of reversals. */
  paid: Amount;
  payer: string | null;
  payerName: string | null;
  /** D59: its payments come out of the owner's money. */
  ownerMoney: boolean;
  estimateCover?: 'WHOLE' | 'PART' | null;
  estimatePart?: Amount | null;
  /** D171: the mahr's deferred part and its day (the mahr agreement only). */
  mahrDeferred?: { amount: Amount; dueDate: Date | null } | null;
  /**
   * A cancelled agreement counts nowhere but in what the owner's money paid
   * on it before it was cancelled (MODEL R1, «منها على اتفاق ملغى»).
   */
  cancelled?: boolean;
}

/** A live payment (not reversed) on a live agreement, for «نفس المال؟» (R8). */
export interface MoneyPlanPayment {
  id: string;
  weddingCostId: string;
  amount: Amount;
  paidAt: Date;
  /** D174-6: answered «نفس المال»: this received source paid it. */
  viaOwnerSourceId: string | null;
  /** The day either answer was given; null: not asked yet. */
  duplicateCheckedAt: Date | null;
}

export interface MoneyPlanSource extends TimelineSource {
  contributorName: string | null;
  /** When received money arrived (R8 compares it with a payment's day). */
  receivedAt?: Date | null;
}

export interface MoneyPlanInput {
  /** The start of today in Riyadh (D11). */
  today: Date;
  zero: Amount;
  /** D174-1: the plan's wedding day, through the planning contract; null: none set (F7). */
  weddingDate?: Date | null;
  /** Live payments, for «نفس المال؟» (R8); missing: none answered or suspected. */
  payments?: readonly MoneyPlanPayment[];
  /** The wedding budget (C1); null without one. */
  budget: Amount | null;
  /** The owner pays the mahr (the groom's plan): its estimate is his «if». */
  mahrPays: boolean;
  /**
   * D114: the owner counts the mahr inside the budget. Read only where the
   * owner pays it (`mahrPays`); missing is false, as every plan before it.
   */
  budgetIncludesMahr?: boolean;
  items: readonly MoneyPlanItem[];
  costs: readonly MoneyPlanCost[];
  schedules: readonly TimelineSchedule[];
  /** The owner's sources of money; null for a reader who may not see them. */
  sources: readonly MoneyPlanSource[] | null;
}

/**
 * The budget's figures (C1, D114): the wedding items' agreements, and the
 * mahr's with them when the owner counts it inside the budget.
 */
export interface MoneyPlanBudget {
  total: Amount | null;
  /** D114: the mahr counts against the budget (only where the owner pays it). */
  includesMahr: boolean;
  /**
   * D170 (MODEL R4): «ميزانية التجهيزات», never with the mahr. With the mahr
   * inside the entered budget and no mahr agreed yet it is not known (null,
   * «تُعرف بعد تحديد المهر»), never read as if the mahr were 0.
   */
  prepBudget: Amount | null;
  /** «ميزانية الزواج»: the prep budget and the mahr; null while either is unknown. */
  marriageBudget: Amount | null;
  allocated: Amount;
  /** «غير موزّع» (R5): the prep budget less the allocations; null while it is unknown. */
  unallocated: Amount | null;
  confirmedCost: Amount;
  paid: Amount;
  /** D59: of `paid`, what the owner's own money paid. */
  paidByOwner: Amount;
  paidByOthers: Amount;
  outstanding: Amount;
  /** The wedding agreements, the mahr's never among them (RA-MO-147). */
  count: number;
  remaining: Amount | null;
}

export interface MoneyPlan {
  items: ReadonlyMap<string, ExpectedItem>;
  wedding: ExpectedTotals;
  mahr: ExpectedTotals;
  budget: MoneyPlanBudget;
  /**
   * Kept for apps before contract 2: the budget less the wedding items'
   * expected cost, and the mahr's when it counts inside the budget (D114);
   * null without one. `prepLeft` is the figure (D170).
   */
  budgetLeft: Amount | null;
  /** «تحت الميزانية بـ / فوقها بـ» (R4): the prep budget less the prep's expected cost. */
  prepLeft: Amount | null;
  outstanding: {
    total: Amount;
    /** «كل ما عليك»: his agreements' rest, the whole mahr with it. */
    owner: Amount;
    ownerMahr: Amount;
    /** «عليك حتى العرس» (R2). */
    ownerByWedding: Amount;
    /** «عليك بعد العرس»: the rest of `owner`. */
    ownerAfterWedding: Amount;
    others: Amount;
  };
  obligations: Obligation[];
  dues: DuesByMonth;
  /**
   * Null for anyone but the owner; and with no source recorded, while
   * something is on him or nothing is recorded at all (MODEL R3).
   */
  coverage: Coverage | null;
  /** X: the wedding items' estimates still expected, his «if» (R3). */
  estimateLeft: Amount;
  family: Contributor[] | null;
  /** Every live agreement, the mahr's included (D59). */
  costs: {
    total: Amount;
    paid: Amount;
    /** «دفعت أنت»: his money, and payments answered «نفس المال» (R8). */
    paidByOwner: Amount;
    /** «دفع عنك غيرك». */
    paidByOthers: Amount;
    /** «منها على اتفاق ملغى» (R1). */
    paidOnCancelled: Amount;
    /** Each agreement's rest, never below zero. */
    outstanding: Amount;
    count: number;
  };
  /** The owner's money (R1, R2, R7); null for a reader who may not see the sources. */
  funds: {
    /** «معك» (D104): never below zero. */
    cash: Amount;
    /** «سجّلت دفعات أكثر مما وصلك بـ». */
    unrecordedSpend: Amount;
    /** «سُلف تردّها»: planned repayments and what has no plan yet. */
    loanDebt: Amount;
    /** «بلا مواعيد سداد», loan by loan. */
    loanUnplanned: Array<{ sourceId: string; amount: Amount }>;
  } | null;
  /** «قد يكون مكررًا» (R8): asked once, until answered. */
  duplicateSuspects: Array<{ sourceId: string; paymentId: string; amount: Amount }>;
}

export function composeMoneyPlan(input: MoneyPlanInput): MoneyPlan {
  const { zero } = input;
  const mahrItemIds = new Set(
    input.items.filter((item) => item.kind === 'MAHR').map((item) => item.id),
  );
  // A cancelled agreement counts nowhere but in what was paid on it (R1).
  const liveCosts = input.costs.filter((cost) => cost.cancelled !== true);
  const cancelledCosts = input.costs.filter((cost) => cost.cancelled === true);
  const costsByItem = new Map<string, MoneyPlanCost[]>();
  for (const cost of liveCosts) {
    costsByItem.set(cost.budgetCategoryId, [
      ...(costsByItem.get(cost.budgetCategoryId) ?? []),
      cost,
    ]);
  }
  const items = new Map<string, ExpectedItem>(
    input.items.map((item) => [
      item.id,
      expectedItem(item, costsByItem.get(item.id) ?? [], zero),
    ]),
  );
  // A cost whose item this reader does not see (a contributor's own cost in
  // the owner's item) counts as agreed.
  const shown = new Set(input.items.map((item) => item.id));
  const outside = liveCosts
    .filter((cost) => !shown.has(cost.budgetCategoryId))
    .map((cost) =>
      expectedItem(
        { allocatedAmount: null, estimatedAmount: null, notNeeded: false },
        [cost],
        zero,
      ),
    );
  const ofKind = (kind: MoneyPlanItem['kind']) =>
    input.items
      .filter((item) => item.kind === kind)
      .map((item) => items.get(item.id) as ExpectedItem);
  const wedding = sumExpected([...ofKind('WEDDING'), ...outside], zero);
  const mahr = sumExpected(ofKind('MAHR'), zero);

  const timelineCosts: TimelineCost[] = liveCosts.map((cost) => ({
    id: cost.id,
    budgetCategoryId: cost.budgetCategoryId,
    title: cost.title,
    totalAmount: cost.totalAmount,
    paid: cost.paid,
    payer: cost.payer,
    payerName: cost.payerName,
    ownerMoney: cost.ownerMoney,
    mahr: mahrItemIds.has(cost.budgetCategoryId),
    mahrDeferred: cost.mahrDeferred ?? null,
  }));
  const obligations = listObligations({
    costs: timelineCosts,
    schedules: input.schedules,
    sources: input.sources,
    today: input.today,
    zero,
    weddingDate: input.weddingDate ?? null,
  });
  // R8 (D174-6): a payment someone else made for him that he answered «نفس
  // المال»: the money passed through his hands, so the payment is his.
  const liveById = new Map(timelineCosts.map((cost) => [cost.id, cost]));
  const payments = (input.payments ?? []).filter((payment) =>
    liveById.has(payment.weddingCostId),
  );
  const throughOwner = new Map<string, Amount>();
  for (const payment of payments) {
    const cost = liveById.get(payment.weddingCostId) as TimelineCost;
    if (payment.viaOwnerSourceId === null || cost.ownerMoney) continue;
    throughOwner.set(cost.id, (throughOwner.get(cost.id) ?? zero).plus(payment.amount));
  }
  const paidByOwnerOf = (rows: readonly TimelineCost[]) =>
    rows.reduce(
      (sum, cost) =>
        sum.plus(cost.ownerMoney ? cost.paid : (throughOwner.get(cost.id) ?? zero)),
      zero,
    );
  const owed = (rows: readonly TimelineCost[]) =>
    rows.reduce((sum, cost) => {
      const left = cost.totalAmount.minus(cost.paid);
      return left.gt(0) ? sum.plus(left) : sum;
    }, zero);
  // C1, D114: the budget holds the wedding items; the mahr with them only
  // where the owner pays it and chose so.
  const includesMahr = input.mahrPays && input.budgetIncludesMahr === true;
  const inBudget = timelineCosts.filter((cost) => includesMahr || !cost.mahr);
  const sumOf = (rows: readonly TimelineCost[], of: (cost: TimelineCost) => Amount) =>
    rows.reduce((sum, cost) => sum.plus(of(cost)), zero);
  const budgetCost = sumOf(inBudget, (cost) => cost.totalAmount);
  const budgetPaid = sumOf(inBudget, (cost) => cost.paid);
  const budgetPaidByOwner = paidByOwnerOf(inBudget);
  const allocated = input.items.reduce(
    (sum, item) => sum.plus(item.allocatedAmount ?? zero),
    zero,
  );
  const mahrTaken = includesMahr ? mahr.expected : zero;
  // D170 (MODEL R4): the prep budget never holds the mahr; while the mahr is
  // inside the entered budget and not agreed yet, it is not known.
  const mahrAgreements = timelineCosts.filter((cost) => cost.mahr);
  const mahrTotal =
    mahrAgreements.length > 0 ? sumOf(mahrAgreements, (cost) => cost.totalAmount) : null;
  const entered = input.budget;
  const prepBudget =
    entered === null
      ? null
      : !includesMahr
        ? entered
        : mahrTotal !== null
          ? entered.minus(mahrTotal)
          : null;
  const marriageBudget =
    entered === null
      ? null
      : !input.mahrPays || includesMahr
        ? entered
        : mahrTotal !== null
          ? entered.plus(mahrTotal)
          : null;
  const budget: MoneyPlanBudget = {
    total: input.budget,
    includesMahr,
    prepBudget,
    marriageBudget,
    allocated,
    unallocated: prepBudget?.minus(allocated) ?? null,
    confirmedCost: budgetCost,
    paid: budgetPaid,
    paidByOwner: budgetPaidByOwner,
    paidByOthers: budgetPaid.minus(budgetPaidByOwner),
    outstanding: budgetCost.minus(budgetPaid),
    count: timelineCosts.filter((cost) => !cost.mahr).length,
    remaining: input.budget?.minus(budgetCost) ?? null,
  };

  // R1: «معك» and what was recorded beyond it; R2, R7: the loans to repay.
  const sources = input.sources;
  const received = (sources ?? []).filter((source) => source.status === 'RECEIVED');
  const loanRepaid = received
    .filter((source) => source.kind === 'LOAN')
    .flatMap((source) => source.repayments)
    .filter((repayment) => repayment.status === 'PAID')
    .reduce((sum, repayment) => sum.plus(repayment.amount), zero);
  const paidByOwner = paidByOwnerOf(timelineCosts);
  const paidOnCancelled = cancelledCosts
    .filter((cost) => cost.ownerMoney)
    .reduce((sum, cost) => sum.plus(cost.paid), zero);
  const inHand = received
    .reduce((sum, source) => sum.plus(source.amount), zero)
    .minus(paidByOwner)
    .minus(paidOnCancelled)
    .minus(loanRepaid);
  const loanLines = obligations.filter((line) => line.fundingSourceId !== null);
  const funds = sources
    ? {
        cash: inHand.gt(0) ? inHand : zero,
        unrecordedSpend: inHand.lt(0) ? inHand.negated() : zero,
        loanDebt: loanLines.reduce((sum, line) => sum.plus(line.amount), zero),
        loanUnplanned: loanLines
          .filter((line) => line.kind === 'LOAN_UNPLANNED')
          .map((line) => ({ sourceId: line.fundingSourceId as string, amount: line.amount })),
      }
    : null;

  // X: what is still only estimated on the wedding items (R3).
  const estimateLeft = wedding.estimateLeft;
  // MODEL R3: no verdict without a source while something is on him, nor
  // when nothing is recorded at all; with nothing on him, «لا شيء عليك».
  const owesSomething = obligations.some((line) => line.ownerMoney);
  const coverage =
    funds && sources && (sources.length > 0 || (liveCosts.length > 0 && !owesSomething))
      ? coverageOf({
          cash: funds.cash,
          obligations,
          sources,
          today: input.today,
          weddingDate: input.weddingDate ?? null,
          estimatesLeft: estimateLeft,
        })
      : null;

  const ownerLines = obligations.filter(
    (line) => line.ownerMoney && line.fundingSourceId === null,
  );
  const ownerByWedding = ownerLines
    .filter((line) => line.horizon === 'BY_WEDDING')
    .reduce((sum, line) => sum.plus(line.amount), zero);
  const owner = owed(timelineCosts.filter((cost) => cost.ownerMoney));
  const allPaid = sumOf(timelineCosts, (cost) => cost.paid);
  return {
    items,
    wedding,
    mahr,
    budget,
    budgetLeft: input.budget?.minus(wedding.expected).minus(mahrTaken) ?? null,
    prepLeft: prepBudget?.minus(wedding.expected) ?? null,
    outstanding: {
      total: owed(timelineCosts),
      owner,
      ownerMahr: owed(timelineCosts.filter((cost) => cost.ownerMoney && cost.mahr)),
      ownerByWedding,
      ownerAfterWedding: owner.minus(ownerByWedding),
      others: owed(timelineCosts.filter((cost) => !cost.ownerMoney)),
    },
    obligations,
    dues: weddingDuesByMonth(obligations, zero),
    coverage,
    estimateLeft,
    family: sources
      ? familyContributions({
          costs: timelineCosts.map((cost) => ({
            ...cost,
            paidThroughOwner: throughOwner.get(cost.id) ?? null,
          })),
          sources: sources.map((source) => ({
            contributorName: source.contributorName,
            sourceName: source.sourceName,
            amount: source.amount,
            status: source.status,
            kind: source.kind,
          })),
          zero,
        })
      : null,
    costs: {
      total: sumOf(timelineCosts, (cost) => cost.totalAmount),
      paid: allPaid,
      paidByOwner,
      paidByOthers: allPaid.minus(paidByOwner),
      paidOnCancelled,
      outstanding: owed(timelineCosts),
      count: timelineCosts.length,
    },
    funds,
    duplicateSuspects: sources
      ? duplicateSuspects(payments, liveById, sources, zero)
      : [],
  };
}

const R8_DAYS = 3;

/**
 * R8 (D174-6): money he recorded as received from the family (support or a
 * gift) that may be the same money as a payment someone else made for him:
 * one source and one payment of the same amount, within three days. Matched
 * by kind, not by name (names are free text). A payment already answered, or
 * a source another payment was answered with, is not asked about again.
 */
function duplicateSuspects(
  payments: readonly MoneyPlanPayment[],
  costs: ReadonlyMap<string, TimelineCost>,
  sources: readonly MoneyPlanSource[],
  zero: Amount,
): MoneyPlan['duplicateSuspects'] {
  const answeredSources = new Set(
    payments.map((payment) => payment.viaOwnerSourceId).filter((id) => id !== null),
  );
  const family = sources.filter(
    (source) =>
      source.status === 'RECEIVED' &&
      (source.kind === 'FAMILY_SUPPORT' || source.kind === 'GIFT') &&
      source.receivedAt != null &&
      !answeredSources.has(source.id),
  );
  const dayNumber = (moment: Date) => Date.parse(`${riyadhDay(moment)}T00:00:00Z`) / 86_400_000;
  const out: MoneyPlan['duplicateSuspects'] = [];
  for (const payment of payments) {
    if (payment.duplicateCheckedAt !== null || payment.viaOwnerSourceId !== null) continue;
    if (costs.get(payment.weddingCostId)?.ownerMoney !== false) continue;
    for (const source of family) {
      if (!source.amount.eq(payment.amount)) continue;
      const apart = Math.abs(dayNumber(payment.paidAt) - dayNumber(source.receivedAt as Date));
      if (apart > R8_DAYS) continue;
      out.push({ sourceId: source.id, paymentId: payment.id, amount: payment.amount.plus(zero) });
    }
  }
  return out;
}
