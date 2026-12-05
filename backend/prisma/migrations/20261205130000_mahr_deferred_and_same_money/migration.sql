-- D171, D174-2 (docs/project/money/MODEL.md R6): the deferred part of the
-- groom's mahr and its one optional day. D174-6 (R8, Q11 in D184): the
-- owner's answer to «نفس المال أم مال آخر؟» on a payment. Nullable columns
-- only: every plan before this keeps its numbers.

-- AlterTable
ALTER TABLE "CostPayment" ADD COLUMN     "duplicateCheckedAt" TIMESTAMP(3),
ADD COLUMN     "viaOwnerSourceId" TEXT;

-- AlterTable
ALTER TABLE "WeddingCost" ADD COLUMN     "mahrDeferredAmount" DECIMAL(14,2),
ADD COLUMN     "mahrDeferredDueDate" TIMESTAMP(3);

-- CreateIndex
CREATE INDEX "CostPayment_viaOwnerSourceId_idx" ON "CostPayment"("viaOwnerSourceId");

-- AddForeignKey
ALTER TABLE "CostPayment" ADD CONSTRAINT "CostPayment_viaOwnerSourceId_fkey" FOREIGN KEY ("viaOwnerSourceId") REFERENCES "FundingSource"("id") ON DELETE SET NULL ON UPDATE CASCADE;
