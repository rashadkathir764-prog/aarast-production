import type {
  GuestAttendanceStatus,
  GuestInvitationStatus,
  GuestSide,
  GuestStatus,
  Prisma,
} from '@prisma/client';
import type { OccasionCounts, OccasionVersion } from '../domain/guest-invitations';

export type { OccasionCounts, OccasionVersion };

export const GUESTS_PORT = Symbol('GUESTS_PORT');

export interface ImportedGuestInput {
  name: string;
  normalizedName: string;
  phone: string | null;
  normalizedPhone: string | null;
  side: GuestSide;
  status: GuestStatus;
  invitationStatus: GuestInvitationStatus;
  attendanceStatus: GuestAttendanceStatus;
  seatsCount: number;
  companionsCount: number;
  notes: string | null;
}

// Guests owns `Guest` and `GuestGroup`. Planning's local plan import
// creates the imported guests through this port inside its transaction
// (duplicates skipped, as before) and reports their count.
export interface PlanGuestCounters {
  total: number;
  confirmed: number;
  pending: number;
  /**
   * D116: of `pending`, the guests an invitation reached (a send said
   * sent). The rest are «بلا دعوة»; the home said «لم يردّوا» of them too.
   */
  awaitingReply: number;
  declined: number;
  incomplete: number;
}

/**
 * A guest as every plan member reads it (D52): the name and the reply.
 * Never the phone, the notes or the invitation link; those stay with the
 * members who manage guests.
 */
export interface ReadableGuest {
  id: string;
  name: string;
  attendanceStatus: GuestAttendanceStatus;
}

export interface GuestsPort {
  /** D52: every guest of the plan by name and reply, in name order. */
  listReadableGuests(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<ReadableGuest[]>;
  /**
   * D116, NEW-969: the plan's guests where they stand with [wedding] (its
   * row and version), counted as the guests tab counts that occasion: who
   * confirmed, declined, waits, holds an older day, or was never told. Only
   * counts: no guest, phone or send reaches the caller.
   */
  countWeddingGuests(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    wedding: OccasionVersion,
  ): Promise<OccasionCounts>;
  /** RA-BE-176: the plan's guests among these ids, by name (the history names them live). */
  listGuestNames(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    guestIds: readonly string[],
  ): Promise<Array<{ id: string; name: string }>>;
  /** The plan dashboard's guest counters; `guestIds` narrows to a contributor's guests. */
  getPlanGuestCounters(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    guestIds?: readonly string[] | null,
  ): Promise<PlanGuestCounters>;
  createImportedGuestsInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    guests: readonly ImportedGuestInput[],
  ): Promise<void>;
  countPlanGuests(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<number>;
  /** Account and plan erasure: the plans' invitation cards, whose pictures go with them. */
  listPlanInvitationCardIds(
    client: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<string[]>;
  /** Account erasure: deletes the plans' guests, then their guest groups. */
  deletePlanGuestsInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<void>;
}
