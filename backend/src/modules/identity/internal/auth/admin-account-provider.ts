import { UnauthorizedException } from '@nestjs/common';
import { adminFirebaseProjectId, verifyFirebaseIdToken } from '../../../../platform/account-credentials/firebase-google-credential';
import { SIGN_IN_COPY } from '../../../../shared-kernel/copy/sign-in.ar';
import type { AdminAccountMethod } from '../../infrastructure/account-methods.repository';
import type { AccountProviderDto } from '../../api/auth-dto/account-methods.dto';

/** D139 (8): the panel's Firebase web settings, from `AUTH_ADMIN_FIREBASE_*` alone. */
export function adminFirebaseOptions() {
  const projectId = adminFirebaseProjectId();
  const apiKey = process.env.AUTH_ADMIN_FIREBASE_WEB_API_KEY?.trim();
  const appId = process.env.AUTH_ADMIN_FIREBASE_APP_ID?.trim();
  const providers = new Set((process.env.AUTH_ADMIN_FIREBASE_PROVIDERS ?? '').split(',').map(value => value.trim()));
  if (!projectId || !apiKey || !appId || (!providers.has('google') && !providers.has('apple'))) return null;

  return {
    projectId, apiKey, appId, authDomain: `${projectId}.firebaseapp.com`,
    google: providers.has('google'), apple: providers.has('apple'),
  };
}

export async function verifyAdminFederatedCredential(input: Pick<AccountProviderDto, 'provider' | 'credential'>) {
  const options = adminFirebaseOptions();
  if (!options?.[input.provider]) throw invalidAdminMethod();

  const providerId = input.provider === 'google' ? 'google.com' : 'apple.com';
  const method: AdminAccountMethod = input.provider === 'google' ? 'adminGoogleSubject' : 'adminAppleSubject';
  try {
    const claims = await verifyFirebaseIdToken(options.projectId, input.credential);
    const subjects = claims.firebase?.identities?.[providerId];
    const now = Math.floor(Date.now() / 1000);
    if (claims.firebase?.sign_in_provider !== providerId ||
        !Array.isArray(subjects) || subjects.length !== 1 || typeof subjects[0] !== 'string' ||
        subjects[0].length < 1 || subjects[0].length > 255 ||
        !Number.isInteger(claims.auth_time) || claims.auth_time < now - 300 || claims.auth_time > now + 60) {
      throw invalidAdminMethod();
    }
    return { method, subject: subjects[0] };
  } catch {
    throw invalidAdminMethod();
  }
}

export function invalidAdminMethod() {
  return new UnauthorizedException({
    statusCode: 401, code: 'ADMIN_AUTH_REJECTED', message: SIGN_IN_COPY.adminRejected,
  });
}
