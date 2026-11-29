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

export function accountEmailEnabled(): boolean {
  return emailTransportConfig() !== null;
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
  } catch {
    // SMTP can time out after acceptance. Keep the challenge usable until it expires.
    logger.warn('Email code delivery could not be confirmed');
    return 'UNCERTAIN' as const;
  } finally {
    transport.close();
  }
}
