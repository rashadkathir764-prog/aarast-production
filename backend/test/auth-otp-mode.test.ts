import 'reflect-metadata';

import assert from 'node:assert/strict';
import { test } from 'node:test';
import { OtpPurpose, Prisma } from '@prisma/client';
import { plainToInstance } from 'class-transformer';
import { validate } from 'class-validator';
import { authService } from './support/owner-ports';
import { RequestOtpDto } from '../src/modules/identity/api/auth-dto/request-otp.dto';
import { VerifyOtpDto } from '../src/modules/identity/api/auth-dto/verify-otp.dto';
import { getJwtSecret } from '../src/modules/identity/internal/auth/jwt-secret';
import { OTP_DELIVERY_RESPONSE_BOUND_MS } from '../src/modules/identity/internal/auth/auth.service';
import { validateRuntimeEnvironment } from '../src/platform/config/runtime-environment';
import { otpDeliveryOutcomesTotal } from '../src/platform/observability/metrics';
import {
  DEFAULT_BREAKER_COOL_DOWN_MS,
  DEFAULT_BREAKER_FAILURES_TO_OPEN,
} from '../src/platform/otp-transport/channel-circuit-breaker';
import {
  openWaCircuitBreaker,
  resetOpenWaChannelHealth,
} from '../src/platform/otp-transport/openwa-channel-health';
import { createStrongRuntimeJwtSecret } from './support/runtime-secrets';

const safeOtpUnavailableMessage =
  'لم نتمكن من إرسال الرمز على واتساب. يجب أن يكون الرقم صحيحًا وعليه واتساب، والمحاولة مجددًا تنجح غالبًا.';
const strongRuntimeJwtSecret = createStrongRuntimeJwtSecret();

async function otpDeliveryMetricValue(purpose: OtpPurpose, outcome: string): Promise<number> {
  const metric = await otpDeliveryOutcomesTotal.get();
  return (
    metric.values.find(
      (value) => value.labels.purpose === purpose && value.labels.outcome === outcome,
    )?.value ?? 0
  );
}

function isOtpDeliveryUnavailable(error: any): boolean {
  const response = error.getResponse?.();
  return (
    error.getStatus?.() === 503 &&
    response?.statusCode === 503 &&
    response?.code === 'OTP_DELIVERY_UNAVAILABLE' &&
    response?.message === safeOtpUnavailableMessage
  );
}

type StoredOtp = {
  id: string;
  phone: string;
  purpose: OtpPurpose;
  codeHash: string;
  expiresAt: Date;
  maxAttempts: number;
  attempts: number;
  consumedAt: Date | null;
  createdAt: Date;
};

function createService(otpDispatchQuota?: { consume: (...args: any[]) => Promise<unknown> }) {
  const otps: StoredOtp[] = [];
  let sequence = 0;
  const verifiedUser: any = {
    id: 'user-1',
    name: 'Verified User',
    phone: '+967777123456',
    email: null,
    passwordHash: 'unused',
    appPasswordHash: null,
    role: 'USER',
    adminRole: null,
    appRole: 'WEDDING_USER',
    status: 'ACTIVE',
    phoneVerifiedAt: new Date(),
    lastLoginAt: null,
    avatarUrl: null,
    locale: 'ar',
    activeWeddingPlanId: null,
    onboardingPath: null,
    persona: null,
    onboardingCompletedAt: null,
    createdAt: new Date(),
    updatedAt: new Date(),
  };
  const prisma = {
    otpCode: {
      updateMany: async ({ where, data }: any) => {
        let count = 0;
        for (const otp of otps) {
          const matches =
            (where.id === undefined || otp.id === where.id) &&
            (where.phone === undefined || otp.phone === where.phone) &&
            (where.purpose === undefined || otp.purpose === where.purpose) &&
            (where.consumedAt === undefined || otp.consumedAt === where.consumedAt) &&
            (where.expiresAt?.gt === undefined || otp.expiresAt > where.expiresAt.gt) &&
            (where.attempts?.lt === undefined || otp.attempts < where.attempts.lt);
          if (!matches) continue;
          if (data.attempts?.increment) {
            otp.attempts += data.attempts.increment;
          }
          Object.assign(otp, { ...data, attempts: otp.attempts });
          count += 1;
        }
        return { count };
      },
      create: async ({ data }: any) => {
        const otp = {
          id: `otp-${++sequence}`,
          phone: data.phone,
          purpose: data.purpose,
          codeHash: data.codeHash,
          expiresAt: data.expiresAt,
          maxAttempts: data.maxAttempts,
          attempts: 0,
          consumedAt: null,
          createdAt: new Date(Date.now() + sequence),
        };
        otps.push(otp);
        return otp;
      },
      findFirst: async ({ where }: any) => {
        return [...otps]
          .reverse()
          .find(
            (otp) =>
              otp.phone === where.phone &&
              otp.purpose === where.purpose &&
              otp.consumedAt === where.consumedAt,
          );
      },
      findUnique: async ({ where }: any) =>
        otps.find((otp) => otp.id === where.id) ?? null,
      update: async ({ where, data }: any) => {
        const otp = otps.find((item) => item.id === where.id);
        assert.ok(otp);
        Object.assign(otp, data);
        return otp;
      },
    },
    user: {
      findFirst: async ({ where }: any) => {
        const direct = typeof where.phone === 'string' ? where.phone : null;
        const variants: string[] = where.phone?.in ?? [];
        return direct === verifiedUser.phone || variants.includes(verifiedUser.phone)
          ? verifiedUser
          : null;
      },
      update: async ({ data }: any) => {
        Object.assign(verifiedUser, data);
        return verifiedUser;
      },
      findUnique: async ({ where }: any) =>
        where.id === verifiedUser.id ? verifiedUser : null,
    },
    $queryRaw: async () => [
      { id: verifiedUser.id, status: verifiedUser.status },
    ],
    $transaction: async (action: any) => action(prisma),
  };
  const jwtService = { sign: () => 'test-token' };
  return authService(
    prisma as any,
    jwtService as any,
    {} as any,
    otpDispatchQuota as any,
    { disconnectUser: () => undefined } as any,
  );
}

async function withEnv(env: Record<string, string | undefined>, action: () => Promise<void>) {
  const previous = new Map<string, string | undefined>();
  for (const key of Object.keys(env)) {
    previous.set(key, process.env[key]);
    if (env[key] === undefined) {
      delete process.env[key];
    } else {
      process.env[key] = env[key];
    }
  }

  try {
    await action();
  } finally {
    for (const [key, value] of previous) {
      if (value === undefined) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
  }
}

test('dev OTP request succeeds without a WhatsApp provider', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '123456',
      NODE_ENV: 'test',
    },
    async () => {
      const service = createService();
      const response = await service.requestOtp({
        phone: '777123456',
        purpose: OtpPurpose.VERIFY_PHONE,
      });

      assert.equal(response.delivery, 'LOCAL_DEV');
      assert.equal(response.code, '123456');
      assert.equal(response.message, 'رمز التحقق مؤقت للتجربة المحلية: 123456');
      assert.ok(response.expiresAt instanceof Date);
    },
  );
});

test('internal invite OTP purpose is unavailable through the general OTP DTOs', async () => {
  const requestErrors = await validate(
    plainToInstance(RequestOtpDto, {
      phone: '777123456',
      purpose: 'INVITE_ACCESS',
    }),
  );
  const verifyErrors = await validate(
    plainToInstance(VerifyOtpDto, {
      phone: '777123456',
      purpose: 'INVITE_ACCESS',
      code: '123456',
    }),
  );

  assert.ok(requestErrors.some((error) => error.property === 'purpose'));
  assert.ok(verifyErrors.some((error) => error.property === 'purpose'));
});

test('general AuthService OTP methods reject the internal invite purpose', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '123456',
      NODE_ENV: 'test',
    },
    async () => {
      const service = createService();
      await assert.rejects(
        () =>
          service.requestOtp({
            phone: '777123456',
            purpose: OtpPurpose.INVITE_ACCESS,
          }),
        /Unsupported OTP purpose/,
      );
      await assert.rejects(
        () =>
          service.verifyOtp({
            phone: '777123456',
            purpose: OtpPurpose.INVITE_ACCESS,
            code: '123456',
          }),
        /Unsupported OTP purpose/,
      );
    },
  );
});

test('dev OTP verifies with the configured development code', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '654321',
      NODE_ENV: 'test',
    },
    async () => {
      const service = createService();
      await service.requestOtp({
        phone: '777123456',
        purpose: OtpPurpose.VERIFY_PHONE,
      });

      const response = await service.verifyOtp({
        phone: '777123456',
        purpose: OtpPurpose.VERIFY_PHONE,
        code: '654321',
      });

      assert.equal(response.verified, true);
      assert.equal(response.purpose, OtpPurpose.VERIFY_PHONE);
    },
  );
});

test('development OTP code is rejected outside dev OTP mode', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '123456',
      NODE_ENV: 'test',
    },
    async () => {
      const service = createService();
      await service.requestOtp({
        phone: '777123456',
        purpose: OtpPurpose.VERIFY_PHONE,
      });

      process.env.AUTH_OTP_MODE = 'whatsapp';
      await assert.rejects(
        () =>
          service.verifyOtp({
            phone: '777123456',
            purpose: OtpPurpose.VERIFY_PHONE,
            code: '123456',
          }),
        /OTP code is invalid or expired/,
      );
    },
  );
});

test('disabled OTP mode rejects a previously issued code without claiming it', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '654321',
      NODE_ENV: 'test',
    },
    async () => {
      const service = createService();
      await service.requestOtp({
        phone: '777123456',
        purpose: OtpPurpose.VERIFY_PHONE,
      });
      process.env.AUTH_OTP_MODE = 'disabled';
      delete process.env.AUTH_DEV_OTP_CODE;
      await assert.rejects(
        () => service.verifyOtp({
          phone: '777123456',
          purpose: OtpPurpose.VERIFY_PHONE,
          code: '654321',
        }),
        isOtpDeliveryUnavailable,
      );
    },
  );
});

test('production with unconfigured OTP returns a safe user-facing error', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: undefined,
      AUTH_DEV_OTP_CODE: undefined,
      NODE_ENV: 'production',
    },
    async () => {
      const service = createService();
      await assert.rejects(
        () =>
          service.requestOtp({
            phone: '777123456',
            purpose: OtpPurpose.VERIFY_PHONE,
          }),
        isOtpDeliveryUnavailable,
      );
    },
  );
});

test('production does not enable dev OTP even if AUTH_OTP_MODE is dev', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '123456',
      NODE_ENV: 'production',
    },
    async () => {
      const service = createService();
      await assert.rejects(
        () =>
          service.requestOtp({
            phone: '777123456',
            purpose: OtpPurpose.VERIFY_PHONE,
          }),
        isOtpDeliveryUnavailable,
      );
    },
  );
});

test('an unavailable OTP channel configuration returns the stable 503 contract', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'openwa',
      OPENWA_BASE_URL: undefined,
      OPENWA_SESSION_ID: undefined,
      OPENWA_API_KEY: undefined,
      NODE_ENV: 'test',
    },
    async () => {
      const unavailableBefore = await otpDeliveryMetricValue(
        OtpPurpose.VERIFY_PHONE,
        'unavailable',
      );
      const service = createService({ consume: async () => undefined });
      await assert.rejects(
        () =>
          service.requestOtp({
            phone: '777123456',
            purpose: OtpPurpose.VERIFY_PHONE,
          }),
        isOtpDeliveryUnavailable,
      );
      assert.equal(
        await otpDeliveryMetricValue(OtpPurpose.VERIFY_PHONE, 'unavailable'),
        unavailableBefore + 1,
      );
    },
  );
});

test('OpenWA mode consumes the durable quota before delivering a code', async () => {
  const originalFetch = globalThis.fetch;
  const consumed: Array<{ phone: string; ip?: string | null }> = [];
  await withEnv(
    {
      AUTH_OTP_MODE: 'openwa',
      OPENWA_BASE_URL: 'http://openwa:3000',
      OPENWA_SESSION_ID: 'aarast-otp',
      OPENWA_API_KEY: 'a-secure-openwa-api-key-for-tests-only',
      NODE_ENV: 'test',
    },
    async () => {
      const deliveredBefore = await otpDeliveryMetricValue(OtpPurpose.VERIFY_PHONE, 'delivered');
      globalThis.fetch = async () =>
        new Response(
          JSON.stringify({
            messageId: 'wa-message-id',
            timestamp: 1706868000,
            deliveryStatus: 'DELIVERED',
          }),
          {
            status: 201,
            headers: { 'content-type': 'application/json' },
          },
        );
      const service = createService({
        consume: async (phone: string, context: { ip?: string | null }) => {
          consumed.push({ phone, ip: context.ip });
        },
      });

      try {
        const response = await service.requestOtp(
          { phone: '777123456', purpose: OtpPurpose.VERIFY_PHONE },
          { ip: '203.0.113.10' },
        );
        assert.equal(response.delivery, 'WHATSAPP');
        assert.equal(response.code, undefined);
        assert.deepEqual(consumed, [{ phone: '+967777123456', ip: '203.0.113.10' }]);
        assert.equal(
          await otpDeliveryMetricValue(OtpPurpose.VERIFY_PHONE, 'delivered'),
          deliveredBefore + 1,
        );
        const metric = await otpDeliveryOutcomesTotal.get();
        for (const value of metric.values) {
          assert.deepEqual(Object.keys(value.labels), ['purpose', 'outcome']);
        }
      } finally {
        globalThis.fetch = originalFetch;
      }
    },
  );
});

// The thirty planted faults (mutant 15): only OpenWA's and the development
// mode's quota were tested, so a quota kept for OpenWA alone let the official
// WhatsApp channel send codes with no allowance at all.
test('Meta WhatsApp mode consumes the durable quota before delivering a code', async () => {
  const originalFetch = globalThis.fetch;
  const consumed: Array<{ phone: string; ip?: string | null }> = [];
  await withEnv(
    {
      AUTH_OTP_MODE: 'whatsapp',
      WHATSAPP_GRAPH_API_VERSION: 'v23.0',
      WHATSAPP_PHONE_NUMBER_ID: '123456789',
      WHATSAPP_ACCESS_TOKEN: 'a-secure-meta-access-token-for-tests-only',
      WHATSAPP_OTP_TEMPLATE_NAME: 'aarast_authentication_code',
      WHATSAPP_OTP_TEMPLATE_LANGUAGE: 'ar',
      NODE_ENV: 'test',
    },
    async () => {
      globalThis.fetch = async () =>
        new Response(JSON.stringify({ messages: [{ id: 'wamid.test' }] }), {
          status: 200,
          headers: { 'content-type': 'application/json' },
        });
      const service = createService({
        consume: async (phone: string, context: { ip?: string | null }) => {
          consumed.push({ phone, ip: context.ip });
        },
      });

      try {
        const response = await service.requestOtp(
          { phone: '777123456', purpose: OtpPurpose.REGISTER },
          { ip: '203.0.113.11' },
        );
        assert.equal(response.delivery, 'WHATSAPP');
        assert.equal(response.code, undefined);
        assert.deepEqual(consumed, [{ phone: '+967777123456', ip: '203.0.113.11' }]);
      } finally {
        globalThis.fetch = originalFetch;
      }
    },
  );
});

test('OpenWA uncertain delivery keeps the OTP active and returns a safe notice', async () => {
  const originalFetch = globalThis.fetch;
  await withEnv(
    {
      AUTH_OTP_MODE: 'openwa',
      OPENWA_BASE_URL: 'http://openwa:3000',
      OPENWA_SESSION_ID: 'aarast-otp',
      OPENWA_API_KEY: 'a-secure-openwa-api-key-for-tests-only',
      NODE_ENV: 'test',
    },
    async () => {
      const uncertainBefore = await otpDeliveryMetricValue(OtpPurpose.RESET_PASSWORD, 'uncertain');
      globalThis.fetch = async () =>
        new Response(JSON.stringify({ code: 'DELIVERY_UNCERTAIN' }), {
          status: 503,
          headers: { 'content-type': 'application/json' },
        });
      const service = createService({ consume: async () => undefined });

      try {
        const response = await service.requestOtp({
          phone: '777123456',
          purpose: OtpPurpose.RESET_PASSWORD,
        });
        assert.equal(response.delivery, 'WHATSAPP');
        assert.equal(response.code, undefined);
        assert.match(response.message ?? '', /إذا وصلك الرمز/);

        const activeOtp = await (service as any).prisma.otpCode.findFirst({
          where: {
            phone: '+967777123456',
            purpose: OtpPurpose.RESET_PASSWORD,
            consumedAt: null,
          },
        });
        assert.ok(activeOtp, 'the possibly delivered OTP must remain active');
        assert.equal(
          await otpDeliveryMetricValue(OtpPurpose.RESET_PASSWORD, 'uncertain'),
          uncertainBefore + 1,
        );
      } finally {
        globalThis.fetch = originalFetch;
      }
    },
  );
});

test('Meta 5xx delivery uncertainty keeps the OTP active', async () => {
  const originalFetch = globalThis.fetch;
  await withEnv(
    {
      AUTH_OTP_MODE: 'whatsapp',
      WHATSAPP_GRAPH_API_VERSION: 'v23.0',
      WHATSAPP_PHONE_NUMBER_ID: '123456789',
      WHATSAPP_ACCESS_TOKEN: 'a-secure-meta-access-token-for-tests-only',
      WHATSAPP_OTP_TEMPLATE_NAME: 'aarast_authentication_code',
      WHATSAPP_OTP_TEMPLATE_LANGUAGE: 'ar',
      NODE_ENV: 'test',
    },
    async () => {
      globalThis.fetch = async () =>
        new Response('{"provider_detail":"must-not-escape"}', {
          status: 503,
          headers: { 'content-type': 'application/json' },
        });
      const service = createService({ consume: async () => undefined });

      try {
        const response = await service.requestOtp({
          phone: '777123456',
          purpose: OtpPurpose.REGISTER,
        });
        assert.equal(response.delivery, 'WHATSAPP');
        assert.equal(response.deliveryStatus, 'UNCERTAIN');
        assert.equal(response.code, undefined);
        assert.doesNotMatch(response.message ?? '', /must-not-escape|777123456/);

        const activeOtp = await (service as any).prisma.otpCode.findFirst({
          where: {
            phone: '+967777123456',
            purpose: OtpPurpose.REGISTER,
            consumedAt: null,
          },
        });
        assert.ok(activeOtp, 'an OTP behind a Meta 5xx must remain active');
      } finally {
        globalThis.fetch = originalFetch;
      }
    },
  );
});

test('Meta explicit 4xx rejection consumes the newly-created OTP', async () => {
  const originalFetch = globalThis.fetch;
  await withEnv(
    {
      AUTH_OTP_MODE: 'whatsapp',
      WHATSAPP_GRAPH_API_VERSION: 'v23.0',
      WHATSAPP_PHONE_NUMBER_ID: '123456789',
      WHATSAPP_ACCESS_TOKEN: 'a-secure-meta-access-token-for-tests-only',
      WHATSAPP_OTP_TEMPLATE_NAME: 'aarast_authentication_code',
      WHATSAPP_OTP_TEMPLATE_LANGUAGE: 'ar',
      NODE_ENV: 'test',
    },
    async () => {
      globalThis.fetch = async () =>
        new Response('{"provider_detail":"must-not-escape"}', {
          status: 400,
          headers: { 'content-type': 'application/json' },
        });
      const service = createService({ consume: async () => undefined });

      try {
        await assert.rejects(
          () =>
            service.requestOtp({
              phone: '777123456',
              purpose: OtpPurpose.REGISTER,
            }),
          isOtpDeliveryUnavailable,
        );
        const activeOtp = await (service as any).prisma.otpCode.findFirst({
          where: {
            phone: '+967777123456',
            purpose: OtpPurpose.REGISTER,
            consumedAt: null,
          },
        });
        assert.equal(activeOtp, undefined);
      } finally {
        globalThis.fetch = originalFetch;
      }
    },
  );
});

test('OpenWA gateway failures without a definitive code keep the OTP active', async () => {
  const originalFetch = globalThis.fetch;
  await withEnv(
    {
      AUTH_OTP_MODE: 'openwa',
      OPENWA_BASE_URL: 'http://openwa:3000',
      OPENWA_SESSION_ID: 'aarast-otp',
      OPENWA_API_KEY: 'a-secure-openwa-api-key-for-tests-only',
      NODE_ENV: 'test',
    },
    async () => {
      globalThis.fetch = async () =>
        new Response('<html>bad gateway</html>', {
          status: 502,
          headers: { 'content-type': 'text/html' },
        });
      const service = createService({ consume: async () => undefined });

      try {
        const response = await service.requestOtp({
          phone: '777123456',
          purpose: OtpPurpose.RESET_PASSWORD,
        });
        assert.equal(response.delivery, 'WHATSAPP');
        assert.equal(response.code, undefined);
        const activeOtp = await (service as any).prisma.otpCode.findFirst({
          where: {
            phone: '+967777123456',
            purpose: OtpPurpose.RESET_PASSWORD,
            consumedAt: null,
          },
        });
        assert.ok(activeOtp, 'an OTP behind an unknown gateway failure must remain active');
      } finally {
        globalThis.fetch = originalFetch;
      }
    },
  );
});

test('OpenWA definitive 5xx delivery failures consume the OTP and return 503', async () => {
  const originalFetch = globalThis.fetch;
  resetOpenWaChannelHealth();
  await withEnv(
    {
      AUTH_OTP_MODE: 'openwa',
      OPENWA_BASE_URL: 'http://openwa:3000',
      OPENWA_SESSION_ID: 'aarast-otp',
      OPENWA_API_KEY: 'a-secure-openwa-api-key-for-tests-only',
      NODE_ENV: 'test',
    },
    async () => {
      try {
        const rejectedBefore = await otpDeliveryMetricValue(OtpPurpose.RESET_PASSWORD, 'rejected');
        const notAttemptedBefore = await otpDeliveryMetricValue(
          OtpPurpose.RESET_PASSWORD,
          'not_attempted',
        );
        // D160 step 2: REJECTED is the recipient's (a number without
        // WhatsApp); NOT_ATTEMPTED is the channel's and says so instead.
        for (const [code, refusal] of [
          ['NOT_ATTEMPTED', isOtpChannelUnavailable],
          ['REJECTED', isOtpDeliveryUnavailable],
        ] as const) {
          globalThis.fetch = async () =>
            new Response(JSON.stringify({ code }), {
              status: 503,
              headers: { 'content-type': 'application/json' },
            });
          const service = createService({ consume: async () => undefined });
          await assert.rejects(
            () =>
              service.requestOtp({
                phone: '777123456',
                purpose: OtpPurpose.RESET_PASSWORD,
              }),
            refusal,
          );
          const activeOtp = await (service as any).prisma.otpCode.findFirst({
            where: {
              phone: '+967777123456',
              purpose: OtpPurpose.RESET_PASSWORD,
              consumedAt: null,
            },
          });
          assert.equal(activeOtp, undefined);
        }
        assert.equal(
          await otpDeliveryMetricValue(OtpPurpose.RESET_PASSWORD, 'rejected'),
          rejectedBefore + 1,
        );
        assert.equal(
          await otpDeliveryMetricValue(OtpPurpose.RESET_PASSWORD, 'not_attempted'),
          notAttemptedBefore + 1,
        );
      } finally {
        globalThis.fetch = originalFetch;
        resetOpenWaChannelHealth();
      }
    },
  );
});

const openWaTestEnvironment = {
  AUTH_OTP_MODE: 'openwa',
  OPENWA_BASE_URL: 'http://openwa:3000',
  OPENWA_SESSION_ID: 'aarast-otp',
  OPENWA_API_KEY: 'a-secure-openwa-api-key-for-tests-only',
  NODE_ENV: 'test',
};

/** A fetch that stays open until the test releases WhatsApp's answer. */
function heldOpenWaFetch() {
  let markCalled!: () => void;
  const called = new Promise<void>((resolve) => {
    markCalled = resolve;
  });
  let release!: (response: Response) => void;
  const answer = new Promise<Response>((resolve) => {
    release = resolve;
  });
  const fetch = (async () => {
    markCalled();
    return answer;
  }) as unknown as typeof globalThis.fetch;
  return { fetch, called, release };
}

async function letPendingCallbacksRun() {
  for (let round = 0; round < 5; round += 1) {
    await new Promise((resolve) => setImmediate(resolve));
  }
}

async function findActiveOtp(service: any, purpose: OtpPurpose) {
  return service.prisma.otpCode.findFirst({
    where: { phone: '+967777123456', purpose, consumedAt: null },
  });
}

test('a slow OpenWA receipt is answered as UNCERTAIN at the bound and recorded when it lands', async (t) => {
  const originalFetch = globalThis.fetch;
  await withEnv(openWaTestEnvironment, async () => {
    const purpose = OtpPurpose.VERIFY_PHONE;
    const deliveredBefore = await otpDeliveryMetricValue(purpose, 'delivered');
    const uncertainBefore = await otpDeliveryMetricValue(purpose, 'uncertain');
    const held = heldOpenWaFetch();
    globalThis.fetch = held.fetch;
    t.mock.timers.enable({ apis: ['setTimeout'] });
    const service = createService({ consume: async () => undefined });
    try {
      let answered = false;
      const pending = service
        .requestOtp({ phone: '777123456', purpose })
        .finally(() => {
          answered = true;
        });
      await held.called;
      await letPendingCallbacksRun();
      t.mock.timers.tick(OTP_DELIVERY_RESPONSE_BOUND_MS - 1);
      await letPendingCallbacksRun();
      assert.equal(answered, false, 'a delivery inside the bound is still awaited');

      t.mock.timers.tick(1);
      await letPendingCallbacksRun();
      assert.equal(answered, true, 'the answer must not wait for the receipt past the bound');
      const response = await pending;
      assert.equal(response.delivery, 'WHATSAPP');
      assert.equal(response.deliveryStatus, 'UNCERTAIN');
      assert.equal(response.code, undefined);
      assert.match(response.message ?? '', /إذا وصلك الرمز/);
      assert.ok(await findActiveOtp(service, purpose), 'the code stays usable meanwhile');

      held.release(
        new Response(
          JSON.stringify({
            messageId: 'wa-message-id',
            timestamp: 1706868000,
            deliveryStatus: 'DELIVERED',
          }),
          { status: 201, headers: { 'content-type': 'application/json' } },
        ),
      );
      await service.onModuleDestroy();

      assert.equal(await otpDeliveryMetricValue(purpose, 'delivered'), deliveredBefore + 1);
      assert.equal(await otpDeliveryMetricValue(purpose, 'uncertain'), uncertainBefore);
      assert.ok(await findActiveOtp(service, purpose), 'a delivered code stays usable');
    } finally {
      globalThis.fetch = originalFetch;
      t.mock.timers.reset();
    }
  });
});

test('a slow OpenWA delivery that later fails definitively consumes the code in the background', async (t) => {
  const originalFetch = globalThis.fetch;
  await withEnv(openWaTestEnvironment, async () => {
    const purpose = OtpPurpose.RESET_PASSWORD;
    const rejectedBefore = await otpDeliveryMetricValue(purpose, 'rejected');
    const held = heldOpenWaFetch();
    globalThis.fetch = held.fetch;
    t.mock.timers.enable({ apis: ['setTimeout'] });
    const service = createService({ consume: async () => undefined });
    try {
      let answered = false;
      const pending = service.requestOtp({ phone: '777123456', purpose }).finally(() => {
        answered = true;
      });
      await held.called;
      await letPendingCallbacksRun();
      t.mock.timers.tick(OTP_DELIVERY_RESPONSE_BOUND_MS);
      await letPendingCallbacksRun();
      assert.equal(answered, true, 'the answer must not wait for the receipt past the bound');
      const response = await pending;
      assert.equal(response.deliveryStatus, 'UNCERTAIN');

      held.release(
        new Response(JSON.stringify({ code: 'REJECTED' }), {
          status: 503,
          headers: { 'content-type': 'application/json' },
        }),
      );
      await service.onModuleDestroy();

      assert.equal(await findActiveOtp(service, purpose), undefined);
      assert.equal(await otpDeliveryMetricValue(purpose, 'rejected'), rejectedBefore + 1);
    } finally {
      globalThis.fetch = originalFetch;
      t.mock.timers.reset();
    }
  });
});

test('a late delivery whose bookkeeping fails is logged, never an unhandled rejection', async (t) => {
  const originalFetch = globalThis.fetch;
  await withEnv(openWaTestEnvironment, async () => {
    const unhandled: unknown[] = [];
    const onUnhandled = (reason: unknown) => unhandled.push(reason);
    process.on('unhandledRejection', onUnhandled);
    const held = heldOpenWaFetch();
    globalThis.fetch = held.fetch;
    t.mock.timers.enable({ apis: ['setTimeout'] });
    const service = createService({ consume: async () => undefined });
    try {
      let answered = false;
      const pending = service
        .requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN })
        .finally(() => {
          answered = true;
        });
      await held.called;
      await letPendingCallbacksRun();
      t.mock.timers.tick(OTP_DELIVERY_RESPONSE_BOUND_MS);
      await letPendingCallbacksRun();
      assert.equal(answered, true, 'the answer must not wait for the receipt past the bound');
      assert.equal((await pending).deliveryStatus, 'UNCERTAIN');

      (service as any).prisma.otpCode.updateMany = async () => {
        throw new Error('database went away');
      };
      held.release(
        new Response(JSON.stringify({ code: 'NOT_ATTEMPTED' }), {
          status: 503,
          headers: { 'content-type': 'application/json' },
        }),
      );
      await service.onModuleDestroy();
      await letPendingCallbacksRun();
      assert.deepEqual(unhandled, []);
    } finally {
      process.off('unhandledRejection', onUnhandled);
      globalThis.fetch = originalFetch;
      t.mock.timers.reset();
    }
  });
});

test('dev OTP mode never consumes the production delivery quota', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '123456',
      NODE_ENV: 'test',
    },
    async () => {
      let consumed = false;
      const service = createService({
        consume: async () => {
          consumed = true;
        },
      });
      await service.requestOtp({
        phone: '777123456',
        purpose: OtpPurpose.VERIFY_PHONE,
      });
      assert.equal(consumed, false);
    },
  );
});

test('exhausted OTP write retries return the stable availability contract', async () => {
  await withEnv(
    {
      AUTH_OTP_MODE: 'dev',
      AUTH_DEV_OTP_CODE: '123456',
      NODE_ENV: 'test',
    },
    async () => {
      const service = createService({ consume: async () => undefined });
      let attempts = 0;
      (service as any).prisma.$transaction = async () => {
        attempts += 1;
        throw new Prisma.PrismaClientKnownRequestError('serialization conflict', {
          code: 'P2034',
          clientVersion: 'test',
        });
      };

      await assert.rejects(
        () =>
          service.requestOtp({
            phone: '777123456',
            purpose: OtpPurpose.LOGIN,
          }),
        isOtpDeliveryUnavailable,
      );
      assert.equal(attempts, 3);
    },
  );
});

test('production JWT secret rejects weak values without disclosing them', async () => {
  for (const weakSecret of [
    'short-but-not-placeholder',
    'a'.repeat(64),
    'replace-with-strong-jwt-access-secret',
    'replace-with-at-least-32-random-characters',
    // RA-BE-176: the placeholder words the contribution key refuses.
    'change-me-Q7mX2pL9vR4nK8tY1cF6hJ3wB5zD0sG7aE2u',
  ]) {
    await withEnv(
      {
        JWT_SECRET: weakSecret,
        NODE_ENV: 'production',
      },
      async () => {
        assert.throws(
          () => getJwtSecret(),
          (error: Error) => {
            assert.doesNotMatch(error.message, new RegExp(weakSecret));
            return true;
          },
        );
      },
    );
  }
});

test('production JWT secret accepts a high-entropy value', async () => {
  await withEnv(
    {
      JWT_SECRET: strongRuntimeJwtSecret,
      NODE_ENV: 'production',
    },
    async () => {
      assert.equal(
        getJwtSecret(),
        process.env.JWT_SECRET,
      );
    },
  );
});

test('production runtime fails before boot on a weak JWT secret', () => {
  const weakSecret = 'ab'.repeat(32);
  assert.throws(
    () =>
      validateRuntimeEnvironment({
        DATABASE_URL: 'postgresql://runtime.invalid/aarast',
        JWT_SECRET: weakSecret,
        NODE_ENV: 'production',
        AUTH_OTP_MODE: 'disabled',
        AUTH_LOGIN_THROTTLE_PEPPER:
          'Y9pM4vQ7xD2kR8nT5cF1hJ6wB3zL0sG4',
      }, getJwtSecret),
    (error: Error) => {
      assert.doesNotMatch(error.message, new RegExp(weakSecret));
      assert.match(error.message, /JWT_SECRET/);
      return true;
    },
  );
});

test('a Staging deployment identity cannot boot against a Production database', () => {
  const base = {
    NODE_ENV: 'production',
    JWT_SECRET: strongRuntimeJwtSecret,
    AUTH_LOGIN_THROTTLE_PEPPER: 'Y9pM4vQ7xD2kR8nT5cF1hJ6wB3zL0sG4',
    CONTRIBUTION_ACTOR_REF_SECRET: 'P3kW8nB1xV6cR9tL2mF5hQ7jD0sZ4gAe',
    AUTH_OTP_MODE: 'disabled',
    PUSH_NOTIFICATIONS_ENABLED: 'false',
    AARAST_DEPLOYMENT_TIER: 'staging',
    DATABASE_URL: 'postgresql://runtime:unused@postgres:5432/aarast_staging',
    POSTGRES_DB: 'aarast_staging',
    AARAST_DB_EXPECTED_ROLE: 'aarast_stage_runtime',
    INVITE_PUBLIC_ORIGIN: 'https://staging.example.org',
  };
  assert.doesNotThrow(() => validateRuntimeEnvironment(base, getJwtSecret));
  assert.throws(
    () => validateRuntimeEnvironment({
      ...base,
      DATABASE_URL: 'postgresql://runtime:unused@production-db:5432/aarast_production',
      POSTGRES_DB: 'aarast_production',
    }, getJwtSecret),
    /Staging deployment identity/,
  );
});

test('controlled cutover requires the unique Staging database alias and rejects ambiguous legacy DNS', () => {
  const base = {
    NODE_ENV: 'production', JWT_SECRET: strongRuntimeJwtSecret,
    AUTH_LOGIN_THROTTLE_PEPPER: 'Y9pM4vQ7xD2kR8nT5cF1hJ6wB3zL0sG4',
    CONTRIBUTION_ACTOR_REF_SECRET: 'P3kW8nB1xV6cR9tL2mF5hQ7jD0sZ4gAe',
    AARAST_DEPLOYMENT_TIER: 'staging',
    AARAST_STAGING_ROUTE_PROFILE: 'aarast-controlled-cutover',
    DATABASE_URL: 'postgresql://runtime:unused@aarast-staging-postgres:5432/aarast_staging',
    POSTGRES_DB: 'aarast_staging', AARAST_DB_EXPECTED_ROLE: 'aarast_stage_runtime',
    AUTH_OTP_MODE: 'disabled', PUSH_NOTIFICATIONS_ENABLED: 'false',
    INVITE_PUBLIC_ORIGIN: 'https://staging.example.org',
  };
  assert.doesNotThrow(() => validateRuntimeEnvironment(base, getJwtSecret));
  for (const hostname of ['postgres', 'aarast-postgres-prod', 'production-db']) {
    assert.throws(() => validateRuntimeEnvironment({ ...base,
      DATABASE_URL: `postgresql://runtime:unused@${hostname}:5432/aarast_staging`,
    }, getJwtSecret), /Staging deployment identity/);
  }
  assert.throws(() => validateRuntimeEnvironment({ ...base,
    AARAST_STAGING_ROUTE_PROFILE: 'unknown',
  }, getJwtSecret), /Staging deployment identity/);
});

test('Staging runtime rejects Production Firebase and the old shared OpenWA endpoint', () => {
  const base = {
    NODE_ENV: 'production',
    JWT_SECRET: strongRuntimeJwtSecret,
    AUTH_LOGIN_THROTTLE_PEPPER: 'Y9pM4vQ7xD2kR8nT5cF1hJ6wB3zL0sG4',
    CONTRIBUTION_ACTOR_REF_SECRET: 'P3kW8nB1xV6cR9tL2mF5hQ7jD0sZ4gAe',
    AARAST_DEPLOYMENT_TIER: 'staging',
    DATABASE_URL: 'postgresql://runtime:unused@postgres:5432/aarast_staging',
    POSTGRES_DB: 'aarast_staging',
    AARAST_DB_EXPECTED_ROLE: 'aarast_stage_runtime',
    AUTH_OTP_MODE: 'disabled',
    PUSH_NOTIFICATIONS_ENABLED: 'false',
  };
  assert.throws(() => validateRuntimeEnvironment({
    ...base,
    PUSH_NOTIFICATIONS_ENABLED: 'true',
    FIREBASE_PROJECT_ID: 'aarast-d62e9',
    GOOGLE_APPLICATION_CREDENTIALS: '/run/aarast-firebase/service-account.json',
  }, getJwtSecret), /Staging Firebase/);
  assert.throws(() => validateRuntimeEnvironment({
    ...base,
    AUTH_ADMIN_FIREBASE_PROJECT_ID: 'aarast-d62e9',
  }, getJwtSecret), /Staging Firebase Authentication/);
  assert.throws(() => validateRuntimeEnvironment({
    ...base,
    AUTH_OTP_MODE: 'openwa',
    OPENWA_BASE_URL: 'http://aarast-openwa-otp:2785',
    OPENWA_CREDENTIAL_FILE: '/run/aarast-openwa-staging/openwa.env',
  }, getJwtSecret), /Staging OpenWA/);
  assert.throws(() => validateRuntimeEnvironment({
    ...base,
    AUTH_OTP_MODE: 'whatsapp',
  }, getJwtSecret), /Staging OpenWA/);
});

// D160 step 2 (openwa.md 4.5): a channel that is down on our side spends
// nothing of anyone's and ends nobody's code.
// LANGUAGE.md: one idea per sentence; the server does not know the reader's
// gender, so it asks nothing in the imperative.
const channelUnavailableMessage =
  'لم يُرسل الرمز. رسائل واتساب متوقفة عندنا الآن. يمكن طلبه بعد قليل.';

function isOtpChannelUnavailable(error: any): boolean {
  const response = error.getResponse?.();
  return (
    error.getStatus?.() === 503 &&
    response?.statusCode === 503 &&
    response?.code === 'OTP_CHANNEL_UNAVAILABLE' &&
    response?.message === channelUnavailableMessage
  );
}

/** A quota that counts what it spent and what it gave back. */
function countingQuota() {
  const ledger = { consumed: 0, refunded: 0 };
  const quota = {
    consume: async () => {
      ledger.consumed += 1;
      let used = false;
      return {
        refund: async () => {
          if (used) return false;
          used = true;
          ledger.refunded += 1;
          return true;
        },
      };
    },
  };
  return { ledger, quota };
}

function openWaJson(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

const openWaDelivered = () =>
  openWaJson(201, { messageId: 'wa-message-id', timestamp: 1706868000, deliveryStatus: 'DELIVERED' });

function openWaFailsWith(code: string, syscall = 'connect') {
  return () => {
    throw Object.assign(new TypeError('fetch failed'), {
      cause: Object.assign(new Error(`${syscall} ${code}`), { code, syscall }),
    });
  };
}

/** OpenWA's two routes: the readiness probe and the send. */
function openWaRoutes(send: () => Response) {
  const calls = { send: 0, ready: 0 };
  const fetch = (async (url: string | URL) => {
    if (String(url).endsWith('/otp-readiness')) {
      calls.ready += 1;
      return openWaJson(200, { ready: true, transientText: true });
    }
    calls.send += 1;
    return send();
  }) as unknown as typeof globalThis.fetch;
  return { fetch, calls };
}

function countCreatedCodes(service: any) {
  const counter = { created: 0 };
  const create = service.prisma.otpCode.create;
  service.prisma.otpCode.create = async (args: unknown) => {
    counter.created += 1;
    return create(args);
  };
  return counter;
}

test('D160: OpenWA unreachable spends no quota, keeps the earlier code, and answers the same for every number', async () => {
  const originalFetch = globalThis.fetch;
  resetOpenWaChannelHealth();
  await withEnv(openWaTestEnvironment, async () => {
    const { ledger, quota } = countingQuota();
    const service = createService(quota);
    try {
      globalThis.fetch = openWaRoutes(openWaDelivered).fetch;
      await service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN });
      const earlier = await findActiveOtp(service, OtpPurpose.LOGIN);
      assert.ok(earlier, 'the first code was sent and is live');
      const notAttemptedBefore = await otpDeliveryMetricValue(OtpPurpose.LOGIN, 'not_attempted');

      globalThis.fetch = openWaRoutes(openWaFailsWith('ECONNREFUSED')).fetch;
      let forRegistered: any;
      await assert.rejects(
        () => service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN }),
        (error: any) => {
          forRegistered = error;
          return isOtpChannelUnavailable(error);
        },
      );
      assert.deepEqual(ledger, { consumed: 2, refunded: 1 }, 'the unsent code gave its quota back');
      const stillActive = await findActiveOtp(service, OtpPurpose.LOGIN);
      assert.equal(stillActive?.id, earlier.id, 'the code the person already holds still works');

      let forStranger: any;
      await assert.rejects(
        () => service.requestOtp({ phone: '777000111', purpose: OtpPurpose.LOGIN }),
        (error: any) => {
          forStranger = error;
          return isOtpChannelUnavailable(error);
        },
      );
      assert.deepEqual(forStranger.getResponse(), forRegistered.getResponse());
      assert.equal(
        await otpDeliveryMetricValue(OtpPurpose.LOGIN, 'not_attempted'),
        notAttemptedBefore + 2,
      );
    } finally {
      globalThis.fetch = originalFetch;
      resetOpenWaChannelHealth();
    }
  });
});

test('D160: after three channel failures the breaker refuses before any quota or code is touched', async () => {
  const originalFetch = globalThis.fetch;
  resetOpenWaChannelHealth();
  await withEnv(openWaTestEnvironment, async () => {
    const { ledger, quota } = countingQuota();
    const service = createService(quota);
    try {
      globalThis.fetch = openWaRoutes(openWaDelivered).fetch;
      await service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN });
      const earlier = await findActiveOtp(service, OtpPurpose.LOGIN);

      const down = openWaRoutes(openWaFailsWith('ECONNREFUSED'));
      globalThis.fetch = down.fetch;
      for (let i = 0; i < DEFAULT_BREAKER_FAILURES_TO_OPEN; i += 1) {
        await assert.rejects(
          () => service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN }),
          isOtpChannelUnavailable,
        );
      }
      assert.equal(openWaCircuitBreaker().state(), 'open');

      const refusedBefore = await otpDeliveryMetricValue(OtpPurpose.LOGIN, 'circuit_open');
      const spentBefore = { ...ledger };
      const codes = countCreatedCodes(service);
      await assert.rejects(
        () => service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN }),
        (error: any) =>
          isOtpChannelUnavailable(error) && error.getResponse().retryAfterSeconds > 0,
      );
      assert.deepEqual(ledger, spentBefore, 'no quota was asked for');
      assert.equal(codes.created, 0, 'no code was made');
      assert.equal(down.calls.send, DEFAULT_BREAKER_FAILURES_TO_OPEN, 'OpenWA was not asked again');
      assert.equal(down.calls.ready, 0);
      assert.equal((await findActiveOtp(service, OtpPurpose.LOGIN))?.id, earlier.id);
      assert.equal(await otpDeliveryMetricValue(OtpPurpose.LOGIN, 'circuit_open'), refusedBefore + 1);
    } finally {
      globalThis.fetch = originalFetch;
      resetOpenWaChannelHealth();
    }
  });
});

test('D160: after the cool-down one readiness probe and one message close the breaker', async (t) => {
  const originalFetch = globalThis.fetch;
  t.mock.timers.enable({ apis: ['Date'], now: Date.UTC(2026, 11, 5, 10) });
  resetOpenWaChannelHealth();
  await withEnv(openWaTestEnvironment, async () => {
    const { quota } = countingQuota();
    const service = createService(quota);
    try {
      globalThis.fetch = openWaRoutes(openWaFailsWith('ENOTFOUND', 'getaddrinfo')).fetch;
      for (let i = 0; i < DEFAULT_BREAKER_FAILURES_TO_OPEN; i += 1) {
        await assert.rejects(
          () => service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN }),
          isOtpChannelUnavailable,
        );
      }
      assert.equal(openWaCircuitBreaker().state(), 'open');

      const back = openWaRoutes(openWaDelivered);
      globalThis.fetch = back.fetch;
      t.mock.timers.tick(DEFAULT_BREAKER_COOL_DOWN_MS);
      const response = await service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN });
      assert.equal(response.deliveryStatus, 'DELIVERED');
      assert.deepEqual(back.calls, { send: 1, ready: 1 });
      assert.equal(openWaCircuitBreaker().state(), 'closed');
    } finally {
      globalThis.fetch = originalFetch;
      t.mock.timers.reset();
      resetOpenWaChannelHealth();
    }
  });
});

test('D160: a connection dropped after it opened stays uncertain as today: code kept, quota spent', async () => {
  const originalFetch = globalThis.fetch;
  resetOpenWaChannelHealth();
  await withEnv(openWaTestEnvironment, async () => {
    const { ledger, quota } = countingQuota();
    const service = createService(quota);
    try {
      globalThis.fetch = openWaRoutes(openWaFailsWith('ECONNRESET', 'read')).fetch;
      const response = await service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN });
      assert.equal(response.deliveryStatus, 'UNCERTAIN');
      assert.match(response.message ?? '', /إذا وصلك الرمز/);
      assert.deepEqual(ledger, { consumed: 1, refunded: 0 });
      assert.ok(await findActiveOtp(service, OtpPurpose.LOGIN), 'the possibly sent code stays usable');
    } finally {
      globalThis.fetch = originalFetch;
      resetOpenWaChannelHealth();
    }
  });
});

// Review fix: the withdrawal runs SERIALIZABLE; a serialization failure is
// retried, so the earlier code is not left ended by a passing conflict.
test('D160: a serialization conflict while withdrawing an unsent code is retried', async () => {
  const originalFetch = globalThis.fetch;
  resetOpenWaChannelHealth();
  await withEnv(openWaTestEnvironment, async () => {
    const { ledger, quota } = countingQuota();
    const service = createService(quota) as any;
    try {
      globalThis.fetch = openWaRoutes(openWaDelivered).fetch;
      await service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN });
      const earlier = await findActiveOtp(service, OtpPurpose.LOGIN);
      assert.ok(earlier);

      let sent = false;
      const refused = openWaFailsWith('ECONNREFUSED');
      globalThis.fetch = openWaRoutes(() => {
        sent = true;
        return refused();
      }).fetch;
      const transaction = service.prisma.$transaction;
      let conflicts = 0;
      service.prisma.$transaction = async (...args: unknown[]) => {
        if (sent && conflicts === 0) {
          conflicts += 1;
          throw new Prisma.PrismaClientKnownRequestError('could not serialize access', {
            code: 'P2034',
            clientVersion: 'test',
          });
        }
        return transaction(...args);
      };
      await assert.rejects(
        () => service.requestOtp({ phone: '777123456', purpose: OtpPurpose.LOGIN }),
        isOtpChannelUnavailable,
      );
      assert.equal(conflicts, 1);
      assert.equal((await findActiveOtp(service, OtpPurpose.LOGIN))?.id, earlier.id);
      assert.deepEqual(ledger, { consumed: 2, refunded: 1 });
    } finally {
      globalThis.fetch = originalFetch;
      resetOpenWaChannelHealth();
    }
  });
});
