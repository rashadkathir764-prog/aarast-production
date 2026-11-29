import "reflect-metadata";

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { OutboxEvent } from "@prisma/client";
import { readLivePrismaSchema } from './support/live-prisma-schema';
import { ConversationRealtimePublisher } from "../src/conversations/conversation-realtime.publisher";
import { OutboxEventTypes } from "../src/platform/outbox/outbox.constants";
import { OutboxDispatcher } from "../src/platform/outbox/outbox.dispatcher";
import { OutboxService } from "../src/platform/outbox/outbox.service";
import { OutboxCleanupScheduler } from "../src/platform/outbox/outbox-cleanup.scheduler";
import {
  OutboxWorker,
  outboxFailureCode,
  outboxMaxAttempts,
  outboxRetryDelayMs,
} from "../src/platform/outbox/outbox.worker";
import { generateKeyPairSync, randomBytes } from "node:crypto";
import { sealAppleCredential } from "../src/platform/account-credentials/apple-credential";

function event(type: string, payload: OutboxEvent["payload"]): OutboxEvent {
  const now = new Date("2026-07-10T10:00:00.000Z");
  return {
    id: "event-1",
    type,
    aggregateType: null,
    aggregateId: null,
    payload,
    status: "PROCESSING",
    attemptCount: 1,
    nextAttemptAt: now,
    lockedAt: now,
    lockedBy: "worker-1",
    processedAt: null,
    lastError: null,
    createdAt: now,
    updatedAt: now,
  };
}

const durableRealtimeEvents: Array<[string, OutboxEvent["payload"]]> = [
  [
    OutboxEventTypes.conversationMessageAvailable,
    { conversationId: "conversation-1", messageId: "message-1" },
  ],
  [
    OutboxEventTypes.conversationActivityAvailable,
    { conversationId: "conversation-1", activityKind: "EVENT" },
  ],
  [
    OutboxEventTypes.notificationCreated,
    { notificationId: "notification-1", userId: "user-1" },
  ],
  [
    OutboxEventTypes.conversationAccessRevoked,
    { userId: "user-1", conversationIds: ["conversation-1"] },
  ],
  [OutboxEventTypes.userSessionsRevoked, { userId: "user-1" }],
  [OutboxEventTypes.sessionRevoked, { sessionId: "session-1" }],
];

for (const [type, payload] of durableRealtimeEvents) {
  test(`durable ${type} dispatch fails while realtime is unattached`, async () => {
    const dispatcher = new OutboxDispatcher(
      new ConversationRealtimePublisher(),
    );
    await assert.rejects(() => dispatcher.dispatch(event(type, payload)));
  });
}

// D112 (Q-11), the owner's word: when an account's sessions are all ended
// (a new password, «اخرج من كل الأجهزة», a new number) the server lets go of
// its phones' push registrations too. The phones stayed bound, so a phone
// signed out by the server kept receiving the account's notifications
// (RA-BE-128). Only what was registered before the sessions ended goes: a
// phone that signed in again since has registered again.
test("ending an account's sessions releases its push registrations made before then", async () => {
  const released: Array<[string, string]> = [];
  const realtime = {
    dispatchUserSessionsRevoked: async () => {},
  } as unknown as ConversationRealtimePublisher;
  const push = {
    dispatchNotification: async () => {},
    releaseUserInstallations: async (userId: string, revokedAt: Date) => {
      released.push([userId, revokedAt.toISOString()]);
    },
    releaseSessionInstallations: async () => {},
    moveSessionInstallations: async () => {},
  };
  const dispatcher = new OutboxDispatcher(realtime, push);

  await dispatcher.dispatch(
    event(OutboxEventTypes.userSessionsRevoked, { userId: "user-1" }),
  );

  assert.deepEqual(released, [["user-1", "2026-07-10T10:00:00.000Z"]]);
});

// RA-MO-358: an ended session lets go of the phone's registration made under
// it; a refreshed one carries it to its next id (its sockets end either way).
test("an ended session releases its registration; a refreshed one moves it", async () => {
  const calls: unknown[][] = [];
  const ended: string[] = [];
  const realtime = {
    dispatchSessionRevoked: async (sessionId: string) => {
      ended.push(sessionId);
    },
  } as unknown as ConversationRealtimePublisher;
  const push = {
    dispatchNotification: async () => {},
    releaseUserInstallations: async () => {},
    releaseSessionInstallations: async (...args: unknown[]) => {
      calls.push(["release", ...args]);
    },
    moveSessionInstallations: async (...args: unknown[]) => {
      calls.push(["move", ...args]);
    },
  };
  const dispatcher = new OutboxDispatcher(realtime, push);

  await dispatcher.dispatch(
    event(OutboxEventTypes.sessionRevoked, { sessionId: "session-1" }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.sessionRevoked, {
      sessionId: "session-2",
      replacedBySessionId: "session-3",
    }),
  );

  assert.deepEqual(ended, ["session-1", "session-2"]);
  assert.deepEqual(calls, [
    ["release", "session-1"],
    ["move", "session-2", "session-3"],
  ]);
});

// RA-BE-133: a new password ends the other sessions and keeps the caller's;
// their phones' registrations go, the caller's own phone's stays, and the
// caller's sockets are not touched.
test("a password change's release keeps the named phone and leaves the sockets alone", async () => {
  const released: unknown[][] = [];
  const realtime = {
    dispatchUserSessionsRevoked: async () => {
      throw new Error("the caller's sockets must stay");
    },
  } as unknown as ConversationRealtimePublisher;
  const push = {
    dispatchNotification: async () => {},
    releaseUserInstallations: async (...args: unknown[]) => {
      released.push(args);
    },
    releaseSessionInstallations: async () => {},
    moveSessionInstallations: async () => {},
  };
  const dispatcher = new OutboxDispatcher(realtime, push);

  await dispatcher.dispatch(
    event(OutboxEventTypes.pushInstallationsReleased, {
      userId: "user-1",
      keepInstallationFid: "this-phone-fid-1",
    }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.pushInstallationsReleased, { userId: "user-1" }),
  );

  const at = new Date("2026-07-10T10:00:00.000Z");
  assert.deepEqual(released, [
    ["user-1", at, "this-phone-fid-1"],
    ["user-1", at, undefined],
  ]);
  await assert.rejects(
    () =>
      dispatcher.dispatch(
        event(OutboxEventTypes.pushInstallationsReleased, {
          userId: "user-1",
          keepInstallationFid: " ",
        }),
      ),
    /InvalidOutboxPayload/,
  );
  // Without the push sink the release stays queued to be tried again.
  await assert.rejects(
    () =>
      new OutboxDispatcher(realtime).dispatch(
        event(OutboxEventTypes.pushInstallationsReleased, { userId: "user-1" }),
      ),
    /PushDeliveryUnavailable/,
  );
});

test("without a push sink, ending sessions still reaches the sockets", async () => {
  const calls: string[] = [];
  const realtime = {
    dispatchUserSessionsRevoked: async (id: string) => {
      calls.push(id);
    },
  } as unknown as ConversationRealtimePublisher;

  await new OutboxDispatcher(realtime).dispatch(
    event(OutboxEventTypes.userSessionsRevoked, { userId: "user-1" }),
  );

  assert.deepEqual(calls, ["user-1"]);
});

test("unattached realtime delivery remains retryable instead of processed", async () => {
  let updateData: Record<string, unknown> | undefined;
  const prisma = {
    outboxEvent: {
      updateMany: async ({ data }: { data: Record<string, unknown> }) => {
        updateData = data;
        return { count: 1 };
      },
    },
  };
  const worker = new OutboxWorker(
    prisma as never,
    new OutboxDispatcher(new ConversationRealtimePublisher()),
  );

  await (
    worker as unknown as {
      process: (outboxEvent: OutboxEvent) => Promise<void>;
    }
  ).process(
    event(OutboxEventTypes.sessionRevoked, {
      sessionId: "session-1",
    }),
  );

  assert.equal(updateData?.status, "PENDING");
  assert.equal(updateData?.processedAt, undefined);
  assert.ok(updateData?.nextAttemptAt instanceof Date);
  assert.equal(updateData?.lastError, "RealtimeServerUnavailableError");
});

test("outbox enqueue writes the supplied transaction client", async () => {
  let data: unknown;
  const client = {
    outboxEvent: {
      create: async (input: unknown) => {
        data = input;
        return {};
      },
    },
  };
  await new OutboxService().enqueue(client as never, {
    type: OutboxEventTypes.notificationCreated,
    aggregateType: "notification",
    aggregateId: "notification-1",
    payload: { notificationId: "notification-1", userId: "user-1" },
  });
  assert.match(JSON.stringify(data), /notification-1/);
});

test("push delivery is dispatched independently from realtime delivery", async () => {
  const calls: string[] = [];
  const dispatcher = new OutboxDispatcher(new ConversationRealtimePublisher(), {
    dispatchNotification: async (notificationId: string) => {
      calls.push(notificationId);
    },
  } as never);

  await dispatcher.dispatch(
    event(OutboxEventTypes.pushNotificationRequested, {
      notificationId: "notification-1",
    }),
  );

  assert.deepEqual(calls, ["notification-1"]);
});

test("missing push delivery remains retryable", async () => {
  const dispatcher = new OutboxDispatcher(new ConversationRealtimePublisher());

  await assert.rejects(
    () =>
      dispatcher.dispatch(
        event(OutboxEventTypes.pushNotificationRequested, {
          notificationId: "notification-1",
        }),
      ),
    (error: unknown) => {
      assert.equal((error as Error).name, "PushDeliveryUnavailable");
      return true;
    },
  );
});

test("dispatcher publishes durable chat and notification availability", async () => {
  const calls: Array<[string, string, unknown]> = [];
  const realtime = {
    dispatchMessageAvailable: async (id: string, payload: unknown) => {
      calls.push(["message", id, payload]);
    },
    dispatchActivityAvailable: async (
      id: string,
      payload: unknown,
      includeLifecycleEvent: boolean,
    ) => {
      calls.push(["activity", id, { payload, includeLifecycleEvent }]);
    },
    dispatchNotificationAvailable: async (id: string, payload: unknown) => {
      calls.push(["notification", id, payload]);
    },
    dispatchConversationAccessRevoked: async (id: string, payload: unknown) => {
      calls.push(["conversation-revoked", id, payload]);
    },
    dispatchUserSessionsRevoked: async (id: string) => {
      calls.push(["user-revoked", id, null]);
    },
    dispatchSessionRevoked: async (id: string) => {
      calls.push(["session-revoked", id, null]);
    },
  } as unknown as ConversationRealtimePublisher;
  const dispatcher = new OutboxDispatcher(realtime);

  await dispatcher.dispatch(
    event(OutboxEventTypes.conversationMessageAvailable, {
      conversationId: "conversation-1",
      messageId: "message-1",
    }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.conversationActivityAvailable, {
      conversationId: "conversation-1",
      activityKind: "EVENT",
      eventId: "event-1",
    }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.conversationAccessRevoked, {
      userId: "user-1",
      conversationIds: ["conversation-2", "conversation-1"],
    }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.userSessionsRevoked, {
      userId: "user-1",
    }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.sessionRevoked, {
      sessionId: "session-1",
    }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.notificationCreated, {
      notificationId: "notification-1",
      userId: "user-1",
    }),
  );

  assert.deepEqual(calls, [
    [
      "message",
      "conversation-1",
      { conversationId: "conversation-1", messageId: "message-1" },
    ],
    [
      "activity",
      "conversation-1",
      {
        payload: {
          conversationId: "conversation-1",
          activityKind: "EVENT",
          eventId: "event-1",
        },
        includeLifecycleEvent: true,
      },
    ],
    ["conversation-revoked", "user-1", ["conversation-1", "conversation-2"]],
    ["user-revoked", "user-1", null],
    ["session-revoked", "session-1", null],
    ["notification", "user-1", { notificationId: "notification-1" }],
  ]);
});

test("strict realtime dispatch surfaces adapter failures", async () => {
  const adapterFailure = new Error("adapter unavailable");
  adapterFailure.name = "AdapterUnavailableError";
  const realtime = new ConversationRealtimePublisher();
  realtime.attach({
    in: () => ({
      fetchSockets: async () => {
        throw adapterFailure;
      },
    }),
  } as never);
  const dispatcher = new OutboxDispatcher(realtime);

  await assert.rejects(
    () =>
      dispatcher.dispatch(
        event(OutboxEventTypes.userSessionsRevoked, {
          userId: "user-1",
        }),
      ),
    adapterFailure,
  );
});

test("strict revocation uses fetched sockets for leave and disconnect", async () => {
  const actions: string[] = [];
  const socket = {
    id: "socket-1",
    emit: (name: string, payload: { conversationId: string }) => {
      actions.push(`emit:${name}:${payload.conversationId}`);
    },
    leave: (room: string) => {
      actions.push(`leave:${room}`);
    },
    disconnect: (close: boolean) => {
      actions.push(`disconnect:${close}`);
    },
  };
  const realtime = new ConversationRealtimePublisher();
  realtime.attach({
    in: (room: string) => ({
      fetchSockets: async () => {
        actions.push(`fetch:${room}`);
        return [socket];
      },
    }),
  } as never);
  const dispatcher = new OutboxDispatcher(realtime);

  await dispatcher.dispatch(
    event(OutboxEventTypes.conversationAccessRevoked, {
      userId: "user-1",
      conversationIds: ["conversation-1"],
    }),
  );
  await dispatcher.dispatch(
    event(OutboxEventTypes.sessionRevoked, {
      sessionId: "session-1",
    }),
  );

  assert.deepEqual(actions, [
    "fetch:user:user-1",
    "emit:conversation:permission-revoked:conversation-1",
    "leave:conversation:conversation-1",
    "fetch:session:session-1",
    "disconnect:true",
  ]);
});

test("strict conversation revocation awaits a rejected socket leave", async () => {
  const leaveFailure = new Error("remote leave failed");
  leaveFailure.name = "RemoteLeaveError";
  const realtime = new ConversationRealtimePublisher();
  realtime.attach({
    in: () => ({
      fetchSockets: async () => [
        {
          id: "socket-1",
          emit: () => undefined,
          leave: async () => {
            throw leaveFailure;
          },
        },
      ],
    }),
  } as never);
  const dispatcher = new OutboxDispatcher(realtime);

  await assert.rejects(
    () =>
      dispatcher.dispatch(
        event(OutboxEventTypes.conversationAccessRevoked, {
          userId: "user-1",
          conversationIds: ["conversation-1"],
        }),
      ),
    leaveFailure,
  );
});

test("strict session revocation awaits a rejected socket disconnect", async () => {
  const disconnectFailure = new Error("remote disconnect failed");
  disconnectFailure.name = "RemoteDisconnectError";
  const realtime = new ConversationRealtimePublisher();
  realtime.attach({
    in: () => ({
      fetchSockets: async () => [
        {
          id: "socket-1",
          disconnect: async () => {
            throw disconnectFailure;
          },
        },
      ],
    }),
  } as never);
  const dispatcher = new OutboxDispatcher(realtime);

  await assert.rejects(
    () =>
      dispatcher.dispatch(
        event(OutboxEventTypes.sessionRevoked, {
          sessionId: "session-1",
        }),
      ),
    disconnectFailure,
  );
});

test("immediate realtime methods remain best-effort while unattached", () => {
  const realtime = new ConversationRealtimePublisher();

  assert.doesNotThrow(() => {
    realtime.message("conversation-1", {});
    realtime.read("conversation-1", {});
    realtime.event("conversation-1", {});
    realtime.activityAvailable("conversation-1", {});
    realtime.revokeConversationAccess("user-1", ["conversation-1"]);
    realtime.messageAvailable("conversation-1", {});
    realtime.notificationAvailable("user-1", {});
    realtime.disconnectUser("user-1");
    realtime.disconnectSession("session-1");
  });
});

test("outbox retry is bounded and failure storage is redacted", () => {
  assert.equal(outboxRetryDelayMs(1), 1_000);
  assert.equal(outboxRetryDelayMs(4), 8_000);
  assert.equal(outboxRetryDelayMs(100), 128_000);
  const secret = new Error("postgres://user:secret@db/private");
  assert.equal(outboxFailureCode(secret), "Error");
  assert.equal(outboxFailureCode(secret).includes("secret"), false);
});

test("outbox uses transactional inserts and cross-replica skip-locked claims", () => {
  const worker = readFileSync(
    join(process.cwd(), "src/platform/outbox/outbox.worker.ts"),
    "utf8",
  );
  const notifications = readFileSync(
    join(process.cwd(), "src/notifications/notifications.service.ts"),
    "utf8",
  );
  const conversations = readFileSync(
    join(process.cwd(), "src/conversations/conversations.service.ts"),
    "utf8",
  );
  const schema = readLivePrismaSchema();

  assert.match(worker, /FOR UPDATE SKIP LOCKED/);
  assert.match(worker, /status: terminal \? 'FAILED' : 'PENDING'/);
  assert.match(notifications, /\$transaction/);
  assert.match(notifications, /notificationCreated/);
  assert.match(conversations, /conversationMessageAvailable/);
  assert.match(schema, /model OutboxEvent/);
});

// RA-BE-179 (Q-45, D124): a failed event is no longer kept for ever; it goes
// 30 days after its last attempt (retention-periods.test.ts pins the days).
// Nothing else leaves: no pending or claimed event, and no event without an
// age cutoff.
test("outbox cleanup removes only old processed receipts and old failed events", async () => {
  let where: unknown;
  const scheduler = new OutboxCleanupScheduler({
    $transaction: async (operation: (client: unknown) => unknown) =>
      operation({
        $queryRaw: async () => [{ locked: true }],
        outboxEvent: {
          deleteMany: async (args: { where: unknown }) => {
            where = args.where;
            return { count: 3 };
          },
        },
      }),
  } as never);

  assert.equal(await scheduler.removeProcessedReceipts(), 3);
  const branches = (where as { OR: Array<Record<string, any>> }).OR;
  assert.deepEqual(
    branches.map((branch) => branch.status).sort(),
    ["FAILED", "PROCESSED"],
  );
  const processed = branches.find((branch) => branch.status === "PROCESSED")!;
  assert.deepEqual(Object.keys(processed).sort(), ["processedAt", "status"]);
  assert.ok(processed.processedAt.lt instanceof Date);
  const failed = branches.find((branch) => branch.status === "FAILED")!;
  assert.deepEqual(Object.keys(failed).sort(), ["status", "updatedAt"]);
  assert.ok(failed.updatedAt.lt instanceof Date);
  assert.equal(JSON.stringify(where).includes("PENDING"), false);
});

// RA-BE-190: the phones a push reached are kept on the outbox row, so its
// retry sends to the others only.
test("a push retry carries the installations already reached and sends only to the rest", async () => {
  const seen: Array<[string, readonly string[] | undefined]> = [];
  const dispatcher = new OutboxDispatcher(new ConversationRealtimePublisher(), {
    dispatchNotification: async (
      notificationId: string,
      delivered?: readonly string[],
    ) => {
      seen.push([notificationId, delivered]);
      const error = new Error("PushDeliveryRetryRequired") as Error & {
        deliveredInstallationIds: string[];
      };
      error.name = "PushDeliveryRetryRequired";
      error.deliveredInstallationIds = [...(delivered ?? []), "installation-new"];
      throw error;
    },
  } as never);

  await assert.rejects(
    () =>
      dispatcher.dispatch(
        event(OutboxEventTypes.pushNotificationRequested, {
          notificationId: "notification-1",
          pushDeliveredInstallationIds: ["installation-old"],
        }),
      ),
    (error: any) => {
      assert.equal(error.name, "PushDeliveryRetryRequired");
      assert.deepEqual(error.payloadPatch, {
        pushDeliveredInstallationIds: ["installation-old", "installation-new"],
      });
      return true;
    },
  );
  assert.deepEqual(seen, [["notification-1", ["installation-old"]]]);

  const written: any[] = [];
  const worker = new OutboxWorker(
    {
      outboxEvent: {
        updateMany: async ({ data }: any) => {
          written.push(data);
          return { count: 1 };
        },
      },
    } as never,
    dispatcher,
  );
  await (worker as any).process({
    ...event(OutboxEventTypes.pushNotificationRequested, {
      notificationId: "notification-1",
      heldThroughQuietHours: true,
    }),
    status: "PROCESSING",
    attemptCount: 1,
    lockedBy: (worker as any).workerId,
  });
  assert.equal(written[0].status, "PENDING");
  assert.deepEqual(written[0].payload, {
    notificationId: "notification-1",
    heldThroughQuietHours: true,
    pushDeliveredInstallationIds: ["installation-new"],
  });
});

// D139: Apple's revocation outlasts an outage of Apple, and its credential
// leaves the row once the event is done with, delivered or given up on.
function recordingWorker() {
  const written: any[] = [];
  const worker = new OutboxWorker(
    {
      outboxEvent: {
        updateMany: async ({ data }: any) => {
          written.push(data);
          return { count: 1 };
        },
      },
    } as never,
    new OutboxDispatcher(new ConversationRealtimePublisher()),
  );
  return { worker, written };
}

function appleRevocation(attemptCount: number, lockedBy: string): OutboxEvent {
  return {
    ...event(OutboxEventTypes.appleCredentialRevocationRequested, {
      encryptedCredential: sealAppleCredential("apple-refresh-token", appleTokenKey),
    }),
    attemptCount,
    lockedBy,
  };
}

const appleTokenKey = randomBytes(32);

test("D139: Apple's revocation is tried for hours, not minutes", () => {
  const type = OutboxEventTypes.appleCredentialRevocationRequested;
  assert.equal(outboxMaxAttempts(type), 16);
  assert.equal(outboxMaxAttempts(OutboxEventTypes.notificationCreated), 8);
  assert.equal(outboxRetryDelayMs(1, type), 60_000);
  assert.equal(outboxRetryDelayMs(2, type), 120_000);
  assert.equal(outboxRetryDelayMs(10, type), 6 * 60 * 60_000);
  assert.equal(outboxRetryDelayMs(100, type), 6 * 60 * 60_000);
  let waited = 0;
  for (let attempt = 1; attempt < outboxMaxAttempts(type); attempt += 1) {
    waited += outboxRetryDelayMs(attempt, type);
  }
  assert.ok(waited > 40 * 60 * 60_000, `about two days of tries (${waited / 3_600_000} hours)`);
  // Live deliveries keep their five minutes.
  assert.equal(outboxRetryDelayMs(100), 128_000);
});

test("D139: a failed Apple revocation keeps its credential for the retry, and drops it when given up on", async (t) => {
  // No Apple configuration: every try fails.
  for (const key of ["AUTH_APPLE_CLIENT_ID", "AUTH_APPLE_TOKEN_KEY"]) {
    const previous = process.env[key];
    delete process.env[key];
    t.after(() => {
      if (previous !== undefined) process.env[key] = previous;
    });
  }
  const { worker, written } = recordingWorker();
  const workerId = (worker as any).workerId;

  await (worker as any).process(appleRevocation(15, workerId));
  assert.equal(written[0].status, "PENDING");
  assert.equal(written[0].payload, undefined, "the payload is left as it is for the next try");
  assert.equal(
    written[0].nextAttemptAt.getTime() - Date.now() > 5 * 60 * 60_000,
    true,
    "the next try waits hours",
  );

  await (worker as any).process(appleRevocation(16, workerId));
  assert.equal(written[1].status, "FAILED");
  assert.deepEqual(written[1].payload, {});
});

test("D139: a delivered Apple revocation drops its credential", async (t) => {
  const signing = generateKeyPairSync("ec", { namedCurve: "prime256v1" });
  const environment: Record<string, string> = {
    AUTH_APPLE_CLIENT_ID: "com.aarast.aarastMobile",
    AUTH_APPLE_TEAM_ID: "TESTTEAMXX",
    AUTH_APPLE_KEY_ID: "TESTKEYXXX",
    AUTH_APPLE_TOKEN_KEY: appleTokenKey.toString("base64"),
    AUTH_APPLE_PRIVATE_KEY: String(signing.privateKey.export({ format: "pem", type: "pkcs8" })),
  };
  for (const [key, value] of Object.entries(environment)) {
    const previous = process.env[key];
    process.env[key] = value;
    t.after(() => {
      if (previous === undefined) delete process.env[key];
      else process.env[key] = previous;
    });
  }
  const revoked: string[] = [];
  t.mock.method(globalThis, "fetch", async (url: string, request: RequestInit) => {
    assert.equal(url, "https://appleid.apple.com/auth/revoke");
    revoked.push(new URLSearchParams(String(request.body)).get("token") ?? "");
    return new Response(null, { status: 200 });
  });
  const { worker, written } = recordingWorker();
  await (worker as any).process(appleRevocation(1, (worker as any).workerId));
  assert.deepEqual(revoked, ["apple-refresh-token"]);
  assert.equal(written[0].status, "PROCESSED");
  assert.deepEqual(written[0].payload, {});
});

test("D139: the Firebase erasure of the earlier build has no handler, and its rows are removed", () => {
  assert.equal(
    Object.values(OutboxEventTypes).includes("FIREBASE_GOOGLE_IDENTITY_ERASURE_REQUESTED" as never),
    false,
  );
  const migration = readFileSync(
    join(process.cwd(), "prisma/migrations/20261129120000_account_method_proof/migration.sql"),
    "utf8",
  );
  assert.match(
    migration,
    /DELETE FROM "OutboxEvent" WHERE "type" = 'FIREBASE_GOOGLE_IDENTITY_ERASURE_REQUESTED';/u,
  );
});
