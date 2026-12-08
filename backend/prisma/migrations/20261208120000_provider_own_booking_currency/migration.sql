-- D195 (3): a provider's own booking carries the currency he picked when he
-- recorded it (YER, SAR or USD); its payments are in that currency. Additive:
-- every existing row is in Yemeni rials.

-- AlterTable
ALTER TABLE "ProviderOwnBooking" ADD COLUMN "currency" TEXT NOT NULL DEFAULT 'YER';
