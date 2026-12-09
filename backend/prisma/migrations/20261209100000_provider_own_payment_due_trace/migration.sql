-- D189: a payment that met the booking's next due (or lowered it to what was
-- left) keeps the due before and after it, so deleting the payment as a
-- mistake gives the due back: the amount returned to the rest, and the day
-- he was owed it no longer vanished (review, 2026-12-09).
-- Additive: no row is lost or changed in meaning; a payment recorded before
-- this reads as one that touched no due.

-- AlterTable
ALTER TABLE "ProviderOwnPayment" ADD COLUMN "dueChanged" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN "dueBeforeAmount" DECIMAL(14,2),
ADD COLUMN "dueBeforeDate" DATE,
ADD COLUMN "dueAfterAmount" DECIMAL(14,2),
ADD COLUMN "dueAfterDate" DATE;
