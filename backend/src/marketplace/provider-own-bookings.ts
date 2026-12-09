import { BadRequestException, ConflictException, NotFoundException } from "@nestjs/common";
import { Prisma, type ProviderOwnBookingOccasion, type ProviderOwnBookingPeriod } from "@prisma/client";
import * as ownBookings from "../modules/marketplace/infrastructure/provider-own-booking.repository";
import { OWN_CALENDAR_COPY } from "../shared-kernel/copy/own-calendar.ar";
import { requiredMoneyAmount } from "../shared-kernel/money/money";
import { bookingToday, parseBookingDate } from "./booking-policy";
import type {
  AddOwnPaymentDto,
  CreateOwnBookingDto,
  ReceiptProfileDto,
  UpdateOwnBookingDto,
} from "./dto/own-booking.dto";
import {
  nextDueMet,
  nextDueOverRemaining,
  nextReceiptNo,
  normalizedPhone,
  optionalText,
  ownCurrencyChangeRefused,
  paidOverPrice,
  receiptAsIssued,
  toOwnBookingResponse,
  type OwnBookingResponse,
} from "./provider-own-booking-policy";
import { providerDayUnavailable, providerWorksByPeriod } from "./provider-day-availability";

// D189: the provider's own calendar, orchestrated inside the caller's
// transaction. Every write here runs after the caller took the provider's
// row lock and found him operational, so the day's seats (B-20) and the
// receipt numbers are one reading. Aarast records; no money moves.

type Tx = Prisma.TransactionClient;

function ownBookingError(
  status: "BAD_REQUEST" | "CONFLICT",
  code: string,
  message: string,
): never {
  const body = { statusCode: status === "CONFLICT" ? 409 : 400, code, message };
  throw status === "CONFLICT" ? new ConflictException(body) : new BadRequestException(body);
}

function notFound(): never {
  throw new NotFoundException({
    statusCode: 404,
    code: "OWN_BOOKING_NOT_FOUND",
    message: OWN_CALENDAR_COPY.bookingNotFound,
  });
}

/** A `YYYY-MM-DD` day, any day (a payment's, a due's, a range's end). */
function anyDay(value: string, field: string): Date {
  const day = parseBookingDate(value, null, new Date(0));
  if (typeof day === "string") {
    ownBookingError("BAD_REQUEST", "OWN_BOOKING_INVALID_DATE", `${field} is YYYY-MM-DD`);
  }
  return day;
}

function optionalDay(value: string | null | undefined, field: string): Date | null {
  return value ? anyDay(value, field) : null;
}

/** The day money was received: today when absent, never after today (MONEY-09). */
function receivedOn(value: string | null | undefined, field: string): Date {
  const today = bookingToday();
  const day = optionalDay(value, field) ?? today;
  if (day.getTime() > today.getTime()) {
    ownBookingError("BAD_REQUEST", "OWN_PAYMENT_DATE_IN_FUTURE", OWN_CALENDAR_COPY.paidInFuture);
  }
  return day;
}

/**
 * The booking's day: any real day. A wedding he worked last week is written
 * after it (owner, 2026-12-08: the D189 defects); a past day holds no seat
 * anyone could still take, and a closed or full day refuses it as any day.
 */
function bookableDay(value: string): Date {
  return anyDay(value, "eventDate");
}

function clientName(value: string): string {
  const name = optionalText(value);
  if (!name) {
    ownBookingError("BAD_REQUEST", "OWN_BOOKING_CLIENT_NAME_REQUIRED", OWN_CALENDAR_COPY.clientNameRequired);
  }
  return name;
}

function money(value: number, field: string): Prisma.Decimal {
  return new Prisma.Decimal(requiredMoneyAmount(value, field));
}

function optionalMoney(value: number | null | undefined, field: string): Prisma.Decimal | null {
  return value === undefined || value === null ? null : money(value, field);
}

function paidOverPriceError(): never {
  ownBookingError(
    "BAD_REQUEST",
    "OWN_BOOKING_PAID_OVER_PRICE",
    OWN_CALENDAR_COPY.paidOverPrice,
  );
}

function nextDueOverRemainingError(): never {
  ownBookingError(
    "BAD_REQUEST",
    "OWN_BOOKING_NEXT_DUE_OVER_REMAINING",
    OWN_CALENDAR_COPY.nextDueOverRemaining,
  );
}

/**
 * The day must have a seat for him: not closed, not full (B-20, D189). One
 * who works in two periods names the period, and it needs a seat in it: a
 * morning booking and an evening one share a day (owner, 2026-12-08). An
 * old «AFTERNOON» one holds the whole day.
 */
async function assertDayFree(
  tx: Tx,
  providerId: string,
  day: Date,
  period: ProviderOwnBookingPeriod | null,
  exceptId?: string,
) {
  const byPeriod = await providerWorksByPeriod(tx, providerId);
  if (byPeriod && period !== "MORNING" && period !== "EVENING") {
    ownBookingError("BAD_REQUEST", "OWN_BOOKING_PERIOD_REQUIRED", OWN_CALENDAR_COPY.periodRequired);
  }
  const seat = byPeriod ? (period as "MORNING" | "EVENING") : null;
  const why = await providerDayUnavailable(tx, providerId, day, exceptId, seat);
  if (why === "CLOSED") {
    ownBookingError("CONFLICT", "OWN_BOOKING_DAY_CLOSED", OWN_CALENDAR_COPY.dayClosed);
  }
  if (why === "FULL") {
    if (byPeriod) {
      ownBookingError("CONFLICT", "OWN_BOOKING_PERIOD_FULL", OWN_CALENDAR_COPY.periodFull);
    }
    ownBookingError("CONFLICT", "OWN_BOOKING_DAY_FULL", OWN_CALENDAR_COPY.dayFull);
  }
}

async function readBooking(tx: Tx, providerId: string, id: string): Promise<OwnBookingResponse> {
  const row = await ownBookings.findOwnBooking(tx, providerId, id);
  if (!row) notFound();
  return toOwnBookingResponse(row);
}

/** His booking, when it is his and not cancelled. */
async function liveBooking(tx: Tx, providerId: string, id: string) {
  const row = await ownBookings.findOwnBooking(tx, providerId, id);
  if (!row || row.cancelledAt) notFound();
  return row;
}

type ReceiptProvider = { id: string; businessName: string; phone: string | null };

/**
 * One payment he received: the next receipt number, the booking's currency
 * now, and the receipt as it is issued (its header and what was left after
 * it), kept with the payment for every later resend.
 */
async function issuePayment(
  tx: Tx,
  provider: ReceiptProvider,
  booking: ReceiptBooking & { id: string },
  payment: { amount: Prisma.Decimal; paidOn: Date; receivedAfter: Prisma.Decimal },
  due?: DueChange,
) {
  const header = await readReceiptProfile(tx, provider);
  await ownBookings.createOwnPayment(tx, {
    ...(due
      ? {
          dueChanged: true,
          dueBeforeAmount: due.before.amount?.toString() ?? null,
          dueBeforeDate: due.before.date,
          dueAfterAmount: due.after.amount?.toString() ?? null,
          dueAfterDate: due.after.date,
        }
      : {}),
    bookingId: booking.id,
    providerId: provider.id,
    amount: payment.amount.toString(),
    paidOn: payment.paidOn,
    receiptNo: header.nextReceiptNo,
    currency: booking.currency,
    receipt: receiptAsIssued(
      {
        businessName: header.businessName,
        phone: header.phone,
        address: header.address,
        registration: header.registration,
        footer: header.footer,
      },
      booking,
      payment.receivedAfter,
    ),
  });
}

type ReceiptBooking = Parameters<typeof receiptAsIssued>[1];

/** A booking's next due: how much, on which day. */
interface Due {
  amount: Prisma.Decimal | null;
  date: Date | null;
}

/** What a payment did to the next due: it was [before], it became [after]. */
interface DueChange {
  before: Due;
  after: Due;
}

function sameDue(a: Due, b: Due): boolean {
  const amounts =
    a.amount === null || b.amount === null
      ? a.amount === b.amount
      : a.amount.equals(b.amount);
  return amounts && (a.date?.getTime() ?? null) === (b.date?.getTime() ?? null);
}

/**
 * His bookings from [from] (today when absent) through [to] (open when
 * absent); not cancelled, unless [cancelled] is `include` (his ledger, for
 * the money a cancelled booking kept).
 */
export async function listOwnBookings(
  tx: Tx,
  providerId: string,
  range: { from?: string; to?: string; cancelled?: string },
): Promise<OwnBookingResponse[]> {
  const from = range.from?.trim() ? anyDay(range.from.trim(), "from") : bookingToday();
  const to = range.to?.trim() ? anyDay(range.to.trim(), "to") : null;
  const rows = await ownBookings.listOwnBookings(
    tx,
    providerId,
    from,
    to,
    range.cancelled === "include",
  );
  return rows.map(toOwnBookingResponse);
}

/** One booking of his, a cancelled one too: its payments and receipts stay readable. */
export function readOwnBooking(tx: Tx, providerId: string, id: string) {
  return readBooking(tx, providerId, id);
}

export async function createOwnBooking(
  tx: Tx,
  provider: ReceiptProvider,
  dto: CreateOwnBookingDto,
): Promise<OwnBookingResponse> {
  const providerId = provider.id;
  const eventDate = bookableDay(dto.eventDate);
  const price = optionalMoney(dto.price, "price");
  const deposit = optionalMoney(dto.deposit, "deposit");
  const paidOn = receivedOn(dto.depositPaidOn, "depositPaidOn");
  if (deposit && paidOverPrice(price, deposit)) paidOverPriceError();
  const nextDueAmount = optionalMoney(dto.nextDueAmount, "nextDueAmount");
  if (nextDueOverRemaining(price, deposit ?? new Prisma.Decimal(0), nextDueAmount)) {
    nextDueOverRemainingError();
  }
  const data = {
    eventDate,
    period: (dto.period ?? null) as ProviderOwnBookingPeriod | null,
    startTime: dto.startTime ?? null,
    occasion: (dto.occasion ?? "WEDDING") as ProviderOwnBookingOccasion,
    clientName: clientName(dto.clientName),
    clientPhone: normalizedPhone(dto.clientPhone),
    price: price?.toString() ?? null,
    currency: dto.currency ?? "YER",
    nextDueAmount: nextDueAmount?.toString() ?? null,
    nextDueDate: optionalDay(dto.nextDueDate, "nextDueDate"),
    note: optionalText(dto.note),
  };
  await assertDayFree(tx, providerId, eventDate, data.period);
  const booking = await ownBookings.createOwnBooking(tx, providerId, data);
  if (deposit && deposit.greaterThan(0)) {
    await issuePayment(tx, provider, booking, {
      amount: deposit,
      paidOn,
      receivedAfter: deposit,
    });
  }
  return readBooking(tx, providerId, booking.id);
}

/**
 * A change to one of his bookings. A new day is checked as a new booking's
 * is (from today on, open, a seat left without counting itself); a price
 * under what he already received is refused, and so is another currency
 * once a payment is recorded on it (D195 (3)).
 */
export async function updateOwnBooking(
  tx: Tx,
  providerId: string,
  id: string,
  dto: UpdateOwnBookingDto,
): Promise<OwnBookingResponse> {
  const existing = await liveBooking(tx, providerId, id);
  const data: ownBookings.OwnBookingData = {};
  if (dto.eventDate !== undefined) {
    const day = anyDay(dto.eventDate, "eventDate");
    if (day.getTime() !== existing.eventDate.getTime()) data.eventDate = bookableDay(dto.eventDate);
  }
  if (dto.period !== undefined) data.period = (dto.period ?? null) as ProviderOwnBookingPeriod | null;
  // A new day or period is checked as a new booking's, without counting
  // itself: the old seat is let go only with the move that takes the new.
  const period = data.period !== undefined ? data.period : existing.period;
  if (data.eventDate !== undefined || (data.period !== undefined && data.period !== existing.period)) {
    await assertDayFree(tx, providerId, data.eventDate ?? existing.eventDate, period, existing.id);
  }
  if (dto.startTime !== undefined) data.startTime = dto.startTime ?? null;
  if (dto.occasion !== undefined) data.occasion = dto.occasion as ProviderOwnBookingOccasion;
  if (dto.clientName !== undefined) data.clientName = clientName(dto.clientName);
  if (dto.clientPhone !== undefined) data.clientPhone = normalizedPhone(dto.clientPhone);
  const price = dto.price !== undefined ? optionalMoney(dto.price, "price") : existing.price;
  const nextDueAmount =
    dto.nextDueAmount !== undefined
      ? optionalMoney(dto.nextDueAmount, "nextDueAmount")
      : existing.nextDueAmount;
  if (dto.price !== undefined || dto.nextDueAmount !== undefined) {
    const received = await ownBookings.sumOwnPayments(tx, existing.id);
    if (dto.price !== undefined && paidOverPrice(price, received)) paidOverPriceError();
    if (nextDueOverRemaining(price, received, nextDueAmount)) nextDueOverRemainingError();
  }
  if (dto.price !== undefined) data.price = price?.toString() ?? null;
  const livePayments = existing.payments.filter((payment) => payment.deletedAt === null).length;
  if (ownCurrencyChangeRefused(existing.currency, dto.currency, livePayments)) {
    ownBookingError("CONFLICT", "OWN_BOOKING_CURRENCY_LOCKED", OWN_CALENDAR_COPY.currencyLocked);
  }
  if (dto.currency !== undefined) data.currency = dto.currency;
  if (dto.nextDueAmount !== undefined) data.nextDueAmount = nextDueAmount?.toString() ?? null;
  if (dto.nextDueDate !== undefined) data.nextDueDate = optionalDay(dto.nextDueDate, "nextDueDate");
  if (dto.note !== undefined) data.note = optionalText(dto.note);
  const moved = await ownBookings.updateOwnBooking(tx, providerId, existing.id, data);
  if (moved.count !== 1) notFound();
  return readBooking(tx, providerId, existing.id);
}

/** Cancelled, the day frees; its payments and their numbers stay. */
export async function cancelOwnBooking(
  tx: Tx,
  providerId: string,
  id: string,
): Promise<OwnBookingResponse> {
  const existing = await liveBooking(tx, providerId, id);
  const moved = await ownBookings.updateOwnBooking(tx, providerId, existing.id, {
    cancelledAt: new Date(),
  });
  if (moved.count !== 1) notFound();
  return readBooking(tx, providerId, existing.id);
}

/**
 * A payment he received, with the next receipt number. The total received
 * stays within the agreed price. A next due amount no more than this payment
 * is met and clears with its day; a smaller payment leaves it as written.
 */
export async function addOwnPayment(
  tx: Tx,
  provider: ReceiptProvider,
  id: string,
  dto: AddOwnPaymentDto,
): Promise<OwnBookingResponse> {
  const providerId = provider.id;
  const existing = await liveBooking(tx, providerId, id);
  const amount = money(dto.amount, "amount");
  const paidOn = receivedOn(dto.paidOn, "paidOn");
  const received = await ownBookings.sumOwnPayments(tx, existing.id);
  if (paidOverPrice(existing.price, received.plus(amount))) paidOverPriceError();
  const before: Due = { amount: existing.nextDueAmount, date: existing.nextDueDate };
  const left = existing.price?.minus(received.plus(amount)) ?? null;
  let after = before;
  if (nextDueMet(existing.nextDueAmount, amount) || (left !== null && left.lessThanOrEqualTo(0))) {
    after = { amount: null, date: null };
  } else if (nextDueOverRemaining(existing.price, received.plus(amount), existing.nextDueAmount)) {
    // A smaller payment leaves the next one as he wrote it, but never over
    // what is now left: it becomes the rest, on the day he wrote.
    after = { amount: left, date: existing.nextDueDate };
  }
  const changed = !sameDue(before, after);
  // The payment keeps what it did to the due, so its deletion as a mistake
  // gives the due back (review, 2026-12-09).
  await issuePayment(
    tx,
    provider,
    existing,
    { amount, paidOn, receivedAfter: received.plus(amount) },
    changed ? { before, after } : undefined,
  );
  if (changed) {
    await ownBookings.updateOwnBooking(tx, providerId, existing.id, {
      nextDueAmount: after.amount?.toString() ?? null,
      nextDueDate: after.date,
    });
  }
  return readBooking(tx, providerId, existing.id);
}

/**
 * A payment deleted as a mistake gives back the due it met or lowered: the
 * amount returns to the rest, and the day he was owed it returns with it.
 * Only while the booking still holds the due the payment left; a due he
 * wrote again since is his and stays. Never over what is left now.
 */
async function giveDueBack(
  tx: Tx,
  providerId: string,
  booking: ownBookings.OwnBookingRow,
  paymentId: string,
) {
  const payment = booking.payments.find((row) => row.id === paymentId);
  if (!payment?.dueChanged) return;
  const now: Due = { amount: booking.nextDueAmount, date: booking.nextDueDate };
  if (!sameDue(now, dueAfter(payment))) return;
  // Back through his payments, newest first: each deleted one that left the
  // due as it now stands gives back the due before it, so two wrong entries
  // deleted in either order give back the first due (review, 2026-12-09).
  // A live payment that left it so still holds it.
  let restored = dueBefore(payment);
  const earlier = booking.payments
    .filter((row) => row.dueChanged && row.receiptNo < payment.receiptNo)
    .sort((a, b) => b.receiptNo - a.receiptNo);
  for (const row of earlier) {
    if (!sameDue(restored, dueAfter(row))) continue;
    if (row.deletedAt === null) break;
    restored = dueBefore(row);
  }
  const received = await ownBookings.sumOwnPayments(tx, booking.id);
  let amount = restored.amount;
  if (nextDueOverRemaining(booking.price, received, amount)) {
    amount = booking.price!.minus(received);
  }
  await ownBookings.updateOwnBooking(tx, providerId, booking.id, {
    nextDueAmount: amount?.toString() ?? null,
    nextDueDate: restored.date,
  });
}

type TracedPayment = ownBookings.OwnBookingRow["payments"][number];

function dueBefore(payment: TracedPayment): Due {
  return { amount: payment.dueBeforeAmount, date: payment.dueBeforeDate };
}

function dueAfter(payment: TracedPayment): Due {
  return { amount: payment.dueAfterAmount, date: payment.dueAfterDate };
}

/**
 * A payment written by mistake leaves the booking; its receipt number is
 * never reused. A cancelled booking's too: a wrong entry stays wrong after
 * the booking is cancelled.
 */
export async function deleteOwnPayment(
  tx: Tx,
  providerId: string,
  id: string,
  paymentId: string,
): Promise<OwnBookingResponse> {
  const existing = await ownBookings.findOwnBooking(tx, providerId, id);
  if (!existing) notFound();
  const removed = await ownBookings.deleteOwnPayment(
    tx,
    providerId,
    existing.id,
    paymentId,
    new Date(),
  );
  if (removed.count !== 1) {
    throw new NotFoundException({
      statusCode: 404,
      code: "OWN_PAYMENT_NOT_FOUND",
      message: OWN_CALENDAR_COPY.paymentNotFound,
    });
  }
  await giveDueBack(tx, providerId, existing, paymentId);
  return readBooking(tx, providerId, existing.id);
}

/** What heads his receipts; his listing's name and phone where he wrote none. */
export async function readReceiptProfile(tx: Tx, provider: ReceiptProvider) {
  const [profile, last] = await Promise.all([
    ownBookings.findReceiptProfile(tx, provider.id),
    ownBookings.findLastReceiptNo(tx, provider.id),
  ]);
  const firstReceiptNo = profile?.firstReceiptNo ?? 1;
  return {
    businessName: profile?.businessName ?? provider.businessName,
    phone: profile?.phone ?? (provider.phone || null),
    address: profile?.address ?? null,
    registration: profile?.registration ?? null,
    footer: profile?.footer ?? null,
    firstReceiptNo,
    nextReceiptNo: nextReceiptNo(last, firstReceiptNo),
  };
}

/** Only the fields sent change; the first number only while no receipt was issued. */
export async function writeReceiptProfile(
  tx: Tx,
  provider: ReceiptProvider,
  dto: ReceiptProfileDto,
) {
  const data: ownBookings.ReceiptProfileData = {};
  if (dto.businessName !== undefined) data.businessName = optionalText(dto.businessName);
  if (dto.phone !== undefined) data.phone = normalizedPhone(dto.phone);
  if (dto.address !== undefined) data.address = optionalText(dto.address);
  if (dto.registration !== undefined) data.registration = optionalText(dto.registration);
  if (dto.footer !== undefined) data.footer = optionalText(dto.footer);
  if (dto.firstReceiptNo !== undefined) {
    const [profile, last] = await Promise.all([
      ownBookings.findReceiptProfile(tx, provider.id),
      ownBookings.findLastReceiptNo(tx, provider.id),
    ]);
    if (dto.firstReceiptNo !== (profile?.firstReceiptNo ?? 1) && last !== null) {
      ownBookingError(
        "CONFLICT",
        "RECEIPT_NUMBERING_STARTED",
        OWN_CALENDAR_COPY.numberingStarted,
      );
    }
    data.firstReceiptNo = dto.firstReceiptNo;
  }
  await ownBookings.upsertReceiptProfile(tx, provider.id, data);
  return readReceiptProfile(tx, provider);
}
