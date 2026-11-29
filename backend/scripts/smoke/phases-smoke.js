#!/usr/bin/env node
'use strict';

// The phase suites (`smoke:phase*`): the security and concurrency proofs of
// Phases 0 to 3 against one managed database and server, in order. No gate
// ran them, and 14 of the 19 had rotted unseen (2026-11-29); `smoke:phases`
// runs them all in the full gate and in CI. Each runs to its end, so one
// failure does not hide the others, and the run fails if any did.

const path = require('path');
const { spawnSync } = require('child_process');
const { assertManagedSmokeEnvironment } = require('./smoke-utils');

assertManagedSmokeEnvironment(process.env);

const phaseScripts = [
  ['smoke:phase0-fixtures', 'phase0-fixtures-smoke.js'],
  ['smoke:phase1-identity', 'phase1-identity-smoke.ts'],
  ['smoke:phase2-admin-mutation-authorization', 'phase2-admin-mutation-authorization-smoke.ts'],
  ['smoke:phase2-auth-retention', 'phase2-auth-retention-smoke.ts'],
  ['smoke:phase2-auth-lifecycle-concurrency', 'phase2-auth-lifecycle-concurrency-smoke.ts'],
  ['smoke:phase2-idempotency-reconciliation', 'phase2-idempotency-reconciliation-smoke.ts'],
  ['smoke:phase2-marketplace-write-concurrency', 'phase2-marketplace-write-concurrency-smoke.ts'],
  ['smoke:phase2-media-verification-lifecycle', 'phase2-media-verification-lifecycle-smoke.ts'],
  ['smoke:phase2-money-authorization-concurrency', 'phase2-money-authorization-concurrency-smoke.ts'],
  ['smoke:phase2-notification-authorization-concurrency', 'phase2-notification-authorization-concurrency-smoke.ts'],
  ['smoke:phase2-notification-preferences', 'phase2-notification-preferences-smoke.ts'],
  ['smoke:phase2-plan-permission-concurrency', 'phase2-plan-permission-concurrency-smoke.ts'],
  ['smoke:phase2-provider-dashboard-concurrency', 'phase2-provider-dashboard-concurrency-smoke.ts'],
  ['smoke:phase2-provider-rating-concurrency', 'phase2-provider-rating-concurrency-smoke.ts'],
  ['smoke:phase2-quote-concurrency', 'phase2-quote-concurrency-smoke.ts'],
  ['smoke:phase2-conversation-revocation', 'phase2-conversation-revocation-smoke.ts'],
  ['smoke:phase2-sharing-permission-concurrency', 'phase2-sharing-permission-concurrency-smoke.ts'],
  ['smoke:phase2-task-guest-permission-concurrency', 'phase2-task-guest-permission-concurrency-smoke.ts'],
  ['smoke:phase3-context-transition', 'phase3-context-transition-smoke.ts'],
];

const results = [];
const smokeBaseUrl = process.env.SMOKE_BASE_URL ?? 'http://127.0.0.1:3115';

console.log('\nAarast Backend Smoke: Phases');
console.log(`Target: ${smokeBaseUrl}\n`);

for (const [index, [script, fileName]] of phaseScripts.entries()) {
  console.log(`===== ${script} =====`);
  const result = spawnSync(process.execPath, [
    '-r',
    path.join(__dirname, 'smoke-isolation-hook.js'),
    '-r',
    path.join(__dirname, 'smoke-client-ip-hook.js'),
    ...(fileName.endsWith('.ts') ? ['-r', require.resolve('ts-node/register')] : []),
    path.join(__dirname, fileName),
  ], {
    env: {
      ...process.env,
      SMOKE_BASE_URL: smokeBaseUrl,
      SMOKE_CLIENT_IP: `198.18.2.${index + 1}`,
    },
    stdio: 'inherit',
  });

  const passed = result.status === 0;
  results.push({ script, passed, status: result.status ?? 1 });
  console.log(`RESULT ${script} ${passed ? 'PASS' : 'FAIL'} (${result.status ?? 1})\n`);
}

console.log('Smoke: Phases Summary');
for (const result of results) {
  console.log(`${result.passed ? 'PASS' : 'FAIL'} - ${result.script}`);
}

const failed = results.filter((result) => !result.passed);
console.log(`Overall Result: ${failed.length === 0 ? 'PASS' : 'FAIL'} (${results.length - failed.length}/${phaseScripts.length})`);

if (failed.length > 0 || results.length !== phaseScripts.length) {
  process.exit(1);
}
