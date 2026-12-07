#!/usr/bin/env node
// Architecture coverage check for docs/closure/MASTER_PLAN.md (phase 0, task 16).
// Read-only: it reads git objects at the base commit and four fate-map files and
// two source texts, and prints to stdout. It writes nothing.
//
// Usage (from the repository root):
//   node coverage.mjs                 # the 46 steps + mobile + admin steps + added X steps
//   node coverage.mjs --without-added # the 46 steps + mobile + admin steps only (first pass)
//
// Four item kinds, each must map to at least one step:
//   ROOT  every tracked file under the 17 old backend roots at BASE (+ application-composition)
//   BIG   every tracked code file above 700 lines at BASE
//   FATE  every data row of the four fate maps in docs/closure/evidence/spec-fate-maps/
//   LAW   every law, invariant, policy and stop rule in the two architecture sources
// It also checks that the step index in docs/closure/MASTER_PLAN.md (section 5.5) lists exactly
// the catalog below, with the same phase and an action for each step.

import { execFileSync, spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';

const BASE = '05b3ca83c';
const WITHOUT_ADDED = process.argv.includes('--without-added');

// ---------------------------------------------------------------- step catalog
const STEPS = {};
const step = (id, group, phase, title) => { STEPS[id] = { id, group, phase, title }; };
// P0 (9)
step('P0.1', 'P0', 'P-ARCH', 'restore the spec with a dated annex (DEC-02, DEC-27..34, DEC-75, DEC-76)');
step('P0.2', 'P0', 'P-TEST', 'K2 guard: existing tests change only in import lines or with a decision id');
step('P0.3', 'P0', 'P-ARCH', 'one retired-roots list; no new file under an old root');
step('P0.4', 'P0', 'P-ARCH', 'rule: public/ never imports a context internal');
step('P0.5a', 'P0', 'P-ARCH', 'inventory of the old phase checks');
step('P0.5b', 'P0', 'P-ARCH', 'path-independent replacements for the old checks');
step('P0.5c', 'P0', 'P-ARCH', 'retire the old self-checking checks (DEC-05)');
step('P0.6', 'P0', 'P-TEST', 'classify the 86 changed test expectations (DEC-03)');
step('P0.7', 'P0', 'P-ARCH', 'baseline: K1..K9 snapshots, metrics, lock order, base hash');
// M (13)
step('M1', 'M', 'P-ARCH', 'move media/');
step('M2', 'M', 'P-ARCH', 'move catalogs/');
step('M3', 'M', 'P-ARCH', 'move tasks/');
step('M4', 'M', 'P-ARCH', 'move guests/');
step('M5', 'M', 'P-ARCH', 'move dashboard/ and timeline/ into insights');
step('M6', 'M', 'P-ARCH', 'move notifications/ and push/');
step('M7', 'M', 'P-ARCH', 'move conversations/ into messaging');
step('M8', 'M', 'P-ARCH', 'move wedding-plans/ and onboarding/ into planning');
step('M9', 'M', 'P-ARCH', 'move money/, budget-categories/, wedding-costs/ into finance');
step('M10a', 'M', 'P-ARCH', 'move marketplace/ quote and booking flows');
step('M10b', 'M', 'P-ARCH', 'move marketplace/ directory, reviews, presenters, rest');
step('M11', 'M', 'P-ARCH', 'move provider-dashboard/ into marketplace');
step('M12', 'M', 'P-ARCH', 'move admin/ into backoffice');
// C (4)
step('C1', 'C', 'P-ARCH', 'user lifecycle lock');
step('C2', 'C', 'P-ARCH', 'provider rating');
step('C3', 'C', 'P-ARCH', 'admin mutation gate');
step('C4', 'C', 'P-ARCH', 'logic left inside public/');
// D (2)
step('D1', 'D', 'P-ARCH', 'domain layer for identity');
step('D2', 'D', 'P-ARCH', 'domain layer for collaboration');
// S (17)
step('S1', 'S', 'P-ARCH', 'split tasks.service.ts');
step('S2', 'S', 'P-ARCH', 'split guests.service.ts and guest-rsvp.service.ts');
step('S3', 'S', 'P-ARCH', 'split dashboard-next-steps.ts');
step('S4', 'S', 'P-ARCH', 'split conversations.service.ts');
step('S5', 'S', 'P-ARCH', 'split notifications.service.ts');
step('S6', 'S', 'P-ARCH', 'split wedding-plans.service.ts');
step('S7', 'S', 'P-ARCH', 'split marketplace.service.ts and bookings.service.ts');
step('S8', 'S', 'P-ARCH', 'split provider-dashboard.service.ts');
step('S9', 'S', 'P-ARCH', 'split admin.service.ts, admin-mutation-executor.ts, marketplace-admin.repository.ts');
step('S10', 'S', 'P-ARCH', 'split finance-port.service.ts');
step('S11', 'S', 'P-ARCH', 'split wedding-costs.service.ts');
step('S12', 'S', 'P-ARCH', 'split sharing.service.ts');
step('S13a', 'S', 'P-ARCH', 'split auth.service.ts, part 1');
step('S13b', 'S', 'P-ARCH', 'split auth.service.ts, part 2');
step('S13c', 'S', 'P-ARCH', 'split auth.service.ts, part 3');
step('S14', 'S', 'P-ARCH', 'split users.service.ts with contexts (identity application)');
step('S15', 'S', 'P-ARCH', 'split permission.service.ts');
// F (1)
step('F', 'F', 'P-ARCH', 'closure: only main.ts, app.module.ts, modules, platform, shared-kernel, application-composition');
// Mobile (R9 of the spec, R19 of the 2026-09-01 design)
step('MB0', 'MB', 'P-MOB', 'read-only audit of every mobile fate-map row');
step('MB1', 'MB', 'P-MOB', 'declared feature dependency list, enforced (ARCH-07)');
step('MB2', 'MB', 'P-MOB', 'absent targets: quote_finance_context, contributor_workspace_view');
step('MB3a', 'MB', 'P-MOB', 'split core/experience_v3 large files');
step('MB3b', 'MB', 'P-MOB', 'split core/offline and core/network large files');
step('MB3c', 'MB', 'P-MOB', 'app shell: main.dart, app.dart, core/routing');
step('MB4a', 'MB', 'P-MOB', 'large files: auth, account_contexts, welcome_gateway, onboarding');
step('MB4b', 'MB', 'P-MOB', 'large files: finance');
step('MB4c', 'MB', 'P-MOB', 'large files: marketplace, provider_portal');
step('MB4d', 'MB', 'P-MOB', 'large files: sharing, chat, notifications');
step('MB4e', 'MB', 'P-MOB', 'large files: tasks, guests, home, wedding_plans');
step('MB5', 'MB', 'P-MOB', 'mobile size and complexity gate (DEC-54), generated files by their generator');
step('MB6', 'MB', 'P-TEST', 'classify the mobile test edits (293 pairs) by the DEC-03 rule');
step('MB7', 'MB', 'P-MOB', 'mobile closeout: MOBILE_ROUTES identical, strict boundaries, full tests, real-phone walks');
// Admin (R10 of the spec)
step('AD0', 'AD', 'P-ADMIN', 'read-only audit of every admin fate-map row');
step('AD1', 'AD', 'P-ADMIN', 'test for features/auth/api.ts');
step('AD2', 'AD', 'P-ADMIN', 'components/ to design_system/: record or move');
step('AD3', 'AD', 'P-ADMIN', 'notifications feature removed by D56: record in the annex');
step('AD4', 'AD', 'P-ADMIN', 'admin large files: measure and classify (DEC-54)');
step('AD5', 'AD', 'P-ADMIN', 'admin closeout: ADMIN_ROUTES identical, strict boundaries, build and tests');
// Added by this coverage check (not in the 46, not in the spec maps)
if (!WITHOUT_ADDED) {
  step('X1', 'X', 'P-ARCH', 'demo seed data files above 700 lines: measure, keep data tables whole');
  step('X2', 'X', 'P-TEST', 'backend test files above 700 lines: measure under the test-change policy');
  step('X3', 'X', 'P-TEST', 'tooling scripts above 700 lines (backend/scripts, scripts, admin-web/scripts)');
  step('X4', 'X', 'P-TEST', 'mobile test and integration_test files above 700 lines');
  step('X5', 'X', 'P-UX', 'public site scripts above 700 lines (deploy/public-site)');
  step('X6', 'X', 'P-ARCH', 'published migrations above 700 lines: never edited, recorded only');
}

const EXPECTED_GROUPS = { P0: 9, M: 13, C: 4, D: 2, S: 17, F: 1 };

// ---------------------------------------------------------------- helpers
const git = (...args) => execFileSync('git', args, { encoding: 'utf8', maxBuffer: 256 * 1024 * 1024 });
const out = [];
const print = (s = '') => out.push(s);
const items = []; // { kind, key, steps: [] }
const add = (kind, key, steps) => items.push({ kind, key, steps: (steps || []).filter((s) => STEPS[s]) });

// ---------------------------------------------------------------- 1. ROOT
const retiredTargets = new Set(['modules', 'platform', 'shared-kernel', 'application-composition']);
const srcEntries = git('ls-tree', BASE, 'backend/src/').trim().split('\n').map((l) => {
  const [meta, path] = l.split('\t');
  return { type: meta.split(' ')[1], name: path.replace('backend/src/', '') };
});
const oldRoots = srcEntries.filter((e) => e.type === 'tree' && !retiredTargets.has(e.name)).map((e) => e.name);
const ROOT_STEP = {
  media: ['M1'], catalogs: ['M2'], tasks: ['M3'], guests: ['M4'], dashboard: ['M5'], timeline: ['M5'],
  notifications: ['M6'], push: ['M6'], conversations: ['M7'], 'wedding-plans': ['M8'], onboarding: ['M8'],
  money: ['M9'], 'budget-categories': ['M9'], 'wedding-costs': ['M9'], 'provider-dashboard': ['M11'], admin: ['M12'],
};
const marketplaceStep = (rel) =>
  /^(quote-|booking|bookings\.|provider-booking-money|dto\/(accept-quote|booking|create-plan-quote|create-quote|reject-quote))/.test(rel)
    ? ['M10a'] : ['M10b'];
const rootFileCount = {};
for (const root of [...oldRoots, 'application-composition']) {
  const files = git('ls-tree', '-r', '--name-only', BASE, `backend/src/${root}/`).trim().split('\n').filter(Boolean);
  rootFileCount[root] = files.length;
  for (const f of files) {
    const rel = f.replace(`backend/src/${root}/`, '');
    let steps;
    if (root === 'marketplace') steps = marketplaceStep(rel);
    else if (root === 'application-composition') steps = ['P0.1'];
    else steps = ROOT_STEP[root];
    add('ROOT', f.replace('backend/src/', ''), steps);
  }
}

// ---------------------------------------------------------------- 2. BIG
const BINARY = /\.(png|jpg|jpeg|gif|webp|ico|ttf|otf|woff2?|jar|keystore|jks|zip|pdf|mp4|so|a|bin)$/i;
const CODE = /\.(ts|tsx|js|mjs|cjs|dart|prisma|kt|kts|sh|ps1|py|swift|cpp|h|c|gradle|css|sql)$/;
const allFiles = git('ls-tree', '-r', '-z', '--name-only', BASE).split('\0').filter((f) => f && !BINARY.test(f));
const batch = spawnSync('git', ['cat-file', '--batch'], { input: allFiles.map((f) => `${BASE}:${f}`).join('\n') + '\n', maxBuffer: 1024 * 1024 * 1024 });
const buf = batch.stdout;
const lineCount = new Map();
{
  let pos = 0; let i = 0;
  while (pos < buf.length && i < allFiles.length) {
    const nl = buf.indexOf(10, pos);
    const header = buf.slice(pos, nl).toString('utf8');
    if (header.endsWith(' missing')) throw new Error(`cat-file missing: ${allFiles[i]}`);
    const size = Number(header.split(' ')[2]);
    const start = nl + 1;
    let n = 0;
    for (let k = start; k < start + size; k++) if (buf[k] === 10) n++;
    lineCount.set(allFiles[i], n);
    pos = start + size + 1; i++;
  }
  if (i !== allFiles.length) throw new Error(`cat-file batch read ${i} of ${allFiles.length}`);
}
const BIG_BACKEND = {
  'backend/src/modules/identity/internal/auth/auth.service.ts': ['S13a', 'S13b', 'S13c'],
  'backend/src/modules/collaboration/internal/sharing.service.ts': ['S12'],
  'backend/src/wedding-costs/wedding-costs.service.ts': ['S11'],
  'backend/src/provider-dashboard/provider-dashboard.service.ts': ['S8'],
  'backend/src/notifications/notifications.service.ts': ['S5'],
  'backend/src/guests/guests.service.ts': ['S2'],
  'backend/src/guests/guest-rsvp.service.ts': ['S2'],
  'backend/src/wedding-plans/wedding-plans.service.ts': ['S6'],
  'backend/src/conversations/conversations.service.ts': ['S4'],
  'backend/src/tasks/tasks.service.ts': ['S1'],
  'backend/src/admin/admin.service.ts': ['S9'],
  'backend/src/admin/admin-mutation-executor.ts': ['S9'],
  'backend/src/modules/marketplace/infrastructure/marketplace-admin.repository.ts': ['S9'],
  'backend/src/marketplace/bookings.service.ts': ['S7'],
  'backend/src/marketplace/marketplace.service.ts': ['S7'],
  'backend/src/modules/finance/infrastructure/finance-port.service.ts': ['S10'],
  'backend/src/dashboard/dashboard-next-steps.ts': ['S3'],
  'backend/src/modules/identity/internal/profile/users.service.ts': ['S14'],
  'backend/src/modules/collaboration/internal/permission.service.ts': ['S15'],
};
const bigStep = (f) => {
  if (BIG_BACKEND[f]) return BIG_BACKEND[f];
  if (f.startsWith('mobile/lib/l10n/generated/')) return ['MB5'];
  if (f.startsWith('mobile/lib/core/experience_v3/')) return ['MB3a'];
  if (/^mobile\/lib\/core\/(offline|network)\//.test(f)) return ['MB3b'];
  if (/^mobile\/lib\/(main|app)\.dart$/.test(f) || f.startsWith('mobile/lib/core/routing/')) return ['MB3c'];
  if (/^mobile\/lib\/features\/(auth|account_contexts|welcome_gateway|onboarding)\//.test(f)) return ['MB4a'];
  if (f.startsWith('mobile/lib/features/finance/')) return ['MB4b'];
  if (/^mobile\/lib\/features\/(marketplace|provider_portal)\//.test(f)) return ['MB4c'];
  if (/^mobile\/lib\/features\/(sharing|chat|notifications)\//.test(f)) return ['MB4d'];
  if (/^mobile\/lib\/features\/(tasks|guests|home|wedding_plans)\//.test(f)) return ['MB4e'];
  if (f.startsWith('admin-web/src/')) return ['AD4'];
  if (f.startsWith('backend/prisma/demo-seed/')) return ['X1'];
  if (f.startsWith('backend/prisma/migrations/')) return ['X6'];
  if (f.startsWith('backend/test/')) return ['X2'];
  if (/^(backend\/scripts|scripts|admin-web\/scripts)\//.test(f)) return ['X3'];
  if (/^mobile\/(test|integration_test)\//.test(f)) return ['X4'];
  if (f.startsWith('deploy/public-site/')) return ['X5'];
  return [];
};
const excludedBig = {};
for (const f of allFiles) {
  const n = lineCount.get(f);
  if (n <= 700) continue;
  if (!CODE.test(f) || f.startsWith('docs/')) {
    const ext = (f.match(/\.([A-Za-z0-9]+)$/) || [, '(none)'])[1];
    const why = f.startsWith('docs/') ? 'docs/' : `.${ext}`;
    excludedBig[why] = (excludedBig[why] || 0) + 1;
    continue;
  }
  add('BIG', `${n} ${f}`, bigStep(f));
}

// ---------------------------------------------------------------- 3. FATE
const FATE = {
  backend: {
    '471#1': ['F'], '472#1': ['F'], '473#1': ['F'], '477#1': ['F'], '478#1': ['F'], '479#1': ['F'], '480#1': ['F'],
    '481#1': ['F'], '482#1': ['F'], '483#1': ['F'], '484#1': ['F'], '485#1': ['F'], '486#1': ['F'], '487#1': ['F'],
    '488#1': ['F'], '489#1': ['F'], '490#1': ['F'], '491#1': ['S13a', 'S13b', 'S13c'], '492#1': ['F'], '493#1': ['F'],
    '494#1': ['D1'], '495#1': ['D1'], '496#1': ['F'], '497#1': ['S14'], '498#1': ['C1'], '499#1': ['F'], '500#1': ['S14'],
    '501#1': ['S6'], '502#1': ['M8'], '503#1': ['M8'], '504#1': ['M9', 'S11'], '505#1': ['S12'], '506#1': ['D2', 'S15'],
    '507#1': ['S12'], '508#1': ['S12'], '509#1': ['D2'], '510#1': ['M3', 'S1'], '511#1': ['M4', 'S2'], '512#1': ['M10a'],
    '513#1': ['F'], '514#1': ['M10b'], '515#1': ['M10b', 'S7', 'C2'], '516#1': ['M11', 'S8'], '517#1': ['M7', 'S4'],
    '518#1': ['M6', 'S5'], '519#1': ['M6'], '520#1': ['M1'], '521#1': ['M5', 'S3'], '522#1': ['M5'], '523#1': ['M12', 'S9', 'C3'],
    '524#1': ['P0.1'], '526-527#1': ['M2', 'P0.1'],
  },
  prisma: {
    '531#1': ['F'], '531-533#1': ['F'], '535-536#1': ['F'], '537-540#1': ['P0.1'], '195-197#1': ['P0.1'], '541#1': ['P0.1'],
  },
  mobile: {
    '549#1': ['MB0'], '549#2': ['MB0'], '550#1': ['MB0'], '551#1': ['MB2'], '551#2': ['MB0'], '552#1': ['MB0'],
    '553#1': ['MB0'], '553#2': ['MB0'], '554#1': ['MB4d'], '554#2': ['MB0'], '554#3': ['MB0'], '554#4': ['MB2'],
    '554#5': ['MB0'], '554#6': ['MB4a'], '554#7': ['MB3c'], '554#8': ['MB5'], '555#1': ['MB6'], '556#1': ['MB0'],
    '558-562#1': ['MB0'], '558-562#2': ['MB0'], '558-562#3': ['MB1'], '562#1': ['MB0'],
  },
  admin: {
    '568#1': ['AD0'], '569#1': ['AD0'], '570#1': ['AD1'], '571#1': ['AD0'], '572#1': ['AD2'], '572#2': ['AD0'],
    '573#1': ['AD0'], '574#1': ['AD0'], '574#2': ['AD3'], '575#1': ['AD0'], '577#1': ['AD0'], '577-578#1': ['AD5'],
    '578#1': ['AD5'],
  },
};
const fateRowCount = {};
for (const map of ['backend', 'prisma', 'mobile', 'admin']) {
  const text = readFileSync(`docs/closure/evidence/spec-fate-maps/${map}.md`, 'utf8');
  const seen = {};
  let n = 0;
  for (const line of text.split(/\r?\n/)) {
    const m = line.match(/^\| *([0-9][0-9-]*) *\| *(.*?) *\|/);
    if (!m) continue;
    const src = m[1];
    seen[src] = (seen[src] || 0) + 1;
    const key = `${src}#${seen[src]}`;
    const what = m[2].replace(/`/g, '').slice(0, 70);
    add('FATE', `${map}:${key} ${what}`, FATE[map][key]);
    n++;
  }
  fateRowCount[map] = n;
}

// ---------------------------------------------------------------- 4. LAW
const spec = readFileSync('docs/closure/sources/2026-08-04-modular-monolith-architecture-design.txt', 'utf8').split(/\r?\n/);
const rem = readFileSync('docs/closure/sources/2026-09-01-remaining-target-design.txt', 'utf8').split(/\r?\n/);
const between = (lines, from, to) => {
  const a = lines.findIndex((l) => l.startsWith(from));
  const b = lines.findIndex((l, i) => i > a && l.startsWith(to));
  if (a < 0 || b < 0) throw new Error(`section not found: ${from}`);
  return lines.slice(a + 1, b).map((l, i) => ({ l, n: a + 2 + i }));
};
const LAW = {
  'A1': ['P0.4'], 'A2': ['P0.5b'], 'A3': ['D1', 'D2'], 'A4': ['P0.7', 'P0.1'],
  'I1': ['F'], 'I2': ['F'], 'I3': ['F'], 'I4': ['MB7'], 'I5': ['AD5'], 'I6': ['P0.7'], 'I7': ['F'],
  'T1': ['P0.2', 'P0.6'], 'P1': ['C4'], 'U1': ['P0.7'],
  'B1': ['P0.5b'], 'B2': ['P0.4'], 'B3': ['F'], 'B4': ['M9'], 'B5': ['P0.7', 'P0.1'], 'B6': ['P0.7'], 'B7': ['P0.5b'],
  'B8': ['F'], 'B9': ['P0.2'], 'B10': ['P0.5c'],
  'R1': ['P0.7'], 'R2': ['P0.3'], 'R3': ['P0.5c'], 'R4': ['P0.2'], 'R5': ['P0.2'], 'R6': ['P0.1'], 'R7': ['F', 'MB7'],
  'R8': ['F'],
  'E1': ['P0.5a'], 'E2': ['P0.5b'], 'E3': ['P0.4'],
  'E4': ['M1', 'M2', 'M3', 'M4', 'M5', 'M6', 'M7', 'M8', 'M9', 'M10a', 'M10b', 'M11', 'M12'],
  'E5': ['P0.5c'], 'E6': ['P0.7'], 'E7': ['P0.7'], 'E8': ['P0.5c'],
};
const laws = [];
for (const { l, n } of between(spec, '### The four dependency laws', '### The Public/Full module pattern')) {
  const m = l.match(/^(\d)\. \*\*(\w+) law\.\*\*/);
  if (m) laws.push({ id: `A${m[1]}`, src: `2026-08-04:${n}`, text: `${m[2]} law` });
}
let inv = 0;
for (const { l, n } of between(spec, '## Binding External Invariants', '**Test-change policy')) {
  const m = l.match(/^\| ([^|]+?) \| /);
  if (m && m[1] !== 'Invariant' && !/^-+$/.test(m[1].trim())) laws.push({ id: `I${++inv}`, src: `2026-08-04:${n}`, text: m[1].trim() });
}
spec.forEach((l, i) => {
  if (l.startsWith('**Test-change policy (strict):**')) laws.push({ id: 'T1', src: `2026-08-04:${i + 1}`, text: 'Test-change policy (strict)' });
  if (l.startsWith('### The Public/Full module pattern')) laws.push({ id: 'P1', src: `2026-08-04:${i + 1}`, text: 'Public/Full module pattern' });
  if (l.startsWith('### Transaction propagation')) laws.push({ id: 'U1', src: `2026-08-04:${i + 1}`, text: 'Transaction propagation (UnitOfWork)' });
});
for (const { l, n } of between(rem, '## Binding Final Target', '## R0-R10 Reconciliation Matrix')) {
  const m = l.match(/^(\d+)\. (.*)$/);
  if (m) laws.push({ id: `B${m[1]}`, src: `2026-09-01:${n}`, text: m[2].slice(0, 70) });
}
for (const { l, n } of between(rem, '### Retirement Rules', '## R11-R20 Completion Program')) {
  const m = l.match(/^(\d+)\. (.*)$/);
  if (m) laws.push({ id: `E${m[1]}`, src: `2026-09-01:${n}`, text: m[2].slice(0, 70) });
}
let stop = 0;
for (const { l, n } of between(rem, '## Permanent Stop Rules', '## Final R20 Definition Of Done')) {
  const m = l.match(/^- (.*)$/);
  if (m) laws.push({ id: `R${++stop}`, src: `2026-09-01:${n}`, text: m[1].slice(0, 70) });
}
const EXPECTED_LAWS = { A: 4, I: 7, T: 1, P: 1, U: 1, B: 10, E: 8, R: 8 };
for (const law of laws) add('LAW', `${law.id} ${law.src} ${law.text}`, LAW[law.id]);

// ---------------------------------------------------------------- checks and report
const problems = [];
const groupCount = {};
for (const s of Object.values(STEPS)) groupCount[s.group] = (groupCount[s.group] || 0) + 1;
let total46 = 0;
for (const [g, n] of Object.entries(EXPECTED_GROUPS)) {
  total46 += groupCount[g] || 0;
  if ((groupCount[g] || 0) !== n) problems.push(`step group ${g}: ${groupCount[g] || 0}, expected ${n}`);
}
if (total46 !== 46) problems.push(`the 46 steps: ${total46}`);
if (oldRoots.length !== 17) problems.push(`old roots: ${oldRoots.length}, expected 17`);
const lawKinds = {};
for (const l of laws) lawKinds[l.id[0]] = (lawKinds[l.id[0]] || 0) + 1;
for (const [k, n] of Object.entries(EXPECTED_LAWS)) if ((lawKinds[k] || 0) !== n) problems.push(`law kind ${k}: ${lawKinds[k] || 0}, expected ${n}`);
for (const [map, table] of Object.entries(FATE)) {
  for (const key of Object.keys(table)) {
    if (!items.some((it) => it.kind === 'FATE' && it.key.startsWith(`${map}:${key} `))) problems.push(`fate mapping key with no row: ${map}:${key}`);
  }
}

// The plan's step index (MASTER_PLAN.md, section 5.5) must list exactly this catalog, with the
// same phase, and say for every step what it does to its items (a non-empty action cell).
const plan = readFileSync('docs/closure/MASTER_PLAN.md', 'utf8').split(/\r?\n/);
const planStart = plan.findIndex((l) => l.startsWith('### 5.5'));
const planEnd = plan.findIndex((l, i) => i > planStart && l.startsWith('## '));
const planRows = {};
if (planStart < 0 || planEnd < 0) problems.push('plan index section 5.5 not found');
else {
  for (const l of plan.slice(planStart, planEnd)) {
    const m = l.match(/^\| `([^`]+)` \| `(P-[A-Z]+)` \| (.+) \|$/);
    if (!m) continue;
    if (planRows[m[1]]) problems.push(`plan index: ${m[1]} listed twice`);
    planRows[m[1]] = { phase: m[2], action: m[3].trim() };
  }
  for (const s of Object.values(STEPS)) {
    const r = planRows[s.id];
    if (!r) problems.push(`plan index: ${s.id} missing`);
    else {
      if (r.phase !== s.phase) problems.push(`plan index: ${s.id} phase ${r.phase}, catalog ${s.phase}`);
      if (r.action.length < 40) problems.push(`plan index: ${s.id} has no action and criterion`);
      if (!r.action.includes('المعيار:') || !r.action.includes('الدليل:')) problems.push(`plan index: ${s.id} lacks «المعيار:» or «الدليل:»`);
    }
  }
  for (const id of Object.keys(planRows)) {
    if (!STEPS[id] && !(WITHOUT_ADDED && id.startsWith('X'))) problems.push(`plan index: ${id} not in the catalog`);
  }
}

const byKind = {};
for (const it of items) {
  byKind[it.kind] ||= { total: 0, mapped: 0 };
  byKind[it.kind].total++;
  if (it.steps.length) byKind[it.kind].mapped++;
}
const unmapped = items.filter((it) => !it.steps.length);

print(`architecture coverage, base ${BASE}, mode ${WITHOUT_ADDED ? 'without-added (46 + mobile + admin steps)' : 'full (46 + mobile + admin + added X steps)'}`);
print(`steps: P0 ${groupCount.P0}, M ${groupCount.M}, C ${groupCount.C}, D ${groupCount.D}, S ${groupCount.S}, F ${groupCount.F}, total ${total46}; mobile ${groupCount.MB}, admin ${groupCount.AD}, added ${groupCount.X || 0}`);
print(`old roots (${oldRoots.length}): ${oldRoots.join(' ')}; plus application-composition (A5, DEC-31)`);
print(`fate-map rows: backend ${fateRowCount.backend}, prisma ${fateRowCount.prisma}, mobile ${fateRowCount.mobile}, admin ${fateRowCount.admin}`);
print(`laws: ${Object.entries(lawKinds).map(([k, n]) => `${k} ${n}`).join(', ')} (A dependency laws, I binding invariants, T test policy, P public/full, U unit of work, B 2026-09-01 binding target, E retirement rules, R stop rules)`);
print(`BIG scope: tracked code files (${CODE.source}) outside docs/, lines = newline count at ${BASE}`);
print(`BIG excluded (above 700, not in scope): ${Object.entries(excludedBig).map(([k, n]) => `${k} ${n}`).join(', ') || 'none'}`);
print(`plan index (MASTER_PLAN.md 5.5): ${Object.keys(planRows).length} rows; catalog ${Object.keys(STEPS).length} steps`);
print('');
print('summary (kind: total, mapped, without a step)');
for (const k of ['ROOT', 'BIG', 'FATE', 'LAW']) {
  const b = byKind[k] || { total: 0, mapped: 0 };
  print(`${k}: ${b.total}, ${b.mapped}, ${b.total - b.mapped}`);
}
print(`ALL: ${items.length}, ${items.length - unmapped.length}, ${unmapped.length}`);
print(`checks: ${problems.length ? problems.join('; ') : 'ok'}`);
print('');
print('items per step');
const perStep = {};
for (const it of items) for (const s of it.steps) perStep[s] = (perStep[s] || 0) + 1;
print(Object.keys(STEPS).map((s) => `${s}=${perStep[s] || 0}`).join(' '));
print('');
print('without a step');
for (const it of unmapped) print(`${it.kind} ${it.key}`);
if (!unmapped.length) print('none');
print('');
print('every item and its step');
for (const k of ['ROOT', 'BIG', 'FATE', 'LAW']) for (const it of items.filter((x) => x.kind === k)) print(`${k} ${it.key} -> ${it.steps.join(',') || 'NONE'}`);

process.stdout.write(out.join('\n') + '\n');
process.exitCode = unmapped.length || problems.length ? 1 : 0;
