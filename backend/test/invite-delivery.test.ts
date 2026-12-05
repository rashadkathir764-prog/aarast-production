import "reflect-metadata";

import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { afterEach, test } from "node:test";
import { HttpException } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import {
  IdentityTransientDeliveryAdapter,
  TRANSIENT_PER_PHONE_DAILY_LIMIT,
} from "../src/modules/identity/internal/identity-transient-delivery.adapter";
import { AuthErrorCode } from "../src/modules/identity/public/auth-error";
import { IdentityTransientDeliveryPort } from "../src/modules/identity/public/identity-transient-delivery.port";
import type { PrismaService } from "../src/platform/database/prisma.service";
import { invitationDeliveryOutcomesTotal } from "../src/platform/observability/metrics";
import {
  openWaCircuitBreaker,
  resetOpenWaChannelHealth,
} from "../src/platform/otp-transport/openwa-channel-health";
import { inviteAccessService } from "./support/owner-ports";
import {
  buildInvitationMessage,
  InvitationDeliveryService,
} from "../src/modules/collaboration/internal/invitation-delivery.service";

const originalEnvironment = { ...process.env };
const originalFetch = globalThis.fetch;
const TEST_INVITE_TOKEN = "a".repeat(43);
const TEST_SENDER = { inviterName: "رشاد الأهدل", planTitle: "عرس سارة" };

async function invitationDeliveryMetricValue(outcome: string): Promise<number> {
  const metric = await invitationDeliveryOutcomesTotal.get();
  return (
    metric.values.find((value) => value.labels.outcome === outcome)?.value ?? 0
  );
}

// RA-BE-34: the adapter counts each message against a daily budget kept in
// the database. A fake answers the counter's one statement with the day's
// count so far; these tests are about the transport, so by default the
// budget has room.
function quotaDatabase(count = 1): PrismaService {
  return {
    $transaction: async (work: (tx: unknown) => Promise<void>) =>
      work({ $queryRawUnsafe: async () => [{ count }] }),
  } as unknown as PrismaService;
}

function createInvitationDeliveryService(
  deliveryPort: IdentityTransientDeliveryPort =
    new IdentityTransientDeliveryAdapter(quotaDatabase()),
): InvitationDeliveryService {
  const Service = InvitationDeliveryService as unknown as new (
    port: IdentityTransientDeliveryPort,
  ) => InvitationDeliveryService;
  return new Service(deliveryPort);
}

afterEach(() => {
  process.env = { ...originalEnvironment };
  globalThis.fetch = originalFetch;
});

test("Aarast sends an invite through only the hardened transient OpenWA route", async () => {
  process.env.AUTH_OTP_MODE = "openwa";
  process.env.OPENWA_BASE_URL = "http://openwa:2785";
  process.env.OPENWA_SESSION_ID = "aarast-otp";
  process.env.OPENWA_API_KEY = "a-secure-openwa-api-key-for-tests-only";
  const requests: Array<{ url: string; body: Record<string, unknown> }> = [];
  globalThis.fetch = (async (input, init) => {
    requests.push({
      url: input.toString(),
      body: JSON.parse(init?.body?.toString() ?? "{}") as Record<
        string,
        unknown
      >,
    });
    return new Response(
      JSON.stringify({
        messageId: "wa-message-1",
        timestamp: 1706868000,
        deliveryStatus: "DELIVERED",
      }),
      {
        status: 201,
        headers: { "content-type": "application/json" },
      },
    );
  }) as typeof fetch;

  const deliveredBefore = await invitationDeliveryMetricValue("delivered");
  const token = TEST_INVITE_TOKEN;
  const result = await createInvitationDeliveryService().deliver(
    "+967777123456",
    token,
    TEST_SENDER,
  );

  assert.deepEqual(result, { channel: "WHATSAPP", status: "DELIVERED" });
  assert.equal(
    await invitationDeliveryMetricValue("delivered"),
    deliveredBefore + 1,
  );
  assert.equal(requests.length, 1);
  assert.equal(
    requests[0].url,
    "http://openwa:2785/api/sessions/aarast-otp/messages/send-transient-text",
  );
  assert.equal(requests[0].body.chatId, "967777123456@c.us");
  assert.match(
    requests[0].body.text as string,
    new RegExp(`https://aarast\\.shadowgardn\\.com/invites/${token}`),
  );
  // RA-BE-156 (Q-37, D81): the first thing a relative reads names who
  // invited them and to which wedding; it is the inviter's first name only.
  assert.match(requests[0].body.text as string, /رشاد/);
  assert.match(requests[0].body.text as string, /عرس سارة/);
  assert.doesNotMatch(requests[0].body.text as string, /الأهدل/);
});

test("invite delivery maps explicit OpenWA outcomes without false success", async () => {
  process.env.AUTH_OTP_MODE = "openwa";
  process.env.OPENWA_BASE_URL = "http://openwa:2785";
  process.env.OPENWA_SESSION_ID = "aarast-otp";
  process.env.OPENWA_API_KEY = "a-secure-openwa-api-key-for-tests-only";
  const token = TEST_INVITE_TOKEN;
  const rejectedBefore = await invitationDeliveryMetricValue("rejected");
  const uncertainBefore = await invitationDeliveryMetricValue("uncertain");

  for (const [payload, expectedStatus] of [
    [{ code: "NOT_ATTEMPTED" }, "UNAVAILABLE"],
    [{ code: "REJECTED" }, "UNAVAILABLE"],
    [{ code: "DELIVERY_UNCERTAIN" }, "UNCERTAIN"],
    [{ code: "UNKNOWN" }, "UNCERTAIN"],
  ] as const) {
    globalThis.fetch = (async () =>
      new Response(JSON.stringify(payload), {
        status: 503,
        headers: { "content-type": "application/json" },
      })) as typeof fetch;

    const result = await createInvitationDeliveryService().deliver(
      "+967777123456",
      token,
      TEST_SENDER,
    );
    assert.deepEqual(result, {
      channel: "WHATSAPP",
      status: expectedStatus,
    });
  }

  globalThis.fetch = (async () =>
    new Response(
      JSON.stringify({
        messageId: "wa-message-2",
        timestamp: 1706868000,
        deliveryStatus: "QUEUED",
      }),
      {
        status: 200,
        headers: { "content-type": "application/json" },
      },
    )) as typeof fetch;
  const ambiguousSuccess = await createInvitationDeliveryService().deliver(
    "+967777123456",
    token,
    TEST_SENDER,
  );
  assert.deepEqual(ambiguousSuccess, {
    channel: "WHATSAPP",
    status: "UNCERTAIN",
  });
  assert.equal(
    await invitationDeliveryMetricValue("rejected"),
    rejectedBefore + 2,
  );
  assert.equal(
    await invitationDeliveryMetricValue("uncertain"),
    uncertainBefore + 3,
  );
});

test("invite delivery records an unexpected failure without logging private fields", async () => {
  process.env.AUTH_OTP_MODE = "openwa";
  process.env.OPENWA_BASE_URL = "http://openwa:2785";
  process.env.OPENWA_SESSION_ID = "aarast-otp";
  process.env.OPENWA_API_KEY = "a-secure-openwa-api-key-for-tests-only";
  const failedBefore = await invitationDeliveryMetricValue("failed");
  const warningEntries: unknown[] = [];
  const service = createInvitationDeliveryService();
  (service as any).logger = {
    warn: (entry: unknown) => warningEntries.push(entry),
  };
  const result = await service.deliver(
    "+967777123456",
    "private-invalid-invite-token",
    TEST_SENDER,
  );

  assert.deepEqual(result, { channel: "WHATSAPP", status: "UNAVAILABLE" });
  assert.deepEqual(warningEntries, [
    { event: "invitation_delivery_failed", outcome: "failed" },
  ]);
  const serializedWarnings = JSON.stringify(warningEntries);
  assert.doesNotMatch(serializedWarnings, /967777123456/);
  assert.doesNotMatch(serializedWarnings, /private-invalid-invite-token/);
  assert.doesNotMatch(serializedWarnings, /Invalid invitation token/);
  assert.equal(await invitationDeliveryMetricValue("failed"), failedBefore + 1);
});

test("invite delivery records a bounded not-attempted outcome without private labels", async () => {
  process.env.AUTH_OTP_MODE = "openwa";
  const before = await invitationDeliveryMetricValue("not_attempted");

  const result = await createInvitationDeliveryService().deliver(
    null,
    TEST_INVITE_TOKEN,
    TEST_SENDER,
  );

  assert.deepEqual(result, { channel: "WHATSAPP", status: "UNAVAILABLE" });
  assert.equal(
    await invitationDeliveryMetricValue("not_attempted"),
    before + 1,
  );
  const metric = await invitationDeliveryOutcomesTotal.get();
  for (const value of metric.values) {
    assert.deepEqual(Object.keys(value.labels), ["outcome"]);
  }
});

test("an invite past the day's message budget is not sent and reads as not sent (RA-BE-34)", async () => {
  process.env.AUTH_OTP_MODE = "openwa";
  process.env.OPENWA_BASE_URL = "http://openwa:2785";
  process.env.OPENWA_SESSION_ID = "aarast-otp";
  process.env.OPENWA_API_KEY = "a-secure-openwa-api-key-for-tests-only";
  let requests = 0;
  globalThis.fetch = (async () => {
    requests += 1;
    return new Response(
      JSON.stringify({
        messageId: "wa-message-3",
        timestamp: 1706868000,
        deliveryStatus: "DELIVERED",
      }),
      { status: 201, headers: { "content-type": "application/json" } },
    );
  }) as typeof fetch;
  const rejectedBefore = await invitationDeliveryMetricValue("rejected");

  const lastAllowed = await createInvitationDeliveryService(
    new IdentityTransientDeliveryAdapter(
      quotaDatabase(TRANSIENT_PER_PHONE_DAILY_LIMIT),
    ),
  ).deliver("+967777123456", TEST_INVITE_TOKEN, TEST_SENDER);
  const pastBudget = await createInvitationDeliveryService(
    new IdentityTransientDeliveryAdapter(
      quotaDatabase(TRANSIENT_PER_PHONE_DAILY_LIMIT + 1),
    ),
  ).deliver("+967777123456", TEST_INVITE_TOKEN, TEST_SENDER);

  assert.deepEqual(lastAllowed, { channel: "WHATSAPP", status: "DELIVERED" });
  assert.deepEqual(pastBudget, { channel: "WHATSAPP", status: "UNAVAILABLE" });
  assert.equal(requests, 1, "the refused message never reaches OpenWA");
  assert.equal(
    await invitationDeliveryMetricValue("rejected"),
    rejectedBefore + 1,
  );
});

test("invite delivery delegates the exact phone and message to the Identity port", async () => {
  process.env.AUTH_OTP_MODE = "openwa";
  const calls: Array<{ phone: string; text: string }> = [];
  const service = createInvitationDeliveryService({
    send: async (input) => {
      calls.push(input);
    },
  });

  const result = await service.deliver(
    "+967777123456",
    TEST_INVITE_TOKEN,
    TEST_SENDER,
  );

  assert.deepEqual(result, { channel: "WHATSAPP", status: "DELIVERED" });
  assert.deepEqual(calls, [
    {
      phone: "+967777123456",
      text: [
        "السلام عليكم 👋",
        "وصلتك دعوة من رشاد للمشاركة في عرس سارة على اعّرست.",
        "الدعوة تُفتح من الرابط، بعد أن نتأكد من رقم جوالك:",
        `https://aarast.shadowgardn.com/invites/${TEST_INVITE_TOKEN}`,
        "الرابط خاص بجوالك فقط.",
      ].join("\n"),
    },
  ]);
});

test("invite delivery returns before token rendering and the port when delivery is unavailable", async () => {
  let calls = 0;
  const service = createInvitationDeliveryService({
    send: async () => {
      calls += 1;
      throw new Error("the unavailable branch must not call the port");
    },
  });

  process.env.AUTH_OTP_MODE = "disabled";
  assert.deepEqual(
    await service.deliver("+967777123456", "invalid-private-token", TEST_SENDER),
    { channel: "WHATSAPP", status: "UNAVAILABLE" },
  );

  process.env.AUTH_OTP_MODE = "openwa";
  assert.deepEqual(await service.deliver(null, "invalid-private-token", TEST_SENDER), {
    channel: "WHATSAPP",
    status: "UNAVAILABLE",
  });
  assert.equal(calls, 0);
});

test("invite message is private, in one neutral Yemeni voice, and rejects an unsafe public origin (RA-BE-156, RA-OP-33)", () => {
  const token = TEST_INVITE_TOKEN;
  const message = buildInvitationMessage(token, TEST_SENDER);
  assert.match(message, /من رقم جوالك/);
  assert.doesNotMatch(message, /\+967|777123456/);
  // The brand is «اعّرست», never «أعرست»; no formal Arabic («لديك»,
  // «تحقق»), and no word that speaks to a man or a woman only (the one
  // invited may be either, and has no account to say which).
  assert.match(message, /اعّرست/);
  assert.doesNotMatch(message, /أعرست|لديك|تحقق|هاتف|لا تشاركه|افتح|افتحي/);
  assert.throws(
    () =>
      buildInvitationMessage(token, TEST_SENDER, {
        INVITE_PUBLIC_ORIGIN: "http://example.com",
      }),
    /public HTTPS origin/,
  );
});

test("the invite names only a clean first name and plan title, never a link someone typed in", () => {
  const token = TEST_INVITE_TOKEN;
  const spoofed = buildInvitationMessage(token, {
    inviterName: "http://evil.example/x رشاد",
    planTitle: "اضغط www.evil.example الآن",
  });
  assert.doesNotMatch(spoofed, /evil/);
  assert.match(spoofed, /للمشاركة في عرس على اعّرست/);
  const longTitle = buildInvitationMessage(token, {
    inviterName: "  رشاد   الأهدل ",
    planTitle: `عرس ${"س".repeat(200)}`,
  });
  assert.match(longTitle, /من رشاد /);
  assert.ok(longTitle.split("\n")[1].length < 120);
});

test("invite OTP is sent only when the bearer token and canonical phone match", async () => {
  const token = TEST_INVITE_TOKEN;
  const expectedHash = createHash("sha256").update(token).digest("hex");
  const authCalls: Array<{
    phone: string;
    planInviteId: string;
    expectedTokenHash: string;
    context: Record<string, unknown>;
  }> = [];
  const service = inviteAccessService(
    {
      planInvite: {
        findFirst: async ({ where }: any) =>
          where.tokenHash === expectedHash &&
          where.normalizedPhone === "+967777123456"
            ? { id: "invite-1" }
            : null,
      },
      user: {
        findFirst: async () => null,
      },
    } as any,
    {
      requestInviteOtp: async (
        phone: string,
        planInviteId: string,
        expectedTokenHash: string,
        context: Record<string, unknown>,
      ) => {
        authCalls.push({ phone, planInviteId, expectedTokenHash, context });
        return { delivery: "WHATSAPP" };
      },
    } as any,
  );

  const result = await service.requestOtp(
    token,
    { phone: "777 123 456" },
    { ip: "127.0.0.1" },
  );
  assert.deepEqual(result, {
    delivery: "WHATSAPP",
    accountSetupRequired: true,
  });
  assert.equal(authCalls.length, 1);
  assert.equal(authCalls[0].phone, "+967777123456");
  assert.equal(authCalls[0].planInviteId, "invite-1");
  assert.equal(authCalls[0].expectedTokenHash, expectedHash);
  assert.deepEqual(authCalls[0].context, { ip: "127.0.0.1" });

  await assert.rejects(
    () =>
      service.requestOtp(token, { phone: "777 999 999" }, { ip: "127.0.0.1" }),
    (error: unknown) => {
      assert.ok(error instanceof HttpException);
      const response = error.getResponse() as { code?: string };
      assert.equal(response.code, AuthErrorCode.INVITE_NOT_FOUND_FOR_PHONE);
      return true;
    },
  );
  assert.equal(authCalls.length, 1);
});

test("invite deletion during OTP issuance returns the private not-found contract", async () => {
  const token = TEST_INVITE_TOKEN;
  const expectedHash = createHash("sha256").update(token).digest("hex");
  const service = inviteAccessService(
    {
      planInvite: {
        findFirst: async ({ where }: any) =>
          where.tokenHash === expectedHash &&
          where.normalizedPhone === "+967777123456"
            ? { id: "invite-deleted-during-issue" }
            : null,
      },
      user: {
        findFirst: async () => null,
      },
    } as any,
    {
      requestInviteOtp: async () => {
        throw new Prisma.PrismaClientKnownRequestError(
          "private foreign-key detail",
          {
            code: "P2003",
            clientVersion: "test",
          },
        );
      },
    } as any,
  );

  await assert.rejects(
    () =>
      service.requestOtp(
        token,
        { phone: "777 123 456" },
        { ip: "127.0.0.1" },
      ),
    (error: unknown) => {
      assert.ok(error instanceof HttpException);
      assert.equal(error.getStatus(), 404);
      const response = error.getResponse() as {
        code?: string;
        message?: string;
      };
      assert.equal(response.code, AuthErrorCode.INVITE_NOT_FOUND_FOR_PHONE);
      assert.doesNotMatch(
        JSON.stringify(response),
        /P2003|foreign-key|invite-deleted-during-issue/,
      );
      return true;
    },
  );
});

test("invite OTP verification stays bound to the exact private token", async () => {
  const token = TEST_INVITE_TOKEN;
  const verifyCalls: Array<Record<string, unknown>> = [];
  const service = inviteAccessService(
    {} as any,
    {
      verifyInviteOtp: async (input: Record<string, unknown>) => {
        verifyCalls.push(input);
        return { verified: true };
      },
    } as any,
  );

  const result = await service.verifyOtp(token, {
    phone: "777 123 456",
    code: "123456",
    name: "أحمد",
    password: "secret123",
  });

  assert.deepEqual(result, { verified: true });
  assert.deepEqual(verifyCalls, [
    {
      token,
      phone: "777 123 456",
      code: "123456",
      name: "أحمد",
      password: "secret123",
    },
  ]);
});

test("accepted invite OTP is limited to legacy accounts missing a real app password", async () => {
  const token = TEST_INVITE_TOKEN;
  const expectedHash = createHash("sha256").update(token).digest("hex");
  const authCalls: unknown[][] = [];
  const legacyService = inviteAccessService(
    {
      planInvite: {
        findFirst: async () => ({
          id: "accepted-invite",
          acceptedAt: new Date(),
          weddingPlanId: "plan-1",
        }),
      },
      user: {
        findFirst: async () => ({
          id: "legacy-user",
          role: "USER",
          phoneVerifiedAt: new Date(),
          appPasswordHash: null,
          appAccountActivatedAt: null,
        }),
      },
      sharedMember: {
        findUnique: async () => ({ id: "member-1" }),
      },
    } as any,
    {
      requestInviteOtp: async (...args: unknown[]) => {
        authCalls.push(args);
        return { delivery: "WHATSAPP" };
      },
    } as any,
  );

  const result = await legacyService.requestOtp(
    token,
    { phone: "777 123 456" },
    { ip: "127.0.0.1" },
  );
  assert.deepEqual(result, {
    delivery: "WHATSAPP",
    accountSetupRequired: true,
  });
  assert.equal(authCalls.length, 1);
  assert.equal(authCalls[0][0], "+967777123456");
  assert.equal(authCalls[0][1], "accepted-invite");
  assert.equal(authCalls[0][2], expectedHash);
  assert.equal(authCalls[0][4], true);

  let configuredAuthCalls = 0;
  const configuredService = inviteAccessService(
    {
      planInvite: {
        findFirst: async () => ({
          id: "accepted-invite",
          acceptedAt: new Date(),
          weddingPlanId: "plan-1",
        }),
      },
      user: {
        findFirst: async () => ({
          id: "configured-user",
          role: "USER",
          phoneVerifiedAt: new Date(),
          appPasswordHash: null,
          appAccountActivatedAt: new Date(),
        }),
      },
    } as any,
    {
      requestInviteOtp: async () => {
        configuredAuthCalls += 1;
        return { delivery: "WHATSAPP" };
      },
    } as any,
  );

  await assert.rejects(
    () =>
      configuredService.requestOtp(
        token,
        { phone: "777 123 456" },
        { ip: "127.0.0.1" },
      ),
    (error: unknown) => {
      assert.ok(error instanceof HttpException);
      const response = error.getResponse() as { code?: string };
      assert.equal(response.code, AuthErrorCode.INVITE_NOT_FOUND_FOR_PHONE);
      return true;
    },
  );
  assert.equal(configuredAuthCalls, 0);
});

test("invite OTP never dispatches for declined, cancelled, or expired links", async () => {
  const token = TEST_INVITE_TOKEN;
  const expectedHash = createHash("sha256").update(token).digest("hex");
  const activeExpiry = new Date(Date.now() + 60_000);
  const terminalRows = [
    {
      label: "declined",
      acceptedAt: null,
      declinedAt: new Date(),
      revokedAt: null,
      expiresAt: activeExpiry,
    },
    {
      label: "cancelled",
      acceptedAt: null,
      declinedAt: null,
      revokedAt: new Date(),
      expiresAt: activeExpiry,
    },
    {
      label: "expired",
      acceptedAt: null,
      declinedAt: null,
      revokedAt: null,
      expiresAt: new Date(Date.now() - 60_000),
    },
  ] as const;

  for (const row of terminalRows) {
    let authCalls = 0;
    const service = inviteAccessService(
      {
        planInvite: {
          findFirst: async ({ where }: any) => {
            const matches =
              where.tokenHash === expectedHash &&
              where.normalizedPhone === "+967777123456" &&
              (where.acceptedAt === undefined ||
                row.acceptedAt === where.acceptedAt) &&
              (where.declinedAt === undefined ||
                row.declinedAt === where.declinedAt) &&
              (where.revokedAt === undefined ||
                row.revokedAt === where.revokedAt) &&
              (where.expiresAt?.gt === undefined ||
                row.expiresAt.getTime() > where.expiresAt.gt.getTime());
            return matches ? { id: "invite-1" } : null;
          },
        },
      } as any,
      {
        requestInviteOtp: async () => {
          authCalls += 1;
          return { delivery: "WHATSAPP" };
        },
      } as any,
    );

    await assert.rejects(
      () =>
        service.requestOtp(
          token,
          { phone: "777 123 456" },
          { ip: "127.0.0.1" },
        ),
      (error: unknown) => {
        assert.ok(error instanceof HttpException, row.label);
        const response = error.getResponse() as { code?: string };
        assert.equal(
          response.code,
          AuthErrorCode.INVITE_NOT_FOUND_FOR_PHONE,
          row.label,
        );
        return true;
      },
    );
    assert.equal(authCalls, 0, row.label);
  }
});

// D160 step 2: invites share the number and its breaker with the codes.
// A database fake that tells the budget's consume from its refund.
function countingQuotaDatabase() {
  const statements = { consumed: 0, refunded: 0 };
  const prisma = {
    $transaction: async (work: (tx: unknown) => Promise<unknown>) =>
      work({
        $queryRawUnsafe: async () => {
          statements.consumed += 1;
          return [{ count: 1, windowStartedAt: new Date("2026-12-05T10:00:00Z") }];
        },
        $executeRawUnsafe: async () => {
          statements.refunded += 1;
          return 1;
        },
      }),
  } as unknown as PrismaService;
  return { statements, prisma };
}

function useOpenWaEnvironment() {
  process.env.AUTH_OTP_MODE = "openwa";
  process.env.OPENWA_BASE_URL = "http://openwa:2785";
  process.env.OPENWA_SESSION_ID = "aarast-otp";
  process.env.OPENWA_API_KEY = "a-secure-openwa-api-key-for-tests-only";
}

test("D160: an invite to an unreachable OpenWA gives its message budget back", async () => {
  useOpenWaEnvironment();
  resetOpenWaChannelHealth();
  globalThis.fetch = (async () => {
    throw Object.assign(new TypeError("fetch failed"), {
      cause: Object.assign(new Error("connect ECONNREFUSED"), { code: "ECONNREFUSED" }),
    });
  }) as typeof fetch;
  const { statements, prisma } = countingQuotaDatabase();
  try {
    const result = await createInvitationDeliveryService(
      new IdentityTransientDeliveryAdapter(prisma),
    ).deliver("+967777123456", TEST_INVITE_TOKEN, TEST_SENDER);
    assert.deepEqual(result, { channel: "WHATSAPP", status: "UNAVAILABLE" });
    assert.deepEqual(statements, { consumed: 2, refunded: 2 }, "the number's and the app's count");
  } finally {
    resetOpenWaChannelHealth();
  }
});

test("D160: an open breaker refuses an invite before its budget is spent", async () => {
  useOpenWaEnvironment();
  resetOpenWaChannelHealth();
  let requests = 0;
  globalThis.fetch = (async () => {
    requests += 1;
    return new Response("{}", { status: 500 });
  }) as typeof fetch;
  const breaker = openWaCircuitBreaker();
  for (let i = 0; i < 3; i += 1) breaker.recordFailure();
  const { statements, prisma } = countingQuotaDatabase();
  try {
    const result = await createInvitationDeliveryService(
      new IdentityTransientDeliveryAdapter(prisma),
    ).deliver("+967777123456", TEST_INVITE_TOKEN, TEST_SENDER);
    assert.deepEqual(result, { channel: "WHATSAPP", status: "UNAVAILABLE" });
    assert.deepEqual(statements, { consumed: 0, refunded: 0 });
    assert.equal(requests, 0, "OpenWA was not asked");
  } finally {
    resetOpenWaChannelHealth();
  }
});
