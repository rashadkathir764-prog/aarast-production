-- D189 fixes (2026-12-08): a receipt is read as it was issued.
-- 1. Each payment carries its own currency, taken from its booking, so a
--    deleted receipt keeps it after the booking's currency changes.
-- 2. Each payment keeps the receipt as issued (JSON), so a resend reads the
--    same header, client, price and remainder. Older payments keep null and
--    are read from the booking as before.
-- Additive: no row is lost or changed in meaning.

-- AlterTable
ALTER TABLE "ProviderOwnPayment" ADD COLUMN "currency" TEXT NOT NULL DEFAULT 'YER';
ALTER TABLE "ProviderOwnPayment" ADD COLUMN "receipt" JSONB;

-- Backfill: each payment in its booking's currency.
UPDATE "ProviderOwnPayment" AS payment
SET "currency" = booking."currency"
FROM "ProviderOwnBooking" AS booking
WHERE payment."bookingId" = booking."id";

-- The code names the currency on every new payment.
ALTER TABLE "ProviderOwnPayment" ALTER COLUMN "currency" DROP DEFAULT;
