import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import { Prisma } from "@prisma/client";
import { openAmountsOfAgreement } from "../src/modules/finance/domain/money-timeline-policy";
import { readMoneyPicture } from "../src/modules/finance/infrastructure/money-picture";
import { FinancePortService } from "../src/modules/finance/infrastructure/finance-port.service";
import { paymentDueNotice } from "../src/notifications/plan-reminders";
import { WeddingCostsService } from "../src/wedding-costs/wedding-costs.service";
import { catalogWithoutMoneyLinks } from "./support/owner-ports";

// RA-BE-53: an agreement of 1,000,000 with a reminder of 500,000, then a
// payment of 800,000 made straight on the agreement: 200,000 is left. The
// reminder read 500,000 as «the next payment», and paying it was refused as
// more than what was left.

const d = (value: string) => new Prisma.Decimal(value);

/** One pending date of 1,000,000 with `paid` paid on it: what it asks for. */
const oneDate = (amount: string, paid: string) =>
  openAmountsOfAgreement({ totalAmount: d("1000000"), paid: d(paid) }, [
    {
      id: "date",
      amount: d(amount),
      dueDate: new Date("2026-12-01T00:00:00.000Z"),
      status: "PENDING",
      createdAt: new Date("2026-11-01T00:00:00.000Z"),
    },
  ])
    .get("date")
    ?.toString();

test("RA-BE-53: a reminder asks for no more than the agreement still owes", () => {
  assert.equal(oneDate("500000", "800000"), "200000");
});

test("RA-BE-53: a reminder inside what is left asks for its own amount", () => {
  assert.equal(oneDate("500000", "300000"), "500000");
  assert.equal(oneDate("700000", "300000"), "700000");
});

test("RA-BE-53: nothing is asked of an agreement paid in full", () => {
  assert.equal(oneDate("500000", "1000000"), "0");
});

test("RA-BE-53: «the next payment» in the money picture asks for what is left", async () => {
  const tx = {
    budgetCategory: {
      findMany: async () => [
        { id: "hall", name: "القاعة", kind: "WEDDING", allocatedAmount: null },
      ],
    },
    weddingCost: {
      // No agreement was cancelled (D174, MODEL R1).
      findMany: async ({ where }: any) =>
        where.privateToUserId || where.status === "CANCELLED"
          ? []
          : [
              {
                id: "hall-cost",
                budgetCategoryId: "hall",
                totalAmount: d("1000000"),
                title: "القاعة",
                payer: null,
                payerName: null,
              },
            ],
    },
    costPayment: {
      findMany: async () => [
        { weddingCostId: "hall-cost", amount: d("800000"), entryType: "PAYMENT" },
      ],
    },
    paymentSchedule: {
      findMany: async () => [
        {
          id: "reminder-1",
          weddingCostId: "hall-cost",
          amount: d("500000"),
          dueDate: new Date("2026-12-01T00:00:00.000Z"),
          status: "PENDING",
          weddingCost: { budgetCategoryId: "hall" },
        },
      ],
    },
    fundingSource: { findMany: async () => [] },
  } as unknown as Prisma.TransactionClient;

  const picture = await readMoneyPicture(tx, {
    weddingPlanId: "plan-1",
    persona: "GROOM",
    totalBudget: null,
    scope: null,
    readerUserId: "owner-1",
    fundingVisible: false,
    now: new Date("2026-11-07T09:00:00.000Z"),
  } as any);

  assert.equal(picture.costs.outstanding, "200000");
  assert.equal(picture.paymentSchedules.next?.amount, "200000");
  // RA-MO-38: the card names the agreement, not «دفعة».
  assert.equal(picture.paymentSchedules.next?.costTitle, "القاعة");
});

// ---------------------------------------------------------------------------
// D174 (MODEL R2, critique L5), D171 (R6): one open amount per pending date.
// The money tab cuts what its dates ask for beyond what the agreement still
// owes off the EARLIEST dates first, and on the mahr only the advance counts.
// Every other reader (reminders, the schedule answers, paying a date, the
// money picture's next payment and counts, the due list) said each date
// alone: the lesser of its amount and the whole agreement's remaining.
//
// 1. The hall: 1,000,000; dates A 600,000 (10 Jan) and B 400,000 (10 Feb);
//    300,000 paid straight on the agreement. A asks 300,000, B 400,000.
// 2. The mahr: 2,000,000, 500,000 handed over at the start, deferred
//    1,000,000 with no day, one date of 500,000 on 1 Jan; then 500,000 paid
//    straight on the mahr. The advance is paid: the date asks for nothing.
// ---------------------------------------------------------------------------

const createdAt = new Date("2026-12-01T09:00:00.000Z");
const day = (iso: string) => new Date(`${iso}T00:00:00.000Z`);

function hallCost() {
  return {
    id: "hall-cost",
    weddingPlanId: "plan-1",
    budgetCategoryId: "hall",
    providerId: null,
    title: "القاعة",
    partyName: null,
    privateToUserId: null,
    status: "PARTIALLY_PAID",
    totalAmount: d("1000000"),
    paidAmount: d("300000"),
    mahrDeferredAmount: null,
    mahrDeferredDueDate: null,
    payer: null,
    payerName: null,
    budgetCategory: { name: "القاعة" },
  };
}

function mahrCost() {
  return {
    id: "mahr-cost",
    weddingPlanId: "plan-1",
    budgetCategoryId: "mahr",
    providerId: null,
    title: "المهر",
    partyName: null,
    privateToUserId: null,
    status: "PARTIALLY_PAID",
    totalAmount: d("2000000"),
    // 500,000 handed over at the start, then 500,000 straight on the mahr.
    paidAmount: d("1000000"),
    mahrDeferredAmount: d("1000000"),
    mahrDeferredDueDate: null,
    payer: null,
    payerName: null,
    budgetCategory: { name: "المهر" },
  };
}

function schedule(id: string, cost: any, amount: string, dueDate: Date) {
  return {
    id,
    weddingCostId: cost.id,
    amount: d(amount),
    amountBeforeCap: null,
    dueDate,
    status: "PENDING",
    note: null,
    remindAt: null,
    rescheduledFrom: null,
    paidAt: null,
    cancelledByPaidInFullAt: null,
    createdAt,
    updatedAt: createdAt,
    weddingCost: cost,
  };
}

function hallSchedules() {
  const cost = hallCost();
  return [
    schedule("date-a", cost, "600000", day("2027-01-10")),
    schedule("date-b", cost, "400000", day("2027-02-10")),
  ];
}

function mahrSchedules() {
  return [schedule("mahr-date", mahrCost(), "500000", day("2027-01-01"))];
}

/** A schedule table that answers the readers' where clauses. */
function scheduleTable(rows: any[]) {
  const matches = (row: any, where: any = {}) => {
    if (where.id?.in && !where.id.in.includes(row.id)) return false;
    if (typeof where.id === "string" && where.id !== row.id) return false;
    if (where.weddingCostId?.in && !where.weddingCostId.in.includes(row.weddingCostId)) return false;
    if (typeof where.weddingCostId === "string" && where.weddingCostId !== row.weddingCostId) return false;
    if (where.status && where.status !== row.status) return false;
    if (where.dueDate?.lte && row.dueDate > where.dueDate.lte) return false;
    if (
      where.OR &&
      !where.OR.some(
        (clause: any) =>
          (clause.dueDate && row.dueDate <= clause.dueDate.lte) ||
          (clause.remindAt && row.remindAt && row.remindAt <= clause.remindAt.lte),
      )
    ) {
      return false;
    }
    return true;
  };
  return {
    rows,
    findMany: async (args: any) => rows.filter((row) => matches(row, args.where)).map((row) => ({ ...row })),
    findUnique: async (args: any) => {
      const row = rows.find((candidate) => candidate.id === args.where.id);
      return row ? { ...row } : null;
    },
    update: async (args: any) => {
      const row = rows.find((candidate) => candidate.id === args.where.id);
      Object.assign(row, args.data);
      return { ...row };
    },
  };
}

function pictureTx(cost: any, schedules: any[], payments: any[], category: any) {
  return {
    budgetCategory: { findMany: async () => [category] },
    weddingCost: {
      findMany: async ({ where }: any) =>
        where.privateToUserId || where.status === "CANCELLED" ? [] : [cost],
    },
    costPayment: { findMany: async () => payments },
    paymentSchedule: { findMany: async () => schedules.map((row) => ({ ...row })) },
    fundingSource: { findMany: async () => [] },
  } as unknown as Prisma.TransactionClient;
}

const pictureQuery = (now: string) =>
  ({
    weddingPlanId: "plan-1",
    persona: "GROOM",
    totalBudget: null,
    scope: null,
    readerUserId: "owner-1",
    fundingVisible: false,
    now: new Date(now),
  }) as any;

test("D174: the money picture's next payment takes the excess off the earliest date (hall)", async () => {
  const picture = await readMoneyPicture(
    pictureTx(
      hallCost(),
      hallSchedules(),
      [{ id: "pay-1", weddingCostId: "hall-cost", amount: d("300000"), entryType: "PAYMENT", paidAt: createdAt }],
      { id: "hall", name: "القاعة", kind: "WEDDING", allocatedAmount: null },
    ),
    pictureQuery("2027-01-05T09:00:00.000Z"),
  );
  assert.equal(picture.paymentSchedules.next?.id, "date-a");
  assert.equal(picture.paymentSchedules.next?.amount, "300000");
  assert.equal(picture.paymentSchedules.upcomingCount, 2);
  assert.equal(picture.paymentSchedules.overdueCount, 0);
});

test("D171: a mahr date its advance already covers is no payment in the money picture", async () => {
  const picture = await readMoneyPicture(
    pictureTx(
      mahrCost(),
      mahrSchedules(),
      [
        { id: "pay-1", weddingCostId: "mahr-cost", amount: d("500000"), entryType: "PAYMENT", paidAt: createdAt },
        { id: "pay-2", weddingCostId: "mahr-cost", amount: d("500000"), entryType: "PAYMENT", paidAt: createdAt },
      ],
      { id: "mahr", name: "المهر", kind: "MAHR", allocatedAmount: null },
    ),
    pictureQuery("2027-01-05T09:00:00.000Z"),
  );
  assert.equal(picture.paymentSchedules.next, null);
  assert.equal(picture.paymentSchedules.overdueCount, 0);
  assert.equal(picture.paymentSchedules.upcomingCount, 0);
  assert.deepEqual(
    picture.warnings
      .map((warning) => warning.type)
      .filter((type) => type.startsWith("PAYMENT_SCHEDULE")),
    [],
  );
  assert.equal(picture.mahr?.nextDueAt, null);
  // The deferred part is still owed; it is apart from the dates.
  assert.equal(picture.mahr?.remaining, "1000000");
});

test("D174: a reminder asks for the date's open part, read against the agreement's other dates", async () => {
  const table = scheduleTable(hallSchedules());
  const tx = { paymentSchedule: table } as unknown as Prisma.TransactionClient;
  const finance = new FinancePortService(catalogWithoutMoneyLinks);

  // Only A is in the window; B is still read to cut A right.
  const due = await finance.listDuePaymentSchedules(tx, {
    weddingPlanIds: ["plan-1"],
    dueBefore: day("2027-01-12"),
  });
  assert.deepEqual(due.map((row) => [row.id, row.amount.toString()]), [["date-a", "300000"]]);
  const notice = paymentDueNotice(
    "owner-1",
    due[0],
    { id: "plan-1", currency: "YER" },
    day("2027-01-05"),
    { partyName: null },
  );
  assert.equal((notice.data as any).amount, "300000");

  const both = await finance.listDuePaymentSchedules(tx, {
    weddingPlanIds: ["plan-1"],
    dueBefore: day("2027-03-01"),
  });
  assert.deepEqual(
    both.map((row) => [row.id, row.amount.toString()]).sort(),
    [
      ["date-a", "300000"],
      ["date-b", "400000"],
    ],
  );
});

test("D171: no reminder for a mahr date its advance already covers", async () => {
  const tx = { paymentSchedule: scheduleTable(mahrSchedules()) } as unknown as Prisma.TransactionClient;
  const finance = new FinancePortService(catalogWithoutMoneyLinks);
  assert.deepEqual(
    await finance.listDuePaymentSchedules(tx, {
      weddingPlanIds: ["plan-1"],
      dueBefore: day("2027-01-06"),
    }),
    [],
  );
});

function costsService(tx: any) {
  const service = new WeddingCostsService(
    { $transaction: async (work: (client: unknown) => Promise<unknown>) => work(tx) } as any,
    {
      assertMoneyReadableInTransaction: async () => ({
        isOwner: true,
        sharedMember: null,
        plan: { id: "plan-1", ownerUserId: "owner-1", currency: "YER" },
      }),
      assertMoneyManageableInTransaction: async () => ({
        isOwner: true,
        sharedMember: null,
        plan: { id: "plan-1", ownerUserId: "owner-1", currency: "YER" },
      }),
      liveAuthorizationFilter: async () => ({}),
    } as any,
    { getProviders: async () => [] } as any,
    {} as any,
  );
  return service as any;
}

test("D174: each schedule answer's amountDue is its open part (hall)", async () => {
  const table = scheduleTable(hallSchedules());
  const service = costsService({ paymentSchedule: table });
  // The cost's own list, and one date presented alone (after an edit).
  const listed = await service.presentSchedules({ paymentSchedule: table }, table.rows);
  assert.deepEqual(listed.map((row: any) => [row.id, row.amountDue]), [
    ["date-a", "300000"],
    ["date-b", "400000"],
  ]);
  const alone = await service.presentSchedule({ paymentSchedule: table }, table.rows[1]);
  assert.equal(alone.amountDue, "400000");
  const first = await service.presentSchedule({ paymentSchedule: table }, table.rows[0]);
  assert.equal(first.amountDue, "300000");
});

test("D171: the due list drops a mahr date its advance already covers, and its answer asks for 0", async () => {
  const table = scheduleTable(mahrSchedules());
  const service = costsService({ paymentSchedule: table });
  Object.assign(service, { scopedCostIdsInTransaction: async () => null });
  assert.deepEqual(await service.listDueSchedulesForPlan({ id: "owner-1" }, "plan-1"), []);
  const [answer] = await service.presentSchedules({ paymentSchedule: table }, table.rows);
  assert.equal(answer.amountDue, "0");
});

function payingService(cost: any, rows: any[]) {
  const table = scheduleTable(rows);
  const payments: any[] = [];
  const costWrites: any[] = [];
  const tx = {
    paymentSchedule: table,
    costPayment: {
      findFirst: async () => null,
      create: async (args: any) => {
        const payment = { id: `payment-${payments.length + 1}`, ...args.data };
        payments.push(payment);
        return payment;
      },
    },
    weddingCost: {
      update: async (args: any) => {
        costWrites.push(args);
        return args;
      },
    },
  };
  const service = costsService(tx);
  Object.assign(service, {
    scheduleOrThrow: async (id: string) => rows.find((row) => row.id === id),
    assertScopedCostInTransaction: async () => undefined,
    lockCost: async () => cost,
    lockSchedule: async () => undefined,
    recordMoneyEvent: async () => null,
    presentPayment: async (_tx: unknown, payment: unknown) => payment,
    presentSchedule: async (_tx: unknown, paid: unknown) => paid,
  });
  return { service, table, payments, costWrites };
}

test("D174: paying the earliest date records its open part, not its whole amount (hall)", async () => {
  const { service, table, payments } = payingService(hallCost(), hallSchedules());
  await service.paySchedule({ id: "owner-1" }, "date-a", {});
  assert.deepEqual(payments.map((payment) => payment.amount.toString()), ["300000"]);
  const paid = table.rows.find((row) => row.id === "date-a");
  assert.equal(paid.status, "PAID");
  assert.equal(paid.amount.toString(), "300000");
});

test("D171: paying a mahr date its advance already covers records nothing and is refused", async () => {
  const { service, table, payments, costWrites } = payingService(mahrCost(), mahrSchedules());
  await assert.rejects(
    () => service.paySchedule({ id: "owner-1" }, "mahr-date", {}),
    (error: any) =>
      error.getStatus() === 409 && error.getResponse().code === "FINANCE_SCHEDULE_COVERED",
  );
  assert.deepEqual(payments, []);
  assert.deepEqual(costWrites, []);
  assert.equal(table.rows[0].status, "PENDING");
});
