import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import { generateKeyPairSync, randomBytes } from "node:crypto";
import { exportJWK, SignJWT } from "jose";
import { OAuth2Client } from "google-auth-library";
import { authService, signInNotices } from "./support/owner-ports";
import { openAppleCredential, sealAppleCredential } from "../src/platform/account-credentials/apple-credential";
import { OutboxEventTypes } from "../src/platform/outbox/outbox.constants";
import { plainToInstance } from "class-transformer";
import { validate } from "class-validator";
import { AccountMethodConfirmDto } from "../src/modules/identity/api/auth-dto/account-methods.dto";
import { AuthController } from "../src/modules/identity/api/auth.controller";

// D139: AuthService's Google and Apple paths, with the providers' real
// checks (google-auth-library and jose against keys the test signs with) and
// a database that answers only the rows each path reads. The same paths by
// email and by number run against PostgreSQL in the identity smoke
// (`scripts/smoke/phase1-identity-smoke.ts`).

process.env.JWT_SECRET ??= "k3Jq9vX2mP7rT4wZ8nB5cL1dF6hG0sYaQe";

function withEnvironment(t: { after: (fn: () => void) => void }, values: Record<string, string>) {
  for (const [key, value] of Object.entries(values)) {
    const previous = process.env[key];
    process.env[key] = value;
    t.after(() => {
      if (previous === undefined) delete process.env[key];
      else process.env[key] = previous;
    });
  }
}

const googleClientId = "aarast-server.apps.googleusercontent.com";
const googleKeys = generateKeyPairSync("rsa", { modulusLength: 2048 });

function googleToken(subject: string, email: string) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({
    iss: "https://accounts.google.com", aud: googleClientId, sub: subject,
    iat: now, exp: now + 600, email, email_verified: true,
  }).setProtectedHeader({ alg: "RS256", kid: "test-google-key" }).sign(googleKeys.privateKey);
}

function trustGoogle(t: any) {
  withEnvironment(t, { AUTH_GOOGLE_CLIENT_IDS: googleClientId });
  const certificate = String(googleKeys.publicKey.export({ format: "pem", type: "spki" }));
  return t.mock.method(
    OAuth2Client.prototype,
    "getFederatedSignonCertsAsync",
    async () => ({ certs: { "test-google-key": certificate }, format: "PEM" }) as never,
  );
}

function account(overrides: Record<string, unknown> = {}) {
  const now = new Date();
  return {
    id: "user-1", name: "سارة", role: "USER", status: "ACTIVE",
    phone: null, phoneVerifiedAt: null, email: null,
    googleSubject: null, appleSubject: null, appleRevocationCredential: null, loginEmail: null,
    appAccountActivatedAt: now, deletionScheduledFor: null, deletionRequestedAt: null,
    ...overrides,
  };
}

/**
 * A database of [users] that answers the reads of these paths: a user by
 * id or by a sign-in method, a recent session, the lifecycle lock; every
 * write is recorded and, for a user, applied.
 */
function database(users: Array<ReturnType<typeof account>>, options: { recentSession?: boolean } = {}) {
  const writes: Array<{ table: string; action: string; args: any }> = [];
  const byWhere = (where: Record<string, unknown>) =>
    users.find((user) => Object.entries(where).every(([key, value]) => (user as any)[key] === value)) ?? null;
  const tx: any = {
    $queryRaw: async () => users.map((user) => ({ id: user.id, status: user.status, deletionPending: false })),
    user: {
      findUnique: async ({ where }: any) => byWhere(where),
      findUniqueOrThrow: async ({ where }: any) => byWhere(where) ?? Promise.reject(new Error("no user")),
      create: async (args: any) => {
        writes.push({ table: "user", action: "create", args });
        return { ...account(), id: "created", ...args.data };
      },
      update: async (args: any) => {
        writes.push({ table: "user", action: "update", args });
        const user = byWhere(args.where);
        Object.assign(user ?? {}, args.data);
        return user;
      },
    },
    refreshToken: {
      // The recency query: a sign-in of the last 10 minutes, unless told otherwise.
      findFirst: async () => (options.recentSession === false ? null : { id: "session-1" }),
      create: async (args: any) => (writes.push({ table: "refreshToken", action: "create", args }), { id: "session-2" }),
      updateMany: async (args: any) => (writes.push({ table: "refreshToken", action: "updateMany", args }), { count: 1 }),
    },
    outboxEvent: {
      create: async (args: any) => (writes.push({ table: "outboxEvent", action: "create", args }), {}),
    },
  };
  const prisma = { ...tx, $transaction: async (operation: (client: unknown) => unknown) => operation(tx) };
  return { prisma, writes };
}

function service(prisma: unknown) {
  return authService(
    prisma,
    { sign: () => "access-token" },
    {},
    {},
    { disconnectSession: () => undefined, disconnectUser: () => undefined },
  );
}

const session = (id = "user-1") => ({ id, sessionScope: "application", sessionId: "session-1" }) as any;

function refusedWith(status: number, code: string) {
  return (error: any) => {
    assert.equal(error.getStatus(), status, error.message);
    assert.equal(error.getResponse().code, code);
    return true;
  };
}

test("D139 (2): a Google sign-in whose verified Gmail belongs to an account is not merged into a new one", async (t) => {
  trustGoogle(t);
  const { prisma, writes } = database([account({ id: "bride", loginEmail: "bride.wedding@gmail.com" })]);
  await assert.rejects(
    service(prisma).signInWithAccountProvider({
      provider: "google",
      credential: await googleToken("google-new", "Bride.Wedding@gmail.com"),
    }),
    refusedWith(409, "AUTH_LINK_FROM_EMAIL"),
  );
  assert.deepEqual(writes.filter((write) => write.table === "user"), [], "no account is created");
});

test("D139 (5): Google is not linked to an account with a number without the number's code, and is not even checked", async (t) => {
  const certificates = trustGoogle(t);
  const { prisma, writes } = database([
    account({ phone: "+967777123456", phoneVerifiedAt: new Date(), loginEmail: "groom@example.test" }),
  ]);
  await assert.rejects(
    service(prisma).linkAccountProvider(session(), {
      provider: "google",
      credential: await googleToken("google-groom", "groom@gmail.com"),
    }),
    refusedWith(403, "ACCOUNT_METHOD_PROOF_REQUIRED"),
  );
  assert.equal(certificates.mock.callCount(), 0);
  assert.deepEqual(writes, []);
});

// Apple's two endpoints as the server calls them, with the test's keys.
const appleIdTokenKeys = generateKeyPairSync("rsa", { modulusLength: 2048 });
const appleSigningKeys = generateKeyPairSync("ec", { namedCurve: "prime256v1" });
const appleTokenKey = randomBytes(32);

async function serveApple(t: any, subject: string) {
  withEnvironment(t, {
    AUTH_APPLE_CLIENT_ID: "com.aarast.aarastMobile",
    AUTH_APPLE_TEAM_ID: "TESTTEAMXX",
    AUTH_APPLE_KEY_ID: "TESTKEYXXX",
    AUTH_APPLE_TOKEN_KEY: appleTokenKey.toString("base64"),
    AUTH_APPLE_PRIVATE_KEY: String(appleSigningKeys.privateKey.export({ format: "pem", type: "pkcs8" })),
  });
  const now = Math.floor(Date.now() / 1000);
  const idToken = await new SignJWT({
    iss: "https://appleid.apple.com", aud: "com.aarast.aarastMobile", sub: subject, iat: now, exp: now + 600,
  }).setProtectedHeader({ alg: "RS256", kid: "test-apple-key" }).sign(appleIdTokenKeys.privateKey);
  const jwk = { ...(await exportJWK(appleIdTokenKeys.publicKey)), kid: "test-apple-key", alg: "RS256", use: "sig" };
  t.mock.method(globalThis, "fetch", async (url: string) => {
    if (String(url) === "https://appleid.apple.com/auth/keys") return Response.json({ keys: [jwk] });
    assert.equal(String(url), "https://appleid.apple.com/auth/token");
    return Response.json({ id_token: idToken, refresh_token: `apple-refresh-${subject}` });
  });
}

function revocationsIn(writes: Array<{ table: string; args: any }>): string[] {
  return writes
    .filter((write) => write.table === "outboxEvent" &&
      write.args.data.type === OutboxEventTypes.appleCredentialRevocationRequested)
    .map((write) => openAppleCredential(write.args.data.payload.encryptedCredential, appleTokenKey));
}

test("D139: the Apple credential of a link refused as another account's Apple is revoked, not dropped", async (t) => {
  await serveApple(t, "apple-of-another");
  const { prisma, writes } = database([
    account({ id: "user-1", loginEmail: "lone@example.test" }),
    account({ id: "other", appleSubject: "apple-of-another" }),
  ]);
  await assert.rejects(
    service(prisma).linkAccountProvider(session(), { provider: "apple", credential: "apple-authorization-code" }),
    refusedWith(409, "ACCOUNT_METHOD_ALREADY_LINKED"),
  );
  assert.deepEqual(revocationsIn(writes), ["apple-refresh-apple-of-another"]);
  assert.equal(writes.some((write) => write.table === "user"), false, "nothing linked");
});

test("D139: an Apple link keeps its credential and tells the owner", async (t) => {
  await serveApple(t, "apple-of-lone");
  const { prisma, writes } = database([account({ id: "user-1", loginEmail: "lone@example.test" })]);
  const notices = signInNotices;
  const before = notices.written.length;
  assert.deepEqual(
    await service(prisma).linkAccountProvider(session(), { provider: "apple", credential: "apple-authorization-code" }),
    { linked: true },
  );
  const linked = writes.find((write) => write.table === "user" && write.action === "update");
  assert.ok(linked);
  assert.equal(linked.args.data.appleSubject, "apple-of-lone");
  assert.equal(openAppleCredential(linked.args.data.appleRevocationCredential, appleTokenKey), "apple-refresh-apple-of-lone");
  assert.deepEqual(revocationsIn(writes), [], "a kept credential is not revoked");
  assert.equal(notices.written.length, before + 1);
  assert.deepEqual(notices.written[notices.written.length - 1].input.data, { change: "linked", method: "apple" });
});

test("D139: removing Apple revokes its kept credential", async () => {
  const kept = sealAppleCredential("apple-refresh-kept", appleTokenKey);
  const { prisma, writes } = database([
    account({ id: "user-1", loginEmail: "lone@example.test", appleSubject: "apple-kept", appleRevocationCredential: kept }),
  ]);
  (prisma as any).refreshToken.findMany = async () => [];
  (prisma as any).refreshToken.updateMany = async () => ({ count: 0 });
  assert.deepEqual(await service(prisma).removeAccountMethod(session(), "apple"), { removed: true });
  const removed = writes.find((write) => write.table === "user" && write.action === "update");
  assert.deepEqual(removed?.args.data, { appleSubject: null, appleRevocationCredential: null });
  assert.deepEqual(revocationsIn(writes), ["apple-refresh-kept"]);
});

// D139 (5): the number's code is a fresh proof, so an account with a number
// changes its methods from a session of any age; one without a number needs
// its recent sign-in, renewed in place by `confirmAccountSignIn`.
test("D139: an old session of an account with a number is not sent to sign in again", async (t) => {
  trustGoogle(t);
  const { prisma } = database(
    [account({ phone: "+967777123456", phoneVerifiedAt: new Date(), loginEmail: "groom@example.test" })],
    { recentSession: false },
  );
  // It reaches the proof's own check (the code is required), not the session's age.
  await assert.rejects(
    service(prisma).linkAccountProvider(session(), {
      provider: "google", credential: await googleToken("google-groom", "groom@gmail.com"),
    }),
    refusedWith(403, "ACCOUNT_METHOD_PROOF_REQUIRED"),
  );
  await assert.rejects(service(prisma).removeAccountMethod(session(), "email"), refusedWith(403, "ACCOUNT_METHOD_PROOF_REQUIRED"));
});

test("D139: an old session of an account without a number must confirm first", async (t) => {
  trustGoogle(t);
  const { prisma } = database([account({ googleSubject: "google-lone", loginEmail: "lone@gmail.com" })], { recentSession: false });
  await assert.rejects(
    service(prisma).linkAccountProvider(session(), { provider: "apple", credential: "apple-authorization-code" }),
    refusedWith(403, "ACCOUNT_SIGN_IN_AGAIN"),
  );
  await assert.rejects(service(prisma).requestFirstPhoneCode(session(), "+967777123457", {}), refusedWith(403, "ACCOUNT_SIGN_IN_AGAIN"));
});

test("D139: confirming by the account's own Google renews this session only", async (t) => {
  trustGoogle(t);
  const { prisma, writes } = database([account({ googleSubject: "google-lone" })], { recentSession: false });
  assert.deepEqual(
    await service(prisma).confirmAccountSignIn(session(), {
      provider: "google", credential: await googleToken("google-lone", "lone@gmail.com"),
    }),
    { confirmed: true },
  );
  assert.equal(writes.length, 1, "one write: the session's sign-in time");
  assert.equal(writes[0].table, "refreshToken");
  assert.equal(writes[0].action, "updateMany");
  assert.deepEqual(Object.keys(writes[0].args.data), ["authenticatedAt"]);
  assert.equal(writes[0].args.where.id, "session-1");
  assert.equal(writes[0].args.where.userId, "user-1");
  assert.equal(writes[0].args.where.revokedAt, null);
});

test("D139: another Google confirms nothing and writes nothing", async (t) => {
  trustGoogle(t);
  const { prisma, writes } = database([account({ googleSubject: "google-lone" })], { recentSession: false });
  await assert.rejects(
    service(prisma).confirmAccountSignIn(session(), {
      provider: "google", credential: await googleToken("google-someone-else", "else@gmail.com"),
    }),
    refusedWith(403, "ACCOUNT_CONFIRM_MISMATCH"),
  );
  assert.deepEqual(writes, []);
});

test("D139: an Apple confirmation keeps Apple's newest credential; another Apple's is revoked", async (t) => {
  await serveApple(t, "apple-of-lone");
  const kept = sealAppleCredential("apple-refresh-old", appleTokenKey);
  const matching = database([account({ appleSubject: "apple-of-lone", appleRevocationCredential: kept })], { recentSession: false });
  assert.deepEqual(
    await service(matching.prisma).confirmAccountSignIn(session(), { provider: "apple", credential: "apple-authorization-code" }),
    { confirmed: true },
  );
  const stored = matching.writes.find((write) => write.table === "user" && write.action === "update");
  assert.equal(openAppleCredential(stored!.args.data.appleRevocationCredential, appleTokenKey), "apple-refresh-apple-of-lone");
  assert.deepEqual(revocationsIn(matching.writes), [], "the kept one is replaced, not revoked (that would end the new one too)");
  assert.ok(matching.writes.some((write) => write.table === "refreshToken" && write.action === "updateMany"));

  const other = database([account({ appleSubject: "apple-of-someone-else" })], { recentSession: false });
  await assert.rejects(
    service(other.prisma).confirmAccountSignIn(session(), { provider: "apple", credential: "apple-authorization-code" }),
    refusedWith(403, "ACCOUNT_CONFIRM_MISMATCH"),
  );
  assert.deepEqual(revocationsIn(other.writes), ["apple-refresh-apple-of-lone"]);
  assert.equal(other.writes.some((write) => write.table === "user" || write.table === "refreshToken"), false);
});

test("D139: an administrator's application identity is not confirmed here", async (t) => {
  trustGoogle(t);
  const { prisma } = database([account({ role: "ADMIN", googleSubject: "google-admin" })]);
  await assert.rejects(
    service(prisma).confirmAccountSignIn(session(), {
      provider: "google", credential: await googleToken("google-admin", "admin@gmail.com"),
    }),
    refusedWith(403, "ADMIN_ACCOUNT_METHODS_REFUSED"),
  );
});

test("D139: the confirmation takes one well-formed method", async () => {
  const errors = async (body: Record<string, unknown>) =>
    (await validate(plainToInstance(AccountMethodConfirmDto, body))).map((error) => error.property).sort();
  assert.deepEqual(await errors({ provider: "google", credential: "x".repeat(40) }), []);
  assert.deepEqual(await errors({ email: "lone@example.test", code: "123456" }), []);
  assert.deepEqual(await errors({ provider: "facebook", credential: "x".repeat(40) }), ["provider"]);
  assert.deepEqual(await errors({ email: "not-an-email", code: "12" }), ["code", "email"]);
  // Neither: both groups are missing.
  assert.deepEqual(await errors({}), ["code", "credential", "email", "provider"]);
  // Both together pass the fields' checks; the controller refuses them.
  const controller = new AuthController({ confirmAccountSignIn: async () => assert.fail("not reached") } as any);
  assert.throws(
    () => controller.confirmAccountSignIn(session(), plainToInstance(AccountMethodConfirmDto, {
      provider: "google", credential: "x".repeat(40), email: "lone@example.test", code: "123456",
    })),
    (error: any) => error.getStatus() === 400,
  );
});

test("D139: a confirmation by a provider not configured here says so", async (t) => {
  withEnvironment(t, { AUTH_GOOGLE_CLIENT_IDS: "" });
  const { prisma } = database([account({ googleSubject: "google-lone" })]);
  await assert.rejects(
    service(prisma).confirmAccountSignIn(session(), { provider: "google", credential: "x".repeat(40) }),
    refusedWith(503, "AUTH_PROVIDER_UNAVAILABLE"),
  );
});
