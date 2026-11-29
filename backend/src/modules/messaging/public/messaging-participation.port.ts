import type { Prisma } from '@prisma/client';

export const MESSAGING_PARTICIPATION_PORT = Symbol('MESSAGING_PARTICIPATION_PORT');

// Messaging owns conversations and their participants. When a plan member
// gains or loses provider access, collaboration grants or revokes that
// member's participation in the plan's provider conversations through this
// port, inside its own transaction; the conversations of the provider the
// member owns and of the plan the member owns are never touched.
export interface MessagingParticipationPort {
  /** Returns the ids of the conversations whose participation changed. */
  setPlanConversationParticipationInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    userId: string,
    active: boolean,
  ): Promise<string[]>;
  /**
   * SEC-05 (RA-BE-139): a partner reads every conversation of the plan, any
   * other member who manages providers only those of their own requests.
   * These are the plan's conversations a member reads only as a partner:
   * the ones their live sockets leave when they stop being one. Their
   * participation rows stay, as for every member who manages providers.
   */
  listPartnerOnlyConversationIdsInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    userId: string,
  ): Promise<string[]>;
}
