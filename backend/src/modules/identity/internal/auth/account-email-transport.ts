import { Logger, ServiceUnavailableException } from '@nestjs/common';
import { createTransport } from 'nodemailer';
import { SIGN_IN_COPY, type AccountEmailCodeUse } from '../../../../shared-kernel/copy/sign-in.ar';

const logger = new Logger('AccountEmailTransport');

function emailTransportConfig() {
  const smtpUrl = process.env.AUTH_EMAIL_SMTP_URL?.trim();
  const from = process.env.AUTH_EMAIL_FROM?.trim();
  if (!smtpUrl || !from) return null;

  try {
    const url = new URL(smtpUrl);
    if (!url.hostname || (url.protocol !== 'smtp:' && url.protocol !== 'smtps:')) return null;
    return {
      from,
      transport: {
        host: url.hostname,
        port: url.port ? Number(url.port) : undefined,
        secure: url.protocol === 'smtps:',
        auth: url.username ? {
          user: decodeURIComponent(url.username),
          pass: decodeURIComponent(url.password),
        } : undefined,
        requireTLS: true,
        connectionTimeout: 8_000,
        greetingTimeout: 8_000,
        socketTimeout: 12_000,
      },
    };
  } catch {
    // URL errors can include the connection string. Return a generic error.
    return null;
  }
}

/**
 * Errors nodemailer raises before the mail is handed over: the login refused
 * (`EAUTH`), the server not reached (`ECONNECTION`, `EDNS`), its secure
 * channel refused (`ETLS`), or the address refused (`EENVELOPE`). Nothing was
 * sent, and no wait makes it arrive. Anything else (a timeout after the
 * message was written) may have been delivered.
 */
const REFUSED_BEFORE_HANDOVER = new Set(['EAUTH', 'ECONNECTION', 'EDNS', 'ETLS', 'EENVELOPE']);

export function emailDeliveryOutcome(error: unknown): 'REFUSED' | 'UNCERTAIN' {
  const { code, command } = (error ?? {}) as { code?: unknown; command?: unknown };
  // A failure at the connection step (`CONN`: refused, a timeout, a reset)
  // came before any mail was written.
  if (command === 'CONN') return 'REFUSED';
  return typeof code === 'string' && REFUSED_BEFORE_HANDOVER.has(code) ? 'REFUSED' : 'UNCERTAIN';
}

/**
 * Rashad (2026-12-09): the email way was offered while the mail server
 * refused the server's login, and every code «may still arrive». A refusal
 * hides the way (`GET /auth/methods`) until a check of the mail server
 * passes again; the check runs at start and at most every [RECHECK_MS].
 */
const RECHECK_MS = 10 * 60_000;
let refusedAt: number | null = null;
let checking: Promise<void> | null = null;

export function resetAccountEmailHealth(): void {
  refusedAt = null;
  checking = null;
}

/** Logs in to the mail server without sending: its answer sets the way. */
export function checkAccountEmailTransport(): Promise<void> {
  const config = emailTransportConfig();
  if (!config) return Promise.resolve();
  checking ??= (async () => {
    const transport = createTransport(config.transport);
    try {
      await transport.verify();
      refusedAt = null;
    } catch (error) {
      if (emailDeliveryOutcome(error) === 'REFUSED') {
        refusedAt = Date.now();
        logger.error(`The mail server refused the server (${String((error as { code?: unknown }).code)}); the email way is hidden`);
      }
    } finally {
      transport.close();
      checking = null;
    }
  })();
  return checking;
}

export function accountEmailEnabled(): boolean {
  if (emailTransportConfig() === null) return false;
  if (refusedAt === null) return true;
  if (Date.now() - refusedAt >= RECHECK_MS) void checkAccountEmailTransport();
  return false;
}

export function accountEmailUnavailable() {
  return new ServiceUnavailableException({
    statusCode: 503, code: 'AUTH_EMAIL_UNAVAILABLE', message: SIGN_IN_COPY.emailUnavailable,
  });
}

export async function sendAccountEmailCode(email: string, code: string, use: AccountEmailCodeUse) {
  const config = emailTransportConfig();
  if (!config) throw accountEmailUnavailable();
  const { from } = config;
  const transport = createTransport(config.transport);
  try {
    await transport.sendMail({
      from, to: email, subject: SIGN_IN_COPY.email.subject(use), text: SIGN_IN_COPY.email.body(use, code),
    });
    return 'ACCEPTED' as const;
  } catch (error) {
    if (emailDeliveryOutcome(error) === 'REFUSED') {
      refusedAt = Date.now();
      logger.error(`The mail server refused the code (${String((error as { code?: unknown }).code)}); the email way is hidden`);
      throw accountEmailUnavailable();
    }
    // SMTP can time out after acceptance. Keep the challenge usable until it expires.
    logger.warn('Email code delivery could not be confirmed');
    return 'UNCERTAIN' as const;
  } finally {
    transport.close();
  }
}
