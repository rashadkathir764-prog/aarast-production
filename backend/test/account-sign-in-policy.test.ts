import assert from 'node:assert/strict';
import test from 'node:test';
import { generateKeyPairSync, randomBytes, type KeyObject } from 'node:crypto';
import { exportJWK, jwtVerify, SignJWT } from 'jose';
import { OAuth2Client } from 'google-auth-library';
import {
  accountEmailChallengeKeys,
  canStartAccountSession,
  emailCodeDigest,
  emailCodeKey,
  emailCodeSecret,
  normalizeSignInEmail,
  verifiedGmailMailbox,
} from '../src/modules/identity/internal/auth/account-sign-in-policy';
import { appleSignInEnabled, sealAppleCredential, openAppleCredential, redeemAppleAuthorization } from '../src/platform/account-credentials/apple-credential';
import { accountEmailEnabled, emailDeliveryOutcome, resetAccountEmailHealth, sendAccountEmailCode } from '../src/modules/identity/internal/auth/account-email-transport';
import { accountProviders, verifyAccountProvider } from '../src/modules/identity/internal/auth/account-provider';
import { SIGN_IN_COPY } from '../src/shared-kernel/copy/sign-in.ar';

// A JWT secret made for this run: a fixed one in the source reads as a
// leaked key to the secret scan (gitleaks), and no test needs its value.
const testJwtSecret = randomBytes(24).toString('base64url');

function withEnvironment(t: { after: (fn: () => void) => void }, values: Record<string, string | undefined>) {
  for (const [key, value] of Object.entries(values)) {
    const previous = process.env[key];
    if (value === undefined) delete process.env[key];
    else process.env[key] = value;
    t.after(() => {
      if (previous === undefined) delete process.env[key];
      else process.env[key] = previous;
    });
  }
}

// D139 (7): Google's ID token is verified by the library's own check (the
// signature by the published certificate, the issuer, the expiry, the
// audience). The test signs real tokens with its own key and gives the
// library that key's certificate in place of Google's; nothing of the check
// itself is replaced.
const googleKeys = generateKeyPairSync('rsa', { modulusLength: 2048 });
const googleKid = 'test-google-key';
const appClientId = 'aarast-server.apps.googleusercontent.com';

function googleIdToken(claims: Record<string, unknown>, key: KeyObject = googleKeys.privateKey) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({
    iss: 'https://accounts.google.com', sub: '1234567890', aud: appClientId,
    iat: now, exp: now + 600,
    email: 'owner@gmail.com', email_verified: true, name: 'صاحب الحساب',
    ...claims,
  })
    .setProtectedHeader({ alg: 'RS256', kid: googleKid, typ: 'JWT' })
    .sign(key);
}

function trustTestGoogleCertificate(t: { mock: { method: typeof test.mock.method } }) {
  const publicPem = String(googleKeys.publicKey.export({ format: 'pem', type: 'spki' }));
  return t.mock.method(
    OAuth2Client.prototype,
    'getFederatedSignonCertsAsync',
    async () => ({ certs: { [googleKid]: publicPem }, format: 'PEM' }) as never,
  );
}

test('Google is verified directly: a token for this app passes, with its subject and Gmail', async (t) => {
  withEnvironment(t, { AUTH_GOOGLE_CLIENT_IDS: `other.apps.googleusercontent.com, ${appClientId}` });
  const certificates = trustTestGoogleCertificate(t);
  const fetchCalls = t.mock.method(globalThis, 'fetch', async () => {
    throw new Error('no network call is expected: Firebase is not in the path');
  });

  assert.equal(accountProviders().google, true);
  const identity = await verifyAccountProvider({ provider: 'google', credential: await googleIdToken({}) });
  assert.equal(identity.method, 'googleSubject');
  assert.equal(identity.subject, '1234567890');
  assert.equal(identity.verifiedEmail, 'owner@gmail.com');
  assert.equal(identity.revocationCredential, undefined);
  assert.ok(certificates.mock.callCount() >= 1, 'the token was checked against the certificate');
  assert.equal(fetchCalls.mock.callCount(), 0);
});

test('Google refuses a token issued for another audience', async (t) => {
  withEnvironment(t, { AUTH_GOOGLE_CLIENT_IDS: appClientId });
  trustTestGoogleCertificate(t);
  const foreign = await googleIdToken({ aud: 'someone-elses-app.apps.googleusercontent.com' });
  await assert.rejects(verifyAccountProvider({ provider: 'google', credential: foreign }), (error: any) =>
    error.getStatus() === 401 && error.getResponse().code === 'AUTH_PROVIDER_REJECTED');
});

test('Google refuses a token of another issuer, a forged signature and an expired token', async (t) => {
  withEnvironment(t, { AUTH_GOOGLE_CLIENT_IDS: appClientId });
  trustTestGoogleCertificate(t);
  const rejected = (credential: string) =>
    assert.rejects(verifyAccountProvider({ provider: 'google', credential }), { status: 401 });
  await rejected(await googleIdToken({ iss: 'https://accounts.example.test' }));
  await rejected(await googleIdToken({}, generateKeyPairSync('rsa', { modulusLength: 2048 }).privateKey));
  const now = Math.floor(Date.now() / 1000);
  await rejected(await googleIdToken({ iat: now - 7200, exp: now - 3600 }));
});

test('Google is not offered without an accepted client ID', async (t) => {
  withEnvironment(t, { AUTH_GOOGLE_CLIENT_IDS: undefined });
  assert.equal(accountProviders().google, false);
  await assert.rejects(
    verifyAccountProvider({ provider: 'google', credential: 'x'.repeat(40) }),
    { status: 503 },
  );
});

test('only Google-managed and verified Gmail mailboxes can be enrolled at Google sign-up', () => {
  assert.equal(verifiedGmailMailbox('NAME@gmail.com', true), 'name@gmail.com');
  assert.equal(verifiedGmailMailbox('name@gmail.com', false), undefined);
  assert.equal(verifiedGmailMailbox('name@company.test', true), undefined);
});

test('Apple revocation credentials are encrypted and authenticated', () => {
  const key = randomBytes(32);
  const ciphertext = sealAppleCredential('revocation-fixture', key);
  assert.equal(openAppleCredential(ciphertext, key), 'revocation-fixture');
  assert.notEqual(sealAppleCredential('revocation-fixture', key), ciphertext);
  assert.throws(() => openAppleCredential(ciphertext, randomBytes(32)));
});

const appleClientId = 'com.aarast.aarastMobile';
const appleSigningKeys = generateKeyPairSync('ec', { namedCurve: 'prime256v1' });
const appleTokenKey = randomBytes(32);
// Apple's ID-token key, published at /auth/keys; the test serves its own.
const appleIdTokenKeys = generateKeyPairSync('rsa', { modulusLength: 2048 });

function appleEnvironment(t: { after: (fn: () => void) => void }) {
  withEnvironment(t, {
    AUTH_APPLE_CLIENT_ID: appleClientId,
    AUTH_APPLE_TEAM_ID: 'TESTTEAMXX',
    AUTH_APPLE_KEY_ID: 'TESTKEYXXX',
    AUTH_APPLE_TOKEN_KEY: appleTokenKey.toString('base64'),
    AUTH_APPLE_PRIVATE_KEY: String(appleSigningKeys.privateKey.export({ format: 'pem', type: 'pkcs8' })),
  });
}

function appleIdToken(claims: { iss?: string; aud?: string } = {}) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({
    iss: 'https://appleid.apple.com', aud: appleClientId, sub: '001234.apple-subject.0001',
    iat: now, exp: now + 600,
    ...claims,
  })
    .setProtectedHeader({ alg: 'RS256', kid: 'test-apple-key' })
    .sign(appleIdTokenKeys.privateKey);
}

/** Apple's two endpoints as the server calls them: the code's exchange and the keys. */
async function serveApple(t: { mock: { method: typeof test.mock.method } }, idToken: string) {
  const jwk = { ...(await exportJWK(appleIdTokenKeys.publicKey)), kid: 'test-apple-key', alg: 'RS256', use: 'sig' };
  return t.mock.method(globalThis, 'fetch', async (url: string | URL, request?: RequestInit) => {
    const target = String(url);
    if (target === 'https://appleid.apple.com/auth/keys') return Response.json({ keys: [jwk] });
    assert.equal(target, 'https://appleid.apple.com/auth/token');
    const form = new URLSearchParams(String(request?.body));
    assert.equal(form.get('grant_type'), 'authorization_code');
    // The client secret is the server's ES256 proof to Apple.
    await jwtVerify(form.get('client_secret')!, appleSigningKeys.publicKey, {
      algorithms: ['ES256'], issuer: 'TESTTEAMXX', subject: appleClientId, audience: 'https://appleid.apple.com',
    });
    return Response.json({ id_token: idToken, refresh_token: 'apple-refresh-token-fixture' });
  });
}

test('Apple: an ID token of Apple for this app passes and its refresh token is kept sealed', async (t) => {
  appleEnvironment(t);
  await serveApple(t, await appleIdToken());
  const identity = await verifyAccountProvider({ provider: 'apple', credential: 'apple-code-fixture-123', name: 'سارة' });
  assert.equal(identity.method, 'appleSubject');
  assert.equal(identity.subject, '001234.apple-subject.0001');
  assert.equal(identity.name, 'سارة');
  assert.equal(openAppleCredential(identity.revocationCredential!, appleTokenKey), 'apple-refresh-token-fixture');
});

test('Apple refuses an ID token of another issuer', async (t) => {
  appleEnvironment(t);
  await serveApple(t, await appleIdToken({ iss: 'https://appleid.example.test' }));
  await assert.rejects(redeemAppleAuthorization('apple-code-fixture-123'));
  await assert.rejects(
    verifyAccountProvider({ provider: 'apple', credential: 'apple-code-fixture-123' }),
    (error: any) => error.getStatus() === 401 && error.getResponse().code === 'AUTH_PROVIDER_REJECTED',
  );
});

test('Apple refuses an ID token for another audience', async (t) => {
  appleEnvironment(t);
  await serveApple(t, await appleIdToken({ aud: 'com.someone.else' }));
  await assert.rejects(redeemAppleAuthorization('apple-code-fixture-123'));
  await assert.rejects(
    verifyAccountProvider({ provider: 'apple', credential: 'apple-code-fixture-123' }),
    { status: 401 },
  );
});

test('Apple is advertised only with a signing key that can produce ES256 proofs', async (t) => {
  appleEnvironment(t);
  process.env.AUTH_APPLE_PRIVATE_KEY = 'invalid-key-fixture';
  assert.equal(appleSignInEnabled(), false);

  const wrongCurve = generateKeyPairSync('ec', { namedCurve: 'secp384r1' }).privateKey;
  process.env.AUTH_APPLE_PRIVATE_KEY = String(wrongCurve.export({ format: 'pem', type: 'pkcs8' }));
  assert.equal(appleSignInEnabled(), false);

  process.env.AUTH_APPLE_PRIVATE_KEY = String(appleSigningKeys.privateKey.export({ format: 'pem', type: 'pkcs8' }));
  assert.equal(appleSignInEnabled(), true);

  const exchange = t.mock.method(globalThis, 'fetch', async () => new Response(null, { status: 400 }));
  await assert.rejects(redeemAppleAuthorization('fixture-code'), /AppleAuthorizationRejected/);
  assert.equal(exchange.mock.callCount(), 1);
});

const phoneFreeAccount = {
  role: 'USER', status: 'ACTIVE', appAccountActivatedAt: new Date(),
  phoneVerifiedAt: null, googleSubject: 'google-account',
};

test('a phone-free Google account can hold an app session but never an admin session', () => {
  assert.equal(canStartAccountSession(phoneFreeAccount, false), true);
  assert.equal(canStartAccountSession(phoneFreeAccount, true), false);
  assert.equal(canStartAccountSession({ ...phoneFreeAccount, role: 'ADMIN' }, false), false);
});

test('an activated account still needs a proven sign-in method', () => {
  assert.equal(canStartAccountSession({ ...phoneFreeAccount, googleSubject: null }, false), false);
  assert.equal(canStartAccountSession({ ...phoneFreeAccount, appAccountActivatedAt: null }, false), false);
  assert.equal(canStartAccountSession({ ...phoneFreeAccount, status: 'DISABLED' }, false), false);
});

test('invalid SMTP configuration disables email and returns a generic error without reflecting the URL', async (t) => {
  withEnvironment(t, {
    AUTH_EMAIL_SMTP_URL: 'smtps://test:%broken@localhost:465',
    AUTH_EMAIL_FROM: 'test@aarast.test',
  });
  assert.equal(accountEmailEnabled(), false);
  await assert.rejects(
    sendAccountEmailCode('user@aarast.test', '123456', 'login'),
    (error: any) =>
      error.getResponse().code === 'AUTH_EMAIL_UNAVAILABLE' &&
      error.getResponse().message === SIGN_IN_COPY.emailUnavailable &&
      !JSON.stringify(error.getResponse()).includes('broken'),
  );
  process.env.AUTH_EMAIL_SMTP_URL = 'smtps://localhost:465';
  assert.equal(accountEmailEnabled(), true);
});

// Rashad (2026-12-09): the mail login was refused, the code «may still
// arrive» was said, and the person waited for a mail that could never come.
// A refusal before the mail was handed over is said as one, and the email
// way hides until the mail server takes the server's login again.
test('a mail server that refuses before the mail is handed over is no «maybe»', () => {
  for (const code of ['EAUTH', 'ECONNECTION', 'EDNS', 'ETLS', 'EENVELOPE']) {
    assert.equal(emailDeliveryOutcome({ code }), 'REFUSED', code);
  }
  assert.equal(emailDeliveryOutcome({ code: 'ETIMEDOUT' }), 'UNCERTAIN');
  assert.equal(emailDeliveryOutcome({ code: 'ESOCKET' }), 'UNCERTAIN');
  // nodemailer says a refused connection as a socket error at «CONN».
  assert.equal(emailDeliveryOutcome({ code: 'ESOCKET', command: 'CONN' }), 'REFUSED');
  assert.equal(emailDeliveryOutcome({ code: 'ETIMEDOUT', command: 'CONN' }), 'REFUSED');
  assert.equal(emailDeliveryOutcome({ code: 'ETIMEDOUT', command: 'DATA' }), 'UNCERTAIN');
  assert.equal(emailDeliveryOutcome(new Error('late')), 'UNCERTAIN');
});

test('a refused mail says so, and the email way hides until the mail works', async (t) => {
  withEnvironment(t, {
    // A closed port: nothing listens, the connection is refused at once.
    AUTH_EMAIL_SMTP_URL: 'smtp://127.0.0.1:9',
    AUTH_EMAIL_FROM: 'Aarast <no-reply@aarast.test>',
  });
  resetAccountEmailHealth();
  t.after(resetAccountEmailHealth);
  assert.equal(accountEmailEnabled(), true);
  await assert.rejects(
    sendAccountEmailCode('user@aarast.test', '123456', 'login'),
    (error: any) => error.getResponse().code === 'AUTH_EMAIL_UNAVAILABLE',
  );
  assert.equal(accountEmailEnabled(), false, 'the way hides after the refusal');
});

test('email challenges are canonical and separated by operation and authenticated account', (t) => {
  withEnvironment(t, { JWT_SECRET: testJwtSecret });
  assert.equal(normalizeSignInEmail(' User@Example.com '), 'user@example.com');
  const secret = emailCodeSecret();
  const key = (scope: string) => emailCodeKey(secret, 'user@example.com', scope);
  assert.notEqual(key('login'), key('delete'));
  assert.notEqual(key('link:first-user'), key('link:second-user'));
  assert.deepEqual(
    accountEmailChallengeKeys(secret, 'user@example.com', 'first-user'),
    [key('login'), key('delete'), key('link:first-user')],
  );
});

test('the email codes have their own key, derived from JWT_SECRET, never the secret itself', (t) => {
  const jwtSecret = testJwtSecret;
  withEnvironment(t, { JWT_SECRET: jwtSecret });
  const derived = emailCodeSecret();
  assert.equal(derived.length, 32);
  assert.notDeepEqual(derived, Buffer.from(jwtSecret));
  assert.deepEqual(emailCodeSecret(), derived, 'the same secret derives the same key');
  const secretKeyed = emailCodeKey(Buffer.from(jwtSecret), 'user@example.com', 'login');
  assert.notEqual(emailCodeKey(derived, 'user@example.com', 'login'), secretKeyed);
  const key = emailCodeKey(derived, 'user@example.com', 'login');
  assert.notEqual(emailCodeDigest(derived, key, '123456'), emailCodeDigest(Buffer.from(jwtSecret), key, '123456'));
  process.env.JWT_SECRET = 'another-secret-Zx9Qw8Er7Ty6Ui5Op4As3Df';
  assert.notDeepEqual(emailCodeSecret(), derived);
});
