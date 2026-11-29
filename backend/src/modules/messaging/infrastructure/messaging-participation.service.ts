import { Inject, Injectable } from '@nestjs/common';
import type { Prisma } from '@prisma/client';
import {
  PROVIDER_READ_PORT,
  type ProviderReadPort,
} from '../../marketplace/public/provider-read.port';
import {
  QUOTE_READ_PORT,
  type QuoteReadPort,
} from '../../marketplace/public/quote-read.port';
import {
  PLAN_READ_PORT,
  type PlanReadPort,
} from '../../planning/public/plan-read.port';
import type { MessagingParticipationPort } from '../public/messaging-participation.port';

type PlanConversation = { id: string; providerId: string };

@Injectable()
export class MessagingParticipationService implements MessagingParticipationPort {
  constructor(
    @Inject(PROVIDER_READ_PORT) private readonly providers: ProviderReadPort,
    @Inject(PLAN_READ_PORT) private readonly plans: PlanReadPort,
    @Inject(QUOTE_READ_PORT) private readonly quotes: QuoteReadPort,
  ) {}

  async setPlanConversationParticipationInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    userId: string,
    active: boolean,
  ): Promise<string[]> {
    const conversations = await this.planConversations(tx, weddingPlanId);
    if (conversations.length === 0) return [];
    const conversationIds = active
      ? conversations.map((conversation) => conversation.id)
      : await this.notOwnedBy(tx, weddingPlanId, userId, conversations);
    if (conversationIds.length === 0) return [];

    if (active) {
      await tx.conversationParticipant.updateMany({
        where: {
          userId,
          conversationId: { in: conversationIds },
        },
        data: { revokedAt: null },
      });
      await tx.conversationParticipant.createMany({
        data: conversationIds.map((conversationId) => ({
          conversationId,
          userId,
        })),
        skipDuplicates: true,
      });
    } else {
      await tx.conversationParticipant.updateMany({
        where: {
          userId,
          conversationId: { in: conversationIds },
          revokedAt: null,
        },
        data: { revokedAt: new Date() },
      });
    }
    return conversationIds;
  }

  async listPartnerOnlyConversationIdsInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    userId: string,
  ): Promise<string[]> {
    const conversations = await this.planConversations(tx, weddingPlanId);
    if (conversations.length === 0) return [];
    const ownRequests = new Set(
      await this.quotes.listRequesterConversationIds(tx, userId, [weddingPlanId]),
    );
    return (await this.notOwnedBy(tx, weddingPlanId, userId, conversations)).filter(
      (conversationId) => !ownRequests.has(conversationId),
    );
  }

  private planConversations(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<PlanConversation[]> {
    return tx.conversation.findMany({
      where: { weddingPlanId },
      select: { id: true, providerId: true },
    });
  }

  /**
   * The conversations other than those of the provider [userId] owns and of
   * the plan [userId] owns: those stay theirs whatever their membership. The
   * provider's account and the plan's owner are marketplace's and planning's
   * rows, read through their ports on this transaction.
   */
  private async notOwnedBy(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    userId: string,
    conversations: readonly PlanConversation[],
  ): Promise<string[]> {
    const providerUserIds = new Map(
      (
        await this.providers.getProviders(
          tx,
          conversations.map((conversation) => conversation.providerId),
        )
      ).map((provider) => [provider.id, provider.userId]),
    );
    const plan = await this.plans.getPlan(tx, weddingPlanId);
    return conversations
      .filter(
        (conversation) =>
          providerUserIds.get(conversation.providerId) !== userId &&
          plan?.ownerUserId !== userId,
      )
      .map((conversation) => conversation.id);
  }
}
