import { createHmac } from 'node:crypto';
import { isIPv4, isIPv6 } from 'node:net';
import {
  HttpException,
  HttpStatus,
  Inject,
  Injectable,
  Optional,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import {
  OTP_CAPACITY_WARNING_SHARE,
  otpGlobalDailyLimit,
} from '../../../../platform/config/runtime-environment';
import { PrismaService } from '../../../../platform/database/prisma.service';
import { otpMinutesWords } from '../../../../platform/otp-transport/otp-delivery';
import { SIGN_IN_COPY, type AccountEmailCodeUse } from '../../../../shared-kernel/copy/sign-in.ar';
import { OTP_COPY } from '../../../../shared-kernel/copy/otp.ar';
import { otpDeliveryUnavailableError } from '../../public/auth-error';
import type { OtpDispatchContext } from '../../public/identity-auth.port';
import type { OtpCapacity } from '../../public/otp-capacity.port';
import {
  consumeOtpDispatchQuotaAttempt,
  readOtpDispatchQuotaCount,
  refundOtpDispatchQuota,
  type OtpQuotaCharge,
  type OtpQuotaPolicy,
} from '../../infrastructure/otp-dispatch-quota.repository';

export const OTP_DISPATCH_NOW = Symbol('OTP_DISPATCH_NOW');

/**
 * D160 step 2: what one consume spent, to be given back if the message was
 * never attempted. It refunds once, however many callers ask: the flag is
 * set before the first await, so two refunds racing in one process cannot
 * both pass it.
 */
export class OtpQuotaReceipt {
  private used = false;

  constructor(private readonly giveBack: () => Promise<void>) {}

  /** True when this call gave the counts back; false if one already did. */
  async refund(): Promise<boolean> {
    if (this.used) return false;
    this.used = true;
    await this.giveBack();
    return true;
  }
}

/** The app-wide rolling-day quota every code counts against. */
const GLOBAL_SCOPE = 'GLOBAL_DAY';
const GLOBAL_SUBJECT = 'aarast-otp';
const GLOBAL_WINDOW_MS = 24 * 60 * 60_000;
// SEC-01: the administration's sign-in code is asked only after a correct
// password, so it counts in a day of its own that no public request spends.
const ADMIN_SIGN_IN_SCOPE = 'ADMIN_SIGN_IN_DAY';

/**
 * Whose day of codes a code counts in: the public's (every code anyone can
 * ask for), or the administration's sign-in, asked only after a correct
 * password (SEC-01).
 */
export type OtpDispatchAudience = 'PUBLIC' | 'ADMIN_SIGN_IN';

/**
 * RA-BE-55: the sender the address limits count. An IPv6 subscriber holds a
 * whole /64 and may use any address in it, so counting the full address let
 * one sender rotate addresses past the limits and spend the app's day of
 * codes for everyone. IPv6 counts by its /64; an IPv4 address written as IPv6
 * (`::ffff:a.b.c.d`) is that IPv4 address; anything else is kept as given.
 */
export function otpIpSubject(rawIp?: string | null): string | null {
  const ip = rawIp?.trim().toLowerCase().replace(/%.*$/u, '');
  if (!ip) return null;
  const mapped = /^::ffff:(\d{1,3}(?:\.\d{1,3}){3})$/u.exec(ip);
  if (mapped && isIPv4(mapped[1])) return mapped[1];
  if (!isIPv6(ip)) return ip.slice(0, 128);
  const [head, tail = ''] = ip.split('::');
  const left = head ? head.split(':') : [];
  const right = ip.includes('::') && tail ? tail.split(':') : [];
  const groups = ip.includes('::')
    ? [...left, ...Array(8 - left.length - right.length).fill('0'), ...right]
    : left;
  if (groups.length !== 8) return ip.slice(0, 128);
  const network = groups
    .slice(0, 4)
    .map((group) => Number.parseInt(group || '0', 16).toString(16));
  return `${network.join(':')}::/64`;
}

/** «دقيقة», «دقيقتين», «5 دقائق», «50 دقيقة»: the count the way it is said. */
function counted(
  count: number,
  one: string,
  two: string,
  few: string,
  many: string,
): string {
  if (count === 1) return one;
  if (count === 2) return two;
  return count <= 10 ? `${count} ${few}` : `${count} ${many}`;
}

/**
 * D112 (Q-14): the wait as a person says it, never shorter than it is: a
 * minute for anything under one, minutes up to an hour, whole hours past it
 * (13 hours and 50 minutes is «14 ساعة», so nobody comes back to a second
 * refusal).
 */
export function otpWaitWords(retryAfterSeconds: number): string {
  const minutes = Math.max(1, Math.ceil(retryAfterSeconds / 60));
  if (minutes < 60) {
    return otpMinutesWords(minutes);
  }
  return counted(Math.ceil(minutes / 60), 'ساعة', 'ساعتين', 'ساعات', 'ساعة');
}

/**
 * D112 (Q-14), the owner's word: the refusal names the limit that was
 * reached and how long is left. A sentence about the number or the network,
 * with no «حاول» in either gender: who asks for a code has not said yet
 * whether they are the groom or the bride.
 */
function otpLimitRefusal(
  code: string,
  reached: string | null,
): (retryAfterSeconds: number) => { code: string; message: string } {
  return (retryAfterSeconds) => {
    const wait = `يتاح رمز جديد بعد ${otpWaitWords(retryAfterSeconds)}.`;
    return { code, message: reached ? `${reached} ${wait}` : wait };
  };
}

function codesWords(limit: number): string {
  return counted(limit, 'رمز', 'رمزين', 'رموز', 'رمز');
}

@Injectable()
export class OtpDispatchQuotaService {
  static readonly phoneCooldownMs = 60_000;
  static readonly retentionMs = 2 * 24 * 60 * 60_000;

  constructor(
    private readonly prisma: PrismaService,
    @Optional()
    @Inject(OTP_DISPATCH_NOW)
    private readonly now: () => Date = () => new Date(),
  ) {}

  async consume(
    phone: string,
    context: OtpDispatchContext = {},
    audience: OtpDispatchAudience = 'PUBLIC',
  ): Promise<OtpQuotaReceipt> {
    const charges = await this.consumePolicies(
      this.policies(phone, context.ip, context.device, audience),
    );
    return new OtpQuotaReceipt(() => this.refundCharges(charges));
  }

  private refundCharges(charges: readonly OtpQuotaCharge[]): Promise<void> {
    return refundOtpDispatchQuota(this.prisma, charges, this.now());
  }

  /**
   * D139: one email code's request and its mail, counted together: what is
   * asked (`emailRequestPolicies`) and the service's day of mail
   * (`emailServicePolicy`). The administration's sign-in counts the two
   * apart (`consumeEmailRequest`, then `consumeEmailSend` only when a mail
   * is sent), so its answer is the same for a registered address and any
   * other.
   */
  async consumeEmail(email: string, purpose: AccountEmailCodeUse, context: OtpDispatchContext): Promise<void> {
    await this.consumePolicies([
      ...this.emailRequestPolicies(email, purpose, context),
      this.emailServicePolicy(),
    ]);
  }

  /** The request's own allowances, spent whether or not a mail follows. */
  async consumeEmailRequest(email: string, purpose: AccountEmailCodeUse, context: OtpDispatchContext): Promise<void> {
    await this.consumePolicies(this.emailRequestPolicies(email, purpose, context));
  }

  /** The service's day of mail, spent only by a mail that is sent. */
  async consumeEmailSend(): Promise<void> {
    await this.consumePolicies([this.emailServicePolicy()]);
  }

  /**
   * D139: a mailbox's allowance, per use, so one use spent (a stranger
   * asking deletion codes for someone's address, say) never closes another
   * (its owner's sign-in). A day:
   * - sign-in 10, as a number's own day of WhatsApp codes (D112);
   * - deletion 5: asked once, five covering a lost mail and a retry;
   * - link 5: a mailbox is linked once;
   * - the administration's sign-in 10: staff sign in on a few devices a day;
   * - the administration's link 5, as the application's.
   */
  static readonly emailPurposeDailyLimit: Readonly<Record<AccountEmailCodeUse, number>> = {
    login: 10,
    delete: 5,
    link: 5,
    'admin-login': 10,
    'admin-link': 5,
  };

  /**
   * One network's allowance across every mailbox and use: 10 in ten minutes
   * and 50 a day, the WhatsApp codes' address ceiling (D92, RA-BE-144),
   * because a mobile network gives one address to many people.
   */
  static readonly emailAddressTenMinuteLimit = 10;
  static readonly emailAddressDailyLimit = 50;

  /**
   * The service's day of mail, protecting the sender's standing with its
   * provider. An address spends 50 at most, so ten addresses spend 500, a
   * quarter of it; closing the mail for everyone takes 40 networks (an IPv6
   * one counted by its /64, RA-BE-55). It was 300 beside 30 an address: ten
   * addresses closed it for everyone in a day.
   */
  static readonly emailServiceDailyLimit = 2000;

  private emailRequestPolicies(
    email: string,
    purpose: AccountEmailCodeUse,
    context: OtpDispatchContext,
  ): OtpQuotaPolicy[] {
    const day = 24 * 60 * 60_000;
    const ip = otpIpSubject(context.ip) ?? 'no-address';
    const mailbox = JSON.stringify([purpose, email]);
    const network = otpLimitRefusal('AUTH_EMAIL_CODE_LIMIT', SIGN_IN_COPY.emailLimit.network);
    return [
      {
        scope: 'EMAIL_COOLDOWN', subject: mailbox, limit: 1, windowMs: 60_000,
        refusal: otpLimitRefusal('AUTH_EMAIL_CODE_LIMIT', null),
      },
      {
        scope: 'EMAIL_PURPOSE_DAY', subject: mailbox,
        limit: OtpDispatchQuotaService.emailPurposeDailyLimit[purpose], windowMs: day,
        refusal: otpLimitRefusal('AUTH_EMAIL_CODE_LIMIT', SIGN_IN_COPY.emailLimit.mailbox),
      },
      {
        scope: 'EMAIL_IP_TEN_MIN', subject: ip,
        limit: OtpDispatchQuotaService.emailAddressTenMinuteLimit, windowMs: 10 * 60_000, refusal: network,
      },
      {
        scope: 'EMAIL_IP_DAY', subject: ip,
        limit: OtpDispatchQuotaService.emailAddressDailyLimit, windowMs: day, refusal: network,
      },
    ];
  }

  private emailServicePolicy(): OtpQuotaPolicy {
    return {
      scope: 'EMAIL_GLOBAL_DAY', subject: 'aarast-email-otp',
      limit: OtpDispatchQuotaService.emailServiceDailyLimit, windowMs: 24 * 60 * 60_000,
      refusal: otpLimitRefusal('AUTH_EMAIL_CODE_LIMIT', SIGN_IN_COPY.emailLimit.service),
    };
  }

  private async consumePolicies(policies: OtpQuotaPolicy[]): Promise<OtpQuotaCharge[]> {
    for (let attempt = 0; attempt < 3; attempt += 1) {
      try {
        return await consumeOtpDispatchQuotaAttempt(
          this.prisma,
          policies,
          this.now,
          OtpDispatchQuotaService.subjectHash,
        );
      } catch (error) {
        if (error instanceof HttpException) throw error;
        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          (error.code === 'P2002' || error.code === 'P2034') &&
          attempt < 2
        ) {
          continue;
        }
        throw otpDeliveryUnavailableError();
      }
    }
    throw otpDeliveryUnavailableError();
  }

  /**
   * D112 (Q-5), chosen where the owner left it to me: a number's allowance
   * (5 an hour, 10 a day) is counted per address that asks, so a stranger
   * asking for someone's number spends the stranger's allowance and not its
   * owner's; it used to close the owner out for a day. The number itself
   * keeps a higher ceiling across every address, because each code is a
   * WhatsApp message from one sender that must not be banned, and a code
   * nobody asked for is a nuisance to the number's owner.
   *
   * This raises the cost of closing a number from one address to three; it
   * does not end it. A separate allowance for whoever already holds a
   * session or proved their password would (recorded as a recommendation).
   */
  static readonly phoneHourlyLimit = 5;
  static readonly phoneDailyLimit = 10;
  static readonly phoneHourlyCeiling = 15;
  static readonly phoneDailyCeiling = 30;

  /**
   * RA-BE-140: a phone's own allowance, by the id it sends, across every
   * number and address it asks from.
   */
  static readonly deviceHourlyLimit = 10;
  static readonly deviceDailyLimit = 20;

  /**
   * RA-BE-144: a mobile network hands one address to many people (CGNAT).
   * The address's limit (10 in ten minutes, 50 a day) stays as D92 pins it
   * while the app's day is 150, across every phone. Inside it, a phone that
   * sends its id has a share of its own (half), so one phone on a shared
   * address cannot spend the address for the others. The id is only the
   * phone's word: rotating it never passes the address's limit. A phone
   * without an id counts against the address alone, as before.
   */
  static readonly addressTenMinuteShare = 5;
  static readonly addressDailyShare = 25;
  static readonly addressTenMinuteCeiling = 10;
  static readonly addressDailyCeiling = 50;

  /**
   * The administration's own day of sign-in codes: a handful of admins, each
   * signing in a few times a day. Small beside the public day, so the number
   * it protects from a ban (D92) is not put at risk by it.
   */
  static readonly adminSignInDailyLimit = 40;

  private policies(
    phone: string,
    rawIp?: string | null,
    rawDevice?: string | null,
    audience: OtpDispatchAudience = 'PUBLIC',
  ): OtpQuotaPolicy[] {
    const ip = otpIpSubject(rawIp);
    const device = rawDevice?.trim() || null;
    // No address known (a caller behind nothing that reports one): one
    // shared allowance, the number's own as before.
    const atAddress = `${phone}|${ip ?? 'no-address'}`;
    const ceiling = otpLimitRefusal(
      'OTP_LIMIT_PHONE_CEILING',
      'طلبات رموز كثيرة على هذا الرقم.',
    );
    const policies: OtpQuotaPolicy[] = [
      {
        scope: 'PHONE_COOLDOWN',
        subject: phone,
        limit: 1,
        windowMs: OtpDispatchQuotaService.phoneCooldownMs,
        refusal: otpLimitRefusal('OTP_LIMIT_COOLDOWN', null),
      },
      {
        scope: 'PHONE_IP_HOUR',
        subject: atAddress,
        limit: OtpDispatchQuotaService.phoneHourlyLimit,
        windowMs: 60 * 60_000,
        refusal: otpLimitRefusal(
          'OTP_LIMIT_PHONE_HOUR',
          `هذا الرقم طلب ${codesWords(OtpDispatchQuotaService.phoneHourlyLimit)} في ساعة.`,
        ),
      },
      {
        scope: 'PHONE_IP_DAY',
        subject: atAddress,
        limit: OtpDispatchQuotaService.phoneDailyLimit,
        windowMs: 24 * 60 * 60_000,
        refusal: otpLimitRefusal(
          'OTP_LIMIT_PHONE_DAY',
          `هذا الرقم طلب ${codesWords(OtpDispatchQuotaService.phoneDailyLimit)} اليوم.`,
        ),
      },
      {
        scope: 'PHONE_HOUR',
        subject: phone,
        limit: OtpDispatchQuotaService.phoneHourlyCeiling,
        windowMs: 60 * 60_000,
        refusal: ceiling,
      },
      {
        scope: 'PHONE_DAY',
        subject: phone,
        limit: OtpDispatchQuotaService.phoneDailyCeiling,
        windowMs: 24 * 60 * 60_000,
        refusal: ceiling,
      },
      audience === 'ADMIN_SIGN_IN'
        ? {
            scope: ADMIN_SIGN_IN_SCOPE,
            subject: GLOBAL_SUBJECT,
            limit: OtpDispatchQuotaService.adminSignInDailyLimit,
            windowMs: GLOBAL_WINDOW_MS,
            refusal: otpLimitRefusal(
              'OTP_LIMIT_SERVICE_DAY',
              OTP_COPY.adminSignInDayReached,
            ),
          }
        : {
            scope: GLOBAL_SCOPE,
            subject: GLOBAL_SUBJECT,
            limit: this.globalDailyLimit(),
            windowMs: GLOBAL_WINDOW_MS,
            // The whole app's day of codes: nothing this person did, and
            // the count itself is not theirs to know.
            refusal: otpLimitRefusal(
              'OTP_LIMIT_SERVICE_DAY',
              'نفدت رموز اليوم عندنا للجميع.',
            ),
          },
    ];
    if (device) {
      const phoneDevice = otpLimitRefusal(
        'OTP_LIMIT_DEVICE',
        'طلبات رموز كثيرة من هذا الجوال.',
      );
      policies.push(
        {
          scope: 'DEVICE_HOUR',
          subject: device,
          limit: OtpDispatchQuotaService.deviceHourlyLimit,
          windowMs: 60 * 60_000,
          refusal: phoneDevice,
        },
        {
          scope: 'DEVICE_DAY',
          subject: device,
          limit: OtpDispatchQuotaService.deviceDailyLimit,
          windowMs: 24 * 60 * 60_000,
          refusal: phoneDevice,
        },
      );
    }
    if (ip) {
      const network = otpLimitRefusal(
        'OTP_LIMIT_NETWORK',
        'طلبات رموز كثيرة من هذه الشبكة.',
      );
      if (device) {
        const atAddressDevice = `${ip}|${device}`;
        policies.push(
          {
            scope: 'IP_DEVICE_TEN_MIN',
            subject: atAddressDevice,
            limit: OtpDispatchQuotaService.addressTenMinuteShare,
            windowMs: 10 * 60_000,
            refusal: network,
          },
          {
            scope: 'IP_DEVICE_DAY',
            subject: atAddressDevice,
            limit: OtpDispatchQuotaService.addressDailyShare,
            windowMs: 24 * 60 * 60_000,
            refusal: network,
          },
        );
      }
      policies.push(
        {
          scope: 'IP_TEN_MIN',
          subject: ip,
          limit: OtpDispatchQuotaService.addressTenMinuteCeiling,
          windowMs: 10 * 60_000,
          refusal: network,
        },
        {
          scope: 'IP_DAY',
          subject: ip,
          limit: OtpDispatchQuotaService.addressDailyCeiling,
          windowMs: 24 * 60 * 60_000,
          refusal: network,
        },
      );
    }
    return policies;
  }

  /**
   * RA-BE-02 (J1-19): how close the whole app is to its daily code limit, for
   * the readiness check and its alarm. Exhausted means no new account can be
   * made by WhatsApp code until the rolling day turns.
   */
  async capacity(): Promise<OtpCapacity> {
    const limit = this.globalDailyLimit();
    const used = await readOtpDispatchQuotaCount(
      this.prisma,
      GLOBAL_SCOPE,
      OtpDispatchQuotaService.subjectHash(GLOBAL_SCOPE, GLOBAL_SUBJECT),
      GLOBAL_WINDOW_MS,
      this.now(),
    );
    if (used >= limit) return 'exhausted';
    return used >= Math.ceil(limit * OTP_CAPACITY_WARNING_SHARE) ? 'near_limit' : 'up';
  }

  private globalDailyLimit(): number {
    try {
      return otpGlobalDailyLimit();
    } catch {
      throw otpDeliveryUnavailableError();
    }
  }

  static subjectHash(scope: string, subject: string): string {
    const configured = process.env.AUTH_LOGIN_THROTTLE_PEPPER?.trim();
    if (!configured && process.env.NODE_ENV === 'production') {
      throw otpDeliveryUnavailableError();
    }
    const pepper = configured || 'aarast-local-login-throttle-pepper-v1';
    return createHmac('sha256', pepper)
      .update(`otp-dispatch-v1:${scope}:${subject}`, 'utf8')
      .digest('hex');
  }
}
