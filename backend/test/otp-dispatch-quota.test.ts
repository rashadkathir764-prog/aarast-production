import assert from 'node:assert/strict';
import { test } from 'node:test';
import { HttpException } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { Module } from '@nestjs/common';
import { PrismaService } from '../src/platform/database/prisma.service';
import {
  OTP_DISPATCH_NOW,
  OtpDispatchQuotaService,
} from '../src/modules/identity/internal/auth/otp-dispatch-quota.service';
import { otpGlobalDailyLimit } from '../src/platform/config/runtime-environment';

@Module({
  providers: [
    OtpDispatchQuotaService,
    { provide: PrismaService, useValue: {} },
    { provide: OTP_DISPATCH_NOW, useValue: () => new Date() },
  ],
})
class OtpQuotaWiringTestModule {}

interface StoredQuota {
  count: number;
  windowStartedAt: Date;
}

function createHarness(startedAt = new Date('2026-07-12T12:00:00.000Z')) {
  let current = startedAt;
  const rows = new Map<string, StoredQuota>();
  const tx = {
    $queryRawUnsafe: async (
      _query: string,
      scope: string,
      subjectHash: string,
      now: Date,
      resetBefore: Date,
    ) => {
      const key = `${scope}:${subjectHash}`;
      const existing = rows.get(key);
      const reset = !existing || existing.windowStartedAt <= resetBefore;
      const next = {
        count: reset ? 1 : existing.count + 1,
        windowStartedAt: reset ? now : existing.windowStartedAt,
      };
      rows.set(key, next);
      return [{ count: next.count, windowStartedAt: next.windowStartedAt }];
    },
  };
  // D160 step 2: the refund is one conditional UPDATE per counted row, as
  // Postgres runs it: one less, only in the window that counted the send,
  // never below zero.
  const refundTx = {
    $executeRawUnsafe: async (
      _query: string,
      scope: string,
      subjectHash: string,
      windowStartedAt: Date,
    ) => {
      const key = `${scope}:${subjectHash}`;
      const existing = rows.get(key);
      if (
        !existing ||
        existing.windowStartedAt.getTime() !== windowStartedAt.getTime() ||
        existing.count <= 0
      ) {
        return 0;
      }
      // Yield as a database round trip would, so concurrent refunds interleave.
      await new Promise((resolve) => setImmediate(resolve));
      const now = rows.get(key)!;
      if (now.count <= 0 || now.windowStartedAt.getTime() !== windowStartedAt.getTime()) return 0;
      rows.set(key, { ...now, count: now.count - 1 });
      return 1;
    },
  };
  Object.assign(tx, refundTx);
  const prisma = {
    $transaction: async (operation: (client: typeof tx) => Promise<void>) => {
      const snapshot = new Map(rows);
      try {
        return await operation(tx);
      } catch (error) {
        rows.clear();
        for (const [key, value] of snapshot) rows.set(key, value);
        throw error;
      }
    },
  };
  return {
    rows,
    advance(milliseconds: number) {
      current = new Date(current.getTime() + milliseconds);
    },
    service: new OtpDispatchQuotaService(prisma as any, () => current),
  };
}

async function withEnvironment(
  values: Record<string, string | undefined>,
  action: () => Promise<void>,
) {
  const previous = new Map<string, string | undefined>();
  for (const [name, value] of Object.entries(values)) {
    previous.set(name, process.env[name]);
    if (value === undefined) delete process.env[name];
    else process.env[name] = value;
  }
  try {
    await action();
  } finally {
    for (const [name, value] of previous) {
      if (value === undefined) delete process.env[name];
      else process.env[name] = value;
    }
  }
}

test('Nest resolves the OTP quota clock through an explicit provider token', async () => {
  const context = await NestFactory.createApplicationContext(
    OtpQuotaWiringTestModule,
    { logger: false },
  );
  try {
    assert.ok(context.get(OtpDispatchQuotaService));
  } finally {
    await context.close();
  }
});

test('OTP quota blocks an immediate resend and allows it after 60 seconds', async () => {
  await withEnvironment(
    { NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '150' },
    async () => {
      const harness = createHarness();
      await harness.service.consume('+967777123456', { ip: '203.0.113.10' });
      await assert.rejects(
        () => harness.service.consume('+967777123456', { ip: '203.0.113.10' }),
        (error: unknown) =>
          error instanceof HttpException && error.getStatus() === 429,
      );
      harness.advance(OtpDispatchQuotaService.phoneCooldownMs + 1);
      await assert.doesNotReject(() =>
        harness.service.consume('+967777123456', { ip: '203.0.113.10' }),
      );
    },
  );
});

// D112 (Q-14), the owner's word: the refusal says which limit was reached
// and how long is left. It said «طلبات رمز التحقق كثيرة. حاول لاحقًا» for a
// minute's wait and for a day's alike, and the phone could only say «انتظر
// شوي» (RA-MO-110).
function refusal(error: unknown) {
  assert.ok(error instanceof HttpException);
  assert.equal(error.getStatus(), 429);
  return error.getResponse() as {
    code: string;
    message: string;
    retryAfterSeconds: number;
  };
}

test('the minute between two codes is said as a minute', async () => {
  await withEnvironment(
    { NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '150' },
    async () => {
      const harness = createHarness();
      await harness.service.consume('+967777123456');
      harness.advance(20_000);
      const said = refusal(
        await harness.service.consume('+967777123456').then(
          () => null,
          (error: unknown) => error,
        ),
      );
      assert.equal(said.code, 'OTP_LIMIT_COOLDOWN');
      assert.equal(said.retryAfterSeconds, 40);
      assert.equal(said.message, 'يتاح رمز جديد بعد دقيقة.');
    },
  );
});

test('the hour limit names five codes and the minutes left', async () => {
  await withEnvironment(
    { NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '150' },
    async () => {
      const harness = createHarness();
      for (let sent = 0; sent < 5; sent += 1) {
        await harness.service.consume('+967777123456');
        harness.advance(2 * 60_000);
      }
      // Ten minutes in; the hour's window began with the first code.
      const said = refusal(
        await harness.service.consume('+967777123456').then(
          () => null,
          (error: unknown) => error,
        ),
      );
      assert.equal(said.code, 'OTP_LIMIT_PHONE_HOUR');
      assert.equal(said.retryAfterSeconds, 50 * 60);
      assert.equal(
        said.message,
        'هذا الرقم طلب 5 رموز في ساعة. يتاح رمز جديد بعد 50 دقيقة.',
      );
    },
  );
});

test('the day limit names ten codes and the hours left', async () => {
  await withEnvironment(
    { NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '150' },
    async () => {
      const harness = createHarness();
      for (let sent = 0; sent < 10; sent += 1) {
        await harness.service.consume('+967777123456');
        // Past the hour's window each time, so only the day's count grows.
        harness.advance(61 * 60_000);
      }
      const said = refusal(
        await harness.service.consume('+967777123456').then(
          () => null,
          (error: unknown) => error,
        ),
      );
      assert.equal(said.code, 'OTP_LIMIT_PHONE_DAY');
      // 610 minutes in: 13 hours and 50 minutes left, said as 14 hours.
      assert.equal(said.retryAfterSeconds, (24 * 60 - 610) * 60);
      assert.equal(
        said.message,
        'هذا الرقم طلب 10 رموز اليوم. يتاح رمز جديد بعد 14 ساعة.',
      );
    },
  );
});

// D112 (Q-5), my choice where the owner left it to me: a number's 5 an hour
// and 10 a day were counted for whoever asked, with no sign-in. One stranger
// asking ten times closed a victim out of their own account for a day. The
// allowance is now per number per address, under a higher ceiling for the
// number itself (the WhatsApp sender still has to be kept from a ban).
test('Q-5: a stranger using up a number does not close its owner out', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      const victim = '+967777123456';
      for (let sent = 0; sent < 10; sent += 1) {
        await harness.service.consume(victim, { ip: '203.0.113.10' });
        harness.advance(61 * 60_000);
      }
      // The stranger's own allowance for this number is spent, by its limit.
      const said = refusal(
        await harness.service.consume(victim, { ip: '203.0.113.10' }).then(
          () => null,
          (error: unknown) => error,
        ),
      );
      assert.equal(said.code, 'OTP_LIMIT_PHONE_DAY');
      // The owner, from their own address, still gets a code.
      await assert.doesNotReject(() =>
        harness.service.consume(victim, { ip: '198.51.100.7' }),
      );
    },
  );
});

test('Q-5: the number keeps a ceiling across every address', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      const victim = '+967777123456';
      // Fifteen codes in half an hour, each from another address: none of
      // them near its own allowance.
      for (let sent = 0; sent < 15; sent += 1) {
        await harness.service.consume(victim, { ip: `203.0.113.${sent + 1}` });
        harness.advance(2 * 60_000);
      }
      const said = refusal(
        await harness.service.consume(victim, { ip: '198.51.100.7' }).then(
          () => null,
          (error: unknown) => error,
        ),
      );
      assert.equal(said.code, 'OTP_LIMIT_PHONE_CEILING');
      assert.equal(said.retryAfterSeconds, 30 * 60);
      assert.equal(
        said.message,
        'طلبات رموز كثيرة على هذا الرقم. يتاح رمز جديد بعد 30 دقيقة.',
      );
    },
  );
});

test('OTP quota hashes every phone and IP subject before persistence', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      await harness.service.consume('+967777123456', { ip: '203.0.113.10' });
      const keys = [...harness.rows.keys()].join('|');
      assert.equal(keys.includes('967777123456'), false);
      assert.equal(keys.includes('203.0.113.10'), false);
      // D112 (Q-5): two more rows, the number's allowance at this address
      // (an hour's and a day's) beside the number's own ceilings.
      assert.equal(harness.rows.size, 8);
    },
  );
});

test('RA-BE-55: one IPv6 network is one sender: rotating addresses inside its /64 does not dodge the address limits', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      // Ten codes in ten minutes from one address are the most it gets.
      for (let index = 0; index < 10; index += 1) {
        await harness.service.consume(`+96777712${String(index).padStart(4, '0')}`, {
          ip: `2001:db8:abcd:12::${(index + 1).toString(16)}`,
        });
      }
      // The eleventh, from another address of the same network, was let
      // through as a new sender; the network counts as one.
      await assert.rejects(
        harness.service.consume('+967777129999', { ip: '2001:db8:abcd:12:ffff::99' }),
        (error: unknown) => error instanceof HttpException && error.getStatus() === 429,
      );
      // Another network is another sender.
      await harness.service.consume('+967777128888', { ip: '2001:db8:abcd:13::1' });
    },
  );
});

test('RA-BE-55: an IPv4 address written as IPv6 is the same address', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      for (let index = 0; index < 10; index += 1) {
        await harness.service.consume(`+96777713${String(index).padStart(4, '0')}`, {
          ip: index % 2 === 0 ? '203.0.113.10' : '::ffff:203.0.113.10',
        });
      }
      await assert.rejects(
        harness.service.consume('+967777139999', { ip: '203.0.113.10' }),
        (error: unknown) => error instanceof HttpException && error.getStatus() === 429,
      );
    },
  );
});

test('OTP quota enforces the configured global daily safety ceiling', async () => {
  await withEnvironment(
    { NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '2' },
    async () => {
      const harness = createHarness();
      await harness.service.consume('+967777000001');
      harness.advance(OtpDispatchQuotaService.phoneCooldownMs + 1);
      await harness.service.consume('+967777000002');
      harness.advance(OtpDispatchQuotaService.phoneCooldownMs + 1);
      await assert.rejects(
        () => harness.service.consume('+967777000003'),
        (error: unknown) =>
          error instanceof HttpException && error.getStatus() === 429,
      );
    },
  );
});

// SEC-01 (audit 2026-11-29): strangers asking public sign-in codes for any
// number could spend the app's whole day of codes from a few networks, and
// the administration's sign-in code (asked only after a correct password)
// counted in the same day: the admins were shut out with everyone.
test('the administration\'s sign-in codes keep their own day', async () => {
  await withEnvironment(
    { NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '1' },
    async () => {
      const harness = createHarness();
      await harness.service.consume('+967777000001');
      harness.advance(OtpDispatchQuotaService.phoneCooldownMs + 1);
      await assert.rejects(
        () => harness.service.consume('+967777000002'),
        (error: unknown) =>
          error instanceof HttpException && error.getStatus() === 429,
      );

      await harness.service.consume('+967777000009', {}, 'ADMIN_SIGN_IN');

      // Its own day is not the public one, and has its own ceiling.
      const adminDay = [...harness.rows.entries()].filter(([key]) =>
        key.startsWith('ADMIN_SIGN_IN_DAY:'),
      );
      assert.equal(adminDay.length, 1);
      assert.equal(adminDay[0][1].count, 1);
      assert.ok(OtpDispatchQuotaService.adminSignInDailyLimit >= 20);
    },
  );
});

test('OTP quota rejects an invalid global ceiling instead of silently disabling it', async () => {
  await withEnvironment(
    { NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '0' },
    async () => {
      const harness = createHarness();
      await assert.rejects(
        () => harness.service.consume('+967777000001'),
        (error: any) =>
          error.getStatus?.() === 503 &&
          error.getResponse?.().code === 'OTP_DELIVERY_UNAVAILABLE',
      );
    },
  );
});

const refusedWith = (code: string) => (error: unknown) =>
  error instanceof HttpException &&
  error.getStatus() === 429 &&
  (error.getResponse() as { code?: string }).code === code;

// RA-BE-144: a mobile network shares one address among many people (CGNAT).
// The address's limit (10 in ten minutes, 50 a day) stays by D92 across every
// phone; inside it, a phone with its own id has a share, so one phone does
// not spend the address for the others. The id is only a counting key.
test('RA-BE-144: one phone behind a shared address spends only its share of it', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      const ip = '198.51.100.7';
      for (let index = 0; index < OtpDispatchQuotaService.addressTenMinuteShare; index += 1) {
        await harness.service.consume(`+96777714${String(index).padStart(4, '0')}`, {
          ip,
          device: 'phone-a-0000000000000001',
        });
      }
      await assert.rejects(
        harness.service.consume('+967777149999', { ip, device: 'phone-a-0000000000000001' }),
        refusedWith('OTP_LIMIT_NETWORK'),
      );
      // Another phone on the same address is not closed out with it.
      await harness.service.consume('+967777148888', { ip, device: 'phone-b-0000000000000002' });
    },
  );
});

test('RA-BE-144: the shared address keeps a ceiling across every phone id', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      const ip = '198.51.100.8';
      const ceiling = OtpDispatchQuotaService.addressTenMinuteCeiling;
      for (let index = 0; index < ceiling; index += 1) {
        await harness.service.consume(`+9677771${String(index).padStart(5, '0')}`, {
          ip,
          device: `rotated-device-${String(index).padStart(10, '0')}`,
        });
      }
      await assert.rejects(
        harness.service.consume('+967777199999', { ip, device: 'rotated-device-new-00001' }),
        refusedWith('OTP_LIMIT_NETWORK'),
      );
    },
  );
});

// RA-BE-140: the app's day of codes ran out for everyone when a few networks
// spent it. A phone has its own allowance across numbers and addresses; the
// app-wide cap stays 150 by D92 (the WhatsApp number's protection), and
// configurable.
test('RA-BE-140: one phone has its own allowance across numbers and addresses', async () => {
  await withEnvironment(
    {
      NODE_ENV: 'production',
      AUTH_LOGIN_THROTTLE_PEPPER: 'test-pepper-with-more-than-32-characters',
      OTP_GLOBAL_DAILY_LIMIT: '150',
    },
    async () => {
      const harness = createHarness();
      const device = 'one-phone-00000000000001';
      for (let index = 0; index < OtpDispatchQuotaService.deviceHourlyLimit; index += 1) {
        await harness.service.consume(`+96777715${String(index).padStart(4, '0')}`, {
          ip: `198.51.${index}.1`,
          device,
        });
      }
      await assert.rejects(
        harness.service.consume('+967777159999', { ip: '192.0.2.200', device }),
        refusedWith('OTP_LIMIT_DEVICE'),
      );
      // Another phone at that address is not affected.
      await harness.service.consume('+967777158888', {
        ip: '192.0.2.200',
        device: 'another-phone-0000000002',
      });
    },
  );
});

// D139: email codes. Each use of a mailbox has its own day, an address its
// own, and the service's day of mail is far above what ten addresses spend.
const emailRefusal = (fragment: string | null) => (error: unknown) => {
  const body = refusal(error);
  return body.code === 'AUTH_EMAIL_CODE_LIMIT' &&
    (fragment === null ? body.message.startsWith('يتاح رمز جديد') : body.message.startsWith(fragment));
};

/** The count kept under [scope], whatever its subject. */
function quotaCounts(rows: Map<string, StoredQuota>, scope: string): number[] {
  return [...rows].filter(([key]) => key.startsWith(`${scope}:`)).map(([, row]) => row.count);
}

test('D139: a mailbox has its day per use, so deletion codes asked for an address never close its sign-in', async () => {
  await withEnvironment({ NODE_ENV: 'test' }, async () => {
    const harness = createHarness();
    const mailbox = 'owner@example.test';
    for (let index = 0; index < OtpDispatchQuotaService.emailPurposeDailyLimit.delete; index += 1) {
      await harness.service.consumeEmail(mailbox, 'delete', { ip: `198.51.100.${index + 1}` });
      harness.advance(61_000);
    }
    await assert.rejects(
      harness.service.consumeEmail(mailbox, 'delete', { ip: '198.51.100.50' }),
      emailRefusal('طلبات رموز كثيرة لهذا البريد.'),
    );
    // The owner's own sign-in is untouched.
    await harness.service.consumeEmail(mailbox, 'login', { ip: '203.0.113.7' });
    // And within the minute the same use waits, said as a minute.
    await assert.rejects(
      harness.service.consumeEmail(mailbox, 'login', { ip: '203.0.113.7' }),
      emailRefusal(null),
    );
  });
});

test('D139: ten addresses spending their whole day leave the service\'s mail open for everyone', async () => {
  await withEnvironment({ NODE_ENV: 'test' }, async () => {
    const harness = createHarness();
    for (let network = 0; network < 10; network += 1) {
      for (let index = 0; index < OtpDispatchQuotaService.emailAddressDailyLimit; index += 1) {
        await harness.service.consumeEmail(`target-${network}-${index}@example.test`, 'login', {
          ip: `198.51.${network}.1`,
        });
        harness.advance(61_000);
      }
      await assert.rejects(
        harness.service.consumeEmail(`target-${network}-last@example.test`, 'login', { ip: `198.51.${network}.1` }),
        emailRefusal('طلبات رموز كثيرة من هذه الشبكة.'),
      );
    }
    assert.deepEqual(quotaCounts(harness.rows, 'EMAIL_GLOBAL_DAY'), [500]);
    assert.ok(500 * 4 <= OtpDispatchQuotaService.emailServiceDailyLimit);
    // Someone else, on another network, still gets a code.
    await harness.service.consumeEmail('bride@example.test', 'login', { ip: '203.0.113.20' });
  });
});

test('D139: an administration sign-in request spends no mail of the service until a mail is sent', async () => {
  await withEnvironment({ NODE_ENV: 'test' }, async () => {
    const harness = createHarness();
    // Someone types an application user's address into the administration sign-in.
    await harness.service.consumeEmailRequest('user@gmail.com', 'admin-login', { ip: '198.51.100.9' });
    assert.deepEqual(quotaCounts(harness.rows, 'EMAIL_GLOBAL_DAY'), []);
    // Nothing of that user's own sign-in was spent.
    for (let index = 0; index < OtpDispatchQuotaService.emailPurposeDailyLimit.login; index += 1) {
      await harness.service.consumeEmail('user@gmail.com', 'login', { ip: `203.0.113.${index + 1}` });
      harness.advance(61_000);
    }
    await harness.service.consumeEmailSend();
    assert.deepEqual(
      quotaCounts(harness.rows, 'EMAIL_GLOBAL_DAY'),
      [OtpDispatchQuotaService.emailPurposeDailyLimit.login + 1],
    );
  });
});

test('D139: the service\'s day of mail refuses once it is spent, for everyone', async () => {
  await withEnvironment({ NODE_ENV: 'test' }, async () => {
    const harness = createHarness();
    for (let index = 0; index < OtpDispatchQuotaService.emailServiceDailyLimit; index += 1) {
      await harness.service.consumeEmailSend();
    }
    await assert.rejects(
      harness.service.consumeEmail('late@example.test', 'login', { ip: '203.0.113.30' }),
      emailRefusal('نفدت رموز البريد اليوم عندنا للجميع.'),
    );
  });
});

test('RA-BE-140: the app-wide daily cap stays 150 by D92, and configurable', () => {
  assert.equal(otpGlobalDailyLimit({}), 150);
  assert.equal(otpGlobalDailyLimit({ OTP_GLOBAL_DAILY_LIMIT: '500' }), 500);
  // One phone's day, and one address's across every id, are shares of it.
  assert.ok(OtpDispatchQuotaService.deviceDailyLimit * 5 <= otpGlobalDailyLimit({}));
  // D92: the address's own day stays 50, a third of it.
  assert.equal(OtpDispatchQuotaService.addressTenMinuteCeiling, 10);
  assert.equal(OtpDispatchQuotaService.addressDailyCeiling, 50);
  assert.ok(OtpDispatchQuotaService.addressDailyShare < OtpDispatchQuotaService.addressDailyCeiling);
});

function globalDayCount(rows: Map<string, StoredQuota>): number {
  const entry = [...rows].find(([key]) => key.startsWith('GLOBAL_DAY:'));
  return entry?.[1].count ?? 0;
}

// D160 step 2 (openwa.md 4.5): a send that never left gives back what it
// spent, so an outage of the channel does not use up the day.
test('a send that was not attempted gives its quota back, once', async () => {
  await withEnvironment({ NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '150' }, async () => {
    const harness = createHarness();
    const receipt = await harness.service.consume('+967777123456', { ip: '203.0.113.10' });
    assert.equal(globalDayCount(harness.rows), 1);

    const refunded = await Promise.all([receipt.refund(), receipt.refund()]);
    assert.deepEqual(refunded.sort(), [false, true], 'one refund, however many callers');
    assert.equal(globalDayCount(harness.rows), 0);
    for (const [key, row] of harness.rows) {
      assert.equal(row.count, 0, `${key.split(':')[0]} given back`);
    }
    // The number's minute was given back too: nothing reached it.
    await assert.doesNotReject(() =>
      harness.service.consume('+967777123456', { ip: '203.0.113.10' }),
    );
  });
});

test('concurrent refunds give back exactly what was spent, never more', async () => {
  await withEnvironment({ NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '150' }, async () => {
    const harness = createHarness();
    const receipts = [];
    for (let i = 0; i < 5; i += 1) {
      receipts.push(await harness.service.consume(`+96777712345${i}`, { ip: `203.0.113.${i}` }));
    }
    assert.equal(globalDayCount(harness.rows), 5);
    await Promise.all(receipts.flatMap((receipt) => [receipt.refund(), receipt.refund()]));
    assert.equal(globalDayCount(harness.rows), 0);
    for (const [, row] of harness.rows) assert.ok(row.count >= 0);
  });
});

test('a refund after the window turned takes nothing from the new window', async () => {
  await withEnvironment({ NODE_ENV: 'test', OTP_GLOBAL_DAILY_LIMIT: '150' }, async () => {
    const harness = createHarness();
    const late = await harness.service.consume('+967777123456', { ip: '203.0.113.10' });
    harness.advance(25 * 60 * 60_000);
    await harness.service.consume('+967777123457', { ip: '203.0.113.11' });
    assert.equal(globalDayCount(harness.rows), 1);
    await late.refund();
    assert.equal(globalDayCount(harness.rows), 1, 'the new day keeps its count');
  });
});
