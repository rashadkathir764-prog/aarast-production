import { HttpException, HttpStatus } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../../platform/database/prisma.service';

export interface OtpQuotaPolicy {
  scope: string;
  subject: string;
  limit: number;
  windowMs: number;
  /**
   * D112 (Q-14): what the refusal says when this limit is the one reached,
   * given the seconds left until its window turns. Without it the refusal
   * stays the bare 429 (the invites' budget, which is never shown as is).
   */
  refusal?: (retryAfterSeconds: number) => { code: string; message: string };
}

interface QuotaRow {
  count: number;
  windowStartedAt: Date;
}

/**
 * How many codes a quota counted in its current window: none once the window
 * has passed, as the next consume would start it again.
 */
export async function readOtpDispatchQuotaCount(
  prisma: PrismaService,
  scope: string,
  subjectHash: string,
  windowMs: number,
  now: Date,
): Promise<number> {
  const row = await prisma.otpDispatchQuota.findUnique({
    where: { scope_subjectHash: { scope, subjectHash } },
    select: { count: true, windowStartedAt: true },
  });
  if (!row) return 0;
  return row.windowStartedAt.getTime() <= now.getTime() - windowMs ? 0 : row.count;
}

/**
 * One count a consume added: which row, in which of its windows. A refund
 * takes back exactly this count and no other (D160 step 2).
 */
export interface OtpQuotaCharge {
  scope: string;
  subjectHash: string;
  windowStartedAt: Date;
}

/**
 * D160 step 2: gives back the counts of a send that was never attempted.
 * Each row loses one only in the window that counted the send (a window that
 * turned since belongs to other requests) and never goes below zero; each
 * row is one atomic UPDATE, so concurrent consumes and refunds never lose or
 * double a count. One refund per send is the caller's (`OtpQuotaReceipt`).
 */
export function refundOtpDispatchQuota(
  prisma: PrismaService,
  charges: readonly OtpQuotaCharge[],
  now: Date,
): Promise<void> {
  return prisma.$transaction(
    async (tx) => {
      for (const charge of charges) {
        await tx.$executeRawUnsafe(
          `
            UPDATE "OtpDispatchQuota"
            SET "count" = "count" - 1, "updatedAt" = $4
            WHERE "scope" = $1 AND "subjectHash" = $2
              AND "windowStartedAt" = $3 AND "count" > 0
          `,
          charge.scope,
          charge.subjectHash,
          charge.windowStartedAt,
          now,
        );
      }
    },
    { isolationLevel: Prisma.TransactionIsolationLevel.ReadCommitted },
  );
}

export function consumeOtpDispatchQuotaAttempt(
  prisma: PrismaService,
  policies: readonly OtpQuotaPolicy[],
  now: () => Date,
  subjectHash: (scope: string, subject: string) => string,
): Promise<OtpQuotaCharge[]> {
  return prisma.$transaction(
    async (tx) => {
      const current = now();
      const charges: OtpQuotaCharge[] = [];
      for (const policy of policies) {
        const resetBefore = new Date(current.getTime() - policy.windowMs);
        const hash = subjectHash(policy.scope, policy.subject);
        const [row] = await tx.$queryRawUnsafe<QuotaRow[]>(
          `
            INSERT INTO "OtpDispatchQuota"
              ("scope", "subjectHash", "count", "windowStartedAt", "updatedAt")
            VALUES ($1, $2, 1, $3, $3)
            ON CONFLICT ("scope", "subjectHash") DO UPDATE SET
              "count" = CASE
                WHEN "OtpDispatchQuota"."windowStartedAt" <= $4 THEN 1
                ELSE "OtpDispatchQuota"."count" + 1
              END,
              "windowStartedAt" = CASE
                WHEN "OtpDispatchQuota"."windowStartedAt" <= $4 THEN $3
                ELSE "OtpDispatchQuota"."windowStartedAt"
              END,
              "updatedAt" = $3
            RETURNING "count", "windowStartedAt"
          `,
          policy.scope,
          hash,
          current,
          resetBefore,
        );
        if (!row || row.count > policy.limit) {
          // The window turns [windowMs] after it began; the refused attempt
          // itself is rolled back with this transaction, so it does not
          // push the wait further.
          const turnsAt =
            (row ? new Date(row.windowStartedAt).getTime() : current.getTime()) +
            policy.windowMs;
          const retryAfterSeconds = Math.max(
            1,
            Math.ceil((turnsAt - current.getTime()) / 1000),
          );
          const said = policy.refusal?.(retryAfterSeconds);
          throw new HttpException(
            said
              ? {
                  statusCode: HttpStatus.TOO_MANY_REQUESTS,
                  code: said.code,
                  message: said.message,
                  retryAfterSeconds,
                }
              : 'طلبات رمز التحقق كثيرة. المحاولة لاحقًا تكفي.',
            HttpStatus.TOO_MANY_REQUESTS,
          );
        }
        charges.push({
          scope: policy.scope,
          subjectHash: hash,
          windowStartedAt: new Date(row.windowStartedAt),
        });
      }
      return charges;
    },
    // CODE-08: each count is one atomic upsert that returns the row as it
    // now stands, and a refusal rolls back the counts before it; nothing is
    // read and then written. Read committed makes concurrent upserts of the
    // app's day row wait for each other and count on the newest value.
    // Serializable failed them against each other instead: of twenty
    // sign-ins at one moment, thirteen were told the code could not be sent
    // (phase2-auth-lifecycle-concurrency smoke).
    { isolationLevel: Prisma.TransactionIsolationLevel.ReadCommitted },
  );
}
