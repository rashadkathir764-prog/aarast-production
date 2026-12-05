import { ConflictException } from '@nestjs/common';
import {
  BudgetCategoryKind,
  CostPayer,
  FundingSourceKind,
  FundingSourceStatus,
  Prisma,
  WeddingCostStatus,
} from '@prisma/client';
import { normalizeBudgetCategoryName } from '../domain/cost-category-matching';
import {
  type MahrAgreement,
  type MahrSide,
  mahrAgreementViolation,
  mahrRemaining,
  mahrSideOf,
} from '../domain/mahr-policy';
import { deriveCostStatus } from '../domain/wedding-cost-aggregate';
import { raiseFinanceViolation } from '../internal/finance-violation.http';
import { MONEY_RULE_COPY } from '../../../shared-kernel/copy/money-rules.ar';

/** The groom's mahr item and agreement, as c02 draws them. */
export const GROOM_MAHR_ITEM_NAME = MONEY_RULE_COPY.groomMahrItemName;
const GROOM_MAHR_PARTY = 'أهل العروسة';
/** The bride's mahr sources, as c05 draws them. */
const BRIDE_MAHR_RECEIVED = MONEY_RULE_COPY.brideMahrReceived;
const BRIDE_MAHR_REST = MONEY_RULE_COPY.brideMahrRest;

/** A plan without a wedding persona (a helper's plan) has no mahr side. */
export function mahrNotForPlan(): ConflictException {
  return new ConflictException({
    code: 'MAHR_NOT_FOR_PLAN',
    message: MONEY_RULE_COPY.mahrNotForPlan,
  });
}

// D55: a refusal has no reader to address, so its words are the same for
// the groom and the bride: a statement, never a command in one gender.
function mahrAlreadyRecorded(): ConflictException {
  return new ConflictException({
    code: 'MAHR_ALREADY_RECORDED',
    message: MONEY_RULE_COPY.mahrAlreadyRecorded,
  });
}

/**
 * Records a06's mahr in the plan's money, once, in the caller's transaction.
 *
 * The groom (PAYS): a MAHR item outside the budget with one agreement with
 * the bride's family, its handed-over part as a payment and the rest as a
 * payment schedule on its day. The mahr is recorded while the MAHR item holds
 * a live agreement (D59): once that agreement is deleted the empty item is
 * reused. An item the plan already named «المهر» becomes the MAHR item with
 * the agreements in it (its allocation is dropped: the mahr is outside the
 * budget). The bride (RECEIVES): MAHR funding sources, the received part
 * RECEIVED and the rest PLEDGED with its expected day; deleting them all
 * lets it be recorded again.
 */
/**
 * What recording did. `KEPT_ITEM_AGREEMENTS`: the plan already had an item
 * named «المهر» with agreements, which became the mahr as they are; the
 * amounts just typed were not recorded (RA-BE-18: adding them counted the
 * mahr twice). An import takes that as done; the mahr form says so to the
 * person who typed them (D112, Q-27).
 */
export type MahrRecording = 'RECORDED' | 'KEPT_ITEM_AGREEMENTS';

export async function recordMahrInTransaction(
  tx: Prisma.TransactionClient,
  weddingPlanId: string,
  side: MahrSide,
  agreement: MahrAgreement,
  recordedAt: Date,
): Promise<MahrRecording> {
  const rest = mahrRemaining(agreement);
  const deferred = agreement.deferred ?? null;
  if (side === 'RECEIVES') {
    const existing = await tx.fundingSource.count({
      where: { weddingPlanId, kind: FundingSourceKind.MAHR },
    });
    if (existing > 0) throw mahrAlreadyRecorded();
    // MODEL R6: the bride's deferred mahr is money still to come to her, a
    // promise of its own on its day.
    if (deferred) {
      await tx.fundingSource.create({
        data: {
          weddingPlanId,
          kind: FundingSourceKind.MAHR,
          sourceName: MONEY_RULE_COPY.mahrDeferredSourceName,
          amount: deferred.amount,
          status: FundingSourceStatus.PLEDGED,
          expectedAt: deferred.dueAt,
        },
      });
    }
    if (agreement.settled.gt(0)) {
      await tx.fundingSource.create({
        data: {
          weddingPlanId,
          kind: FundingSourceKind.MAHR,
          sourceName: BRIDE_MAHR_RECEIVED,
          amount: agreement.settled,
          status: FundingSourceStatus.RECEIVED,
          receivedAt: recordedAt,
        },
      });
    }
    if (rest.amount.gt(0)) {
      await tx.fundingSource.create({
        data: {
          weddingPlanId,
          kind: FundingSourceKind.MAHR,
          sourceName: agreement.settled.gt(0)
            ? BRIDE_MAHR_REST
            : BRIDE_MAHR_RECEIVED,
          amount: rest.amount,
          status: FundingSourceStatus.PLEDGED,
          expectedAt: rest.dueAt,
        },
      });
    }
    return 'RECORDED';
  }

  // Recorded means a live agreement in the MAHR item: an item whose
  // agreement was deleted is reused, so the mahr can be recorded again.
  const liveAgreements = {
    _count: {
      select: {
        weddingCosts: { where: { status: { not: WeddingCostStatus.CANCELLED } } },
      },
    },
  } as const;
  const mahrItem = await tx.budgetCategory.findFirst({
    where: { weddingPlanId, kind: BudgetCategoryKind.MAHR },
    select: { id: true, ...liveAgreements },
  });
  if (mahrItem && mahrItem._count.weddingCosts > 0) throw mahrAlreadyRecorded();
  const normalizedName = normalizeBudgetCategoryName(GROOM_MAHR_ITEM_NAME);
  const named = mahrItem
    ? null
    : await tx.budgetCategory.findUnique({
        where: { weddingPlanId_normalizedName: { weddingPlanId, normalizedName } },
        select: { id: true, ...liveAgreements },
      });
  // An item the plan already named «المهر» becomes the MAHR item with the
  // agreements already in it: they were the mahr, outside the wedding
  // budget (C1), so its allocation is dropped too.
  const category = mahrItem
    ? mahrItem
    : named
    ? await tx.budgetCategory.update({
        where: { id: named.id },
        data: { kind: BudgetCategoryKind.MAHR, allocatedAmount: null },
        select: { id: true },
      })
    : await tx.budgetCategory.create({
        data: {
          weddingPlanId,
          name: GROOM_MAHR_ITEM_NAME,
          normalizedName,
          kind: BudgetCategoryKind.MAHR,
        },
        select: { id: true },
      });
  // RA-BE-18: those agreements were the mahr, so it is recorded now. Adding
  // the one just typed as well counted it twice (3,000,000 read 6,000,000);
  // changing its amount is the money's (MAHR_ALREADY_RECORDED's words).
  if (named && named._count.weddingCosts > 0) return 'KEPT_ITEM_AGREEMENTS';
  await tx.weddingCost.create({
    data: {
      weddingPlanId,
      budgetCategoryId: category.id,
      title: GROOM_MAHR_ITEM_NAME,
      partyName: GROOM_MAHR_PARTY,
      totalAmount: agreement.total,
      paidAmount: agreement.settled,
      status: deriveCostStatus(agreement.total, agreement.settled),
      payer: CostPayer.GROOM,
      // D171, D174-2: the deferred part and its one day, apart from the
      // advance's dates.
      ...(deferred
        ? { mahrDeferredAmount: deferred.amount, mahrDeferredDueDate: deferred.dueAt }
        : {}),
      ...(agreement.settled.gt(0)
        ? { payments: { create: [{ amount: agreement.settled, paidAt: recordedAt }] } }
        : {}),
      ...(rest.amount.gt(0) && rest.dueAt
        ? { paymentSchedules: { create: [{ amount: rest.amount, dueDate: rest.dueAt }] } }
        : {}),
    },
  });
  return 'RECORDED';
}

/**
 * a06 for a plan: its side follows the plan's persona (C1), the amounts
 * follow the mahr policy, then it is recorded once.
 */
export async function recordPlanMahrInTransaction(
  tx: Prisma.TransactionClient,
  weddingPlanId: string,
  persona: string | null,
  agreement: MahrAgreement,
  recordedAt: Date,
): Promise<MahrRecording> {
  const side = mahrSideOf(persona);
  if (!side) throw mahrNotForPlan();
  raiseFinanceViolation(mahrAgreementViolation(agreement));
  return recordMahrInTransaction(tx, weddingPlanId, side, agreement, recordedAt);
}

/**
 * D112 (Q-27): said to whoever typed a mahr the plan did not record because
 * its «المهر» item already holds agreements. D55: a statement, in no gender.
 */
export function mahrKeptItemAgreements(): ConflictException {
  return new ConflictException({
    code: 'MAHR_ITEM_HAS_AGREEMENTS',
    message: MONEY_RULE_COPY.mahrKeptItemAgreements,
  });
}
