// RA-OP-02 (D162): the old staging bundle on rk-server stays as it is, and its
// check only reads. These tests prove the check never prints a setting value,
// reports a secret, network or folder the old bundle shares with production or
// OpenWA, and calls nothing that writes.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const slash = (path) => path.replace(/\\/g, '/');
const fp = (value) => createHash('sha256').update(value).digest('hex').slice(0, 16);
const shell = spawnSync('sh', ['-c', 'true']).error ? 'bash' : 'sh';

const SECRET = 'jwt-secret-value-that-is-long-0123456789';
const OPENWA_KEY = 'openwa-api-key-value-0123456789abcdef';

function withDir(body) {
  const dir = mkdtempSync(join(tmpdir(), 'aarast-ra-op-02-'));
  try {
    return body(dir);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

test('the production fingerprints name each long setting and never print a value', () => withDir((dir) => {
  const file = join(dir, '.env');
  writeFileSync(file, [
    `JWT_SECRET=${SECRET}`,
    `export OPENWA_API_KEY="${OPENWA_KEY}"`,
    "  QUOTED='single-quoted-value-0123456789'",
    'NODE_ENV=production',
    '# COMMENTED=commented-out-value-0123456789',
    'CRLF_VALUE=crlf-terminated-value-0123456789\r',
  ].join('\n') + '\n');
  const run = spawnSync(shell, [slash(join(here, 'old-bundle-env-fingerprints.sh')), slash(file)], { encoding: 'utf8' });
  assert.equal(run.status, 0, run.stderr);
  assert.deepEqual(run.stdout.trim().split('\n'), [
    `P\tJWT_SECRET\t${fp(SECRET)}`,
    `P\tOPENWA_API_KEY\t${fp(OPENWA_KEY)}`,
    `P\tQUOTED\t${fp('single-quoted-value-0123456789')}`,
    `P\tCRLF_VALUE\t${fp('crlf-terminated-value-0123456789')}`,
  ]);
  for (const value of [SECRET, OPENWA_KEY, 'production', 'commented-out']) {
    assert.ok(!run.stdout.includes(value), `printed ${value}`);
  }
}));

test('the host inventory lists containers, setting fingerprints and mounts, never a value', () => withDir((dir) => {
  mkdirSync(join(dir, 'bin'));
  writeFileSync(join(dir, 'bin', 'docker'), `#!/bin/sh
case "$1" in
  ps) printf 'id-old\\nid-openwa\\n' ;;
  inspect)
    case "$3" in
      '{{.Name}}') echo "/$4" ;;
      *Config.Env*) if [ "$4" = id-old ]; then printf 'JWT_SECRET=${SECRET}\\nPORT=3000\\n'; else printf 'API_KEY=${OPENWA_KEY}\\n'; fi ;;
      *Mounts*) printf '/srv/%s\\n' "$4" ;;
      *) printf '/%s\\tproj-%s\\timage-%s\\trunning\\tnet-a \\tbridge\\t80/tcp=:80,;\\n' "$4" "$4" "$4" ;;
    esac ;;
  *) echo "unexpected docker $*" >&2; exit 9 ;;
esac
`);
  chmodSync(join(dir, 'bin', 'docker'), 0o755);
  const script = slash(join(here, 'old-bundle-host-inventory.sh'));
  // PATH is built from $PWD inside the shell: a Windows path ("C:/...") holds a
  // colon and would split the entry, letting the real docker answer.
  const run = spawnSync(shell, ['-c', `PATH="$PWD/bin:$PATH"; export PATH; [ "$(command -v docker)" = "$PWD/bin/docker" ] || { echo "the fake docker is not first" >&2; exit 8; }; . "${script}"`], { cwd: dir, encoding: 'utf8' });
  assert.equal(run.status, 0, run.stderr);
  assert.deepEqual(run.stdout.trim().split('\n'), [
    'C\t/id-old\tproj-id-old\timage-id-old\trunning\tnet-a \tbridge\t80/tcp=:80,;',
    `E\t/id-old\tJWT_SECRET\t${fp(SECRET)}`,
    'M\t/id-old\t/srv/id-old',
    'C\t/id-openwa\tproj-id-openwa\timage-id-openwa\trunning\tnet-a \tbridge\t80/tcp=:80,;',
    `E\t/id-openwa\tAPI_KEY\t${fp(OPENWA_KEY)}`,
    'M\t/id-openwa\t/srv/id-openwa',
  ]);
  for (const value of [SECRET, OPENWA_KEY]) assert.ok(!run.stdout.includes(value), `printed ${value}`);
}));

const prodRows = [`P\tJWT_SECRET\t${fp(SECRET)}`, `P\tOPENWA_API_KEY\t${fp(OPENWA_KEY)}`];
const row = (...cells) => cells.join('\t');

function check(hostRows) {
  return withDir((dir) => {
    writeFileSync(join(dir, 'prod.txt'), prodRows.join('\n') + '\n');
    writeFileSync(join(dir, 'host.txt'), hostRows.join('\n') + '\n');
    return spawnSync('pwsh', ['-NoProfile', '-File', join(here, 'old-bundle-check.ps1'),
      '-ProductionRows', join(dir, 'prod.txt'), '-HostRows', join(dir, 'host.txt')], { encoding: 'utf8' });
  });
}
const hasPwsh = !spawnSync('pwsh', ['-NoProfile', '-Command', 'exit 0']).error;

test('the check reports every secret, network, folder and socket the old bundle shares', { skip: !hasPwsh && 'no pwsh' }, () => {
  const run = check([
    row('C', '/old-backend', 'staging', 'aarast-staging-backend:4d53267ef', 'running', 'staging_private staging_edge ', 'bridge', '3000/tcp=0.0.0.0:3000,;'),
    row('C', '/old-worker', 'staging', 'aarast-staging-backend:4d53267ef', 'exited', 'staging_private ', 'bridge', ''),
    row('C', '/openwa', 'openwa', 'openwa/wa-automate:pinned', 'running', 'openwa_default staging_private ', 'bridge', ''),
    row('E', '/old-backend', 'JWT_SECRET', fp(SECRET)),
    row('E', '/old-backend', 'OPENWA_TOKEN', fp(OPENWA_KEY)),
    row('E', '/openwa', 'API_KEY', fp(OPENWA_KEY)),
    row('M', '/old-worker', '/var/run/docker.sock'),
    row('M', '/old-backend', '/srv/openwa-data'),
    row('M', '/openwa', '/srv/openwa-data'),
  ]);
  assert.equal(run.status, 3, run.stdout + run.stderr);
  for (const text of ['old-backend', 'JWT_SECRET', 'OPENWA_TOKEN', 'staging_private', 'old-worker', 'docker.sock', '/srv/openwa-data']) {
    assert.ok(run.stdout.includes(text), `missing ${text}`);
  }
  for (const text of [fp(SECRET), fp(OPENWA_KEY)]) assert.ok(!run.stdout.includes(text), 'printed a fingerprint');
});

test('a bundle isolated from OpenWA and holding no production secret passes, its open port only noted', { skip: !hasPwsh && 'no pwsh' }, () => {
  const run = check([
    row('C', '/old-backend', 'staging', 'aarast-staging-backend:4d53267ef', 'running', 'staging_private ', 'bridge', '3000/tcp=0.0.0.0:3000,;'),
    row('C', '/openwa', 'openwa', 'openwa/wa-automate:pinned', 'running', 'openwa_default ', 'bridge', '8080/tcp=127.0.0.1:8080,;'),
    row('E', '/old-backend', 'JWT_SECRET', fp('an-old-staging-only-secret-value')),
    row('E', '/openwa', 'API_KEY', fp(OPENWA_KEY)),
    row('M', '/old-backend', '/srv/staging-data'),
  ]);
  assert.equal(run.status, 0, run.stdout + run.stderr);
  assert.ok(run.stdout.includes('3000/tcp'), 'the open port is not noted');
});

test('without OpenWA containers the check stops instead of concluding', { skip: !hasPwsh && 'no pwsh' }, () => {
  const run = check([row('C', '/old-backend', 'staging', 'aarast-staging-backend:4d53267ef', 'running', 'staging_private ', 'bridge', '')]);
  assert.ok(run.status !== 0 && run.status !== 3, `exit ${run.status}`);
});

test('the check calls only reading commands', () => {
  const ps1 = readFileSync(join(here, 'old-bundle-check.ps1'), 'utf8');
  const calls = [...ps1.matchAll(/&\s*\$aws\s+(\S+)\s+(\S+)/g)].map((m) => `${m[1]} ${m[2]}`);
  assert.deepEqual([...new Set(calls)].sort(), [
    'cloudformation describe-stacks', 'ssm get-command-invocation', 'ssm send-command', 'sts get-caller-identity',
  ]);
  assert.deepEqual([...ps1.matchAll(/\bssh\b[^\n']*'([^'\n]*)'/g)].map((m) => m[1]), ['sudo -n sh -s']);
  assert.doesNotMatch(ps1, /\bscp\b|Remove-Item\s+(?!\$paramFile)/);
  for (const name of ['old-bundle-host-inventory.sh', 'old-bundle-env-fingerprints.sh']) {
    const sh = readFileSync(join(here, name), 'utf8');
    const docker = [...sh.matchAll(/(?:^|[|;&(]\s*|\$\(\s*)docker\s+(\S+)/gm)].map((m) => m[1]);
    assert.ok(docker.every((sub) => sub === 'ps' || sub === 'inspect'), `${name}: docker ${docker}`);
    assert.doesNotMatch(sh, /\brm\b|\bmv\b|\bcp\b|>\s*[^&/]|\bsystemctl\b|\bkill\b/, name);
  }
});
