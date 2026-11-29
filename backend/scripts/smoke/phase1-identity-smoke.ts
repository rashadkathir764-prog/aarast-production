#!/usr/bin/env node
'use strict';

import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import { OAuth2Client } from 'google-auth-library';
import { SignJWT } from 'jose';
import {
  AdminRole,
  AuthSessionScope,
  OtpPurpose,
  PrismaClient,
  UserRole,
  UserStatus,
} from '@prisma/client';
import { JwtService } from '@nestjs/jwt';
import { identityJwtModuleOptions, jwtSigningKey } from '../../src/modules/identity/internal/auth/jwt-keys';
import { emailCodeDigest, emailCodeKey, emailCodeSecret } from '../../src/modules/identity/internal/auth/account-sign-in-policy';
import { JwtStrategy } from '../../src/modules/identity/internal/auth/jwt.strategy';
import * as bcryptjs from 'bcryptjs';
import { AuthService } from '../../src/modules/identity/internal/auth/auth.service';
import { LoginThrottleService } from '../../src/modules/identity/internal/auth/login-throttle.service';
import { toAuthenticatedUser } from '../../src/modules/identity/public/safe-user';
import { PermissionService } from "../../src/modules/collaboration/internal/permission.service";
import { ownerPorts, adminService } from './support/owner-ports';

const { assertManagedSmokeEnvironment } = require('./smoke-utils.js') as {
  assertManagedSmokeEnvironment: (
    environment: NodeJS.ProcessEnv,
  ) => { runId: string };
};
const {
  createOtpAttemptFixture,
  createSuperAdminPairFixture,
  withFixture,
} = require('../../test/support/phase0-postgres-support.js') as {
  createOtpAttemptFixture: (
    prisma: any,
    environment?: NodeJS.ProcessEnv,
  ) => Promise<any>;
  createSuperAdminPairFixture: (
    prisma: any,
    environment?: NodeJS.ProcessEnv,
  ) => Promise<any>;
  withFixture: (
    createFixture: (environment: NodeJS.ProcessEnv) => Promise<any>,
    callback: (fixture: any) => Promise<void>,
    environment?: NodeJS.ProcessEnv,
  ) => Promise<void>;
};

assertManagedSmokeEnvironment(process.env);

const prisma = new PrismaClient();
const realtime = { disconnectUser: () => undefined, disconnectSession: () => undefined };
const service = adminService(prisma as any, realtime as any, {
  createNotificationInTransaction: async () => null,
} as any);
const loginThrottle = new LoginThrottleService(prisma as any);
const jwtService = new JwtService(identityJwtModuleOptions());
// D139 (5): the notices AuthService writes through the notifications port,
// with the transaction client each was written in.
const signInNotices: Array<{ tx: unknown; input: any }> = [];
const authService = new AuthService(
  prisma as any,
  jwtService,
  loginThrottle,
  { consume: async () => undefined, consumeEmail: async () => undefined } as any,
  realtime as any,
  new PermissionService(prisma as any, ownerPorts.plans),
  // RA-BE-141: the old number's WhatsApp notice goes nowhere here.
  { send: async () => undefined } as any,
  {
    createNotificationInTransaction: async (tx: unknown, input: unknown) => {
      signInNotices.push({ tx, input });
      return null;
    },
  } as any,
);

function authenticatedAdmin(user: any) {
  return {
    ...toAuthenticatedUser(user, true),
    adminMfa: true,
  };
}

async function assertOperationsCannotManageAdmin(): Promise<void> {
  await withFixture(
    (environment) => createSuperAdminPairFixture(prisma, environment),
    async (fixture) => {
      const operations = await prisma.user.update({
        where: { id: fixture.actingAdmin.id },
        data: { adminRole: AdminRole.OPERATIONS },
      });
      const actor = authenticatedAdmin(operations);

      await assert.rejects(
        () => service.disableUser(actor, fixture.peerAdmin.id, { reason: "phase1 smoke" }),
        (error: any) => error?.getStatus?.() === 403,
      );
      await assert.rejects(
        () => (service as any).activateUser(actor, fixture.peerAdmin.id),
        (error: any) => error?.getStatus?.() === 403,
      );

      const target = await prisma.user.findUniqueOrThrow({
        where: { id: fixture.peerAdmin.id },
        select: { status: true },
      });
      assert.equal(target.status, UserStatus.ACTIVE);
    },
  );
}

async function assertConcurrentDisableKeepsOneSuperAdmin(): Promise<void> {
  await withFixture(
    (environment) => createSuperAdminPairFixture(prisma, environment),
    async (fixture) => {
      const acting = authenticatedAdmin(fixture.actingAdmin);
      const peer = authenticatedAdmin(fixture.peerAdmin);
      const results = await Promise.allSettled([
        service.disableUser(acting, fixture.peerAdmin.id, { reason: "phase1 smoke" }),
        service.disableUser(peer, fixture.actingAdmin.id, { reason: "phase1 smoke" }),
      ]);
      assert.equal(
        results.filter((result) => result.status === 'fulfilled').length,
        1,
      );
      assert.equal(
        results.filter((result) => result.status === 'rejected').length,
        1,
      );
      const activeSuperAdmins = await prisma.user.count({
        where: {
          id: {
            in: [fixture.actingAdmin.id, fixture.peerAdmin.id],
          },
          role: 'ADMIN',
          adminRole: AdminRole.SUPER_ADMIN,
          status: UserStatus.ACTIVE,
        },
      });
      assert.equal(activeSuperAdmins, 1);
    },
  );
}

async function assertOperationsCanManageNonAdminAndRevokeSessions(): Promise<void> {
  await withFixture(
    (environment) => createSuperAdminPairFixture(prisma, environment),
    async (fixture) => {
      const [operations, regular] = await prisma.$transaction([
        prisma.user.update({
          where: { id: fixture.actingAdmin.id },
          data: { adminRole: AdminRole.OPERATIONS },
        }),
        prisma.user.update({
          where: { id: fixture.peerAdmin.id },
          data: {
            role: UserRole.USER,
            adminRole: null,
          },
        }),
      ]);
      const refresh = await prisma.refreshToken.create({
        data: {
          userId: regular.id,
          tokenHash: `phase1-${fixture.scope}`,
          scope: AuthSessionScope.APPLICATION,
          expiresAt: new Date(Date.now() + 60_000),
        },
      });

      const disabled = await service.disableUser(
        authenticatedAdmin(operations),
        regular.id,
        { reason: 'phase1 smoke' },
      );
      assert.equal(disabled.status, UserStatus.DISABLED);
      const revoked = await prisma.refreshToken.findUniqueOrThrow({
        where: { id: refresh.id },
        select: { revokedAt: true },
      });
      assert.ok(revoked.revokedAt);

      const activated = await service.activateUser(
        authenticatedAdmin(operations),
        regular.id,
      );
      assert.equal(activated.status, UserStatus.ACTIVE);
    },
  );
}

async function assertSelfDisableIsRejected(): Promise<void> {
  await withFixture(
    (environment) => createSuperAdminPairFixture(prisma, environment),
    async (fixture) => {
      await assert.rejects(
        () =>
          service.disableUser(
            authenticatedAdmin(fixture.actingAdmin),
            fixture.actingAdmin.id,
            { reason: 'phase1 smoke' },
          ),
        (error: any) => error?.getStatus?.() === 400,
      );
    },
  );
}

async function accessStatus(
  path: string,
  accessToken: string,
): Promise<number> {
  const response = await fetch(`${process.env.SMOKE_BASE_URL}${path}`, {
    headers: { authorization: `Bearer ${accessToken}` },
  });
  await response.arrayBuffer();
  return response.status;
}

async function assertSignedAccessRealmsStaySeparated(): Promise<void> {
  await withFixture(
    (environment) => createSuperAdminPairFixture(prisma, environment),
    async (fixture) => {
      // RA-BE-149: signed as the identity module signs (jwt-keys.ts).
      const jwt = new JwtService({ secret: jwtSigningKey('access') });
      await prisma.user.update({
        where: { id: fixture.actingAdmin.id },
        data: {
          appPasswordHash: await bcryptjs.hash('Phase1 application password', 4),
          appAccountActivatedAt: new Date(),
        },
      });
      const [adminSession, applicationSession] = await prisma.$transaction([
        prisma.refreshToken.create({
          data: {
            userId: fixture.actingAdmin.id,
            tokenHash: `phase1-admin-${fixture.scope}`,
            scope: AuthSessionScope.ADMIN,
            expiresAt: new Date(Date.now() + 60_000),
          },
        }),
        prisma.refreshToken.create({
          data: {
            userId: fixture.actingAdmin.id,
            tokenHash: `phase1-application-${fixture.scope}`,
            scope: AuthSessionScope.APPLICATION,
            expiresAt: new Date(Date.now() + 60_000),
          },
        }),
      ]);
      const basePayload = {
        sub: fixture.actingAdmin.id,
        phone: fixture.actingAdmin.phone,
      };
      const adminToken = jwt.sign({
        ...basePayload,
        scope: 'admin',
        amr: 'admin_mfa',
        sid: adminSession.id,
      });
      const applicationToken = jwt.sign({
        ...basePayload,
        scope: 'application',
        sid: applicationSession.id,
      });
      const realmLessToken = jwt.sign(basePayload);
      const contradictoryToken = jwt.sign({
        ...basePayload,
        scope: 'application',
        amr: 'admin_mfa',
        sid: adminSession.id,
      });

      assert.equal(await accessStatus('/api/v1/me', adminToken), 401);
      assert.equal(
        await accessStatus('/admin/dashboard/stats', adminToken),
        200,
      );
      assert.equal(await accessStatus('/api/v1/me', applicationToken), 200);
      assert.equal(
        await accessStatus('/admin/dashboard/stats', applicationToken),
        403,
      );
      assert.equal(await accessStatus('/api/v1/me', realmLessToken), 401);
      assert.equal(await accessStatus('/api/v1/me', contradictoryToken), 401);
    },
  );
}

async function assertConcurrentWrongOtpAttemptsRespectCeiling(): Promise<void> {
  await withFixture(
    (environment) => createOtpAttemptFixture(prisma, environment),
    async (fixture) => {
      const otp = await prisma.otpCode.update({
        where: { id: fixture.otp.id },
        data: { codeHash: await bcryptjs.hash('654321', 4) },
      });
      const results = await Promise.allSettled(
        Array.from({ length: 20 }, () =>
          authService.verifyOtp({
            phone: fixture.user.phone,
            purpose: OtpPurpose.LOGIN,
            code: '000000',
          }),
        ),
      );

      assert.equal(
        results.filter((result) => result.status === 'rejected').length,
        20,
      );
      for (const result of results) {
        assert.equal(result.status, 'rejected');
        assert.equal((result as PromiseRejectedResult).reason?.getStatus?.(), 400);
      }
      const persisted = await prisma.otpCode.findUniqueOrThrow({
        where: { id: otp.id },
        select: { attempts: true, maxAttempts: true, consumedAt: true },
      });
      assert.equal(persisted.maxAttempts, 5);
      assert.equal(
        persisted.attempts,
        persisted.maxAttempts,
        'concurrent comparisons must never be admitted beyond maxAttempts',
      );
      assert.ok(
        persisted.consumedAt,
        'an OTP must be terminal after its attempt ceiling is reached',
      );
    },
  );
}

/**
 * TEST-03: a wrong code counts on every path that takes one, not only the
 * sign-in. A path that threw inside its transaction on a wrong code would
 * roll the count back and leave the code open to guessing; each answers
 * 400 with the count kept, and the fifth wrong code ends the code, so the
 * right one is refused after it.
 */
async function assertWrongCodesCountOnEveryPhonePath(): Promise<void> {
  await withFixture(
    (environment) => createOtpAttemptFixture(prisma, environment),
    async (fixture) => {
      const phone = fixture.user.phone;
      const paths: Array<{ purpose: OtpPurpose; attempt: (code: string) => Promise<unknown> }> = [
        {
          purpose: OtpPurpose.LOGIN,
          attempt: (code) => authService.verifyOtp({ phone, purpose: OtpPurpose.LOGIN, code }),
        },
        {
          purpose: OtpPurpose.REGISTER,
          attempt: (code) => authService.completeRegistration({ phone, otpCode: code } as any),
        },
        {
          purpose: OtpPurpose.RESET_PASSWORD,
          attempt: (code) =>
            authService.confirmPasswordReset({
              phone,
              code,
              newPassword: 'Phase1 reset password 2026',
            } as any),
        },
        {
          purpose: OtpPurpose.ACCOUNT_DELETION_WEB,
          attempt: (code) => authService.claimWebAccountDeletionCode(phone, code),
        },
      ];
      const created: string[] = [];
      try {
        for (const path of paths) {
          await prisma.otpCode.updateMany({
            where: { phone, purpose: path.purpose, consumedAt: null },
            data: { consumedAt: new Date() },
          });
          const otp = await prisma.otpCode.create({
            data: {
              phone,
              purpose: path.purpose,
              codeHash: await bcryptjs.hash('654321', 4),
              expiresAt: new Date(Date.now() + 5 * 60 * 1000),
              maxAttempts: 5,
            },
          });
          created.push(otp.id);
          for (let attempt = 1; attempt <= 5; attempt += 1) {
            await assert.rejects(
              path.attempt('000000'),
              (error: any) => error?.getStatus?.() === 400,
              `${path.purpose}: wrong code ${attempt} answers 400`,
            );
            const persisted = await prisma.otpCode.findUniqueOrThrow({
              where: { id: otp.id },
              select: { attempts: true },
            });
            assert.equal(persisted.attempts, attempt, `${path.purpose}: wrong code ${attempt} is counted`);
          }
          const spent = await prisma.otpCode.findUniqueOrThrow({
            where: { id: otp.id },
            select: { consumedAt: true },
          });
          assert.ok(spent.consumedAt, `${path.purpose}: the fifth wrong code ends the code`);
          await assert.rejects(
            path.attempt('654321'),
            (error: any) => error?.getStatus?.() === 400,
            `${path.purpose}: the right code after five wrong ones is refused`,
          );
        }
      } finally {
        await prisma.otpCode.deleteMany({ where: { id: { in: created } } });
      }
    },
  );
}

async function assertCorrectAndWrongOtpRaceHasOneWinner(): Promise<void> {
  await withFixture(
    (environment) => createOtpAttemptFixture(prisma, environment),
    async (fixture) => {
      await prisma.user.update({
        where: { id: fixture.user.id },
        data: {
          appPasswordHash: await bcryptjs.hash('Phase1 OTP application password', 4),
          appAccountActivatedAt: new Date(),
        },
      });
      const otp = await prisma.otpCode.update({
        where: { id: fixture.otp.id },
        data: { codeHash: await bcryptjs.hash('654321', 4) },
      });
      const [correct, wrong] = await Promise.allSettled([
        authService.verifyOtp({
          phone: fixture.user.phone,
          purpose: OtpPurpose.LOGIN,
          code: '654321',
        }),
        authService.verifyOtp({
          phone: fixture.user.phone,
          purpose: OtpPurpose.LOGIN,
          code: '000000',
        }),
      ]);

      assert.equal(correct.status, 'fulfilled');
      assert.equal(wrong.status, 'rejected');
      const persisted = await prisma.otpCode.findUniqueOrThrow({
        where: { id: otp.id },
        select: { attempts: true, consumedAt: true },
      });
      assert.ok(persisted.consumedAt);
      assert.ok(persisted.attempts === 0 || persisted.attempts === 1);
      await assert.rejects(
        () =>
          authService.verifyOtp({
            phone: fixture.user.phone,
            purpose: OtpPurpose.LOGIN,
            code: '654321',
          }),
        (error: any) => error?.getStatus?.() === 400,
      );
    },
  );
}

async function assertConcurrentLoginFailuresCannotBypassLock(): Promise<void> {
  await withFixture(
    (environment) => createOtpAttemptFixture(prisma, environment),
    async (fixture) => {
      await prisma.user.update({
        where: { id: fixture.user.id },
        data: {
          passwordHash: await bcryptjs.hash('correct-password', 4),
        },
      });
      const results = await Promise.allSettled(
        Array.from({ length: 20 }, () =>
          authService.login({
            phone: fixture.user.phone,
            password: 'definitely-wrong-password',
          }),
        ),
      );
      assert.equal(
        results.filter(
          (result) =>
            result.status === 'rejected' &&
            result.reason?.getStatus?.() === 401,
        ).length,
        LoginThrottleService.maxAttempts,
        'only the configured number of password comparisons may be admitted',
      );
      assert.equal(
        results.filter(
          (result) =>
            result.status === 'rejected' &&
            result.reason?.getStatus?.() === 429,
        ).length,
        20 - LoginThrottleService.maxAttempts,
        'the remaining concurrent attempts must be rejected before comparison',
      );
      await assert.rejects(
        () => loginThrottle.assertAllowed(fixture.user.phone, 'application'),
        (error: any) => error?.getStatus?.() === 429,
      );
      // RA-BE-148: the lock is the failing phone's on that number (a login
      // without a device id is the phone «none»); the number itself only
      // counts the admitted attempts under its 20-an-hour ceiling. This
      // read the number's row, the lock's place before RA-BE-148.
      const phoneLock = await prisma.loginThrottle.findUniqueOrThrow({
        where: {
          subjectHash: LoginThrottleService.subjectHash(
            `${fixture.user.phone}|device:none`,
            'application',
          ),
        },
        select: { lockedUntil: true },
      });
      assert.ok(phoneLock.lockedUntil && phoneLock.lockedUntil > new Date());
      const numberCeiling = await prisma.loginThrottle.findUniqueOrThrow({
        where: {
          subjectHash: LoginThrottleService.subjectHash(
            fixture.user.phone,
            'application',
          ),
        },
        select: { failedCount: true, lockedUntil: true },
      });
      assert.equal(numberCeiling.failedCount, LoginThrottleService.maxAttempts);
      assert.equal(numberCeiling.lockedUntil, null);
    },
  );
}

async function assertEmailAccountSessionsWithoutPhone(): Promise<void> {
  const email = 'account-session@aarast.test';
  const secret = emailCodeSecret();
  const code = '948261';
  const challenge = async (scope: string) => {
    const key = emailCodeKey(secret, email, scope);
    await prisma.emailAuthChallenge.create({ data: {
      key, digest: emailCodeDigest(secret, key, code), issuedAt: new Date(),
      expiresAt: new Date(Date.now() + 60_000),
    } });
    return key;
  };
  await challenge('login');
  const deletion = await challenge('delete');
  const first = await authService.signInWithEmail(email, code);
  assert.equal(first.existingAccount, false);
  assert.equal(first.user.phone, null);
  assert.equal(first.user.phoneVerifiedAt, null);
  await assert.rejects(authService.signInWithEmail(email, code));

  const strategy = new JwtStrategy(prisma as any);
  const actor = await strategy.validate(jwtService.decode(first.accessToken));
  assert.equal(actor.id, first.user.id);
  const plansUrl = new URL('/api/v1/wedding-plans', process.env.SMOKE_BASE_URL);
  const planResponse = await fetch(plansUrl, {
    method: 'POST',
    headers: { Authorization: `Bearer ${first.accessToken}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ title: 'Account sign-in smoke plan', currency: 'YER' }),
  });
  assert.equal(planResponse.status, 201, 'a phone-free account can save a plan');
  const plan = await planResponse.json() as { id: string };
  const rotated = await authService.refresh({ refreshToken: first.refreshToken });
  assert.equal(rotated.user.id, first.user.id);

  const loginKey = emailCodeKey(secret, email, 'login');
  await prisma.emailAuthChallenge.delete({ where: { key: loginKey } });
  await challenge('login');
  const outcomes = await Promise.allSettled([
    authService.signInWithEmail(email, code), authService.signInWithEmail(email, code),
  ]);
  const fulfilled = outcomes.filter((result) => result.status === 'fulfilled');
  assert.equal(fulfilled.length, 1, 'one concurrent verification consumes the code');
  assert.equal(fulfilled[0].value.user.id, first.user.id);
  assert.equal(fulfilled[0].value.existingAccount, true);
  const returnToPlan = await fetch(new URL(`/api/v1/wedding-plans/${plan.id}`, plansUrl), {
    headers: { Authorization: `Bearer ${fulfilled[0].value.accessToken}` },
  });
  assert.equal(returnToPlan.status, 200, 'a returning email sign-in can open the same plan');
  const returningActor = await strategy.validate(jwtService.decode(fulfilled[0].value.accessToken));
  const phone = '+967777394068';
  const phoneChallenge = await authService.requestFirstPhoneCode(returningActor, phone, {});
  assert.ok(phoneChallenge.code);
  // TEST-03 (planted fault 13): a wrong code on the first number's link is
  // refused and counted, the count kept; four leave the right code its last try.
  const wrongCode = phoneChallenge.code === '000000' ? '111111' : '000000';
  for (let attempt = 1; attempt <= 4; attempt += 1) {
    await assert.rejects(
      authService.linkFirstPhone(returningActor, phone, wrongCode),
      (error: any) => error?.getStatus?.() === 400,
    );
  }
  const linkCode = await prisma.otpCode.findFirstOrThrow({
    where: { phone, purpose: OtpPurpose.VERIFY_PHONE, consumedAt: null },
    select: { attempts: true },
  });
  assert.equal(linkCode.attempts, 4, 'wrong codes on the first number are counted');
  await authService.linkFirstPhone(returningActor, phone, phoneChallenge.code!);
  const linked = await prisma.user.findUniqueOrThrow({ where: { id: first.user.id } });
  assert.equal(linked.phone, phone);
  assert.ok(linked.phoneVerifiedAt);
  assert.equal(await authService.claimWebDeletionEmailCode(email, code), first.user.id);
  assert.ok((await prisma.emailAuthChallenge.findUniqueOrThrow({ where: { key: deletion } })).consumedAt);
  console.log('PASS - Email creates a phone-free account, saves and reopens its plan, and can add its first phone.');
}

/** Rejects with the HTTP status and body code the client acts on. */
function refusedWith(status: number, code: string) {
  return (error: any) => {
    assert.equal(error?.getStatus?.(), status, `${code}: ${error?.message}`);
    assert.equal(error.getResponse().code, code);
    return true;
  };
}

// D139 (5, 7): Google's ID token is checked by google-auth-library itself.
// The managed run accepts one audience no real Google token carries
// (`run-isolated-smoke.js`); the smoke signs its tokens for it with its own
// key and gives the library that key's certificate in place of Google's.
const googleKeys = generateKeyPairSync('rsa', { modulusLength: 2048 });

function googleToken(subject: string, email: string): Promise<string> {
  const audience = process.env.AUTH_GOOGLE_CLIENT_IDS;
  assert.ok(audience, 'the managed smoke names its Google audience');
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({
    iss: 'https://accounts.google.com', aud: audience, sub: subject,
    iat: now, exp: now + 600, email, email_verified: true,
  }).setProtectedHeader({ alg: 'RS256', kid: 'smoke-google-key' }).sign(googleKeys.privateKey);
}

async function withSmokeGoogle(action: () => Promise<void>): Promise<void> {
  const original = OAuth2Client.prototype.getFederatedSignonCertsAsync;
  const certificate = String(googleKeys.publicKey.export({ format: 'pem', type: 'spki' }));
  OAuth2Client.prototype.getFederatedSignonCertsAsync = async () =>
    ({ certs: { 'smoke-google-key': certificate }, format: 'PEM' }) as any;
  try {
    await action();
  } finally {
    OAuth2Client.prototype.getFederatedSignonCertsAsync = original;
  }
}

// D139 (5): the sign-in methods against the database itself, by email (its
// challenge written as `requestAccountEmailCode` writes it, without the
// mail), by the account's number, and by Google as above. Apple's own check
// is proven in `test/account-sign-in-policy.test.ts`, its paths through
// AuthService in `test/account-methods.test.ts`.
async function assertAccountMethodsNeedProofAndTellTheOwner(): Promise<void> {
  const strategy = new JwtStrategy(prisma as any);
  const secret = emailCodeSecret();
  const code = '531864';
  const challenge = async (email: string, scope: string) => {
    const key = emailCodeKey(secret, email, scope);
    await prisma.emailAuthChallenge.deleteMany({ where: { key } });
    await prisma.emailAuthChallenge.create({ data: {
      key, digest: emailCodeDigest(secret, key, code), issuedAt: new Date(),
      expiresAt: new Date(Date.now() + 60_000),
    } });
    return key;
  };
  const signIn = async (email: string) => {
    await challenge(email, 'login');
    const auth = await authService.signInWithEmail(email, code);
    return { auth, actor: await strategy.validate(jwtService.decode(auth.accessToken)) };
  };
  const lastNotice = () => signInNotices[signInNotices.length - 1];
  const otherCode = (given: string) => (given === '000000' ? '111111' : '000000');
  /** The session signed in an hour ago. */
  const ageSession = (sessionId: string) => prisma.refreshToken.update({
    where: { id: sessionId },
    data: { authenticatedAt: new Date(Date.now() - 60 * 60_000) },
  });
  const sessionRows = (userId: string) => prisma.refreshToken.findMany({
    where: { userId },
    orderBy: { id: 'asc' },
    select: { id: true, tokenHash: true, revokedAt: true, expiresAt: true, authenticatedAt: true },
  });

  // An account of a number (a phone sign-up): linking an email needs the
  // number's code as well as the mailbox's.
  const now = new Date();
  const phone = '+967777394071';
  const phoneAccount = await prisma.user.create({
    data: { name: 'Methods smoke', phone, phoneVerifiedAt: now, appAccountActivatedAt: now },
  });
  const sessionOf = async () => {
    const auth = await (authService as any).createAuthResponse(phoneAccount) as { accessToken: string };
    return { auth, actor: await strategy.validate(jwtService.decode(auth.accessToken)) };
  };
  const owner = await sessionOf();
  const ownerEmail = 'methods-owner@aarast.test';
  const linkScope = `link:${phoneAccount.id}`;
  await challenge(ownerEmail, linkScope);
  await assert.rejects(
    authService.linkAccountEmail(owner.actor, ownerEmail, code),
    refusedWith(403, 'ACCOUNT_METHOD_PROOF_REQUIRED'),
  );
  const proof = await authService.requestAccountMethodProofCode(owner.actor, {});
  assert.equal(proof.purpose, OtpPurpose.ACCOUNT_METHOD);
  assert.equal(proof.phone, phone);
  await assert.rejects(
    authService.linkAccountEmail(owner.actor, ownerEmail, code, otherCode(proof.code!)),
    refusedWith(400, 'OTP_INVALID_OR_EXPIRED'),
  );
  // A wrong mailbox code leaves the number's code good for the retry.
  await assert.rejects(
    authService.linkAccountEmail(owner.actor, ownerEmail, otherCode(code), proof.code!),
    refusedWith(400, 'OTP_INVALID_OR_EXPIRED'),
  );
  assert.equal((await prisma.user.findUniqueOrThrow({ where: { id: phoneAccount.id } })).loginEmail, null);

  const noticesBefore = signInNotices.length;
  assert.deepEqual(await authService.linkAccountEmail(owner.actor, ownerEmail, code, proof.code!), { linked: true });
  assert.equal((await prisma.user.findUniqueOrThrow({ where: { id: phoneAccount.id } })).loginEmail, ownerEmail);
  assert.equal(signInNotices.length, noticesBefore + 1, 'one notice for one link');
  const linked = lastNotice();
  assert.notEqual(linked.tx, prisma, 'written in the link\'s own transaction');
  assert.equal(linked.input.userId, phoneAccount.id);
  assert.equal(linked.input.type, 'ACCOUNT_SIGN_IN_CHANGED');
  assert.deepEqual(linked.input.data, { change: 'linked', method: 'email' });
  assert.match(linked.input.body.masculine, /^رُبط البريد بحسابك\. إن لم تكن أنت من ربطه، فُكّه/u);
  assert.match(linked.input.body.feminine, /إن لم تكوني أنتِ من ربطه، فُكّيه/u);
  assert.deepEqual(await authService.linkedAccountMethods(owner.actor), {
    phone, google: false, apple: false, email: ownerEmail,
  });
  // The number's code is spent: it proves one change.
  await assert.rejects(
    authService.removeAccountMethod(owner.actor, 'email', proof.code!),
    refusedWith(400, 'OTP_INVALID_OR_EXPIRED'),
  );

  // Removing the email ends every other session of the account and keeps this one.
  const otherDevice = await sessionOf();
  const removal = await authService.requestAccountMethodProofCode(owner.actor, {});
  await assert.rejects(
    authService.removeAccountMethod(owner.actor, 'email'),
    refusedWith(403, 'ACCOUNT_METHOD_PROOF_REQUIRED'),
  );
  assert.deepEqual(await authService.removeAccountMethod(owner.actor, 'email', removal.code!), { removed: true });
  assert.equal((await prisma.user.findUniqueOrThrow({ where: { id: phoneAccount.id } })).loginEmail, null);
  const sessions = await prisma.refreshToken.findMany({
    where: { id: { in: [owner.actor.sessionId!, otherDevice.actor.sessionId!] } },
    select: { id: true, revokedAt: true },
  });
  assert.equal(sessions.find((row) => row.id === owner.actor.sessionId)?.revokedAt, null, 'this session stays');
  assert.ok(sessions.find((row) => row.id === otherDevice.actor.sessionId)?.revokedAt, 'the other one ends');
  assert.deepEqual(lastNotice().input.data, { change: 'removed', method: 'email' });
  await assert.rejects(strategy.validate(jwtService.decode(otherDevice.auth.accessToken)));
  await strategy.validate(jwtService.decode(owner.auth.accessToken));
  // Nothing to remove: no change, no code spent, no notice.
  const noticesNow = signInNotices.length;
  assert.deepEqual(await authService.removeAccountMethod(owner.actor, 'email', '000000'), { removed: false });
  assert.equal(signInNotices.length, noticesNow);

  // A phone-free account: its recent sign-in is the proof, and its last
  // way in stays.
  const lone = await signIn('methods-lone@aarast.test');
  await assert.rejects(
    authService.removeAccountMethod(lone.actor, 'email'),
    refusedWith(409, 'ACCOUNT_LAST_METHOD'),
  );
  assert.equal((await prisma.user.findUniqueOrThrow({ where: { id: lone.actor.id } })).loginEmail, 'methods-lone@aarast.test');
  await assert.rejects(
    authService.requestAccountMethodProofCode(lone.actor, {}),
    refusedWith(409, 'ACCOUNT_HAS_NO_PHONE'),
  );
  // Its first number is linked by that number's code, and then the number
  // is the proof of every change.
  const lonePhone = '+967777394072';
  const firstCode = await authService.requestFirstPhoneCode(lone.actor, lonePhone, {});
  assert.deepEqual(await authService.linkFirstPhone(lone.actor, lonePhone, firstCode.code!), { linked: true });
  assert.deepEqual(lastNotice().input.data, { change: 'linked', method: 'phone' });
  await assert.rejects(
    authService.requestFirstPhoneCode(lone.actor, '+967777394073', {}),
    refusedWith(409, 'PHONE_ALREADY_LINKED'),
  );
  await assert.rejects(
    authService.removeAccountMethod(lone.actor, 'email'),
    refusedWith(403, 'ACCOUNT_METHOD_PROOF_REQUIRED'),
  );
  // Another account's mailbox is not linked to this one.
  const loneLink = await challenge(ownerEmail, `link:${lone.actor.id}`);
  await prisma.user.update({ where: { id: phoneAccount.id }, data: { loginEmail: ownerEmail } });
  const loneProof = await authService.requestAccountMethodProofCode(lone.actor, {});
  await assert.rejects(
    authService.linkAccountEmail(lone.actor, ownerEmail, code, loneProof.code!),
    refusedWith(409, 'ACCOUNT_METHOD_ALREADY_LINKED'),
  );
  // The refused link spent neither code.
  assert.equal((await prisma.emailAuthChallenge.findUniqueOrThrow({ where: { key: loneLink } })).consumedAt, null);

  // With a number, the number's code is the proof whatever the session's
  // age: a sign-in of an hour ago removes the email with it.
  await ageSession(lone.actor.sessionId!);
  assert.deepEqual(await authService.removeAccountMethod(lone.actor, 'email', loneProof.code!), { removed: true });

  await withSmokeGoogle(async () => {
    // An old session and the number's code link Google: no new sign-in.
    await ageSession(owner.actor.sessionId!);
    const ownerProof = await authService.requestAccountMethodProofCode(owner.actor, {});
    const ownerGoogle = { provider: 'google' as const, credential: await googleToken('google-of-owner', 'owner.methods@gmail.com') };
    await assert.rejects(
      authService.linkAccountProvider(owner.actor, ownerGoogle),
      refusedWith(403, 'ACCOUNT_METHOD_PROOF_REQUIRED'),
    );
    assert.deepEqual(await authService.linkAccountProvider(owner.actor, ownerGoogle, ownerProof.code!), { linked: true });
    assert.equal((await prisma.user.findUniqueOrThrow({ where: { id: phoneAccount.id } })).googleSubject, 'google-of-owner');
    assert.deepEqual(lastNotice().input.data, { change: 'linked', method: 'google' });

    // A phone-free Google account with an old session must confirm first.
    const signedUp = await authService.signInWithAccountProvider({
      provider: 'google', credential: await googleToken('google-of-guest', 'guest.methods@gmail.com'),
    });
    const guest = await strategy.validate(jwtService.decode(signedUp.accessToken));
    await ageSession(guest.sessionId!);
    const guestPhone = '+967777394074';
    await assert.rejects(
      authService.requestFirstPhoneCode(guest, guestPhone, {}),
      refusedWith(403, 'ACCOUNT_SIGN_IN_AGAIN'),
    );
    const tokensBefore = await sessionRows(guest.id);
    // Another Google confirms nothing and changes nothing.
    await assert.rejects(
      authService.confirmAccountSignIn(guest, {
        provider: 'google', credential: await googleToken('google-of-someone-else', 'someone.else@gmail.com'),
      }),
      refusedWith(403, 'ACCOUNT_CONFIRM_MISMATCH'),
    );
    assert.deepEqual(await sessionRows(guest.id), tokensBefore);
    assert.equal(await prisma.user.count({ where: { googleSubject: 'google-of-someone-else' } }), 0);
    // Its own Google renews this very session, and opens none.
    assert.deepEqual(
      await authService.confirmAccountSignIn(guest, {
        provider: 'google', credential: await googleToken('google-of-guest', 'guest.methods@gmail.com'),
      }),
      { confirmed: true },
    );
    const tokensAfter = await sessionRows(guest.id);
    assert.equal(tokensAfter.length, tokensBefore.length, 'no session is opened');
    for (const [index, row] of tokensAfter.entries()) {
      const before = tokensBefore[index];
      assert.equal(row.id, before.id);
      assert.equal(row.tokenHash, before.tokenHash, 'the refresh token is not rotated');
      assert.equal(row.revokedAt, before.revokedAt);
      assert.equal(row.expiresAt.getTime(), before.expiresAt.getTime());
      if (row.id === guest.sessionId) {
        assert.ok(row.authenticatedAt!.getTime() > Date.now() - 60_000, 'this session counts as signed in now');
      } else {
        assert.equal(row.authenticatedAt?.getTime(), before.authenticatedAt?.getTime());
      }
    }
    await strategy.validate(jwtService.decode(signedUp.accessToken));
    const guestCode = await authService.requestFirstPhoneCode(guest, guestPhone, {});
    assert.deepEqual(await authService.linkFirstPhone(guest, guestPhone, guestCode.code!), { linked: true });
  });

  // A phone-free email account confirms by its own mailbox's sign-in code.
  const reader = await signIn('methods-reader@aarast.test');
  await ageSession(reader.actor.sessionId!);
  await assert.rejects(
    authService.removeAccountMethod(reader.actor, 'email'),
    refusedWith(403, 'ACCOUNT_SIGN_IN_AGAIN'),
  );
  // Another mailbox's code is claimed (a guess counts) and confirms nothing.
  const strangerKey = await challenge('methods-stranger@aarast.test', 'login');
  await assert.rejects(
    authService.confirmAccountSignIn(reader.actor, { email: 'methods-stranger@aarast.test', code }),
    refusedWith(403, 'ACCOUNT_CONFIRM_MISMATCH'),
  );
  assert.ok((await prisma.emailAuthChallenge.findUniqueOrThrow({ where: { key: strangerKey } })).consumedAt);
  const readerTokens = await sessionRows(reader.actor.id);
  // Its own mailbox: a wrong code counts toward the lock, the right one confirms.
  const readerKey = await challenge('methods-reader@aarast.test', 'login');
  await assert.rejects(
    authService.confirmAccountSignIn(reader.actor, { email: ' Methods-Reader@aarast.test ', code: otherCode(code) }),
    refusedWith(400, 'OTP_INVALID_OR_EXPIRED'),
  );
  assert.equal((await prisma.emailAuthChallenge.findUniqueOrThrow({ where: { key: readerKey } })).attempts, 1);
  assert.deepEqual(
    await authService.confirmAccountSignIn(reader.actor, { email: 'methods-reader@aarast.test', code }),
    { confirmed: true },
  );
  assert.equal((await sessionRows(reader.actor.id)).length, readerTokens.length, 'no session is opened');
  await assert.rejects(
    authService.removeAccountMethod(reader.actor, 'email'),
    refusedWith(409, 'ACCOUNT_LAST_METHOD'),
  );
  // Five wrong confirmation codes lock the mailbox's code, the right one too.
  await ageSession(reader.actor.sessionId!);
  const lockKey = await challenge('methods-reader@aarast.test', 'login');
  for (let attempt = 0; attempt < 5; attempt += 1) {
    await assert.rejects(
      authService.confirmAccountSignIn(reader.actor, { email: 'methods-reader@aarast.test', code: otherCode(code) }),
      refusedWith(400, 'OTP_INVALID_OR_EXPIRED'),
    );
  }
  await assert.rejects(
    authService.confirmAccountSignIn(reader.actor, { email: 'methods-reader@aarast.test', code }),
    refusedWith(400, 'OTP_INVALID_OR_EXPIRED'),
  );
  assert.equal((await prisma.emailAuthChallenge.findUniqueOrThrow({ where: { key: lockKey } })).attempts, 5);

  // An email code locks after five wrong tries: the right one then fails too.
  const lockedEmail = 'methods-locked@aarast.test';
  const lockedKey = await challenge(lockedEmail, 'login');
  for (let attempt = 0; attempt < 5; attempt += 1) {
    await assert.rejects(authService.signInWithEmail(lockedEmail, otherCode(code)), refusedWith(400, 'OTP_INVALID_OR_EXPIRED'));
  }
  await assert.rejects(authService.signInWithEmail(lockedEmail, code), refusedWith(400, 'OTP_INVALID_OR_EXPIRED'));
  const locked = await prisma.emailAuthChallenge.findUniqueOrThrow({ where: { key: lockedKey } });
  assert.equal(locked.attempts, 5);
  assert.equal(locked.consumedAt, null);
  assert.equal(await prisma.user.count({ where: { loginEmail: lockedEmail } }), 0);
  console.log('PASS - Sign-in methods link and remove with the number\'s code at any session age, confirm an old phone-free session in place by its own Google or mailbox, tell the owner, end other sessions, keep the last way in and lock a guessed email code.');
}

async function main(): Promise<void> {
  try {
    await assertOperationsCannotManageAdmin();
    await assertEmailAccountSessionsWithoutPhone();
    await assertAccountMethodsNeedProofAndTellTheOwner();
    await assertOperationsCanManageNonAdminAndRevokeSessions();
    await assertSelfDisableIsRejected();
    await assertConcurrentDisableKeepsOneSuperAdmin();
    await assertSignedAccessRealmsStaySeparated();
    await assertConcurrentWrongOtpAttemptsRespectCeiling();
    await assertWrongCodesCountOnEveryPhonePath();
    await assertCorrectAndWrongOtpRaceHasOneWinner();
    await assertConcurrentLoginFailuresCannotBypassLock();
    console.log(
      'PASS - Phase 1 hierarchy, token realms, OTP ceilings, and login lockouts remain safe.',
    );
  } finally {
    await prisma.$disconnect();
  }
}

if (require.main === module) {
  main().catch((error) => {
    console.error(error instanceof Error ? error.message : String(error));
    process.exitCode = 1;
  });
}
