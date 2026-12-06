import { Injectable } from '@nestjs/common';
import {
  GuestAttendanceStatus,
  GuestInvitationSendStatus,
  type Prisma,
} from '@prisma/client';
import type {
  GuestsPort,
  ImportedGuestInput,
  PlanGuestCounters,
  ReadableGuest,
} from '../public/guests.port';
import { sendEvents } from './guest-rsvp.repository';
import { countPlanGuests } from './guests.repository';

@Injectable()
export class GuestsPortService implements GuestsPort {
  async listReadableGuests(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<ReadableGuest[]> {
    return client.guest.findMany({
      where: { weddingPlanId },
      select: { id: true, name: true, attendanceStatus: true },
      orderBy: [{ name: 'asc' }, { id: 'asc' }],
    });
  }

  async getPlanGuestCounters(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    guestIds?: readonly string[] | null,
  ): Promise<PlanGuestCounters> {
    const base = {
      weddingPlanId,
      ...(guestIds ? { id: { in: [...guestIds] } } : {}),
    };
    // A guest's reply is `attendanceStatus`, the column the guest list, its
    // summary and the guest's own reply page write and read; the old
    // `status` could say something else (an imported «confirmed» with no
    // reply), and the home counted it.
    const [total, confirmed, pending, declined, incomplete, sent] = await Promise.all([
      client.guest.count({ where: base }),
      client.guest.count({ where: { ...base, attendanceStatus: GuestAttendanceStatus.CONFIRMED } }),
      client.guest.count({ where: { ...base, attendanceStatus: GuestAttendanceStatus.PENDING } }),
      client.guest.count({ where: { ...base, attendanceStatus: GuestAttendanceStatus.DECLINED } }),
      client.guest.count({
        where: { ...base, OR: [{ phone: null }, { phone: '' }, { name: '' }] },
      }),
      // D116: who an invitation reached is the send log, as the guest list
      // reads it (`told`): a send said sent that named an occasion.
      client.guestInvitationSend.findMany({
        where: {
          status: GuestInvitationSendStatus.SENT,
          guest: { ...base, attendanceStatus: GuestAttendanceStatus.PENDING },
        },
        select: { guestId: true, events: true },
      }),
    ]);
    const told = new Set(
      sent.filter((row) => sendEvents(row).length > 0).map((row) => row.guestId),
    );
    return { total, confirmed, pending, awaitingReply: told.size, declined, incomplete };
  }

  async createImportedGuestsInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    guests: readonly ImportedGuestInput[],
  ): Promise<void> {
    if (guests.length === 0) return;
    await tx.guest.createMany({
      data: guests.map((guest) => ({ weddingPlanId, ...guest })),
      skipDuplicates: true,
    });
  }

  async countPlanGuests(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<number> {
    return countPlanGuests(client, weddingPlanId);
  }

  async listGuestNames(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    guestIds: readonly string[],
  ): Promise<Array<{ id: string; name: string }>> {
    if (guestIds.length === 0) return [];
    return client.guest.findMany({
      where: { weddingPlanId, id: { in: [...guestIds] } },
      select: { id: true, name: true },
    });
  }

  async listPlanInvitationCardIds(
    client: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<string[]> {
    if (weddingPlanIds.length === 0) return [];
    const cards = await client.guestInvitationCard.findMany({
      where: { weddingPlanId: { in: [...weddingPlanIds] } },
      orderBy: { id: 'asc' },
      select: { id: true },
    });
    return cards.map((card) => card.id);
  }

  async deletePlanGuestsInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<void> {
    const inPlans = { weddingPlanId: { in: [...weddingPlanIds] } };
    // D83: a guest's event invites go with the guest (cascade).
    await tx.guest.deleteMany({ where: inPlans });
    await tx.guestGroup.deleteMany({ where: inPlans });
    await tx.guestInvitationCard.deleteMany({ where: inPlans });
  }
}
