import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import type { CallHandler, ExecutionContext } from "@nestjs/common";
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  InternalServerErrorException,
  NotFoundException,
  ServiceUnavailableException,
} from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { Observable, defer, firstValueFrom, from, of } from "rxjs";
import { WeddingPlanAssistantController } from "../src/dashboard/assistant/assistant.controller";
import {
  MESSAGES_PER_MINUTE,
  messageRateLimited,
} from "../src/conversations/conversation-policy";
import { ProviderReadService } from "../src/modules/marketplace/infrastructure/provider-read.service";
import { QuoteReadService } from "../src/modules/marketplace/infrastructure/quote-read.service";
import { PrismaService } from "../src/platform/database/prisma.service";
import { trackRequestCommits } from "../src/platform/database/request-commits";
import { runSerializableTransaction } from "../src/platform/database/serializable-transaction";
import { WeddingCostsService } from "../src/wedding-costs/wedding-costs.service";
import {
  IdempotencyInterceptor,
  requestFingerprint,
} from "../src/platform/idempotency/idempotency.interceptor";

const delay = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

type Row = {
  id: string;
  userId: string;
  key: string;
  method: string;
  path: string;
  requestHash: string;
  response: unknown;
  completedAt: Date | null;
  expiresAt: Date;
  createdAt: Date;
};

type TestResponse = {
  statusCode: number;
  status?: (code: number) => unknown;
  getHeader?: (name: string) => number | string | string[] | undefined;
  setHeader?: (name: string, value: number | string | string[]) => unknown;
};

const known = (code: string) =>
  new Prisma.PrismaClientKnownRequestError(code, {
    code,
    clientVersion: "test",
  });

const unwrap = (value: unknown): unknown =>
  value === Prisma.DbNull || value === Prisma.JsonNull ? null : value;

/**
 * In-memory stand-in for the IdempotencyKey table. `create` enforces the
 * unique `(userId,key)` index atomically — the has/set pair runs with no await
 * between them, so concurrent creates serialize exactly like Postgres does.
 */
class FakeIdempotencyStore {
  private readonly rows = new Map<string, Row>();
  private sequence = 0;
  private id(userId: string, key: string) {
    return `${userId}::${key}`;
  }

  row(userId: string, key: string): Row | undefined {
    return this.rows.get(this.id(userId, key));
  }

  expire(userId: string, key: string): void {
    const row = this.row(userId, key);
    if (row) row.expiresAt = new Date(Date.now() - 1_000);
  }

  private rowForWhere(where: any): Row | undefined {
    if (where.id) {
      return [...this.rows.values()].find((row) => row.id === where.id);
    }
    const { userId, key } = where.userId_key;
    return this.row(userId, key);
  }

  readonly idempotencyKey = {
    create: async ({ data }: { data: any }) => {
      const id = this.id(data.userId, data.key);
      if (this.rows.has(id)) throw known("P2002");
      const row = {
        id: `reservation-${++this.sequence}`,
        userId: data.userId,
        key: data.key,
        method: data.method,
        path: data.path,
        requestHash: data.requestHash,
        response: unwrap(data.response),
        completedAt: null,
        expiresAt: data.expiresAt,
        createdAt: new Date(),
      };
      this.rows.set(id, row);
      return data.select ? { id: row.id } : row;
    },
    findUnique: async ({ where }: { where: any }) => {
      const { userId, key } = where.userId_key;
      return this.rows.get(this.id(userId, key)) ?? null;
    },
    update: async ({ where, data }: { where: any; data: any }) => {
      const row = this.rowForWhere(where);
      if (!row) throw known("P2025");
      if ("response" in data) row.response = unwrap(data.response);
      if ("completedAt" in data) row.completedAt = data.completedAt;
      if ("expiresAt" in data) row.expiresAt = data.expiresAt;
      return row;
    },
    delete: async ({ where }: { where: any }) => {
      const row = this.rowForWhere(where);
      if (!row || !this.rows.delete(this.id(row.userId, row.key))) {
        throw known("P2025");
      }
      return row;
    },
    deleteMany: async ({ where }: { where: any }) => {
      const row = this.rowForWhere(where);
      if (!row) return { count: 0 };
      const cutoff = where.expiresAt?.lte as Date | undefined;
      if (cutoff && row.expiresAt.getTime() > cutoff.getTime()) {
        return { count: 0 };
      }
      this.rows.delete(this.id(row.userId, row.key));
      return { count: 1 };
    },
  };
}

/** A route with no idempotency metadata of its own. */
function unmarkedRouteHandler(): void {}
class UnmarkedController {}

const context = (
  userId: string,
  key: string | undefined,
  method = "POST",
  options: {
    body?: unknown;
    routePath?: string;
    originalUrl?: string;
    baseUrl?: string;
    response?: TestResponse;
    /** The route's handler, whose metadata the interceptor reads. */
    routeHandler?: (...args: never[]) => unknown;
  } = {},
): ExecutionContext =>
  ({
    getHandler: () => options.routeHandler ?? unmarkedRouteHandler,
    getClass: () => UnmarkedController,
    switchToHttp: () => ({
      getRequest: () => ({
        method,
        baseUrl: options.baseUrl,
        body: options.body,
        route: {
          path:
            options.routePath ??
            "/api/v1/wedding-plans/:weddingPlanId/costs",
        },
        originalUrl: options.originalUrl,
        headers: key ? { "x-client-request-id": key } : {},
        user: { id: userId },
      }),
      getResponse: () => options.response ?? { statusCode: 200 },
    }),
  }) as unknown as ExecutionContext;

const handler = (
  run: () => Observable<unknown>,
): CallHandler => ({ handle: run }) as CallHandler;

test("concurrent same-key requests execute the mutation exactly once", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  let executions = 0;
  const response = { id: "cost-1", totalAmount: "100.00" };
  const next = handler(() =>
    defer(() => {
      executions++;
      return from(delay(30).then(() => response));
    }),
  );

  const results = await Promise.all(
    Array.from({ length: 8 }, () =>
      firstValueFrom(interceptor.intercept(context("u1", "req-1"), next)),
    ),
  );

  assert.equal(executions, 1, "the mutation must run exactly once");
  for (const result of results) assert.deepEqual(result, response);
});

test("a later retry after completion replays instead of re-executing", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  let executions = 0;
  const response = { id: "commitment-9" };
  const next = handler(() =>
    defer(() => {
      executions++;
      return of(response);
    }),
  );

  const first = await firstValueFrom(
    interceptor.intercept(context("u1", "req-2"), next),
  );
  const replay = await firstValueFrom(
    interceptor.intercept(context("u1", "req-2"), next),
  );

  assert.equal(executions, 1);
  assert.deepEqual(first, response);
  assert.deepEqual(replay, response);
});

test("a replay restores the original HTTP status code with the response body", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const firstResponse = {
    statusCode: 202,
    status(code: number) {
      this.statusCode = code;
      return this;
    },
  };
  const replayResponse = {
    statusCode: 200,
    status(code: number) {
      this.statusCode = code;
      return this;
    },
  };
  const next = handler(() => {
    executions++;
    return of({ accepted: true });
  });

  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-status", "POST", { response: firstResponse }),
      next,
    ),
  );
  const replay = await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-status", "POST", { response: replayResponse }),
      next,
    ),
  );

  assert.equal(executions, 1);
  assert.deepEqual(replay, { accepted: true });
  assert.equal(replayResponse.statusCode, 202);
});

test("a replay restores safe representation headers but never session headers", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  const originalHeaders = new Map<string, number | string | string[]>([
    ["location", "/api/v1/costs/cost-1"],
    ["content-type", "application/json; charset=utf-8"],
    ["content-language", "ar"],
    ["set-cookie", "refresh=secret; HttpOnly"],
  ]);
  const replayHeaders = new Map<string, number | string | string[]>();
  const firstResponse: TestResponse = {
    statusCode: 201,
    getHeader: (name) => originalHeaders.get(name.toLowerCase()),
  };
  const replayResponse: TestResponse = {
    statusCode: 200,
    setHeader: (name, value) => replayHeaders.set(name.toLowerCase(), value),
  };
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({ id: "cost-1" });
  });

  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-safe-headers", "POST", { response: firstResponse }),
      next,
    ),
  );
  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-safe-headers", "POST", { response: replayResponse }),
      next,
    ),
  );

  assert.equal(executions, 1);
  assert.equal(replayResponse.statusCode, 201);
  assert.equal(replayHeaders.get("location"), "/api/v1/costs/cost-1");
  assert.equal(
    replayHeaders.get("content-type"),
    "application/json; charset=utf-8",
  );
  assert.equal(replayHeaders.get("content-language"), "ar");
  assert.equal(replayHeaders.has("set-cookie"), false);
});

test("signed upload presign responses bypass replay storage and stay fresh", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({ uploadUrl: `https://storage.example.test/signed-${executions}` });
  });
  const presignContext = () =>
    context("u1", "req-presign", "POST", {
      baseUrl: "/api/v1/media/uploads",
      routePath: "/presign",
      originalUrl: "/api/v1/media/uploads/presign",
    });

  const first = await firstValueFrom(
    interceptor.intercept(presignContext(), next),
  );
  const second = await firstValueFrom(
    interceptor.intercept(presignContext(), next),
  );

  assert.equal(executions, 2);
  assert.notDeepEqual(first, second);
  assert.equal(store.row("u1", "req-presign"), undefined);
});

test("one-time invite bearer responses bypass replay storage and are never persisted", async () => {
  for (const route of [
    {
      key: "req-invite-create",
      routePath: "/api/v1/wedding-plans/:weddingPlanId/invites",
      originalUrl: "/api/v1/wedding-plans/plan-1/invites",
    },
    {
      key: "req-invite-reissue",
      routePath:
        "/api/v1/wedding-plans/:weddingPlanId/invites/:inviteId/reissue",
      originalUrl:
        "/api/v1/wedding-plans/plan-1/invites/invite-1/reissue",
    },
  ]) {
    const store = new FakeIdempotencyStore();
    const interceptor = new IdempotencyInterceptor(store as any);
    let executions = 0;
    const next = handler(() => {
      executions++;
      return of({
        id: "invite-1",
        token: `raw-one-time-bearer-${executions}`,
      });
    });
    const inviteContext = () =>
      context("u1", route.key, "POST", {
        routePath: route.routePath,
        originalUrl: route.originalUrl,
      });

    const first = await firstValueFrom(
      interceptor.intercept(inviteContext(), next),
    );
    const second = await firstValueFrom(
      interceptor.intercept(inviteContext(), next),
    );

    assert.equal(executions, 2);
    assert.notDeepEqual(first, second);
    assert.equal(store.row("u1", route.key), undefined);
  }
});

// RA-BE-159: the phone sends `X-Client-Request-Id` with every request, and
// the assistant promises to keep no question or answer. Its generated text
// (money figures in it) must never become a replay row.
test("RA-BE-159: the assistant's generated answer is never stored for replay", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({
      kind: "BUDGET_SPLIT",
      answer: `وزّع 3000000 للقاعة (${executions})`,
      declined: false,
      marketDataAvailable: false,
      remainingToday: 5 - executions,
    });
  });
  const askContext = () =>
    context("u1", "req-assistant-ask", "POST", {
      body: { kind: "BUDGET_SPLIT" },
      routePath: "/api/v1/wedding-plans/:weddingPlanId/assistant/questions",
      originalUrl: "/api/v1/wedding-plans/plan-1/assistant/questions",
      routeHandler: WeddingPlanAssistantController.prototype.ask,
    });

  const first = await firstValueFrom(interceptor.intercept(askContext(), next));
  const second = await firstValueFrom(interceptor.intercept(askContext(), next));

  assert.equal(executions, 2, "each identical request asks again");
  assert.notDeepEqual(first, second);
  assert.equal(
    store.row("u1", "req-assistant-ask"),
    undefined,
    "no reservation and no body is persisted",
  );
});

test("expired signed URLs in durable mutation replays are never returned stale", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({
      id: "message-1",
      attachments: [
        {
          id: "attachment-1",
          url: "https://storage.example.test/private-expired-signature",
          expiresAt: new Date(Date.now() + 5_000).toISOString(),
        },
      ],
    });
  });

  const first = await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-message-signed-url", "POST", {
        baseUrl: "/api/v1/conversations",
        routePath: "/:id/messages",
        originalUrl: "/api/v1/conversations/conversation-1/messages",
      }),
      next,
    ),
  );
  const replay = await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-message-signed-url", "POST", {
        baseUrl: "/api/v1/conversations",
        routePath: "/:id/messages",
        originalUrl: "/api/v1/conversations/conversation-1/messages",
      }),
      next,
    ),
  );

  assert.equal(executions, 1);
  assert.equal((first as any).attachments[0].url.length > 0, true);
  assert.equal((replay as any).attachments[0].id, "attachment-1");
  assert.equal((replay as any).attachments[0].url, "");
});

test("canonical request fingerprints ignore JSON and query key ordering", () => {
  const first = requestFingerprint({
    method: "POST",
    originalUrl:
      "/api/v1/wedding-plans/p1/costs?currency=YER&status=OPEN",
    body: { amount: 100, metadata: { note: "x", category: "hall" } },
  });
  const reordered = requestFingerprint({
    method: "POST",
    originalUrl:
      "/api/v1/wedding-plans/p1/costs?status=OPEN&currency=YER",
    body: { metadata: { category: "hall", note: "x" }, amount: 100 },
  });

  assert.equal(first, reordered);
  assert.match(first, /^[a-f0-9]{64}$/);
});

test("reusing a live key for a different body is rejected with 409", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({ id: `cost-${executions}` });
  });

  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-bound-body", "POST", { body: { amount: 100 } }),
      next,
    ),
  );

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-bound-body", "POST", { body: { amount: 200 } }),
          next,
        ),
      ),
    (error: unknown) => error instanceof ConflictException,
  );
  assert.equal(executions, 1);
});

test("reusing a key for a different concrete route target is rejected", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({ accepted: true });
  });
  const route = "/invites/:token/accept";

  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-bound-target", "POST", {
        routePath: route,
        originalUrl: "/invites/token-a/accept",
      }),
      next,
    ),
  );
  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-bound-target", "POST", {
            routePath: route,
            originalUrl: "/invites/token-b/accept",
          }),
          next,
        ),
      ),
    (error: unknown) => error instanceof ConflictException,
  );
  assert.equal(executions, 1);
});

test("an expired completed key can be safely reused", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({ execution: executions });
  });

  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-expired", "POST", { body: { amount: 100 } }),
      next,
    ),
  );
  const firstReservationId = store.row("u1", "req-expired")?.id;
  store.expire("u1", "req-expired");
  const result = await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-expired", "POST", { body: { amount: 200 } }),
      next,
    ),
  );

  assert.deepEqual(result, { execution: 2 });
  assert.equal(executions, 2);
  assert.notEqual(store.row("u1", "req-expired")?.id, firstReservationId);
});

test("a completed response receives a finite replay expiry", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-expiry"),
      handler(() => of({ ok: true })),
    ),
  );

  const row = store.row("u1", "req-expiry");
  assert.ok(row?.completedAt);
  assert.ok(row.expiresAt.getTime() > Date.now() + 6 * 24 * 60 * 60 * 1_000);
  assert.ok(row.expiresAt.getTime() < Date.now() + 8 * 24 * 60 * 60 * 1_000);
});

test("a validation 4xx releases the reservation for a corrected retry", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  let attempts = 0;
  const next = handler(() =>
    defer(() => {
      attempts++;
      if (attempts === 1) {
        return from(Promise.reject(new BadRequestException("invalid input")));
      }
      return of({ id: "ok" });
    }),
  );

  await assert.rejects(
    () => firstValueFrom(interceptor.intercept(context("u1", "req-3"), next)),
    (error: unknown) => error instanceof BadRequestException,
  );

  // The reservation was released, so the retry runs the work rather than
  // replaying the failure or stalling on a pending row.
  const retried = await firstValueFrom(
    interceptor.intercept(context("u1", "req-3"), next),
  );
  assert.equal(attempts, 2);
  assert.deepEqual(retried, { id: "ok" });
});

test("an unknown handler error releases the reservation when nothing committed", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  (interceptor as any).delay = async () => {};
  let executions = 0;
  const next = handler(() => {
    executions++;
    return executions === 1
      ? from(Promise.reject(new Error("unexpected failure")))
      : of({ id: "fresh" });
  });

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(context("u1", "req-unknown-error"), next),
      ),
    /unexpected failure/,
  );
  assert.equal(store.row("u1", "req-unknown-error"), undefined);

  const retried = await firstValueFrom(
    interceptor.intercept(context("u1", "req-unknown-error"), next),
  );
  assert.equal(executions, 2);
  assert.deepEqual(retried, { id: "fresh" });
});

test("a 5xx handler error releases the reservation when nothing committed", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-5xx-error"),
          handler(() =>
            from(Promise.reject(new InternalServerErrorException("failed"))),
          ),
        ),
      ),
    (error: unknown) => error instanceof InternalServerErrorException,
  );

  assert.equal(store.row("u1", "req-5xx-error"), undefined);
});

test("RA-BE-143: a 4xx raised inside the transaction releases the reservation", async () => {
  // The 409 BUDGET_CHANGED_ELSEWHERE, a 403 and a 404 are all thrown after the
  // handler began its transaction, which rolled back with them.
  const refusals = [
    new ConflictException({ code: "BUDGET_CHANGED_ELSEWHERE" }),
    new ForbiddenException(),
    new NotFoundException(),
  ];
  for (const [index, refusal] of refusals.entries()) {
    const store = new FakeIdempotencyStore();
    const interceptor = new IdempotencyInterceptor(store as any);
    (interceptor as any).delay = async () => {};
    const key = `req-4xx-${index}`;
    let executions = 0;
    const next = handler(() => {
      executions++;
      return executions === 1
        ? from(Promise.reject(refusal))
        : of({ id: "fresh" });
    });

    await assert.rejects(
      () => firstValueFrom(interceptor.intercept(context("u1", key), next)),
      (error: unknown) => error === refusal,
    );
    const retried = await firstValueFrom(
      interceptor.intercept(context("u1", key), next),
    );
    assert.equal(executions, 2, `${refusal.getStatus()}: the retry ran fresh`);
    assert.deepEqual(retried, { id: "fresh" });
  }
});

test("RA-BE-167: the 31st message in a minute takes a 429, and the same id after the window is sent", async () => {
  // The chat send counts the sender's messages of the last minute inside its
  // serializable transaction and throws the 429 from there
  // (`conversations.service.ts`). The send is modelled here: the same
  // `runSerializableTransaction` over a client whose transaction rolls back
  // when its work throws, the count, and the real 429 of
  // `conversation-policy.ts`. The phone's queue waits out the 429 and sends
  // again with the same `X-Client-Request-Id`.
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  (interceptor as any).delay = async () => {};
  let now = Date.parse("2026-11-24T10:00:00.000Z");
  const sentAt: number[] = [];
  const chat = transactionalClient();
  const send = (body: string) =>
    handler(() =>
      defer(() =>
        runSerializableTransaction(chat.client as any, async () => {
          if (
            sentAt.filter((at) => now - at < 60_000).length >=
            MESSAGES_PER_MINUTE
          ) {
            throw messageRateLimited();
          }
          sentAt.push(now);
          return { id: `message-${sentAt.length}`, body };
        }),
      ),
    );
  const sendWithKey = (key: string) =>
    firstValueFrom(
      interceptor.intercept(
        context("u1", key, "POST", {
          routePath: "/api/v1/conversations/:conversationId/messages",
          body: { body: key },
        }),
        send(key),
      ),
    );

  for (let index = 1; index <= MESSAGES_PER_MINUTE; index++) {
    await sendWithKey(`message-key-${index}`);
  }
  const lastKey = `message-key-${MESSAGES_PER_MINUTE + 1}`;
  await assert.rejects(
    () => sendWithKey(lastKey),
    (error: unknown) =>
      error instanceof HttpException &&
      error.getStatus() === HttpStatus.TOO_MANY_REQUESTS,
  );
  assert.equal(store.row("u1", lastKey), undefined, "the 429 kept no reservation");

  now += 61_000;
  const sent = await sendWithKey(lastKey);

  assert.deepEqual(sent, {
    id: `message-${MESSAGES_PER_MINUTE + 1}`,
    body: lastKey,
  });
  assert.ok(store.row("u1", lastKey)?.completedAt, "the 2xx is stored for replay");
});

test("a response that is not a 2xx is never stored for replay", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const refusedResponse = { statusCode: 409 };
  const next = handler(() => {
    executions++;
    return of({ refused: executions });
  });

  await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-non-2xx", "POST", { response: refusedResponse }),
      next,
    ),
  );
  assert.equal(store.row("u1", "req-non-2xx"), undefined);

  const retried = await firstValueFrom(
    interceptor.intercept(context("u1", "req-non-2xx"), next),
  );
  assert.equal(executions, 2);
  assert.deepEqual(retried, { refused: 2 });
  assert.ok(store.row("u1", "req-non-2xx")?.completedAt);
});

test("Prisma P2034 rollback releases the reservation for a safe retry", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let attempts = 0;
  const next = handler(() => {
    attempts++;
    return attempts === 1
      ? from(Promise.reject(known("P2034")))
      : of({ retried: true });
  });

  await assert.rejects(() =>
    firstValueFrom(
      interceptor.intercept(context("u1", "req-prisma-rollback"), next),
    ),
  );
  const retried = await firstValueFrom(
    interceptor.intercept(context("u1", "req-prisma-rollback"), next),
  );

  assert.equal(attempts, 2);
  assert.deepEqual(retried, { retried: true });
});

test("a Prisma transaction API failure releases the reservation when nothing committed", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  await assert.rejects(() =>
    firstValueFrom(
      interceptor.intercept(
        context("u1", "req-prisma-transaction-api"),
        handler(() => from(Promise.reject(known("P2028")))),
      ),
    ),
  );

  assert.equal(store.row("u1", "req-prisma-transaction-api"), undefined);
});

/**
 * A client whose interactive transaction commits when its work resolves and
 * rolls back when it throws, as Prisma's does.
 */
function transactionalClient() {
  let commits = 0;
  return {
    client: {
      $transaction: async (work: (tx: unknown) => Promise<unknown>) => {
        const result = await work({});
        commits += 1;
        return result;
      },
    },
    commits: () => commits,
  };
}

/** A handler that commits a transaction, then fails with `failure`. */
const commitThenFail = (failure: unknown, executions: { count: number }) =>
  handler(() =>
    defer(async () => {
      executions.count += 1;
      await runSerializableTransaction(
        transactionalClient().client as any,
        async () => ({ committed: true }),
      );
      throw failure;
    }),
  );

test("an unknown handler error retains an ambiguous reservation", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  (interceptor as any).delay = async () => {};
  const executions = { count: 0 };

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-unknown-error-committed"),
          commitThenFail(new Error("ambiguous failure"), executions),
        ),
      ),
    /ambiguous failure/,
  );
  const reservationId = store.row("u1", "req-unknown-error-committed")?.id;
  assert.ok(reservationId);

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-unknown-error-committed"),
          handler(() => {
            executions.count += 1;
            return of({ duplicated: true });
          }),
        ),
      ),
    (error: unknown) => error instanceof ServiceUnavailableException,
  );
  assert.equal(executions.count, 1);
  assert.equal(store.row("u1", "req-unknown-error-committed")?.id, reservationId);
});

test("a 5xx handler error retains an ambiguous reservation", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-5xx-error-committed"),
          commitThenFail(new InternalServerErrorException("failed"), {
            count: 0,
          }),
        ),
      ),
    (error: unknown) => error instanceof InternalServerErrorException,
  );

  assert.ok(store.row("u1", "req-5xx-error-committed"));
});

test("an ambiguous Prisma transaction API failure retains the reservation", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  await assert.rejects(() =>
    firstValueFrom(
      interceptor.intercept(
        context("u1", "req-prisma-ambiguous"),
        commitThenFail(known("P2028"), { count: 0 }),
      ),
    ),
  );

  assert.ok(store.row("u1", "req-prisma-ambiguous"));
});

test("a 4xx after a commit still releases: a refusal rolled back its own transaction", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  await assert.rejects(() =>
    firstValueFrom(
      interceptor.intercept(
        context("u1", "req-4xx-committed"),
        commitThenFail(new ConflictException(), { count: 0 }),
      ),
    ),
  );

  assert.equal(store.row("u1", "req-4xx-committed"), undefined);
});

test("a 5xx answer returned after a commit is neither stored nor released", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  const answer = await firstValueFrom(
    interceptor.intercept(
      context("u1", "req-5xx-answer", "POST", {
        response: { statusCode: 502 },
      }),
      handler(() =>
        defer(() =>
          runSerializableTransaction(
            transactionalClient().client as any,
            async () => ({ upstream: "failed" }),
          ),
        ),
      ),
    ),
  );

  assert.deepEqual(answer, { upstream: "failed" });
  const row = store.row("u1", "req-5xx-answer");
  assert.ok(row);
  assert.equal(row.completedAt, null);
});

test("a release that fails is logged and the handler's own error is rethrown", async () => {
  const logged: string[] = [];
  const interceptor = new IdempotencyInterceptor({
    idempotencyKey: {
      create: async () => ({ id: "reservation-release-failure" }),
      delete: async () => {
        throw new Error("database unavailable");
      },
    },
  } as any);
  (interceptor as any).logger = {
    error: (message: string) => logged.push(message),
  };
  const refusal = new ConflictException({ code: "BUDGET_CHANGED_ELSEWHERE" });

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-release-failure"),
          handler(() => from(Promise.reject(refusal))),
        ),
      ),
    (error: unknown) => error === refusal,
  );
  assert.equal(logged.length, 1);
  assert.match(logged[0]!, /reservation-release-failure/);
});

test("RA-BE-143: createCost commits, fails presenting the cost, and the retry creates no second cost", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  (interceptor as any).delay = async () => {};
  const now = new Date("2026-11-24T10:00:00.000Z");
  const created: Array<Record<string, unknown>> = [];
  const tx = {
    weddingCost: {
      create: async ({ data }: { data: Record<string, unknown> }) => {
        const cost = {
          id: `cost-${created.length + 1}`,
          ...data,
          agreementDate: data.agreementDate ?? null,
          createdAt: now,
          updatedAt: now,
        };
        created.push(cost);
        return cost;
      },
      findUniqueOrThrow: async ({ where }: { where: { id: string } }) =>
        created.find((cost) => cost.id === where.id),
    },
  };
  // The real `runSerializableTransaction` commits through this client.
  const service = new WeddingCostsService(
    {
      $transaction: async (work: (client: unknown) => Promise<unknown>) =>
        work(tx),
    } as any,
    {
      assertMoneyManageableInTransaction: async () => ({
        isOwner: true,
        sharedMember: null,
        plan: { id: "plan-1", ownerUserId: "owner-1", currency: "YER" },
      }),
    } as any,
    new ProviderReadService(),
    new QuoteReadService(),
  );
  // The checks around the insert pass.
  Object.assign(service as any, {
    lockCounterpartyReferences: async () => undefined,
    assertScopedCategoryInTransaction: async () => undefined,
    assertCategory: async () => undefined,
    normalizeCounterparty: async () => ({
      providerId: null,
      quoteOfferId: null,
      partyName: null,
      partyPhone: null,
    }),
    recordMoneyEvent: async () => undefined,
    syncItemTasks: async () => undefined,
    // Presenting the committed cost reads the provider names; that read fails.
    providerNamesFor: async () => {
      throw new Error("connection reset while presenting the cost");
    },
  });
  const createCost = () =>
    firstValueFrom(
      interceptor.intercept(
        context("owner-1", "req-create-cost", "POST", {
          routePath: "/api/v1/wedding-plans/:weddingPlanId/costs",
          body: { title: "Hall", totalAmount: "1000" },
        }),
        handler(() =>
          defer(() =>
            service.createCost({ id: "owner-1" } as any, "plan-1", {
              budgetCategoryId: "category-1",
              title: "Hall",
              totalAmount: "1000",
            } as any),
          ),
        ),
      ),
    );

  await assert.rejects(createCost, /connection reset while presenting the cost/);
  assert.equal(created.length, 1, "the cost committed before the failure");
  assert.equal(store.row("owner-1", "req-create-cost")?.completedAt, null);

  await assert.rejects(
    createCost,
    (error: unknown) => error instanceof ServiceUnavailableException,
  );
  assert.equal(created.length, 1, "the retry created no second cost");
});

test("a direct PrismaService transaction is recorded as the request's commit", async () => {
  const base = Object.getPrototypeOf(PrismaService.prototype) as {
    $transaction: (...args: unknown[]) => Promise<unknown>;
  };
  const original = base.$transaction;
  let outcome: "commit" | "rollback" = "commit";
  base.$transaction = async () => {
    if (outcome === "rollback") throw known("P2034");
    return "committed";
  };
  try {
    const recorded = async () => {
      const record = { committed: false };
      await trackRequestCommits(record, () =>
        PrismaService.prototype.$transaction
          .call({}, async () => "work")
          .catch(() => undefined),
      );
      return record.committed;
    };
    assert.equal(await recorded(), true);
    outcome = "rollback";
    assert.equal(await recorded(), false);
  } finally {
    base.$transaction = original;
  }
});

test("requests without a key or user, and non-mutating methods, are passed through", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  let executions = 0;
  const next = handler(() =>
    defer(() => {
      executions++;
      return of({ ok: true });
    }),
  );

  // No idempotency header.
  await firstValueFrom(
    interceptor.intercept(context("u1", undefined), next),
  );
  // GET is never guarded even with a key.
  await firstValueFrom(
    interceptor.intercept(context("u1", "req-4", "GET"), next),
  );

  assert.equal(executions, 2);
});

test("unsafe client ids are ignored instead of stored as idempotency keys", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  let executions = 0;
  const next = handler(() => {
    executions++;
    return of({ ok: true });
  });

  await firstValueFrom(
    interceptor.intercept(context("u1", "safe\nforged-log-line"), next),
  );
  await firstValueFrom(
    interceptor.intercept(context("u1", "safe\nforged-log-line"), next),
  );

  assert.equal(executions, 2);
});

test("idempotency rows store route templates instead of invite bearer tokens", async () => {
  let storedPath = "";
  let storedHash = "";
  const interceptor = new IdempotencyInterceptor({
    idempotencyKey: {
      create: async ({ data }: { data: { path: string; requestHash: string } }) => {
        storedPath = data.path;
        storedHash = data.requestHash;
        return { id: "reservation-safe-path" };
      },
      update: async () => ({}),
    },
  } as any);
  const inviteContext = {
    getHandler: () => unmarkedRouteHandler,
    getClass: () => UnmarkedController,
    switchToHttp: () => ({
      getRequest: () => ({
        method: "POST",
        baseUrl: "/api/v1",
        route: { path: "/invites/:token/accept" },
        originalUrl: "/api/v1/invites/raw-bearer-secret/accept",
        headers: { "x-client-request-id": "req-safe-1" },
        user: { id: "u1" },
      }),
      getResponse: () => ({ statusCode: 201 }),
    }),
  } as unknown as ExecutionContext;

  await firstValueFrom(
    interceptor.intercept(inviteContext, handler(() => of({ accepted: true }))),
  );

  assert.equal(storedPath, "/api/v1/invites/:token/accept");
  assert.equal(storedPath.includes("raw-bearer-secret"), false);
  assert.match(storedHash, /^[a-f0-9]{64}$/);
  assert.equal(storedHash.includes("raw-bearer-secret"), false);
});

test("a handler still returns its response when its reservation row vanished mid-flight", async () => {
  // Account deletion removes this user's idempotency keys inside the same
  // request, so complete() hits P2025 — the response must still be served.
  const interceptor = new IdempotencyInterceptor({
    idempotencyKey: {
      create: async () => ({ id: "reservation-deleted-account" }),
      update: async () => {
        throw known("P2025");
      },
    },
  } as any);
  const response = { deleted: true };
  const next = handler(() => of(response));

  const result = await firstValueFrom(
    interceptor.intercept(context("u1", "req-6"), next),
  );
  assert.deepEqual(result, response);
});

test("a response-store failure retains the reservation instead of risking duplicate work", async () => {
  let releaseCalls = 0;
  const interceptor = new IdempotencyInterceptor({
    idempotencyKey: {
      create: async () => ({ id: "reservation-store-failure" }),
      update: async () => {
        throw new Error("response store unavailable");
      },
      delete: async () => {
        releaseCalls++;
      },
    },
  } as any);
  let executions = 0;

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-store-failure"),
          handler(() => {
            executions++;
            return of({ committed: true });
          }),
        ),
      ),
    /response store unavailable/,
  );

  assert.equal(executions, 1);
  assert.equal(releaseCalls, 0);
});

test("an expired in-flight reservation is never deleted or re-executed", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  (interceptor as any).delay = async () => {};

  await store.idempotencyKey.create({
    data: {
      userId: "u1",
      key: "req-ambiguous-expired",
      method: "POST",
      path: "/api/v1/wedding-plans/:weddingPlanId/costs",
      requestHash: requestFingerprint({
        method: "POST",
        route: { path: "/api/v1/wedding-plans/:weddingPlanId/costs" },
      }),
      expiresAt: new Date(Date.now() - 60_000),
      response: Prisma.DbNull,
    },
  });
  const reservationId = store.row("u1", "req-ambiguous-expired")?.id;
  let executions = 0;

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-ambiguous-expired"),
          handler(() => {
            executions++;
            return of({ duplicated: true });
          }),
        ),
      ),
    (error: unknown) => error instanceof ServiceUnavailableException,
  );

  assert.equal(executions, 0);
  assert.equal(store.row("u1", "req-ambiguous-expired")?.id, reservationId);
  assert.equal(store.row("u1", "req-ambiguous-expired")?.completedAt, null);
});

test("an in-flight owner that never completes fails with a retryable 503", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);

  // Pre-seed a reserved-but-never-completed row (as a crashed owner would
  // leave behind), so the loser exhausts its poll budget.
  await store.idempotencyKey.create({
    data: {
      userId: "u1",
      key: "req-5",
      method: "POST",
      path: "/api/v1/wedding-plans/:weddingPlanId/costs",
      requestHash: requestFingerprint({
        method: "POST",
        route: { path: "/api/v1/wedding-plans/:weddingPlanId/costs" },
      }),
      expiresAt: new Date(Date.now() + 60 * 60 * 1_000),
      response: Prisma.DbNull,
    },
  });

  const next = handler(() => of({ id: "never" }));

  await assert.rejects(
    () => firstValueFrom(interceptor.intercept(context("u1", "req-5"), next)),
    (error: unknown) => error instanceof ServiceUnavailableException,
  );
});

test("C-1: a committed 5xx resent after the in-flight window is a coded 409 the phone shows", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  const executions = { count: 0 };

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-committed-5xx-stuck"),
          commitThenFail(new InternalServerErrorException("failed"), executions),
        ),
      ),
    (error: unknown) => error instanceof InternalServerErrorException,
  );
  const row = store.row("u1", "req-committed-5xx-stuck");
  assert.ok(row);
  // The phone resends more than two minutes after the first try: no request
  // the server runs lasts that long, so the reservation is no request in
  // flight and its outcome is unknown.
  row.createdAt = new Date(Date.now() - (2 * 60 + 1) * 1_000);

  let refusal: unknown;
  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-committed-5xx-stuck"),
          handler(() => {
            executions.count += 1;
            return of({ duplicated: true });
          }),
        ),
      ),
    (error: unknown) => {
      refusal = error;
      return error instanceof ConflictException;
    },
  );
  const answer = (refusal as ConflictException).getResponse() as Record<
    string,
    unknown
  >;
  assert.equal((refusal as ConflictException).getStatus(), 409);
  assert.equal(answer.code, "IDEMPOTENCY_OUTCOME_UNKNOWN");
  assert.equal(
    answer.message,
    "لا نعرف إن كان هذا التعديل قد حُفظ. يلزم التحقق منه، وإعادته إن لم يُحفظ.",
  );
  assert.equal(executions.count, 1, "the resend did not run the work again");
  assert.equal(
    store.row("u1", "req-committed-5xx-stuck")?.id,
    row.id,
    "the reservation stays for reconciliation",
  );
});

test("C-1: a committed 5xx resent within the in-flight window is still the retryable 503", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  (interceptor as any).delay = async () => {};
  const executions = { count: 0 };

  await assert.rejects(() =>
    firstValueFrom(
      interceptor.intercept(
        context("u1", "req-committed-5xx-young"),
        commitThenFail(new InternalServerErrorException("failed"), executions),
      ),
    ),
  );

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-committed-5xx-young"),
          handler(() => {
            executions.count += 1;
            return of({ duplicated: true });
          }),
        ),
      ),
    (error: unknown) => error instanceof ServiceUnavailableException,
  );
  assert.equal(executions.count, 1);
});

test("C-1: a resend 10 s after a first try still unanswered is the retryable 503, not a refusal", async () => {
  const store = new FakeIdempotencyStore();
  const interceptor = new IdempotencyInterceptor(store as any);
  (interceptor as any).delay = async () => {};

  // The first try is still running on the server (a slow transaction) when
  // the phone gives up after its 12 s receive timeout and sends again; the
  // first try may still land, so the resend must wait, not be refused.
  await store.idempotencyKey.create({
    data: {
      userId: "u1",
      key: "req-slow-in-flight",
      method: "POST",
      path: "/api/v1/wedding-plans/:weddingPlanId/costs",
      requestHash: requestFingerprint({
        method: "POST",
        route: { path: "/api/v1/wedding-plans/:weddingPlanId/costs" },
      }),
      expiresAt: new Date(Date.now() + 60 * 60 * 1_000),
      response: Prisma.DbNull,
    },
  });
  store.row("u1", "req-slow-in-flight")!.createdAt = new Date(Date.now() - 10_000);
  let executions = 0;

  await assert.rejects(
    () =>
      firstValueFrom(
        interceptor.intercept(
          context("u1", "req-slow-in-flight"),
          handler(() => {
            executions += 1;
            return of({ duplicated: true });
          }),
        ),
      ),
    (error: unknown) => error instanceof ServiceUnavailableException,
  );
  assert.equal(executions, 0);
});
