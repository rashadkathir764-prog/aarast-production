import type {
  BudgetCategoryKind,
  CostPayer,
  PaymentScheduleStatus,
  Prisma,
} from '@prisma/client';
import type { MahrPicture } from '../domain/mahr-policy';

/**
 * D59: finance's one money read, as the other contexts (the dashboards and
 * the assistant) receive it through `FinancePort.readMoneyPicture`, and as
 * `GET money-summary` serves it. Every amount is an exact decimal string.
 */

/** What one money read is about, and who reads it. */
export interface MoneyPictureQuery {
  weddingPlanId: string;
  /** The plan's persona: whose side of the mahr it is and whose money pays. */
  persona: string | null;
  /** The owner's budget; null for a reader who may not see it (or none set). */
  totalBudget: Prisma.Decimal | null;
  /**
   * D114: the plan's `budgetIncludesMahr`. Counts only where the persona
   * pays the mahr; omitted is false (the mahr outside the budget, C1).
   */
  budgetIncludesMahr?: boolean;
  /**
   * D174-1: the plan's wedding day, as the caller read the plan through the
   * planning contract (`PlanReadPort`). Omitted or null: none set, and the
   * money has one horizon (F7).
   */
  weddingDate?: Date | null;
  /** A contributor's own costs and items; null reads the whole plan. */
  scope: {
    costIds: readonly string[];
    categoryIds: readonly string[];
  } | null;
  /** V1 checklist 4.10: another account's private costs count nowhere. */
  readerUserId: string;
  /** Funding (and the bride's mahr, which is funding) is the owner's only. */
  fundingVisible: boolean;
  now?: Date;
}

export type MoneyWarningType =
  | 'BUDGET_EXCEEDED'
  | 'CATEGORY_EXCEEDED'
  | 'PAYMENT_SCHEDULE_OVERDUE'
  | 'PAYMENT_SCHEDULE_DUE_SOON'
  | 'FUNDING_SHORTFALL'
  | 'LOAN_REPAYMENT_OVERDUE';

export interface MoneyPicture {
  /**
   * The wedding budget (C1): WEDDING items, the mahr outside it unless the
   * groom counts it inside (D114, `includesMahr`).
   */
  budget: {
    total: string | null;
    /** D114: the mahr counts against the budget (only on a plan that pays it). */
    includesMahr: boolean;
    /**
     * D170 (MODEL R4): «ميزانية التجهيزات», never with the mahr; null without
     * a budget, and while the mahr inside it is not agreed yet.
     */
    prepBudget: string | null;
    /** «ميزانية الزواج»: the prep budget and the mahr; null while either is unknown. */
    marriageBudget: string | null;
    allocated: string;
    /** «غير موزّع» (R5): the prep budget less the allocations; null while it is unknown. */
    unallocated: string | null;
    /** The wedding agreements, and the mahr's when inside (D114). */
    confirmedCost: string;
    paid: string;
    /** D59: of `paid`, what the owner's own money paid. */
    paidByOwner: string;
    /** D59: of `paid`, what others paid for the owner. */
    paidByOthers: string;
    outstanding: string;
    /** The wedding agreements, never the mahr's, in both modes (RA-MO-147). */
    count: number;
    /** @deprecated Kept for apps before contract 2: `expected.prepLeft` is the figure. */
    remaining: string | null;
  };
  /** Every live agreement, the mahr's included. */
  costs: {
    total: string;
    paid: string;
    /** «دفعت أنت»: his money, and payments he answered «نفس المال» (R8). */
    paidByOwner: string;
    /** «دفع عنك غيرك». */
    paidByOthers: string;
    /** «منها على اتفاق ملغى» (R1): his money paid on agreements cancelled since. */
    paidOnCancelled: string;
    /** Each agreement's rest, never below zero. */
    outstanding: string;
    count: number;
  };
  paymentSchedules: {
    totalCount: number;
    upcomingCount: number;
    overdueCount: number;
    paidCount: number;
    next: {
      id: string;
      weddingCostId: string;
      costTitle: string | null;
      amount: string;
      dueDate: Date;
      status: PaymentScheduleStatus;
      isOverdue: boolean;
    } | null;
  };
  categories: Array<{
    categoryId: string;
    name: string;
    kind: BudgetCategoryKind;
    allocatedAmount: string | null;
    confirmedCost: string;
    paid: string;
    outstanding: string;
    remainingAllocation: string | null;
    /** D109: the owner's own estimate of the item. */
    estimatedAmount: string | null;
    /** The estimate the rules use: his, else the allocation. */
    estimate: string | null;
    estimateSource: 'ESTIMATE' | 'ALLOCATION' | null;
    /** D105: agreements plus the estimate no agreement settled yet. */
    expectedCost: string;
    estimateLeft: string;
    /** An agreement or an estimate covers the whole item (or it is not needed). */
    costKnown: boolean;
    costsCount: number;
    paymentSchedulesCount: number;
    /** D105: expected above the allocation; null without an allocation. */
    overBudget: boolean | null;
    /** The owner's answer to the home suggesting it: «ما أحتاجها» or «بعدين». */
    suggestion: 'NOT_NEEDED' | 'LATER' | null;
    /** Until when «بعدين» keeps it off the home. */
    suggestionUntil: Date | null;
    /** The answer keeps it off the home now (finance's one rule). */
    suggestionHidden: boolean;
  }>;
  /** D105, D109: what the wedding is expected to cost (the mahr apart, C1). */
  expected: {
    wedding: MoneyExpectedTotals;
    mahr: MoneyExpectedTotals;
    /** The whole wedding, the mahr with it. */
    total: string;
    /**
     * @deprecated Kept for apps before contract 2: the budget less the
     * wedding items' expected cost, and the mahr's when it counts inside the
     * budget (D114); null without a budget. `prepLeft` is the figure (D170).
     */
    budgetLeft: string | null;
    /** «تحت الميزانية بـ / فوقها بـ» (R4): the prep budget less its expected cost. */
    prepLeft: string | null;
  };
  /** D102, D174-1: what is left to pay, and on whom. */
  outstanding: {
    total: string;
    /** «كل ما عليك» (D59): his agreements, shared ones, and the whole mahr he pays. */
    owner: string;
    /** Of `owner`, the mahr. */
    ownerMahr: string;
    /** «عليك حتى العرس» (R2). */
    ownerByWedding: string;
    /** «عليك بعد العرس»: the rest of `owner` (the deferred mahr after it or with no day). */
    ownerAfterWedding: string;
    /** On the family and the other side. */
    others: string;
  };
  /** D102, D106: everything still to pay, one line each. */
  obligations: MoneyObligation[];
  /** D102: the wedding's dues by month; loans are not in it. */
  duesByMonth: {
    months: Array<{ month: string } & MoneyBucket>;
    overdue: MoneyBucket;
    undated: MoneyBucket;
  };
  /** D103: the owner's money against what is on him, on its days. Owner only. */
  coverage: MoneyCoverage | null;
  /** D108: the family, person by person. Owner only. */
  family: Array<{
    name: string | null;
    payer: CostPayer | null;
    gave: string;
    promised: string;
    paid: string;
    left: string;
    costsCount: number;
  }> | null;
  /** The plan's mahr, or null before it is recorded or for a reader who may not see it. */
  mahr: MahrPicture | null;
  /** G14: who pays what, by each agreement's payer; D59: whose money it is. */
  payers: Array<{
    payer: CostPayer | null;
    payerName: string | null;
    ownerMoney: boolean;
    agreed: string;
    paid: string;
    outstanding: string;
    costsCount: number;
  }>;
  /** The owner's money in and in hand; null for anyone else. */
  funding: {
    total: string;
    received: string;
    pledged: string;
    /** What the owner's own money paid on agreements («صرفت»), `costs.paidByOwner`. */
    spent: string;
    /**
     * D104, MODEL R1: received − what his money paid (cancelled agreements
     * included) − loanRepaid, never below zero.
     */
    availableCash: string;
    /** R1: «سجّلت دفعات أكثر مما وصلك بـ»: what «معك» would be below zero. */
    unrecordedSpend: string;
    /**
     * D174-3 (contract 2): what the money in hand lacks by the wedding day,
     * promised money apart (the coverage's `shortfall`); null when it covers.
     */
    shortfall: string | null;
    /** R2, R7: «سُلف تردّها»: planned repayments and what has no plan yet. */
    loanDebt: string;
    /** R7: «بلا مواعيد سداد», loan by loan (in no walk). */
    loanUnplanned: Array<{ sourceId: string; amount: string }>;
    loanTotal: string;
    loanRepaid: string;
    loanOutstanding: string;
    overdueLoanRepayments: number;
    /** Promised money whose expected day passed without it arriving. */
    overduePledges: number;
    nextLoanRepayment: {
      id: string;
      fundingSourceId: string;
      sourceName: string;
      amount: string;
      dueDate: Date;
      isOverdue: boolean;
    } | null;
    sourcesCount: number;
  } | null;
  warnings: Array<{
    type: MoneyWarningType;
    severity: 'WARNING' | 'DANGER';
    categoryId?: string;
    count: number | null;
    amount: string | null;
  }>;
  /**
   * D174-6 (MODEL R8): «قد يكون مكررًا»: a payment someone else made for the
   * owner and family money he recorded as received, of one amount within
   * three days, until he answers «نفس المال؟». Empty for anyone else.
   */
  duplicateSuspects: Array<{ sourceId: string; paymentId: string; amount: string }>;
  /**
   * RA-BE-138 (Q-34 (ب)): the reader's agreements whose booking the
   * provider declined or cancelled. They stay in what was agreed and are
   * named in «يحتاج انتباهك» with «احذف البند؟».
   */
  bookingFellThrough: Array<{
    weddingCostId: string;
    budgetCategoryId: string;
    title: string;
    amount: string;
  }>;
}

export interface MoneyExpectedTotals {
  agreed: string;
  estimateLeft: string;
  expected: string;
  /** Items whose cost is not known yet: no estimate and no whole agreement. */
  unknownCount: number;
}

export interface MoneyBucket {
  amount: string;
  /** Of `amount`, on the owner. */
  ownerAmount: string;
  count: number;
}

export interface MoneyObligation {
  kind: 'DUE' | 'UNDATED' | 'MAHR_DEFERRED' | 'LOAN_REPAYMENT' | 'LOAN_UNPLANNED';
  /**
   * The date (DUE), the agreement (UNDATED), the agreement with `-deferred`
   * (MAHR_DEFERRED, D171), the repayment, or the loan.
   */
  id: string;
  weddingCostId: string | null;
  budgetCategoryId: string | null;
  fundingSourceId: string | null;
  title: string;
  note: string | null;
  /** Still to pay on it now. */
  amount: string;
  /** DUE: as agreed, before partial payments. */
  scheduledAmount: string;
  /** DUE: paid towards it already. */
  paidTowards: string;
  dueDate: Date | null;
  isOverdue: boolean;
  remindAt: Date | null;
  rescheduledFrom: Date | null;
  payer: CostPayer | null;
  payerName: string | null;
  ownerMoney: boolean;
  mahr: boolean;
  /**
   * D174-1: BY_WEDDING (on or before the wedding day, a late line today, or
   * an agreement's undated rest), AFTER_WEDDING, or UNDATED_AFTER_WEDDING
   * (the undated deferred mahr, a loan with no repayment days: in no walk).
   */
  horizon: 'BY_WEDDING' | 'AFTER_WEDDING' | 'UNDATED_AFTER_WEDDING';
}

export type MoneyCoverageStepKind =
  | 'DUE'
  | 'MAHR'
  | 'UNDATED'
  | 'MAHR_DEFERRED'
  | 'LOAN_REPAYMENT'
  | 'LOAN_UNPLANNED'
  | 'PLEDGE';

export interface MoneyCoverageShort {
  /** Null: an agreement's undated rest, «قبل العرس». */
  date: Date | null;
  amount: string;
  title: string;
  id: string;
  /** The line's kind (what makes it short: a payment, the deferred mahr, a loan's repayment). */
  kind: MoneyCoverageStepKind;
}

export interface MoneyCoverageRun {
  /** The first line the money does not reach, and by how much that day. */
  firstShort: MoneyCoverageShort | null;
  /** The deepest it falls: what would make everything paid on its day. */
  deepest: MoneyCoverageShort | null;
  /** Left after everything (negative: short by that much). */
  end: string;
}

export interface MoneyCoveragePledge {
  id: string;
  sourceName: string;
  amount: string;
  expectedAt: Date | null;
}

export interface MoneyCoverage {
  /**
   * MODEL R3 (D174, contract 2), the first that holds: NOTHING_DUE (nothing
   * on him, no loan to repay); NOTHING_DUE_BY_WEDDING (nothing before the
   * wedding, something after it); COVERED (the money in hand pays everything
   * on its day through the wedding); COVERED_IF_PLEDGES (only if the promised
   * money arrives on its day); SHORT.
   */
  verdict:
    | 'NOTHING_DUE'
    | 'NOTHING_DUE_BY_WEDDING'
    | 'COVERED'
    | 'COVERED_IF_PLEDGES'
    | 'SHORT';
  cash: string;
  /** Everything on him: his agreements, the whole mahr, his loans. */
  total: string;
  /** The agreements' undated rest on him, taken at the end of the wedding day. */
  undated: string;
  lastDate: Date | null;
  hasLoan: boolean;
  /**
   * Horizon A (D174-1): the money in hand through the wedding day. Its
   * `firstShort` is «أول نقص»: its day (null: «قبل العرس») and what the
   * money lacks at the end of that day.
   */
  withoutPledges: MoneyCoverageRun;
  /** Horizon A with the promised money that has a day still to come. */
  withPledges: MoneyCoverageRun;
  /** Horizon B: the money in hand on through the lines after the wedding. */
  afterWedding: MoneyCoverageRun;
  /** D174-3: «ينقصك», the money in hand only; with SHORT and COVERED_IF_PLEDGES. */
  shortfall: string | null;
  /** With SHORT: what it would lack if the promised money came on its day. */
  shortfallIfPledges: string | null;
  /** «وبعد العرس يصير النقص»: the deepest point after the wedding when deeper than before it. */
  afterWeddingShortfall: MoneyCoverageShort | null;
  /** «يبقى معك بعد آخر دفعة قبل العرس»: with COVERED only. */
  endBeforeWedding: string | null;
  steps: Array<{
    kind: MoneyCoverageStepKind;
    id: string;
    date: Date | null;
    late: boolean;
    title: string;
    note: string | null;
    amount: string;
    inflow: boolean;
    balance: string;
  }>;
  pledgesCounted: MoneyCoveragePledge[];
  pledgesIgnored: Array<MoneyCoveragePledge & { reason: 'NO_DATE' | 'LATE' }>;
  /**
   * MODEL R3: the wedding items' estimates still expected (X), what the money
   * in hand would lack by the wedding if they were agreed (Z), and what
   * would be left after them.
   */
  estimates: { left: string; shortfall: string; endAfter: string };
}
