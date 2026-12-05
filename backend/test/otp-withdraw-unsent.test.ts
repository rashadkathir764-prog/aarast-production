import assert from 'node:assert/strict';
import { test } from 'node:test';
import { OtpPurpose } from '@prisma/client';
import * as bcryptjs from 'bcryptjs';
import { AuthOtpRepository } from '../src/modules/identity/infrastructure/auth-otp.repository';

// D160 step 2, review fix: a message never attempted withdraws its code and
// gives the number back the code it replaced. Only that code: the one the
// replacement ended, by its id, and only while it could still be used.

type Row = {
  id: string;
  phone: string;
  purpose: OtpPurpose;
  planInviteId: string | null;
  codeHash: string;
  expiresAt: Date;
  maxAttempts: number;
  attempts: number;
  consumedAt: Date | null;
  createdAt: Date;
  updatedAt: Date;
};

const same = (a: Date | null, b: Date | null) =>
  a === null || b === null ? a === b : a.getTime() === b.getTime();

/** A table that compares dates by value, as PostgreSQL does. */
function otpTable() {
  const rows: Row[] = [];
  let sequence = 0;
  const matches = (row: Row, where: any) =>
    (where.id === undefined ||
      (typeof where.id === 'string' ? row.id === where.id : where.id.in.includes(row.id))) &&
    (where.phone === undefined || row.phone === where.phone) &&
    (where.purpose === undefined || row.purpose === where.purpose) &&
    (where.planInviteId === undefined || row.planInviteId === where.planInviteId) &&
    (where.consumedAt === undefined || same(row.consumedAt, where.consumedAt)) &&
    (where.expiresAt?.gt === undefined || row.expiresAt > where.expiresAt.gt) &&
    (where.attempts?.lt === undefined || row.attempts < where.attempts.lt);
  const pick = (row: Row, select?: Record<string, boolean>) =>
    select ? Object.fromEntries(Object.keys(select).map((key) => [key, (row as any)[key]])) : { ...row };
  const tx = {
    otpCode: {
      findFirst: async ({ where, select }: any) => {
        const row = [...rows].reverse().find((item) => matches(item, where));
        return row ? pick(row, select) : null;
      },
      findUnique: async ({ where, select }: any) => {
        const row = rows.find((item) => item.id === where.id);
        return row ? pick(row, select) : null;
      },
      updateMany: async ({ where, data }: any) => {
        let count = 0;
        for (const row of rows) {
          if (!matches(row, where)) continue;
          if (data.attempts?.increment) row.attempts += data.attempts.increment;
          const { attempts: _attempts, ...rest } = data;
          Object.assign(row, rest);
          count += 1;
        }
        return { count };
      },
      create: async ({ data }: any) => {
        const now = new Date();
        const row: Row = {
          id: `otp-${++sequence}`,
          attempts: 0,
          consumedAt: null,
          createdAt: now,
          updatedAt: now,
          ...data,
        };
        rows.push(row);
        return { ...row };
      },
    },
  };
  return { rows, tx: tx as any };
}

const phone = '+967777123456';
const purpose = OtpPurpose.LOGIN;
const at = (ms: number) => new Date(Date.UTC(2026, 11, 5, 10) + ms);

async function issue(repository: AuthOtpRepository, tx: any, code: string, now: Date) {
  return repository.replaceActive(
    tx,
    {
      phone,
      purpose,
      codeHash: await bcryptjs.hash(code, 4),
      expiresAt: new Date(now.getTime() + 5 * 60_000),
      maxAttempts: 5,
      planInviteId: null,
    },
    now,
  );
}

test('a code proven in the same millisecond as the replacement is never brought back', async () => {
  const repository = new AuthOtpRepository();
  const { rows, tx } = otpTable();
  const moment = at(0);
  const first = await issue(repository, tx, '111111', at(-60_000));
  const firstId = first.otp.id;
  const proven = await repository.claim(tx, { phone, purpose, code: '111111', now: moment });
  assert.equal(proven.outcome, 'verified');

  // The next request lands in the very same millisecond, and its message
  // is never attempted.
  const second = await issue(repository, tx, '222222', moment);
  assert.equal(second.replacedOtpId, null, 'nothing live was replaced');
  await repository.withdrawUnsent(tx, {
    otpId: second.otp.id,
    replacedOtpId: second.replacedOtpId,
    phone,
    purpose,
    planInviteId: null,
    replacedAt: moment,
    now: at(1),
  });

  const firstRow = rows.find((row) => row.id === firstId);
  assert.ok(firstRow?.consumedAt, 'the proven code stays used: no replay');
  assert.equal(rows.filter((row) => row.consumedAt === null).length, 0);
});

test('the replaced code comes back by its id, while it can still be used', async () => {
  const repository = new AuthOtpRepository();
  const { rows, tx } = otpTable();
  const first = await issue(repository, tx, '111111', at(0));
  const second = await issue(repository, tx, '222222', at(30_000));
  assert.equal(second.replacedOtpId, first.otp.id);
  await repository.withdrawUnsent(tx, {
    otpId: second.otp.id,
    replacedOtpId: second.replacedOtpId,
    phone,
    purpose,
    planInviteId: null,
    replacedAt: at(30_000),
    now: at(30_001),
  });
  const live = rows.filter((row) => row.consumedAt === null).map((row) => row.id);
  assert.deepEqual(live, [first.otp.id]);

  // Expired meanwhile: it stays ended.
  const third = await issue(repository, tx, '333333', at(60_000));
  assert.equal(third.replacedOtpId, first.otp.id);
  await repository.withdrawUnsent(tx, {
    otpId: third.otp.id,
    replacedOtpId: third.replacedOtpId,
    phone,
    purpose,
    planInviteId: null,
    replacedAt: at(60_000),
    now: at(6 * 60_000),
  });
  assert.equal(rows.filter((row) => row.consumedAt === null).length, 0);
});
