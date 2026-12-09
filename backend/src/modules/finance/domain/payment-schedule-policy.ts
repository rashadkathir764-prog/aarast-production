import type { Prisma, WeddingCostStatus } from '@prisma/client';
import { conflict, type FinanceViolation, invalid } from './finance-violation';

type Amount = Prisma.Decimal;

// Payment schedules are reminders, not reservations: each schedule is capped
// independently by the cost's outstanding amount when it is written (read
// under the cost's row lock), other pending schedules reserve nothing, and a
// full payment cancels the pending schedules. What a pending schedule asks
// for NOW is one rule, `openAmountsOfAgreement` (money-timeline-policy, D174,
// D171): read over all the agreement's pending dates, earliest first.

/** A schedule's amount, when it is created or edited. */
export function scheduleAmountViolation(
  amount: Amount,
  totalAmount: Amount,
  paidAmount: Amount,
): FinanceViolation | null {
  return amount.gt(totalAmount.minus(paidAmount))
    ? invalid('Payment schedule amount cannot exceed the remaining cost')
    : null;
}

/**
 * D174, D171: a pending date whose open part is 0 (what was paid on the
 * agreement already settles it, earliest first; on the mahr, the advance is
 * paid) asks for nothing. Paying it records nothing: it is refused, as a
 * fully paid agreement is, and the date stays pending, so a payment reversed
 * later opens it again.
 */
export function coveredScheduleViolation(openAmount: Amount): FinanceViolation | null {
  return openAmount.gt(0)
    ? null
    : conflict('The payment date is already covered by what was paid on the agreement');
}

/** A schedule's amount, when it is paid. */
export function scheduledPaymentViolation(
  amount: Amount,
  totalAmount: Amount,
  paidAmount: Amount,
): FinanceViolation | null {
  return amount.gt(totalAmount.minus(paidAmount))
    ? invalid('Scheduled payment exceeds the remaining cost')
    : null;
}

/** Whether a cost reaching `status` cancels its pending schedules. */
export function schedulesToCancelOnStatus(status: WeddingCostStatus): boolean {
  return status === 'PAID';
}

/**
 * D106: a reminder day of its own is between today and the due day (days in
 * Riyadh, D11). It moves the reminder only; the due day stays.
 */
export function remindDayViolation(
  remindDay: string,
  today: string,
  dueDay: string,
): FinanceViolation | null {
  return remindDay < today || remindDay > dueDay
    ? invalid('The reminder day must be between today and the due day')
    : null;
}
