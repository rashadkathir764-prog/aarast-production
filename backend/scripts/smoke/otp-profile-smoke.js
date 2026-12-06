#!/usr/bin/env node
'use strict';

require('./smoke-isolation-hook');

const { registerVerified } = require('./verified-registration');

/**
 * OTP + Profile Smoke Test
 * Tests: OTP request/verify, wrong and consumed OTP rejection, profile update,
 * and user settings defaults/update.
 */

const http = require('http');

const BASE_URL = process.env.SMOKE_BASE_URL ?? 'http://127.0.0.1:3115';
const timestamp = Date.now();
const suffix = `${timestamp.toString().slice(-5)}${Math.floor(Math.random() * 90 + 10)}`;
// D158: accounts open with a Yemeni mobile (7 and eight digits).
const TEST_PHONE = `+96775${suffix}`;
const TEST_EMAIL = `otp-smoke-${timestamp}@example.test`;
const TEST_PASSWORD = 'SmokeTest123!';
const EXPECTED_PUSH_SUPPORTED =
  process.env.PUSH_NOTIFICATIONS_ENABLED === 'true';

let passed = 0;
let failed = 0;

function check(label, condition) {
  if (condition) {
    console.log(`PASS - ${label}`);
    passed++;
  } else {
    console.log(`FAIL - ${label}`);
    failed++;
  }
}

function request(method, path, body, token) {
  return new Promise((resolve, reject) => {
    const url = new URL(path, BASE_URL);
    const bodyStr = body ? JSON.stringify(body) : undefined;
    const headers = { 'Content-Type': 'application/json' };
    if (token) headers.Authorization = `Bearer ${token}`;

    const req = http.request(
      {
        hostname: url.hostname,
        port: url.port,
        path: `${url.pathname}${url.search}`,
        method,
        headers,
      },
      (res) => {
        let data = '';
        res.on('data', (chunk) => {
          data += chunk;
        });
        res.on('end', () => {
          try {
            resolve({ status: res.statusCode, body: JSON.parse(data) });
          } catch {
            resolve({ status: res.statusCode, body: data });
          }
        });
      },
    );

    req.on('error', reject);
    if (bodyStr) req.write(bodyStr);
    req.end();
  });
}

function hasPasswordHash(value) {
  return JSON.stringify(value).includes('passwordHash');
}

function errorCode(response) {
  return response.body?.code ?? response.body?.message?.code ?? null;
}

async function run() {
  console.log('\nOTP + Profile Smoke Report');
  console.log(`Target: ${BASE_URL}`);
  console.log(`Test phone: ${TEST_PHONE}\n`);

  let token = null;
  let code = null;

  {
    const res = await registerVerified(request, {
      name: 'OTP Smoke User',
      phone: TEST_PHONE,
      password: TEST_PASSWORD,
    });
    check('POST /api/v1/auth/register - HTTP 201', res.status === 201);
    check('register returns token', typeof res.body?.accessToken === 'string');
    check('register does not expose passwordHash', !hasPasswordHash(res.body));
    token = res.body?.accessToken;
  }

  {
    const res = await request('POST', '/api/v1/auth/otp/request', {
      phone: TEST_PHONE,
      purpose: 'VERIFY_PHONE',
    });
    check('POST /api/v1/auth/otp/request - HTTP 200', res.status === 200);
    check('otp request returns expiry', typeof res.body?.expiresAt === 'string');
    check('local smoke receives OTP code', typeof res.body?.code === 'string');
    code = res.body?.code;
  }

  {
    const res = await request('POST', '/api/v1/auth/otp/verify', {
      phone: TEST_PHONE,
      purpose: 'VERIFY_PHONE',
      code: '000000',
    });
    check('wrong OTP is rejected', res.status === 400);
  }

  {
    const res = await request('POST', '/api/v1/auth/otp/verify', {
      phone: TEST_PHONE,
      purpose: 'VERIFY_PHONE',
      code,
    });
    check('POST /api/v1/auth/otp/verify - HTTP 200', res.status === 200);
    check('OTP verify returns verified true', res.body?.verified === true);
    check('OTP verify marks user phone verified', Boolean(res.body?.user?.phoneVerifiedAt));
    check('OTP verify does not expose passwordHash', !hasPasswordHash(res.body));
  }

  {
    const res = await request('POST', '/api/v1/auth/otp/verify', {
      phone: TEST_PHONE,
      purpose: 'VERIFY_PHONE',
      code,
    });
    check('consumed OTP is rejected', res.status === 400);
  }

  {
    const res = await request('GET', '/api/v1/auth/me', null, token);
    check('GET /api/v1/auth/me - HTTP 200', res.status === 200);
    check('GET /api/v1/auth/me includes phoneVerifiedAt', Boolean(res.body?.phoneVerifiedAt));
    check('GET /api/v1/auth/me does not expose passwordHash', !hasPasswordHash(res.body));
  }

  {
    const externalAvatar = await request('PATCH', '/api/v1/users/me', {
      avatarUrl: 'https://example.test/avatar.png',
    }, token);
    check(
      'profile does not accept external avatar URL',
      externalAvatar.status === 400 || externalAvatar.status === 503,
    );

    const res = await request('PATCH', '/api/v1/users/me', {
      name: 'Updated OTP Smoke User',
      email: TEST_EMAIL,
      locale: 'ar',
    }, token);
    check('PATCH /api/v1/users/me - HTTP 200', res.status === 200);
    check('profile name updated', res.body?.name === 'Updated OTP Smoke User');
    check('profile email updated', res.body?.email === TEST_EMAIL);
    check('profile does not expose passwordHash', !hasPasswordHash(res.body));
  }

  {
    const res = await request('GET', '/api/v1/users/me/settings', null, token);
    check('GET /api/v1/users/me/settings - HTTP 200', res.status === 200);
    check('settings default device and unsupported channels false', (
      res.body?.pushEnabled === false &&
      res.body?.smsEnabled === false &&
      res.body?.whatsappEnabled === false &&
      res.body?.emailEnabled === false
    ));
    check('settings expose in-app delivery as supported and enabled', (
      res.body?.channelCapabilities?.inApp?.supported === true &&
      res.body?.channelCapabilities?.inApp?.configurable === false &&
      res.body?.channelCapabilities?.inApp?.enabled === true
    ));
    check('settings expose runtime push support and device state truthfully', (
      res.body?.channelCapabilities?.push?.supported ===
        EXPECTED_PUSH_SUPPORTED &&
      res.body?.channelCapabilities?.push?.configurable === false &&
      res.body?.channelCapabilities?.push?.enabled === false
    ));
    check('settings expose unavailable external channels as unsupported', (
      ['sms', 'whatsapp', 'email'].every((channel) => (
        res.body?.channelCapabilities?.[channel]?.supported === false &&
        res.body?.channelCapabilities?.[channel]?.configurable === false &&
        res.body?.channelCapabilities?.[channel]?.enabled === false
      ))
    ));
  }

  {
    const res = await request(
      'PATCH',
      '/api/v1/users/me/settings',
      { pushEnabled: true },
      token,
    );
    check('device-managed push cannot be enabled from settings', (
      res.status === 400 &&
      errorCode(res) === 'NOTIFICATION_CHANNEL_DEVICE_MANAGED'
    ));
  }

  for (const field of ['smsEnabled', 'whatsappEnabled', 'emailEnabled']) {
    const res = await request(
      'PATCH',
      '/api/v1/users/me/settings',
      { [field]: true },
      token,
    );
    check(`unsupported ${field} cannot be enabled`, (
      res.status === 400 &&
      errorCode(res) === 'NOTIFICATION_CHANNEL_UNSUPPORTED'
    ));
  }

  {
    const res = await request('PATCH', '/api/v1/users/me/settings', {
      pushEnabled: false,
      smsEnabled: false,
      whatsappEnabled: false,
      emailEnabled: false,
      taskRemindersEnabled: false,
      paymentRemindersEnabled: false,
      providerMessagesEnabled: false,
    }, token);
    check('PATCH /api/v1/users/me/settings - HTTP 200', res.status === 200);
    check('legacy unsupported false values remain accepted', (
      res.body?.pushEnabled === false &&
      res.body?.smsEnabled === false &&
      res.body?.whatsappEnabled === false &&
      res.body?.emailEnabled === false
    ));
    check('supported content preferences are updated', (
      res.body?.taskRemindersEnabled === false &&
      res.body?.paymentRemindersEnabled === false &&
      res.body?.providerMessagesEnabled === false
    ));
  }

  console.log(`\nOverall Result: ${failed === 0 ? 'PASS' : 'FAIL'}`);
  console.log(`Checks: ${passed} passed, ${failed} failed`);

  if (failed > 0) process.exit(1);
}

run().catch((err) => {
  console.error('OTP + profile smoke error:', err.message);
  process.exit(1);
});
