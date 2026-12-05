import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import { BadRequestException, ConflictException } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { mahrAgreementViolation } from "../src/modules/finance/domain/mahr-policy";
import {
  recordMahrInTransaction,
  recordPlanMahrInTransaction,
} from "../src/modules/finance/infrastructure/mahr.repository";
import { recordSameMoneyAnswer } from "../src/modules/finance/infrastructure/wedding-costs.repository";
import { parseMahrAgreement } from "../src/modules/finance/public/mahr-agreement";
import { plainToInstance } from "class-transformer";
import { validate } from "class-validator";
import { CompleteOnboardingDto } from "../src/onboarding/dto/complete-onboarding.dto";
import { ImportLocalPlanDto } from "../src/onboarding/dto/import-local-plan.dto";

// D174 B5: a06 before the plan exists (and a phone plan's import) takes the
// deferred part too; before, the onboarding DTO had no `deferred`.
for (const Dto of [CompleteOnboardingDto, ImportLocalPlanDto]) {
  test(`${Dto.name} takes the mahr's deferred part, with or without a day`, async () => {
    const read = (deferred: unknown) =>
      plainToInstance(Dto, {
        ...(Dto === ImportLocalPlanDto ? { clientMigrationId: "b5-deferred" } : {}),
        mahr: { total: "2500000", settled: "1100000", deferred },
      });
    const strict = { whitelist: true, forbidNonWhitelisted: true };
    for (const deferred of [
      { amount: "1000000", dueDate: null },
      { amount: 1000000, dueDate: "2027-06-01T00:00:00.000Z" },
      null,
    ]) {
      const dto = read(deferred);
      assert.deepEqual(await validate(dto, strict), []);
      const agreement = parseMahrAgreement(dto.mahr!);
      assert.equal(agreement.deferred?.amount.toString() ?? null, deferred ? "1000000" : null);
    }
    const badDay = await validate(read({ amount: "1000000", dueDate: "June" }), strict);
    assert.equal(badDay.length, 1, "a deferred day that is no date is refused");
    const noAmount = await validate(read({ dueDate: null }), strict);
    assert.equal(noAmount.length, 1, "a deferred part with no amount is refused");
  });
}

// D174 B1 (docs/project/money/BUILD_PLAN.md): the mahr's deferred part
// (D171, MODEL R6) and the owner's answer to «نفس المال أم مال آخر؟» (R8,
// Q11 in D184) are kept in the database.

const d = (value: string | number) => new Prisma.Decimal(value);
const NOW = new Date("2026-12-04T09:00:00.000Z");

/** A transaction that records what the mahr writes. */
function mahrTx() {
  const writes: Record<string, unknown[]> = { cost: [], source: [] };
  const tx = {
    budgetCategory: {
      findFirst: async () => null,
      findUnique: async () => null,
      create: async () => ({ id: "mahr-item" }),
    },
    weddingCost: {
      create: async (args: { data: unknown }) => {
        writes.cost.push(args.data);
        return { id: "mahr" };
      },
    },
    fundingSource: {
      count: async () => 0,
      create: async (args: { data: unknown }) => {
        writes.source.push(args.data);
        return { id: `source-${writes.source.length}` };
      },
    },
  } as unknown as Prisma.TransactionClient;
  return { tx, writes };
}

test("mahr records its deferred part", async () => {
  const agreement = parseMahrAgreement({
    total: "2500000",
    settled: "1100000",
    remainingDueDate: "2027-01-20T00:00:00.000Z",
    deferred: { amount: "1000000", dueDate: null },
  });
  assert.equal(agreement.deferred?.amount.toString(), "1000000");
  assert.equal(agreement.deferred?.dueAt, null);
  const { tx, writes } = mahrTx();
  assert.equal(await recordMahrInTransaction(tx, "plan", "PAYS", agreement, NOW), "RECORDED");
  const [cost] = writes.cost as Array<Record<string, unknown> & {
    paymentSchedules?: { create: Array<{ amount: Prisma.Decimal; dueDate: Date }> };
    payments?: { create: Array<{ amount: Prisma.Decimal }> };
  }>;
  assert.equal(String(cost.totalAmount), "2500000");
  assert.equal(String(cost.mahrDeferredAmount), "1000000");
  assert.equal(cost.mahrDeferredDueDate, null);
  // Handed over 1,100,000; the advance's rest is 400,000 on its day (MODEL
  // R6: the dates are the advance's, the deferred part has its own day).
  assert.equal(String(cost.payments?.create[0].amount), "1100000");
  assert.equal(String(cost.paymentSchedules?.create[0].amount), "400000");
  assert.equal(cost.paymentSchedules?.create[0].dueDate.toISOString(), "2027-01-20T00:00:00.000Z");
});

test("a mahr with no deferred part is recorded as before", async () => {
  const { tx, writes } = mahrTx();
  await recordMahrInTransaction(
    tx,
    "plan",
    "PAYS",
    parseMahrAgreement({ total: "3000000", settled: "2000000", remainingDueDate: "2026-12-15" }),
    NOW,
  );
  const [cost] = writes.cost as Array<Record<string, unknown> & {
    paymentSchedules?: { create: Array<{ amount: Prisma.Decimal }> };
  }>;
  assert.equal("mahrDeferredAmount" in cost, false);
  assert.equal(String(cost.paymentSchedules?.create[0].amount), "1000000");
});

test("the bride's deferred mahr is money still to come to her, on its day", async () => {
  const { tx, writes } = mahrTx();
  await recordMahrInTransaction(
    tx,
    "plan",
    "RECEIVES",
    parseMahrAgreement({
      total: "2500000",
      settled: "1000000",
      remainingDueDate: "2027-01-15",
      deferred: { amount: "1000000", dueDate: "2028-06-01" },
    }),
    NOW,
  );
  const sources = (writes.source as Array<Record<string, unknown>>).map((row) => [
    row.sourceName,
    String(row.amount),
    row.status,
    row.expectedAt instanceof Date ? (row.expectedAt as Date).toISOString().slice(0, 10) : null,
  ]);
  assert.deepEqual(sources, [
    ["مؤخّر المهر", "1000000", "PLEDGED", "2028-06-01"],
    ["المهر من العريس", "1000000", "RECEIVED", null],
    ["باقي المهر", "500000", "PLEDGED", "2027-01-15"],
  ]);
});

test("deferred cannot exceed the unpaid mahr", async () => {
  const violation = mahrAgreementViolation({
    total: d(2_500_000),
    settled: d(1_100_000),
    deferred: { amount: d(2_000_000) },
  });
  assert.equal(violation?.kind, "invalid");
  assert.equal(violation?.code, "FINANCE_MAHR_DEFERRED_EXCEEDS_REST");
  assert.match(violation?.userMessage ?? "", /^مؤخّر المهر لا يزيد/u);
  // Within what is left (1,400,000) it is kept.
  assert.equal(
    mahrAgreementViolation({ total: d(2_500_000), settled: d(1_100_000), deferred: { amount: d(1_400_000) } }),
    null,
  );
  assert.equal(
    mahrAgreementViolation({ total: d(2_500_000), settled: d(0), deferred: { amount: d(0) } })?.code,
    "FINANCE_MAHR_DEFERRED_NOT_POSITIVE",
  );
  // As the mahr endpoint answers it: 400 with the reason in Arabic.
  const { tx, writes } = mahrTx();
  await assert.rejects(
    recordPlanMahrInTransaction(
      tx,
      "plan",
      "GROOM",
      parseMahrAgreement({
        total: "2500000",
        settled: "1100000",
        deferred: { amount: "2000000", dueDate: null },
      }),
      NOW,
    ),
    (error: unknown) => {
      assert.ok(error instanceof BadRequestException);
      const body = (error as BadRequestException).getResponse() as {
        statusCode: number;
        message: string;
      };
      assert.equal(body.statusCode, 400);
      assert.match(body.message, /[؀-ۿ]/u);
      return true;
    },
  );
  assert.equal(writes.cost.length, 0);
});

/** A transaction with one payment, as `recordSameMoneyAnswer` reads it. */
function paymentTx(payment: {
  payer: string | null;
  entryType?: "PAYMENT" | "REVERSAL";
  reversed?: boolean;
  viaOwnerSourceId?: string | null;
  duplicateCheckedAt?: Date | null;
  sources?: Record<string, { kind: string; status: string }>;
}) {
  const state = {
    viaOwnerSourceId: payment.viaOwnerSourceId ?? null,
    duplicateCheckedAt: payment.duplicateCheckedAt ?? null,
  };
  const updates: unknown[] = [];
  const tx = {
    costPayment: {
      findUnique: async () => ({
        id: "gold-p0",
        entryType: payment.entryType ?? "PAYMENT",
        viaOwnerSourceId: state.viaOwnerSourceId,
        duplicateCheckedAt: state.duplicateCheckedAt,
        reversedBy: payment.reversed ? { id: "r" } : null,
        weddingCost: { weddingPlanId: "plan", status: "OPEN", payer: payment.payer },
      }),
      update: async (args: { data: typeof state }) => {
        updates.push(args.data);
        Object.assign(state, args.data);
        return { ...state };
      },
    },
    fundingSource: {
      findFirst: async (args: { where: { id: string; weddingPlanId: string } }) =>
        payment.sources?.[args.where.id] ?? null,
    },
  } as unknown as Prisma.TransactionClient;
  return { tx, updates };
}

const answer = (
  tx: Prisma.TransactionClient,
  answerWord: "SAME" | "OTHER",
  sourceId?: string,
  answeredAt = NOW,
) =>
  recordSameMoneyAnswer(tx, {
    paymentId: "gold-p0",
    weddingPlanId: "plan",
    persona: "GROOM",
    answer: answerWord,
    sourceId,
    answeredAt,
  });

test("same money answer SAME links the source", async () => {
  // S8b: the father gave 500,000 (received) and the same 500,000 is
  // recorded as his payment on the gold he pays for the groom.
  const { tx, updates } = paymentTx({
    payer: "FAMILY",
    sources: { dad: { kind: "FAMILY_SUPPORT", status: "RECEIVED" } },
  });
  const first = await answer(tx, "SAME", "dad");
  assert.deepEqual(first, {
    paymentId: "gold-p0",
    answer: "SAME",
    viaOwnerSourceId: "dad",
    duplicateCheckedAt: NOW,
  });
  // The same request again changes nothing: its first day stays.
  const again = await answer(tx, "SAME", "dad", new Date("2026-12-05T09:00:00.000Z"));
  assert.deepEqual(again, first);
  assert.equal(updates.length, 1);
  // Another answer replaces it, and names no source.
  const other = await answer(tx, "OTHER", "dad", new Date("2026-12-06T09:00:00.000Z"));
  assert.equal(other.answer, "OTHER");
  assert.equal(other.viaOwnerSourceId, null);
  assert.equal(updates.length, 2);
});

test("«نفس المال؟» is asked of someone else's payment, from received family money", async () => {
  const refused = async (
    payment: Parameters<typeof paymentTx>[0],
    word: "SAME" | "OTHER",
    sourceId: string | undefined,
    kind: typeof BadRequestException | typeof ConflictException,
    code: string,
  ) => {
    const { tx, updates } = paymentTx(payment);
    await assert.rejects(answer(tx, word, sourceId), (error: unknown) => {
      assert.ok(error instanceof kind, code);
      assert.equal(((error as BadRequestException).getResponse() as { code: string }).code, code);
      return true;
    });
    assert.equal(updates.length, 0);
  };
  // His own money paid it (no payer, his own side, or shared).
  for (const payer of [null, "GROOM", "SHARED"]) {
    await refused({ payer }, "OTHER", undefined, ConflictException, "FINANCE_SAME_MONEY_OWNER_PAYMENT");
  }
  // A reversed payment, or a reversal, is no payment of his.
  await refused({ payer: "FAMILY", reversed: true }, "OTHER", undefined, ConflictException, "FINANCE_SAME_MONEY_OWNER_PAYMENT");
  await refused({ payer: "FAMILY", entryType: "REVERSAL" }, "OTHER", undefined, ConflictException, "FINANCE_SAME_MONEY_OWNER_PAYMENT");
  // SAME names the money it came from: received support or a gift of the plan.
  await refused({ payer: "FAMILY" }, "SAME", undefined, BadRequestException, "FINANCE_SAME_MONEY_SOURCE_REQUIRED");
  await refused(
    { payer: "FAMILY", sources: { sav: { kind: "SAVINGS", status: "RECEIVED" } } },
    "SAME",
    "sav",
    BadRequestException,
    "FINANCE_SAME_MONEY_SOURCE_KIND",
  );
  await refused(
    { payer: "FAMILY", sources: { promise: { kind: "FAMILY_SUPPORT", status: "PLEDGED" } } },
    "SAME",
    "promise",
    BadRequestException,
    "FINANCE_SAME_MONEY_SOURCE_KIND",
  );
  await refused({ payer: "FAMILY" }, "SAME", "elsewhere", BadRequestException, "FINANCE_SAME_MONEY_SOURCE_KIND");
});
