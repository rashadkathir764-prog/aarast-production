import type { Prisma } from '@prisma/client';
import { conflict, type FinanceViolation, invalid } from './finance-violation';

type Amount = Prisma.Decimal;

/**
 * Whose side of the mahr the plan is on (C1, JOURNEY_PROFILE.md): the
 * groom's plan pays it to the bride's family, the bride's plan receives it.
 * A plan without a wedding persona (a helper's plan) has no mahr side.
 */
export type MahrSide = 'PAYS' | 'RECEIVES';

export function mahrSideOf(persona: string | null): MahrSide | null {
  if (persona === 'GROOM') return 'PAYS';
  if (persona === 'BRIDE') return 'RECEIVES';
  return null;
}

/**
 * D114: the mahr counts inside the budget only on a plan that pays it (the
 * groom's) and whose owner chose so. On a plan that receives it, or has no
 * mahr side, the choice is always false.
 */
export function mahrCountsInBudget(
  persona: string | null,
  budgetIncludesMahr: boolean | null | undefined,
): boolean {
  return budgetIncludesMahr === true && mahrSideOf(persona) === 'PAYS';
}

/** D114: the choice is written only on a plan that pays the mahr. */
export function budgetIncludesMahrViolation(
  persona: string | null,
  budgetIncludesMahr: boolean | null | undefined,
): FinanceViolation | null {
  return budgetIncludesMahr === true && mahrSideOf(persona) !== 'PAYS'
    ? invalid('Only the plan that pays the mahr can count it in its budget')
    : null;
}

/**
 * What a06 records: the agreed mahr, what was handed over, and when the rest
 * of its advance is due; and (D171, D174-2) the part agreed as مؤخّر, with
 * its one optional day.
 */
export interface MahrAgreement {
  total: Amount;
  settled: Amount;
  /** When the rest of the advance is handed over; null when nothing is left or no day is set. */
  remainingDueAt: Date | null;
  /** D171: the deferred part (مؤخّر) and its day; null or missing: none. */
  deferred?: { amount: Amount; dueAt: Date | null } | null;
}

/**
 * The agreed mahr is above zero and what was handed over is within it; a
 * deferred part is above zero and within what was not handed over yet
 * (payments settle the advance first, MODEL R6).
 */
export function mahrAgreementViolation(agreement: {
  total: Amount;
  settled: Amount;
  deferred?: { amount: Amount } | null;
}): FinanceViolation | null {
  if (!agreement.total.gt(0)) {
    return invalid('The mahr must be greater than zero');
  }
  if (agreement.settled.lt(0)) {
    return invalid('The handed-over part cannot be negative');
  }
  if (agreement.settled.gt(agreement.total)) {
    return invalid('The handed-over part cannot exceed the mahr');
  }
  if (agreement.deferred) {
    if (!agreement.deferred.amount.gt(0)) {
      return invalid('The deferred part must be greater than zero');
    }
    if (agreement.deferred.amount.gt(agreement.total.minus(agreement.settled))) {
      return invalid('The deferred part cannot exceed what is left of the mahr');
    }
  }
  return null;
}

/**
 * The rest of the mahr's advance (the mahr less what was handed over and its
 * deferred part): nothing left has no due day.
 */
export function mahrRemaining(agreement: MahrAgreement): {
  amount: Amount;
  dueAt: Date | null;
} {
  const amount = agreement.total
    .minus(agreement.settled)
    .minus(agreement.deferred?.amount ?? agreement.total.mul(0));
  return { amount, dueAt: amount.gt(0) ? agreement.remainingDueAt : null };
}

/**
 * C1 (D59): an agreement stays on its side of the wedding budget. Moving it
 * between a wedding item and the mahr item would silently move its money
 * into or out of the budget, so it is refused; the agreement is recorded
 * again in the right item instead.
 */
export function mahrItemMoveViolation(
  fromKind: string,
  toKind: string,
): FinanceViolation | null {
  return fromKind !== toKind
    ? conflict('An agreement cannot move between the mahr and the wedding items')
    : null;
}

/**
 * The mahr as money coming in is the bride's (C1, D59): only a bride's plan
 * holds MAHR funding, and a source keeps the kind it was recorded with on
 * either side of it (the mahr's parts stay the mahr; other money never
 * becomes it).
 */
export function mahrFundingViolation(input: {
  planPersona: string | null;
  /** Null when the source is being created. */
  currentKind: string | null;
  nextKind: string;
}): FinanceViolation | null {
  const touchesMahr = input.nextKind === 'MAHR' || input.currentKind === 'MAHR';
  if (!touchesMahr) return null;
  if (input.currentKind === null) {
    return input.planPersona === 'BRIDE'
      ? null
      : invalid("The mahr is money coming in only on the bride's plan");
  }
  return input.currentKind !== input.nextKind
    ? conflict('A funding source cannot change to or from the mahr')
    : null;
}

/** The plan's mahr as both sides read it (money-summary `mahr`). */
export interface MahrPicture {
  side: MahrSide;
  total: string;
  /** Handed over (groom) or received (bride). */
  settled: string;
  remaining: string;
  /** The earliest day the rest is due (groom) or expected (bride). */
  nextDueAt: Date | null;
  complete: boolean;
  /**
   * D171, D174-2 (MODEL R6): the groom's deferred part as agreed, with its
   * one day (null: none set); null without one, and on the bride's side
   * (hers is a promise among her sources).
   */
  deferred: { amount: string; dueDate: Date | null } | null;
}

export function mahrPicture(
  side: MahrSide,
  total: Amount,
  settled: Amount,
  nextDueAt: Date | null,
  deferred: { amount: Amount; dueDate: Date | null } | null = null,
): MahrPicture {
  const remaining = total.minus(settled);
  return {
    side,
    total: total.toString(),
    settled: settled.toString(),
    remaining: remaining.toString(),
    nextDueAt: remaining.gt(0) ? nextDueAt : null,
    complete: total.gt(0) && !remaining.gt(0),
    deferred: deferred
      ? { amount: deferred.amount.toString(), dueDate: deferred.dueDate }
      : null,
  };
}
