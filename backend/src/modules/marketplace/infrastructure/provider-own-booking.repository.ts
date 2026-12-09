import { Prisma, ProviderOwnBookingOccasion, ProviderOwnBookingPeriod } from '@prisma/client';

// D189: the provider's own calendar rows: a booking he took outside Aarast,
// its payments with their receipt numbers, and what heads his receipts.
// Every read and write takes the caller's transaction; the writes run under
// his provider row lock, which is what keeps the receipt numbers and the
// day's seats (B-20) one reading.

type Tx = Prisma.TransactionClient;

// Every payment, a deleted one too: the response keeps the live ones as its
// payments and a deleted one's receipt readable apart.
const allPayments = {
  orderBy: [{ receiptNo: 'asc' as const }],
};

export function findOwnBooking(tx: Tx, providerId: string, id: string) {
  return tx.providerOwnBooking.findFirst({
    where: { id, providerId },
    include: { payments: allPayments },
  });
}

export type OwnBookingRow = NonNullable<Awaited<ReturnType<typeof findOwnBooking>>>;

/**
 * His bookings whose day falls in [from, until] (no upper bound without one);
 * cancelled ones too when [withCancelled], for the money they kept.
 */
export function listOwnBookings(
  tx: Tx,
  providerId: string,
  from: Date,
  until: Date | null,
  withCancelled = false,
) {
  return tx.providerOwnBooking.findMany({
    where: {
      providerId,
      ...(withCancelled ? {} : { cancelledAt: null }),
      eventDate: until ? { gte: from, lte: until } : { gte: from },
    },
    include: { payments: allPayments },
    orderBy: [{ eventDate: 'asc' }, { createdAt: 'asc' }],
  });
}

/** The columns an own booking's write may set, named exactly. */
export interface OwnBookingData {
  eventDate?: Date;
  period?: ProviderOwnBookingPeriod | null;
  startTime?: string | null;
  occasion?: ProviderOwnBookingOccasion;
  clientName?: string;
  clientPhone?: string | null;
  price?: string | null;
  currency?: string;
  nextDueAmount?: string | null;
  nextDueDate?: Date | null;
  note?: string | null;
  cancelledAt?: Date;
}

export function createOwnBooking(
  tx: Tx,
  providerId: string,
  data: OwnBookingData & { eventDate: Date; clientName: string },
) {
  return tx.providerOwnBooking.create({
    data: { ...data, providerId },
    include: { payments: allPayments },
  });
}

/** Writes a booking of his that is not cancelled (compare-and-set). */
export function updateOwnBooking(tx: Tx, providerId: string, id: string, data: OwnBookingData) {
  return tx.providerOwnBooking.updateMany({
    where: { id, providerId, cancelledAt: null },
    data,
  });
}

/** The live payments' total on one of his bookings. */
export async function sumOwnPayments(tx: Tx, bookingId: string): Promise<Prisma.Decimal> {
  const total = await tx.providerOwnPayment.aggregate({
    where: { bookingId, deletedAt: null },
    _sum: { amount: true },
  });
  return total._sum.amount ?? new Prisma.Decimal(0);
}

/** The highest receipt number he ever issued, a deleted payment's included; null with none. */
export async function findLastReceiptNo(tx: Tx, providerId: string): Promise<number | null> {
  const last = await tx.providerOwnPayment.aggregate({
    where: { providerId },
    _max: { receiptNo: true },
  });
  return last._max.receiptNo ?? null;
}

export function createOwnPayment(
  tx: Tx,
  data: {
    bookingId: string;
    providerId: string;
    amount: string;
    paidOn: Date;
    receiptNo: number;
    currency: string;
    receipt: Prisma.InputJsonValue;
    dueChanged?: boolean;
    dueBeforeAmount?: string | null;
    dueBeforeDate?: Date | null;
    dueAfterAmount?: string | null;
    dueAfterDate?: Date | null;
  },
) {
  return tx.providerOwnPayment.create({ data });
}

/** Marks a payment a wrong entry: its row and its receipt number stay. */
export function deleteOwnPayment(tx: Tx, providerId: string, bookingId: string, id: string, at: Date) {
  return tx.providerOwnPayment.updateMany({
    where: { id, providerId, bookingId, deletedAt: null },
    data: { deletedAt: at },
  });
}

export function findReceiptProfile(tx: Tx, providerId: string) {
  return tx.providerReceiptProfile.findUnique({ where: { providerId } });
}

/** The receipt header's columns, named exactly. */
export interface ReceiptProfileData {
  businessName?: string | null;
  phone?: string | null;
  address?: string | null;
  registration?: string | null;
  footer?: string | null;
  firstReceiptNo?: number;
}

export function upsertReceiptProfile(tx: Tx, providerId: string, data: ReceiptProfileData) {
  return tx.providerReceiptProfile.upsert({
    where: { providerId },
    create: { ...data, providerId },
    update: data,
  });
}
