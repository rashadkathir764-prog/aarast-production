import { Injectable } from '@nestjs/common';
import { Prisma, type WeddingPlan, WeddingPlanStatus } from '@prisma/client';
import type {
  LockedWeddingPlanRow,
  PlanReadPort,
  ReadablePlanEvent,
} from '../public/plan-read.port';
import { guestMapLink } from '../domain/plan-event-rules';
import { ensureWeddingEventRow } from './plan-events.repository';

@Injectable()
export class PlanReadService implements PlanReadPort {
  async lockPlanRowForShareInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<LockedWeddingPlanRow[]> {
    return tx.$queryRaw<LockedWeddingPlanRow[]>(
      Prisma.sql`
        SELECT "id"
        FROM "WeddingPlan"
        WHERE "id" = ${weddingPlanId}
        FOR SHARE
      `,
    );
  }

  async lockPlanRowForUpdateInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<LockedWeddingPlanRow[]> {
    return tx.$queryRaw<LockedWeddingPlanRow[]>(
      Prisma.sql`
        SELECT "id"
        FROM "WeddingPlan"
        WHERE "id" = ${weddingPlanId}
        FOR UPDATE
      `,
    );
  }

  async getPlan(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<WeddingPlan | null> {
    return client.weddingPlan.findUnique({ where: { id: weddingPlanId } });
  }

  async getPlans(
    client: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<WeddingPlan[]> {
    if (weddingPlanIds.length === 0) return [];
    return client.weddingPlan.findMany({
      where: { id: { in: [...weddingPlanIds] } },
    });
  }

  async findOwnedPlan(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    ownerUserId: string,
  ): Promise<WeddingPlan | null> {
    return client.weddingPlan.findFirst({
      where: { id: weddingPlanId, ownerUserId },
    });
  }

  async listOwnedPlans(
    client: Prisma.TransactionClient,
    ownerUserId: string,
  ): Promise<WeddingPlan[]> {
    return client.weddingPlan.findMany({ where: { ownerUserId } });
  }

  async listPlansInStatus(
    client: Prisma.TransactionClient,
    status: WeddingPlanStatus | readonly WeddingPlanStatus[],
  ): Promise<WeddingPlan[]> {
    return client.weddingPlan.findMany({
      where: { status: Array.isArray(status) ? { in: [...status] } : (status as WeddingPlanStatus) },
    });
  }

  async lockPlanRowsForShareInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<LockedWeddingPlanRow[]> {
    const sortedIds = [...new Set(weddingPlanIds)].sort();
    if (sortedIds.length === 0) return [];
    return tx.$queryRaw<LockedWeddingPlanRow[]>(
      Prisma.sql`
        SELECT "id"
        FROM "WeddingPlan"
        WHERE "id" = ANY(${sortedIds}::text[])
        ORDER BY "id" ASC
        FOR SHARE
      `,
    );
  }

  async listOwnedPlanIds(
    client: Prisma.TransactionClient,
    ownerUserId: string,
  ): Promise<string[]> {
    const plans = await client.weddingPlan.findMany({
      where: { ownerUserId },
      select: { id: true },
    });
    return plans.map((plan) => plan.id);
  }

  async countPlans(
    client: Prisma.TransactionClient,
    createdAt?: { gte?: Date; lte?: Date },
  ): Promise<number> {
    return createdAt
      ? client.weddingPlan.count({ where: { createdAt } })
      : client.weddingPlan.count();
  }

  async listPlanEvents(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<ReadablePlanEvent[]> {
    const rows = await client.planEvent.findMany({
      where: { weddingPlanId },
      select: {
        id: true,
        weddingPlanId: true,
        type: true,
        title: true,
        date: true,
        timeSlot: true,
        exactTime: true,
        placeLabel: true,
        mapUrl: true,
        address: true,
        latitude: true,
        longitude: true,
        version: true,
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
    });
    // D181: the guests' map link is the place picked on the map when there
    // is one: the text, the page and the send all read it from here.
    return rows.map(({ latitude, longitude, ...row }) => ({
      ...row,
      mapUrl: guestMapLink({ latitude, longitude, mapUrl: row.mapUrl }),
    }));
  }

  async setWeddingEventPlace(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    place: { mapUrl?: string | null; address?: string | null },
  ): Promise<void> {
    if (place.mapUrl === undefined && place.address === undefined) return;
    await ensureWeddingEventRow(tx, weddingPlanId);
    const wedding = await tx.planEvent.findFirst({
      where: { weddingPlanId, type: 'WEDDING' },
      select: { id: true, mapUrl: true, address: true },
    });
    if (!wedding) return;
    // D116, D200: a new map link or written address is a change guests
    // who said they were coming confirm again.
    const mapChanged =
      place.mapUrl !== undefined && (place.mapUrl ?? null) !== (wedding.mapUrl ?? null);
    const addressChanged =
      place.address !== undefined &&
      (place.address?.trim() || null) !== (wedding.address?.trim() || null);
    await tx.planEvent.update({
      where: { id: wedding.id },
      data: {
        ...(place.mapUrl !== undefined ? { mapUrl: place.mapUrl } : {}),
        ...(place.address !== undefined ? { address: place.address } : {}),
        ...(mapChanged || addressChanged ? { version: { increment: 1 } } : {}),
      },
    });
  }
}
