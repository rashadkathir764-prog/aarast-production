-- D139 (5): a sign-in method is linked to an application account, or
-- removed from it, with a WhatsApp code to the account's number when it has
-- one. The code has its own purpose, so no other code proves it.
ALTER TYPE "OtpPurpose" ADD VALUE 'ACCOUNT_METHOD';

-- D139 (5): the account's owner is told of every method linked or removed.
ALTER TYPE "NotificationType" ADD VALUE 'ACCOUNT_SIGN_IN_CHANGED';

-- D139 (7): the application's Google sign-in no longer passes through
-- Firebase, so no Firebase user is erased any more. An event of that type
-- queued by the earlier, never-released build would have no handler.
DELETE FROM "OutboxEvent" WHERE "type" = 'FIREBASE_GOOGLE_IDENTITY_ERASURE_REQUESTED';
