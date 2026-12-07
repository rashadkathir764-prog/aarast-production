import assert from "node:assert/strict";
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { test } from "node:test";
import { Prisma } from "@prisma/client";
import { composeMoneyPlan } from "../src/modules/finance/domain/money-plan-policy";
import {
  presentMoneyPlan,
  presentPlanItem,
} from "../src/modules/finance/infrastructure/money-plan.presenter";

// The money tab's answers for fixed plans (D102-D109), as the server works
// them out. The phone's copy for a plan kept on the phone
// (`finance_local_money_plan.dart`) must give the same answers on the same
// plans (`money_plan_parity_test.dart`). This test fails when the committed
// fixtures drift from the server's rules; regenerate them with
// `npm run contracts:money-plan`.

const FIXTURES = path.resolve(
  __dirname,
  "../../mobile/test/fixtures/money_plan_fixtures.json",
);

type Json = Record<string, unknown>;
interface Scenario {
  name: string;
  input: Json;
}

const item = (id: string, over: Json = {}) => ({
  id,
  kind: "WEDDING",
  allocatedAmount: null,
  estimatedAmount: null,
  notNeeded: false,
  ...over,
});
const cost = (id: string, totalAmount: string, over: Json = {}) => ({
  id,
  budgetCategoryId: id,
  title: id,
  totalAmount,
  paid: "0",
  payer: "GROOM",
  payerName: null,
  ownerMoney: true,
  estimateCover: "WHOLE",
  estimatePart: null,
  ...over,
});
let created = 0;
const schedule = (id: string, weddingCostId: string, amount: string, dueDate: string, over: Json = {}) => ({
  id,
  weddingCostId,
  amount,
  dueDate,
  status: "PENDING",
  note: null,
  remindAt: null,
  rescheduledFrom: null,
  partlyPaid: "0",
  createdAt: `2026-10-01T00:00:${String((created += 1) % 60).padStart(2, "0")}.000Z`,
  ...over,
});
const source = (id: string, kind: string, amount: string, over: Json = {}) => ({
  id,
  kind,
  sourceName: id,
  contributorName: null,
  amount,
  status: "RECEIVED",
  expectedAt: null,
  repayments: [],
  ...over,
});

const SCENARIOS: Scenario[] = [
  {
    // The money smoke's plan: estimates, a part agreement, an expense, the
    // father's photographer, the mahr late, a loan, a promise on time, one
    // with no day and one whose day passed.
    name: "groom plan",
    input: {
      today: "2026-11-09",
      budget: "5000",
      mahrPays: true,
      items: [
        item("hall", { estimatedAmount: "2000" }),
        item("food", { estimatedAmount: "1600" }),
        item("dress", { allocatedAmount: "300" }),
        item("photo", { estimatedAmount: "2500", allocatedAmount: "800" }),
        item("car"),
        // RA-BE-112: dropped with an allocation, it expects nothing.
        item("gold", { notNeeded: true, allocatedAmount: "400" }),
        item("mahr", { kind: "MAHR" }),
      ],
      costs: [
        cost("hall", "1800", { paid: "1200" }),
        cost("food", "700", { estimateCover: "PART", estimatePart: "600" }),
        cost("dress", "150", { paid: "150", estimateCover: "PART", estimatePart: "150" }),
        cost("photo", "900", { payer: "FAMILY", payerName: "الوالد", ownerMoney: false, paid: "100" }),
        cost("mahr", "3000", { paid: "2000" }),
      ],
      schedules: [
        schedule("s1", "hall", "1000", "2026-11-19", { status: "PAID" }),
        schedule("s2", "hall", "800", "2026-12-19", { remindAt: "2026-12-18" }),
        schedule("m1", "mahr", "1000", "2026-11-01"),
      ],
      sources: [
        source("savings", "SAVINGS", "1000"),
        source("father-support", "FAMILY_SUPPORT", "500", { contributorName: "الوالد" }),
        source("father-promise", "FAMILY_SUPPORT", "800", {
          contributorName: " الوالد ",
          status: "PLEDGED",
          expectedAt: "2026-11-29",
        }),
        source("uncle", "LOAN", "400", {
          repayments: [
            { id: "r1", amount: "100", dueDate: "2026-11-14", status: "PAID", note: null },
            { id: "r2", amount: "200", dueDate: "2027-01-08", status: "PLANNED", note: "الأولى" },
          ],
        }),
        source("friend", "OTHER", "300", { status: "PLEDGED" }),
        source("late", "GIFT", "200", { status: "PLEDGED", expectedAt: "2026-11-01" }),
        // D108: recorded as «الوالدة» with no contributor named: hers.
        source("mother", "FAMILY_SUPPORT", "250", { sourceName: " الوالدة " }),
      ],
    },
  },
  {
    // Enough in total, too late: short on the hall's day.
    name: "timing short",
    input: {
      today: "2026-11-09",
      budget: null,
      mahrPays: true,
      items: [item("hall")],
      costs: [cost("hall", "1500")],
      schedules: [schedule("h1", "hall", "1500", "2026-12-01")],
      sources: [
        source("savings", "SAVINGS", "1000"),
        source("father", "FAMILY_SUPPORT", "1000", { status: "PLEDGED", expectedAt: "2026-12-10" }),
      ],
    },
  },
  {
    // Covered only if the promise comes on its day; one day, out before in.
    name: "covered if pledges",
    input: {
      today: "2026-11-09",
      budget: "3000",
      mahrPays: true,
      items: [item("hall", { estimatedAmount: "1500" }), item("food", { estimatedAmount: "900" })],
      costs: [cost("hall", "1500"), cost("food", "100", { estimateCover: "PART", estimatePart: "100" })],
      schedules: [
        schedule("h1", "hall", "1500", "2026-12-20"),
        schedule("f1", "food", "100", "2026-12-10"),
      ],
      sources: [
        source("savings", "SAVINGS", "1000"),
        source("father", "FAMILY_SUPPORT", "600", { status: "PLEDGED", expectedAt: "2026-12-10" }),
      ],
    },
  },
  {
    // A date lowered by a partial payment, two dates capped by what is left,
    // a moved date, and a promised loan that brings its repayment.
    name: "partial date and promised loan",
    input: {
      today: "2026-11-09",
      budget: "2000",
      mahrPays: true,
      items: [item("hall", { estimatedAmount: "1200" })],
      costs: [cost("hall", "1000", { paid: "300" })],
      schedules: [
        schedule("h1", "hall", "200", "2026-12-05", {
          partlyPaid: "300",
          rescheduledFrom: "2026-11-30",
        }),
        schedule("h2", "hall", "700", "2026-12-25"),
      ],
      sources: [
        source("loan", "LOAN", "1000", {
          status: "PLEDGED",
          expectedAt: "2026-12-01",
          repayments: [{ id: "r1", amount: "1000", dueDate: "2027-01-01", status: "PLANNED", note: null }],
        }),
        source("savings", "SAVINGS", "50.5"),
      ],
    },
  },
  {
    // The bride's plan, read by someone who may not see the sources: no
    // coverage and no family; the mahr's estimate is not her «if»; a cost of
    // an item the reader does not see counts as agreed.
    name: "bride, sources hidden",
    input: {
      today: "2026-11-09",
      budget: "4000",
      mahrPays: false,
      items: [
        item("dress", { estimatedAmount: "1000.25" }),
        item("mahr", { kind: "MAHR", estimatedAmount: "500" }),
      ],
      costs: [
        cost("dress", "400.75", { payer: "BRIDE", estimateCover: "PART", estimatePart: "250" }),
        cost("hidden", "300", { payer: "SHARED" }),
      ],
      schedules: [],
      sources: null,
    },
  },
  {
    // His money covers everything on its day.
    name: "covered",
    input: {
      today: "2026-11-09",
      budget: null,
      mahrPays: true,
      items: [item("hall")],
      costs: [cost("hall", "500")],
      schedules: [schedule("h1", "hall", "500", "2026-11-20")],
      sources: [source("savings", "SAVINGS", "2000")],
    },
  },
  {
    // Nothing left on him; an item with a part agreement and no estimate is
    // not known; one not needed is, even with an expense in it (RA-BE-122),
    // and a part left empty is its own amount (RA-BE-120).
    name: "nothing due",
    input: {
      today: "2026-11-09",
      budget: "100",
      mahrPays: true,
      items: [
        item("hall"),
        item("gold", { notNeeded: true }),
        item("photo"),
        item("decor", { notNeeded: true }),
      ],
      costs: [
        cost("hall", "100", { paid: "100" }),
        cost("photo", "50", { paid: "50", estimateCover: "PART", estimatePart: "50" }),
        cost("decor", "40", { paid: "40", estimateCover: "PART" }),
      ],
      schedules: [],
      sources: [source("savings", "SAVINGS", "500")],
    },
  },
  {
    // MODEL R1 (V2-5): 100 paid on an agreement cancelled since and not
    // taken back left his money; it is in «دفعت أنت», so «معك = وصلك −
    // دفعت − سددت» holds: 1000 − 300 = 700.
    name: "a cancelled agreement's payment",
    input: {
      today: "2026-11-09",
      budget: null,
      mahrPays: true,
      items: [item("hall"), item("band")],
      costs: [
        cost("hall", "500", { paid: "200" }),
        cost("band", "300", { paid: "100", cancelled: true }),
      ],
      schedules: [],
      sources: [source("savings", "SAVINGS", "1000")],
    },
  },
  // D114: the owner's real plan (a 7,000,000 budget, a 2,000,000 mahr of
  // which 500,000 handed over), with the mahr outside the budget and then
  // inside it. Everything outside the budget is the same in both.
  {
    name: "owner's numbers, mahr outside",
    input: {
      today: "2026-11-14",
      budget: "7000000",
      mahrPays: true,
      budgetIncludesMahr: false,
      items: [item("mahr", { kind: "MAHR" })],
      costs: [cost("mahr", "2000000", { paid: "500000", payer: null })],
      schedules: [],
      sources: [source("savings", "SAVINGS", "3000000")],
    },
  },
  {
    name: "owner's numbers, mahr inside",
    input: {
      today: "2026-11-14",
      budget: "7000000",
      mahrPays: true,
      budgetIncludesMahr: true,
      items: [item("mahr", { kind: "MAHR" })],
      costs: [cost("mahr", "2000000", { paid: "500000", payer: null })],
      schedules: [],
      sources: [source("savings", "SAVINGS", "3000000")],
    },
  },
  {
    // With the mahr inside, the hall and the food's estimate cross the budget.
    name: "mahr inside, over the budget",
    input: {
      today: "2026-11-14",
      budget: "7000000",
      mahrPays: true,
      budgetIncludesMahr: true,
      items: [
        item("hall"),
        item("food", { estimatedAmount: "2500000" }),
        item("mahr", { kind: "MAHR" }),
      ],
      costs: [
        cost("hall", "3000000", { paid: "1000000" }),
        cost("mahr", "2000000", { paid: "500000", payer: null }),
      ],
      schedules: [schedule("h1", "hall", "2000000", "2026-12-20")],
      sources: [source("savings", "SAVINGS", "3000000")],
    },
  },
  {
    // Allocations that fitted the budget no longer fit once the mahr is in it.
    name: "mahr inside, allocations no longer fit",
    input: {
      today: "2026-11-14",
      budget: "7000000",
      mahrPays: true,
      budgetIncludesMahr: true,
      items: [
        item("hall", { allocatedAmount: "4000000" }),
        item("food", { allocatedAmount: "2000000" }),
        item("mahr", { kind: "MAHR" }),
      ],
      costs: [cost("mahr", "2000000", { paid: "500000", payer: null })],
      schedules: [],
      sources: null,
    },
  },
  {
    // The bride's plan receives the mahr: the choice sent means nothing.
    name: "bride, mahr inside sent",
    input: {
      today: "2026-11-14",
      budget: "4000",
      mahrPays: false,
      budgetIncludesMahr: true,
      items: [
        item("dress", { estimatedAmount: "1000" }),
        item("mahr", { kind: "MAHR", estimatedAmount: "500" }),
      ],
      costs: [cost("dress", "400", { payer: "BRIDE", paid: "100" })],
      schedules: [],
      sources: null,
    },
  },
  // A groom's plan kept on the phone: its mahr from the plan's questions
  // goes in as the account makes it (`_addDraftMahr`), outside and inside.
  ...[false, true].map((inside) => ({
    name: `phone plan, draft mahr ${inside ? "inside" : "outside"}`,
    input: {
      today: "2026-11-14",
      budget: "7000000",
      mahrPays: true,
      budgetIncludesMahr: inside,
      items: [item("hall", { estimatedAmount: "1500000" }), item("local-draft-mahr", { kind: "MAHR" })],
      costs: [
        cost("hall", "1000000", { paid: "250000", estimateCover: "PART", estimatePart: "1000000" }),
        cost("local-draft-mahr-agreement", "2000000", {
          budgetCategoryId: "local-draft-mahr",
          title: "المهر",
          paid: "500000",
          payer: null,
          estimateCover: null,
        }),
      ],
      schedules: [
        schedule("local-draft-mahr-date", "local-draft-mahr-agreement", "1500000", "2027-01-10"),
      ],
      sources: [],
    },
  })),
  {
    // D174 S11 (docs/project/money/ACCEPTANCE.md F11): two parts of the
    // kiswa's estimate, the decor agreed whole below its estimate, and the
    // band the owner does not need («ما أحتاجها»), which expects nothing.
    // The phone must say the same of this plan kept on the phone only
    // (M32, `phone_plan_not_needed_test.dart`).
    name: "S11: an item not needed",
    input: {
      today: "2026-12-04",
      budget: "5000000",
      mahrPays: true,
      items: [
        item("kiswa", { estimatedAmount: "1000000" }),
        item("decor", { estimatedAmount: "800000" }),
        item("music", { estimatedAmount: "500000", notNeeded: true }),
      ],
      costs: [
        cost("k1", "300000", {
          budgetCategoryId: "kiswa",
          paid: "300000",
          estimateCover: "PART",
          estimatePart: "300000",
        }),
        cost("k2", "200000", { budgetCategoryId: "kiswa", paid: "200000", estimateCover: "PART" }),
        cost("d1", "600000", { budgetCategoryId: "decor", paid: "600000" }),
      ],
      schedules: [],
      sources: [source("savings", "SAVINGS", "3000000")],
    },
  },
];

// D174 (docs/project/money/ACCEPTANCE.md F1): the independent oracle's plans
// and the numbers it expects of them («target»), read from its own files and
// never worked out from this code. Each plan is turned into the fixtures'
// shape and joins the phone's fixtures; `the server answers as the oracle`
// below holds every glossary figure (MODEL §4) to the oracle's.
const ORACLE = path.resolve(__dirname, "../../docs/closure/evidence/D174/oracle");

interface OraclePayment {
  amount: number;
  date: string;
  type: "PAYMENT" | "REVERSAL";
}
interface OracleCost {
  id: string;
  item: string;
  title: string;
  total: number;
  payer: string;
  payer_name: string | null;
  entry_kind: "AGREEMENT" | "EXPENSE";
  cover: "WHOLE" | "PART";
  part: number | null;
  status: string;
  payments: OraclePayment[];
  schedules: Array<{ amount: number; due: string; status: string }>;
  is_mahr: boolean;
  mahr_deferred?: { amount: number; due: string | null };
}
interface OracleSource {
  id: string;
  kind: string;
  name: string;
  amount: number;
  status: "RECEIVED" | "PLEDGED";
  date: string | null;
  repayments: Array<{ amount: number; due: string | null; status: string }>;
  same_money_answer?: "SAME" | "OTHER";
}
interface OracleScenario {
  id: string;
  today: string;
  wedding_date: string | null;
  persona: string;
  budget: number | null;
  budget_includes_mahr: boolean;
  items: Array<{
    id: string;
    kind: string;
    allocated: number | null;
    estimated: number | null;
    not_needed: boolean;
  }>;
  costs: OracleCost[];
  sources: OracleSource[];
}

const oracleScenarios = (
  JSON.parse(readFileSync(path.join(ORACLE, "scenarios.json"), "utf8")) as {
    scenarios: OracleScenario[];
  }
).scenarios;
const oracleExpected = JSON.parse(
  readFileSync(path.join(ORACLE, "expected.json"), "utf8"),
) as Record<string, { target: Json }>;

/** The oracle's own variant (ledger.py `variants`): S8b with the father's money answered. */
const ORACLE_VARIANTS: Record<string, { base: string; source: string; answer: "SAME" | "OTHER" }> = {
  "S8b@SAME": { base: "S8b", source: "dad", answer: "SAME" },
};

const daysApart = (a: string, b: string) =>
  Math.abs(Date.parse(`${a}T00:00:00Z`) - Date.parse(`${b}T00:00:00Z`)) / 86_400_000;

/** One oracle plan in the fixtures' shape (`input`). */
function oracleInput(id: string): Json {
  const variant = ORACLE_VARIANTS[id];
  const base = oracleScenarios.find((entry) => entry.id === (variant?.base ?? id));
  if (!base) throw new Error(`no oracle scenario ${id}`);
  const s = JSON.parse(JSON.stringify(base)) as OracleScenario;
  if (variant) {
    const answered = s.sources.find((entry) => entry.id === variant.source) as OracleSource;
    answered.same_money_answer = variant.answer;
  }
  const owner = (c: OracleCost) => c.payer === "OWNER";
  // A reversal cancels the latest earlier payment of its amount (the oracle's
  // conventions); what is left are the live payments.
  const livePayments = (c: OracleCost) => {
    const open: Array<{ id: string; amount: number; date: string }> = [];
    c.payments.forEach((payment, index) => {
      if (payment.type === "PAYMENT") {
        open.push({ id: `${c.id}-p${index}`, amount: payment.amount, date: payment.date });
        return;
      }
      const at = open.map((entry) => entry.amount).lastIndexOf(payment.amount);
      if (at >= 0) open.splice(at, 1);
    });
    return open;
  };
  const netPaid = (c: OracleCost) =>
    c.payments.reduce((sum, p) => sum + (p.type === "REVERSAL" ? -p.amount : p.amount), 0);
  const payments: Json[] = [];
  for (const c of s.costs) {
    if (c.status === "CANCELLED") continue;
    for (const payment of livePayments(c)) {
      // R8: an answered pair is the oracle's: a received family support or
      // gift, and a payment someone else made for him, of its amount, within
      // three days (ledger.py `v2_same_money_moves`).
      const answered = s.sources.find(
        (x) =>
          x.status === "RECEIVED" &&
          (x.kind === "FAMILY_SUPPORT" || x.kind === "GIFT") &&
          x.date !== null &&
          x.same_money_answer !== undefined &&
          !owner(c) &&
          c.payer_name === x.name &&
          x.amount === payment.amount &&
          daysApart(x.date, payment.date) <= 3,
      );
      payments.push({
        id: payment.id,
        weddingCostId: c.id,
        amount: String(payment.amount),
        paidAt: payment.date,
        viaOwnerSourceId: answered?.same_money_answer === "SAME" ? answered.id : null,
        duplicateCheckedAt: answered ? s.today : null,
      });
    }
  }
  return {
    today: s.today,
    weddingDate: s.wedding_date,
    budget: s.budget === null ? null : String(s.budget),
    mahrPays: s.persona === "GROOM",
    budgetIncludesMahr: s.budget_includes_mahr,
    items: s.items.map((entry) =>
      item(entry.id, {
        kind: entry.kind,
        allocatedAmount: entry.allocated === null ? null : String(entry.allocated),
        estimatedAmount: entry.estimated === null ? null : String(entry.estimated),
        notNeeded: entry.not_needed,
      }),
    ),
    costs: s.costs.map((c) =>
      cost(c.id, String(c.total), {
        budgetCategoryId: c.item,
        title: c.title,
        paid: String(netPaid(c)),
        payer: owner(c) ? s.persona : c.payer,
        payerName: c.payer_name,
        ownerMoney: owner(c),
        // D107: an expense is a part of its item's estimate at its own value.
        estimateCover: c.entry_kind === "EXPENSE" ? "PART" : c.cover,
        estimatePart: c.part === null ? null : String(c.part),
        ...(c.status === "CANCELLED" ? { cancelled: true } : {}),
        ...(c.mahr_deferred
          ? {
              mahrDeferred: {
                amount: String(c.mahr_deferred.amount),
                dueDate: c.mahr_deferred.due,
              },
            }
          : {}),
      }),
    ),
    schedules: s.costs
      .filter((c) => c.status !== "CANCELLED")
      .flatMap((c) =>
        c.schedules.map((entry, index) => ({
          id: `${c.id}-s${index}`,
          weddingCostId: c.id,
          amount: String(entry.amount),
          dueDate: entry.due,
          status: entry.status,
          note: null,
          remindAt: null,
          rescheduledFrom: null,
          partlyPaid: "0",
          createdAt: `2026-08-01T00:00:${String(index).padStart(2, "0")}.000Z`,
        })),
      ),
    payments,
    sources: s.sources.map((x) =>
      source(x.id, x.kind, String(x.amount), {
        sourceName: x.name,
        status: x.status,
        expectedAt: x.status === "PLEDGED" ? x.date : null,
        receivedAt: x.status === "RECEIVED" ? x.date : null,
        repayments: x.repayments.map((repayment, index) => ({
          id: `${x.id}-r${index}`,
          amount: String(repayment.amount),
          dueDate: repayment.due,
          status: repayment.status,
          note: null,
        })),
      }),
    ),
  };
}

const ORACLE_IDS = Object.keys(oracleExpected);
SCENARIOS.push(
  ...ORACLE_IDS.map((id) => ({ name: `D174 ${id}`, input: oracleInput(id) })),
);

const day = (value: unknown) =>
  value === null || value === undefined ? null : new Date(`${String(value)}T00:00:00+03:00`);
const dec = (value: unknown) => new Prisma.Decimal(String(value));
const decOrNull = (value: unknown) =>
  value === null || value === undefined ? null : dec(value);
const list = (value: unknown) => (Array.isArray(value) ? (value as Json[]) : []);

/** Dates as the day they fall on in Riyadh (D11), the way the phone keeps them. */
function plain(value: unknown): unknown {
  if (value instanceof Date) {
    return new Date(value.getTime() + 3 * 60 * 60 * 1000).toISOString().slice(0, 10);
  }
  if (Array.isArray(value)) return value.map(plain);
  if (value && typeof value === "object") {
    return Object.fromEntries(Object.entries(value).map(([key, entry]) => [key, plain(entry)]));
  }
  return value;
}

function answer(input: Json) {
  const zero = new Prisma.Decimal(0);
  const today = day(input.today) as Date;
  const items = list(input.items).map((row) => ({
    id: String(row.id),
    kind: row.kind as "WEDDING" | "MAHR",
    allocatedAmount: decOrNull(row.allocatedAmount),
    estimatedAmount: decOrNull(row.estimatedAmount),
    notNeeded: row.notNeeded === true,
  }));
  const costs = list(input.costs).map((row) => {
    const deferred = row.mahrDeferred as Json | undefined;
    return {
      id: String(row.id),
      budgetCategoryId: String(row.budgetCategoryId),
      title: String(row.title),
      totalAmount: dec(row.totalAmount),
      paid: dec(row.paid),
      payer: (row.payer as string | null) ?? null,
      payerName: (row.payerName as string | null) ?? null,
      ownerMoney: row.ownerMoney !== false,
      estimateCover: row.estimateCover as "WHOLE" | "PART",
      estimatePart: decOrNull(row.estimatePart),
      mahrDeferred: deferred
        ? { amount: dec(deferred.amount), dueDate: day(deferred.dueDate) }
        : null,
      cancelled: row.cancelled === true,
    };
  });
  const sources = input.sources === null
    ? null
    : list(input.sources).map((row) => ({
        id: String(row.id),
        kind: String(row.kind),
        sourceName: String(row.sourceName),
        contributorName: (row.contributorName as string | null) ?? null,
        amount: dec(row.amount),
        status: row.status as "RECEIVED" | "PLEDGED",
        expectedAt: day(row.expectedAt),
        receivedAt: day(row.receivedAt),
        repayments: list(row.repayments).map((repayment) => ({
          id: String(repayment.id),
          amount: dec(repayment.amount),
          dueDate: day(repayment.dueDate),
          status: repayment.status as "PLANNED" | "PAID" | "CANCELLED",
          note: (repayment.note as string | null) ?? null,
        })),
      }));
  // «معك» is the plan's own (MODEL R1), as the money read composes it.
  const plan = composeMoneyPlan({
    today,
    zero,
    weddingDate: day(input.weddingDate),
    payments: list(input.payments).map((row) => ({
      id: String(row.id),
      weddingCostId: String(row.weddingCostId),
      amount: dec(row.amount),
      paidAt: day(row.paidAt) as Date,
      viaOwnerSourceId: (row.viaOwnerSourceId as string | null) ?? null,
      duplicateCheckedAt: day(row.duplicateCheckedAt),
    })),
    budget: decOrNull(input.budget),
    mahrPays: input.mahrPays === true,
    budgetIncludesMahr: input.budgetIncludesMahr === true,
    items,
    costs,
    schedules: list(input.schedules).map((row) => ({
      id: String(row.id),
      weddingCostId: String(row.weddingCostId),
      amount: dec(row.amount),
      dueDate: day(row.dueDate) as Date,
      status: row.status as "PENDING" | "PAID" | "CANCELLED",
      note: (row.note as string | null) ?? null,
      remindAt: day(row.remindAt),
      rescheduledFrom: day(row.rescheduledFrom),
      partlyPaid: dec(row.partlyPaid),
      createdAt: new Date(String(row.createdAt)),
    })),
    sources,
  });
  return plain({
    items: items.map((row) => presentPlanItem(plan, row)),
    ...presentMoneyPlan(plan),
  });
}

function fixtures() {
  return {
    note:
      "Generated by backend/test/money-plan-fixtures.test.ts (npm run contracts:money-plan). " +
      "The server's answers; the phone's copy must give the same.",
    scenarios: SCENARIOS.map((scenario) => ({
      name: scenario.name,
      input: scenario.input,
      answer: answer(scenario.input),
    })),
  };
}

test("the phone's money fixtures are the server's answers", () => {
  const expected = `${JSON.stringify(fixtures(), null, 2)}\n`;
  if (process.env.WRITE_MONEY_PLAN_FIXTURES === "1") {
    writeFileSync(FIXTURES, expected);
  }
  assert.equal(
    readFileSync(FIXTURES, "utf8").replace(/\r\n/g, "\n"),
    expected,
    "mobile/test/fixtures/money_plan_fixtures.json is stale: npm run contracts:money-plan",
  );
});

test("the fixtures cover every verdict and the cases the phone must agree on", () => {
  const all = fixtures().scenarios.map((scenario) => scenario.answer as Json);
  const verdicts = new Set(
    all.map((entry) => (entry.coverage as Json | null)?.verdict ?? "NONE"),
  );
  for (const verdict of ["NOTHING_DUE", "COVERED", "COVERED_IF_PLEDGES", "SHORT", "NONE"]) {
    assert.ok(verdicts.has(verdict), `a scenario answers ${verdict}`);
  }
  const groom = all[0];
  // D104: 1,900 received − 3,350 his money paid (the hall's 1,200, the
  // dress's 150, the mahr's 2,000) − 100 repaid is below zero: «معك» is 0.
  assert.equal((groom.coverage as Json).cash, "0");
  assert.ok(
    ((groom.coverage as Json).pledgesIgnored as Json[]).some((pledge) => pledge.reason === "LATE"),
  );
});

// Review 2026-12-06 (MODEL R1, V2-5): «معك» took a cancelled agreement's
// payment out, «دفعت أنت» (`spent`) did not, so «وصلك − دفعت أنت» under it
// did not add up to it.
test("«دفعت أنت» holds a cancelled agreement's payment, so «معك» adds up", () => {
  const scenario = fixtures().scenarios.find(
    (entry) => entry.name === "a cancelled agreement's payment",
  ) as { answer: Json };
  const costs = scenario.answer.costs as Json;
  const funding = scenario.answer.funding as Json;
  assert.equal(costs.paidByOwner, "200");
  assert.equal(costs.paidOnCancelled, "100");
  assert.equal(funding.spent, "300");
  assert.equal(funding.availableCash, "700");
  assert.equal(1000 - Number(funding.spent), Number(funding.availableCash));
});

test("D114: the owner's numbers, the mahr outside and inside the budget", () => {
  const byName = new Map(
    fixtures().scenarios.map((scenario) => [scenario.name, scenario.answer as Json]),
  );
  const figures = (name: string) => {
    const answer = byName.get(name) as Json;
    const budget = answer.budget as Json;
    const expected = answer.expected as Json;
    return {
      includesMahr: budget.includesMahr,
      confirmedCost: budget.confirmedCost,
      paid: budget.paid,
      outstanding: budget.outstanding,
      remaining: budget.remaining,
      unallocated: budget.unallocated,
      count: budget.count,
      budgetLeft: expected.budgetLeft,
      mahr: (expected.mahr as Json).expected,
    };
  };
  assert.deepEqual(figures("owner's numbers, mahr outside"), {
    includesMahr: false,
    confirmedCost: "0",
    paid: "0",
    outstanding: "0",
    remaining: "7000000",
    unallocated: "7000000",
    count: 0,
    budgetLeft: "7000000",
    mahr: "2000000",
  });
  assert.deepEqual(figures("owner's numbers, mahr inside"), {
    includesMahr: true,
    confirmedCost: "2000000",
    paid: "500000",
    outstanding: "1500000",
    remaining: "5000000",
    unallocated: "5000000",
    count: 0,
    budgetLeft: "5000000",
    mahr: "2000000",
  });
  const outside = byName.get("owner's numbers, mahr outside") as Json;
  const inside = byName.get("owner's numbers, mahr inside") as Json;
  for (const key of ["outstanding", "obligations", "duesByMonth", "coverage", "family"]) {
    assert.deepEqual(inside[key], outside[key], key);
  }
  assert.equal(figures("mahr inside, over the budget").budgetLeft, "-500000");
  assert.equal(figures("mahr inside, allocations no longer fit").unallocated, "-1000000");
  assert.equal(figures("bride, mahr inside sent").includesMahr, false);
  assert.equal(figures("phone plan, draft mahr outside").budgetLeft, "5500000");
  assert.equal(figures("phone plan, draft mahr inside").budgetLeft, "3500000");
});

// F11 (docs/project/money/ACCEPTANCE.md): the oracle's S11 figures. The kiswa
// expects its 1,000,000 estimate (500,000 of it still open), the decor its
// 600,000 agreement, the band nothing: 1,600,000 of a 5,000,000 budget.
test("D174 S11: an item not needed expects nothing", () => {
  const s11 = fixtures().scenarios.find((scenario) => scenario.name === "S11: an item not needed")
    ?.answer as Json;
  const expected = s11.expected as Json;
  assert.equal(expected.total, "1600000");
  assert.equal(expected.budgetLeft, "3400000");
  assert.equal((expected.wedding as Json).estimateLeft, "500000");
  assert.equal(((s11.coverage as Json).estimates as Json).left, "500000");
  assert.equal((s11.coverage as Json).verdict, "NOTHING_DUE");
  const music = (s11.items as Json[]).find((row) => row.id === "music") as Json;
  assert.equal(music.expectedCost, "0");
  assert.equal(music.costKnown, true);
});

// Review 2026-11-09 (AGENTS.md rule 11, one implementation of each thing):
// the money summary serves each item through the presenter these fixtures
// hold the phone to, and the day in Riyadh has one rule.
test("the money summary presents each item through presentPlanItem", () => {
  const picture = readFileSync(
    path.join(__dirname, "..", "src", "modules", "finance", "infrastructure", "money-picture.ts"),
    "utf8",
  );
  assert.match(picture, /presentPlanItem\(plan, category\)/);
  assert.doesNotMatch(picture, /expectedCost:\s*expected\.expected/);
});

test("D11: the day in Riyadh is worked out in one place", () => {
  const root = path.join(__dirname, "..", "src");
  const offenders: string[] = [];
  const walk = (dir: string) => {
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) walk(full);
      else if (entry.name.endsWith(".ts")) {
        const source = readFileSync(full, "utf8");
        if (/function riyadhDay\w*\(/.test(source)) offenders.push(path.relative(root, full));
      }
    }
  };
  walk(root);
  assert.deepEqual(offenders, [path.join("modules", "finance", "domain", "money-timeline-policy.ts")]);
});

// ---------------------------------------------------------------------------
// D174 F1: every glossary figure (docs/project/money/MODEL.md §4) of every
// oracle plan, read from the server's answer, equals the oracle's «target».
// Q5 (أ) is the rule (D184): items someone else pays count in the prep budget.
// ---------------------------------------------------------------------------

const ORACLE_KEYS = [
  "cash",
  "unrecorded_spend",
  "pledged",
  "owed_total",
  "owed_by_wedding",
  "owed_after_wedding",
  "owed_after_wedding_parts",
  "loan_debt",
  "loan_debt_parts",
  "overdue",
  "overdue_all",
  "verdict",
  "no_agreement_yet",
  "deepest_A",
  "deepest_B",
  "pledge_deepest_A",
  "shortfall",
  "first_short_date",
  "first_short_amount",
  "shortfall_if_pledges",
  "after_wedding_shortfall",
  "after_wedding_shortfall_date",
  "end_A",
  "estimates_left",
  "shortfall_if_estimates",
  "pledges_counted",
  "pledges_not_counted",
  "marriage_budget",
  "prep_budget",
  "prep_expected",
  "prep_left",
  "unallocated",
  "items_over_allocation",
  "paid_by_owner",
  "paid_by_others",
  "paid_on_cancelled",
  "on_others",
  "duplicate_suspects",
] as const;

const num = (value: unknown): number | undefined =>
  value === null || value === undefined ? undefined : Number(value);
const numOrNull = (value: unknown): number | null | undefined =>
  value === null ? null : num(value);
/** A deficit as the oracle writes it: below zero, or 0 (never -0). */
const below = (amount: unknown) => {
  const value = num(amount) ?? 0;
  return value === 0 ? 0 : -value;
};
const sumOf = (rows: Json[], of: (row: Json) => unknown) =>
  rows.reduce((total, row) => total + (num(of(row)) ?? 0), 0);

/** The oracle's figures as the server's answer says them. */
function oracleView(answer: Json, input: Json): Json {
  const funding = answer.funding as Json | null | undefined;
  const costs = (answer.costs ?? {}) as Json;
  const budget = answer.budget as Json;
  const expected = answer.expected as Json;
  const outstanding = answer.outstanding as Json;
  const dues = answer.duesByMonth as Json;
  const lines = (answer.obligations as Json[]).filter((line) => line.ownerMoney === true);
  const coverage = answer.coverage as Json | null;
  const run = (key: string) => ((coverage?.[key] ?? {}) as Json);
  const shortOf = (value: unknown) => (value ?? null) as Json | null;
  const loanUnplanned = sumOf(list(funding?.loanUnplanned), (row) => row.amount);
  const view: Json = {
    cash: funding ? num(funding.availableCash) : 0,
    unrecorded_spend: funding ? num(funding.unrecordedSpend) : 0,
    pledged: coverage
      ? sumOf(list(coverage.pledgesCounted), (row) => row.amount) +
        sumOf(list(coverage.pledgesIgnored), (row) => row.amount)
      : 0,
    owed_total: num(outstanding.owner),
    owed_by_wedding: num(outstanding.ownerByWedding),
    owed_after_wedding: num(outstanding.ownerAfterWedding),
    owed_after_wedding_parts: {
      deferred_mahr_undated: sumOf(
        lines.filter((line) => line.kind === "MAHR_DEFERRED" && line.dueDate === null),
        (line) => line.amount,
      ),
      deferred_mahr_after_wedding: sumOf(
        lines.filter((line) => line.kind === "MAHR_DEFERRED" && line.horizon === "AFTER_WEDDING"),
        (line) => line.amount,
      ),
      schedules_after_wedding: sumOf(
        lines.filter((line) => line.kind === "DUE" && line.horizon === "AFTER_WEDDING"),
        (line) => line.amount,
      ),
    },
    loan_debt: funding ? num(funding.loanDebt) : 0,
    loan_debt_parts: {
      planned: (funding ? (num(funding.loanDebt) ?? 0) : 0) - loanUnplanned,
      unplanned: loanUnplanned,
    },
    overdue: num((dues.overdue as Json).ownerAmount),
    overdue_all: num((dues.overdue as Json).amount),
    marriage_budget: numOrNull(budget.marriageBudget),
    prep_budget: numOrNull(budget.prepBudget),
    prep_expected: num((expected.wedding as Json).expected),
    prep_left: numOrNull(expected.prepLeft),
    unallocated: numOrNull(budget.unallocated),
    items_over_allocation: (answer.items as Json[])
      .filter((row) => row.overBudget === true)
      .map((row) => row.id),
    paid_by_owner: num(costs.paidByOwner),
    paid_by_others: num(costs.paidByOthers),
    paid_on_cancelled: num(costs.paidOnCancelled),
    on_others: num(outstanding.others),
    duplicate_suspects: list(answer.duplicateSuspects).map((pair) => {
      const payment = list(input.payments).find((row) => row.id === pair.paymentId) as Json;
      return `source:${String(pair.sourceId)}~payment:${String(payment.weddingCostId)}@${String(payment.paidAt)}`;
    }),
    verdict: coverage ? coverage.verdict : null,
    // Not said without a verdict.
    first_short_amount: null,
    end_A: null,
  };
  if (!coverage) return view;
  const said = coverage.verdict === "SHORT" || coverage.verdict === "COVERED_IF_PLEDGES";
  const firstShort = shortOf(run("withoutPledges").firstShort);
  const after = shortOf(coverage.afterWeddingShortfall);
  const estimates = (coverage.estimates ?? {}) as Json;
  return {
    ...view,
    no_agreement_yet:
      coverage.verdict === "NOTHING_DUE" && (num(estimates.left) ?? 0) > 0,
    deepest_A: below(shortOf(run("withoutPledges").deepest)?.amount),
    deepest_B: below(shortOf(run("afterWedding").deepest)?.amount),
    pledge_deepest_A: below(shortOf(run("withPledges").deepest)?.amount),
    shortfall: num(coverage.shortfall) ?? 0,
    first_short_date: said && firstShort ? (firstShort.date ?? "BEFORE_WEDDING") : null,
    first_short_amount: said && firstShort ? num(firstShort.amount) : null,
    shortfall_if_pledges: num(coverage.shortfallIfPledges) ?? 0,
    after_wedding_shortfall: after ? num(after.amount) : 0,
    after_wedding_shortfall_date: after ? after.date : null,
    end_A: numOrNull(coverage.endBeforeWedding ?? null),
    estimates_left: num(estimates.left),
    shortfall_if_estimates: num(estimates.shortfall),
    pledges_counted: list(coverage.pledgesCounted).map((row) => row.id),
    pledges_not_counted: list(coverage.pledgesIgnored).map((row) => row.id),
  };
}

/** The oracle's «target» for the keys above (Q5 (ب)'s `_owner` figures dropped, D184). */
function oracleTarget(id: string): Json {
  const target = oracleExpected[id].target;
  const picked: Json = {};
  for (const key of ORACLE_KEYS) {
    if (!(key in target)) continue;
    picked[key] =
      key === "duplicate_suspects"
        ? (target[key] as Json[]).filter((pair) => pair.shown === true).map((pair) => pair.pair)
        : target[key];
  }
  return picked;
}

for (const id of ORACLE_IDS) {
  test(`D174 ${id}: the server answers as the oracle`, () => {
    const scenario = SCENARIOS.find((entry) => entry.name === `D174 ${id}`) as Scenario;
    const target = oracleTarget(id);
    const view = oracleView(answer(scenario.input) as Json, scenario.input);
    const shown: Json = {};
    for (const key of Object.keys(target)) shown[key] = view[key];
    assert.deepStrictEqual(shown, target);
  });
}
