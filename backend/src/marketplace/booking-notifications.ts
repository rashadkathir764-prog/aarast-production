import { NotificationPriority, NotificationType } from "@prisma/client";
import type { CreateNotificationInput } from "../modules/notifications/public/notifications.port";
import {
  providerRequestRoute,
  requesterQuoteRoute,
} from "./quote-notifications";
import { type AddressedText, gendered, textFor } from "../shared-kernel/voice/address-form";
import { noticeRoutes } from "../shared-kernel/routes/notification-routes";
import { customerNameForProvider } from "../shared-kernel/privacy/provider-customer-name";
import { REMINDER_SCHEDULE } from "../shared-kernel/time/reminder-schedule";
import {
  daysBetween,
  weekdayDayMonthWords,
  whenWords,
} from "../shared-kernel/voice/day-words";

// Each booking step tells the other side (V1 checklist 4.6): the provider
// learns of a request or a cancellation, the customer of a confirmation, a
// decline or a cancellation. Pure builders, no Prisma. A day reads
// «الخميس 21 يناير» (B-38); a request is its own type (B-19).

export type BookingEvent = "REQUESTED" | "CONFIRMED" | "DECLINED" | "CANCELLED";

interface BookingNotificationArgs {
  bookingId: string;
  quoteRequestId: string;
  providerId: string;
  eventDate: Date;
  /** Bumps on every reopen so a second request is not deduplicated away. */
  revision: number;
}

export function bookingProviderNotification(
  event: Extract<BookingEvent, "REQUESTED" | "CANCELLED">,
  args: BookingNotificationArgs & {
    providerUserId: string;
    customerName: string | null;
  },
): CreateNotificationInput {
  const who = customerNameForProvider(args.customerName);
  const day = weekdayDayMonthWords(args.eventDate);
  // The customer may be the groom or the bride: the lines name them
  // without a verb in their gender (D55).
  const copy =
    event === "REQUESTED"
      ? {
          title: who ? `طلب حجز من ${who}` : "وصلك طلب حجز",
          body: `يوم ${day}. أكّد الحجز أو اعتذر.`,
        }
      : {
          title: who ? `أُلغي حجز ${who}` : "أُلغي حجز",
          body: `عاد يوم ${day} خاليًا في تقويمك.`,
        };
  return {
    userId: args.providerUserId,
    type:
      event === "REQUESTED"
        ? NotificationType.BOOKING_REQUESTED
        : NotificationType.BOOKING_UPDATED,
    priority: NotificationPriority.HIGH,
    title: copy.title,
    body: copy.body,
    entityType: "booking",
    entityId: args.bookingId,
    routeTarget: providerRequestRoute(args.quoteRequestId),
    data: {
      bookingId: args.bookingId,
      quoteRequestId: args.quoteRequestId,
      providerId: args.providerId,
      bookingEvent: event,
      recipientAudience: "PROVIDER",
    },
    dedupeKey: `${args.providerUserId}:booking:${args.bookingId}:${event}:${args.revision}`,
  };
}

export function bookingCustomerNotification(
  event: Extract<BookingEvent, "CONFIRMED" | "DECLINED" | "CANCELLED">,
  args: BookingNotificationArgs & {
    customerUserId: string;
    weddingPlanId: string | null;
    providerName: string;
    /**
     * RA-BE-138 (Q-34 (ب)): the accepted offer's agreement is still in the
     * money; a decline or a cancel says so, with what to do about it.
     */
    itemKept: boolean;
  },
): CreateNotificationInput {
  const day = weekdayDayMonthWords(args.eventDate);
  const withItem = (body: AddressedText): AddressedText =>
    args.itemKept
      ? gendered(
          `${textFor("MASCULINE", body)} وبنده ما زال في «اتفقت على»، فاحذفه من المال إن لم تعد تحتاجه.`,
          `${textFor("FEMININE", body)} وبنده ما زال في «اتفقت على»، فاحذفيه من المال إن لم تعودي تحتاجينه.`,
        )
      : body;
  const copies: Record<typeof event, { title: string; body: AddressedText }> = {
    CONFIRMED: {
      title: `تأكّد حجزك مع ${args.providerName}`,
      body: `يوم ${day} · بلا أي دفع داخل التطبيق.`,
    },
    DECLINED: {
      title: `اعتذر ${args.providerName} عن يوم ${day}`,
      body: withItem(
        gendered(
          "اطلب يومًا آخر أو اختر مزوّدًا غيره.",
          "اطلبي يومًا آخر أو اختاري مزوّدًا غيره.",
        ),
      ),
    },
    CANCELLED: {
      title: `أُلغي حجزك مع ${args.providerName}`,
      body: withItem(
        gendered(
          `كان يوم ${day}. تواصل معه أو اختر مزوّدًا غيره.`,
          `كان يوم ${day}. تواصلي معه أو اختاري مزوّدًا غيره.`,
        ),
      ),
    },
  };
  const copy = copies[event];
  return {
    userId: args.customerUserId,
    weddingPlanId: args.weddingPlanId,
    type: NotificationType.BOOKING_UPDATED,
    priority: NotificationPriority.HIGH,
    title: copy.title,
    body: copy.body,
    entityType: "booking",
    entityId: args.bookingId,
    routeTarget: requesterQuoteRoute(args.weddingPlanId, args.quoteRequestId),
    data: {
      bookingId: args.bookingId,
      quoteRequestId: args.quoteRequestId,
      providerId: args.providerId,
      weddingPlanId: args.weddingPlanId,
      bookingEvent: event,
      recipientAudience: "CUSTOMER",
    },
    dedupeKey: `${args.customerUserId}:booking:${args.bookingId}:${event}:${args.revision}`,
  };
}

// ── When the provider stops (B-42) or closes his account (B-33) ────────

export interface ProviderSuspendedArgs {
  bookingId: string;
  quoteRequestId: string;
  providerId: string;
  eventDate: Date;
  customerUserId: string;
  weddingPlanId: string | null;
  providerName: string;
  /** The booking stays confirmed; otherwise the request expired. */
  confirmed: boolean;
  /** The suspension's moment: one notice per booking and suspension. */
  at: Date;
}

/**
 * B-42: the customer of a suspended provider's booking. His open requests
 * expire; his confirmed bookings stay: «موقوف مؤقتًا، حجزك المؤكد باقي».
 */
export function providerSuspendedCustomerNotification(
  args: ProviderSuspendedArgs,
): CreateNotificationInput {
  const day = weekdayDayMonthWords(args.eventDate);
  const body: AddressedText = args.confirmed
    ? `حجزك المؤكد يوم ${day} باقٍ.`
    : gendered(
        `انتهى طلب حجز يوم ${day}. اطلبه مرة أخرى حين يعود، أو اختر مزوّدًا غيره.`,
        `انتهى طلب حجز يوم ${day}. اطلبيه مرة أخرى حين يعود، أو اختاري مزوّدًا غيره.`,
      );
  return {
    userId: args.customerUserId,
    weddingPlanId: args.weddingPlanId,
    type: NotificationType.BOOKING_UPDATED,
    priority: NotificationPriority.HIGH,
    title: `${args.providerName} موقوف مؤقتًا`,
    body,
    entityType: "booking",
    entityId: args.bookingId,
    routeTarget: requesterQuoteRoute(args.weddingPlanId, args.quoteRequestId),
    data: {
      bookingId: args.bookingId,
      quoteRequestId: args.quoteRequestId,
      providerId: args.providerId,
      weddingPlanId: args.weddingPlanId,
      bookingEvent: "PROVIDER_SUSPENDED",
      bookingKept: args.confirmed,
      recipientAudience: "CUSTOMER",
    },
    dedupeKey: `${args.customerUserId}:booking:${args.bookingId}:PROVIDER_SUSPENDED:${args.at.getTime()}`,
  };
}

export interface ProviderClosedArgs {
  /** The request being erased: it keys the notice only, it is not kept. */
  quoteRequestId: string;
  customerUserId: string;
  weddingPlanId: string | null;
  providerName: string;
  at: Date;
}

/**
 * B-33: a customer whose open request goes with the provider's closed
 * account. The request, its offers and its booking are erased right after,
 * so the notice names none of them and opens the plan's requests.
 */
export function providerClosedCustomerNotification(
  args: ProviderClosedArgs,
): CreateNotificationInput {
  return {
    userId: args.customerUserId,
    weddingPlanId: args.weddingPlanId,
    type: NotificationType.BOOKING_UPDATED,
    priority: NotificationPriority.HIGH,
    title: `${args.providerName} أغلق حسابه`,
    body: gendered(
      "انتهى طلبك معه. اختر مزوّدًا غيره.",
      "انتهى طلبك معه. اختاري مزوّدًا غيره.",
    ),
    entityType: "provider_closed",
    entityId: null,
    routeTarget: noticeRoutes.customerRequests(args.weddingPlanId),
    data: {
      weddingPlanId: args.weddingPlanId,
      bookingEvent: "PROVIDER_CLOSED",
      recipientAudience: "CUSTOMER",
    },
    dedupeKey: `${args.customerUserId}:provider-closed:${args.quoteRequestId}:${args.at.getTime()}`,
  };
}

export interface CustomerClosedArgs {
  /** The request being erased: it keys the notice only, it is not kept. */
  quoteRequestId: string;
  providerUserId: string;
  customerName: string | null;
  /** The booked day when the request had a confirmed booking. */
  confirmedDay: Date | null;
  at: Date;
  /** What went: the customer's account (D63), or only the plan (Q-45, D124). */
  closed: "ACCOUNT" | "PLAN";
}

/**
 * D63 (w05 «الحجوزات المؤكدة تنلغي، ونبلّغ المزودين»): the provider of an
 * open request whose customer's account was erased after its 30 days. The
 * request and its booking go with the account, so the notice names neither
 * and opens his requests.
 */
export function customerClosedProviderNotification(
  args: CustomerClosedArgs,
): CreateNotificationInput {
  const who = customerNameForProvider(args.customerName) ?? "العميل";
  return {
    userId: args.providerUserId,
    weddingPlanId: null,
    type: NotificationType.BOOKING_UPDATED,
    priority: NotificationPriority.HIGH,
    title: args.closed === "PLAN" ? `${who} حذف خطة العرس` : `${who} حذف حسابه`,
    body: args.confirmedDay
      ? gendered(
          `أُلغي حجز ${weekdayDayMonthWords(args.confirmedDay)}، وعاد اليوم خاليًا لك.`,
          `أُلغي حجز ${weekdayDayMonthWords(args.confirmedDay)}، وعاد اليوم خاليًا لكِ.`,
        )
      : args.closed === "PLAN"
        ? "انتهى طلبه مع الخطة."
        : "انتهى طلبه مع حسابه.",
    entityType: "customer_closed",
    entityId: null,
    routeTarget: noticeRoutes.providerRequests(),
    data: {
      bookingEvent: "CUSTOMER_CLOSED",
      recipientAudience: "PROVIDER",
    },
    dedupeKey: `${args.providerUserId}:customer-closed:${args.quoteRequestId}:${args.at.getTime()}`,
  };
}

// ── Reminders before a confirmed booking (V1 checklist 4.17) ───────────

/**
 * A confirmed booking reminds both sides once a week before and once the day
 * before: the server's one reminder table (`REMINDER_SCHEDULE`).
 */
export const BOOKING_REMINDER_MILESTONES = REMINDER_SCHEDULE.bookings.daysBefore;

/** The reminder window a booking `daysUntil` away is in, or null outside every window. */
export function bookingReminderMilestone(daysUntil: number): number | null {
  if (daysUntil < 1) return null;
  for (const milestone of [...BOOKING_REMINDER_MILESTONES].reverse()) {
    if (daysUntil <= milestone) return milestone;
  }
  return null;
}

/** Whole calendar days from `today` to the booking day (both `@db.Date` midnights). */
export function bookingDaysUntil(eventDate: Date, today: Date): number {
  return daysBetween(today, eventDate);
}

export interface BookingReminderArgs {
  bookingId: string;
  quoteRequestId: string;
  providerId: string;
  eventDate: Date;
  customerUserId: string;
  weddingPlanId: string | null;
  customerName: string | null;
  providerUserId: string | null;
  providerName: string;
}

/**
 * The reminders due for one confirmed booking today: the customer and the
 * provider each once per window. The key carries the day, so a booking moved
 * to another day (cancelled and requested again) reminds again.
 */
export function bookingReminderNotifications(
  args: BookingReminderArgs,
  today: Date,
): CreateNotificationInput[] {
  const daysUntil = bookingDaysUntil(args.eventDate, today);
  const milestone = bookingReminderMilestone(daysUntil);
  if (milestone === null) return [];
  const isoDay = args.eventDate.toISOString().slice(0, 10);
  const day = weekdayDayMonthWords(args.eventDate);
  const when = whenWords(daysUntil);
  const priority =
    daysUntil <= 1 ? NotificationPriority.HIGH : NotificationPriority.NORMAL;
  const data = {
    bookingId: args.bookingId,
    quoteRequestId: args.quoteRequestId,
    providerId: args.providerId,
    daysUntil,
    // RA-BE-190: the notifications' bookings switch finds the reminders by this.
    reminder: true,
  };
  const key = (userId: string) =>
    `${userId}:booking:${args.bookingId}:REMINDER:${milestone}:${isoDay}`;
  const reminders: CreateNotificationInput[] = [
    {
      userId: args.customerUserId,
      weddingPlanId: args.weddingPlanId,
      type: NotificationType.BOOKING_UPDATED,
      priority,
      title: `حجزك مع ${args.providerName} ${when}`,
      body: gendered(
        `يوم ${day}. تواصل معه وتأكد من التفاصيل.`,
        `يوم ${day}. تواصلي معه وتأكدي من التفاصيل.`,
      ),
      entityType: "booking",
      entityId: args.bookingId,
      routeTarget: requesterQuoteRoute(args.weddingPlanId, args.quoteRequestId),
      data: {
        ...data,
        weddingPlanId: args.weddingPlanId,
        recipientAudience: "CUSTOMER",
      },
      dedupeKey: key(args.customerUserId),
    },
  ];
  if (args.providerUserId) {
    const who = customerNameForProvider(args.customerName);
    reminders.push({
      userId: args.providerUserId,
      type: NotificationType.BOOKING_UPDATED,
      priority,
      title: who ? `عندك حجز مع ${who} ${when}` : `عندك حجز ${when}`,
      body: `يوم ${day}.`,
      entityType: "booking",
      entityId: args.bookingId,
      routeTarget: providerRequestRoute(args.quoteRequestId),
      data: { ...data, recipientAudience: "PROVIDER" },
      dedupeKey: key(args.providerUserId),
    });
  }
  return reminders;
}

// ── After the booking (G25: B-22, B-23, B-24) ──────────────────────────

export type BookingAftercareEvent =
  | "COMPLETED"
  | "NOT_HAPPENED"
  | "DELIVERED"
  | "DELIVERY_CONFIRMED"
  | "CHANGE_REQUESTED"
  | "CHANGE_ACCEPTED"
  | "CHANGE_DECLINED";

/** B-22: «ما صار», as the customer reads why. */
const NOT_HAPPENED_WORDS: Readonly<Record<string, string>> = {
  CUSTOMER_NO_SHOW: "قال إن العرس لم يُقم في موعده",
  WE_DID_NOT_ATTEND: "قال إنه لم يحضر",
  FORCE_MAJEURE: "ظرف قاهر",
  OFFICIAL_DECISION: "قرار رسمي",
};

/** The customer's side of what follows a booking. */
export function bookingAftercareCustomerNotification(
  event: Extract<
    BookingAftercareEvent,
    "COMPLETED" | "NOT_HAPPENED" | "DELIVERED" | "CHANGE_ACCEPTED" | "CHANGE_DECLINED"
  >,
  args: BookingNotificationArgs & {
    customerUserId: string;
    weddingPlanId: string | null;
    providerName: string;
    reason?: string | null;
  },
): CreateNotificationInput {
  const day = weekdayDayMonthWords(args.eventDate);
  const copies: Record<typeof event, { title: string; body: AddressedText }> = {
    COMPLETED: {
      title: `ألف مبروك! كيف كان ${args.providerName}؟`,
      body: gendered(
        "قيّمه من نجمة إلى خمس، فتقييمك يساعد غيرك.",
        "قيّميه من نجمة إلى خمس، فتقييمك يساعد غيرك.",
      ),
    },
    NOT_HAPPENED: {
      title: `${args.providerName}: لم يُنفّذ الحجز`,
      body: args.reason && NOT_HAPPENED_WORDS[args.reason]
        ? `السبب: ${NOT_HAPPENED_WORDS[args.reason]}. إن كانت عندك ملاحظة فيمكنك التواصل مع الدعم.`
        : "إن كانت عندك ملاحظة فيمكنك التواصل مع الدعم.",
    },
    DELIVERED: {
      title: `سلّمك ${args.providerName}`,
      body: gendered(
        "افتح الحجز وأكّد أنك استلمت.",
        "افتحي الحجز وأكّدي أنك استلمتِ.",
      ),
    },
    CHANGE_ACCEPTED: {
      title: `${args.providerName} ثبّت الموعد الجديد`,
      body: `صار الحجز يوم ${day}.`,
    },
    CHANGE_DECLINED: {
      title: `${args.providerName} لا يستطيع الالتزام بالموعد الجديد`,
      body: args.reason
        ? `«${args.reason}». الحجز باقٍ على موعده.`
        : "الحجز باقٍ على موعده. يمكنك التحدث معه في المحادثة.",
    },
  };
  const copy = copies[event];
  return {
    userId: args.customerUserId,
    weddingPlanId: args.weddingPlanId,
    type: NotificationType.BOOKING_UPDATED,
    priority: event === "COMPLETED" ? NotificationPriority.NORMAL : NotificationPriority.HIGH,
    title: copy.title,
    body: copy.body,
    entityType: "booking",
    entityId: args.bookingId,
    routeTarget: requesterQuoteRoute(args.weddingPlanId, args.quoteRequestId),
    data: {
      bookingId: args.bookingId,
      quoteRequestId: args.quoteRequestId,
      providerId: args.providerId,
      weddingPlanId: args.weddingPlanId,
      bookingEvent: event,
      recipientAudience: "CUSTOMER",
    },
    dedupeKey: `${args.customerUserId}:booking:${args.bookingId}:${event}:${args.revision}`,
  };
}

/** The provider's side: a delivery confirmed, a new day asked. */
export function bookingAftercareProviderNotification(
  event: Extract<BookingAftercareEvent, "DELIVERY_CONFIRMED" | "CHANGE_REQUESTED">,
  args: BookingNotificationArgs & {
    providerUserId: string;
    customerName: string | null;
    toDate?: Date;
  },
): CreateNotificationInput {
  const who = customerNameForProvider(args.customerName) ?? "العميل";
  const copy =
    event === "DELIVERY_CONFIRMED"
      ? { title: `${who} استلم التسليم`, body: "تأكّد التسليم. شكرًا على عملك." }
      : {
          title: `${who} غيّر موعد العرس`,
          body: `من ${weekdayDayMonthWords(args.eventDate)} إلى ${weekdayDayMonthWords(
            args.toDate ?? args.eventDate,
          )}. ثبّت أو اعتذر.`,
        };
  return {
    userId: args.providerUserId,
    type: NotificationType.BOOKING_UPDATED,
    priority: NotificationPriority.HIGH,
    title: copy.title,
    body: copy.body,
    entityType: "booking",
    entityId: args.bookingId,
    routeTarget: providerRequestRoute(args.quoteRequestId),
    data: {
      bookingId: args.bookingId,
      quoteRequestId: args.quoteRequestId,
      providerId: args.providerId,
      bookingEvent: event,
      recipientAudience: "PROVIDER",
    },
    dedupeKey: `${args.providerUserId}:booking:${args.bookingId}:${event}:${args.revision}`,
  };
}
