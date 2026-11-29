import type { Prisma } from '@prisma/client';
import { OutboxEventTypes } from '../../../../platform/outbox/outbox.constants';
import { enqueueOutboxEventInTransaction } from '../../../../platform/outbox/outbox.service';

/**
 * D63, D139: Apple's access to an account is revoked by the outbox (its
 * retries outlast an outage of Apple's service), whenever the sealed
 * credential stops being kept: the account erased, Apple removed from it, or
 * a fresh credential that no account kept. The outbox empties the payload
 * once the event is done with, delivered or given up on.
 */
export async function requestAppleRevocationInTransaction(
  client: Pick<Prisma.TransactionClient, 'outboxEvent'>,
  credential: string | null | undefined,
): Promise<void> {
  if (!credential) return;
  await enqueueOutboxEventInTransaction(client, {
    type: OutboxEventTypes.appleCredentialRevocationRequested,
    payload: { encryptedCredential: credential },
  });
}
