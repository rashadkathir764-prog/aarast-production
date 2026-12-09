-- What a payment reminder asked for before it was cut to the agreement's
-- balance; money owed again raises it back towards this (review, 2026-12-09).
ALTER TABLE "PaymentSchedule" ADD COLUMN "amountBeforeCap" DECIMAL(14,2);
