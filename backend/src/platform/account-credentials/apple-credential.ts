import { createCipheriv, createDecipheriv, createPrivateKey, randomBytes } from 'node:crypto';
import { createRemoteJWKSet, jwtVerify, SignJWT } from 'jose';
import { readBoundedJson } from '../http/bounded-json-response';

const issuer = 'https://appleid.apple.com';
const keys = createRemoteJWKSet(new URL(issuer + '/auth/keys'));

function appleConfig() {
  const clientId = process.env.AUTH_APPLE_CLIENT_ID?.trim();
  const teamId = process.env.AUTH_APPLE_TEAM_ID?.trim();
  const keyId = process.env.AUTH_APPLE_KEY_ID?.trim();
  const privateKey = process.env.AUTH_APPLE_PRIVATE_KEY?.replace(/\\n/gu, '\n').trim();
  const encryptionKey = Buffer.from(process.env.AUTH_APPLE_TOKEN_KEY ?? '', 'base64');
  if (!clientId || !teamId || !keyId || !privateKey || encryptionKey.length !== 32) return null;

  try {
    const key = createPrivateKey({ key: privateKey, format: 'pem', type: 'pkcs8' });
    if (key.asymmetricKeyType !== 'ec' || key.asymmetricKeyDetails?.namedCurve !== 'prime256v1') {
      return null;
    }
    return { clientId, teamId, keyId, key, encryptionKey };
  } catch {
    return null;
  }
}

export function appleSignInEnabled() {
  return appleConfig() !== null;
}

function requiredConfig() {
  const config = appleConfig();
  if (!config) throw new Error('AppleCredentialConfigurationUnavailable');
  return config;
}

async function postApple(path: '/auth/token' | '/auth/revoke', params: Record<string, string>, config: NonNullable<ReturnType<typeof appleConfig>>) {
  const clientSecret = await new SignJWT({})
    .setProtectedHeader({ alg: 'ES256', kid: config.keyId })
    .setIssuer(config.teamId).setSubject(config.clientId).setAudience(issuer)
    .setIssuedAt().setExpirationTime('5m').sign(config.key);
  return fetch(issuer + path, {
    method: 'POST', redirect: 'error', signal: AbortSignal.timeout(8_000),
    body: new URLSearchParams({ client_id: config.clientId, client_secret: clientSecret, ...params }),
  });
}

export async function redeemAppleAuthorization(code: string) {
  const config = requiredConfig();
  const response = await postApple('/auth/token', { code, grant_type: 'authorization_code' }, config);
  if (!response.ok) throw new Error('AppleAuthorizationRejected');
  const tokens = await readBoundedJson<{ id_token?: string; refresh_token?: string }>(response);
  if (!tokens.id_token || !tokens.refresh_token) throw new Error('AppleCredentialMissing');
  const { payload } = await jwtVerify(tokens.id_token, keys, {
    algorithms: ['RS256'], issuer, audience: config.clientId,
    requiredClaims: ['sub', 'iat', 'exp'],
  });
  if (!payload.sub) throw new Error('AppleSubjectMissing');
  return { subject: payload.sub, revocationCredential: sealAppleCredential(tokens.refresh_token, config.encryptionKey) };
}

export function sealAppleCredential(token: string, key: Buffer): string {
  const nonce = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', key, nonce);
  const ciphertext = Buffer.concat([cipher.update(token, 'utf8'), cipher.final()]);
  return Buffer.concat([nonce, cipher.getAuthTag(), ciphertext]).toString('base64url');
}

export function openAppleCredential(encrypted: string, key: Buffer): string {
  const data = Buffer.from(encrypted, 'base64url');
  const cipher = createDecipheriv('aes-256-gcm', key, data.subarray(0, 12));
  cipher.setAuthTag(data.subarray(12, 28));
  return Buffer.concat([cipher.update(data.subarray(28)), cipher.final()]).toString('utf8');
}

export async function revokeAppleCredential(encrypted: string) {
  const config = requiredConfig();
  const token = openAppleCredential(encrypted, config.encryptionKey);
  const response = await postApple('/auth/revoke', { token, token_type_hint: 'refresh_token' }, config);
  if (!response.ok) throw new Error('AppleCredentialRevocationFailed');
}
