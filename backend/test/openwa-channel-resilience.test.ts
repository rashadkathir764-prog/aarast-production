import assert from 'node:assert/strict';
import { test } from 'node:test';
import { sendOpenWaTransientText } from '../src/platform/otp-transport/openwa-transient-text';
import {
  ChannelCircuitBreaker,
  DEFAULT_BREAKER_COOL_DOWN_MS,
  DEFAULT_BREAKER_FAILURES_TO_OPEN,
  loadChannelBreakerConfig,
} from '../src/platform/otp-transport/channel-circuit-breaker';
import {
  WhatsAppDeliveryMonitor,
  type WhatsAppChannelState,
} from '../src/platform/otp-transport/whatsapp-delivery-monitor';
import {
  OPENWA_READINESS_POLL_MS,
  openWaCircuitBreaker,
  openWaDeliveryMonitor,
  resetOpenWaChannelHealth,
  shouldPollOpenWaReadiness,
  startOpenWaReadinessPoll,
} from '../src/platform/otp-transport/openwa-channel-health';
import { whatsappChannelState } from '../src/platform/observability/metrics';

const config = {
  baseUrl: 'http://openwa:3000',
  sessionId: 'aarast-otp',
  apiKey: 'a-secure-openwa-api-key-for-tests-only',
  timeoutMs: 2_000,
};
const input = { phone: '+967777123456', text: 'رمز اعّرست: 654321' };

/** What undici throws when the request never reached a listening socket. */
function fetchFailed(cause: unknown): typeof fetch {
  return (async () => {
    throw Object.assign(new TypeError('fetch failed'), { cause });
  }) as unknown as typeof fetch;
}

function systemError(code: string, syscall = 'connect'): Error {
  return Object.assign(new Error(`${syscall} ${code}`), { code, syscall });
}

function json(status: number, body: unknown): typeof fetch {
  return (async () =>
    new Response(JSON.stringify(body), {
      status,
      headers: { 'content-type': 'application/json' },
    })) as unknown as typeof fetch;
}

async function outcomeOf(fetchImplementation: typeof fetch, breaker?: ChannelCircuitBreaker) {
  try {
    await sendOpenWaTransientText(input, config, fetchImplementation, breaker);
    return 'DELIVERED';
  } catch (error) {
    return (error as Error).name;
  }
}

function breakerAt(clock: { now: number }, probe?: () => Promise<boolean>) {
  return new ChannelCircuitBreaker(
    'openwa',
    { failuresToOpen: 3, coolDownMs: 30_000 },
    () => clock.now,
    probe,
  );
}

// Step 2 (openwa.md 4.5): a connection that never opened sent nothing.
test('a refused, unresolvable or unreachable OpenWA is NOT_ATTEMPTED, not uncertain', async () => {
  const neverOpened = [
    systemError('ECONNREFUSED'),
    systemError('ENOTFOUND', 'getaddrinfo'),
    systemError('EAI_AGAIN', 'getaddrinfo'),
    systemError('EHOSTUNREACH'),
    systemError('ENETUNREACH'),
    Object.assign(new Error('Connect Timeout Error'), { code: 'UND_ERR_CONNECT_TIMEOUT' }),
    // Node tries every address of a name (happy eyeballs) and gathers them.
    Object.assign(new AggregateError([systemError('ECONNREFUSED'), systemError('ECONNREFUSED')]), {
      code: 'ECONNREFUSED',
    }),
  ];
  for (const cause of neverOpened) {
    assert.equal(
      await outcomeOf(fetchFailed(cause)),
      'OpenWaTransientDeliveryNotAttemptedError',
      `cause ${(cause as { code?: string }).code}`,
    );
  }
});

test('OpenWA\'s own NOT_ATTEMPTED and a refused credential are NOT_ATTEMPTED; REJECTED stays rejected', async () => {
  assert.equal(
    await outcomeOf(json(503, { code: 'NOT_ATTEMPTED' })),
    'OpenWaTransientDeliveryNotAttemptedError',
  );
  for (const status of [401, 403]) {
    assert.equal(
      await outcomeOf(json(status, {})),
      'OpenWaTransientDeliveryNotAttemptedError',
      `HTTP ${status}`,
    );
  }
  assert.equal(await outcomeOf(json(503, { code: 'REJECTED' })), 'OpenWaTransientDeliveryRejectedError');
  assert.equal(await outcomeOf(json(400, {})), 'OpenWaTransientDeliveryRejectedError');
});

// The refund of a NOT_ATTEMPTED is whole, so no cause the person asking can
// steer may reach it. 404 is not proven to be our own setup (the fork's
// source is not in this repository), so it stays a rejection of the message.
test('no answer a requester can cause is NOT_ATTEMPTED', async () => {
  const requesterShaped: Array<[string, typeof fetch]> = [
    ['HTTP 404', json(404, {})],
    ['HTTP 400', json(400, {})],
    ['HTTP 409', json(409, {})],
    ['HTTP 422', json(422, {})],
    ['HTTP 429', json(429, {})],
    ['503 REJECTED', json(503, { code: 'REJECTED' })],
    ['bare 500', json(500, {})],
    ['503 DELIVERY_UNCERTAIN', json(503, { code: 'DELIVERY_UNCERTAIN' })],
  ];
  for (const [label, answer] of requesterShaped) {
    assert.notEqual(
      await outcomeOf(answer),
      'OpenWaTransientDeliveryNotAttemptedError',
      label,
    );
  }
  let asked = 0;
  const counting = (async () => {
    asked += 1;
    return new Response('{}', { status: 200 });
  }) as unknown as typeof fetch;
  for (const phone of ['12', 'not-a-number', '+0123456789']) {
    await assert.rejects(
      () => sendOpenWaTransientText({ phone, text: 'x' }, config, counting, breakerAt({ now: 0 })),
      (error: Error) => error.name === 'OpenWaTransientDeliveryRejectedError',
      phone,
    );
  }
  assert.equal(asked, 0, 'a malformed number is refused before OpenWA');
});

// Review fix 3: an unknown or malformed 5xx is no answer from OpenWA (a
// proxy, a crash): it must not pass for channel success and wipe the run.
test('a run of bare 5xx answers neither resets nor hides the channel failures', async () => {
  const breaker = breakerAt({ now: 0 });
  await outcomeOf(fetchFailed(systemError('ECONNREFUSED')), breaker);
  await outcomeOf(fetchFailed(systemError('ECONNREFUSED')), breaker);
  for (let i = 0; i < 5; i += 1) {
    assert.equal(
      await outcomeOf(json(500, {}), breaker),
      'OpenWaTransientDeliveryUncertainError',
      'the person still reads «uncertain»',
    );
  }
  assert.equal(
    await outcomeOf(json(503, { code: 'DELIVERY_UNCERTAIN' }), breaker),
    'OpenWaTransientDeliveryUncertainError',
  );
  assert.equal(breaker.state(), 'closed');
  await outcomeOf(fetchFailed(systemError('ECONNREFUSED')), breaker);
  assert.equal(breaker.state(), 'open', 'the third channel failure still opens it');
});

test('a connection lost after it opened, or a timeout, stays uncertain', async () => {
  for (const cause of [
    systemError('ECONNRESET', 'read'),
    Object.assign(new Error('other side closed'), { code: 'UND_ERR_SOCKET' }),
    systemError('EPIPE', 'write'),
    undefined,
  ]) {
    assert.equal(
      await outcomeOf(fetchFailed(cause)),
      'OpenWaTransientDeliveryUncertainError',
    );
  }
  const aborted = (async () => {
    throw new DOMException('This operation was aborted', 'AbortError');
  }) as unknown as typeof fetch;
  assert.equal(await outcomeOf(aborted), 'OpenWaTransientDeliveryUncertainError');
});

test('the transport tells the breaker what the channel did, and nothing about the recipient', async () => {
  const clock = { now: 0 };
  const breaker = breakerAt(clock);
  await outcomeOf(fetchFailed(systemError('ECONNREFUSED')), breaker);
  // The tunnel accepts and closes when OpenWA behind it is down (ssh -L).
  await outcomeOf(fetchFailed(systemError('ECONNRESET', 'read')), breaker);
  assert.equal(breaker.state(), 'closed');
  // A number without WhatsApp is the recipient's, not the channel's: it
  // must never let anyone open the breaker for everyone.
  await outcomeOf(json(503, { code: 'REJECTED' }), breaker);
  await outcomeOf(fetchFailed(systemError('ECONNREFUSED')), breaker);
  await outcomeOf(fetchFailed(systemError('ECONNREFUSED')), breaker);
  assert.equal(breaker.state(), 'closed', 'the answered REJECTED reset the count');
  // Our own timeout says nothing either way.
  await outcomeOf(
    (async () => {
      throw new DOMException('aborted', 'AbortError');
    }) as unknown as typeof fetch,
    breaker,
  );
  assert.equal(breaker.state(), 'closed');
  await outcomeOf(json(503, { code: 'NOT_ATTEMPTED' }), breaker);
  assert.equal(breaker.state(), 'open');
});

test('the breaker opens after N consecutive channel failures and refuses without probing', async () => {
  const clock = { now: 1_000 };
  let probes = 0;
  const breaker = breakerAt(clock, async () => {
    probes += 1;
    return true;
  });
  breaker.recordFailure();
  breaker.recordFailure();
  breaker.recordSuccess();
  breaker.recordFailure();
  breaker.recordFailure();
  assert.equal(breaker.state(), 'closed');
  assert.equal((await breaker.admit()).admitted, true);
  breaker.recordFailure();
  assert.equal(breaker.state(), 'open');

  clock.now += 10_000;
  const refused = await breaker.admit();
  assert.equal(refused.admitted, false);
  assert.equal(refused.admitted === false && refused.retryAfterMs, 20_000);
  assert.equal(probes, 0, 'an open breaker asks nothing of the channel');
});

test('after the cool-down one probe goes through; its success closes the breaker', async () => {
  const clock = { now: 0 };
  let probes = 0;
  const breaker = breakerAt(clock, async () => {
    probes += 1;
    return true;
  });
  for (let i = 0; i < 3; i += 1) breaker.recordFailure();
  clock.now += 30_000;

  const [first, second] = await Promise.all([breaker.admit(), breaker.admit()]);
  assert.equal(first.admitted, true);
  assert.equal(second.admitted, false, 'half-open lets a single trial through');
  assert.equal(probes, 1);
  assert.equal(breaker.state(), 'half_open');

  breaker.recordSuccess();
  assert.equal(breaker.state(), 'closed');
  assert.equal((await breaker.admit()).admitted, true);
});

test('a failed readiness probe reopens the breaker before any message is tried', async () => {
  const clock = { now: 0 };
  const breaker = breakerAt(clock, async () => false);
  for (let i = 0; i < 3; i += 1) breaker.recordFailure();
  clock.now += 30_000;
  const admission = await breaker.admit();
  assert.equal(admission.admitted, false);
  assert.equal(breaker.state(), 'open');
  clock.now += 29_999;
  assert.equal((await breaker.admit()).admitted, false, 'a new cool-down began');
});

test('a trial that ends before any message (a quota refusal) frees the slot', async () => {
  const clock = { now: 0 };
  const breaker = breakerAt(clock, async () => true);
  for (let i = 0; i < 3; i += 1) breaker.recordFailure();
  clock.now += 30_000;
  const trial = await breaker.admit();
  assert.equal(trial.admitted, true);
  assert.equal((await breaker.admit()).admitted, false);
  if (trial.admitted) trial.release();
  const next = await breaker.admit();
  assert.equal(next.admitted, true);
  breaker.recordFailure();
  assert.equal(breaker.state(), 'open', 'a failed trial reopens it');
});

test('the breaker reads N and the cool-down from configuration, with bounded defaults', () => {
  assert.deepEqual(loadChannelBreakerConfig({}), {
    failuresToOpen: DEFAULT_BREAKER_FAILURES_TO_OPEN,
    coolDownMs: DEFAULT_BREAKER_COOL_DOWN_MS,
  });
  assert.deepEqual(
    loadChannelBreakerConfig({
      OPENWA_BREAKER_FAILURES_TO_OPEN: '5',
      OPENWA_BREAKER_COOL_DOWN_MS: '60000',
    }),
    { failuresToOpen: 5, coolDownMs: 60_000 },
  );
  for (const bad of [
    { OPENWA_BREAKER_FAILURES_TO_OPEN: '0' },
    { OPENWA_BREAKER_FAILURES_TO_OPEN: 'many' },
    { OPENWA_BREAKER_COOL_DOWN_MS: '100' },
    { OPENWA_BREAKER_COOL_DOWN_MS: '9999999' },
  ]) {
    assert.throws(() => loadChannelBreakerConfig(bad), /OPENWA_BREAKER_/);
  }
});

// Step 1 (openwa.md 4.9): counts by kind and outcome, no person in them.
test('the monitor counts the last hour by kind and outcome and keeps no recipient', () => {
  const clock = { now: Date.UTC(2026, 11, 5, 10) };
  const monitor = new WhatsAppDeliveryMonitor(() => 'closed', () => clock.now, () => undefined);
  monitor.record('AUTH_CODE', 'DELIVERED');
  monitor.record('AUTH_CODE', 'UNCERTAIN');
  monitor.record('INVITE_LINK', 'DELIVERED');
  clock.now += 5 * 60_000;
  const snapshot = monitor.snapshot();
  assert.equal(snapshot.lastHour.AUTH_CODE.DELIVERED, 1);
  assert.equal(snapshot.lastHour.AUTH_CODE.UNCERTAIN, 1);
  assert.equal(snapshot.lastHour.INVITE_LINK.DELIVERED, 1);
  assert.equal(snapshot.lastHour.SECURITY_NOTICE.DELIVERED, 0);
  assert.equal(snapshot.minutesSinceLastDelivered, 5);
  assert.equal(snapshot.status, 'up');
  assert.doesNotMatch(JSON.stringify(snapshot), /967|\+|654321/);

  clock.now += 61 * 60_000;
  assert.equal(monitor.snapshot().lastHour.AUTH_CODE.DELIVERED, 0, 'an hour later it has aged out');
});

test('alerts fire once per state transition, never per message', () => {
  const clock = { now: Date.UTC(2026, 11, 5, 10) };
  let breakerState: 'closed' | 'open' | 'half_open' = 'closed';
  const alerts: Array<[WhatsAppChannelState, WhatsAppChannelState]> = [];
  const monitor = new WhatsAppDeliveryMonitor(
    () => breakerState,
    () => clock.now,
    (from, to) => alerts.push([from, to]),
  );
  breakerState = 'open';
  for (let i = 0; i < 50; i += 1) monitor.record('AUTH_CODE', 'REFUSED');
  assert.deepEqual(alerts, [['up', 'failing']]);

  // It closes and opens again inside the window: no second pair of mails.
  clock.now += 60_000;
  breakerState = 'closed';
  monitor.record('AUTH_CODE', 'DELIVERED');
  breakerState = 'open';
  monitor.record('AUTH_CODE', 'REFUSED');
  assert.equal(alerts.length, 1);

  // Closed for good: the recovery is told once the window has passed.
  breakerState = 'closed';
  clock.now += 10 * 60_000;
  monitor.record('AUTH_CODE', 'DELIVERED');
  monitor.snapshot();
  assert.deepEqual(alerts, [['up', 'failing'], ['failing', 'up']]);
});

test('a channel that only answers «uncertain» or fails is degraded, from the counts', () => {
  const clock = { now: Date.UTC(2026, 11, 5, 10) };
  const alerts: Array<[WhatsAppChannelState, WhatsAppChannelState]> = [];
  const monitor = new WhatsAppDeliveryMonitor(
    () => 'closed',
    () => clock.now,
    (from, to) => alerts.push([from, to]),
  );
  for (let i = 0; i < 9; i += 1) monitor.record('AUTH_CODE', 'UNCERTAIN');
  assert.equal(monitor.snapshot().status, 'up', 'too few to say anything');
  monitor.record('AUTH_CODE', 'UNCERTAIN');
  assert.equal(monitor.snapshot().status, 'degraded', 'ten attempts, none delivered');
  assert.deepEqual(alerts, [['up', 'degraded']]);
});

// Review fix 5 (openwa.md 4.9): «no delivery for 30 minutes while there were
// requests», apart from the ten-attempt share: a hung channel on a quiet
// night (every send times out, so each is UNCERTAIN) never reaches ten.
test('a hung channel with few requests and nothing delivered for 30 minutes is degraded', () => {
  const start = Date.UTC(2026, 11, 5, 2);
  const clock = { now: start };
  const alerts: Array<[WhatsAppChannelState, WhatsAppChannelState]> = [];
  const monitor = new WhatsAppDeliveryMonitor(
    () => 'closed',
    () => clock.now,
    (from, to) => alerts.push([from, to]),
    'test-hung',
  );
  monitor.record('AUTH_CODE', 'DELIVERED');
  for (const minute of [1, 10, 20]) {
    clock.now = start + minute * 60_000;
    monitor.record('AUTH_CODE', 'UNCERTAIN');
  }
  clock.now = start + 29 * 60_000;
  assert.equal(monitor.snapshot().status, 'up', 'the last delivery is 29 minutes old');
  clock.now = start + 30 * 60_000;
  const snapshot = monitor.snapshot();
  assert.equal(snapshot.status, 'degraded');
  assert.equal(snapshot.minutesSinceLastDelivered, 30);
  assert.deepEqual(alerts, [['up', 'degraded']]);

  // A server that never delivered since it started counts from its start.
  const fresh = new WhatsAppDeliveryMonitor(() => 'closed', () => clock.now, () => undefined, 'test-hung-fresh');
  clock.now += 5 * 60_000;
  fresh.record('INVITE_LINK', 'UNCERTAIN');
  clock.now += 24 * 60_000;
  assert.equal(fresh.snapshot().status, 'up');
  clock.now += 60_000;
  assert.equal(fresh.snapshot().status, 'degraded');

  // No request at all is no evidence: a quiet hour stays up.
  const quiet = new WhatsAppDeliveryMonitor(() => 'closed', () => clock.now, () => undefined, 'test-quiet');
  clock.now += 90 * 60_000;
  assert.equal(quiet.snapshot().status, 'up');
});

// Review fix 2 (openwa.md 4.9): what /ready and the gauge say is the
// announced state, so the alarm reading it changes at most once in ten
// minutes: one mail in, one mail out.
test('/ready and the gauge report the announced state, not every flap', async () => {
  const clock = { now: Date.UTC(2026, 11, 5, 10) };
  let breakerState: 'closed' | 'open' | 'half_open' = 'closed';
  const monitor = new WhatsAppDeliveryMonitor(
    () => breakerState,
    () => clock.now,
    () => undefined,
    'test-debounce',
  );
  const gauge = async () =>
    (await whatsappChannelState.get()).values.find(
      (value) => value.labels.channel === 'test-debounce',
    )?.value;

  breakerState = 'open';
  assert.equal(monitor.snapshot().status, 'failing');
  assert.equal(await gauge(), 2);

  clock.now += 60_000;
  breakerState = 'closed';
  const flapped = monitor.snapshot();
  assert.equal(flapped.status, 'failing', 'still the announced state');
  assert.equal(flapped.observed, 'up', 'what it sees now is shown beside it');
  assert.equal(await gauge(), 2);

  clock.now += 9 * 60_000;
  assert.equal(monitor.snapshot().status, 'up');
  assert.equal(await gauge(), 0);
});

// Review fix 4: counts that last. The uptime probe reads /ready every five
// minutes and keeps what it read in its own log; each reading carries the
// five whole minutes before it, so the readings add up without overlap.
test('the snapshot carries the five whole minutes before it, by kind and outcome', () => {
  const start = Date.UTC(2026, 11, 5, 10);
  const clock = { now: start + 30_000 };
  const monitor = new WhatsAppDeliveryMonitor(() => 'closed', () => clock.now, () => undefined, 'test-five');
  monitor.record('AUTH_CODE', 'DELIVERED');
  clock.now = start + 4 * 60_000 + 59_000;
  monitor.record('INVITE_LINK', 'NOT_ATTEMPTED');
  clock.now = start + 5 * 60_000 + 10_000;
  monitor.record('AUTH_CODE', 'UNCERTAIN');

  const reading = monitor.snapshot();
  assert.equal(reading.previousFiveMinutes.AUTH_CODE.DELIVERED, 1);
  assert.equal(reading.previousFiveMinutes.INVITE_LINK.NOT_ATTEMPTED, 1);
  assert.equal(reading.previousFiveMinutes.AUTH_CODE.UNCERTAIN, 0, 'the running minute waits for the next reading');
  clock.now = start + 10 * 60_000 + 10_000;
  const next = monitor.snapshot();
  assert.equal(next.previousFiveMinutes.AUTH_CODE.UNCERTAIN, 1);
  assert.equal(next.previousFiveMinutes.AUTH_CODE.DELIVERED, 0, 'no minute is read twice');
});

// Review fix 1 (openwa.md 4.5): OpenWA's readiness, asked every 30 s by
// the server itself, opens the breaker with no request and closes it again
// once the cool-down passed and OpenWA is ready.
test('readiness opens the breaker without any request and closes it after the cool-down', () => {
  const clock = { now: 0 };
  const breaker = breakerAt(clock);
  breaker.recordReadiness(false);
  assert.equal(breaker.state(), 'open');
  clock.now += 10_000;
  breaker.recordReadiness(true);
  assert.equal(breaker.state(), 'open', 'inside the cool-down nothing changes');
  breaker.recordReadiness(false);
  clock.now += 29_999;
  breaker.recordReadiness(true);
  assert.equal(breaker.state(), 'open', 'a not-ready reading starts the cool-down again');
  clock.now += 1;
  breaker.recordReadiness(true);
  assert.equal(breaker.state(), 'closed');

  // Closed, a ready reading neither resets nor adds to the failure run.
  breaker.recordFailure();
  breaker.recordFailure();
  breaker.recordReadiness(true);
  breaker.recordFailure();
  assert.equal(breaker.state(), 'open');
});

test('the readiness poll runs every 30 seconds with no traffic and announces the change', async (t) => {
  t.mock.timers.enable({ apis: ['setInterval', 'Date'], now: Date.UTC(2026, 11, 5, 10) });
  resetOpenWaChannelHealth();
  let ready = false;
  let probes = 0;
  const stop = startOpenWaReadinessPoll(OPENWA_READINESS_POLL_MS, async () => {
    probes += 1;
    return ready;
  });
  const settle = () => new Promise((resolve) => setImmediate(resolve));
  try {
    assert.equal(OPENWA_READINESS_POLL_MS, 30_000);
    assert.equal(openWaCircuitBreaker().state(), 'closed');
    t.mock.timers.tick(30_000);
    await settle();
    assert.equal(probes, 1);
    assert.equal(openWaCircuitBreaker().state(), 'open');
    assert.equal(openWaDeliveryMonitor().snapshot().status, 'failing');

    ready = true;
    t.mock.timers.tick(30_000);
    await settle();
    assert.equal(probes, 2);
    assert.equal(openWaCircuitBreaker().state(), 'closed', 'recovered with no message sent');
  } finally {
    stop();
    t.mock.timers.reset();
    resetOpenWaChannelHealth();
  }
});

test('the readiness poll runs only for OpenWA and never under tests', () => {
  assert.equal(shouldPollOpenWaReadiness({ AUTH_OTP_MODE: 'openwa', NODE_ENV: 'production' }), true);
  assert.equal(shouldPollOpenWaReadiness({ AUTH_OTP_MODE: 'openwa', NODE_ENV: 'staging' }), true);
  assert.equal(shouldPollOpenWaReadiness({ AUTH_OTP_MODE: 'openwa', NODE_ENV: 'test' }), false);
  assert.equal(shouldPollOpenWaReadiness({ AUTH_OTP_MODE: 'whatsapp', NODE_ENV: 'production' }), false);
  assert.equal(shouldPollOpenWaReadiness({ NODE_ENV: 'production' }), false);
});
