import { Prisma, WeddingCostStatus } from '@prisma/client';

/** Finance's own rows for one money-summary snapshot on the caller's transaction. */
export function loadMoneySummaryRows(
  tx: Prisma.TransactionClient,
  weddingPlanId: string,
  contributionScope: {
    costIds: readonly string[];
    categoryIds: readonly string[];
  } | null,
) {
  return Promise.all([
    tx.budgetCategory.findMany({
      where: {
        weddingPlanId,
        ...(contributionScope
          ? { id: { in: [...contributionScope.categoryIds] } }
          : {}),
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
    }),
    tx.weddingCost.findMany({
      where: {
        weddingPlanId,
        ...(contributionScope
          ? { id: { in: [...contributionScope.costIds] } }
          : {}),
        status: { not: WeddingCostStatus.CANCELLED },
      },
      select: {
        id: true,
        budgetCategoryId: true,
        totalAmount: true,
        title: true,
        partyName: true,
        payer: true,
        payerName: true,
        entryKind: true,
        estimateCover: true,
        estimatePart: true,
        bookingFellThroughAt: true,
        // D171 (MODEL R6): the mahr's deferred part and its day.
        mahrDeferredAmount: true,
        mahrDeferredDueDate: true,
      },
    }),
    tx.costPayment.findMany({
      where: {
        weddingCost: {
          weddingPlanId,
          ...(contributionScope
            ? { id: { in: [...contributionScope.costIds] } }
            : {}),
          status: { not: WeddingCostStatus.CANCELLED },
        },
      },
      select: {
        id: true,
        weddingCostId: true,
        amount: true,
        entryType: true,
        // D106: a partial payment of a date, and whether it was reversed.
        lowersScheduleId: true,
        reversalOfId: true,
        // D174-6 (MODEL R8): its day, and the owner's «نفس المال؟».
        paidAt: true,
        viaOwnerSourceId: true,
        duplicateCheckedAt: true,
      },
    }),
    tx.paymentSchedule.findMany({
      where: {
        weddingCost: {
          weddingPlanId,
          ...(contributionScope
            ? { id: { in: [...contributionScope.costIds] } }
            : {}),
          status: { not: WeddingCostStatus.CANCELLED },
        },
      },
      include: {
        weddingCost: { select: { budgetCategoryId: true } },
      },
      orderBy: [{ dueDate: 'asc' }, { createdAt: 'asc' }],
    }),
    // MODEL R1: a cancelled agreement counts only in what was paid on it and
    // never reversed («منها على اتفاق ملغى»).
    tx.weddingCost.findMany({
      where: {
        weddingPlanId,
        ...(contributionScope
          ? { id: { in: [...contributionScope.costIds] } }
          : {}),
        status: WeddingCostStatus.CANCELLED,
      },
      select: {
        id: true,
        budgetCategoryId: true,
        title: true,
        totalAmount: true,
        payer: true,
        payerName: true,
        payments: { select: { amount: true, entryType: true } },
      },
    }),
  ]);
}
