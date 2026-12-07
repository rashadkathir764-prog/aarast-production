import { Prisma } from "@prisma/client";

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

/** Whether [received] would be over the agreed [price] (none agreed: never). */
export function paidOverPrice(price: Prisma.Decimal | null, received: Prisma.Decimal): boolean {
  return price !== null && received.greaterThan(price);
}

const day = (value: Date) => value.toISOString().slice(0, 10);
const amount = (value: Prisma.Decimal) => value.toNumber();

type OwnBookingRow = {
  id: string;
  eventDate: Date;
  period: string | null;
  startTime: string | null;
  occasion: string;
  clientName: string;
  clientPhone: string | null;
  price: Prisma.Decimal | null;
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
    createdAt: Date;
  }>;
};

export type OwnBookingResponse = ReturnType<typeof toOwnBookingResponse>;

/** His booking as the provider's calendar reads it; amounts as plain numbers. */
export function toOwnBookingResponse(row: OwnBookingRow) {
  const received = row.payments.reduce(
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
    received: amount(received),
    remaining: row.price ? amount(row.price.minus(received)) : null,
    nextDueAmount: row.nextDueAmount ? amount(row.nextDueAmount) : null,
    nextDueDate: row.nextDueDate ? day(row.nextDueDate) : null,
    note: row.note,
    cancelledAt: row.cancelledAt ? row.cancelledAt.toISOString() : null,
    createdAt: row.createdAt.toISOString(),
    payments: [...row.payments]
      .sort((a, b) => a.receiptNo - b.receiptNo)
      .map((payment) => ({
        id: payment.id,
        amount: amount(payment.amount),
        paidOn: day(payment.paidOn),
        receiptNo: payment.receiptNo,
        createdAt: payment.createdAt.toISOString(),
      })),
  };
}
