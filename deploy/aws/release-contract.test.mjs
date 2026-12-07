import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { chmodSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { test } from 'node:test';

// RA-OP-25: a release is the image CI built and scanned, loaded on the host
// and checked against the content digest CI recorded; the host builds nothing.
// None of this needs Docker: the shell is syntax-checked, the loader runs
// against a fake `docker`, and the rest are checks on what the files say.
const root = resolve(import.meta.dirname, '../..');
const read = (path) => readFileSync(join(root, path), 'utf8');
const sha = 'a'.repeat(40);
const names = ['aarast-backend', 'aarast-admin-web', 'aarast-public-site', 'aarast-openwa-link'];
const idOf = (name) => `sha256:${Buffer.from(name).toString('hex').padEnd(64, '0').slice(0, 64)}`;
// The host has python3. A Windows checkout's python3 can be the Store's
// placeholder, so there the fake bin answers python3 with the real python.
const pythonShim = (bin) => {
  if (process.platform !== 'win32') return;
  // Windows python ends its lines with CRLF; the host's python3 does not.
  writeFileSync(join(bin, 'python3'), '#!/bin/bash\npython "$@" | tr -d \'\\r\'\nexit "${PIPESTATUS[0]}"\n');
  chmodSync(join(bin, 'python3'), 0o755);
};

test('every host script is valid bash', () => {
  for (const script of ['deploy', 'rollback', 'restore', 'restore-drill', 'release-lib', 'prepare-env']) {
    const run = spawnSync('bash', ['-n', join(root, `deploy/aws/host/${script}.sh`)], { encoding: 'utf8' });
    assert.equal(run.status, 0, `${script}.sh: ${run.stderr}`);
  }
});

test('deploy.sh builds nothing on the host: it loads what CI built', () => {
  const deploy = read('deploy/aws/host/deploy.sh');
  assert.doesNotMatch(deploy, /docker build /, 'the live host must not build images (RA-OP-25)');
  assert.match(deploy, /release_load_images /);
  assert.match(deploy, /aws s3 cp --recursive "s3:\/\/\$ops_bucket\/releases\/\$release\/images"/);
  // The images are loaded and verified before anything is started or backed up.
  assert.ok(deploy.indexOf('release_load_images') < deploy.indexOf('dc up -d'));
  assert.ok(deploy.indexOf('release_load_images') < deploy.indexOf('release_backup_before'));
});

/** Runs release_load_images with a fake docker that knows [ids] (tag to image id). */
function load({ ids, manifest, files = names.map((n) => `${n}.tar`) }) {
  const dir = mkdtempSync(join(tmpdir(), 'aarast-load-'));
  try {
    mkdirSync(join(dir, 'bin'));
    pythonShim(join(dir, 'bin'));
    mkdirSync(join(dir, 'images'));
    writeFileSync(join(dir, 'images', 'release-images.json'), JSON.stringify(manifest));
    for (const file of files) writeFileSync(join(dir, 'images', file), 'tar');
    writeFileSync(join(dir, 'ids.json'), JSON.stringify(ids));
    writeFileSync(join(dir, 'bin', 'docker'), `#!/bin/bash
echo "docker $*" >>"${dir}/calls"
case "$1 $2" in
  "load -i") exit 0 ;;
  "image inspect")
    ref=\${@: -1}
    python3 -c 'import json,sys; ids=json.load(open(sys.argv[1])); print(ids[sys.argv[2]])' "${dir}/ids.json" "$ref" ;;
  "image rm") exit 0 ;;
esac
`);
    chmodSync(join(dir, 'bin', 'docker'), 0o755);
    const run = spawnSync('bash', ['-c', `. "${join(root, 'deploy/aws/host/release-lib.sh')}"; release_load_images "${join(dir, 'images')}" ${sha}`], {
      encoding: 'utf8', env: { ...process.env, PATH: `${join(dir, 'bin')}:${process.env.PATH}` },
    });
    let calls = '';
    try { calls = readFileSync(join(dir, 'calls'), 'utf8'); } catch { /* none */ }
    return { status: run.status, output: run.stdout + run.stderr, calls };
  } finally { rmSync(dir, { recursive: true, force: true }); }
}
const manifest = (change = {}) => ({
  release: sha,
  images: names.map((name) => ({ name, file: `${name}.tar`, id: idOf(name) })),
  ...change,
});
const good = () => Object.fromEntries(names.map((name) => [`${name}:${sha}`, idOf(name)]));

test('RA-OP-25: the images load when each is the one CI recorded', () => {
  const run = load({ ids: good(), manifest: manifest() });
  assert.equal(run.status, 0, run.output);
  for (const name of names) assert.match(run.calls, new RegExp(`docker load -i .*${name}\\.tar`));
});

test('RA-OP-25: an image that is not the one CI recorded is removed and the release stops', () => {
  const ids = { ...good(), [`aarast-backend:${sha}`]: `sha256:${'f'.repeat(64)}` };
  const run = load({ ids, manifest: manifest() });
  assert.notEqual(run.status, 0);
  assert.match(run.output, /aarast-backend.*is not the image CI built/);
  assert.match(run.calls, new RegExp(`docker image rm aarast-backend:${sha}`));
});

test('RA-OP-25: a manifest of another release, a missing image or a missing file stops it', () => {
  const stops = (run, reason) => {
    assert.notEqual(run.status, 0);
    assert.match(run.output, reason);
  };
  stops(load({ ids: good(), manifest: manifest({ release: 'b'.repeat(40) }) }), /manifest is for release b+, not a+/);
  const short = manifest();
  short.images.pop();
  stops(load({ ids: good(), manifest: short }), /aarast-openwa-link is missing from the manifest/);
  stops(load({ ids: good(), manifest: manifest(), files: ['aarast-backend.tar'] }), /file of aarast-admin-web is missing/);
  const pathy = manifest();
  pathy.images[0].file = '../../etc/passwd';
  stops(load({ ids: good(), manifest: pathy }), /file of aarast-backend is not a file name/);
  const undigested = manifest();
  undigested.images[1].id = 'latest';
  stops(load({ ids: good(), manifest: undigested }), /aarast-admin-web has no content digest/);
});

test('the release workflow builds the four images once, gates and records their digests', () => {
  const workflow = read('.github/workflows/release-images.yml');
  assert.match(workflow, /^on:\s*\n\s+workflow_dispatch:/m, 'run by the owner, never on a push (a red main is a fix)');
  assert.match(workflow, /github\.ref == 'refs\/heads\/main'/);
  assert.match(workflow, /--workflow ci\.yml --commit "\$GITHUB_SHA" --status success/, 'only a commit CI passed');
  for (const name of names) assert.match(workflow, new RegExp(`docker build[^\\n]*${name}:\\$\\{GITHUB_SHA\\}`));
  assert.match(workflow, /VITE_API_BASE_URL="\$AARAST_AWS_API_BASE_URL"/);
  assert.match(workflow, /AARAST_AWS_API_BASE_URL: \$\{\{ vars\.AARAST_AWS_API_BASE_URL \}\}/);
  assert.doesNotMatch(workflow, /run:[^\n]*\$\{\{ vars\./, 'repository variables reach the shell as environment, not as text');
  assert.match(workflow, /case "\$AARAST_AWS_API_BASE_URL" in https:\/\/\*\)/, 'no admin image with an empty API address');
  assert.match(workflow, /--severity HIGH,CRITICAL/);
  assert.match(workflow, /render-contact\.mjs check/, 'the contact placeholders fail the release (RA-OP-21)');
  assert.match(workflow, /docker save/);
  assert.match(workflow, /\.Id/);
  assert.match(workflow, /name: release-images-\$\{\{ github\.sha \}\}/);
  assert.match(workflow, /--build-arg AARAST_SUPPORT_EMAIL="\$AARAST_SUPPORT_EMAIL"/);
  assert.match(workflow, /AARAST_SUPPORT_EMAIL: \$\{\{ vars\.AARAST_SUPPORT_EMAIL \}\}/);
  assert.doesNotMatch(workflow, /secrets\./, 'no secret reaches the image builds');
  assert.doesNotMatch(workflow, /uses: [^@\n]+@(?![0-9a-f]{40}\b)/, 'actions are pinned by commit');
});

test('release.ps1 ships the CI run it is given and never the source to build from', () => {
  const release = read('deploy/aws/release.ps1');
  assert.match(release, /\[Parameter\(Mandatory\)\]\[string\]\$Run/);
  assert.match(release, /gh run view \$Run/);
  // gh is told its repository, so the script works from any folder.
  assert.match(release, /\$env:GH_REPO = \$Matches\.name/);
  assert.ok(
    release.indexOf('$env:GH_REPO') < release.indexOf('gh run view $Run'),
    'the repository is set before gh is asked about the run',
  );
  assert.match(release, /Release images/);
  assert.match(release, /gh run download \$Run/);
  assert.doesNotMatch(release, /archive[^\n]*\bbackend\b/, 'the host receives deploy/ only');
  assert.match(release, /archive[^\n]* deploy\s*$/m);
  assert.match(release, /releases\/\$sha\/images/);
  assert.doesNotMatch(release, /building on the host/);
  const live = read('deploy/aws/go-live.ps1');
  assert.match(live, /\[string\]\$Run/);
  assert.match(live, /release\.ps1'\) -Run \$Run/);
});

/**
 * Runs release_push_env against a fake `aws` that prints [key] (or fails
 * when it is null) and a fake `chown`, on a temporary env file and
 * Firebase folder; [env] adds to the shell's environment.
 */
function pushEnv({ key, envFile = 'AWS_REGION=eu-central-1\n', env = {} }) {
  const dir = mkdtempSync(join(tmpdir(), 'aarast-push-'));
  try {
    mkdirSync(join(dir, 'bin'));
    pythonShim(join(dir, 'bin'));
    writeFileSync(join(dir, '.env'), envFile);
    if (key !== null) writeFileSync(join(dir, 'key.json'), JSON.stringify(key));
    writeFileSync(join(dir, 'bin', 'aws'), key === null
      ? '#!/bin/bash\necho "ParameterNotFound" >&2\nexit 254\n'
      : `#!/bin/bash\ncat "${join(dir, 'key.json').replace(/\\/g, '/')}"\n`);
    writeFileSync(join(dir, 'bin', 'chown'), '#!/bin/bash\nexit 0\n');
    chmodSync(join(dir, 'bin', 'aws'), 0o755);
    chmodSync(join(dir, 'bin', 'chown'), 0o755);
    const lib = join(root, 'deploy/aws/host/release-lib.sh');
    const run = spawnSync('bash', ['-c', `set -euo pipefail
. "${lib}"
env_file="${join(dir, '.env').replace(/\\/g, '/')}"
firebase_dir="${join(dir, 'firebase').replace(/\\/g, '/')}"
release_push_env
echo "PUSH=$PUSH_NOTIFICATIONS_ENABLED PROJECT=\${FIREBASE_PROJECT_ID:-}"`], {
      encoding: 'utf8',
      env: { ...process.env, ...env, PATH: `${join(dir, 'bin')}${process.platform === 'win32' ? ';' : ':'}${process.env.PATH}` },
    });
    return { status: run.status, output: run.stdout + run.stderr };
  } finally { rmSync(dir, { recursive: true, force: true }); }
}

test('a release with no FCM key in SSM stops instead of starting with push silently off', () => {
  const run = pushEnv({ key: null });
  assert.notEqual(run.status, 0, run.output);
  assert.match(run.output, /FAIL: no FCM key could be read from SSM \/aarast\/firebase-service-account/);
  assert.match(run.output, /AARAST_ALLOW_PUSH_DISABLED=1/);
  assert.doesNotMatch(run.output, /PUSH=/, 'nothing after the refusal runs');
});

test('starting without push takes an explicit opt-out, from the environment or the host env file', () => {
  for (const run of [
    pushEnv({ key: null, env: { AARAST_ALLOW_PUSH_DISABLED: '1' } }),
    pushEnv({ key: null, envFile: 'AWS_REGION=eu-central-1\nAARAST_ALLOW_PUSH_DISABLED=1\n' }),
  ]) {
    assert.equal(run.status, 0, run.output);
    assert.match(run.output, /push notifications disabled on purpose/);
    assert.match(run.output, /PUSH=false/);
  }
  // Anything but 1 is no opt-out.
  assert.notEqual(pushEnv({ key: null, env: { AARAST_ALLOW_PUSH_DISABLED: 'yes' } }).status, 0);
});

test('a key in SSM turns push on for its project, and a key of another project than the expected one stops', () => {
  const key = { type: 'service_account', project_id: 'aarast-prod' };
  const on = pushEnv({ key });
  assert.equal(on.status, 0, on.output);
  assert.match(on.output, /PUSH=true PROJECT=aarast-prod/);
  const pinned = pushEnv({ key, envFile: 'AWS_REGION=eu-central-1\nFIREBASE_EXPECTED_PROJECT_ID=aarast-prod\n' });
  assert.equal(pinned.status, 0, pinned.output);
  const other = pushEnv({ key: { ...key, project_id: 'aarast-staging-qa' }, envFile: 'AWS_REGION=eu-central-1\nFIREBASE_EXPECTED_PROJECT_ID=aarast-prod\n' });
  assert.notEqual(other.status, 0, other.output);
  assert.match(other.output, /FCM key in SSM is for Firebase project aarast-staging-qa, not aarast-prod/);
  // The secret itself is never printed.
  assert.doesNotMatch(on.output + other.output, /service_account/);
});

/**
 * Runs release_sign_in_env against a fake `aws` that answers each
 * /aarast/sign-in/<name> from [params] (ParameterNotFound for the others,
 * or AccessDenied for all when [denied]); prints what it exported.
 */
function signInEnv({ params = {}, denied = false }) {
  const dir = mkdtempSync(join(tmpdir(), 'aarast-sign-in-'));
  const slash = (path) => path.replace(/\\/g, '/');
  try {
    mkdirSync(join(dir, 'bin'));
    mkdirSync(join(dir, 'params'));
    writeFileSync(join(dir, '.env'), 'AWS_REGION=eu-central-1\n');
    for (const [name, value] of Object.entries(params)) writeFileSync(join(dir, 'params', name), value);
    writeFileSync(join(dir, 'bin', 'aws'), `#!/bin/bash
while [ $# -gt 0 ]; do case "$1" in --name) name=$2; shift;; esac; shift; done
${denied ? 'echo "An error occurred (AccessDeniedException) when calling GetParameter" >&2; exit 254' : ''}
file="${slash(join(dir, 'params'))}/$(basename "$name")"
[ -f "$file" ] || { echo "An error occurred (ParameterNotFound) when calling GetParameter" >&2; exit 254; }
cat "$file"
`);
    chmodSync(join(dir, 'bin', 'aws'), 0o755);
    const run = spawnSync('bash', ['-c', `set -euo pipefail
. "${slash(join(root, 'deploy/aws/host/release-lib.sh'))}"
env_file="${slash(join(dir, '.env'))}"
release_sign_in_env
echo "G=\${AUTH_GOOGLE_CLIENT_IDS:-} E=\${AUTH_EMAIL_FROM:-} S=\${AUTH_EMAIL_SMTP_URL:+set} A=\${AUTH_APPLE_CLIENT_ID:-} K=\${AUTH_APPLE_PRIVATE_KEY:-}"`], {
      encoding: 'utf8',
      env: { ...process.env, PATH: `${join(dir, 'bin')}${process.platform === 'win32' ? ';' : ':'}${process.env.PATH}` },
    });
    return { status: run.status, output: run.stdout + run.stderr };
  } finally { rmSync(dir, { recursive: true, force: true }); }
}

const googleIds = '123456789012-abcdef.apps.googleusercontent.com,123456789012-web_0.apps.googleusercontent.com';
// A PEM's shape around a dummy body, assembled here: written whole in the
// source it reads as a leaked key to the secret scan (gitleaks).
const pemMarker = (edge) => `-----${edge} ${'PRIVATE'} KEY-----`;
const dummyPem = (newline) => [pemMarker('BEGIN'), 'AAAA', pemMarker('END')].join(newline);
const apple = {
  'apple-client-id': 'com.aarast.app', 'apple-team-id': 'TEAM123456', 'apple-key-id': 'KEY1234567',
  'apple-private-key': dummyPem('\n'), 'apple-token-key': Buffer.from('dummy').toString('base64'),
};

test('D139: with nothing in SSM only the phone is offered, and the release goes on', () => {
  const run = signInEnv({});
  assert.equal(run.status, 0, run.output);
  assert.match(run.output, /sign-in ways: phone\n/);
  assert.match(run.output, /G= E= S= A= K=$/m);
});

test('D139: Google takes its client IDs from SSM, and a malformed list stops the release', () => {
  const on = signInEnv({ params: { 'google-client-ids': ` ${googleIds.replace(',', ', ')}\n` } });
  assert.equal(on.status, 0, on.output);
  assert.match(on.output, /sign-in ways: phone, google\n/);
  assert.ok(on.output.includes(`G=${googleIds} `), on.output);
  const bad = signInEnv({ params: { 'google-client-ids': 'my-google-app' } });
  assert.notEqual(bad.status, 0, bad.output);
  assert.match(bad.output, /FAIL: SSM \/aarast\/sign-in\/google-client-ids is not a comma-separated list/);
  assert.doesNotMatch(bad.output, /G=/, 'nothing after the refusal runs');
});

test('D139: the email code needs both its SMTP and sender settings, and its secret is never printed', () => {
  const smtp = 'smtps://aarast:s3cret-pass@smtp.example.com:465';
  const on = signInEnv({ params: { 'email-smtp-url': smtp, 'email-from': 'Aarast <no-reply@aarast.app>' } });
  assert.equal(on.status, 0, on.output);
  assert.match(on.output, /sign-in ways: phone, email\n/);
  assert.match(on.output, /E=Aarast <no-reply@aarast\.app> S=set /);
  assert.doesNotMatch(on.output, /s3cret-pass/);
  for (const params of [{ 'email-smtp-url': smtp }, { 'email-from': 'no-reply@aarast.app' }]) {
    const half = signInEnv({ params });
    assert.notEqual(half.status, 0, half.output);
    assert.match(half.output, /FAIL: the email sign-in is half set in SSM/);
  }
  const plain = signInEnv({ params: { 'email-smtp-url': 'http://smtp.example.com', 'email-from': 'no-reply@aarast.app' } });
  assert.notEqual(plain.status, 0, plain.output);
  assert.match(plain.output, /must start with smtps:\/\//);
});

test('D139: Apple takes all five of its settings or none, and its key keeps its lines as \\n', () => {
  const on = signInEnv({ params: apple });
  assert.equal(on.status, 0, on.output);
  assert.match(on.output, /sign-in ways: phone, apple\n/);
  assert.ok(on.output.includes(`K=${dummyPem('\\n')}`), on.output);
  const { 'apple-key-id': _key, ...four } = apple;
  const half = signInEnv({ params: four });
  assert.notEqual(half.status, 0, half.output);
  assert.match(half.output, /FAIL: Apple sign-in is half set in SSM \(4 of its 5 settings/);
});

test('D139: a parameter SSM refuses to read (not merely absent) stops the release', () => {
  const run = signInEnv({ denied: true });
  assert.notEqual(run.status, 0, run.output);
  assert.match(run.output, /FAIL: SSM \/aarast\/sign-in\/google-client-ids could not be read \(.*AccessDenied/);
});

test('D139: every release start reads the sign-in settings right after the push key', () => {
  for (const script of ['deploy', 'rollback', 'restore']) {
    const text = read(`deploy/aws/host/${script}.sh`);
    assert.match(text, /^release_push_env\nrelease_sign_in_env\n/m, `${script}.sh`);
  }
  const compose = read('deploy/aws/compose.yml');
  for (const name of ['AUTH_GOOGLE_CLIENT_IDS', 'AUTH_EMAIL_SMTP_URL', 'AUTH_EMAIL_FROM', 'AUTH_APPLE_CLIENT_ID',
    'AUTH_APPLE_TEAM_ID', 'AUTH_APPLE_KEY_ID', 'AUTH_APPLE_PRIVATE_KEY', 'AUTH_APPLE_TOKEN_KEY']) {
    assert.match(compose, new RegExp(`${name}: \\$\\{${name}:-\\}`), name);
  }
});

test('the backend gets the expected Firebase project from the host env file', () => {
  const compose = read('deploy/aws/compose.yml');
  assert.match(compose, /FIREBASE_EXPECTED_PROJECT_ID: \$\{FIREBASE_EXPECTED_PROJECT_ID:-\}/);
});

// The operations runbook tells the operator to set a backend setting in the
// host env file. That file only feeds compose's ${...}: a setting the backend
// block does not pass never reaches the server (MIN_CLIENT_CONTRACT did not,
// so «حدّث التطبيق» could never be turned on).
test('every backend setting the runbook names reaches the backend container', () => {
  const backendReads = new Set();
  const walk = (dir) => {
    for (const entry of readdirSync(join(root, dir), { withFileTypes: true })) {
      const path = `${dir}/${entry.name}`;
      if (entry.isDirectory()) walk(path);
      else if (entry.name.endsWith('.ts')) {
        for (const match of read(path).matchAll(/(?:environment|process\.env)\.([A-Z][A-Z0-9_]+)/g)) {
          backendReads.add(match[1]);
        }
      }
    }
  };
  walk('backend/src');
  const runbook = read('docs/handover/OPERATIONS.md');
  const named = [...runbook.matchAll(/`([A-Z][A-Z0-9_]{3,})`/g)].map((match) => match[1]);
  const settings = [...new Set(named)].filter((name) => backendReads.has(name));
  assert.ok(settings.includes('MIN_CLIENT_CONTRACT'), 'the runbook names the contract switch');
  const compose = read('deploy/aws/compose.yml');
  const backend = compose.slice(compose.indexOf('\n  backend:'), compose.indexOf('\n  admin-web:'));
  for (const name of settings) {
    assert.match(backend, new RegExp(`\\n      ${name}: `), `${name} is named in OPERATIONS.md but not passed to the backend`);
  }
});

test('the AWS PowerShell scripts parse', () => {
  const probe = spawnSync('pwsh', ['-NoProfile', '-Command', '$PSVersionTable.PSVersion.Major'], { encoding: 'utf8' });
  if (probe.error) return; // no pwsh on this machine
  for (const script of ['release', 'go-live', 'rollback', 'restore', 'sign-in-settings']) {
    const run = spawnSync('pwsh', ['-NoProfile', '-Command',
      `$e=$null;[void][System.Management.Automation.Language.Parser]::ParseFile('${join(root, `deploy/aws/${script}.ps1`)}',[ref]$null,[ref]$e);if($e){$e|%{$_.Message};exit 1}`],
    { encoding: 'utf8' });
    assert.equal(run.status, 0, `${script}.ps1: ${run.stdout}${run.stderr}`);
  }
});

// NEW-513 (D143): deploy.sh used to keep "the two newest" folders of
// /opt/aarast/releases by mtime, and the temporary <sha>-images folder took one
// of the two places, so the release rollback.sh returns to was deleted after
// every good deploy. The live release and the previous one are kept by name,
// and only once the new release is healthy. Evidence: docs/closure/evidence/NEW-513/.
const A = 'a'.repeat(40);
const B = 'b'.repeat(40);
const C = 'c'.repeat(40);

/**
 * Runs release_prune_releases on a fake releases folder holding [trees] (name
 * to mtime in ISO) and the temporary <sha>-images folders in [images], with a
 * fake `docker` that only logs. Returns the folders left and the docker calls.
 */
function prune({ trees, images = {}, keep }) {
  const dir = mkdtempSync(join(tmpdir(), 'aarast-prune-'));
  const slash = (path) => path.replace(/\\/g, '/');
  try {
    mkdirSync(join(dir, 'bin'));
    const releases = join(dir, 'releases');
    mkdirSync(releases);
    for (const [name, when] of Object.entries({ ...trees, ...images })) {
      mkdirSync(join(releases, name, 'deploy/aws/host'), { recursive: true });
      writeFileSync(join(releases, name, 'deploy/aws/host/deploy.sh'), '');
      utimesSync(join(releases, name), new Date(when), new Date(when));
    }
    writeFileSync(join(dir, 'bin', 'docker'), `#!/bin/bash\necho "docker $*" >>"${slash(join(dir, 'calls'))}"\nexit 0\n`);
    chmodSync(join(dir, 'bin', 'docker'), 0o755);
    const run = spawnSync('bash', ['-c', `set -euo pipefail
. "${slash(join(root, 'deploy/aws/host/release-lib.sh'))}"
release_prune_releases "${slash(releases)}" "$@"`, 'prune', ...keep], {
      encoding: 'utf8',
      env: { ...process.env, PATH: `${join(dir, 'bin')}${process.platform === 'win32' ? ';' : ':'}${process.env.PATH}` },
    });
    let calls = '';
    try { calls = readFileSync(join(dir, 'calls'), 'utf8'); } catch { /* no docker call */ }
    return { status: run.status, output: run.stdout + run.stderr, left: readdirSync(releases).sort(), calls };
  } finally { rmSync(dir, { recursive: true, force: true }); }
}

test('NEW-513: after a good deploy the live release and the previous one stay, by name, whatever the dates say', () => {
  // The order the real sequence gives: the old trees, the new tree extracted by
  // release.ps1, then deploy.sh makes <new>-images, newer than every tree.
  const run = prune({
    trees: { [A]: '2026-11-25T10:00:00Z', [B]: '2026-11-29T11:40:00Z', [C]: '2026-11-30T20:00:00Z' },
    images: { [`${C}-images`]: '2026-11-30T20:01:30Z' },
    keep: [C, B],
  });
  assert.equal(run.status, 0, run.output);
  assert.deepEqual(run.left.filter((name) => !name.endsWith('-images')), [B, C].sort(), 'the previous release keeps its tree');
  assert.match(run.calls, new RegExp(`docker image rm aarast-backend:${A} aarast-admin-web:${A} aarast-public-site:${A} aarast-openwa-link:${A}`));
  assert.doesNotMatch(run.calls, new RegExp(`:${B}|:${C}`), 'the images of the kept releases are not removed');
  assert.ok(run.left.includes(`${C}-images`), 'the temporary folder is the EXIT trap\'s, not the pruning\'s');
});

test('NEW-513: a kept release survives even when it is the oldest folder', () => {
  const run = prune({
    trees: { [B]: '2026-11-01T00:00:00Z', [C]: '2026-11-30T20:00:00Z', [A]: '2026-11-29T00:00:00Z' },
    keep: [C, B],
  });
  assert.equal(run.status, 0, run.output);
  assert.deepEqual(run.left, [B, C].sort());
});

test('NEW-513: a first deploy has no previous release and keeps only the new one', () => {
  const run = prune({ trees: { [A]: '2026-11-25T10:00:00Z', [C]: '2026-11-30T20:00:00Z' }, keep: [C, '']});
  assert.equal(run.status, 0, run.output);
  assert.deepEqual(run.left, [C]);
  assert.doesNotMatch(run.calls, new RegExp(`:${C}`));
});

test('NEW-513: with nothing named to keep, nothing is deleted', () => {
  const run = prune({ trees: { [A]: '2026-11-25T10:00:00Z', [C]: '2026-11-30T20:00:00Z' }, keep: [] });
  assert.notEqual(run.status, 0, run.output);
  assert.deepEqual(run.left, [A, C].sort());
  assert.equal(run.calls, '');
});

test('NEW-513: deploy.sh prunes only after the release is healthy, and a failed release deletes nothing', () => {
  const deploy = read('deploy/aws/host/deploy.sh');
  assert.doesNotMatch(deploy, /ls -1dt/, 'no keeping by modification time');
  assert.equal([...deploy.matchAll(/release_prune_releases/g)].length, 1, 'one pruning call');
  const healthy = deploy.indexOf('release_wait_healthy');
  const failed = deploy.indexOf('exit 1', healthy);
  const pruned = deploy.indexOf('release_prune_releases');
  assert.ok(healthy > 0 && failed > healthy, 'the unhealthy path exits');
  assert.ok(pruned > failed, 'the pruning comes after the unhealthy path has exited');
  assert.ok(deploy.indexOf('docker builder prune') > failed, 'so does the builder cache cleanup');
  assert.match(deploy, /release_prune_releases \/opt\/aarast\/releases "\$release" "\$keep_previous"/);
  assert.match(deploy, /keep_previous=\$\(cat \/opt\/aarast\/previous-release/, 'the previous one is the one rollback.sh reads');
});
