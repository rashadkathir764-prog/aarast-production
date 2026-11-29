import { ServiceUnavailableException, UnauthorizedException } from '@nestjs/common';
import { OAuth2Client } from 'google-auth-library';
import { appleSignInEnabled, redeemAppleAuthorization } from '../../../../platform/account-credentials/apple-credential';
import { SIGN_IN_COPY } from '../../../../shared-kernel/copy/sign-in.ar';
import type { AccountProviderDto } from '../../api/auth-dto/account-methods.dto';

import { verifiedGmailMailbox } from './account-sign-in-policy';

/**
 * D139 (7): Google's ID token is verified here, directly: its signature by
 * Google's published certificates, its issuer, its expiry, and an audience
 * that is one of this app's OAuth clients (`AUTH_GOOGLE_CLIENT_IDS`). That is
 * the whole proof; no third party keeps a user of ours for it.
 */
const google = new OAuth2Client();

function googleClientIds(): string[] {
  return (process.env.AUTH_GOOGLE_CLIENT_IDS ?? '').split(',').map((id) => id.trim()).filter(Boolean);
}

export function accountProviders() {
  return { google: googleClientIds().length > 0, apple: appleSignInEnabled() };
}

export interface VerifiedAccountProvider {
  method: 'googleSubject' | 'appleSubject';
  subject: string;
  name?: string;
  /** Apple's sealed refresh token, kept to revoke the app's access (D63). */
  revocationCredential?: string;
  /** The Gmail mailbox Google verified, if it is one (D139 (2)). */
  verifiedEmail?: string;
}

export async function verifyAccountProvider(input: AccountProviderDto): Promise<VerifiedAccountProvider> {
  if (!accountProviders()[input.provider]) throw providerUnavailable();
  try {
    if (input.provider === 'google') {
      const ticket = await google.verifyIdToken({ idToken: input.credential, audience: googleClientIds() });
      const payload = ticket.getPayload();
      if (!payload?.sub) throw new Error('GoogleSubjectMissing');
      return {
        method: 'googleSubject', subject: payload.sub, name: payload.name,
        verifiedEmail: verifiedGmailMailbox(payload.email, payload.email_verified),
      };
    }

    const apple = await redeemAppleAuthorization(input.credential);
    return { method: 'appleSubject', ...apple, name: input.name };
  } catch {
    throw new UnauthorizedException({
      statusCode: 401, code: 'AUTH_PROVIDER_REJECTED', message: SIGN_IN_COPY.providerRejected,
    });
  }
}

function providerUnavailable() {
  return new ServiceUnavailableException({
    statusCode: 503, code: 'AUTH_PROVIDER_UNAVAILABLE', message: SIGN_IN_COPY.providerUnavailable,
  });
}
