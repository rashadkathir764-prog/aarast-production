import { AuthSessionScope, Prisma } from '@prisma/client';
import type { PrismaService } from '../../../platform/database/prisma.service';

type Client = PrismaService | Prisma.TransactionClient;
export type AccountMethod = 'googleSubject' | 'appleSubject' | 'loginEmail';
export type AdminAccountMethod = 'adminGoogleSubject' | 'adminAppleSubject' | 'adminLoginEmail';

export class AccountMethodsRepository {
  findAdminAccount(client: Client, method: AdminAccountMethod, proof: string) {
    const activeAdmin = { role: 'ADMIN', status: 'ACTIVE' } as const;
    switch (method) {
      case 'adminGoogleSubject': return client.user.findUnique({ where: { ...activeAdmin, adminGoogleSubject: proof } });
      case 'adminAppleSubject': return client.user.findUnique({ where: { ...activeAdmin, adminAppleSubject: proof } });
      case 'adminLoginEmail': return client.user.findUnique({ where: { ...activeAdmin, adminLoginEmail: proof } });
    }
  }

  linkAdminAccount(tx: Prisma.TransactionClient, userId: string, method: AdminAccountMethod, proof: string | null) {
    const where = { id: userId };
    switch (method) {
      case 'adminGoogleSubject': return tx.user.update({ where, data: { adminGoogleSubject: proof } });
      case 'adminAppleSubject': return tx.user.update({ where, data: { adminAppleSubject: proof } });
      case 'adminLoginEmail': return tx.user.update({ where, data: { adminLoginEmail: proof } });
    }
  }

  findAccount(tx: Prisma.TransactionClient, method: AccountMethod, proof: string) {
    switch (method) {
      case 'googleSubject': return tx.user.findUnique({ where: { googleSubject: proof } });
      case 'appleSubject': return tx.user.findUnique({ where: { appleSubject: proof } });
      case 'loginEmail': return tx.user.findUnique({ where: { loginEmail: proof } });
    }
  }

  createAccount(tx: Prisma.TransactionClient, method: AccountMethod, proof: string, name: string, now: Date, appleRevocationCredential?: string, verifiedGoogleEmail?: string) {
    const account = { name, appAccountActivatedAt: now, lastLoginAt: now };
    switch (method) {
      case 'googleSubject':
        return tx.user.create({ data: { ...account, googleSubject: proof, loginEmail: verifiedGoogleEmail } });
      case 'appleSubject':
        return tx.user.create({ data: { ...account, appleSubject: proof, appleRevocationCredential } });
      case 'loginEmail':
        return tx.user.create({ data: { ...account, loginEmail: proof } });
    }
  }

  link(tx: Prisma.TransactionClient, userId: string, method: AccountMethod, proof: string, appleRevocationCredential?: string) {
    switch (method) {
      case 'googleSubject':
        return tx.user.update({ where: { id: userId }, data: { googleSubject: proof } });
      case 'appleSubject':
        return tx.user.update({ where: { id: userId }, data: { appleSubject: proof, appleRevocationCredential } });
      case 'loginEmail':
        return tx.user.update({ where: { id: userId }, data: { loginEmail: proof } });
    }
  }

  /** D139: removes [method]; Apple's credential goes with its subject. */
  unlink(tx: Prisma.TransactionClient, userId: string, method: AccountMethod) {
    const where = { id: userId };
    switch (method) {
      case 'googleSubject':
        return tx.user.update({ where, data: { googleSubject: null } });
      case 'appleSubject':
        return tx.user.update({ where, data: { appleSubject: null, appleRevocationCredential: null } });
      case 'loginEmail':
        return tx.user.update({ where, data: { loginEmail: null } });
    }
  }

  /**
   * D139: the account's own live application session counts as signed in
   * at [now]; nothing else of it changes (no rotation, no new session).
   */
  renewSignIn(tx: Prisma.TransactionClient, userId: string, sessionId: string, now: Date) {
    return tx.refreshToken.updateMany({
      where: {
        id: sessionId, userId, scope: AuthSessionScope.APPLICATION, revokedAt: null,
        expiresAt: { gt: now },
      },
      data: { authenticatedAt: now },
    });
  }

  /** D139: a session of this account signed in within the last 10 minutes. */
  recentSession(client: Client, userId: string, sessionId: string, now: Date) {
    return client.refreshToken.findFirst({
      where: {
        id: sessionId, userId, scope: AuthSessionScope.APPLICATION, revokedAt: null,
        expiresAt: { gt: now },
        authenticatedAt: { gt: new Date(now.getTime() - 10 * 60_000) },
      },
      select: { id: true },
    });
  }

  async issueChallenge(tx: Prisma.TransactionClient, key: string, digest: string, now: Date, expiresAt: Date) {
    const result = await tx.emailAuthChallenge.findUnique({ where: { key } });
    if (result && result.issuedAt > new Date(now.getTime() - 60_000)) return false;
    if (result) {
      const updated = await tx.emailAuthChallenge.updateMany({
        where: { key, issuedAt: result.issuedAt },
        data: { digest, issuedAt: now, expiresAt, attempts: 0, consumedAt: null },
      });
      return updated.count === 1;
    }
    await tx.emailAuthChallenge.create({ data: { key, digest, issuedAt: now, expiresAt } });
    return true;
  }

  async claimCode(tx: Prisma.TransactionClient, key: string, digest: string, now: Date) {
    const eligible = { key, expiresAt: { gt: now }, attempts: { lt: 5 }, consumedAt: null };
    const claimed = await tx.emailAuthChallenge.updateMany({
      where: { ...eligible, digest },
      data: { consumedAt: now },
    });
    if (claimed.count === 1) return true;
    await tx.emailAuthChallenge.updateMany({
      where: eligible, data: { attempts: { increment: 1 } },
    });
    return false;
  }
}
