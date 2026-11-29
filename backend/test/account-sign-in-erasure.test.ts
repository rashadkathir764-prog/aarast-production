import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import { UsersService } from "../src/modules/identity/internal/profile/users.service";
import { OutboxEventTypes } from "../src/platform/outbox/outbox.constants";
import {
  accountEmailChallengeKeys,
  emailCodeSecret,
} from "../src/modules/identity/internal/auth/account-sign-in-policy";

// D139: an administrator's application identity, erased, takes its own
// sign-in methods with it (the administration's `admin*` methods stay), and
// Apple's access is revoked; its mailbox's email challenges go too.

process.env.JWT_SECRET ??= "k3Jq9vX2mP7rT4wZ8nB5cL1dF6hG0sYaQe";

function recordingTransaction() {
  const calls: Array<{ delegate: string; action: string; args: any }> = [];
  const delegate = (name: string) =>
    new Proxy({}, {
      get: (_target, action: string) => async (args: any) => {
        calls.push({ delegate: name, action, args });
        return action === "deleteMany" || action === "updateMany" ? { count: 0 } : {};
      },
    });
  const tx = new Proxy({}, { get: (_target, name: string) => delegate(name) });
  return { tx, calls };
}

test("D139: erasing an administrator's application identity clears its methods and revokes Apple", async () => {
  const { tx, calls } = recordingTransaction();
  const none = async () => undefined;
  const service = Object.assign(Object.create(UsersService.prototype), {
    tasks: { unassignUserTasksInTransaction: none },
    collaborationErasure: { detachUserInTransaction: none },
    notificationsErasure: { deleteUserPreferencesAndInstallationsInTransaction: none },
    marketplaceErasure: { deleteUserFavoritesInTransaction: none },
    messagingErasure: { eraseUserParticipationInTransaction: none },
  });
  const account = {
    id: "admin-1",
    role: "ADMIN",
    name: "مسؤول",
    phone: "+967777000001",
    persona: null,
    loginEmail: "staff.person@gmail.com",
    appleRevocationCredential: "sealed-apple-credential",
    deletionRequestedAt: new Date(),
    deletionScheduledFor: new Date(),
  };

  await (service as any).eraseAdministratorApplicationIdentity(tx, account);

  const cleared = calls.find((call) => call.delegate === "user" && call.action === "update");
  assert.ok(cleared, "the application identity is cleared");
  assert.deepEqual(cleared.args.where, { id: "admin-1" });
  for (const field of ["googleSubject", "appleSubject", "appleRevocationCredential", "loginEmail"]) {
    assert.ok(field in cleared.args.data, field);
    assert.equal(cleared.args.data[field], null, field);
  }
  for (const field of ["adminGoogleSubject", "adminAppleSubject", "adminLoginEmail", "phone", "passwordHash"]) {
    assert.equal(field in cleared.args.data, false, `${field} is the administration's`);
  }

  const revocations = calls.filter(
    (call) =>
      call.delegate === "outboxEvent" &&
      call.args.data.type === OutboxEventTypes.appleCredentialRevocationRequested,
  );
  assert.equal(revocations.length, 1);
  assert.deepEqual(revocations[0].args.data.payload, { encryptedCredential: "sealed-apple-credential" });

  const challenges = calls.find((call) => call.delegate === "emailAuthChallenge");
  assert.ok(challenges);
  assert.deepEqual(challenges.args.where.key.in, accountEmailChallengeKeys(emailCodeSecret(), "staff.person@gmail.com", "admin-1"));
});

test("D139: an identity without Apple or a mailbox queues nothing for them", async () => {
  const { tx, calls } = recordingTransaction();
  await (UsersService.prototype as any).eraseSignInMethodsInTransaction.call({}, tx, "user-1", {
    loginEmail: null,
    appleRevocationCredential: null,
  });
  assert.deepEqual(calls, []);
});
