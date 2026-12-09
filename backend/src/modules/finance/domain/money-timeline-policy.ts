import type { Prisma } from '@prisma/client';

type Amount = Prisma.Decimal;

const RIYADH_OFFSET_MS = 3 * 60 * 60 * 1000;

/**
 * The day in Riyadh (D11) a moment falls on, as YYYY-MM-DD: the one rule the
 * money's dates, their reminder days and the reminders' keys agree on
 * (other contexts read it through the finance port).
 */
export function riyadhDay(moment: Date): string {
  return new Date(moment.getTime() + RIYADH_OFFSET_MS).toISOString().slice(0, 10);
}

/** The month in Riyadh a moment falls on, as YYYY-MM. */
export function riyadhMonth(moment: Date): string {
  return riyadhDay(moment).slice(0, 7);
}

const lesser = (a: Amount, b: Amount) => (a.lt(b) ? a : b);
const greater = (a: Amount, b: Amount) => (a.gt(b) ? a : b);

// ---------------------------------------------------------------------------
// What is still to pay (D102, D106)
// ---------------------------------------------------------------------------

export interface TimelineCost {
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
  mahr: boolean;
  /**
   * D171, D174-2 (MODEL R6): on a mahr agreement, the part agreed as مؤخّر
   * and its one optional day. Payments settle the advance first; the dates
   * belong to the advance.
   */
  mahrDeferred?: { amount: Amount; dueDate: Date | null } | null;
}

/**
 * D174-1 (MODEL R2, R3): which side of the wedding a line falls on.
 * BY_WEDDING: dated on or before the wedding day (a late line counts today),
 * or an agreement's undated rest (assumed before the wedding).
 * AFTER_WEDDING: dated after the wedding day.
 * UNDATED_AFTER_WEDDING: a debt that is not due before the wedding and has
 * no day (the undated deferred mahr, a loan with no repayment days): it
 * enters no walk and is said as a line of its own (L3).
 */
export type ObligationHorizon = 'BY_WEDDING' | 'AFTER_WEDDING' | 'UNDATED_AFTER_WEDDING';

/**
 * F7 (D186): the day the walk «حتى العرس» stops at. A plan with no wedding
 * day, or whose wedding day has passed, has one horizon: every dated line is
 * counted in the verdict (the cautious reading: nothing is left out of «هل
 * يكفي؟» for want of a day).
 */
export function weddingCutoff(weddingDate: Date | null | undefined, today: Date): string | null {
  if (!weddingDate) return null;
  const wedding = riyadhDay(weddingDate);
  return wedding < riyadhDay(today) ? null : wedding;
}

export interface TimelineSchedule {
  id: string;
  weddingCostId: string;
  /** Its amount now: a partial payment lowered it (D106). */
  amount: Amount;
  dueDate: Date;
  status: 'PENDING' | 'PAID' | 'CANCELLED';
  note: string | null;
  remindAt: Date | null;
  rescheduledFrom: Date | null;
  /** What live partial payments took off it (D106): amount + this = as agreed. */
  partlyPaid: Amount;
  createdAt: Date;
}

export interface TimelineRepayment {
  id: string;
  amount: Amount;
  dueDate: Date | null;
  status: 'PLANNED' | 'PAID' | 'CANCELLED';
  note: string | null;
}

export interface TimelineSource {
  id: string;
  kind: string;
  sourceName: string;
  amount: Amount;
  status: 'RECEIVED' | 'PLEDGED';
  expectedAt: Date | null;
  repayments: readonly TimelineRepayment[];
}

export type ObligationKind =
  | 'DUE'
  | 'UNDATED'
  | 'MAHR_DEFERRED'
  | 'LOAN_REPAYMENT'
  | 'LOAN_UNPLANNED';

export interface Obligation {
  kind: ObligationKind;
  /**
   * The schedule (DUE), the agreement (UNDATED), the agreement with
   * `-deferred` (MAHR_DEFERRED), the repayment, or the loan (LOAN_UNPLANNED).
   */
  id: string;
  weddingCostId: string | null;
  budgetCategoryId: string | null;
  fundingSourceId: string | null;
  title: string;
  note: string | null;
  /** What is still to pay on it now. */
  amount: Amount;
  /** DUE: the date's amount as agreed, before partial payments (D106). */
  scheduledAmount: Amount;
  /** DUE: what was already paid towards it (partial payments). */
  paidTowards: Amount;
  dueDate: Date | null;
  isOverdue: boolean;
  remindAt: Date | null;
  rescheduledFrom: Date | null;
  payer: string | null;
  payerName: string | null;
  /** On the owner (D59): his agreements, and his loans. */
  ownerMoney: boolean;
  mahr: boolean;
  /** D174-1: before or after the wedding, or after it with no day. */
  horizon: ObligationHorizon;
}

/**
 * The open part of each pending date of one agreement (RA-BE-53): dates are
 * reminders, not reservations, so together they never ask for more than the
 * agreement still owes. D174 (MODEL R2, critique L5): when the pending dates
 * add up to more than is still owed (a payment recorded without its date, or
 * dates that were set above the agreement), the excess comes off the
 * earliest dates first: money paid settles what fell due first.
 */
export function openScheduleAmounts(
  cost: Pick<TimelineCost, 'totalAmount' | 'paid'>,
  schedules: readonly Pick<TimelineSchedule, 'id' | 'amount' | 'dueDate' | 'status' | 'createdAt'>[],
): Map<string, Amount> {
  const pending = schedules
    .filter((schedule) => schedule.status === 'PENDING')
    .sort(
      (a, b) =>
        a.dueDate.getTime() - b.dueDate.getTime() ||
        a.createdAt.getTime() - b.createdAt.getTime() ||
        a.id.localeCompare(b.id),
    );
  const ZERO = cost.totalAmount.mul(0);
  const owed = cost.totalAmount.minus(cost.paid);
  const scheduled = pending.reduce((sum, schedule) => sum.plus(schedule.amount), ZERO);
  let excess = scheduled.minus(owed.gt(0) ? owed : ZERO);
  const open = new Map<string, Amount>();
  for (const schedule of pending) {
    const cut = excess.gt(0) ? (excess.lt(schedule.amount) ? excess : schedule.amount) : ZERO;
    excess = excess.minus(cut);
    open.set(schedule.id, schedule.amount.minus(cut));
  }
  return open;
}

/**
 * D171 (MODEL R6): the part of an agreement its dates are for. On the mahr
 * the deferred part is apart (it has its own one day), so the dates are the
 * advance's: the mahr less its deferred part. Any other agreement (no
 * deferred part): its whole amount.
 */
export function scheduledPartOf(
  totalAmount: Amount,
  deferredAmount: Amount | null | undefined,
): Amount {
  if (!deferredAmount || !deferredAmount.gt(0)) return totalAmount;
  return totalAmount.minus(lesser(deferredAmount, totalAmount));
}

/**
 * The one rule for what each pending date of one agreement asks for now
 * (D174, MODEL R2, critique L5; D171): `openScheduleAmounts` over ALL the
 * agreement's pending dates, against the advance on the mahr. The money tab,
 * the home, the reminders, the schedule answers, paying a date and the money
 * picture all read it; a date left with 0 is no payment to make.
 */
export function openAmountsOfAgreement(
  cost: { totalAmount: Amount; paid: Amount; mahrDeferredAmount?: Amount | null },
  schedules: readonly Pick<TimelineSchedule, 'id' | 'amount' | 'dueDate' | 'status' | 'createdAt'>[],
): Map<string, Amount> {
  return openScheduleAmounts(
    { totalAmount: scheduledPartOf(cost.totalAmount, cost.mahrDeferredAmount), paid: cost.paid },
    schedules,
  );
}

/**
 * Everything still to pay, one line each: every pending date (its open part),
 * the undated rest of each agreement, the mahr's deferred part (D171), and
 * (for the owner, whose loans they are) each planned loan repayment and the
 * part of a loan with no plan yet. A promised loan is owed only once it
 * arrived (G33). Dated lines first by day, undated after. Each line says on
 * which side of the wedding it falls (D174-1, `weddingCutoff`).
 */
export function listObligations(input: {
  costs: readonly TimelineCost[];
  schedules: readonly TimelineSchedule[];
  sources: readonly TimelineSource[] | null;
  today: Date;
  zero: Amount;
  /** The plan's wedding day; null or missing: one horizon (F7). */
  weddingDate?: Date | null;
}): Obligation[] {
  const { today } = input;
  const ZERO = input.zero;
  const cutoff = weddingCutoff(input.weddingDate, today);
  const out: Array<Omit<Obligation, 'horizon'>> = [];
  const schedulesByCost = new Map<string, TimelineSchedule[]>();
  for (const schedule of input.schedules) {
    const list = schedulesByCost.get(schedule.weddingCostId) ?? [];
    list.push(schedule);
    schedulesByCost.set(schedule.weddingCostId, list);
  }
  for (const cost of input.costs) {
    const schedules = schedulesByCost.get(cost.id) ?? [];
    // D171 (MODEL R6): the deferred part is apart; payments settle the
    // advance first, and the dates are the advance's.
    const mahrDeferredAmount = cost.mahr ? (cost.mahrDeferred?.amount ?? null) : null;
    const advance = scheduledPartOf(cost.totalAmount, mahrDeferredAmount);
    const deferredAgreed = cost.totalAmount.minus(advance);
    const paidBeyondAdvance = greater(cost.paid.minus(advance), ZERO);
    const deferredLeft = greater(deferredAgreed.minus(paidBeyondAdvance), ZERO);
    const open = openAmountsOfAgreement(
      { totalAmount: cost.totalAmount, paid: cost.paid, mahrDeferredAmount },
      schedules,
    );
    const base = {
      weddingCostId: cost.id,
      budgetCategoryId: cost.budgetCategoryId,
      fundingSourceId: null,
      title: cost.title,
      payer: cost.payer,
      payerName: cost.payerName,
      ownerMoney: cost.ownerMoney,
      mahr: cost.mahr,
    };
    let dated = ZERO;
    for (const schedule of schedules) {
      const amount = open.get(schedule.id);
      if (!amount || amount.lte(0)) continue;
      dated = dated.plus(amount);
      out.push({
        ...base,
        kind: 'DUE',
        id: schedule.id,
        note: schedule.note,
        amount,
        scheduledAmount: schedule.amount.plus(schedule.partlyPaid),
        paidTowards: schedule.partlyPaid,
        dueDate: schedule.dueDate,
        isOverdue: schedule.dueDate < today,
        remindAt: schedule.remindAt,
        rescheduledFrom: schedule.rescheduledFrom,
      });
    }
    const rest = advance.minus(cost.paid).minus(dated);
    if (rest.gt(0)) {
      out.push({
        ...base,
        kind: 'UNDATED',
        id: cost.id,
        note: null,
        amount: rest,
        scheduledAmount: rest,
        paidTowards: ZERO,
        dueDate: null,
        isOverdue: false,
        remindAt: null,
        rescheduledFrom: null,
      });
    }
    if (deferredLeft.gt(0)) {
      const dueDate = cost.mahrDeferred?.dueDate ?? null;
      out.push({
        ...base,
        kind: 'MAHR_DEFERRED',
        id: `${cost.id}-deferred`,
        note: null,
        amount: deferredLeft,
        scheduledAmount: deferredAgreed,
        paidTowards: deferredAgreed.minus(deferredLeft),
        dueDate,
        isOverdue: dueDate !== null && dueDate < today,
        remindAt: null,
        rescheduledFrom: null,
      });
    }
  }
  for (const source of input.sources ?? []) {
    if (source.kind !== 'LOAN' || source.status !== 'RECEIVED') continue;
    out.push(...loanObligations(source, today, ZERO));
  }
  return sortByDay(
    out.map((line) => ({ ...line, horizon: horizonOf(line, today, cutoff) })),
    (line) => line.dueDate,
  );
}

/** D174-1: the side of the wedding a line falls on (see `ObligationHorizon`). */
function horizonOf(
  line: Pick<Obligation, 'kind' | 'dueDate'>,
  today: Date,
  cutoff: string | null,
): ObligationHorizon {
  if (line.kind === 'UNDATED') return 'BY_WEDDING';
  if (line.kind === 'LOAN_UNPLANNED' || line.dueDate === null) return 'UNDATED_AFTER_WEDDING';
  if (cutoff === null) return 'BY_WEDDING';
  const due = riyadhDay(line.dueDate);
  const counted = due < riyadhDay(today) ? riyadhDay(today) : due;
  return counted <= cutoff ? 'BY_WEDDING' : 'AFTER_WEDDING';
}

function loanObligations(
  source: TimelineSource,
  today: Date,
  ZERO: Amount,
): Array<Omit<Obligation, 'horizon'>> {
  const out: Array<Omit<Obligation, 'horizon'>> = [];
  let repaid = ZERO;
  let planned = ZERO;
  for (const repayment of source.repayments) {
    if (repayment.status === 'PAID') {
      repaid = repaid.plus(repayment.amount);
      continue;
    }
    if (repayment.status !== 'PLANNED') continue;
    planned = planned.plus(repayment.amount);
    out.push({
      kind: 'LOAN_REPAYMENT',
      id: repayment.id,
      weddingCostId: null,
      budgetCategoryId: null,
      fundingSourceId: source.id,
      title: source.sourceName,
      note: repayment.note,
      amount: repayment.amount,
      scheduledAmount: repayment.amount,
      paidTowards: ZERO,
      dueDate: repayment.dueDate,
      isOverdue: repayment.dueDate !== null && repayment.dueDate < today,
      remindAt: null,
      rescheduledFrom: null,
      payer: null,
      payerName: null,
      ownerMoney: true,
      mahr: false,
    });
  }
  const unplanned = source.amount.minus(repaid).minus(planned);
  if (unplanned.gt(0)) {
    out.push({
      kind: 'LOAN_UNPLANNED',
      id: source.id,
      weddingCostId: null,
      budgetCategoryId: null,
      fundingSourceId: source.id,
      title: source.sourceName,
      note: null,
      amount: unplanned,
      scheduledAmount: unplanned,
      paidTowards: ZERO,
      dueDate: null,
      isOverdue: false,
      remindAt: null,
      rescheduledFrom: null,
      payer: null,
      payerName: null,
      ownerMoney: true,
      mahr: false,
    });
  }
  return out;
}

/** Stable: by Riyadh day, undated last; the input order breaks ties. */
function sortByDay<T>(rows: readonly T[], dayOf: (row: T) => Date | null): T[] {
  return rows
    .map((row, index) => ({ row, index, day: dayOf(row) }))
    .sort((a, b) => {
      if (a.day === null || b.day === null) {
        return (a.day === null ? 1 : 0) - (b.day === null ? 1 : 0) || a.index - b.index;
      }
      const ak = riyadhDay(a.day);
      const bk = riyadhDay(b.day);
      return ak < bk ? -1 : ak > bk ? 1 : a.index - b.index;
    })
    .map((entry) => entry.row);
}

// ---------------------------------------------------------------------------
// The wedding's dues by month (D102): loans are not wedding dues.
// ---------------------------------------------------------------------------

export interface MonthTotal {
  month: string;
  amount: Amount;
  ownerAmount: Amount;
  count: number;
}

export interface DuesByMonth {
  months: MonthTotal[];
  overdue: { amount: Amount; ownerAmount: Amount; count: number };
  undated: { amount: Amount; ownerAmount: Amount; count: number };
}

export function weddingDuesByMonth(
  obligations: readonly Obligation[],
  zero: Amount,
): DuesByMonth {
  const ZERO = zero;
  const months = new Map<string, MonthTotal>();
  const overdue = { amount: ZERO, ownerAmount: ZERO, count: 0 };
  const undated = { amount: ZERO, ownerAmount: ZERO, count: 0 };
  const add = (bucket: { amount: Amount; ownerAmount: Amount; count: number }, line: Obligation) => {
    bucket.amount = bucket.amount.plus(line.amount);
    if (line.ownerMoney) bucket.ownerAmount = bucket.ownerAmount.plus(line.amount);
    bucket.count += 1;
  };
  for (const line of obligations) {
    // Loans are not wedding dues (D102); the undated deferred mahr is its
    // own line, after the wedding with no day (D171).
    if (line.kind === 'LOAN_REPAYMENT' || line.kind === 'LOAN_UNPLANNED') continue;
    if (line.horizon === 'UNDATED_AFTER_WEDDING') continue;
    if (line.dueDate === null) {
      add(undated, line);
      continue;
    }
    if (line.isOverdue) {
      add(overdue, line);
      continue;
    }
    const key = riyadhMonth(line.dueDate);
    const bucket = months.get(key) ?? { month: key, amount: ZERO, ownerAmount: ZERO, count: 0 };
    add(bucket, line);
    months.set(key, bucket);
  }
  return {
    months: [...months.values()].sort((a, b) => (a.month < b.month ? -1 : 1)),
    overdue,
    undated,
  };
}

// ---------------------------------------------------------------------------
// Will the owner's money cover what is on him, in time? (D103, D104)
// ---------------------------------------------------------------------------

export type CoverageStepKind =
  | 'DUE'
  | 'MAHR'
  | 'UNDATED'
  | 'MAHR_DEFERRED'
  | 'LOAN_REPAYMENT'
  | 'LOAN_UNPLANNED'
  | 'PLEDGE';

export interface CoverageStep {
  kind: CoverageStepKind;
  /** The obligation's or the pledge's id. */
  id: string;
  /**
   * The day it counts on: a late line counts today. Null: an agreement's
   * undated rest, taken at the end of the wedding day («قبل العرس»; after
   * every dated line when the plan has one horizon, F7).
   */
  date: Date | null;
  /** The line was due before today (it counts today). */
  late: boolean;
  title: string;
  note: string | null;
  amount: Amount;
  /** In (a pledge arriving) or out. */
  inflow: boolean;
  /** What is left after it. */
  balance: Amount;
}

/** Where the money first or most falls short in a walk, and on which line. */
export interface CoverageShort {
  /** Null: an undated rest, «قبل العرس». */
  date: Date | null;
  amount: Amount;
  title: string;
  id: string;
  kind: CoverageStepKind;
}

export interface CoverageRun {
  steps: CoverageStep[];
  /**
   * The first line the money does not reach, and by how much the money is
   * short at the end of that day's payments (MODEL R3, U1: not the total).
   */
  firstShort: CoverageShort | null;
  /**
   * The deepest the money falls below zero, and on which line: what is
   * needed beyond it for everything to be paid on its day. Null: it never does.
   */
  deepest: CoverageShort | null;
  /** What is left after everything (negative: short by that much in all). */
  end: Amount;
}

export interface CoveragePledge {
  id: string;
  sourceName: string;
  amount: Amount;
  expectedAt: Date | null;
}

export type CoverageVerdict =
  | 'NOTHING_DUE'
  | 'NOTHING_DUE_BY_WEDDING'
  | 'COVERED'
  | 'COVERED_IF_PLEDGES'
  | 'SHORT';

export interface Coverage {
  /** The one verdict every screen and the assistant say (MODEL R3). */
  verdict: CoverageVerdict;
  /** «معك» now (D104). */
  cash: Amount;
  /** Everything on the owner: his share, the mahr with it, his loans. */
  total: Amount;
  /** The agreements' undated rest on him, taken at the end of the wedding day. */
  undated: Amount;
  /** The last dated line on him that a walk counts. */
  lastDate: Date | null;
  hasLoan: boolean;
  /** D174-1 horizon A: the money in hand, through the wedding day. */
  horizonA: CoverageRun;
  /** Horizon B: the money in hand, on through every dated line after the wedding. */
  horizonB: CoverageRun;
  /** Horizon A with the promised money that has a day still to come (D174-3). */
  pledgeA: CoverageRun;
  /**
   * D174-3: «ينقصك»: what the money in hand lacks by the wedding, said with
   * SHORT and COVERED_IF_PLEDGES; null otherwise.
   */
  shortfall: Amount | null;
  /** With SHORT: what it would lack if the promised money came on its day. */
  shortfallIfPledges: Amount | null;
  /**
   * «وبعد العرس يصير النقص»: when the walk after the wedding falls deeper
   * than before it, the deepest point after it (cumulative, with its day and
   * line); null otherwise.
   */
  afterWeddingShortfall: CoverageShort | null;
  /** «يبقى معك بعد آخر دفعة قبل العرس»: said with COVERED only. */
  endBeforeWedding: Amount | null;
  /** «بقي في تقديراتك» (X): the wedding items' estimates no agreement settled. */
  estimatesLeft: Amount;
  /** Z: what the money in hand would lack by the wedding if X were agreed. */
  shortfallIfEstimates: Amount;
  /** X − end of horizon A: what would be left after the estimates. */
  endAfterEstimates: Amount;
  pledgesCounted: CoveragePledge[];
  /** Promised money left out: no day, or its day passed. */
  pledgesIgnored: Array<CoveragePledge & { reason: 'NO_DATE' | 'LATE' }>;
}

/** A line of a walk before it is walked, with the order it is walked in. */
interface WalkLine extends CoverageStep {
  /** The day it counts on (YYYY-MM-DD); the end of the walk for an undated rest with no wedding day. */
  at: string;
  /** On one day: what goes out, then what comes in, then the undated rest (MODEL R3, T4, T16). */
  stage: 0 | 1 | 2;
}

const END_OF_WALK = '9999-12-31';

/**
 * D103 as D174 amends it (MODEL R3). Starting from «معك», take off everything
 * on the owner on its day: his share of the agreements, the mahr with it (its
 * deferred part on its own day, D171), and his loans' planned repayments. A
 * late line counts today. An agreement's undated rest is taken at the end of
 * the wedding day; a debt after the wedding with no day (the undated deferred
 * mahr, a loan with no repayment days) enters no walk (L3). On one day, what
 * goes out is counted before what comes in (the cautious order).
 *
 * Horizon A stops at the wedding day, horizon B goes on after it; with no
 * wedding day (or one passed) they are one (F7, `weddingCutoff`). «ينقصك» is
 * the money in hand alone (D174-3); promised money with a day still to come
 * is a condition, walked apart (a promised loan brings its repayments with
 * it). What is on the family is not his, and the estimates are an «if»
 * (Z), so neither is in the verdict.
 */
export function coverageOf(input: {
  cash: Amount;
  obligations: readonly Obligation[];
  sources: readonly TimelineSource[];
  today: Date;
  /** The plan's wedding day; null or missing: one horizon (F7). */
  weddingDate?: Date | null;
  /** X: the wedding items' estimates no agreement settled (D105). */
  estimatesLeft?: Amount;
}): Coverage {
  const { today } = input;
  const ZERO = input.cash.mul(0);
  const cutoff = weddingCutoff(input.weddingDate, today);
  const owner = input.obligations.filter((line) => line.ownerMoney);
  const walked = owner.filter((line) => line.horizon !== 'UNDATED_AFTER_WEDDING');
  const outflows: WalkLine[] = walked.map((line) => outflow(line, today, cutoff, ZERO));
  const counted: Array<{ source: TimelineSource; pledge: CoveragePledge }> = [];
  const ignored: Coverage['pledgesIgnored'] = [];
  for (const source of input.sources) {
    if (source.status !== 'PLEDGED') continue;
    const pledge = {
      id: source.id,
      sourceName: source.sourceName,
      amount: source.amount,
      expectedAt: source.expectedAt,
    };
    if (source.expectedAt === null) ignored.push({ ...pledge, reason: 'NO_DATE' });
    else if (source.expectedAt < today) ignored.push({ ...pledge, reason: 'LATE' });
    else counted.push({ source, pledge });
  }
  const pledgeLines: WalkLine[] = [];
  for (const { source, pledge } of counted) {
    pledgeLines.push({
      kind: 'PLEDGE',
      id: pledge.id,
      date: pledge.expectedAt,
      at: riyadhDay(pledge.expectedAt as Date),
      stage: 1,
      late: false,
      title: pledge.sourceName,
      note: null,
      amount: pledge.amount,
      inflow: true,
      balance: ZERO,
    });
    if (source.kind === 'LOAN') {
      for (const line of loanObligations({ ...source, status: 'RECEIVED' }, today, ZERO)) {
        // Its repayments with a day; one with no day is after the wedding
        // with no day, in no walk (L3).
        if (line.kind !== 'LOAN_REPAYMENT' || line.dueDate === null) continue;
        pledgeLines.push(outflow({ ...line, horizon: 'BY_WEDDING' }, today, cutoff, ZERO));
      }
    }
  }
  const byWedding = (line: WalkLine) => cutoff === null || line.at <= cutoff;
  const linesA = outflows.filter(byWedding);
  const horizonA = run(input.cash, linesA);
  const horizonB = run(input.cash, outflows);
  const pledgeA = run(input.cash, [...linesA, ...pledgeLines.filter(byWedding)]);
  const estimatesLeft = input.estimatesLeft ?? ZERO;
  const withEstimates = run(
    input.cash,
    estimatesLeft.gt(0)
      ? [
          ...linesA,
          {
            kind: 'UNDATED',
            id: 'estimates',
            date: null,
            at: cutoff ?? END_OF_WALK,
            stage: 2,
            late: false,
            title: '',
            note: null,
            amount: estimatesLeft,
            inflow: false,
            balance: ZERO,
          },
        ]
      : linesA,
  );

  const sum = (rows: readonly Obligation[]) =>
    rows.reduce((total, line) => total.plus(line.amount), ZERO);
  const agreements = owner.filter((line) => line.fundingSourceId === null);
  const owedTotal = sum(agreements);
  const owedByWedding = sum(agreements.filter((line) => line.horizon === 'BY_WEDDING'));
  const loanDebt = sum(owner.filter((line) => line.fundingSourceId !== null));
  const repaymentByWedding = owner.some(
    (line) => line.kind === 'LOAN_REPAYMENT' && line.horizon === 'BY_WEDDING',
  );
  // MODEL R3: the first condition that holds decides (critique L12).
  const verdict: CoverageVerdict =
    owedTotal.lte(0) && loanDebt.lte(0)
      ? 'NOTHING_DUE'
      : owedByWedding.lte(0) && !repaymentByWedding
        ? 'NOTHING_DUE_BY_WEDDING'
        : horizonA.deepest === null
          ? 'COVERED'
          : pledgeA.deepest === null
            ? 'COVERED_IF_PLEDGES'
            : 'SHORT';
  const deeper = (walk: CoverageRun) => walk.deepest?.amount ?? ZERO;
  const dated = outflows.filter((line) => line.date !== null).map((line) => line.date as Date);
  return {
    verdict,
    cash: input.cash,
    total: sum(owner),
    undated: sum(owner.filter((line) => line.kind === 'UNDATED')),
    lastDate: dated.length
      ? dated.reduce((last, day) => (day > last ? day : last))
      : null,
    hasLoan: owner.some(
      (line) => line.kind === 'LOAN_REPAYMENT' || line.kind === 'LOAN_UNPLANNED',
    ),
    horizonA,
    horizonB,
    pledgeA,
    shortfall:
      verdict === 'SHORT' || verdict === 'COVERED_IF_PLEDGES' ? deeper(horizonA) : null,
    shortfallIfPledges: verdict === 'SHORT' ? deeper(pledgeA) : null,
    afterWeddingShortfall: deeper(horizonB).gt(deeper(horizonA)) ? horizonB.deepest : null,
    endBeforeWedding: verdict === 'COVERED' ? horizonA.end : null,
    estimatesLeft,
    shortfallIfEstimates: deeper(withEstimates),
    endAfterEstimates: horizonA.end.minus(estimatesLeft),
    pledgesCounted: counted.map((entry) => entry.pledge),
    pledgesIgnored: ignored,
  };
}

function outflow(
  line: Obligation,
  today: Date,
  cutoff: string | null,
  ZERO: Amount,
): WalkLine {
  const late = line.dueDate !== null && line.dueDate < today;
  const date = line.dueDate === null ? null : late ? today : line.dueDate;
  return {
    kind: line.kind === 'DUE' ? (line.mahr ? 'MAHR' : 'DUE') : line.kind,
    id: line.id,
    date,
    // An undated rest at the end of the wedding day (T4); with one
    // horizon, after every dated line.
    at: date === null ? (cutoff ?? END_OF_WALK) : riyadhDay(date),
    stage: date === null ? 2 : 0,
    late,
    title: line.title,
    note: line.note,
    amount: line.amount,
    inflow: false,
    balance: ZERO,
  };
}

function run(cash: Amount, lines: readonly WalkLine[]): CoverageRun {
  const ordered = lines
    .map((line, index) => ({ line, index }))
    .sort(
      (a, b) =>
        (a.line.at < b.line.at ? -1 : a.line.at > b.line.at ? 1 : 0) ||
        a.line.stage - b.line.stage ||
        a.index - b.index,
    )
    .map((entry) => entry.line);
  let balance = cash;
  let firstShort: CoverageShort | null = null;
  let firstShortGroup = '';
  let deepest: CoverageShort | null = null;
  const groupEnd = new Map<string, Amount>();
  const steps: CoverageStep[] = [];
  for (const line of ordered) {
    balance = line.inflow ? balance.plus(line.amount) : balance.minus(line.amount);
    const group = `${line.at}|${line.stage}`;
    groupEnd.set(group, balance);
    if (balance.lt(0)) {
      const short: CoverageShort = {
        date: line.date,
        amount: balance.negated(),
        title: line.title,
        id: line.id,
        kind: line.kind,
      };
      if (firstShort === null) {
        firstShort = short;
        firstShortGroup = group;
      }
      if (deepest === null || short.amount.gt(deepest.amount)) deepest = short;
    }
    steps.push({
      kind: line.kind,
      id: line.id,
      date: line.date,
      late: line.late,
      title: line.title,
      note: line.note,
      amount: line.amount,
      inflow: line.inflow,
      balance,
    });
  }
  // MODEL R3 (U1): the first shortfall is what the money lacks at the end of
  // that day's payments, not after its first line alone.
  if (firstShort !== null) {
    const end = groupEnd.get(firstShortGroup) ?? balance;
    firstShort = { ...firstShort, amount: end.negated() };
  }
  return { steps, firstShort, deepest, end: balance };
}

/** The one verdict every screen and the assistant say (MODEL R3). */
export function coverageVerdict(coverage: Coverage): CoverageVerdict {
  return coverage.verdict;
}

/**
 * D174-3 (amends D103 in this figure only): «ينقصك» is what the money in hand
 * lacks by the wedding, said with SHORT and COVERED_IF_PLEDGES; every screen,
 * warning and the assistant read it here.
 */
export function coverageShortfall(coverage: Coverage): Amount | null {
  return coverage.shortfall;
}
