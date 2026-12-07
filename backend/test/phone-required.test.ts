import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import { SharingService } from "../src/modules/collaboration/internal/sharing.service";
import { SharingRepository } from "../src/modules/collaboration/infrastructure/sharing.repository";
import { MarketplaceService } from "../src/marketplace/marketplace.service";
import { SIGN_IN_COPY } from "../src/shared-kernel/copy/sign-in.ar";

// D139 (4): an account without a verified number (signed up with Google,
// Apple or an email) is asked to link one where it is needed, with one code
// the phone acts on, before anything is written. The services run as they
// are; the database answers only the read the step makes before its check,
// and any transaction after it stops the test where the step would write.

const REACHED_THE_WRITE = "the step went on to its transaction";

function account(phoneVerified: boolean) {
  const now = new Date();
  return {
    id: "user-without-phone",
    name: "سارة",
    phone: phoneVerified ? "+967777123456" : null,
    email: null,
    role: "USER",
    adminRole: null,
    appRole: "WEDDING_USER",
    status: "ACTIVE",
    phoneVerifiedAt: phoneVerified ? now : null,
    lastLoginAt: now,
    avatarUrl: null,
    locale: "ar",
    activeWeddingPlanId: null,
    onboardingPath: null,
    persona: null,
    onboardingCompletedAt: null,
    createdAt: now,
    updatedAt: now,
    sessionScope: "application",
    sessionId: "session-1",
  } as any;
}

function refusedForPhone(message: string) {
  return (error: any) => {
    assert.equal(error.getStatus(), 409);
    assert.deepEqual(error.getResponse(), { statusCode: 409, code: "PHONE_REQUIRED", message });
    return true;
  };
}

function sharingWith(transactions: { count: number }, lookups = { count: 0 }) {
  const invite = {
    id: "invite-1",
    weddingPlanId: "plan-1",
    inviterUserId: "owner-1",
    inviteeUserId: null,
    email: null,
    // Sent to the number the account then links.
    phone: "+967777123456",
    normalizedPhone: "+967777123456",
    tokenHash: "hash",
    acceptedAt: null,
    declinedAt: null,
    revokedAt: null,
    expiresAt: new Date(Date.now() + 86_400_000),
  };
  const prisma = {
    planInvite: {
      findUnique: async () => {
        lookups.count += 1;
        return invite;
      },
    },
    $transaction: async () => {
      transactions.count += 1;
      throw new Error(REACHED_THE_WRITE);
    },
  };
  return Object.assign(Object.create(SharingService.prototype), {
    prisma,
    repository: new SharingRepository(),
  }) as SharingService;
}

test("D139: accepting an invitation without a verified number answers PHONE_REQUIRED, not «not found»", async () => {
  const transactions = { count: 0 };
  const sharing = sharingWith(transactions);
  await assert.rejects(
    sharing.acceptInvite(account(false), "invite-token"),
    refusedForPhone(SIGN_IN_COPY.phoneRequired.invite),
  );
  assert.equal(transactions.count, 0, "nothing is written");

  // With its number linked, the same acceptance goes on.
  await assert.rejects(sharing.acceptInvite(account(true), "invite-token"), new RegExp(REACHED_THE_WRITE));
  assert.equal(transactions.count, 1);
});

// NEW-942: a WhatsApp invite opened by an account without a number (Google,
// Apple) is read and refused with that account's own session, so the number
// it was sent to is linked to it, not signed in as a second account. The
// read and the refusal answered «not found» here, which left the link no way
// but proving the number and entering (or creating) the number's account.
// The answer comes before the invite is looked up: it says nothing of the
// invite, its plan, or whether the link is live.
for (const step of ["read", "decline", "accept"] as const) {
  test(`NEW-942: ${step} of an invite without a verified number answers PHONE_REQUIRED before any lookup`, async () => {
    const transactions = { count: 0 };
    const lookups = { count: 0 };
    const sharing = sharingWith(transactions, lookups);
    const run = (user: ReturnType<typeof account>) =>
      step === "read"
        ? sharing.getInviteForCurrentUser(user, "invite-token")
        : step === "decline"
          ? sharing.declineInvite(user, "invite-token")
          : sharing.acceptInvite(user, "invite-token");

    await assert.rejects(run(account(false)), (error: any) => {
      refusedForPhone(SIGN_IN_COPY.phoneRequired.invite)(error);
      assert.doesNotMatch(JSON.stringify(error.getResponse()), /plan-1|invite-1|owner-1/);
      return true;
    });
    assert.equal(lookups.count, 0, "the invite is not looked up");
    assert.equal(transactions.count, 0, "nothing is written");

    // With its number linked, the same session reads the invite sent to it.
    await run(account(true)).catch(() => undefined);
    assert.ok(lookups.count > 0, "the linked account goes on to the invite");
  });
}

test("D139: a quote request without a verified number answers PHONE_REQUIRED before it is sent", async () => {
  const transactions = { count: 0 };
  const providerId = "4f6c1a52-7d5e-4c11-9a43-3a7f0f2a5b10";
  const prisma = {
    provider: { findFirst: async () => ({ id: providerId, status: "ACTIVE" }) },
    $transaction: async () => {
      transactions.count += 1;
      throw new Error(REACHED_THE_WRITE);
    },
  };
  const marketplace = Object.assign(Object.create(MarketplaceService.prototype), { prisma }) as MarketplaceService;

  await assert.rejects(
    marketplace.createQuoteRequest(account(false), providerId, { message: "نريد عرضًا للتصوير" } as any),
    refusedForPhone(SIGN_IN_COPY.phoneRequired.quoteRequest),
  );
  assert.equal(transactions.count, 0, "no request reaches the provider");

  await assert.rejects(
    marketplace.createQuoteRequest(account(true), providerId, { message: "نريد عرضًا للتصوير" } as any),
    new RegExp(REACHED_THE_WRITE),
  );
  assert.equal(transactions.count, 1);
});
