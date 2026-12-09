import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import { Prisma } from "@prisma/client";
import { BookingsService } from "../src/marketplace/bookings.service";
import { withProviderUpdateFanOut } from "./support/owner-ports";
import { textFor } from "../src/shared-kernel/voice/address-form";

// Bookings without payment (V1 checklist 4.6), end to end through the
// service on an in-memory database: request, confirm, decline, cancel, the
// provider's calendar, and no double booking.

const customer = { id: "customer-1" } as any;
const stranger = { id: "stranger-1" } as any;
const providerUser = { id: "provider-user-1" } as any;

function fakeDatabase() {
  let sequence = 0;
  const providers = new Map<string, any>([
    [
      "provider-1",
      { id: "provider-1", userId: "provider-user-1", status: "ACTIVE", businessName: "الفنان علي" },
    ],
  ]);
  const quotes = new Map<string, any>();
  const bookings = new Map<string, any>();
  const blocked = new Map<string, any>();
  const offers = new Map<string, any>();
  const notifications: any[] = [];
  // Q-55 (أ): the agreement each accepted offer put in the money, by offer.
  const agreements = new Map<string, any>();
  const agreementWrites: any[] = [];
  const dayKey = (value: Date) => value.toISOString().slice(0, 10);
  // D189: his own calendar.
  const ownBookings = new Map<string, any>();
  const ownPayments: any[] = [];
  const receiptProfiles = new Map<string, any>();
  const decimalOrNull = (value: unknown) =>
    value === null || value === undefined ? null : new Prisma.Decimal(value as string);
  const ownMatches = (row: any, where: any) =>
    (!where.id || (typeof where.id === "string" ? row.id === where.id : row.id !== where.id.not)) &&
    row.providerId === where.providerId &&
    (where.cancelledAt !== null || row.cancelledAt === null) &&
    (!where.eventDate ||
      (where.eventDate instanceof Date
        ? dayKey(row.eventDate) === dayKey(where.eventDate)
        : (!where.eventDate.gte || row.eventDate >= where.eventDate.gte) &&
          (!where.eventDate.lte || row.eventDate <= where.eventDate.lte)));
  const withPayments = (row: any) => ({
    ...row,
    payments: ownPayments
      // As the repository reads them: deleted ones too, so they stay on the record.
      .filter((payment) => payment.bookingId === row.id)
      .sort((a, b) => a.receiptNo - b.receiptNo),
  });

  const addQuote = (id: string, overrides: Record<string, unknown> = {}) => {
    quotes.set(id, {
      id,
      userId: "customer-1",
      weddingPlanId: "plan-1",
      providerId: "provider-1",
      serviceId: null,
      status: "ACCEPTED",
      eventDate: new Date("2027-02-18T00:00:00Z"),
      contactName: "عريس تجربة",
      guestCount: 200,
      location: null,
      ...overrides,
    });
    offers.set(`offer-${id}`, {
      id: `offer-${id}`,
      quoteRequestId: id,
      providerId: "provider-1",
      status: "ACCEPTED",
      amount: new Prisma.Decimal(550000),
      currency: "YER",
    });
  };

  const bookingMatches = (row: any, where: any) =>
    (!where.id || (typeof where.id === "string" ? row.id === where.id : row.id !== where.id.not)) &&
    (!where.providerId || row.providerId === where.providerId) &&
    (!where.status || row.status === where.status) &&
    (!where.eventDate ||
      (where.eventDate instanceof Date
        ? dayKey(row.eventDate) === dayKey(where.eventDate)
        : where.eventDate.lt
          ? row.eventDate < where.eventDate.lt
          : row.eventDate >= where.eventDate.gte)) &&
    (!where.quoteRequestId || where.quoteRequestId.in.includes(row.quoteRequestId));

  const tx: any = {
    $queryRaw: async (query: { values: unknown[] }) =>
      providers.has(query.values[0] as string) ? [{ id: query.values[0] }] : [],
    provider: {
      findUnique: async ({ where }: any) =>
        where.id
          ? providers.get(where.id) ?? null
          : [...providers.values()].find((row) => row.userId === where.userId) ?? null,
    },
    quoteRequest: {
      findUnique: async ({ where }: any) => {
        const quote = quotes.get(where.id);
        if (!quote) return null;
        return {
          ...quote,
          offers: [...offers.values()].filter(
            (offer) => offer.quoteRequestId === quote.id && offer.status === "ACCEPTED",
          ),
          booking: [...bookings.values()].find((row) => row.quoteRequestId === quote.id) ?? null,
        };
      },
      findMany: async ({ where }: any) =>
        [...quotes.values()].filter(
          (row) => row.userId === where.userId && row.providerId === where.providerId,
        ),
    },
    booking: {
      findUnique: async ({ where }: any) => {
        const row = bookings.get(where.id);
        return row ? { ...row, quoteRequest: quotes.get(row.quoteRequestId) } : null;
      },
      findUniqueOrThrow: async ({ where }: any) => ({ ...bookings.get(where.id) }),
      count: async ({ where }: any) =>
        [...bookings.values()].filter((row) => bookingMatches(row, where)).length,
      // p28 «باقي N»: confirmed bookings per day from a day on.
      groupBy: async ({ where }: any) => {
        const days = new Map<string, any>();
        for (const row of [...bookings.values()].filter((row) => bookingMatches(row, where))) {
          const key = dayKey(row.eventDate);
          const group = days.get(key) ?? { eventDate: row.eventDate, _count: { _all: 0 } };
          group._count._all += 1;
          days.set(key, group);
        }
        return [...days.values()];
      },
      upsert: async ({ where, create, update }: any) => {
        const existing = [...bookings.values()].find(
          (row) => row.quoteRequestId === where.quoteRequestId,
        );
        const now = new Date(Date.now() + ++sequence);
        const row = existing
          ? { ...existing, ...update, updatedAt: now }
          : { id: `booking-${sequence}`, createdAt: now, updatedAt: now, ...create };
        bookings.set(row.id, row);
        return row;
      },
      updateMany: async ({ where, data }: any) => {
        const row = bookings.get(where.id);
        if (!row || row.status !== where.status) return { count: 0 };
        bookings.set(row.id, { ...row, ...data, updatedAt: new Date(Date.now() + ++sequence) });
        return { count: 1 };
      },
      findMany: async ({ where }: any) =>
        [...bookings.values()]
          .filter((row) =>
            where.providerId
              ? row.providerId === where.providerId &&
                (!where.status || row.status === where.status) &&
                (!where.eventDate ||
                  ((!where.eventDate.gte || row.eventDate >= where.eventDate.gte) &&
                    (!where.eventDate.lt || row.eventDate < where.eventDate.lt)))
              : row.status === where.status &&
                row.eventDate >= where.eventDate.gte &&
                row.eventDate <= where.eventDate.lte,
          )
          .map((row) => ({
            ...row,
            quoteRequest: quotes.get(row.quoteRequestId),
            quoteOffer: row.quoteOfferId ? (offers.get(row.quoteOfferId) ?? null) : null,
            provider: providers.get(row.providerId),
          })),
    },
    providerBlockedDate: {
      findUnique: async ({ where }: any) =>
        blocked.get(`${where.providerId_date.providerId}:${dayKey(where.providerId_date.date)}`) ?? null,
      upsert: async ({ create }: any) => {
        const row = { id: `blocked-${++sequence}`, createdAt: new Date(), ...create };
        blocked.set(`${create.providerId}:${dayKey(create.date)}`, row);
        return row;
      },
      deleteMany: async ({ where }: any) => {
        blocked.delete(`${where.providerId}:${dayKey(where.date)}`);
        return { count: 1 };
      },
      findMany: async ({ where }: any) =>
        [...blocked.values()].filter((row) => row.providerId === where.providerId),
    },
    // RA-BE-48: a booking asked again closes any change left waiting.
    bookingChange: {
      updateMany: async () => ({ count: 0 }),
    },
    // D189: his own calendar: bookings he took outside Aarast, their
    // payments with receipt numbers, and his receipts' header.
    providerOwnBooking: {
      count: async ({ where }: any) =>
        [...ownBookings.values()].filter((row) => ownMatches(row, where)).length,
      groupBy: async ({ by, where }: any) => {
        // As Prisma groups: one row per distinct value of the `by` fields.
        const groups = new Map<string, any>();
        for (const row of [...ownBookings.values()].filter((row) => ownMatches(row, where))) {
          const keyOf = (field: string) =>
            row[field] instanceof Date ? dayKey(row[field]) : String(row[field] ?? null);
          const key = by.map(keyOf).join("|");
          const group =
            groups.get(key) ??
            Object.fromEntries([...by.map((field: string) => [field, row[field] ?? null]), ["_count", { _all: 0 }]]);
          group._count._all += 1;
          groups.set(key, group);
        }
        return [...groups.values()];
      },
      findFirst: async ({ where }: any) => {
        const row = ownBookings.get(where.id);
        return row && row.providerId === where.providerId ? withPayments(row) : null;
      },
      findMany: async ({ where }: any) =>
        [...ownBookings.values()]
          .filter((row) => ownMatches(row, where))
          .sort((a, b) => a.eventDate.getTime() - b.eventDate.getTime())
          .map(withPayments),
      create: async ({ data }: any) => {
        const now = new Date(Date.now() + ++sequence);
        const row = {
          id: `own-${sequence}`,
          period: null,
          startTime: null,
          occasion: "WEDDING",
          clientPhone: null,
          price: null,
          currency: "YER",
          nextDueAmount: null,
          nextDueDate: null,
          note: null,
          cancelledAt: null,
          createdAt: now,
          updatedAt: now,
          ...data,
        };
        row.price = decimalOrNull(row.price);
        row.nextDueAmount = decimalOrNull(row.nextDueAmount);
        ownBookings.set(row.id, row);
        return withPayments(row);
      },
      updateMany: async ({ where, data }: any) => {
        const row = ownBookings.get(where.id);
        if (!row || row.providerId !== where.providerId || row.cancelledAt) return { count: 0 };
        const next = { ...row, ...data };
        if ("price" in data) next.price = decimalOrNull(data.price);
        if ("nextDueAmount" in data) next.nextDueAmount = decimalOrNull(data.nextDueAmount);
        ownBookings.set(row.id, next);
        return { count: 1 };
      },
    },
    providerOwnPayment: {
      aggregate: async ({ where, _sum, _max }: any) => {
        const rows = ownPayments.filter(
          (row) =>
            (!where.bookingId || row.bookingId === where.bookingId) &&
            (!where.providerId || row.providerId === where.providerId) &&
            (where.deletedAt !== null || row.deletedAt === null),
        );
        if (_sum) {
          return {
            _sum: {
              amount: rows.length
                ? rows.reduce((total, row) => total.plus(row.amount), new Prisma.Decimal(0))
                : null,
            },
          };
        }
        assert.ok(_max);
        return {
          _max: { receiptNo: rows.length ? Math.max(...rows.map((row) => row.receiptNo)) : null },
        };
      },
      create: async ({ data }: any) => {
        // @@unique([providerId, receiptNo])
        if (ownPayments.some((row) => row.providerId === data.providerId && row.receiptNo === data.receiptNo)) {
          throw new Error("P2002 providerId_receiptNo");
        }
        const row = {
          id: `payment-${++sequence}`,
          deletedAt: null,
          createdAt: new Date(Date.now() + sequence),
          dueChanged: false,
          dueBeforeAmount: null,
          dueBeforeDate: null,
          dueAfterAmount: null,
          dueAfterDate: null,
          ...data,
          amount: new Prisma.Decimal(data.amount),
        };
        row.dueBeforeAmount = decimalOrNull(row.dueBeforeAmount);
        row.dueAfterAmount = decimalOrNull(row.dueAfterAmount);
        ownPayments.push(row);
        return row;
      },
      updateMany: async ({ where, data }: any) => {
        const row = ownPayments.find(
          (row) =>
            row.id === where.id &&
            row.providerId === where.providerId &&
            row.bookingId === where.bookingId &&
            row.deletedAt === null,
        );
        if (!row) return { count: 0 };
        Object.assign(row, data);
        return { count: 1 };
      },
    },
    providerReceiptProfile: {
      findUnique: async ({ where }: any) => receiptProfiles.get(where.providerId) ?? null,
      upsert: async ({ where, create, update }: any) => {
        const existing = receiptProfiles.get(where.providerId);
        const row = existing
          ? { ...existing, ...update }
          : { firstReceiptNo: 1, businessName: null, phone: null, address: null, registration: null, footer: null, ...create };
        receiptProfiles.set(where.providerId, row);
        return row;
      },
    },
    // The accepted offer as its agreement reads it (Q-55).
    quoteOffer: {
      findUnique: async ({ where }: any) => {
        const offer = offers.get(where.id);
        if (!offer) return null;
        const provider = providers.get(offer.providerId);
        return {
          ...offer,
          quoteRequest: { ...quotes.get(offer.quoteRequestId), service: null },
          provider: {
            businessName: provider.businessName,
            userId: provider.userId,
            primaryCategoryId: "category-photo",
          },
          providerLinks: [],
        };
      },
    },
  };
  const prisma: any = {
    ...tx,
    $transaction: async (operation: (client: any) => Promise<unknown>) => operation(tx),
  };
  // Finance's port as the bookings read and write it: no agreement is
  // listed for B-18 here (tested on its own), and the agreement an accepted
  // offer makes is kept by offer (WeddingCost.quoteOfferId is unique).
  const finance: any = {
    listCostsForOffers: async () => [],
    markOfferBookingFellThrough: async () => 0,
    findCostForAcceptedOffer: async (_tx: unknown, offerId: string) =>
      agreements.get(offerId) ?? null,
    createCostFromAcceptedOffer: async (_tx: unknown, input: any) => {
      if (agreements.has(input.quoteOfferId)) throw new Error("P2002 quoteOfferId");
      agreementWrites.push(input);
      const cost = {
        id: `cost-${input.quoteOfferId}`,
        weddingPlanId: input.weddingPlanId,
        providerId: input.providerId,
        quoteOfferId: input.quoteOfferId,
        title: input.title,
        totalAmount: input.amount,
        paidAmount: new Prisma.Decimal(0),
        status: "OPEN",
        createdAt: new Date(),
        budgetCategory: { name: input.providerCategoryName ?? "أخرى" },
      };
      agreements.set(input.quoteOfferId, cost);
      return cost;
    },
  };
  // The plan's currency and the offer's category, as marketplace's
  // relations attach them from planning and catalog.
  const relations: any = {
    attachOfferContext: async (_tx: unknown, offer: any) => ({
      ...offer,
      quoteRequest: {
        ...offer.quoteRequest,
        weddingPlan: { id: offer.quoteRequest.weddingPlanId, currency: "YER" },
        service: null,
      },
    }),
    offerCategory: async () => ({ nameAr: "التصوير", slug: "photography" }),
  };
  return {
    prisma,
    quotes,
    bookings,
    notifications,
    addQuote,
    providers,
    offers,
    agreements,
    agreementWrites,
    finance,
    relations,
    ownBookings,
    ownPayments,
    prismaTx: tx,
  };
}

function service(
  db: ReturnType<typeof fakeDatabase>,
  { managesMoney = true, history }: { managesMoney?: boolean; history?: any } = {},
) {
  const permissions: any = {
    assertPlanReadableInTransaction: async (_tx: unknown, planId: string, user: any) => ({
      plan: { id: planId, ownerUserId: "customer-1", status: "PLANNING", persona: "GROOM" },
      isOwner: user.id === "customer-1",
      sharedMember: null,
    }),
    canManageProviders: () => true,
    canManageMoney: () => managesMoney,
  };
  const notifications: any = {
    createNotificationInTransaction: async (_tx: unknown, input: any) => {
      db.notifications.push(input);
      return null;
    },
  };
  return new BookingsService(
    db.prisma,
    permissions,
    withProviderUpdateFanOut(notifications),
    db.finance,
    undefined,
    undefined,
    undefined,
    undefined,
    db.relations,
    history,
  );
}

/** No customer keeps an agreement for these offers (B-18 is tested on its own). */
const noAgreements: any = {
  listCostsForOffers: async () => [],
  markOfferBookingFellThrough: async () => 0,
};

async function rejects(promise: Promise<unknown>, code: string) {
  await assert.rejects(promise, (error: any) => error?.response?.code === code);
}

test("a customer asks for the quote's day and the provider is told", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const bookings = service(db);

  const booking = await bookings.requestBooking(customer, "quote-1", {});

  assert.equal(booking.status, "REQUESTED");
  assert.equal(booking.eventDate, "2027-02-18");
  assert.equal(db.notifications.length, 1);
  assert.equal(db.notifications[0].userId, "provider-user-1");
  // B-19: a booking request is its own type, opening the request.
  assert.equal(db.notifications[0].type, "BOOKING_REQUESTED");
  assert.equal(db.notifications[0].routeTarget, "/provider/requests/quote-1");
});

// Q-55 (أ), D127: choosing an offer writes nothing in the money; asking for
// the booking puts the offer's agreement there, once per offer.
test("Q-55: asking for the booking writes the offer's agreement in the money, once", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const recorded: any[] = [];
  const history = {
    recordForContextInTransaction: async (_tx: unknown, _context: unknown, input: any) => {
      recorded.push(input);
      return null;
    },
  };
  const bookings = service(db, { history });

  const first = await bookings.requestBooking(customer, "quote-1", {});
  assert.equal(db.agreementWrites.length, 1);
  const written = db.agreementWrites[0];
  assert.equal(written.weddingPlanId, "plan-1");
  assert.equal(written.providerId, "provider-1");
  assert.equal(written.quoteOfferId, "offer-quote-1");
  assert.equal(written.amount.toString(), "550000");
  // No service named: the provider's name and his own category.
  assert.equal(written.title, "الفنان علي");
  assert.equal(written.providerCategoryName, "التصوير");
  assert.equal(written.providerCategorySlug, "photography");
  assert.equal(written.planPersona, "GROOM");
  // The money's history says the agreement came in, once.
  const money = recorded.filter((input) => input.section === "MONEY");
  assert.equal(money.length, 1);
  assert.equal(money[0].entityId, "cost-offer-quote-1");
  assert.equal(money[0].action, "CREATED");

  // Declined, then asked again: the agreement there is the one kept.
  await bookings.decideAsProvider(providerUser, first.id, "DECLINE", {});
  await bookings.requestBooking(customer, "quote-1", { eventDate: "2027-02-19" });
  assert.equal(db.agreementWrites.length, 1, "a request asked again writes no second agreement");
  assert.equal(recorded.filter((input) => input.section === "MONEY").length, 1);
});

test("Q-55: an agreement an older acceptance already wrote is left as it is", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  db.agreements.set("offer-quote-1", { id: "cost-old", quoteOfferId: "offer-quote-1" });

  const booking = await service(db).requestBooking(customer, "quote-1", {});
  assert.equal(booking.status, "REQUESTED");
  assert.equal(db.agreementWrites.length, 0);
  assert.equal(db.agreements.get("offer-quote-1").id, "cost-old");
});

// Q-65 (أ), D127: the request puts an agreement in the money, so it takes
// the money right; a helper without it is told who can, and nothing moves.
test("Q-65: a member without the money right cannot ask for the booking", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");

  await assert.rejects(
    service(db, { managesMoney: false }).requestBooking(customer, "quote-1", {}),
    (error: any) =>
      error?.getStatus?.() === 403 &&
      error?.response?.code === "BOOKING_NEEDS_MONEY_RIGHT" &&
      /صاحب الخطة/.test(error.response.message),
  );
  assert.equal(db.bookings.size, 0);
  assert.equal(db.agreementWrites.length, 0);
  assert.equal(db.notifications.length, 0);
});

test("a booking needs an accepted offer and a single open request", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1", { status: "RESPONDED" });
  db.addQuote("quote-2");
  const bookings = service(db);

  await rejects(bookings.requestBooking(customer, "quote-1", {}), "BOOKING_QUOTE_NOT_ACCEPTED");
  await bookings.requestBooking(customer, "quote-2", {});
  await rejects(bookings.requestBooking(customer, "quote-2", {}), "BOOKING_ALREADY_OPEN");
});

test("someone outside the quote cannot book on it", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  await assert.rejects(service(db).requestBooking(stranger, "quote-1", {}), /not found/i);
});

test("RA-BE-47: the provider cannot confirm a booking on a plan that was archived", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const first = await service(db).requestBooking(customer, "quote-1", {});
  // The couple archived the plan after asking; the request still waited.
  let planStatus = "ARCHIVED";
  const plans: any = {
    lockPlanRowForShareInTransaction: async () => [{ id: "plan-1" }],
    getPlan: async () => ({ id: "plan-1", ownerUserId: "customer-1", status: planStatus }),
  };
  const permissions: any = {
    assertPlanReadableInTransaction: async () => ({
      plan: { id: "plan-1", ownerUserId: "customer-1", status: "PLANNING" },
      isOwner: true,
      sharedMember: null,
    }),
    canManageProviders: () => true,
  };
  const notifications: any = withProviderUpdateFanOut({ createNotificationInTransaction: async () => null });
  const bookings = new BookingsService(
    db.prisma,
    permissions,
    notifications,
    noAgreements,
    undefined,
    undefined,
    plans,
  );

  await rejects(
    bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {}),
    "BOOKING_PLAN_ARCHIVED",
  );
  assert.equal(db.bookings.get(first.id)?.status, "REQUESTED");
  // Declining stays open, so the provider can answer the request.
  planStatus = "ARCHIVED";
  const declined = await bookings.decideAsProvider(providerUser, first.id, "DECLINE", { note: "انلغى" });
  assert.equal(declined.status, "DECLINED");
});

test("the provider confirms, the customer is told, and the day is taken", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  db.addQuote("quote-2", { userId: "customer-2" });
  const bookings = service(db);
  const first = await bookings.requestBooking(customer, "quote-1", {});

  const confirmed = await bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {});
  assert.equal(confirmed.status, "CONFIRMED");
  assert.equal(db.notifications.slice(-1)[0].userId, "customer-1");
  assert.match(db.notifications.slice(-1)[0].title, /^تأكّد حجزك مع /);

  // B-20: one wedding a day by default; another customer cannot even ask
  // for the day once it is full.
  await rejects(
    bookings.requestBooking({ id: "customer-2" } as any, "quote-2", {}),
    "BOOKING_DAY_FULL",
  );
});

test("two requests for one day: the second confirmation is refused (the day is full)", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  db.addQuote("quote-2");
  const bookings = service(db);
  const first = await bookings.requestBooking(customer, "quote-1", {});
  const second = await bookings.requestBooking(customer, "quote-2", {});

  await bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {});
  await rejects(
    bookings.decideAsProvider(providerUser, second.id, "CONFIRM", {}),
    "BOOKING_DAY_FULL",
  );
});

test("a decline can be followed by a new request for another day", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const bookings = service(db);
  const first = await bookings.requestBooking(customer, "quote-1", {});

  const declined = await bookings.decideAsProvider(providerUser, first.id, "DECLINE", { note: "مشغول" });
  assert.equal(declined.status, "DECLINED");
  assert.match(db.notifications.slice(-1)[0].title, /^اعتذر .+ عن يوم الخميس 18 فبراير$/);

  const again = await bookings.requestBooking(customer, "quote-1", { eventDate: "2027-02-19" });
  assert.equal(again.id, first.id);
  assert.equal(again.status, "REQUESTED");
  assert.equal(again.eventDate, "2027-02-19");
});

test("the customer cancels and the provider's day frees up", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const bookings = service(db);
  const first = await bookings.requestBooking(customer, "quote-1", {});
  await bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {});

  const cancelled = await bookings.cancelAsCustomer(customer, first.id, {});
  assert.equal(cancelled.status, "CANCELLED");
  assert.equal(cancelled.cancelledBy, "CUSTOMER");
  assert.equal(db.notifications.slice(-1)[0].userId, "provider-user-1");
  await rejects(
    bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {}),
    "BOOKING_NOT_ALLOWED",
  );
});

test("a blocked day refuses requests and cannot block over a confirmed booking", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  db.addQuote("quote-2", { eventDate: new Date("2027-03-01T00:00:00Z") });
  const bookings = service(db);

  await bookings.blockDate(providerUser, "2027-02-18");
  assert.deepEqual(await bookings.listBlockedDates(providerUser), ["2027-02-18"]);
  await rejects(bookings.requestBooking(customer, "quote-1", {}), "BOOKING_DATE_UNAVAILABLE");

  const booking = await bookings.requestBooking(customer, "quote-2", {});
  await bookings.decideAsProvider(providerUser, booking.id, "CONFIRM", {});
  await rejects(bookings.blockDate(providerUser, "2027-03-01"), "BOOKING_DATE_HAS_BOOKING");

  await bookings.unblockDate(providerUser, "2027-02-18");
  assert.equal((await bookings.requestBooking(customer, "quote-1", {})).status, "REQUESTED");
});

// B-20: the old one-a-day unique index (and its P2002 mapping) is gone; the
// count under the provider's row lock is the guard. Its race on a real
// database is in `scripts/smoke/booking-smoke.ts`.
test("a day takes the provider's number of confirmations, and a lowered number keeps them", async () => {
  const db = fakeDatabase();
  db.providers.get("provider-1").dailyBookingCapacity = 2;
  for (const id of ["quote-1", "quote-2", "quote-3"]) db.addQuote(id);
  const bookings = service(db);
  const [a, b, c] = [
    await bookings.requestBooking(customer, "quote-1", {}),
    await bookings.requestBooking(customer, "quote-2", {}),
    await bookings.requestBooking(customer, "quote-3", {}),
  ];

  await bookings.decideAsProvider(providerUser, a.id, "CONFIRM", {});
  await bookings.decideAsProvider(providerUser, b.id, "CONFIRM", {});
  await rejects(bookings.decideAsProvider(providerUser, c.id, "CONFIRM", {}), "BOOKING_DAY_FULL");

  // He lowers it to one: both confirmed bookings stay, the day stays full.
  db.providers.get("provider-1").dailyBookingCapacity = 1;
  assert.equal(db.bookings.get(a.id).status, "CONFIRMED");
  assert.equal(db.bookings.get(b.id).status, "CONFIRMED");
  await rejects(bookings.decideAsProvider(providerUser, c.id, "CONFIRM", {}), "BOOKING_DAY_FULL");

  // A cancellation frees a seat only once the count is under the number.
  await bookings.cancelAsCustomer(customer, a.id, {});
  await rejects(bookings.decideAsProvider(providerUser, c.id, "CONFIRM", {}), "BOOKING_DAY_FULL");
  await bookings.cancelAsCustomer(customer, b.id, {});
  assert.equal(
    (await bookings.decideAsProvider(providerUser, c.id, "CONFIRM", {})).status,
    "CONFIRMED",
  );
});

test("a suspended provider confirms nothing and closes no day", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  db.addQuote("quote-2");
  const bookings = service(db);
  const first = await bookings.requestBooking(customer, "quote-1", {});
  db.providers.get("provider-1").status = "SUSPENDED";

  await rejects(
    bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {}),
    "PROVIDER_NOT_ACTIVE",
  );
  await rejects(bookings.blockDate(providerUser, "2027-03-01"), "PROVIDER_NOT_ACTIVE");
  await rejects(bookings.requestBooking(customer, "quote-2", {}), "PROVIDER_NOT_ACTIVE");
});

test("the provider reads agreed, paid and left on his booking, and the month's totals per currency", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  db.offers.get("offer-quote-1").currency = "YER";
  const finance: any = {
    listCostsForOffers: async (_client: unknown, ids: string[]) =>
      ids.includes("offer-quote-1")
        ? [
            {
              id: "cost-1",
              quoteOfferId: "offer-quote-1",
              budgetCategoryId: "item-1",
              totalAmount: new Prisma.Decimal(550000),
              paidAmount: new Prisma.Decimal(100000),
              status: "PARTIALLY_PAID",
              lastPaidAt: new Date("2026-12-12T10:00:00Z"),
            },
          ]
        : [],
    markOfferBookingFellThrough: async () => 1,
    // The customer's agreement for this offer is already in his money.
    findCostForAcceptedOffer: async () => ({ id: "cost-1" }),
  };
  const bookings = new BookingsService(
    db.prisma,
    { assertPlanReadableInTransaction: async () => ({ plan: { id: "plan-1", status: "PLANNING" }, isOwner: true, sharedMember: null }), canManageProviders: () => true, canManageMoney: () => true } as any,
    withProviderUpdateFanOut({ createNotificationInTransaction: async () => null }) as any,
    finance,
    undefined,
    undefined,
    undefined,
    undefined,
    db.relations,
  );
  const requested = await bookings.requestBooking(customer, "quote-1", {});
  await bookings.decideAsProvider(providerUser, requested.id, "CONFIRM", {});

  const ledger = await bookings.ledgerForProvider(providerUser, "2027-02");
  assert.deepEqual(ledger.totals, [
    { currency: "YER", agreed: "550000.00", paid: "100000.00", left: "450000.00", bookings: 1 },
  ]);
  assert.deepEqual(ledger.bookings[0].money, {
    agreed: "550000.00",
    paid: "100000.00",
    left: "450000.00",
    currency: "YER",
    lastPaidAt: new Date("2026-12-12T10:00:00Z"),
  });
  // Only the three totals: no payment, payer, receipt or note.
  assert.deepEqual(Object.keys(ledger.bookings[0].money!).sort(), [
    "agreed",
    "currency",
    "lastPaidAt",
    "left",
    "paid",
  ]);
  assert.deepEqual((await bookings.ledgerForProvider(providerUser, "2027-03")).totals, []);
  await rejects(bookings.ledgerForProvider(providerUser, "2027-13"), "LEDGER_INVALID_MONTH");
});

// F10: a review needs a confirmed booking whose day has passed.
test("a customer without a completed booking cannot review the provider", async () => {
  const { marketplaceService, catalogWithoutMoneyLinks } = await import("./support/owner-ports");
  const { FinancePortService } = await import(
    "../src/modules/finance/infrastructure/finance-port.service"
  );
  let completedBookings = 0;
  const prisma: any = {
    $transaction: async (operation: (tx: any) => Promise<unknown>) => operation(prisma),
    $queryRaw: async () => [{ id: "11111111-1111-4111-8111-111111111111" }],
    provider: {
      findFirst: async () => ({ id: "11111111-1111-4111-8111-111111111111", userId: "owner", status: "ACTIVE" }),
      findUnique: async () => ({ id: "11111111-1111-4111-8111-111111111111", userId: "owner", status: "ACTIVE" }),
    },
    providerReview: { findUnique: async () => null },
    quoteRequest: { findMany: async () => [{ id: "quote-1" }] },
    booking: { count: async () => completedBookings },
  };
  const marketplace = marketplaceService(prisma, {} as any, {} as any, {} as any, new FinancePortService(catalogWithoutMoneyLinks));

  await assert.rejects(
    marketplace.createReview(customer, "11111111-1111-4111-8111-111111111111", { rating: 5 } as any),
    (error: any) => error?.response?.code === "REVIEW_REQUIRES_COMPLETED_BOOKING",
  );
});

test("a confirmed booking reminds both sides a week and a day before, once each", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const sent = new Set<string>();
  const bookings = new BookingsService(
    db.prisma,
    {
      assertPlanReadableInTransaction: async (_tx: unknown, planId: string) => ({
        plan: { id: planId, ownerUserId: "customer-1", status: "PLANNING" },
        isOwner: true,
        sharedMember: null,
      }),
      canManageProviders: () => true,
      canManageMoney: () => true,
    } as any,
    withProviderUpdateFanOut({
      // The real notifications row is unique on its dedupe key.
      createNotificationInTransaction: async (_tx: unknown, input: any) => {
        if (sent.has(input.dedupeKey)) {
          throw new Prisma.PrismaClientKnownRequestError("dup", {
            code: "P2002",
            clientVersion: "test",
          });
        }
        sent.add(input.dedupeKey);
        db.notifications.push(input);
        return { id: input.dedupeKey };
      },
    }) as any,
    db.finance,
    undefined,
    undefined,
    undefined,
    undefined,
    db.relations,
  );
  const requested = await bookings.requestBooking(customer, "quote-1", {});
  await bookings.decideAsProvider(providerUser, requested.id, "CONFIRM", {});
  db.notifications.length = 0;

  // The booking day is 2027-02-18 (Yemen time).
  const at = (day: string) => new Date(`${day}T09:00:00Z`);
  assert.deepEqual(await bookings.sendDueReminders(at("2027-02-01")), { sent: 0, failures: [] });

  const week = await bookings.sendDueReminders(at("2027-02-11"));
  assert.equal(week.sent, 2);
  assert.deepEqual(db.notifications.map((n) => n.userId).sort(), ["customer-1", "provider-user-1"]);
  // B5: the customer's line comes in both forms; the writer picks hers.
  // B-38: how far and the day in words (no «2027-02-18»).
  assert.match(textFor("MASCULINE", db.notifications[0].title), /بعد 7 أيام$/);
  assert.match(textFor("MASCULINE", db.notifications[0].body), /^يوم الخميس 18 فبراير\. تواصل معه/);
  assert.match(textFor("FEMININE", db.notifications[0].body), /^يوم الخميس 18 فبراير\. تواصلي معه/);

  // The next hourly scans inside the same window send nothing again.
  assert.equal((await bookings.sendDueReminders(at("2027-02-12"))).sent, 0);

  const dayBefore = await bookings.sendDueReminders(at("2027-02-17"));
  assert.equal(dayBefore.sent, 2);
  assert.match(textFor("MASCULINE", db.notifications.slice(-1)[0].title), /غدًا$/);
  assert.equal(db.notifications.slice(-1)[0].priority, "HIGH");

  // The day itself and after: nothing.
  assert.equal((await bookings.sendDueReminders(at("2027-02-18"))).sent, 0);
});

// M-2 (Q-45, D124): a plan the owner asked to delete is closed; its bookings are not reminded.
test("a booking whose plan is pending deletion is not reminded, and is again once he takes it back", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const base = service(db);
  const requested = await base.requestBooking(customer, "quote-1", {});
  await base.decideAsProvider(providerUser, requested.id, "CONFIRM", {});
  db.notifications.length = 0;

  let deletionRequestedAt: Date | null = new Date("2027-02-10T00:00:00Z");
  const plans: any = {
    getPlan: async () => ({ id: "plan-1", ownerUserId: "customer-1", status: "PLANNING", deletionRequestedAt }),
  };
  const permissions: any = { canManageProviders: () => true };
  const notifications: any = {
    createNotificationInTransaction: async (_tx: unknown, input: any) => {
      db.notifications.push(input);
      return { id: input.dedupeKey };
    },
  };
  const bookings = new BookingsService(
    db.prisma, permissions, withProviderUpdateFanOut(notifications), noAgreements, undefined, undefined, plans,
  );

  const week = await bookings.sendDueReminders(new Date("2027-02-11T09:00:00Z"));
  assert.deepEqual(week, { sent: 0, failures: [] });
  assert.equal(db.notifications.length, 0);

  deletionRequestedAt = null;
  assert.equal((await bookings.sendDueReminders(new Date("2027-02-11T10:00:00Z"))).sent, 2);
});

test("a cancelled booking is not reminded", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const bookings = service(db);
  const requested = await bookings.requestBooking(customer, "quote-1", {});
  await bookings.decideAsProvider(providerUser, requested.id, "CONFIRM", {});
  await bookings.cancelAsCustomer(customer, requested.id, {});
  db.notifications.length = 0;

  const result = await bookings.sendDueReminders(new Date("2027-02-17T09:00:00Z"));
  assert.equal(result.sent, 0);
  assert.equal(db.notifications.length, 0);
});

// RA-BE-138 (Q-34 (ب)): the item an accepted offer made stays when the
// provider declines or cancels; it is marked for «يحتاج انتباهك», the notice
// says so, and asking again or a confirmation clears the mark.
test("RA-BE-138: a provider's decline keeps the item, marks it and says so; asking again clears it", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const marks: Array<[string, Date | null]> = [];
  const finance: any = {
    listCostsForOffers: async () => [],
    markOfferBookingFellThrough: async (_tx: unknown, offerId: string, at: Date | null) => {
      marks.push([offerId, at]);
      return 1;
    },
    // The item the offer made is in the money (Q-55: since the request).
    findCostForAcceptedOffer: async () => ({ id: "cost-1" }),
  };
  const permissions: any = {
    assertPlanReadableInTransaction: async (_tx: unknown, planId: string) => ({
      plan: { id: planId, ownerUserId: "customer-1", status: "PLANNING" },
      isOwner: true,
      sharedMember: null,
    }),
    canManageProviders: () => true,
    canManageMoney: () => true,
  };
  const notifications: any = {
    createNotificationInTransaction: async (_tx: unknown, input: any) => {
      db.notifications.push(input);
      return null;
    },
  };
  const bookings = new BookingsService(
    db.prisma,
    permissions,
    withProviderUpdateFanOut(notifications),
    finance,
    undefined,
    undefined,
    undefined,
    undefined,
    db.relations,
  );
  const first = await bookings.requestBooking(customer, "quote-1", {});
  const offerId = db.bookings.get(first.id)!.quoteOfferId;
  assert.deepEqual(marks, [[offerId, null]], "a request is a live item again");

  await bookings.decideAsProvider(providerUser, first.id, "DECLINE", { note: "مشغول" });
  assert.equal(marks.length, 2);
  assert.equal(marks[1][0], offerId);
  assert.ok(marks[1][1] instanceof Date);
  const notice = db.notifications.slice(-1)[0];
  assert.match(notice.body.masculine, /بنده ما زال في «اتفقت على»/);
  assert.match(notice.body.feminine, /احذفيه/);

  await bookings.requestBooking(customer, "quote-1", { eventDate: "2027-02-19" });
  assert.deepEqual(marks[2], [offerId, null]);
  await bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {});
  assert.deepEqual(marks[3], [offerId, null]);
  await bookings.decideAsProvider(providerUser, first.id, "CANCEL", {});
  assert.ok(marks[4][1] instanceof Date, "a provider's cancel marks it too");
  assert.match(db.notifications.slice(-1)[0].body.masculine, /بنده ما زال/);
});

test("RA-BE-138: a decline with no item left says nothing of money", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  const bookings = service(db);
  const first = await bookings.requestBooking(customer, "quote-1", {});
  await bookings.decideAsProvider(providerUser, first.id, "DECLINE", {});
  assert.doesNotMatch(JSON.stringify(db.notifications.slice(-1)[0].body), /بنده/);
});

// RA-MO-338 (Q-51 (أ), D80): every participant reads all of the plan's
// bookings, without amounts; confirming and cancelling stay with whoever
// may act on the request (the owner and partner, or the member who asked).
test("RA-MO-338: every participant reads the plan's bookings; acting stays with the request's side", async () => {
  const row = (id: string, userId: string) => ({
    id,
    quoteRequestId: `quote-${id}`,
    quoteOfferId: `offer-${id}`,
    providerId: "provider-1",
    eventDate: new Date("2099-02-18T00:00:00Z"),
    status: "CONFIRMED",
    cancelledBy: null,
    note: "رقم القاعة عند أبوي",
    confirmedAt: new Date(0),
    declinedAt: null,
    cancelledAt: null,
    createdAt: new Date(0),
    updatedAt: new Date(0),
    changes: [],
    quoteRequest: { userId, weddingPlanId: "plan-1", contactName: "x" },
    provider: { businessName: id === "owners" ? "قاعة السعادة" : "الفنان علي" },
  });
  const rows = [row("owners", "owner-1"), row("helpers", "helper-1")];
  const db: any = {
    booking: { findMany: async () => rows },
  };
  db.$transaction = async (operation: any) => operation(db);
  const readAs = (manages: boolean, owner: boolean) =>
    new BookingsService(
      db,
      {
        assertPlanReadableInTransaction: async () => ({
          plan: { id: "plan-1", ownerUserId: "owner-1", status: "PLANNING" },
          isOwner: owner,
          sharedMember: owner ? null : { role: manages ? "HELPER" : "VIEWER" },
        }),
        canManageProviders: () => manages,
      } as any,
      {} as any,
      noAgreements,
    );

  const helper = await readAs(true, false).listForPlan({ id: "helper-1" } as any, "plan-1");
  assert.deepEqual(
    helper.map((booking: any) => [booking.providerName, booking.canAct]),
    [["قاعة السعادة", false], ["الفنان علي", true]],
  );
  // Another's booking is read without its note, links or offer.
  assert.equal("note" in helper[0], false);
  assert.equal("quoteOfferId" in helper[0], false);
  assert.equal((helper[1] as any).note, "رقم القاعة عند أبوي");

  const viewer = await readAs(false, false).listForPlan({ id: "viewer-1" } as any, "plan-1");
  assert.deepEqual(
    viewer.map((booking: any) => [booking.providerName, booking.status, booking.canAct]),
    [["قاعة السعادة", "CONFIRMED", false], ["الفنان علي", "CONFIRMED", false]],
  );

  const owner = await readAs(true, true).listForPlan({ id: "owner-1" } as any, "plan-1");
  assert.deepEqual(owner.map((booking: any) => booking.canAct), [true, true]);
});

// ── D189: his own calendar ─────────────────────────────────────────────────

const ownBooking = (overrides: Record<string, unknown> = {}) =>
  ({ eventDate: "2027-02-20", clientName: "  أبو سالم  ", ...overrides }) as any;

test("D189: a booking he took outside Aarast records its deposit as receipt 1, the next payment as 2", async () => {
  const db = fakeDatabase();
  const bookings = service(db);

  const created = await bookings.createOwnBooking(
    providerUser,
    ownBooking({
      period: "EVENING",
      startTime: "20:30",
      occasion: "MILKA",
      clientPhone: "٧٧٧ 123 456",
      price: 500000,
      deposit: 100000,
      depositPaidOn: "2026-12-01",
      nextDueAmount: 150000,
      nextDueDate: "2027-01-15",
      note: "  القاعة الكبرى ",
    }),
  );
  assert.equal(created.clientName, "أبو سالم");
  assert.equal(created.clientPhone, "777 123 456", "his digits, written the phone's way");
  assert.equal(created.eventDate, "2027-02-20");
  assert.equal(created.period, "EVENING");
  assert.equal(created.startTime, "20:30");
  assert.equal(created.occasion, "MILKA");
  assert.equal(created.note, "القاعة الكبرى");
  assert.equal(created.price, 500000);
  assert.equal(created.received, 100000);
  assert.equal(created.remaining, 400000);
  assert.deepEqual(
    created.payments.map((payment) => [payment.amount, payment.paidOn, payment.receiptNo]),
    [[100000, "2026-12-01", 1]],
  );

  // Less than the next due leaves it as he wrote it.
  const partly = await bookings.addOwnPayment(providerUser, created.id, { amount: 50000 });
  assert.equal(partly.payments[1].receiptNo, 2);
  assert.equal(partly.nextDueAmount, 150000);
  assert.equal(partly.nextDueDate, "2027-01-15");
  // At least the next due meets it: it clears with its day.
  const met = await bookings.addOwnPayment(providerUser, created.id, { amount: 150000, paidOn: "2026-12-05" });
  assert.deepEqual(met.payments.map((payment) => payment.receiptNo), [1, 2, 3]);
  assert.equal(met.received, 300000);
  assert.equal(met.remaining, 200000);
  assert.equal(met.nextDueAmount, null);
  assert.equal(met.nextDueDate, null);

  // Without a price nothing is «remaining», and nothing is over it.
  const open = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ eventDate: "2027-02-21", deposit: 70000 }),
  );
  assert.equal(open.price, null);
  assert.equal(open.remaining, null);
  assert.equal(open.payments[0].receiptNo, 4, "one numbering for all his bookings");
  assert.equal(open.payments[0].paidOn.length, 10, "today when no day is given");
});

test("D189: what he received never goes over the agreed price", async () => {
  const db = fakeDatabase();
  const bookings = service(db);
  await rejects(
    bookings.createOwnBooking(providerUser, ownBooking({ price: 100000, deposit: 100001 })),
    "OWN_BOOKING_PAID_OVER_PRICE",
  );
  assert.equal(db.ownBookings.size, 0, "nothing written");

  const booking = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ price: 100000, deposit: 60000 }),
  );
  await rejects(
    bookings.addOwnPayment(providerUser, booking.id, { amount: 40001 }),
    "OWN_BOOKING_PAID_OVER_PRICE",
  );
  assert.equal((await bookings.addOwnPayment(providerUser, booking.id, { amount: 40000 })).remaining, 0);
  await rejects(
    bookings.updateOwnBooking(providerUser, booking.id, { price: 90000 }),
    "OWN_BOOKING_PAID_OVER_PRICE",
  );
  assert.equal((await bookings.updateOwnBooking(providerUser, booking.id, { price: 120000 })).remaining, 20000);
  assert.equal((await bookings.updateOwnBooking(providerUser, booking.id, { price: null })).price, null);
});

test("D189: the next payment he writes is never over what is left of the price", async () => {
  const db = fakeDatabase();
  const bookings = service(db);
  await rejects(
    bookings.createOwnBooking(providerUser, ownBooking({ price: 100000, deposit: 30000, nextDueAmount: 70001 })),
    "OWN_BOOKING_NEXT_DUE_OVER_REMAINING",
  );
  assert.equal(db.ownBookings.size, 0, "nothing written");

  const booking = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ price: 100000, deposit: 30000, nextDueAmount: 70000 }),
  );
  assert.equal(booking.nextDueAmount, 70000, "all that is left is a next payment");
  await rejects(
    bookings.updateOwnBooking(providerUser, booking.id, { nextDueAmount: 80000 }),
    "OWN_BOOKING_NEXT_DUE_OVER_REMAINING",
  );
  // A lower price that leaves less than the next payment he wrote is refused too.
  await rejects(
    bookings.updateOwnBooking(providerUser, booking.id, { price: 90000 }),
    "OWN_BOOKING_NEXT_DUE_OVER_REMAINING",
  );
  assert.equal((await bookings.updateOwnBooking(providerUser, booking.id, { price: 120000 })).nextDueAmount, 70000);

  // Payments under it leave it, but never over what is now left: 120,000
  // less 30,000 and 60,000 leaves 30,000, so the next payment is 30,000.
  const paid = await bookings.addOwnPayment(providerUser, booking.id, { amount: 60000 });
  assert.equal(paid.remaining, 30000);
  assert.equal(paid.nextDueAmount, 30000);

  // Without a price nothing is «left», so any next payment stands.
  const open = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ eventDate: "2027-02-21", nextDueAmount: 500000 }),
  );
  assert.equal(open.nextDueAmount, 500000);
});

test("D189: money is received today or before, never on a day to come (MONEY-09)", async () => {
  const db = fakeDatabase();
  const bookings = service(db);
  await rejects(
    bookings.createOwnBooking(
      providerUser,
      ownBooking({ price: 100000, deposit: 10000, depositPaidOn: "2099-01-01" }),
    ),
    "OWN_PAYMENT_DATE_IN_FUTURE",
  );
  assert.equal(db.ownBookings.size, 0, "nothing written");
  const booking = await bookings.createOwnBooking(providerUser, ownBooking({ price: 100000 }));
  await rejects(
    bookings.addOwnPayment(providerUser, booking.id, { amount: 1000, paidOn: "2099-01-01" }),
    "OWN_PAYMENT_DATE_IN_FUTURE",
  );
  const past = await bookings.addOwnPayment(providerUser, booking.id, {
    amount: 1000,
    paidOn: "2026-01-05",
  });
  assert.equal(past.payments[0].paidOn, "2026-01-05");
});

test("D195 (3): his booking keeps the currency he picked, and it changes only before a payment", async () => {
  const db = fakeDatabase();
  const bookings = service(db);

  const rials = await bookings.createOwnBooking(providerUser, ownBooking({ price: 100000 }));
  assert.equal(rials.currency, "YER", "rials when he picks none");

  const dollars = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ eventDate: "2027-02-21", price: 2000, currency: "USD", deposit: 500 }),
  );
  assert.equal(dollars.currency, "USD");
  assert.equal(db.ownBookings.get(dollars.id).currency, "USD", "written with the booking");
  assert.equal(dollars.received, 500);
  const paid = await bookings.addOwnPayment(providerUser, dollars.id, { amount: 300 });
  assert.equal(paid.currency, "USD", "its payments are in its currency");
  assert.deepEqual((await bookings.listOwnBookings(providerUser, { from: "2027-01-01" })).map((row) => row.currency), [
    "YER",
    "USD",
  ]);

  // No payment yet: he may correct it.
  assert.equal((await bookings.updateOwnBooking(providerUser, rials.id, { currency: "SAR" })).currency, "SAR");
  // A payment recorded fixes it; the same currency sent again is no change.
  await rejects(
    bookings.updateOwnBooking(providerUser, dollars.id, { currency: "YER" }),
    "OWN_BOOKING_CURRENCY_LOCKED",
  );
  assert.equal(db.ownBookings.get(dollars.id).currency, "USD", "nothing written");
  assert.equal(
    (await bookings.updateOwnBooking(providerUser, dollars.id, { currency: "USD", note: "x" })).note,
    "x",
  );
  // Its payments deleted as wrong entries, it is free again.
  for (const payment of paid.payments) {
    await bookings.deleteOwnPayment(providerUser, dollars.id, payment.id);
  }
  assert.equal((await bookings.updateOwnBooking(providerUser, dollars.id, { currency: "SAR" })).currency, "SAR");
});

test("D189: a payment deleted as a mistake gives back the due it met, its day too", async () => {
  const db = fakeDatabase();
  const bookings = service(db);

  // 100,000 due on Thursday; he records it on the booking by mistake.
  const booking = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ price: 500000, nextDueAmount: 100000, nextDueDate: "2027-01-14" }),
  );
  const met = await bookings.addOwnPayment(providerUser, booking.id, { amount: 100000 });
  assert.equal(met.nextDueAmount, null);
  assert.equal(met.nextDueDate, null);
  const wrong = met.payments[met.payments.length - 1];
  const undone = await bookings.deleteOwnPayment(providerUser, booking.id, wrong.id);
  assert.equal(undone.remaining, 500000, "the amount is back in the rest");
  assert.equal(undone.nextDueAmount, 100000, "and the due with it");
  assert.equal(undone.nextDueDate, "2027-01-14", "on the day he was owed it");

  // A smaller payment that lowered the due to the rest gives it back whole.
  const tight = await bookings.createOwnBooking(
    providerUser,
    ownBooking({
      eventDate: "2027-03-01",
      price: 300000,
      deposit: 100000,
      nextDueAmount: 200000,
      nextDueDate: "2027-02-01",
    }),
  );
  const lowered = await bookings.addOwnPayment(providerUser, tight.id, { amount: 150000 });
  assert.equal(lowered.nextDueAmount, 50000);
  const back = await bookings.deleteOwnPayment(providerUser, tight.id, lowered.payments[lowered.payments.length - 1].id);
  assert.equal(back.nextDueAmount, 200000);
  assert.equal(back.nextDueDate, "2027-02-01");

  // Two wrong entries, the older deleted first: the first due comes back
  // whole once both are gone, not what the second one met.
  const twice = await bookings.createOwnBooking(
    providerUser,
    ownBooking({
      eventDate: "2027-03-04",
      price: 300000,
      deposit: 100000,
      nextDueAmount: 200000,
      nextDueDate: "2027-02-01",
    }),
  );
  const first = await bookings.addOwnPayment(providerUser, twice.id, { amount: 150000 });
  assert.equal(first.nextDueAmount, 50000);
  const second = await bookings.addOwnPayment(providerUser, twice.id, { amount: 50000 });
  assert.equal(second.nextDueAmount, null);
  const firstId = first.payments[first.payments.length - 1].id;
  const secondId = second.payments[second.payments.length - 1].id;
  const halfway = await bookings.deleteOwnPayment(providerUser, twice.id, firstId);
  assert.equal(halfway.nextDueAmount, null, "the later payment still met it");
  const whole = await bookings.deleteOwnPayment(providerUser, twice.id, secondId);
  assert.equal(whole.nextDueAmount, 200000);
  assert.equal(whole.nextDueDate, "2027-02-01");

  // A due he wrote again after the payment is his: deleting it leaves his.
  const again = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ eventDate: "2027-03-02", price: 500000, nextDueAmount: 100000, nextDueDate: "2027-01-14" }),
  );
  const paid = await bookings.addOwnPayment(providerUser, again.id, { amount: 100000 });
  await bookings.updateOwnBooking(providerUser, again.id, {
    nextDueAmount: 50000,
    nextDueDate: "2027-02-10",
  });
  const kept = await bookings.deleteOwnPayment(providerUser, again.id, paid.payments[paid.payments.length - 1].id);
  assert.equal(kept.nextDueAmount, 50000);
  assert.equal(kept.nextDueDate, "2027-02-10");

  // A payment that touched no due gives nothing back.
  const plain = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ eventDate: "2027-03-03", price: 500000 }),
  );
  const loose = await bookings.addOwnPayment(providerUser, plain.id, { amount: 1000 });
  const none = await bookings.deleteOwnPayment(providerUser, plain.id, loose.payments[loose.payments.length - 1].id);
  assert.equal(none.nextDueAmount, null);
  assert.equal(none.nextDueDate, null);
});

test("D189: a day he closed or filled refuses his own booking; a cancelled one frees it", async () => {
  const db = fakeDatabase();
  const bookings = service(db);

  await bookings.blockDate(providerUser, "2027-02-18");
  await rejects(
    bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-02-18" })),
    "OWN_BOOKING_DAY_CLOSED",
  );
  // A day already gone is his to record (owner 2026-12-08): weddings he took before the app.
  const past = await bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2020-01-01" }));
  assert.equal(past.eventDate, "2020-01-01");

  const first = await bookings.createOwnBooking(providerUser, ownBooking());
  await rejects(bookings.createOwnBooking(providerUser, ownBooking()), "OWN_BOOKING_DAY_FULL");
  // A day holding his booking cannot be closed, as with a confirmed one.
  await rejects(bookings.blockDate(providerUser, "2027-02-20"), "BOOKING_DATE_HAS_BOOKING");

  // Moved: the new day is checked without counting itself.
  const other = await bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-02-22" }));
  await rejects(
    bookings.updateOwnBooking(providerUser, other.id, { eventDate: "2027-02-20" }),
    "OWN_BOOKING_DAY_FULL",
  );
  await rejects(
    bookings.updateOwnBooking(providerUser, other.id, { eventDate: "2027-02-18" }),
    "OWN_BOOKING_DAY_CLOSED",
  );
  const same = await bookings.updateOwnBooking(providerUser, first.id, {
    eventDate: "2027-02-20",
    clientPhone: null,
    period: "MORNING",
  });
  assert.equal(same.eventDate, "2027-02-20");
  assert.equal(same.period, "MORNING");

  const cancelled = await bookings.cancelOwnBooking(providerUser, first.id);
  assert.ok(cancelled.cancelledAt);
  await rejects(bookings.cancelOwnBooking(providerUser, first.id), "OWN_BOOKING_NOT_FOUND");
  await rejects(
    bookings.updateOwnBooking(providerUser, first.id, { note: "x" }),
    "OWN_BOOKING_NOT_FOUND",
  );
  assert.equal(
    (await bookings.updateOwnBooking(providerUser, other.id, { eventDate: "2027-02-20" })).eventDate,
    "2027-02-20",
    "the cancelled one gave its seat back",
  );
  await bookings.cancelOwnBooking(providerUser, other.id);
  await bookings.blockDate(providerUser, "2027-02-20");
});

test("D189: one who works in two periods takes a morning and an evening booking on one day", async () => {
  const db = fakeDatabase();
  const bookings = service(db);
  db.providers.get("provider-1").bookingByPeriod = true;

  // A period is named: morning or evening.
  await rejects(bookings.createOwnBooking(providerUser, ownBooking()), "OWN_BOOKING_PERIOD_REQUIRED");
  const morning = await bookings.createOwnBooking(providerUser, ownBooking({ period: "MORNING", occasion: "MILKA" }));
  await rejects(
    bookings.createOwnBooking(providerUser, ownBooking({ period: "MORNING" })),
    "OWN_BOOKING_PERIOD_FULL",
  );
  const evening = await bookings.createOwnBooking(providerUser, ownBooking({ period: "EVENING" }));
  await rejects(
    bookings.createOwnBooking(providerUser, ownBooking({ period: "EVENING" })),
    "OWN_BOOKING_PERIOD_FULL",
  );
  // Moving the morning one to the evening is refused, and the morning stays his.
  await rejects(
    bookings.updateOwnBooking(providerUser, morning.id, { period: "EVENING" }),
    "OWN_BOOKING_PERIOD_FULL",
  );
  assert.equal((await bookings.readOwnBooking(providerUser, morning.id)).period, "MORNING");
  // A cancelled evening frees the evening, not the morning.
  await bookings.cancelOwnBooking(providerUser, evening.id);
  assert.equal((await bookings.updateOwnBooking(providerUser, morning.id, { period: "EVENING" })).period, "EVENING");
  await bookings.createOwnBooking(providerUser, ownBooking({ period: "MORNING" }));

  // Working the day as one again, the day holds one booking.
  db.providers.get("provider-1").bookingByPeriod = false;
  await rejects(
    bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-02-20" })),
    "OWN_BOOKING_DAY_FULL",
  );
});

test("D189: a cancelled booking stays on his record with its receipts, and a payment entered by mistake can still be removed", async () => {
  const db = fakeDatabase();
  const bookings = service(db);

  const booking = await bookings.createOwnBooking(providerUser, ownBooking({ price: 9000, deposit: 1000 }));
  const second = await bookings.addOwnPayment(providerUser, booking.id, { amount: 500 });
  await bookings.cancelOwnBooking(providerUser, booking.id);

  // Hidden from the working calendar, kept when he asks for his whole record.
  assert.deepEqual(await bookings.listOwnBookings(providerUser, {}), []);
  const kept = await bookings.listOwnBookings(providerUser, { cancelled: "include" });
  assert.equal(kept.length, 1);
  assert.ok(kept[0].cancelledAt);
  assert.equal(kept[0].received, 1500);
  const read = await bookings.readOwnBooking(providerUser, booking.id);
  assert.deepEqual(read.payments.map((p: any) => p.receiptNo), [1, 2]);

  // The client got his money back for the second one: he removes it.
  const after = await bookings.deleteOwnPayment(providerUser, booking.id, second.payments[1].id);
  assert.equal(after.received, 1000);
  assert.deepEqual(after.payments.map((p: any) => p.receiptNo), [1]);
  assert.deepEqual(after.deletedPayments.map((p: any) => p.receiptNo), [2]);
  assert.ok(after.deletedPayments[0].deletedAt);

  const stranger = { id: "provider-user-2" } as any;
  db.providers.set("provider-2", { id: "provider-2", userId: "provider-user-2", status: "ACTIVE", businessName: "x" });
  await rejects(bookings.readOwnBooking(stranger, booking.id), "OWN_BOOKING_NOT_FOUND");
});

test("D189: a receipt reads as it was issued, whatever changes after", async () => {
  const db = fakeDatabase();
  const bookings = service(db);
  await bookings.writeReceiptProfile(providerUser, { phone: "777123456", footer: "شكرًا لكم" });

  const booking = await bookings.createOwnBooking(
    providerUser,
    ownBooking({ price: 9000, deposit: 1000, currency: "YER", clientPhone: "711000000" }),
  );
  const first = booking.payments[0];
  assert.equal(first.currency, "YER");
  const issuedThen = first.receipt as any;
  for (const [field, value] of Object.entries({
    businessName: "الفنان علي",
    phone: "777123456",
    footer: "شكرًا لكم",
    clientName: "أبو سالم",
    clientPhone: "711000000",
    eventDate: "2027-02-20",
    price: 9000,
    remainingAfter: 8000,
    currency: "YER",
  })) {
    assert.equal(issuedThen[field], value, field);
  }

  // He removes the deposit, changes the price, the currency and his header.
  await bookings.deleteOwnPayment(providerUser, booking.id, first.id);
  await bookings.updateOwnBooking(providerUser, booking.id, { price: 500, currency: "USD", clientName: "غيره" });
  await bookings.writeReceiptProfile(providerUser, { phone: "700000000", footer: "تغيّر" });

  const now = await bookings.readOwnBooking(providerUser, booking.id);
  const issued = now.deletedPayments[0] as any;
  assert.equal(issued.currency, "YER", "the money was received in rials");
  assert.equal(issued.receipt.price, 9000);
  assert.equal(issued.receipt.remainingAfter, 8000);
  assert.equal(issued.receipt.clientName, "أبو سالم");
  assert.equal(issued.receipt.phone, "777123456");
  assert.equal(issued.receipt.footer, "شكرًا لكم");
  assert.equal(now.currency, "USD");
});

test("D189: his own booking fills the day for couples as a confirmed one, and they never read his client", async () => {
  const db = fakeDatabase();
  db.addQuote("quote-1");
  db.addQuote("quote-2", { userId: "customer-2" });
  const bookings = service(db);

  await bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-02-18", clientName: "عميل خاص" }));
  await assert.rejects(bookings.requestBooking(customer, "quote-1", {}), (error: any) => {
    assert.equal(error.response.code, "BOOKING_DAY_FULL");
    assert.doesNotMatch(JSON.stringify(error.response), /عميل خاص/);
    return true;
  });

  // Two seats: his own and one confirmed fill it.
  db.providers.get("provider-1").dailyBookingCapacity = 2;
  const first = await bookings.requestBooking(customer, "quote-1", {});
  const second = await bookings.requestBooking({ id: "customer-2" } as any, "quote-2", {});
  assert.doesNotMatch(JSON.stringify([first, second]), /عميل خاص/);
  await bookings.decideAsProvider(providerUser, first.id, "CONFIRM", {});
  await rejects(bookings.decideAsProvider(providerUser, second.id, "CONFIRM", {}), "BOOKING_DAY_FULL");

  // p28 «باقي N»: his calendar counts both seats taken.
  const listed = await bookings.listForProvider(providerUser);
  assert.deepEqual(listed.find((row: any) => row.id === first.id)?.day, { confirmed: 2, capacity: 2 });
});

test("D189: his list leaves out what he cancelled, by day, within the asked days", async () => {
  const db = fakeDatabase();
  const bookings = service(db);
  const late = await bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-05-01" }));
  const early = await bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-03-01" }));
  const gone = await bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-04-01" }));
  await bookings.cancelOwnBooking(providerUser, gone.id);

  assert.deepEqual(
    (await bookings.listOwnBookings(providerUser, {})).map((row) => row.id),
    [early.id, late.id],
  );
  assert.deepEqual(
    (await bookings.listOwnBookings(providerUser, { from: "2027-04-01", to: "2027-12-31" })).map((row) => row.id),
    [late.id],
  );
  assert.deepEqual(await bookings.listOwnBookings(providerUser, { to: "2027-02-01" }), []);
  await rejects(bookings.listOwnBookings(providerUser, { from: "March" }), "OWN_BOOKING_INVALID_DATE");
});

test("D189: another provider's booking is not found, and a suspended one writes nothing", async () => {
  const db = fakeDatabase();
  db.providers.set("provider-2", {
    id: "provider-2",
    userId: "provider-user-2",
    status: "ACTIVE",
    businessName: "قاعة النخيل",
  });
  const bookings = service(db);
  const mine = await bookings.createOwnBooking(providerUser, ownBooking({ deposit: 1000 }));
  const other = { id: "provider-user-2" } as any;
  await rejects(bookings.updateOwnBooking(other, mine.id, { note: "x" }), "OWN_BOOKING_NOT_FOUND");
  await rejects(bookings.cancelOwnBooking(other, mine.id), "OWN_BOOKING_NOT_FOUND");
  await rejects(bookings.addOwnPayment(other, mine.id, { amount: 1 }), "OWN_BOOKING_NOT_FOUND");
  await rejects(
    bookings.deleteOwnPayment(other, mine.id, mine.payments[0].id),
    "OWN_BOOKING_NOT_FOUND",
  );
  assert.deepEqual(await bookings.listOwnBookings(other, {}), []);
  // His numbering is his own: the other provider starts at 1.
  const theirs = await bookings.createOwnBooking(other, ownBooking({ deposit: 1000 }));
  assert.equal(theirs.payments[0].receiptNo, 1);

  // His own records are his business tool, apart from the market (owner 2026-12-08): he keeps
  // them while suspended, waiting for review or fixing what was sent back. A refused one does not.
  let received = 1000;
  for (const status of ["SUSPENDED", "PENDING", "NEEDS_CHANGES"]) {
    db.providers.get("provider-1").status = status;
    const paid = await bookings.addOwnPayment(providerUser, mine.id, { amount: 1 });
    assert.equal(paid.received, ++received, status);
    await bookings.writeReceiptProfile(providerUser, { footer: "x" });
  }
  for (const status of ["REJECTED"]) {
    db.providers.get("provider-1").status = status;
    await rejects(bookings.createOwnBooking(providerUser, ownBooking({ eventDate: "2027-03-03" })), "PROVIDER_NOT_ACTIVE");
    await rejects(bookings.addOwnPayment(providerUser, mine.id, { amount: 1 }), "PROVIDER_NOT_ACTIVE");
    await rejects(bookings.writeReceiptProfile(providerUser, { footer: "x" }), "PROVIDER_NOT_ACTIVE");
  }
});

test("D189: his receipts' header and numbering: the first number holds until a receipt is issued, and none is reused", async () => {
  const db = fakeDatabase();
  const bookings = service(db);

  assert.deepEqual(await bookings.readReceiptProfile(providerUser), {
    businessName: "الفنان علي",
    phone: null,
    address: null,
    registration: null,
    footer: null,
    firstReceiptNo: 1,
    nextReceiptNo: 1,
  });
  const set = await bookings.writeReceiptProfile(providerUser, {
    businessName: " استوديو الفنان ",
    phone: "+967 ٧٧٧٠٠٠٠٠٠",
    address: "صنعاء، شارع حدة",
    registration: "سجل 1234",
    footer: "شكرًا لثقتكم",
    firstReceiptNo: 100,
  });
  assert.equal(set.businessName, "استوديو الفنان");
  assert.equal(set.phone, "+967 777000000");
  assert.equal(set.firstReceiptNo, 100);
  assert.equal(set.nextReceiptNo, 100);

  const booking = await bookings.createOwnBooking(providerUser, ownBooking({ deposit: 1000 }));
  assert.equal(booking.payments[0].receiptNo, 100);
  await rejects(
    bookings.writeReceiptProfile(providerUser, { firstReceiptNo: 5 }),
    "RECEIPT_NUMBERING_STARTED",
  );
  assert.equal((await bookings.writeReceiptProfile(providerUser, { firstReceiptNo: 100 })).firstReceiptNo, 100);

  // A wrong entry leaves the booking; its number is never given again.
  const second = await bookings.addOwnPayment(providerUser, booking.id, { amount: 500 });
  const wrong = second.payments.find((payment) => payment.receiptNo === 101)!;
  const after = await bookings.deleteOwnPayment(providerUser, booking.id, wrong.id);
  assert.deepEqual(after.payments.map((payment) => payment.receiptNo), [100]);
  assert.equal(after.received, 1000);
  await rejects(bookings.deleteOwnPayment(providerUser, booking.id, wrong.id), "OWN_PAYMENT_NOT_FOUND");
  const third = await bookings.addOwnPayment(providerUser, booking.id, { amount: 500 });
  assert.deepEqual(third.payments.map((payment) => payment.receiptNo), [100, 102]);
  assert.equal((await bookings.readReceiptProfile(providerUser)).nextReceiptNo, 103);

  // A cancelled booking keeps its payments and their numbers.
  await bookings.cancelOwnBooking(providerUser, booking.id);
  assert.equal(db.ownPayments.filter((payment) => payment.deletedAt === null).length, 2);
  const cleared = await bookings.writeReceiptProfile(providerUser, { businessName: null, footer: null });
  assert.equal(cleared.businessName, "الفنان علي", "back to his listing's name");
  assert.equal(cleared.footer, null);
  assert.equal(cleared.address, "صنعاء، شارع حدة", "what was not sent stays");
});
