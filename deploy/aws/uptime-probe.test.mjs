import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { test } from 'node:test';

// RA-BE-02, RA-OP-06: what the uptime probe in uptime.yaml reports for each
// answer of /ready. The probe's own code is read from the template and run
// against a fake fetch and a fake CloudWatch, so the alarms are pinned by
// what the deployed code does, not by a copy of it.
function probeCode() {
  const lines = readFileSync(resolve('deploy/aws/uptime.yaml'), 'utf8').split(/\r?\n/);
  const start = lines.findIndex((line) => line.trim() === 'ZipFile: |') + 1;
  const indent = lines[start].match(/^\s*/)[0].length;
  const body = [];
  for (const line of lines.slice(start)) {
    if (line.trim() !== '' && line.match(/^\s*/)[0].length < indent) break;
    body.push(line.slice(indent));
  }
  return body.join('\n');
}

let asked = [];
let logged = [];

async function probe(answers) {
  asked = [];
  logged = [];
  const sent = [];
  const module = { exports: {} };
  const require = (name) => {
    assert.equal(name, '@aws-sdk/client-cloudwatch');
    return {
      CloudWatchClient: class { async send(command) { sent.push(command.input); } },
      PutMetricDataCommand: class { constructor(input) { this.input = input; } },
    };
  };
  const realFetch = globalThis.fetch;
  globalThis.fetch = async (url, init) => {
    asked.push({ url, authorization: init?.headers?.authorization });
    const answer = answers[url];
    if (answer === undefined) throw new TypeError('fetch failed');
    return { json: async () => answer };
  };
  const realLog = console.log;
  console.log = (...parts) => logged.push(parts.join(' '));
  process.env.READY_URL = 'https://named/ready';
  process.env.DIRECT_READY_URL = 'https://direct/ready';
  process.env.READY_TOKEN = 'operator-token';
  try {
    new Function('require', 'exports', 'module', probeCode())(require, module.exports, module);
    await module.exports.handler();
  } finally {
    globalThis.fetch = realFetch;
    console.log = realLog;
  }
  return Object.fromEntries(sent[0].MetricData.map((m) => [m.MetricName, m.Value]));
}

const up = { status: 'up' };
const healthy = {
  checks: {
    database: up, redis: up, media: up, openwa: up,
    otpCapacity: { status: 'up' }, disk: { status: 'up' },
    whatsappDelivery: { status: 'up', breaker: 'closed' },
  },
};

test('a healthy host reads one on every metric', async () => {
  assert.deepEqual(
    await probe({ 'https://named/ready': healthy, 'https://direct/ready': healthy }),
    { Api: 1, WhatsApp: 1, WhatsAppCapacity: 1, Disk: 1, DirectIp: 1, WhatsAppDelivery: 1 },
  );
});

// D160 step 1 (openwa.md 4.9): the messages that do go through, not only
// whether OpenWA answers its readiness: a breaker open or a half-hour with
// no delivered message warns once, and once again when it clears.
test('a degraded or failing WhatsApp channel warns from the answer', async () => {
  for (const status of ['degraded', 'failing']) {
    const warned = { checks: { ...healthy.checks, whatsappDelivery: { status } } };
    const metrics = await probe({ 'https://named/ready': warned, 'https://direct/ready': warned });
    assert.equal(metrics.WhatsAppDelivery, 0, status);
    assert.equal(metrics.Api, 1);
  }
  const off = { checks: { ...healthy.checks, whatsappDelivery: { status: 'disabled' } } };
  assert.equal((await probe({ 'https://named/ready': off })).WhatsAppDelivery, 1);
});

test('the code limit and the disk warn from the answer', async () => {
  const warned = { checks: { ...healthy.checks, otpCapacity: { status: 'near_limit' }, disk: { status: 'low' } } };
  const metrics = await probe({ 'https://named/ready': warned, 'https://direct/ready': warned });
  assert.equal(metrics.WhatsAppCapacity, 0);
  assert.equal(metrics.Disk, 0);
  assert.equal(metrics.Api, 1);
  const exhausted = { checks: { ...healthy.checks, otpCapacity: { status: 'down' } } };
  assert.equal((await probe({ 'https://named/ready': exhausted })).WhatsAppCapacity, 0);
});

test('an unreachable API is the Api alarm alone, not a limit or disk warning', async () => {
  assert.deepEqual(await probe({}), {
    Api: 0, WhatsApp: 0, WhatsAppCapacity: 1, Disk: 1, DirectIp: 0, WhatsAppDelivery: 1,
  });
});

test('a server older than a check, with no field for it, warns of nothing', async () => {
  const older = { checks: { database: up, redis: up, media: up, openwa: up } };
  const metrics = await probe({ 'https://named/ready': older, 'https://direct/ready': older });
  assert.equal(metrics.WhatsAppCapacity, 1);
  assert.equal(metrics.Disk, 1);
  assert.equal(metrics.WhatsAppDelivery, 1);
});

test('the direct address counts only when it answers with the database up', async () => {
  const metrics = await probe({ 'https://named/ready': healthy });
  assert.equal(metrics.DirectIp, 0, 'an expired IP certificate fails the fetch');
});

// RA-BE-149: /ready tells the code quota and the disk only to the operator's
// token, so the probe sends it to both addresses.
// D160 step 1, review fix 4: the host's container logs rotate (10 MB x 3) and
// the backend's counts end with its process, so what lasts is the probe's own
// log in CloudWatch: one line per reading with the five whole minutes before
// it, by kind and outcome, and the minutes since the last delivery. Only
// known names and numbers are copied, so nothing else /ready grows can leak.
test('the probe keeps the WhatsApp counts in its own log, numbers only', async () => {
  const counts = {
    AUTH_CODE: { DELIVERED: 4, UNCERTAIN: 1, REJECTED: 0, NOT_ATTEMPTED: 2, REFUSED: 0 },
    INVITE_LINK: { DELIVERED: 1, UNCERTAIN: 0, REJECTED: 1, NOT_ATTEMPTED: 0, REFUSED: 3 },
    SECURITY_NOTICE: { DELIVERED: 0, UNCERTAIN: 0, REJECTED: 0, NOT_ATTEMPTED: 0, REFUSED: 0 },
  };
  const answer = {
    checks: {
      ...healthy.checks,
      whatsappDelivery: {
        status: 'degraded',
        observed: 'up',
        breaker: 'closed',
        previousFiveMinutes: { ...counts, AUTH_CODE: { ...counts.AUTH_CODE, phone: '+967777123456' } },
        minutesSinceLastDelivered: 7,
        stray: '967777123456',
      },
    },
  };
  await probe({ 'https://named/ready': answer, 'https://direct/ready': answer });
  const lines = logged.map((line) => JSON.parse(line));
  const kept = lines.find((line) => line.whatsappSends);
  assert.ok(kept, 'one line carries the counts');
  assert.deepEqual(kept.whatsappSends, counts);
  assert.equal(kept.whatsappMinutesSinceDelivered, 7);
  assert.equal(kept.whatsappStatus, 'degraded');
  assert.equal(kept.whatsappBreaker, 'closed');
  assert.doesNotMatch(logged.join('\n'), /967/);

  await probe({ 'https://named/ready': healthy, 'https://direct/ready': healthy });
  const older = logged.map((line) => JSON.parse(line)).find((line) => 'whatsappSends' in line);
  assert.equal(older?.whatsappSends, null, 'a server without the counts logs none');
});

test('the probe reads /ready with the operator token', async () => {
  await probe({ 'https://named/ready': healthy, 'https://direct/ready': healthy });
  assert.deepEqual(asked, [
    { url: 'https://named/ready', authorization: 'Bearer operator-token' },
    { url: 'https://direct/ready', authorization: 'Bearer operator-token' },
  ]);
});
