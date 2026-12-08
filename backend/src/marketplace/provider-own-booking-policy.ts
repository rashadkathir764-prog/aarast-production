import { ForbiddenException } from "@nestjs/common";
import { Prisma, ProviderStatus } from "@prisma/client";

// D189: the provider's own calendar, pure rules only. A booking he took
// outside Aarast, written by him; the payments he received on it, each with a
// receipt number. Aarast records; no money moves through it.

export const OWN_BOOKING_PERIODS = ["MORNING", "AFTERNOON", "EVENING"] as const;
export const OWN_BOOKING_OCCASIONS = ["WEDDING", "MILKA", "ENGAGEMENT", "OTHER"] as const;
/** "HH:mm", 24h. */
export const OWN_BOOKING_TIME_PATTERN = /^([01]\d|2[0-3]):[0-5]\d$/;
/** Digits (Western, Arabic-Indic or Persian), «+» and spaces. */
export const OWN_BOOKING_PHONE_PATTERN = /^[0-9٠-٩۰-۹+ ]*$/;
/** The `numeric(14,2)` columns hold up to 12 whole digits. */
export const OWN_BOOKING_MAX_AMOUNT = 999_999_999_999;
export const RECEIPT_NO_MAX = 999_999;

/** Trimmed text, or null for none or blank. */
export function optionalText(value: string | null | undefined): string | null {
  const trimmed = value?.trim();
  return trimmed ? trimmed : null;
}

/** A phone as written, its digits Western, inner spaces kept single; null for none. */
export function normalizedPhone(value: string | null | undefined): string | null {
  const text = optionalText(value);
  if (!text) return null;
  return text
    .replace(/[٠-٩]/g, (digit) => String(digit.charCodeAt(0) - 0x0660))
    .replace(/[۰-۹]/g, (digit) => String(digit.charCodeAt(0) - 0x06f0))
    .replace(/\s+/g, " ");
}

/** The receipt number a new payment takes: after the last he issued, or his first. */
export function nextReceiptNo(lastIssued: number | null, firstReceiptNo: number): number {
  return lastIssued === null ? firstReceiptNo : lastIssued + 1;
}

/**
 * After a payment of [paid], the next due amount he wrote is met when it is
 * no more than that payment, and then it and its day clear. A smaller payment
 * leaves it as he wrote it: he changes it himself.
 */
export function nextDueMet(nextDueAmount: Prisma.Decimal | null, paid: Prisma.Decimal): boolean {
  return nextDueAmount !== null && nextDueAmount.lessThanOrEqualTo(paid);
}

/**
 * Whether the next due amount he writes is more than is left of the agreed
 * [price] after [received] (none agreed or none written: never). A next
 * payment over what is left can never be paid without paying over the price.
 */
export function nextDueOverRemaining(
  price: Prisma.Decimal | null,
  received: Prisma.Decimal,
  nextDueAmount: Prisma.Decimal | null,
): boolean {
  return price !== null && nextDueAmount !== null && nextDueAmount.greaterThan(price.minus(received));
}

/** Whether [received] would be over the agreed [price] (none agreed: never). */
export function paidOverPrice(price: Prisma.Decimal | null, received: Prisma.Decimal): boolean {
  return price !== null && received.greaterThan(price);
}

const day = (value: Date) => value.toISOString().slice(0, 10);
const amount = (value: Prisma.Decimal) => value.toNumber();

/** What heads his receipts at the moment one is issued. */
export type ReceiptHeader = {
  businessName: string | null;
  phone: string | null;
  address: string | null;
  registration: string | null;
  footer: string | null;
};

/**
 * A receipt as it was issued: its header, the client, the occasion's day,
 * the agreed price and what was left after this payment, in the booking's
 * currency then. A later resend reads this, never the booking as it is now.
 */
export function receiptAsIssued(
  header: ReceiptHeader,
  booking: {
    clientName: string;
    clientPhone: string | null;
    occasion: string;
    eventDate: Date;
    price: Prisma.Decimal | null;
    currency: string;
  },
  receivedAfter: Prisma.Decimal,
) {
  const left = booking.price?.minus(receivedAfter) ?? null;
  return {
    ...header,
    clientName: booking.clientName,
    clientPhone: booking.clientPhone,
    occasion: booking.occasion,
    eventDate: day(booking.eventDate),
    price: booking.price ? amount(booking.price) : null,
    remainingAfter: left === null ? null : Math.max(amount(left), 0),
    currency: booking.currency,
  };
}

export type ReceiptAsIssued = ReturnType<typeof receiptAsIssued>;

type OwnBookingRow = {
  id: string;
  eventDate: Date;
  period: string | null;
  startTime: string | null;
  occasion: string;
  clientName: string;
  clientPhone: string | null;
  price: Prisma.Decimal | null;
  currency: string;
  nextDueAmount: Prisma.Decimal | null;
  nextDueDate: Date | null;
  note: string | null;
  cancelledAt: Date | null;
  createdAt: Date;
  payments: Array<{
    id: string;
    amount: Prisma.Decimal;
    paidOn: Date;
    receiptNo: number;
    currency: string;
    receipt: Prisma.JsonValue | null;
    deletedAt: Date | null;
    createdAt: Date;
  }>;
};

function toPaymentResponse(payment: OwnBookingRow["payments"][number]) {
  return {
    id: payment.id,
    amount: amount(payment.amount),
    paidOn: day(payment.paidOn),
    receiptNo: payment.receiptNo,
    currency: payment.currency,
    receipt: (payment.receipt ?? null) as ReceiptAsIssued | null,
    createdAt: payment.createdAt.toISOString(),
  };
}

export type OwnBookingResponse = ReturnType<typeof toOwnBookingResponse>;

/**
 * D195 (3): a booking's currency changes only while no payment is recorded
 * on it: a receipt already issued names its currency.
 */
export function ownCurrencyChangeRefused(
  current: string,
  next: string | undefined,
  livePayments: number,
): boolean {
  return next !== undefined && next !== current && livePayments > 0;
}

/**
 * His booking as the provider's calendar reads it; amounts as plain numbers,
 * all in the booking's [currency] (D195 (3)). [payments] are the live ones,
 * as before; a payment deleted as a wrong entry is in [deletedPayments] with
 * its own currency and receipt, so its sent receipt can still be read.
 */
export function toOwnBookingResponse(row: OwnBookingRow) {
  const live = row.payments.filter((payment) => payment.deletedAt === null);
  const deleted = row.payments.filter((payment) => payment.deletedAt !== null);
  const received = live.reduce(
    (total, payment) => total.plus(payment.amount),
    new Prisma.Decimal(0),
  );
  return {
    id: row.id,
    eventDate: day(row.eventDate),
    period: row.period,
    startTime: row.startTime,
    occasion: row.occasion,
    clientName: row.clientName,
    clientPhone: row.clientPhone,
    price: row.price ? amount(row.price) : null,
    currency: row.currency,
    received: amount(received),
    remaining: row.price ? amount(row.price.minus(received)) : null,
    nextDueAmount: row.nextDueAmount ? amount(row.nextDueAmount) : null,
    nextDueDate: row.nextDueDate ? day(row.nextDueDate) : null,
    note: row.note,
    cancelledAt: row.cancelledAt ? row.cancelledAt.toISOString() : null,
    createdAt: row.createdAt.toISOString(),
    payments: [...live].sort((a, b) => a.receiptNo - b.receiptNo).map(toPaymentResponse),
    deletedPayments: [...deleted]
      .sort((a, b) => a.receiptNo - b.receiptNo)
      .map((payment) => ({
        ...toPaymentResponse(payment),
        deletedAt: payment.deletedAt!.toISOString(),
      })),
  };
}

/**
 * D189 (owner, 2026-12-08): his own records (the bookings he took outside
 * Aarast, their payments and receipts) are his business tool, apart from
 * the marketplace: he keeps them while he waits for review, while he fixes
 * what the team sent back, and while he is suspended (a stop in the
 * marketplace never locks what he owes or is owed). A refused account
 * writes none. The refusal is the marketplace's own («PROVIDER_NOT_ACTIVE»).
 */
const KEEPS_OWN_RECORDS: ReadonlySet<ProviderStatus> = new Set([
  ProviderStatus.ACTIVE,
  ProviderStatus.PENDING,
  ProviderStatus.NEEDS_CHANGES,
  ProviderStatus.SUSPENDED,
]);

export function assertProviderKeepsOwnRecords(
  provider: { status: ProviderStatus } | null | undefined,
): void {
  if (!provider || !KEEPS_OWN_RECORDS.has(provider.status)) {
    throw new ForbiddenException({
      code: "PROVIDER_NOT_ACTIVE",
      message: "The provider account is not active",
    });
  }
}
