import { createHmac, hkdfSync } from 'node:crypto';
import { getJwtSecret } from './jwt-secret';

interface AccountSessionIdentity {
  role: string;
  status: string;
  appAccountActivatedAt?: Date | null;
  phoneVerifiedAt?: Date | null;
  googleSubject?: string | null;
  appleSubject?: string | null;
  loginEmail?: string | null;
}

export function canStartAccountSession(user: AccountSessionIdentity, admin: boolean): boolean {
  if (user.status === 'DISABLED') return false;
  if (admin) return user.role === 'ADMIN' && !!user.phoneVerifiedAt;
  if (!user.appAccountActivatedAt) return false;
  return !!user.phoneVerifiedAt ||
    (user.role !== 'ADMIN' && !!(user.googleSubject || user.appleSubject || user.loginEmail));
}

export function normalizeSignInEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function verifiedGmailMailbox(email: string | undefined, verified: boolean | undefined): string | undefined {
  const mailbox = normalizeSignInEmail(email ?? '');
  return verified === true && mailbox.endsWith('@gmail.com') ? mailbox : undefined;
}

/**
 * RA-BE-149, D139: the email codes' own key, derived from JWT_SECRET for
 * this one use (HKDF-SHA-256, as `jwtSigningKey`), so the secret itself
 * never keys a challenge and a challenge's digest can never pass as a
 * token of another purpose. No new variable: the same secret, its own key.
 */
export function emailCodeSecret(environment: NodeJS.ProcessEnv = process.env): Buffer {
  return Buffer.from(hkdfSync('sha256', getJwtSecret(environment), '', 'aarast-email-code-v1', 32));
}

/** The challenge's row key: one per mailbox and operation (and account, for a link). */
export function emailCodeKey(secret: Buffer, email: string, scope: string): string {
  return createHmac('sha256', secret).update(JSON.stringify(['email-challenge', scope, email])).digest('hex');
}

export function emailCodeDigest(secret: Buffer, key: string, code: string): string {
  return createHmac('sha256', secret).update(JSON.stringify(['email-code', key, code])).digest('hex');
}

/**
 * The challenges an erased account's mailbox may still hold: its sign-in,
 * its deletion request, and its own link. A link of another account is that
 * account's.
 */
export function accountEmailChallengeKeys(secret: Buffer, email: string, userId: string): string[] {
  return ['login', 'delete', `link:${userId}`].map((scope) => emailCodeKey(secret, email, scope));
}
