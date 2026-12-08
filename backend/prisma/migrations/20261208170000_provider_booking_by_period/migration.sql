-- D189 (owner, 2026-12-08): a provider chooses to work in two periods of the
-- day, morning and evening. Each period holds his daily number of seats, so
-- a morning booking and an evening one share a day. Off by default: every
-- provider keeps the whole day as one, as before.
-- Additive: no row is lost or changed in meaning.

-- AlterTable
ALTER TABLE "Provider" ADD COLUMN "bookingByPeriod" BOOLEAN NOT NULL DEFAULT false;
