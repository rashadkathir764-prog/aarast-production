-- D189 (phase 1): the provider's own calendar. A booking he took outside
-- Aarast, its payments with a receipt number sequential per provider (a
-- deleted payment keeps its number, marked), and what heads his receipts.
-- Additive: no existing row changes.

-- CreateEnum
CREATE TYPE "ProviderOwnBookingPeriod" AS ENUM ('MORNING', 'AFTERNOON', 'EVENING');

-- CreateEnum
CREATE TYPE "ProviderOwnBookingOccasion" AS ENUM ('WEDDING', 'MILKA', 'ENGAGEMENT', 'OTHER');

-- CreateTable
CREATE TABLE "ProviderOwnBooking" (
    "id" TEXT NOT NULL,
    "providerId" TEXT NOT NULL,
    "eventDate" DATE NOT NULL,
    "period" "ProviderOwnBookingPeriod",
    "startTime" TEXT,
    "occasion" "ProviderOwnBookingOccasion" NOT NULL DEFAULT 'WEDDING',
    "clientName" TEXT NOT NULL,
    "clientPhone" TEXT,
    "price" DECIMAL(14,2),
    "nextDueAmount" DECIMAL(14,2),
    "nextDueDate" DATE,
    "note" TEXT,
    "cancelledAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ProviderOwnBooking_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ProviderOwnPayment" (
    "id" TEXT NOT NULL,
    "bookingId" TEXT NOT NULL,
    "providerId" TEXT NOT NULL,
    "amount" DECIMAL(14,2) NOT NULL,
    "paidOn" DATE NOT NULL,
    "receiptNo" INTEGER NOT NULL,
    "deletedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ProviderOwnPayment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ProviderReceiptProfile" (
    "providerId" TEXT NOT NULL,
    "businessName" TEXT,
    "phone" TEXT,
    "address" TEXT,
    "registration" TEXT,
    "footer" TEXT,
    "firstReceiptNo" INTEGER NOT NULL DEFAULT 1,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ProviderReceiptProfile_pkey" PRIMARY KEY ("providerId")
);

-- CreateIndex
CREATE INDEX "ProviderOwnBooking_providerId_eventDate_idx" ON "ProviderOwnBooking"("providerId", "eventDate");

-- CreateIndex
CREATE INDEX "ProviderOwnPayment_bookingId_idx" ON "ProviderOwnPayment"("bookingId");

-- CreateIndex
CREATE UNIQUE INDEX "ProviderOwnPayment_providerId_receiptNo_key" ON "ProviderOwnPayment"("providerId", "receiptNo");

-- AddForeignKey
ALTER TABLE "ProviderOwnBooking" ADD CONSTRAINT "ProviderOwnBooking_providerId_fkey" FOREIGN KEY ("providerId") REFERENCES "Provider"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ProviderOwnPayment" ADD CONSTRAINT "ProviderOwnPayment_bookingId_fkey" FOREIGN KEY ("bookingId") REFERENCES "ProviderOwnBooking"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ProviderOwnPayment" ADD CONSTRAINT "ProviderOwnPayment_providerId_fkey" FOREIGN KEY ("providerId") REFERENCES "Provider"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ProviderReceiptProfile" ADD CONSTRAINT "ProviderReceiptProfile_providerId_fkey" FOREIGN KEY ("providerId") REFERENCES "Provider"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- The amounts a person writes are positive, the numbering starts from 1.
ALTER TABLE "ProviderOwnBooking"
  ADD CONSTRAINT "ProviderOwnBooking_amounts_positive"
  CHECK (("price" IS NULL OR "price" > 0) AND ("nextDueAmount" IS NULL OR "nextDueAmount" > 0));

ALTER TABLE "ProviderOwnPayment"
  ADD CONSTRAINT "ProviderOwnPayment_amount_positive" CHECK ("amount" > 0),
  ADD CONSTRAINT "ProviderOwnPayment_receiptNo_positive" CHECK ("receiptNo" >= 1);

ALTER TABLE "ProviderReceiptProfile"
  ADD CONSTRAINT "ProviderReceiptProfile_firstReceiptNo_range"
  CHECK ("firstReceiptNo" BETWEEN 1 AND 999999);
