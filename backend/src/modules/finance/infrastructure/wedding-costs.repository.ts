import { NotFoundException } from '@nestjs/common';
import { CostPaymentType, PaymentScheduleStatus, Prisma, WeddingCostStatus, type CostEntryKind, type CostPayer, type EstimateCover, type WeddingCost } from '@prisma/client';
import type { PrismaService } from '../../../platform/database/prisma.service';
import { weddingCostResponseInclude } from '../public/wedding-cost.presenter';
import { likePatternContaining } from '../../../shared-kernel/text/arabic-search';
import { sameMoneyAnswerViolation } from '../domain/funding-policy';
import { openAmountsOfAgreement } from '../domain/money-timeline-policy';
import { paidFromOwnerMoney } from '../domain/payer-policy';
import { raiseFinanceViolation } from '../internal/finance-violation.http';

type Client = Prisma.TransactionClient | PrismaService;

const paymentInclude = Prisma.validator<Prisma.CostPaymentInclude>()({
  weddingCost: { include: { budgetCategory: { select: { name: true } } } },
  reversedBy: { select: { id: true } },
});
const scheduleInclude = Prisma.validator<Prisma.PaymentScheduleInclude>()({
  weddingCost: { include: { budgetCategory: { select: { name: true } } } },
});

type IdSet = { in: string[] };
type CostWhere = {
  id?: string | IdSet;
  weddingPlanId?: string;
  status?: WeddingCostStatus;
  budgetCategoryId?: string;
  quoteOfferId?: string;
  providerId?: { not: null };
  payer?: CostPayer;
};
type CostData = {
  weddingPlanId: string;
  budgetCategoryId: string;
  providerId: string | null;
  quoteOfferId: string | null;
  partyName: string | null;
  partyPhone: string | null;
  title: string;
  totalAmount: Prisma.Decimal;
  paidAmount: Prisma.Decimal;
  agreementDate: Date | null;
  status: WeddingCostStatus;
  payer?: CostPayer | null;
  payerName?: string | null;
  note: string | null;
  /** V1 checklist 4.10: the one account that sees a private cost. */
  privateToUserId?: string | null;
  /** D107. */
  entryKind?: CostEntryKind;
  /** D105. */
  estimateCover?: EstimateCover;
  estimatePart?: Prisma.Decimal | null;
};
type CostUpdate = Partial<Omit<CostData, 'weddingPlanId'>>;
type CostSort = { createdAt?: 'asc' | 'desc'; id?: 'asc' | 'desc' };
type CostReadArgs = {
  where: CostWhere;
  include?: typeof weddingCostResponseInclude;
  select?: { weddingPlanId?: true; providerId?: true };
  orderBy?: CostSort[];
  skip?: number;
  take?: number;
  distinct?: ['providerId'];
};
type CostFindArgs = {
  where: { id: string };
  include?: typeof weddingCostResponseInclude;
  select?: { weddingPlanId: true };
};
type CostUpdateArgs = {
  where: { id: string };
  data: CostUpdate;
  include?: typeof weddingCostResponseInclude;
};
type PaymentWhere = {
  id?: string | IdSet;
  weddingCostId?: string;
  paymentScheduleId?: string;
  lowersScheduleId?: string;
  entryType?: CostPaymentType;
  weddingCost?: { weddingPlanId: string; id?: IdSet };
};
type PaymentData = {
  weddingCostId: string;
  amount: Prisma.Decimal;
  paidAt: Date;
  entryType?: CostPaymentType;
  paymentScheduleId?: string;
  /** D106: a partial payment of this pending date. */
  lowersScheduleId?: string;
  reversalOfId?: string;
  method?: string | null;
  note?: string | null;
};
type PaymentReadArgs = {
  where: PaymentWhere;
  include?: typeof paymentInclude;
  select?: { id: true } | { weddingCostId: true; weddingCost: { select: { weddingPlanId: true } } };
  orderBy?: { paidAt?: 'asc' | 'desc'; createdAt?: 'asc' | 'desc' }[];
  skip?: number;
  take?: number;
};
type PaymentFindArgs = {
  where: { id: string };
  include?: typeof paymentInclude;
  select?: { weddingCostId: true; weddingCost: { select: { weddingPlanId: true } } };
};
type ActivePaymentArgs = {
  where: { paymentScheduleId: string; entryType: CostPaymentType; reversedBy: null };
  select?: { id: true };
  include?: typeof paymentInclude;
  orderBy?: { createdAt: 'desc' };
};
type ScheduleWhere = {
  id?: string | IdSet;
  weddingCostId?: string;
  weddingCost?: { weddingPlanId: string; id?: IdSet; status?: { not: WeddingCostStatus } };
  status?: PaymentScheduleStatus;
  dueDate?: { lte: Date };
  cancelledByPaidInFullAt?: { not: null };
};
type ScheduleData = {
  weddingCostId: string;
  amount: Prisma.Decimal;
  dueDate: Date;
  note: string | null;
  remindAt?: Date | null;
};
type ScheduleUpdate = {
  amount?: Prisma.Decimal;
  dueDate?: Date;
  note?: string | null;
  /** D106. */
  remindAt?: Date | null;
  rescheduledFrom?: Date | null;
  status?: PaymentScheduleStatus;
  paidAt?: Date | null;
  cancelledByPaidInFullAt?: Date | null;
};
type ScheduleReadArgs = {
  where: ScheduleWhere;
  include?: typeof scheduleInclude;
  orderBy?: { dueDate?: 'asc' | 'desc'; createdAt?: 'asc' | 'desc' }[];
};

// The application service keeps authorization and transaction order; this file
// owns the Finance persistence operations on the supplied client.
export function insertWeddingCost(client: Client, args: { data: CostData }): Promise<WeddingCost>;
export function insertWeddingCost(client: Client, args: { data: CostData }) {
  return client.weddingCost.create(args as Prisma.WeddingCostCreateArgs);
}

export function requireWeddingCost<T extends CostFindArgs>(client: Client, args: T): Promise<Prisma.WeddingCostGetPayload<T>>;
export function requireWeddingCost(client: Client, args: CostFindArgs) {
  return client.weddingCost.findUniqueOrThrow(args as Prisma.WeddingCostFindUniqueOrThrowArgs);
}

export function listWeddingCosts<T extends CostReadArgs>(client: Client, args: T): Promise<Prisma.WeddingCostGetPayload<T>[]>;
export function listWeddingCosts(client: Client, args: CostReadArgs) {
  return client.weddingCost.findMany(args as Prisma.WeddingCostFindManyArgs);
}

export function countWeddingCosts(client: Client, args: { where: CostWhere }) {
  return client.weddingCost.count(args);
}

export function findVisibleWeddingCost<T extends CostReadArgs>(client: Client, args: T): Promise<Prisma.WeddingCostGetPayload<T> | null>;
export function findVisibleWeddingCost(client: Client, args: CostReadArgs) {
  return client.weddingCost.findFirst(args as Prisma.WeddingCostFindFirstArgs);
}

export function findWeddingCost<T extends CostFindArgs>(client: Client, args: T): Promise<Prisma.WeddingCostGetPayload<T> | null>;
export function findWeddingCost(client: Client, args: CostFindArgs) {
  return client.weddingCost.findUnique(args as Prisma.WeddingCostFindUniqueArgs);
}

export function updateWeddingCost<T extends CostUpdateArgs>(client: Client, args: T): Promise<Prisma.WeddingCostGetPayload<T>>;
export function updateWeddingCost(client: Client, args: CostUpdateArgs) {
  return client.weddingCost.update(args as Prisma.WeddingCostUpdateArgs);
}

export function deleteWeddingCost(client: Client, args: { where: { id: string } }) {
  return client.weddingCost.delete(args);
}

export function insertCostPayment<T extends { data: PaymentData; include?: typeof paymentInclude }>(client: Client, args: T): Promise<Prisma.CostPaymentGetPayload<T>>;
export function insertCostPayment(client: Client, args: { data: PaymentData; include?: typeof paymentInclude }) {
  return client.costPayment.create(args as Prisma.CostPaymentCreateArgs);
}

export function listCostPayments<T extends PaymentReadArgs>(client: Client, args: T): Promise<Prisma.CostPaymentGetPayload<T>[]>;
export function listCostPayments(client: Client, args: PaymentReadArgs) {
  return client.costPayment.findMany(args as Prisma.CostPaymentFindManyArgs);
}

export function countCostPayments(client: Client, args: { where: PaymentWhere }) {
  return client.costPayment.count(args);
}

export function findVisibleCostPayment<T extends PaymentReadArgs>(client: Client, args: T): Promise<Prisma.CostPaymentGetPayload<T> | null>;
export function findVisibleCostPayment(client: Client, args: PaymentReadArgs) {
  return client.costPayment.findFirst(args as Prisma.CostPaymentFindFirstArgs);
}

export function findActiveSchedulePayment<T extends ActivePaymentArgs>(client: Client, args: T): Promise<Prisma.CostPaymentGetPayload<T> | null>;
export function findActiveSchedulePayment(client: Client, args: ActivePaymentArgs) {
  return client.costPayment.findFirst(args as Prisma.CostPaymentFindFirstArgs);
}

export function findCostPayment<T extends PaymentFindArgs>(client: Client, args: T): Promise<Prisma.CostPaymentGetPayload<T> | null>;
export function findCostPayment(client: Client, args: PaymentFindArgs) {
  return client.costPayment.findUnique(args as Prisma.CostPaymentFindUniqueArgs);
}

export function insertPaymentSchedule<T extends { data: ScheduleData; include: typeof scheduleInclude }>(client: Client, args: T): Promise<Prisma.PaymentScheduleGetPayload<T>>;
export function insertPaymentSchedule(client: Client, args: { data: ScheduleData; include: typeof scheduleInclude }) {
  return client.paymentSchedule.create(args as Prisma.PaymentScheduleCreateArgs);
}

export function listPaymentSchedules<T extends ScheduleReadArgs>(client: Client, args: T): Promise<Prisma.PaymentScheduleGetPayload<T>[]>;
export function listPaymentSchedules(client: Client, args: ScheduleReadArgs) {
  return client.paymentSchedule.findMany(args as Prisma.PaymentScheduleFindManyArgs);
}

/** An agreement as the open-amount rule reads it (D174, D171). */
export interface OpenScheduleCost {
  id: string;
  totalAmount: Prisma.Decimal;
  paidAmount: Prisma.Decimal;
  mahrDeferredAmount?: Prisma.Decimal | null;
}

/**
 * D174 (MODEL R2, L5), D171: the open part of every pending date of these
 * agreements, by date id (`openAmountsOfAgreement`). It reads ALL their
 * pending dates, so a reader holding only some of them (a reminder window,
 * one date) still cuts the excess off the earliest. A date left with 0 asks
 * for nothing.
 */
export async function readOpenScheduleAmounts(
  client: Client,
  costs: readonly OpenScheduleCost[],
): Promise<Map<string, Prisma.Decimal>> {
  const open = new Map<string, Prisma.Decimal>();
  const byId = new Map(costs.map((cost) => [cost.id, cost]));
  if (byId.size === 0) return open;
  const pending = await client.paymentSchedule.findMany({
    where: {
      weddingCostId: { in: [...byId.keys()].sort() },
      status: PaymentScheduleStatus.PENDING,
    },
    select: { id: true, weddingCostId: true, amount: true, dueDate: true, status: true, createdAt: true },
  });
  const byCost = new Map<string, typeof pending>();
  for (const schedule of pending) {
    byCost.set(schedule.weddingCostId, [...(byCost.get(schedule.weddingCostId) ?? []), schedule]);
  }
  for (const [costId, schedules] of byCost) {
    const cost = byId.get(costId);
    if (!cost) continue;
    for (const [id, amount] of openAmountsOfAgreement(
      { totalAmount: cost.totalAmount, paid: cost.paidAmount, mahrDeferredAmount: cost.mahrDeferredAmount },
      schedules,
    )) {
      open.set(id, amount);
    }
  }
  return open;
}

export function findPaymentSchedule<T extends { where: { id: string }; include?: typeof scheduleInclude }>(client: Client, args: T): Promise<Prisma.PaymentScheduleGetPayload<T> | null>;
export function findPaymentSchedule(client: Client, args: { where: { id: string }; include?: typeof scheduleInclude }) {
  return client.paymentSchedule.findUnique(args as Prisma.PaymentScheduleFindUniqueArgs);
}

export function requirePaymentSchedule<T extends { where: { id: string }; include?: typeof scheduleInclude }>(client: Client, args: T): Promise<Prisma.PaymentScheduleGetPayload<T>>;
export function requirePaymentSchedule(client: Client, args: { where: { id: string }; include?: typeof scheduleInclude }) {
  return client.paymentSchedule.findUniqueOrThrow(args as Prisma.PaymentScheduleFindUniqueOrThrowArgs);
}

export function updatePaymentSchedule<T extends { where: { id: string }; data: ScheduleUpdate; include?: typeof scheduleInclude }>(client: Client, args: T): Promise<Prisma.PaymentScheduleGetPayload<T>>;
export function updatePaymentSchedule(client: Client, args: { where: { id: string }; data: ScheduleUpdate; include?: typeof scheduleInclude }) {
  return client.paymentSchedule.update(args as Prisma.PaymentScheduleUpdateArgs);
}

export function updatePaymentSchedules(client: Client, args: { where: ScheduleWhere; data: ScheduleUpdate }) {
  return client.paymentSchedule.updateMany(args);
}

export function deletePaymentSchedule(client: Client, args: { where: { id: string } }) {
  return client.paymentSchedule.delete(args);
}

export async function lockBudgetCategoriesForCost(
  tx: Prisma.TransactionClient,
  orderedIds: string[],
  weddingPlanId: string,
): Promise<string[]> {
  const rows = await tx.$queryRaw<Array<{ id: string }>>(
    Prisma.sql`
      SELECT "id" FROM "BudgetCategory"
      WHERE "id" IN (${Prisma.join(orderedIds)}) AND "weddingPlanId" = ${weddingPlanId}
      ORDER BY "id" ASC FOR SHARE
    `,
  );
  return rows.map((row) => row.id);
}

/**
 * RA-BE-09: the plan's agreements whose title, party or item name holds the
 * search folded as the phone folds it, or that are with one of
 * [providerIds] (the plan's providers whose name matched).
 */
export async function findWeddingCostIdsMatchingSearch(
  tx: Prisma.TransactionClient,
  weddingPlanId: string,
  key: string,
  providerIds: readonly string[],
): Promise<string[]> {
  // RA-BE-181: a LIKE on the folded text, as every search; the plan's own
  // index narrows the rows to its agreements first.
  const pattern = likePatternContaining(key);
  const rows = await tx.$queryRaw<Array<{ id: string }>>(
    Prisma.sql`
      SELECT c."id" FROM "WeddingCost" c
      JOIN "BudgetCategory" b ON b."id" = c."budgetCategoryId"
      WHERE c."weddingPlanId" = ${weddingPlanId}
        AND ("aarast_search_fold"(concat_ws(chr(1), c."title", c."partyName", b."name")) LIKE ${pattern}
          OR c."providerId" = ANY(${[...providerIds]}::text[]))
    `,
  );
  return rows.map((row) => row.id);
}

/** Each item's kind (WEDDING or MAHR), read under the caller's lock. */
export async function readBudgetCategoryKinds(
  tx: Prisma.TransactionClient,
  ids: readonly string[],
): Promise<Map<string, string>> {
  const rows = await tx.budgetCategory.findMany({
    where: { id: { in: [...ids] } },
    select: { id: true, kind: true },
  });
  return new Map(rows.map((row) => [row.id, row.kind]));
}

export async function lockWeddingCost(tx: Prisma.TransactionClient, id: string) {
  const rows = await tx.$queryRaw<Array<{ id: string }>>(
    Prisma.sql`SELECT "id" FROM "WeddingCost" WHERE "id" = ${id} FOR UPDATE`,
  );
  if (rows.length === 0) throw new NotFoundException('Wedding cost not found');
  return tx.weddingCost.findUniqueOrThrow({ where: { id } });
}

export async function lockCostPayment(tx: Prisma.TransactionClient, id: string) {
  const rows = await tx.$queryRaw<Array<{ id: string }>>(
    Prisma.sql`SELECT "id" FROM "CostPayment" WHERE "id" = ${id} FOR UPDATE`,
  );
  if (rows.length === 0) throw new NotFoundException('Cost payment not found');
}

export async function lockPaymentSchedule(tx: Prisma.TransactionClient, id: string) {
  const rows = await tx.$queryRaw<Array<{ id: string }>>(
    Prisma.sql`SELECT "id" FROM "PaymentSchedule" WHERE "id" = ${id} FOR UPDATE`,
  );
  if (rows.length === 0) throw new NotFoundException('Payment schedule not found');
}

/** D174-6: the owner's answer to «نفس المال أم مال آخر؟», as it is kept on a payment. */
export interface SameMoneyAnswer {
  paymentId: string;
  answer: 'SAME' | 'OTHER';
  /** SAME: the received money it was. */
  viaOwnerSourceId: string | null;
  /** When the answer was given; the question is not asked again. */
  duplicateCheckedAt: Date;
}

/**
 * D174-6 (MODEL R8, Q11 in D184): keeps the owner's answer on one payment of
 * his plan, after the finance rule (`sameMoneyAnswerViolation`): SAME names
 * the received family support or gift it was, OTHER names none. The same
 * answer again changes nothing (its first day stays); another answer
 * replaces it. The caller has locked the payment and checked that the reader
 * is the plan's owner (funding is his private picture).
 */
export async function recordSameMoneyAnswer(
  tx: Prisma.TransactionClient,
  input: {
    paymentId: string;
    weddingPlanId: string;
    persona: string | null;
    answer: 'SAME' | 'OTHER';
    sourceId: string | null | undefined;
    answeredAt: Date;
  },
): Promise<SameMoneyAnswer> {
  const payment = await tx.costPayment.findUnique({
    where: { id: input.paymentId },
    select: {
      id: true,
      entryType: true,
      viaOwnerSourceId: true,
      duplicateCheckedAt: true,
      reversedBy: { select: { id: true } },
      weddingCost: { select: { weddingPlanId: true, status: true, payer: true } },
    },
  });
  if (!payment || payment.weddingCost.weddingPlanId !== input.weddingPlanId) {
    throw new NotFoundException('Cost payment not found');
  }
  const sourceId = input.answer === 'SAME' ? (input.sourceId ?? null) : null;
  const source = sourceId
    ? await tx.fundingSource.findFirst({
        where: { id: sourceId, weddingPlanId: input.weddingPlanId },
        select: { kind: true, status: true },
      })
    : null;
  raiseFinanceViolation(
    sameMoneyAnswerViolation({
      answer: input.answer,
      payment: {
        entryType: payment.entryType,
        reversed:
          payment.reversedBy !== null ||
          payment.weddingCost.status === WeddingCostStatus.CANCELLED,
        ownerMoney: paidFromOwnerMoney(payment.weddingCost.payer, input.persona),
      },
      source,
      sourceNamed: sourceId !== null,
    }),
  );
  const answered = (viaOwnerSourceId: string | null, duplicateCheckedAt: Date) => ({
    paymentId: payment.id,
    answer: viaOwnerSourceId === null ? ('OTHER' as const) : ('SAME' as const),
    viaOwnerSourceId,
    duplicateCheckedAt,
  });
  if (payment.duplicateCheckedAt !== null && payment.viaOwnerSourceId === sourceId) {
    return answered(payment.viaOwnerSourceId, payment.duplicateCheckedAt);
  }
  const saved = await tx.costPayment.update({
    where: { id: payment.id },
    data: { viaOwnerSourceId: sourceId, duplicateCheckedAt: input.answeredAt },
    select: { viaOwnerSourceId: true, duplicateCheckedAt: true },
  });
  return answered(saved.viaOwnerSourceId, saved.duplicateCheckedAt as Date);
}
