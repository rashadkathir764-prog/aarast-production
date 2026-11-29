import { Injectable } from '@nestjs/common';
import { ContributionScopeStatus, Prisma } from '@prisma/client';
import type { CollaborationErasurePort } from '../public/collaboration-erasure.port';

@Injectable()
export class CollaborationErasureService implements CollaborationErasurePort {
  async markPlansDeletedInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
    at: Date,
  ): Promise<void> {
    if (weddingPlanIds.length === 0) return;
    // SEC-02 (D63): the plan's history goes with the plan. Its events hold
    // the titles and amounts members recorded; the database's eraser
    // removes them only for a plan whose erasure is due
    // (20261129130000_contribution_history_erasure), while the scope still
    // names the plan. The scope and the tenures stay, with no content.
    await tx.$queryRaw<Array<{ removed: number }>>(
      Prisma.sql`
        SELECT "aarast_erase_contribution_scope"("id") AS "removed"
        FROM "ContributorHistoryScope"
        WHERE "weddingPlanId" IN (${Prisma.join([...weddingPlanIds])})
        ORDER BY "id" ASC
      `,
    );
    await tx.contributorTenure.updateMany({
      where: {
        endedAt: null,
        historyScope: { weddingPlanId: { in: [...weddingPlanIds] } },
      },
      data: {
        endedAt: at,
        endReason: 'PLAN_DELETED',
        sharedMemberId: null,
      },
    });
    await tx.contributorHistoryScope.updateMany({
      where: { weddingPlanId: { in: [...weddingPlanIds] } },
      data: {
        status: ContributionScopeStatus.DELETED,
        deletedAt: at,
      },
    });
  }

  async closeActorTenuresInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
    at: Date,
  ): Promise<void> {
    await tx.contributorTenure.updateMany({
      where: { actorUserId: userId, endedAt: null },
      data: {
        endedAt: at,
        endReason: 'ACCOUNT_DELETED',
        sharedMemberId: null,
      },
    });
  }

  async deletePlanMembersAndInvitesInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<void> {
    const inPlans = { weddingPlanId: { in: [...weddingPlanIds] } };
    await tx.sharedMember.deleteMany({ where: inPlans });
    await tx.planInvite.deleteMany({ where: inPlans });
  }

  async detachUserInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
  ): Promise<void> {
    await tx.contributorTenure.updateMany({
      where: { actorUserId: userId },
      data: { actorUserId: null },
    });
    await tx.sharedMember.deleteMany({ where: { userId } });
    await tx.planInvite.deleteMany({ where: { inviterUserId: userId } });
    await tx.planInvite.updateMany({
      where: { inviteeUserId: userId },
      data: { inviteeUserId: null },
    });
  }
}
