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
  nextReceiptNo,
  normalizedPhone,
  optionalText,
  paidOverPrice,
  toOwnBookingResponse,
  type OwnBookingResponse,
} from "./provider-own-booking-policy";
import { providerDayUnavailable } from "./provider-day-availability";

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

/** The booking's day: a real day from today on (Yemen's). */
function bookableDay(value: string): Date {
  const day = parseBookingDate(value, null);
  if (day === "DATE_IN_PAST") {
    ownBookingError("BAD_REQUEST", "OWN_BOOKING_DATE_IN_PAST", OWN_CALENDAR_COPY.dayInPast);
  }
  if (typeof day === "string") {
    ownBookingError("BAD_REQUEST", "OWN_BOOKING_INVALID_DATE", "eventDate is YYYY-MM-DD");
  }
  return day;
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

/** The day must have a seat for him: not closed, not full (B-20, D189). */
async function assertDayFree(tx: Tx, providerId: string, day: Date, exceptId?: string) {
  const why = await providerDayUnavailable(tx, providerId, day, exceptId);
  if (why === "CLOSED") {
    ownBookingError("CONFLICT", "OWN_BOOKING_DAY_CLOSED", OWN_CALENDAR_COPY.dayClosed);
  }
  if (why === "FULL") {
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

async function issueReceiptNo(tx: Tx, providerId: string): Promise<number> {
  const [last, profile] = await Promise.all([
    ownBookings.findLastReceiptNo(tx, providerId),
    ownBookings.findReceiptProfile(tx, providerId),
  ]);
  return nextReceiptNo(last, profile?.firstReceiptNo ?? 1);
}

/** His bookings not cancelled from [from] (today when absent) through [to] (open when absent). */
export async function listOwnBookings(
  tx: Tx,
  providerId: string,
  range: { from?: string; to?: string },
): Promise<OwnBookingResponse[]> {
  const from = range.from?.trim() ? anyDay(range.from.trim(), "from") : bookingToday();
  const to = range.to?.trim() ? anyDay(range.to.trim(), "to") : null;
  const rows = await ownBookings.listOwnBookings(tx, providerId, from, to);
  return rows.map(toOwnBookingResponse);
}

export async function createOwnBooking(
  tx: Tx,
  providerId: string,
  dto: CreateOwnBookingDto,
): Promise<OwnBookingResponse> {
  const eventDate = bookableDay(dto.eventDate);
  const price = optionalMoney(dto.price, "price");
  const deposit = optionalMoney(dto.deposit, "deposit");
  const paidOn = receivedOn(dto.depositPaidOn, "depositPaidOn");
  if (deposit && paidOverPrice(price, deposit)) paidOverPriceError();
  const data = {
    eventDate,
    period: (dto.period ?? null) as ProviderOwnBookingPeriod | null,
    startTime: dto.startTime ?? null,
    occasion: (dto.occasion ?? "WEDDING") as ProviderOwnBookingOccasion,
    clientName: clientName(dto.clientName),
    clientPhone: normalizedPhone(dto.clientPhone),
    price: price?.toString() ?? null,
    nextDueAmount: optionalMoney(dto.nextDueAmount, "nextDueAmount")?.toString() ?? null,
    nextDueDate: optionalDay(dto.nextDueDate, "nextDueDate"),
    note: optionalText(dto.note),
  };
  await assertDayFree(tx, providerId, eventDate);
  const booking = await ownBookings.createOwnBooking(tx, providerId, data);
  if (deposit && deposit.greaterThan(0)) {
    await ownBookings.createOwnPayment(tx, {
      bookingId: booking.id,
      providerId,
      amount: deposit.toString(),
      paidOn,
      receiptNo: await issueReceiptNo(tx, providerId),
    });
  }
  return readBooking(tx, providerId, booking.id);
}

/**
 * A change to one of his bookings. A new day is checked as a new booking's
 * is (from today on, open, a seat left without counting itself); a price
 * under what he already received is refused.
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
    if (day.getTime() !== existing.eventDate.getTime()) {
      data.eventDate = bookableDay(dto.eventDate);
      await assertDayFree(tx, providerId, data.eventDate, existing.id);
    }
  }
  if (dto.period !== undefined) data.period = (dto.period ?? null) as ProviderOwnBookingPeriod | null;
  if (dto.startTime !== undefined) data.startTime = dto.startTime ?? null;
  if (dto.occasion !== undefined) data.occasion = dto.occasion as ProviderOwnBookingOccasion;
  if (dto.clientName !== undefined) data.clientName = clientName(dto.clientName);
  if (dto.clientPhone !== undefined) data.clientPhone = normalizedPhone(dto.clientPhone);
  if (dto.price !== undefined) {
    const price = optionalMoney(dto.price, "price");
    if (paidOverPrice(price, await ownBookings.sumOwnPayments(tx, existing.id))) {
      paidOverPriceError();
    }
    data.price = price?.toString() ?? null;
  }
  if (dto.nextDueAmount !== undefined) {
    data.nextDueAmount = optionalMoney(dto.nextDueAmount, "nextDueAmount")?.toString() ?? null;
  }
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
  providerId: string,
  id: string,
  dto: AddOwnPaymentDto,
): Promise<OwnBookingResponse> {
  const existing = await liveBooking(tx, providerId, id);
  const amount = money(dto.amount, "amount");
  const paidOn = receivedOn(dto.paidOn, "paidOn");
  const received = await ownBookings.sumOwnPayments(tx, existing.id);
  if (paidOverPrice(existing.price, received.plus(amount))) paidOverPriceError();
  await ownBookings.createOwnPayment(tx, {
    bookingId: existing.id,
    providerId,
    amount: amount.toString(),
    paidOn,
    receiptNo: await issueReceiptNo(tx, providerId),
  });
  if (nextDueMet(existing.nextDueAmount, amount)) {
    await ownBookings.updateOwnBooking(tx, providerId, existing.id, {
      nextDueAmount: null,
      nextDueDate: null,
    });
  }
  return readBooking(tx, providerId, existing.id);
}

/** A payment written by mistake leaves the booking; its receipt number is never reused. */
export async function deleteOwnPayment(
  tx: Tx,
  providerId: string,
  id: string,
  paymentId: string,
): Promise<OwnBookingResponse> {
  const existing = await liveBooking(tx, providerId, id);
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
  return readBooking(tx, providerId, existing.id);
}

type ReceiptProvider = { id: string; businessName: string; phone: string | null };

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
