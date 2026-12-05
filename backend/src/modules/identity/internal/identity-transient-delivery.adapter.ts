import { HttpException, HttpStatus, Injectable, Logger } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../../platform/database/prisma.service';
import {
  openWaCircuitBreaker,
  openWaDeliveryMonitor,
} from '../../../platform/otp-transport/openwa-channel-health';
import {
  OpenWaTransientDeliveryNotAttemptedError,
  OpenWaTransientDeliveryRejectedError,
  OpenWaTransientDeliveryUncertainError,
  sendOpenWaTransientText,
} from '../../../platform/otp-transport/openwa-transient-text';
import {
  consumeOtpDispatchQuotaAttempt,
  refundOtpDispatchQuota,
  type OtpQuotaCharge,
  type OtpQuotaPolicy,
} from '../infrastructure/otp-dispatch-quota.repository';
import { OtpDispatchQuotaService } from './auth/otp-dispatch-quota.service';
import {
  IdentityTransientDeliveryInput,
  IdentityTransientDeliveryPort,
  IdentityTransientDeliveryRejectedError,
  IdentityTransientDeliveryUncertainError,
} from '../public/identity-transient-delivery.port';

const DAY_MS = 24 * 60 * 60_000;

/**
 * RA-BE-34: the invites' WhatsApp messages leave from the number that sends
 * the sign-in codes, and nothing counted them: one account could send
 * thousands of unasked links, and a ban of the number stops every sign-in
 * (D92 caps the codes for that reason). They have their own budget, apart
 * from the codes' so invites never use up sign-in: a number gets at most a
 * few a day, and the app at most so many. Past it the message is refused,
 * which the invite reads as «not sent: copy the link» (the invite stands).
 */
export type TransientMessageKind = 'INVITE_LINK' | 'SECURITY_NOTICE';

export const TRANSIENT_PER_PHONE_DAILY_LIMIT = 3;
export const TRANSIENT_DAILY_LIMIT = 300;

@Injectable()
export class IdentityTransientDeliveryAdapter
  implements IdentityTransientDeliveryPort
{
  private readonly logger = new Logger(IdentityTransientDeliveryAdapter.name);

  constructor(private readonly prisma: PrismaService) {}

  /**
   * D160 step 2: the number's breaker first (open, the message is refused
   * before its budget is spent: the invite says «copy the link»), then the
   * budget, given back if the message was certainly never attempted.
   *
   * `kind` labels the channel's counts (D160 step 1). It stays off the
   * provider-neutral public port (pinned by the R6 law): through the port
   * every message is an invite; Identity's own phone-change notice passes
   * SECURITY_NOTICE here directly.
   */
  async send(
    input: IdentityTransientDeliveryInput,
    kind: TransientMessageKind = 'INVITE_LINK',
  ): Promise<void> {
    const monitor = openWaDeliveryMonitor();
    const admission = await openWaCircuitBreaker().admit();
    if (!admission.admitted) {
      monitor.record(kind, 'REFUSED');
      throw new IdentityTransientDeliveryRejectedError();
    }
    try {
      const charges = await this.consumeQuota(input.phone);
      try {
        await sendOpenWaTransientText(input);
        monitor.record(kind, 'DELIVERED');
      } catch (error) {
        if (error instanceof OpenWaTransientDeliveryUncertainError) {
          monitor.record(kind, 'UNCERTAIN');
          throw new IdentityTransientDeliveryUncertainError();
        }
        if (error instanceof OpenWaTransientDeliveryNotAttemptedError) {
          monitor.record(kind, 'NOT_ATTEMPTED');
          await this.refund(charges);
          throw new IdentityTransientDeliveryRejectedError();
        }
        if (error instanceof OpenWaTransientDeliveryRejectedError) {
          monitor.record(kind, 'REJECTED');
          throw new IdentityTransientDeliveryRejectedError();
        }
        throw error;
      }
    } finally {
      admission.release();
    }
  }

  /** The message is «not sent» either way; a failed refund only logs. */
  private async refund(charges: readonly OtpQuotaCharge[]): Promise<void> {
    try {
      await refundOtpDispatchQuota(this.prisma, charges, new Date());
    } catch (error) {
      this.logger.error(
        `An unsent message's budget could not be given back (${
          error instanceof Error ? error.name : 'unknown error'
        })`,
      );
    }
  }

  private async consumeQuota(phone: string): Promise<OtpQuotaCharge[]> {
    const policies: OtpQuotaPolicy[] = [
      {
        scope: 'TRANSIENT_PHONE_DAY',
        subject: phone,
        limit: TRANSIENT_PER_PHONE_DAILY_LIMIT,
        windowMs: DAY_MS,
      },
      {
        scope: 'TRANSIENT_GLOBAL_DAY',
        subject: 'aarast-transient',
        limit: TRANSIENT_DAILY_LIMIT,
        windowMs: DAY_MS,
      },
    ];
    for (let attempt = 0; attempt < 3; attempt += 1) {
      try {
        return await consumeOtpDispatchQuotaAttempt(
          this.prisma,
          policies,
          () => new Date(),
          OtpDispatchQuotaService.subjectHash,
        );
      } catch (error) {
        if (
          error instanceof HttpException &&
          error.getStatus() === HttpStatus.TOO_MANY_REQUESTS
        ) {
          throw new IdentityTransientDeliveryRejectedError();
        }
        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          (error.code === 'P2002' || error.code === 'P2034') &&
          attempt < 2
        ) {
          continue;
        }
        throw error;
      }
    }
    throw new IdentityTransientDeliveryRejectedError();
  }
}
