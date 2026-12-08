import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
} from "@nestjs/common";
import {
  BookingParty,
  BookingStatus,
  ContributionAction,
  ContributionEntityType,
  ContributionPermission,
  ContributionSection,
  Prisma,
  QuoteRequestStatus,
  WeddingPlanStatus,
} from "@prisma/client";
import { AuthenticatedUser } from "../modules/identity/public/identity-session.types";
import {
  assertWeddingPlanWritable,
  COLLABORATION_PERMISSION_PORT,
  isPlanDeletionPending,
  type CollaborationPermissionPort as PermissionService,
  type PlanAccessContext,
  readerAddressForm,
  seesWholePlan,
} from "../modules/collaboration/public/collaboration-permission.port";
import {
  COLLABORATION_HISTORY_PORT,
  type CollaborationHistoryPort,
} from "../modules/collaboration/public/collaboration-history.port";
import { buildContributionSnapshot } from "../modules/collaboration/public/contribution-snapshot.builder";
import {
  FINANCE_PORT,
  type FinancePort,
} from "../modules/finance/public/finance.port";
import {
  NOTIFICATIONS_PORT,
  type NotificationsPort,
} from "../modules/notifications/public/notifications.port";
import * as bookings from "../modules/marketplace/infrastructure/marketplace-booking.repository";
import * as dashboardStore from "../modules/marketplace/infrastructure/provider-dashboard.repository";
import { isPlanItemBooked } from "../modules/marketplace/public/plan-booked-services";
import {
  assertProviderOperational,
} from "../modules/marketplace/public/provider-access-policy";
import {
  PROVIDER_READ_PORT,
  type ProviderReadPort,
} from "../modules/marketplace/public/provider-read.port";
import {
  CONVERSATION_LIFECYCLE_PORT,
  type ConversationLifecyclePort,
} from "../modules/messaging/public/conversation-lifecycle.port";
import { TASKS_PORT, type TasksPort } from "../modules/tasks/public/tasks.port";
import {
  PLAN_READ_PORT,
  type PlanReadPort,
} from "../modules/planning/public/plan-read.port";
import {
  runRetryableTransaction,
  runSerializableTransaction,
} from "../platform/database/serializable-transaction";
import { PrismaService } from "../platform/database/prisma.service";
import {
  bookingActionViolation,
  bookingToday,
  canRequestBooking,
  parseBookingDate,
  toBookingResponse,
  type BookingAction,
  type BookingResponse,
} from "./booking-policy";
import { settleConversationPush } from "./conversation-push-window";
import {
  BOOKING_REMINDER_MILESTONES,
  bookingAftercareCustomerNotification,
  bookingAftercareProviderNotification,
  bookingCustomerNotification,
  bookingProviderNotification,
  bookingReminderNotifications,
} from "./booking-notifications";
import { BookingDecisionDto, RequestBookingDto } from "./dto/booking.dto";
import type {
  AddOwnPaymentDto,
  CreateOwnBookingDto,
  ReceiptProfileDto,
  UpdateOwnBookingDto,
} from "./dto/own-booking.dto";
import * as ownBookings from "./provider-own-bookings";
import { assertProviderKeepsOwnRecords } from "./provider-own-booking-policy";
import {
  type AftercareViolation,
  autoCompleteBefore,
  type BookingNotHappenedReason,
  changeAcceptViolation,
  changeViolation,
  deliveryConfirmViolation,
  deliveryDueAt,
  deliveryViolation,
  outcomeViolation,
} from "./booking-aftercare";
import { lockMarketplaceProvider } from "./marketplace-write-locks";
import { customerNameForProvider } from "../shared-kernel/privacy/provider-customer-name";
import { providerDayUnavailable } from "./provider-day-availability";
import {
  ledgerMonthRange,
  providerLedgerTotals,
  readProviderBookingMoney,
} from "./provider-booking-money";
import { MarketplaceRelationsService } from "./marketplace-relations";
import { writeAcceptedOfferAgreementInTransaction } from "./quote-offer-acceptance";

type Tx = Prisma.TransactionClient;

/** G25: each aftercare refusal in the app's words. */
const aftercareWords: Record<AftercareViolation, string> = {
  NOT_CONFIRMED: "الحجز غير مؤكد.",
  TOO_EARLY: "تسجيل «تم» يكون من يوم العرس.",
  TOO_LATE: "مضى يومان على يوم العرس، وحُسب الحجز «تم».",
  ALREADY_DECIDED: "سُجّل من قبل أن الحجز تم أو لم يتم.",
  NOT_COMPLETED: "التسليم يكون بعد أن يتم العرس.",
  ALREADY_DELIVERED: "سُجّل التسليم من قبل.",
  NOT_DELIVERED: "لم يسلّم المزوّد بعد.",
  ALREADY_CONFIRMED: "أُكّد الاستلام من قبل.",
  DAY_PASSED: "مضى يوم الحجز.",
  SAME_DAY: "هذا هو يوم الحجز نفسه.",
  CHANGE_PENDING: "يوجد طلب تغيير ينتظر رد المزوّد.",
  NEW_DAY_PASSED: "مضى اليوم المطلوب. اعتذر عن الطلب، ويمكن للعميل أن يطلب يومًا آخر.",
};

function bookingError(
  status: "BAD_REQUEST" | "CONFLICT",
  code: string,
  message: string,
): never {
  const body = { statusCode: status === "CONFLICT" ? 409 : 400, code, message };
  throw status === "CONFLICT"
    ? new ConflictException(body)
    : new BadRequestException(body);
}

function optionalNote(value: string | null | undefined): string | null {
  const trimmed = value?.trim();
  return trimmed ? trimmed : null;
}

function isUniqueViolation(error: unknown): boolean {
  return (
    error instanceof Prisma.PrismaClientKnownRequestError &&
    error.code === "P2002"
  );
}

/**
 * Bookings without payment and the provider's calendar (V1 checklist 4.6).
 * A customer who accepted a provider's offer asks them to reserve the day;
 * the provider confirms or declines; either side may cancel before the day.
 * A provider holds at most his daily number of confirmed bookings on one
 * day (B-20): every availability decision counts them under his row lock,
 * which is the only guard (the old one-a-day unique index is dropped).
 */
@Injectable()
export class BookingsService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(COLLABORATION_PERMISSION_PORT)
    private readonly permissions: PermissionService,
    @Inject(NOTIFICATIONS_PORT)
    private readonly notifications: NotificationsPort,
    @Inject(FINANCE_PORT)
    private readonly finance: FinancePort,
    @Inject(PROVIDER_READ_PORT)
    private readonly providers?: ProviderReadPort,
    @Inject(TASKS_PORT)
    private readonly tasks?: TasksPort,
    @Inject(PLAN_READ_PORT)
    private readonly plans?: PlanReadPort,
    @Inject(CONVERSATION_LIFECYCLE_PORT)
    private readonly lifecycle?: ConversationLifecyclePort,
    /** Q-55: the plan's currency and the offer's category, for its agreement. */
    private readonly relations?: MarketplaceRelationsService,
    @Inject(COLLABORATION_HISTORY_PORT)
    private readonly history?: CollaborationHistoryPort,
  ) {}

  // ── Customer ─────────────────────────────────────────────────────────

  async requestBooking(
    currentUser: AuthenticatedUser,
    quoteRequestId: string,
    dto: RequestBookingDto,
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const quote = await bookings.findQuoteForBooking(tx, quoteRequestId);
      if (!quote) throw new NotFoundException("Quote request not found");
      const context = await this.assertCustomerAccess(tx, quote, currentUser);
      // Q-65 (أ), D127: the request puts the offer's agreement in the plan's
      // money (Q-55), so it takes the money right as well as the providers'.
      if (context && !this.permissions.canManageMoney(context)) {
        throw new ForbiddenException({
          statusCode: 403,
          code: "BOOKING_NEEDS_MONEY_RIGHT",
          message: "طلب الحجز يضيف اتفاقه في المال، فهو لصاحب الخطة أو لمن يدير مالها.",
        });
      }
      if (quote.status !== QuoteRequestStatus.ACCEPTED || !quote.offers[0]) {
        bookingError(
          "CONFLICT",
          "BOOKING_QUOTE_NOT_ACCEPTED",
          "A booking follows an accepted offer",
        );
      }
      if (
        !canRequestBooking(
          quote.booking?.status ?? null,
          quote.booking?.eventDate ?? null,
        )
      ) {
        bookingError(
          "CONFLICT",
          "BOOKING_ALREADY_OPEN",
          "This quote already has an open booking",
        );
      }
      const day = parseBookingDate(dto.eventDate, quote.eventDate);
      if (typeof day === "string") {
        if (day === "DATE_IN_PAST") {
          bookingError("BAD_REQUEST", "BOOKING_DATE_IN_PAST", "The day has passed");
        }
        bookingError("BAD_REQUEST", "BOOKING_INVALID_DATE", "Choose the wedding day");
      }

      const provider = await lockMarketplaceProvider(tx, quote.providerId, "UPDATE");
      assertProviderOperational(provider);
      await this.assertDayAvailable(tx, quote.providerId, day);

      const booking = await bookings.upsertBookingRequest(tx, {
        quoteRequestId: quote.id,
        quoteOfferId: quote.offers[0].id,
        providerId: quote.providerId,
        eventDate: day,
        requestedByUserId: currentUser.id,
        note: optionalNote(dto.note),
      });
      // Q-55 (أ), D127: asking for the booking is what puts the offer's
      // agreement in the plan's money (choosing it wrote nothing).
      if (context) {
        await this.writeAgreement(tx, context, currentUser, quote.offers[0].id);
      }
      // RA-BE-138: asked for again, the agreement is live again.
      await this.finance.markOfferBookingFellThrough(tx, quote.offers[0].id, null);
      // Q-42 (أ): a booking asked again is alive, so its chat notifies again.
      await this.lifecycle?.setConversationPushStopInTransaction(
        tx,
        quote.conversationId,
        null,
      );
      // RA-BE-48: nothing waits from the booking this row held before.
      await bookings.cancelPendingBookingChanges(tx, booking.id, new Date());
      if (provider.userId) {
        await this.notifications.createNotificationInTransaction(
          tx,
          bookingProviderNotification("REQUESTED", {
            bookingId: booking.id,
            quoteRequestId: quote.id,
            providerId: quote.providerId,
            eventDate: day,
            revision: booking.updatedAt.getTime(),
            providerUserId: provider.userId,
            customerName: quote.contactName,
          }),
        );
      }
      return toBookingResponse(booking);
    });
  }

  async cancelAsCustomer(
    currentUser: AuthenticatedUser,
    bookingId: string,
    dto: BookingDecisionDto,
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const booking = await bookings.findBooking(tx, bookingId);
      if (!booking) throw new NotFoundException("Booking not found");
      await this.assertCustomerAccess(tx, booking.quoteRequest, currentUser);
      const provider = await lockMarketplaceProvider(tx, booking.providerId, "UPDATE");
      const updated = await this.transition(
        tx,
        booking,
        "CANCEL",
        BookingParty.CUSTOMER,
        dto,
      );
      if (provider.userId) {
        await this.notifications.createNotificationInTransaction(
          tx,
          bookingProviderNotification("CANCELLED", {
            bookingId: updated.id,
            quoteRequestId: updated.quoteRequestId,
            providerId: updated.providerId,
            eventDate: updated.eventDate,
            revision: updated.updatedAt.getTime(),
            providerUserId: provider.userId,
            customerName: booking.quoteRequest.contactName,
          }),
        );
      }
      return toBookingResponse(updated);
    });
  }

  /**
   * The plan's open booking requests and upcoming confirmed bookings (V1
   * checklist 4.13: when the wedding moves, the app names the bookings made
   * for the old day). RA-MO-338 (Q-51 (أ), D80): every participant reads
   * all of them, without amounts. A booking the reader may act on (the owner
   * and partner with provider rights, or the member with them who asked for
   * it) comes whole with `canAct`; another's carries only its provider, day
   * and state, never its note, links or offer.
   */
  async listForPlan(currentUser: AuthenticatedUser, weddingPlanId: string) {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const context = await this.permissions.assertPlanReadableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        const manages = this.permissions.canManageProviders(context);
        const wholePlan = seesWholePlan(context);
        const rows = await bookings.listPlanBookings(tx, weddingPlanId, bookingToday());
        return rows.map((row) => {
          const booking = toBookingResponse(row);
          const read = {
            providerName: row.provider.businessName,
            weddingPlanId: row.quoteRequest.weddingPlanId,
          };
          const canAct =
            manages && (wholePlan || row.quoteRequest.userId === currentUser.id);
          if (canAct) return { ...booking, ...read, canAct };
          return {
            id: booking.id,
            providerId: booking.providerId,
            eventDate: booking.eventDate,
            status: booking.status,
            lifecycleStatus: booking.lifecycleStatus,
            ...read,
            canAct,
          };
        });
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  // ── Provider ─────────────────────────────────────────────────────────

  async listForProvider(currentUser: AuthenticatedUser) {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const provider = await this.ownedProvider(tx, currentUser);
        const today = bookingToday();
        const rows = await bookings.listProviderBookings(tx, provider.id, today);
        const [confirmedByDay, money] = await Promise.all([
          bookings.countConfirmedBookingsByDay(tx, provider.id, today),
          readProviderBookingMoney(
            this.finance,
            tx,
            rows.flatMap((row) => (row.quoteOffer ? [row.quoteOffer] : [])),
          ),
        ]);
        return rows.map((row) => {
          const day = row.eventDate.toISOString().slice(0, 10);
          return {
            ...toBookingResponse(row),
            customerName: customerNameForProvider(row.quoteRequest.contactName),
            guestCount: row.quoteRequest.guestCount,
            location: row.quoteRequest.location,
            weddingPlanId: row.quoteRequest.weddingPlanId,
            // B-20: the day's seats (p28 «باقي N», p21 «اليوم امتلى»).
            day: {
              confirmed: confirmedByDay.get(day) ?? 0,
              capacity: provider.dailyBookingCapacity,
            },
            // B-18: agreed, paid and left on the customer's item; null
            // when he keeps no agreement for this offer.
            money: row.quoteOfferId ? (money.get(row.quoteOfferId) ?? null) : null,
          };
        });
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  /**
   * p47 «حساباتك»: the month's confirmed bookings (a past day included) and
   * what their customers agreed, paid and still owe, each currency on its
   * own. Read only: the customer records every payment.
   */
  async ledgerForProvider(currentUser: AuthenticatedUser, month: string) {
    const range = ledgerMonthRange(month ?? "");
    if (!range) {
      bookingError("BAD_REQUEST", "LEDGER_INVALID_MONTH", "month is YYYY-MM");
    }
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const provider = await this.ownedProvider(tx, currentUser);
        const rows = await bookings.listConfirmedBookingsInRange(
          tx,
          provider.id,
          range.from,
          range.until,
        );
        const money = await readProviderBookingMoney(
          this.finance,
          tx,
          rows.flatMap((row) => (row.quoteOffer ? [row.quoteOffer] : [])),
        );
        const items = rows.map((row) => ({
          bookingId: row.id,
          quoteRequestId: row.quoteRequestId,
          customerName: customerNameForProvider(row.quoteRequest.contactName),
          eventDate: row.eventDate.toISOString().slice(0, 10),
          money: row.quoteOfferId ? (money.get(row.quoteOfferId) ?? null) : null,
        }));
        return {
          month: month.trim(),
          totals: providerLedgerTotals(
            items.flatMap((item) => (item.money ? [item.money] : [])),
          ),
          bookings: items,
        };
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  async decideAsProvider(
    currentUser: AuthenticatedUser,
    bookingId: string,
    action: BookingAction,
    dto: BookingDecisionDto,
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
        const owned = await this.ownedProvider(tx, currentUser);
        const booking = await bookings.findBooking(tx, bookingId);
        if (!booking || booking.providerId !== owned.id) {
          throw new NotFoundException("Booking not found");
        }
        // Re-read under the row lock: a suspension or a lowered capacity
        // that committed meanwhile is the one this decision sees.
        const provider = await lockMarketplaceProvider(tx, owned.id, "UPDATE");
        if (action === "CONFIRM") {
          assertProviderOperational(provider);
          await this.assertPlanNotArchived(tx, booking.quoteRequest.weddingPlanId);
          await this.assertDayAvailable(tx, provider.id, booking.eventDate, booking.id);
        }
        const updated = await this.transition(
          tx,
          booking,
          action,
          BookingParty.PROVIDER,
          dto,
        );
        const event =
          action === "CONFIRM" ? "CONFIRMED" : action === "DECLINE" ? "DECLINED" : "CANCELLED";
        // RA-BE-138 (Q-34 (ب)): the agreement the accepted offer made stays
        // when the provider declines or cancels; it is marked for «يحتاج
        // انتباهك» and the notice says so. A confirmation clears the mark.
        const itemsKept = booking.quoteOfferId
          ? await this.finance.markOfferBookingFellThrough(
              tx,
              booking.quoteOfferId,
              action === "CONFIRM" ? null : new Date(),
            )
          : 0;
        // The plan's side: everyone who manages its providers.
        await this.notifications.createProviderUpdateNotificationsInTransaction(
          tx,
          bookingCustomerNotification(event, {
            bookingId: updated.id,
            quoteRequestId: updated.quoteRequestId,
            providerId: updated.providerId,
            eventDate: updated.eventDate,
            revision: updated.updatedAt.getTime(),
            customerUserId: booking.quoteRequest.userId,
            weddingPlanId: booking.quoteRequest.weddingPlanId,
            providerName: provider.businessName,
            itemKept: action !== "CONFIRM" && itemsKept > 0,
          }),
          [currentUser.id],
        );
        return toBookingResponse(updated);
    });
  }

  async listBlockedDates(currentUser: AuthenticatedUser) {
    const provider = await this.ownedProvider(this.prisma, currentUser);
    const rows = await bookings.listBlockedDates(this.prisma, provider.id, bookingToday());
    return rows.map((row) => row.date.toISOString().slice(0, 10));
  }

  async blockDate(currentUser: AuthenticatedUser, date: string) {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const provider = await this.ownedProvider(tx, currentUser);
      const day = parseBookingDate(date, null);
      if (typeof day === "string") {
        bookingError("BAD_REQUEST", "BOOKING_INVALID_DATE", "Choose a day from today on");
      }
      // B-42: closing days is an approved provider's calendar work.
      assertProviderOperational(await lockMarketplaceProvider(tx, provider.id, "UPDATE"));
      if (await bookings.hasConfirmedBookingOn(tx, provider.id, day)) {
        bookingError(
          "CONFLICT",
          "BOOKING_DATE_HAS_BOOKING",
          "A confirmed booking holds this day",
        );
      }
      await bookings.insertBlockedDate(tx, provider.id, day);
      return { date: day.toISOString().slice(0, 10) };
    });
  }

  async unblockDate(currentUser: AuthenticatedUser, date: string) {
    const provider = await this.ownedProvider(this.prisma, currentUser);
    const day = parseBookingDate(date, null, new Date(0));
    if (typeof day === "string") {
      bookingError("BAD_REQUEST", "BOOKING_INVALID_DATE", "Invalid day");
    }
    await bookings.deleteBlockedDate(this.prisma, provider.id, day);
    return { date: day.toISOString().slice(0, 10) };
  }

  // ── His own calendar (D189) ──────────────────────────────────────────

  /** The bookings he took outside Aarast by day; cancelled ones when asked. */
  async listOwnBookings(
    currentUser: AuthenticatedUser,
    range: { from?: string; to?: string; cancelled?: string },
  ) {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const provider = await this.ownedProvider(tx, currentUser);
        return ownBookings.listOwnBookings(tx, provider.id, range);
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  /** One booking of his, a cancelled one too. */
  async readOwnBooking(currentUser: AuthenticatedUser, id: string) {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const provider = await this.ownedProvider(tx, currentUser);
        return ownBookings.readOwnBooking(tx, provider.id, id);
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  createOwnBooking(currentUser: AuthenticatedUser, dto: CreateOwnBookingDto) {
    return this.inOwnCalendar(currentUser, (tx, provider) =>
      ownBookings.createOwnBooking(tx, provider, dto),
    );
  }

  updateOwnBooking(currentUser: AuthenticatedUser, id: string, dto: UpdateOwnBookingDto) {
    return this.inOwnCalendar(currentUser, (tx, provider) =>
      ownBookings.updateOwnBooking(tx, provider.id, id, dto),
    );
  }

  cancelOwnBooking(currentUser: AuthenticatedUser, id: string) {
    return this.inOwnCalendar(currentUser, (tx, provider) =>
      ownBookings.cancelOwnBooking(tx, provider.id, id),
    );
  }

  addOwnPayment(currentUser: AuthenticatedUser, id: string, dto: AddOwnPaymentDto) {
    return this.inOwnCalendar(currentUser, (tx, provider) =>
      ownBookings.addOwnPayment(tx, provider, id, dto),
    );
  }

  deleteOwnPayment(currentUser: AuthenticatedUser, id: string, paymentId: string) {
    return this.inOwnCalendar(currentUser, (tx, provider) =>
      ownBookings.deleteOwnPayment(tx, provider.id, id, paymentId),
    );
  }

  async readReceiptProfile(currentUser: AuthenticatedUser) {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => ownBookings.readReceiptProfile(tx, await this.ownedProvider(tx, currentUser)),
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  writeReceiptProfile(currentUser: AuthenticatedUser, dto: ReceiptProfileDto) {
    return this.inOwnCalendar(currentUser, (tx, provider) =>
      ownBookings.writeReceiptProfile(tx, provider, dto),
    );
  }

  /**
   * D189: a write to his own calendar, as closing a day is (B-42): his
   * provider, under his row lock, active or suspended (a stop in the
   * marketplace never locks his own records). The lock makes the day's
   * seats and the receipt numbers one reading.
   */
  private inOwnCalendar<T>(
    currentUser: AuthenticatedUser,
    write: (tx: Tx, provider: Awaited<ReturnType<BookingsService["ownedProvider"]>>) => Promise<T>,
  ): Promise<T> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const provider = await this.ownedProvider(tx, currentUser);
      assertProviderKeepsOwnRecords(await lockMarketplaceProvider(tx, provider.id, "UPDATE"));
      return write(tx, provider);
    });
  }

  // ── Reminders (V1 checklist 4.17) ────────────────────────────────────

  /**
   * Reminds both sides of each confirmed booking a week and a day before.
   * Each reminder is its own transaction that re-reads the booking, and its
   * dedupe key makes a repeated scan (or a second replica) a no-op. A booking
   * whose plan is pending deletion is skipped. A failed
   * reminder is reported, not swallowed, and does not stop the others.
   */
  async sendDueReminders(
    now: Date = new Date(),
  ): Promise<{ sent: number; failures: Array<{ bookingId: string; error: unknown }> }> {
    const today = bookingToday(now);
    const until = new Date(
      today.getTime() + BOOKING_REMINDER_MILESTONES[0] * 24 * 60 * 60 * 1000,
    );
    const due = await bookings.listConfirmedBookingsDue(this.prisma, today, until);
    let sent = 0;
    const failures: Array<{ bookingId: string; error: unknown }> = [];
    for (const booking of due) {
      const reminders = bookingReminderNotifications(
        {
          bookingId: booking.id,
          quoteRequestId: booking.quoteRequestId,
          providerId: booking.providerId,
          eventDate: booking.eventDate,
          customerUserId: booking.quoteRequest.userId,
          weddingPlanId: booking.quoteRequest.weddingPlanId,
          customerName: booking.quoteRequest.contactName,
          providerUserId: booking.provider.userId,
          providerName: booking.provider.businessName,
        },
        today,
      );
      for (const reminder of reminders) {
        try {
          const created = await runSerializableTransaction(this.prisma, async (tx) => {
            const live = await bookings.findBooking(tx, booking.id);
            if (
              live?.status !== BookingStatus.CONFIRMED ||
              live.eventDate.getTime() !== booking.eventDate.getTime()
            ) {
              return null;
            }
            // Q-45 (D124): a plan its owner asked to delete is closed, so
            // neither side is reminded of a wedding it no longer holds.
            if (booking.quoteRequest.weddingPlanId && this.plans) {
              const plan = await this.plans.getPlan(tx, booking.quoteRequest.weddingPlanId);
              if (plan && isPlanDeletionPending(plan)) return null;
            }
            // The plan's side is reminded to everyone who manages its
            // providers; the provider's to him.
            if (
              (reminder.data as { recipientAudience?: unknown } | undefined)
                ?.recipientAudience === "CUSTOMER"
            ) {
              const told =
                await this.notifications.createProviderUpdateNotificationsInTransaction(
                  tx,
                  reminder,
                );
              return told.length > 0 ? told : null;
            }
            return this.notifications.createNotificationInTransaction(tx, reminder);
          });
          if (created) sent += 1;
        } catch (error) {
          // Already reminded in this window: the dedupe key holds.
          if (isUniqueViolation(error)) continue;
          failures.push({ bookingId: booking.id, error });
        }
      }
    }
    return { sent, failures };
  }

  // ── After the booking (G25: B-22, B-23, B-24) ─────────────────────────

  /** B-22: the provider says «تم» (or «ما صار» with why) from the day to two days after. */
  async recordOutcomeAsProvider(
    currentUser: AuthenticatedUser,
    bookingId: string,
    outcome: { happened: true } | { happened: false; reason: BookingNotHappenedReason },
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const owned = await this.ownedProvider(tx, currentUser);
      const booking = await bookings.findBooking(tx, bookingId);
      if (!booking || booking.providerId !== owned.id) {
        throw new NotFoundException("Booking not found");
      }
      const violation = outcomeViolation(booking);
      if (violation) {
        bookingError("CONFLICT", `BOOKING_OUTCOME_${violation}`, aftercareWords[violation]);
      }
      const now = new Date();
      const data: bookings.BookingAftercare = outcome.happened
        ? {
            completedAt: now,
            deliveryDueAt: deliveryDueAt(
              booking.eventDate,
              await bookings.findOfferDeliveryDays(tx, booking.quoteOfferId),
            ),
          }
        : { notHappenedAt: now, notHappenedReason: outcome.reason };
      await this.writeAftercare(tx, booking.id, data);
      await this.settlePush(tx, booking.quoteRequest.conversationId, now);
      const updated = await bookings.requireBooking(tx, booking.id);
      await this.notifications.createProviderUpdateNotificationsInTransaction(
        tx,
        bookingAftercareCustomerNotification(outcome.happened ? "COMPLETED" : "NOT_HAPPENED", {
          ...this.noticeArgs(updated),
          customerUserId: booking.quoteRequest.userId,
          weddingPlanId: booking.quoteRequest.weddingPlanId,
          providerName: owned.businessName,
          reason: outcome.happened ? null : outcome.reason,
        }),
        [currentUser.id],
      );
      return toBookingResponse(updated);
    });
  }

  /**
   * B-22: confirmed bookings past the outcome window with no word complete
   * by themselves (the provider may still deliver). Each in its own
   * transaction, re-checked; one failure does not stop the rest, is
   * reported, and is retried on the next hourly run.
   */
  async completeOverdueBookings(
    now: Date = new Date(),
  ): Promise<{ completed: number; failures: Array<{ bookingId: string; error: unknown }> }> {
    const due = await bookings.listBookingsToAutoComplete(this.prisma, autoCompleteBefore(now));
    let completed = 0;
    const failures: Array<{ bookingId: string; error: unknown }> = [];
    for (const booking of due) {
      try {
        const moved = await runSerializableTransaction(this.prisma, async (tx) => {
          const result = await bookings.completeBookingIfUndecided(tx, booking.id, {
            completedAt: now,
            deliveryDueAt: deliveryDueAt(booking.eventDate, booking.quoteOffer?.deliveryDays),
          });
          if (result.count === 1) {
            await this.settlePush(tx, booking.quoteRequest.conversationId, now);
          }
          return result;
        });
        completed += moved.count;
      } catch (error) {
        failures.push({ bookingId: booking.id, error });
      }
    }
    return { completed, failures };
  }

  /** B-23: the provider delivers a completed booking (a link, a note), once. */
  async deliverAsProvider(
    currentUser: AuthenticatedUser,
    bookingId: string,
    dto: { link?: string | null; note?: string | null },
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const owned = await this.ownedProvider(tx, currentUser);
      const booking = await bookings.findBooking(tx, bookingId);
      if (!booking || booking.providerId !== owned.id) {
        throw new NotFoundException("Booking not found");
      }
      const violation = deliveryViolation(booking);
      if (violation) {
        bookingError("CONFLICT", `BOOKING_DELIVERY_${violation}`, aftercareWords[violation]);
      }
      await this.writeAftercare(tx, booking.id, {
        deliveredAt: new Date(),
        deliveryLink: optionalNote(dto.link),
        deliveryNote: optionalNote(dto.note),
      });
      const updated = await bookings.requireBooking(tx, booking.id);
      await this.notifications.createProviderUpdateNotificationsInTransaction(
        tx,
        bookingAftercareCustomerNotification("DELIVERED", {
          ...this.noticeArgs(updated),
          customerUserId: booking.quoteRequest.userId,
          weddingPlanId: booking.quoteRequest.weddingPlanId,
          providerName: owned.businessName,
        }),
        [currentUser.id],
      );
      return toBookingResponse(updated);
    });
  }

  /** B-23: the customer confirms the delivery, once. */
  async confirmDeliveryAsCustomer(
    currentUser: AuthenticatedUser,
    bookingId: string,
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const booking = await bookings.findBooking(tx, bookingId);
      if (!booking) throw new NotFoundException("Booking not found");
      await this.assertCustomerAccess(tx, booking.quoteRequest, currentUser);
      const violation = deliveryConfirmViolation(booking);
      if (violation) {
        bookingError("CONFLICT", `BOOKING_DELIVERY_${violation}`, aftercareWords[violation]);
      }
      await this.writeAftercare(tx, booking.id, { deliveryConfirmedAt: new Date() });
      const updated = await bookings.requireBooking(tx, booking.id);
      const provider = await lockMarketplaceProvider(tx, booking.providerId, "SHARE");
      if (provider.userId) {
        await this.notifications.createNotificationInTransaction(
          tx,
          bookingAftercareProviderNotification("DELIVERY_CONFIRMED", {
            ...this.noticeArgs(updated),
            providerUserId: provider.userId,
            customerName: booking.quoteRequest.contactName,
          }),
        );
      }
      return toBookingResponse(updated);
    });
  }

  /** B-24: the customer asks to move a confirmed booking to another day. */
  async requestChangeAsCustomer(
    currentUser: AuthenticatedUser,
    bookingId: string,
    dto: { eventDate: string; note?: string | null },
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const booking = await bookings.findBooking(tx, bookingId);
      if (!booking) throw new NotFoundException("Booking not found");
      await this.assertCustomerAccess(tx, booking.quoteRequest, currentUser);
      const day = parseBookingDate(dto.eventDate, null);
      if (typeof day === "string") {
        bookingError("BAD_REQUEST", "BOOKING_INVALID_DATE", "يُختار يوم من اليوم فما بعده.");
      }
      const pending = await bookings.findPendingBookingChange(tx, booking.id);
      const violation = changeViolation(booking, day, pending !== null);
      if (violation) {
        bookingError("CONFLICT", `BOOKING_CHANGE_${violation}`, aftercareWords[violation]);
      }
      await bookings.createBookingChange(tx, {
        bookingId: booking.id,
        fromDate: booking.eventDate,
        toDate: day,
        requestedByUserId: currentUser.id,
        note: optionalNote(dto.note),
      });
      const updated = await bookings.requireBooking(tx, booking.id);
      const provider = await lockMarketplaceProvider(tx, booking.providerId, "SHARE");
      if (provider.userId) {
        await this.notifications.createNotificationInTransaction(
          tx,
          bookingAftercareProviderNotification("CHANGE_REQUESTED", {
            ...this.noticeArgs(updated),
            providerUserId: provider.userId,
            customerName: booking.quoteRequest.contactName,
            toDate: day,
          }),
        );
      }
      return toBookingResponse(updated);
    });
  }

  /**
   * B-24: the provider accepts the new day (his calendar and capacity, B-20,
   * are checked under his row lock, and the booking moves) or declines it
   * (the booking keeps its day). A decline here never counts against him.
   */
  async decideChangeAsProvider(
    currentUser: AuthenticatedUser,
    changeId: string,
    accept: boolean,
    dto: { reason?: string | null },
  ): Promise<BookingResponse> {
    return runSerializableTransaction(this.prisma, async (tx) => {
      const owned = await this.ownedProvider(tx, currentUser);
      const change = await bookings.findBookingChange(tx, changeId);
      const booking = change ? await bookings.findBooking(tx, change.bookingId) : null;
      if (!change || !booking || booking.providerId !== owned.id) {
        throw new NotFoundException("Booking change not found");
      }
      if (change.status !== "PENDING") {
        bookingError("CONFLICT", "BOOKING_CHANGE_DECIDED", "حُسم الطلب من قبل.");
      }
      const provider = await lockMarketplaceProvider(tx, owned.id, "UPDATE");
      if (accept) {
        const violation = changeAcceptViolation(booking, change.toDate);
        if (violation) {
          bookingError("CONFLICT", `BOOKING_CHANGE_${violation}`, aftercareWords[violation]);
        }
        assertProviderOperational(provider);
        await this.assertDayAvailable(tx, provider.id, change.toDate, booking.id);
        await this.writeAftercare(tx, booking.id, { eventDate: change.toDate });
      }
      const decided = await bookings.decideBookingChange(tx, change.id, {
        status: accept ? "ACCEPTED" : "DECLINED",
        declineReason: accept ? null : optionalNote(dto.reason),
      });
      if (decided.count !== 1) {
        bookingError("CONFLICT", "BOOKING_CHANGE_DECIDED", "حُسم الطلب من قبل.");
      }
      const updated = await bookings.requireBooking(tx, booking.id);
      await this.notifications.createProviderUpdateNotificationsInTransaction(
        tx,
        bookingAftercareCustomerNotification(accept ? "CHANGE_ACCEPTED" : "CHANGE_DECLINED", {
          ...this.noticeArgs(updated),
          customerUserId: booking.quoteRequest.userId,
          weddingPlanId: booking.quoteRequest.weddingPlanId,
          providerName: provider.businessName,
          reason: accept ? null : optionalNote(dto.reason),
        }),
        [currentUser.id],
      );
      return toBookingResponse(updated);
    });
  }

  private async writeAftercare(tx: Tx, bookingId: string, data: bookings.BookingAftercare) {
    const moved = await bookings.updateBookingAftercare(
      tx,
      bookingId,
      BookingStatus.CONFIRMED,
      data,
    );
    if (moved.count !== 1) {
      bookingError("CONFLICT", "BOOKING_NOT_ALLOWED", "The booking changed meanwhile; refresh and retry");
    }
  }

  private noticeArgs(booking: {
    id: string;
    quoteRequestId: string;
    providerId: string;
    eventDate: Date;
    updatedAt: Date;
  }) {
    return {
      bookingId: booking.id,
      quoteRequestId: booking.quoteRequestId,
      providerId: booking.providerId,
      eventDate: booking.eventDate,
      revision: booking.updatedAt.getTime(),
    };
  }

  /**
   * Q-55 (أ): the accepted offer's agreement, written once with the first
   * booking request; the money's history says it came in, as the
   * acceptance's did when it wrote it.
   */
  private async writeAgreement(
    tx: Tx,
    context: PlanAccessContext,
    currentUser: AuthenticatedUser,
    quoteOfferId: string,
  ) {
    if (!this.relations) {
      throw new Error("Bookings need the marketplace relations to write the agreement");
    }
    const agreement = await writeAcceptedOfferAgreementInTransaction(
      tx,
      this.finance,
      this.relations,
      {
        quoteOfferId,
        weddingPlanId: context.plan.id,
        planPersona: context.plan.persona ?? null,
        form: readerAddressForm(currentUser, context),
      },
    );
    if (!agreement.created || !this.history) return;
    const cost = agreement.cost;
    await this.history.recordForContextInTransaction(tx, context, {
      section: ContributionSection.MONEY,
      entityType: ContributionEntityType.WEDDING_COST,
      entityId: cost.id,
      action: ContributionAction.CREATED,
      snapshot: buildContributionSnapshot(ContributionEntityType.WEDDING_COST, {
        title: cost.title,
        categoryLabel: cost.budgetCategory.name,
        currency: agreement.currency,
        totalAmount: cost.totalAmount,
        paidAmount: cost.paidAmount,
        status: cost.status,
        relevantDate: cost.createdAt,
      }),
      dedupeKey: `money:wedding-cost:${cost.id}:booking-requested`,
      requiredPermission: ContributionPermission.MANAGE_MONEY,
      occurredAt: cost.createdAt,
    });
  }

  // ── Shared ───────────────────────────────────────────────────────────

  /** The quote's requester, or the plan owner, with the right to manage providers. */
  private async assertCustomerAccess(
    tx: Tx,
    quote: { userId: string; weddingPlanId: string | null },
    currentUser: AuthenticatedUser,
  ) {
    if (!quote.weddingPlanId) {
      if (quote.userId !== currentUser.id) {
        throw new NotFoundException("Booking not found");
      }
      return null;
    }
    const context = await this.permissions.assertPlanReadableInTransaction(
      tx,
      quote.weddingPlanId,
      currentUser,
    );
    if (!this.permissions.canManageProviders(context)) {
      throw new ForbiddenException({
        statusCode: 403,
        code: "PROVIDER_PERMISSION_REVOKED",
        message: "Provider access has been revoked",
      });
    }
    assertWeddingPlanWritable(context.plan);
    if (!seesWholePlan(context) && quote.userId !== currentUser.id) {
      throw new NotFoundException("Booking not found");
    }
    return context;
  }

  /**
   * RA-BE-47: a plan its couple archived takes no new booking. Archiving
   * revokes the plan's invitations but leaves a booking request waiting, and
   * confirming it wrote tasks into the archived plan and took the provider's
   * day for a wedding that ended. The plan row is read under its share lock,
   * so an archive that commits first is the one this sees. Declining stays
   * open, so the provider can still answer the request.
   */
  private async assertPlanNotArchived(tx: Tx, weddingPlanId: string | null) {
    if (!weddingPlanId || !this.plans) return;
    await this.plans.lockPlanRowForShareInTransaction(tx, weddingPlanId);
    const plan = await this.plans.getPlan(tx, weddingPlanId);
    if (plan?.status === WeddingPlanStatus.ARCHIVED) {
      bookingError(
        "CONFLICT",
        "BOOKING_PLAN_ARCHIVED",
        "أُرشفت خطة هذا العرس، فلا يمكن تأكيد الحجز. اعتذر عن الطلب.",
      );
    }
  }

  private async ownedProvider(
    client: Tx | PrismaService,
    currentUser: AuthenticatedUser,
  ) {
    const provider = await dashboardStore.findProviderByUserId(client, currentUser.id);
    if (!provider) throw new NotFoundException("Provider profile not found");
    return provider;
  }

  private async assertDayAvailable(
    tx: Tx,
    providerId: string,
    day: Date,
    exceptBookingId?: string,
  ) {
    // The caller holds the provider's row lock (RA-BE-150: one reading of
    // «free that day» for the request, the offer, the acceptance and here).
    const why = await providerDayUnavailable(tx, providerId, day, exceptBookingId);
    if (why === "CLOSED") {
      bookingError(
        "CONFLICT",
        "BOOKING_DATE_UNAVAILABLE",
        "The provider is not available on this day",
      );
    }
    if (why === "FULL") {
      bookingError(
        "CONFLICT",
        "BOOKING_DAY_FULL",
        "The provider's day is full",
      );
    }
  }

  private async transition(
    tx: Tx,
    booking: bookings.BookingWithQuote,
    action: BookingAction,
    actor: BookingParty,
    dto: BookingDecisionDto,
  ) {
    if (bookingActionViolation(booking.status, action, actor, booking.eventDate)) {
      bookingError(
        "CONFLICT",
        "BOOKING_NOT_ALLOWED",
        "This booking cannot change that way now",
      );
    }
    // RA-BE-48: «تم» and «ما صار» are said from the day itself, while a
    // cancel is still open that day; a booking cancelled after its outcome
    // came back, asked again, carrying it.
    if (action === "CANCEL" && (booking.completedAt || booking.notHappenedAt)) {
      bookingError("CONFLICT", "BOOKING_OUTCOME_ALREADY_DECIDED", aftercareWords.ALREADY_DECIDED);
    }
    const now = new Date();
    const note = optionalNote(dto.note);
    const data: bookings.BookingTransition =
      action === "CONFIRM"
        ? { status: BookingStatus.CONFIRMED, confirmedAt: now, ...(note ? { note } : {}) }
        : action === "DECLINE"
          ? { status: BookingStatus.DECLINED, declinedAt: now, note }
          : { status: BookingStatus.CANCELLED, cancelledAt: now, cancelledBy: actor, note };
    const moved = await bookings.transitionBooking(tx, booking.id, booking.status, data);
    if (moved.count !== 1) {
      bookingError(
        "CONFLICT",
        "BOOKING_NOT_ALLOWED",
        "The booking changed meanwhile; refresh and retry",
      );
    }
    await this.syncItemTasks(tx, booking);
    // Q-42 (أ): a booking that did not stand ends the conversation's alerts
    // in 30 days, when nothing else in it is alive.
    if (action !== "CONFIRM") {
      await this.settlePush(tx, booking.quoteRequest.conversationId, now);
    }
    return bookings.requireBooking(tx, booking.id);
  }

  /** Q-42 (أ): the booking ended at [endedAt]; the conversation's alerts end 30 days on, unless it has other live work. */
  private async settlePush(tx: Tx, conversationId: string, endedAt: Date) {
    if (!this.lifecycle) return;
    await settleConversationPush(tx, this.lifecycle, conversationId, endedAt);
  }

  /**
   * R4: «اختر المصور» ends when the photographer is booked, and comes back
   * when the booking falls through and nothing else books the item.
   */
  private async syncItemTasks(tx: Tx, booking: bookings.BookingWithQuote) {
    const { providers, tasks } = this;
    const weddingPlanId = booking.quoteRequest.weddingPlanId;
    if (!booking.quoteOfferId || !weddingPlanId || !providers || !tasks) return;
    const [cost] = await this.finance.listCostsForOffers(tx, [booking.quoteOfferId]);
    if (!cost) return;
    await tasks.syncLinkedTasks(
      tx,
      weddingPlanId,
      { budgetCategoryId: cost.budgetCategoryId },
      await isPlanItemBooked(
        tx,
        { providers, finance: this.finance },
        weddingPlanId,
        cost.budgetCategoryId,
      ),
    );
  }
}
