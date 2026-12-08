import { BadRequestException, ConflictException } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import * as bookings from "../modules/marketplace/infrastructure/marketplace-booking.repository";
import {
  bookingDay,
  bookingDayFull,
  bookingToday,
  parseBookingDate,
  seatsTaken,
  type SeatPeriod,
} from "./booking-policy";

type Tx = Prisma.TransactionClient;

/** Why a provider takes nothing on a day: he closed it, or it is full (B-20). */
export type ProviderDayUnavailable = "CLOSED" | "FULL";

/**
 * RA-BE-150 (Q-36): the one reading of «is this provider free that day».
 * The caller holds the provider's row lock, so the count and the write it
 * guards cannot interleave with another decision for him. Every confirmed
 * booking counts toward the day's seats whoever asked (RA-BE-154), and so
 * does each booking he wrote in his own calendar and has not cancelled
 * (D189). The seats are per day, or per period for a provider who works in
 * two (D189, owner 2026-12-08): a booking in [period] needs a seat in it;
 * one without (every couple's) needs one in both.
 */
export async function providerDayUnavailable(
  tx: Tx,
  providerId: string,
  day: Date,
  exceptBookingId?: string,
  period: SeatPeriod | null = null,
): Promise<ProviderDayUnavailable | null> {
  if (await bookings.isProviderDateBlocked(tx, providerId, day)) return "CLOSED";
  const [seats, rule] = await Promise.all([
    bookings.countDaySeats(tx, providerId, day, exceptBookingId),
    bookings.findProviderSeatRule(tx, providerId),
  ]);
  return bookingDayFull(seatsTaken(seats, rule.byPeriod, period), rule.capacity) ? "FULL" : null;
}

/** D189: whether he works in two periods (morning, evening), under his lock. */
export async function providerWorksByPeriod(tx: Tx, providerId: string): Promise<boolean> {
  return (await bookings.findProviderSeatRule(tx, providerId)).byPeriod;
}

/**
 * The day a request names, when it can still be booked (a day that has
 * passed is no booking's day, and a request without a day asks nothing of
 * the calendar).
 */
export function requestedBookableDay(
  eventDate: Date | null | undefined,
  now: Date = new Date(),
): Date | null {
  if (!eventDate) return null;
  const day = bookingDay(eventDate);
  return day.getTime() < bookingToday(now).getTime() ? null : day;
}

/**
 * RA-BE-150, D131: the wedding day the list or a provider's page is asked
 * about (`eventDate`, `YYYY-MM-DD`); null with none or a day already past
 * (no booking's day). A malformed one is a 400.
 */
export function askedAvailabilityDay(value: string | undefined, now: Date): Date | null {
  const asked = value?.trim();
  const day = asked ? parseBookingDate(asked, null, now) : null;
  if (day === "INVALID_DATE") {
    throw new BadRequestException("eventDate must be YYYY-MM-DD");
  }
  return typeof day === "string" ? null : day;
}

/** RA-BE-150: the refusal before anyone commits to a day the provider cannot take. */
export function providerDayUnavailableError(message: string) {
  return new ConflictException({
    statusCode: 409,
    code: "PROVIDER_DAY_UNAVAILABLE",
    message,
  });
}
