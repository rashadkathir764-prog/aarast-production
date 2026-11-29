import 'reflect-metadata';

import assert from 'node:assert/strict';
import { test } from 'node:test';
import { DataExportService } from '../src/modules/identity/internal/profile/data-export.service';

// D63 (w40): the account's own data. RA-BE-161 (item 9): the assistant
// consent is a stored record of the account, so its copy holds its date.

function serviceWith(assistantConsentAt: Date | null, overrides: Record<string, unknown> = {}, selects: unknown[] = []) {
  const profile = {
    id: 'user-1',
    name: 'محمد',
    phone: '+967700000001',
    phoneVerifiedAt: new Date('2026-10-01T00:00:00.000Z'),
    email: null,
    googleSubject: null,
    appleSubject: null,
    loginEmail: null,
    persona: 'GROOM',
    locale: 'ar',
    reviewFirstNameOnly: true,
    assistantConsentAt,
    createdAt: new Date('2026-10-01T00:00:00.000Z'),
    deletionRequestedAt: null,
    deletionScheduledFor: null,
    ...overrides,
  };
  const tx = {
    user: {
      findUnique: async (args: { select?: unknown }) => {
        selects.push(args.select);
        return profile;
      },
      findMany: async () => [],
    },
  };
  const none = async () => [];
  const service = new DataExportService(
    {} as any,
    { listOwnedPlans: none, getPlans: none } as any,
    { listPlanMembers: none, listMemberships: none } as any,
    {} as any,
    {} as any,
    {} as any,
    { getProviderByUserId: async () => null } as any,
  );
  return (service as any).accountData(tx, 'user-1', new Date('2026-11-24T00:00:00.000Z'));
}

test('the account data holds the assistant consent date, or null', async () => {
  const agreed = await serviceWith(new Date('2026-11-20T10:00:00.000Z'));
  assert.deepEqual(agreed.account.assistantConsentAt, new Date('2026-11-20T10:00:00.000Z'));
  const never = await serviceWith(null);
  assert.ok('assistantConsentAt' in never.account);
  assert.equal(never.account.assistantConsentAt, null);
});

// D139: the copy names the account's ways in and its mailbox, never a
// provider's id or a credential.
test('the account data lists the linked sign-in methods without an id or a credential', async () => {
  const selects: unknown[] = [];
  const data = await serviceWith(null, {
    googleSubject: 'google-subject-1234',
    appleSubject: '001234.apple-subject',
    loginEmail: 'groom@gmail.com',
    appleRevocationCredential: 'sealed-apple-credential',
  }, selects);
  assert.deepEqual(data.account.signInMethods, [
    { method: 'phone', phone: '+967700000001' },
    { method: 'google' },
    { method: 'apple' },
    { method: 'email', email: 'groom@gmail.com' },
  ]);
  const written = JSON.stringify(data);
  for (const secret of ['google-subject-1234', '001234.apple-subject', 'sealed-apple-credential']) {
    assert.equal(written.includes(secret), false, secret);
  }
  assert.equal(Object.prototype.hasOwnProperty.call(selects[0], 'appleRevocationCredential'), false);

  const phoneOnly = await serviceWith(null);
  assert.deepEqual(phoneOnly.account.signInMethods, [{ method: 'phone', phone: '+967700000001' }]);
  const unverified = await serviceWith(null, { phoneVerifiedAt: null, loginEmail: 'bride@example.test' });
  assert.deepEqual(unverified.account.signInMethods, [{ method: 'email', email: 'bride@example.test' }]);
});
