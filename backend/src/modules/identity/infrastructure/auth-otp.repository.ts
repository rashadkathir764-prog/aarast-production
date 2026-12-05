import { OtpCode, OtpPurpose, Prisma } from '@prisma/client';
import * as bcryptjs from 'bcryptjs';
import type { PrismaService } from '../../../platform/database/prisma.service';

type Client = PrismaService | Prisma.TransactionClient;

export type OtpClaimResult =
  | { outcome: 'verified'; otp: OtpCode }
  | { outcome: 'invalid' };

export class AuthOtpRepository {
  issuedConsumedAt(tx: Prisma.TransactionClient, otpId: string) {
    return tx.otpCode.findUniqueOrThrow({
      where: { id: otpId }, select: { consumedAt: true },
    });
  }

  consumeIfActive(client: Client, otpId: string, now: Date) {
    return client.otpCode.updateMany({
      where: { id: otpId, consumedAt: null }, data: { consumedAt: now },
    });
  }

  consumeAdministratorCodes(tx: Prisma.TransactionClient, phone: string, now: Date) {
    return tx.otpCode.updateMany({
      where: {
        phone,
        purpose: { in: [OtpPurpose.ADMIN_LOGIN, OtpPurpose.ADMIN_RESET_PASSWORD, OtpPurpose.ADMIN_ACCOUNT_METHOD] },
        consumedAt: null,
      },
      data: { consumedAt: now },
    });
  }

  /**
   * RA-BE-141: a code proven for a step that did not complete (the phone
   * change whose new-number code was wrong) holds for that step's retry,
   * within its own expiry and attempts. Only the claim made at [consumedAt]
   * is given back.
   */
  releaseClaim(tx: Prisma.TransactionClient, otpId: string, consumedAt: Date) {
    return tx.otpCode.updateMany({
      where: { id: otpId, consumedAt }, data: { consumedAt: null },
    });
  }

  /**
   * D160 step 2: the message of [otpId] was never attempted. The code ends,
   * and the one code it replaced ([replacedOtpId], ended at [replacedAt])
   * holds again, as if the request never came: only by its id, only if the
   * replacement is still what ended it (a code proven or ended otherwise is
   * never brought back), only within its own expiry and attempts, and only
   * if no newer code of the number and purpose was issued meanwhile.
   */
  async withdrawUnsent(tx: Prisma.TransactionClient, input: {
    otpId: string;
    replacedOtpId: string | null;
    phone: string;
    purpose: OtpPurpose;
    planInviteId: string | null;
    replacedAt: Date;
    now: Date;
  }): Promise<void> {
    const { otpId, replacedOtpId, phone, purpose, planInviteId, replacedAt, now } = input;
    await this.consumeIfActive(tx, otpId, now);
    if (replacedOtpId === null) return;
    const newer = await tx.otpCode.findFirst({
      where: { phone, purpose, planInviteId, consumedAt: null },
      select: { id: true },
    });
    if (newer) return;
    const replaced = await tx.otpCode.findUnique({
      where: { id: replacedOtpId },
      select: { maxAttempts: true },
    });
    if (!replaced) return;
    await tx.otpCode.updateMany({
      where: {
        id: replacedOtpId, phone, purpose, planInviteId, consumedAt: replacedAt,
        expiresAt: { gt: now }, attempts: { lt: replaced.maxAttempts },
      },
      data: { consumedAt: null },
    });
  }

  /**
   * Ends the number's live code for the purpose and issues a new one. It
   * runs SERIALIZABLE and is the only place a code is created, so at most
   * one code per number, purpose and invite is live: [replacedOtpId] is that
   * code, if there was one (D160 step 2 gives it back when the new code's
   * message is never attempted).
   */
  async replaceActive(tx: Prisma.TransactionClient, data: Pick<Prisma.OtpCodeUncheckedCreateInput,
    'phone' | 'purpose' | 'codeHash' | 'expiresAt' | 'maxAttempts' | 'planInviteId'
  >, now: Date): Promise<{ otp: OtpCode; replacedOtpId: string | null }> {
    const key = {
      phone: data.phone, purpose: data.purpose,
      planInviteId: data.planInviteId ?? null,
    };
    const live = await tx.otpCode.findFirst({
      where: { ...key, consumedAt: null },
      select: { id: true },
    });
    await tx.otpCode.updateMany({
      where: { ...key, consumedAt: null },
      data: { consumedAt: now },
    });
    const otp = await tx.otpCode.create({
      data: { ...data, planInviteId: data.planInviteId ?? null },
    });
    return { otp, replacedOtpId: live?.id ?? null };
  }

  async claim(tx: Prisma.TransactionClient, input: {
    otpId?: string;
    phone: string;
    purpose: OtpPurpose;
    planInviteId?: string | null;
    code: string;
    now: Date;
  }): Promise<OtpClaimResult> {
    const { otpId, phone, purpose, code, now } = input;
    const planInviteId = input.planInviteId ?? null;
    const otp = otpId
      ? await tx.otpCode.findUnique({ where: { id: otpId } })
      : await tx.otpCode.findFirst({
          where: { phone, purpose, planInviteId, consumedAt: null },
          orderBy: { createdAt: 'desc' },
        });
    if (!otp) return { outcome: 'invalid' };

    const locked = await tx.otpCode.updateMany({
      where: { id: otp.id }, data: { updatedAt: now },
    });
    if (locked.count !== 1) return { outcome: 'invalid' };

    const current = await tx.otpCode.findUnique({ where: { id: otp.id } });
    if (
      !current || current.phone !== phone || current.purpose !== purpose ||
      (current.planInviteId ?? null) !== planInviteId
    ) return { outcome: 'invalid' };
    if (
      current.consumedAt || current.expiresAt <= now ||
      current.attempts >= current.maxAttempts
    ) {
      if (!current.consumedAt) await this.consumeIfActive(tx, current.id, now);
      return { outcome: 'invalid' };
    }

    const matches = await bcryptjs.compare(code, current.codeHash);
    if (!matches) {
      const nextAttempts = current.attempts + 1;
      await tx.otpCode.updateMany({
        where: {
          id: current.id, consumedAt: null, expiresAt: { gt: now },
          attempts: { lt: current.maxAttempts },
        },
        data: {
          attempts: { increment: 1 },
          ...(nextAttempts >= current.maxAttempts ? { consumedAt: now } : {}),
        },
      });
      return { outcome: 'invalid' };
    }

    const consumed = await tx.otpCode.updateMany({
      where: {
        id: current.id, consumedAt: null, expiresAt: { gt: now },
        attempts: { lt: current.maxAttempts },
      },
      data: { consumedAt: now },
    });
    if (consumed.count !== 1) return { outcome: 'invalid' };
    return {
      outcome: 'verified',
      otp: { ...current, consumedAt: now, updatedAt: now },
    };
  }
}
