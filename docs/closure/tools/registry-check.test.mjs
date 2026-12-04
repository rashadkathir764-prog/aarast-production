import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import {
  parseItems,
  normalizeId,
  checkItems,
  scanSources,
  collectSourceIds,
  collectSources,
  parseItemsDetailed,
  loadClosure,
  scanClosure,
  commitTokens,
  verifyCommits,
  recheckArchive,
  gitHas,
  evidencePaths,
  pathExists,
} from './registry-check.mjs';

// Leak samples are built at run time so this file passes its own --sources scan.
const IP1 = ['10', '1', '2', '3'].join('.');
const IP2 = ['18', '197', '10', '20'].join('.');
const IP3 = ['10', '9', '8', '7'].join('.');
const MAIL = ['a', 'b.com'].join('@');
const PH1 = '+' + '967' + '771234567';
const PH2 = '+' + '967 77 123 4567';
const PH3 = '00' + '967-771-234-567';
const PH4 = '967' + '771234567';
const PH5 = '00' + '966' + '512345678';
const ACC = '1234' + '56789012';
const ACC2 = '2109' + '87654321';

const here = path.dirname(fileURLToPath(import.meta.url));

function tmp() {
  return fs.mkdtempSync(path.join(os.tmpdir(), 'regcheck-'));
}

function put(root, rel, content) {
  const full = path.join(root, rel);
  fs.mkdirSync(path.dirname(full), { recursive: true });
  fs.writeFileSync(full, content, 'utf8');
}

// A complete valid registry item; `over` replaces or removes (null) fields.
function reg(id, over = {}) {
  const base = {
    'الجزء': 'mobile',
    'الخطورة': 'عالية',
    'الحالة': 'مفتوحة ومؤكدة',
    'حالة الإنتاج': 'قائمة في الإنتاج',
    'المصدر': 'sources/x.txt',
    'الملفات': 'a.dart',
    'السبب الجذري': 'سبب',
    'الحل الجذري': 'حل',
    'الدليل': 'قراءة',
    'إثبات الإغلاق': 'اختبار',
    'المرحلة': 'P-MOB',
    'معيار القبول': 'يعمل',
  };
  const fields = { ...base, ...over };
  let md = `### ${id}: عنوان\n`;
  for (const [k, v] of Object.entries(fields)) if (v !== null) md += `- ${k}: ${v}\n`;
  return md;
}

function check({ registry = '', requirements = '', decisions = '', sourceIds = [] } = {}) {
  return checkItems({
    registry: parseItems(registry),
    requirements: parseItems(requirements),
    decisions: parseItems(decisions),
    sourceIds: new Set(sourceIds),
  });
}

const has = (problems, text) => problems.some((p) => p.includes(text));

test('parseItems reads heading id and fields', () => {
  const items = parseItems(fs.readFileSync(path.join(here, 'fixtures/valid-registry.md'), 'utf8'));
  assert.deepEqual(items.map((i) => i.id), ['MOB-01', 'MOB-02']);
  assert.equal(items[0].fields['الحالة'], 'مفتوحة ومؤكدة');
  assert.equal(items[1].fields['المرحلة'], 'P-MOB');
});

test('valid fixture passes', () => {
  const md = fs.readFileSync(path.join(here, 'fixtures/valid-registry.md'), 'utf8');
  assert.deepEqual(check({ registry: md }), []);
});

test('broken fixture fails', () => {
  const md = fs.readFileSync(path.join(here, 'fixtures/broken-registry.md'), 'utf8');
  const p = check({ registry: md });
  assert.ok(has(p, 'duplicate MOB-01'));
  assert.ok(has(p, 'invalid status'));
});

test('normalizeId', () => {
  assert.equal(normalizeId('SEC-1'), 'SEC-01');
  assert.equal(normalizeId('MONEY-3'), 'MONEY-03');
  assert.equal(normalizeId('SEC-14'), 'SEC-14');
  assert.equal(normalizeId('NEW-101'), 'NEW-101');
  assert.equal(normalizeId('REQ-0001'), 'REQ-0001');
  assert.equal(normalizeId('RISK-01'), 'RISK-01');
  assert.equal(normalizeId('DEC-A1'), 'DEC-A1');
  assert.equal(normalizeId('RA-MO-345'), 'RA-MO-345');
  assert.equal(normalizeId('RA-BE-53'), 'RA-BE-53');
  assert.equal(normalizeId('J2-08'), 'J2-08');
  assert.equal(normalizeId('Q-24'), 'Q-24');
});

test('duplicate id fails', () => {
  const p = check({ registry: reg('MOB-01') + '\n' + reg('MOB-01') });
  assert.ok(has(p, 'duplicate MOB-01'));
});

test('duplicate id fails across SEC-1 and SEC-01', () => {
  const p = check({ registry: reg('SEC-1') + '\n' + reg('SEC-01') });
  assert.ok(has(p, 'duplicate SEC-01'));
});

test('missing source id fails', () => {
  const p = check({ registry: reg('MOB-01'), sourceIds: ['MOB-01', 'SEC-14'] });
  assert.ok(has(p, 'missing SEC-14'));
  assert.ok(!has(p, 'missing MOB-01'));
});

test('id normalised', () => {
  const p = check({ registry: reg('SEC-01'), sourceIds: ['SEC-1'] });
  assert.deepEqual(p, []);
});

test('non-contiguous NEW ranges are fine', () => {
  const p = check({ registry: reg('NEW-101') + '\n' + reg('NEW-205'), sourceIds: ['NEW-101', 'NEW-205'] });
  assert.deepEqual(p, []);
});

test('invalid status fails', () => {
  const p = check({ registry: reg('MOB-01', { 'الحالة': 'مفتوح' }) });
  assert.ok(has(p, 'invalid status'));
});

test('open without phase or acceptance or proof fails', () => {
  assert.ok(has(check({ registry: reg('MOB-01', { 'المرحلة': null }) }), 'no phase'));
  assert.ok(has(check({ registry: reg('MOB-01', { 'معيار القبول': null }) }), 'no acceptance'));
  assert.ok(has(check({ registry: reg('MOB-01', { 'إثبات الإغلاق': null }) }), 'no proof'));
});

test('fixed without commit and date fails', () => {
  const fixed = { 'الحالة': 'أُصلحت وتحقق إصلاحها', 'حالة الإنتاج': 'مُصلحة في الإنتاج' };
  const bad = check({ registry: reg('MOB-01', { ...fixed, 'الدليل': 'اختبار نجح' }) });
  assert.ok(has(bad, 'evidence needs commit and date'));
  const good = check({
    registry: reg('MOB-01', { ...fixed, 'الدليل': 'node --test x (91390f802, 2026-11-30)' }),
  });
  assert.deepEqual(good, []);
});

test('partly fixed also needs commit and date', () => {
  const bad = check({ registry: reg('MOB-01', { 'الحالة': 'أُصلحت جزئيًا', 'الدليل': 'جزء' }) });
  assert.ok(has(bad, 'evidence needs commit and date'));
});

test('duplicate pointing nowhere fails', () => {
  const p = check({ registry: reg('MOB-01', { 'الحالة': 'مكررة', 'مكرر من': 'XYZ-99' }) });
  assert.ok(has(p, 'duplicate of unknown XYZ-99'));
});

test('duplicate pointing at an existing id passes', () => {
  const p = check({
    registry: reg('MOB-01') + '\n' + reg('MOB-02', { 'الحالة': 'مكررة', 'مكرر من': 'MOB-01' }),
  });
  assert.deepEqual(p, []);
});

test('duplicate without target fails', () => {
  const p = check({ registry: reg('MOB-01', { 'الحالة': 'مكررة' }) });
  assert.ok(has(p, 'duplicate without target'));
});

test('production status required', () => {
  const p = check({ registry: reg('MOB-01', { 'حالة الإنتاج': null }) });
  assert.ok(has(p, 'no production status'));
  const q = check({ registry: reg('MOB-01', { 'حالة الإنتاج': 'ربما' }) });
  assert.ok(has(q, 'invalid production status'));
});

test('requirement, decision and risk need a phase', () => {
  for (const id of ['REQ-0001', 'DEC-01', 'RISK-01']) {
    const noPhase = `### ${id}: x\n- الحالة: مفتوحة ومؤكدة\n`;
    const p = checkItems({
      registry: id.startsWith('RISK') ? parseItems(noPhase) : [],
      requirements: id.startsWith('REQ') ? parseItems(noPhase) : [],
      decisions: id.startsWith('DEC') ? parseItems(noPhase) : [],
      sourceIds: new Set(),
    });
    assert.ok(has(p, 'no phase'), id);
  }
});

test('phase must be a known code', () => {
  const p = check({ registry: reg('MOB-01', { 'المرحلة': 'P-FOO' }) });
  assert.ok(has(p, 'unknown phase P-FOO'));
});

test('old decision not mapped fails', () => {
  const p = check({
    decisions: dec('DEC-01', { 'كان': 'ق-8' }),
    sourceIds: ['ق-7', 'ق-8'],
  });
  assert.ok(has(p, 'old decision ق-7 not mapped'));
  assert.ok(!has(p, 'old decision ق-8 not mapped'));
});

test('old decision A-number mapped passes', () => {
  const p = check({
    decisions: dec('DEC-02', { 'كان': 'A1، ق-3' }),
    sourceIds: ['A1', 'ق-3'],
  });
  assert.deepEqual(p, []);
});

test('audit risk without RISK item pointing at it fails', () => {
  const none = check({ sourceIds: ['R16-01'] });
  assert.ok(has(none, 'missing risk R16-01'));
  const ok = check({
    registry: reg('RISK-01', { 'المصدر': 'audit-report-2026-11-29.html R16-01', 'المرحلة': 'P-LIVE' }),
    sourceIds: ['R16-01'],
  });
  assert.deepEqual(ok, []);
});

test('sources leak check', () => {
  const dir = tmp();
  put(dir, 'a.txt', `server at ${IP1} here\n`);
  put(dir, 'b.txt', `mail ${MAIL} now\n`);
  put(dir, 'c.txt', `call ${PH1} now\n`);
  const p = scanSources(dir);
  assert.equal(p.length, 3);
  assert.ok(p.some((m) => m.includes('a.txt') && m.includes('ip')));
  assert.ok(p.some((m) => m.includes('b.txt') && m.includes('email')));
  assert.ok(p.some((m) => m.includes('c.txt') && m.includes('phone')));
});

test('redacted sources pass', () => {
  const dir = tmp();
  put(dir, 'a.txt', 'server at [ip] mail [email] call [phone]\n');
  assert.deepEqual(scanSources(dir), []);
});

test('version numbers are not flagged', () => {
  const dir = tmp();
  put(dir, 'v.txt', 'built v1.2.3.4\nversion 1.2.3.4\n"version": "5.6.7.8"\n');
  assert.deepEqual(scanSources(dir), []);
});

test('aws account id is flagged', () => {
  const dir = tmp();
  put(dir, 'arn.txt', `role arn:aws:iam::${ACC}:role/x\n`);
  put(dir, 'acc.txt', `account id: ${ACC2}\n`);
  const p = scanSources(dir);
  assert.equal(p.length, 2);
  assert.ok(p.every((m) => m.includes('aws account')));
});

test('scan recurses and reports binary files as not scanned', () => {
  const dir = tmp();
  put(dir, 'deep/er/x.txt', `${IP3}\n`);
  fs.writeFileSync(path.join(dir, 'bin.dat'), Buffer.from([0, 1, 2, 0, 49, 48, 46, 49, 46, 50, 46, 51]));
  const p = scanSources(dir);
  assert.equal(p.length, 2);
  assert.ok(p.some((m) => m.includes('x.txt') && m.includes('ip address')));
  assert.ok(p.some((m) => m.includes('bin.dat') && m.includes('not scanned')));
});

test('scan of a missing directory is empty', () => {
  assert.deepEqual(scanSources(path.join(tmp(), 'nope')), []);
});

test('collectSourceIds reads the six sources', () => {
  const dir = tmp();
  put(dir, 'sources/agent-reports/a.txt', '| SEC-1 | title |\n| MONEY-3 | t |\nnot a row\n');
  put(dir, 'plans/2026-11-30-phase-0-design.md', '| NEW-101 | a |\n| UI-7 | b |\n### NEW-205: c\n');
  put(dir, 'evidence/archive-open-ids/result.txt', 'RA-MO-345\nRA-BE-53\nJ2-08\nQ-24\n');
  put(dir, 'evidence/owner-requirements/ids.txt', 'REQ-0001\nREQ-0002\n');
  put(dir, 'sources/master-plan-draft-2026-11-30.txt', 'القرار ق-7 والتعديل A2 وق-12\n');
  put(dir, 'sources/audit-report-2026-11-29.html', realSection16());
  const { ids, problems } = collectSources(dir);
  for (const id of [
    'SEC-01', 'MONEY-03', 'NEW-101', 'NEW-205', 'UI-07', 'RA-MO-345', 'RA-BE-53', 'J2-08', 'Q-24',
    'REQ-0001', 'REQ-0002', 'ق-7', 'ق-12', 'A2', 'R16-01', 'R16-05',
  ]) {
    assert.ok(ids.has(id), `missing ${id}`);
  }
  assert.ok(!ids.has('R16-06'), 'header row must not count as a risk');
  assert.deepEqual(problems, []);
  assert.equal(collectSourceIds(dir).size, ids.size);
});

function realSection16() {
  return fs.readFileSync(path.join(here, 'fixtures/audit-section-16.html'), 'utf8');
}

test('real section 16 fixture gives five risks', () => {
  const dir = tmp();
  put(dir, 'sources/audit-report-2026-11-29.html', '<details><summary><span class="num">١٥</span> x</summary><table><tr><td>a</td></tr></table></details>' + realSection16());
  const risks = [...collectSourceIds(dir)].filter((i) => i.startsWith('R16-'));
  assert.deepEqual(risks, ['R16-01', 'R16-02', 'R16-03', 'R16-04', 'R16-05']);
});

test('audit file with zero risks is a problem', () => {
  const dir = tmp();
  put(dir, 'sources/audit-report-2026-11-29.html', '<details><summary><span class="num">١٥</span> x</summary></details>');
  const { problems } = collectSources(dir);
  assert.ok(has(problems, 'audit-report-2026-11-29.html'));
});

test('a present source that yields zero ids is a problem', () => {
  const dir = tmp();
  put(dir, 'sources/agent-reports/a.txt', 'nothing here\n');
  put(dir, 'plans/2026-11-30-phase-0-design.md', 'no ids\n');
  put(dir, 'evidence/archive-open-ids/result.txt', '\n');
  put(dir, 'evidence/owner-requirements/ids.txt', '\n');
  put(dir, 'sources/master-plan-draft-2026-11-30.txt', 'no decisions\n');
  const { problems } = collectSources(dir);
  for (const f of ['a.txt', 'phase-0-design.md', 'result.txt', 'ids.txt', 'master-plan-draft']) {
    assert.ok(has(problems, f), f);
  }
});

test('agent report rows: indented, bold, backticked, numbered first cell', () => {
  const dir = tmp();
  put(
    dir,
    'sources/agent-reports/a.txt',
    '  | REL-01 | WhatsApp |\n| **SEC-14** | x |\n| `SEC-15` | x |\n| 3 | SEC-16 | x |\n',
  );
  const { ids, problems } = collectSources(dir);
  for (const id of ['REL-01', 'SEC-14', 'SEC-15', 'SEC-16']) assert.ok(ids.has(id), id);
  assert.deepEqual(problems, []);
});

test('agent report row split across lines is a problem', () => {
  const dir = tmp();
  put(dir, 'sources/agent-reports/a.txt', '| SEC-1 | ok |\n|\nSEC-17 | t |\n');
  const { problems } = collectSources(dir);
  assert.ok(has(problems, 'split row'));
});

test('agent report row with an uncaptured audit id is a problem; prose references are not', () => {
  const dir = tmp();
  put(dir, 'sources/agent-reports/a.txt', '| SEC-1 | ok |\n| SEC-18 see also | t |\n| MOB-01 | refers to RA-BE-53, D127, Q-7 |\nprose mentions SEC-99\n');
  const { ids, problems } = collectSources(dir);
  assert.ok(has(problems, 'not captured'));
  assert.equal(problems.length, 1);
  assert.ok(!ids.has('RA-BE-53'));
});

test('old decisions with Arabic-Indic digits and dash variants', () => {
  const dir = tmp();
  put(dir, 'sources/master-plan-draft-2026-11-30.txt', 'ق-٧ و ق–8 و ق—09 وق-12\n');
  const { ids } = collectSources(dir);
  for (const id of ['ق-7', 'ق-8', 'ق-9', 'ق-12']) assert.ok(ids.has(id), id);
});

test('malformed headings are reported', () => {
  const { items, problems } = parseItemsDetailed('### NEW-301 — عنوان\n- الحالة: مفتوحة ومؤكدة\n', 'f.md');
  assert.equal(items.length, 0);
  assert.ok(has(problems, 'malformed heading'));
  const q = parseItemsDetailed('### NEW-302: x\n- الحالة: مفتوحة ومؤكدة\n#### NEW-303: y\n- المرحلة: P-MOB\n', 'f.md');
  assert.ok(has(q.problems, 'malformed heading'));
  assert.equal(q.items.length, 1);
  assert.equal(q.items[0].fields['المرحلة'], undefined, 'fields must not leak into the previous item');
});

test('any heading resets the current item', () => {
  const { items } = parseItemsDetailed('### NEW-302: x\n- الحالة: مفتوحة ومؤكدة\n## قسم\n- المرحلة: P-MOB\n', 'f.md');
  assert.equal(items[0].fields['المرحلة'], undefined);
});

test('repeated field label is reported', () => {
  const { problems } = parseItemsDetailed('### MOB-01: x\n- الحالة: مفتوحة ومؤكدة\n- الحالة: مكررة\n', 'f.md');
  assert.ok(has(problems, 'repeated field الحالة'));
});

test('loadClosure carries parse and source problems into checkItems', () => {
  const dir = tmp();
  put(dir, 'registry/a.md', '### NEW-301 — عنوان\n');
  const c = loadClosure(dir);
  assert.ok(has(checkItems(c), 'malformed heading'));
});

test('duplicate pointing at itself or in a cycle fails', () => {
  const self = check({ registry: reg('MOB-01', { 'الحالة': 'مكررة', 'مكرر من': 'MOB-01' }) });
  assert.ok(has(self, 'duplicate of itself'));
  const cyc = check({
    registry:
      reg('MOB-01', { 'الحالة': 'مكررة', 'مكرر من': 'MOB-02' }) + '\n' +
      reg('MOB-02', { 'الحالة': 'مكررة', 'مكرر من': 'MOB-01' }),
  });
  assert.ok(has(cyc, 'MOB-01: duplicate cycle'));
  assert.ok(has(cyc, 'MOB-02: duplicate cycle'));
  const chain = check({
    registry:
      reg('MOB-01') + '\n' +
      reg('MOB-02', { 'الحالة': 'مكررة', 'مكرر من': 'MOB-01' }) + '\n' +
      reg('MOB-03', { 'الحالة': 'مكررة', 'مكرر من': 'MOB-02' }),
  });
  assert.deepEqual(chain, []);
});

test('risk items obey the registry rules', () => {
  const noProd = check({ registry: reg('RISK-01', { 'حالة الإنتاج': null }) });
  assert.ok(has(noProd, 'RISK-01: no production status'));
  const noEv = check({
    registry: reg('RISK-01', { 'الحالة': 'أُصلحت وتحقق إصلاحها', 'حالة الإنتاج': 'مُصلحة في الإنتاج', 'الدليل': 'نجح' }),
  });
  assert.ok(has(noEv, 'RISK-01: evidence needs commit and date'));
  const noProof = check({ registry: reg('RISK-01', { 'إثبات الإغلاق': null }) });
  assert.ok(has(noProof, 'RISK-01: no proof'));
});

function reqItem(over = {}) {
  const base = { 'التاريخ': '2026-11-01', 'حالة المتطلب': 'قائم', 'الحكم': 'يعمل ومثبت', 'المرحلة': 'P-MOB' };
  const f = { ...base, ...over };
  let md = '### REQ-0001: x\n';
  for (const [k, v] of Object.entries(f)) if (v !== null) md += `- ${k}: ${v}\n`;
  return md;
}

test('requirement items need their three lines and valid values', () => {
  assert.deepEqual(check({ requirements: reqItem() }), []);
  assert.ok(has(check({ requirements: reqItem({ 'التاريخ': null }) }), 'missing field التاريخ'));
  assert.ok(has(check({ requirements: reqItem({ 'حالة المتطلب': null }) }), 'missing field حالة المتطلب'));
  assert.ok(has(check({ requirements: reqItem({ 'الحكم': null }) }), 'missing field الحكم'));
  assert.ok(has(check({ requirements: reqItem({ 'حالة المتطلب': 'ما' }) }), 'invalid requirement state'));
  assert.ok(has(check({ requirements: reqItem({ 'الحكم': 'ما' }) }), 'invalid verdict'));
  assert.ok(has(check({ requirements: reqItem({ 'المرحلة': null }) }), 'no phase'));
});

test('commit and date rule applies to any item kind', () => {
  const p = check({ requirements: reqItem({ 'الحالة': 'أُصلحت وتحقق إصلاحها', 'الدليل': 'نجح' }) });
  assert.ok(has(p, 'REQ-0001: evidence needs commit and date'));
});

function dec(id, over = {}) {
  const base = {
    'كان': 'ق-8',
    'المرحلة': 'P-DEC',
    'المشكلة': 'م',
    'الدليل': 'د',
    'الخيارات': 'خ',
    'التوصية': 'ت',
    'الرأي المستقل': 'ر',
  };
  const f = { ...base, ...over };
  let md = `### ${id}: x\n`;
  for (const [k, v] of Object.entries(f)) if (v !== null) md += `- ${k}: ${v}\n`;
  return md;
}

test('decision items need their required lines', () => {
  assert.deepEqual(check({ decisions: dec('DEC-01') }), []);
  assert.deepEqual(check({ decisions: dec('DEC-01', { 'الخلاف': 'ف' }) }), []);
  for (const k of ['كان', 'المشكلة', 'الدليل', 'الخيارات', 'التوصية']) {
    assert.ok(has(check({ decisions: dec('DEC-01', { [k]: null }) }), `missing field ${k}`), k);
  }
  assert.ok(has(check({ decisions: dec('DEC-01', { 'المرحلة': null }) }), 'no phase'));
  assert.ok(has(check({ decisions: dec('DEC-01', { 'المرحلة': 'P-X' }) }), 'unknown phase P-X'));
});

// ---------- fix round X3: gaps the final Phase 0 review found (th4) ----------

test('a RISK item needs a phase whatever its status (spec 0.8)', () => {
  const closed = {
    'الحالة': 'أُصلحت وتحقق إصلاحها',
    'حالة الإنتاج': 'مُصلحة في الإنتاج',
    'الدليل': 'نجح 2026-11-30 abcdef1',
    'المرحلة': null,
  };
  assert.ok(has(check({ registry: reg('RISK-01', closed) }), 'RISK-01: no phase'));
  assert.ok(has(check({ registry: reg('RISK-01', { 'المرحلة': null }) }), 'RISK-01: no phase'));
  assert.ok(!has(check({ registry: reg('RISK-01', { ...closed, 'المرحلة': 'P-LIVE' }) }), 'no phase'));
  // a closed non-risk item still needs no phase
  assert.ok(!has(check({ registry: reg('MOB-01', closed) }), 'no phase'));
});

test('a decision needs a non-empty independent-opinion line', () => {
  assert.ok(has(check({ decisions: dec('DEC-01', { 'الرأي المستقل': null }) }), 'DEC-01: missing field الرأي المستقل'));
  assert.ok(has(check({ decisions: dec('DEC-01', { 'الرأي المستقل': '' }) }), 'DEC-01: missing field الرأي المستقل'));
  assert.ok(!has(check({ decisions: dec('DEC-01', { 'الرأي المستقل': 'ر' }) }), 'الرأي المستقل'));
});

test('an evidence path cited by an item must exist', () => {
  const checkWith = (over, exists) =>
    checkItems({ registry: parseItems(reg('MOB-01', over)), evidenceExists: exists });
  const cite = { 'الدليل': 'القياس في `docs/closure/evidence/MOB-01/measure.txt` وكذلك docs/closure/evidence/MOB-01/now/' };
  const seen = [];
  const none = checkWith(cite, (p) => {
    seen.push(p);
    return false;
  });
  assert.ok(has(none, 'MOB-01: evidence path docs/closure/evidence/MOB-01/measure.txt not found'));
  assert.ok(has(none, 'MOB-01: evidence path docs/closure/evidence/MOB-01/now not found'));
  assert.deepEqual(seen, ['docs/closure/evidence/MOB-01/measure.txt', 'docs/closure/evidence/MOB-01/now']);
  assert.deepEqual(checkWith(cite, () => true), []);
  // an item that cites nothing is untouched, and no callback means no path check
  assert.deepEqual(checkWith({}, () => false), []);
  assert.deepEqual(checkWith(cite, undefined), []);
});

test('a cited evidence path may end in a * pattern; pathExists matches it against the folder', () => {
  assert.deepEqual(evidencePaths('الحفظ docs/closure/evidence/X-1/plant-*/ وملف evidence/X-1/a.txt.'), [
    'docs/closure/evidence/X-1/plant-*',
    'docs/closure/evidence/X-1/a.txt',
  ]);
  const repo = tmp();
  put(repo, 'docs/closure/evidence/X-1/plant-a/command.txt', 'x');
  assert.ok(pathExists(repo, 'docs/closure/evidence/X-1/plant-*'));
  assert.ok(pathExists(repo, 'docs/closure/evidence/X-1/plant-a/command.txt'));
  assert.ok(!pathExists(repo, 'docs/closure/evidence/X-1/other-*'));
  assert.ok(!pathExists(repo, 'docs/closure/evidence/X-1/gone.txt'));
});

test('leak scan: ip after @, spaced and dashed phones, bare country code', () => {
  const dir = tmp();
  put(dir, 'a.txt', `ssh ubuntu@${IP2}\n`);
  put(dir, 'b.txt', `call ${PH2}\n`);
  put(dir, 'c.txt', `call ${PH3}\n`);
  put(dir, 'd.txt', `call ${PH4}\n`);
  put(dir, 'e.txt', `call ${PH5}\n`);
  const p = scanSources(dir);
  for (const f of ['a.txt', 'b.txt', 'c.txt', 'd.txt', 'e.txt']) assert.ok(p.some((m) => m.startsWith(f)), f);
});

test('leak scan: ordinary numbers are not phones', () => {
  const dir = tmp();
  put(dir, 'a.txt', 'amount 9671234500 and 1967 and 2026-11-30 and 96712\n');
  assert.deepEqual(scanSources(dir), []);
});

test('leak scan decodes UTF-16 files', () => {
  const dir = tmp();
  fs.writeFileSync(path.join(dir, 'u16.txt'), Buffer.concat([Buffer.from([0xff, 0xfe]), Buffer.from(`server ${IP1}\n`, 'utf16le')]));
  const p = scanSources(dir);
  assert.equal(p.length, 1);
  assert.ok(p[0].includes('ip address'));
});

test('leak scan reports a non-image binary as not scanned', () => {
  const dir = tmp();
  fs.writeFileSync(path.join(dir, 'bin.dat'), Buffer.from([0, 1, 2, 0, 3]));
  fs.writeFileSync(path.join(dir, 'pic.png'), Buffer.from([0x89, 0x50, 0, 0]));
  const p = scanSources(dir);
  assert.equal(p.length, 1);
  assert.ok(p[0].includes('bin.dat') && p[0].includes('not scanned'));
});

test('collectSourceIds on an empty directory is empty', () => {
  assert.equal(collectSourceIds(tmp()).size, 0);
});

test('loadClosure reads part files, index and decisions; missing is a warning', () => {
  const dir = tmp();
  put(dir, 'registry/mobile.md', reg('MOB-01'));
  put(dir, 'registry/risk.md', '### RISK-01: x\n- المرحلة: P-LIVE\n');
  put(dir, 'REGISTRY.md', '### SEC-01: x\n');
  put(dir, 'requirements/a.md', '### REQ-0001: x\n- المرحلة: P-MOB\n');
  put(dir, 'DECISIONS_PENDING.md', '### DEC-01: x\n- المرحلة: P-DEC\n');
  const c = loadClosure(dir);
  assert.deepEqual(c.registry.map((i) => i.id).sort(), ['MOB-01', 'RISK-01', 'SEC-01']);
  assert.deepEqual(c.requirements.map((i) => i.id), ['REQ-0001']);
  assert.deepEqual(c.decisions.map((i) => i.id), ['DEC-01']);
  assert.ok(c.missing.includes('REQUIREMENTS.md'));
});

test('loadClosure on an empty dir lists everything missing', () => {
  const c = loadClosure(tmp());
  assert.equal(c.registry.length, 0);
  assert.ok(c.missing.length >= 10);
  assert.ok(c.missing.includes('DECISIONS_PENDING.md'));
});

// ---------- Task 2b ----------

test('severity must be one of the scale', () => {
  for (const s of ['حرجة', 'عالية', 'متوسطة', 'منخفضة']) assert.deepEqual(check({ registry: reg('MOB-01', { 'الخطورة': s }) }), [], s);
  assert.ok(has(check({ registry: reg('MOB-01', { 'الخطورة': 'خطيرة' }) }), 'MOB-01: invalid severity خطيرة'));
  assert.ok(has(check({ registry: reg('MOB-01', { 'الخطورة': null }) }), 'MOB-01: missing field الخطورة'));
  assert.ok(has(check({ registry: reg('RISK-01', { 'الخطورة': null }) }), 'RISK-01: missing field الخطورة'));
});

test('undecided severity only while the item is unverified', () => {
  const unk = { 'الحالة': 'لم يُتحقق منها', 'حالة الإنتاج': 'لم يُتحقق منها', 'الخطورة': 'غير محددة بعد' };
  assert.deepEqual(check({ registry: reg('MOB-01', unk) }), []);
  assert.ok(has(check({ registry: reg('MOB-01', { 'الخطورة': 'غير محددة بعد' }) }), 'MOB-01: severity must be set once verified'));
  const fixed = { 'الحالة': 'أُصلحت وتحقق إصلاحها', 'حالة الإنتاج': 'مُصلحة في الإنتاج', 'الدليل': 'x (91390f802, 2026-11-30)', 'الخطورة': 'غير محددة بعد' };
  assert.ok(has(check({ registry: reg('MOB-01', fixed) }), 'severity must be set once verified'));
});

test('core fields are required on registry and risk items', () => {
  for (const k of ['الجزء', 'المصدر', 'الملفات', 'السبب الجذري', 'الحل الجذري']) {
    assert.ok(has(check({ registry: reg('MOB-01', { [k]: null }) }), `MOB-01: missing field ${k}`), k);
    assert.ok(has(check({ registry: reg('RISK-01', { [k]: '' }) }), `RISK-01: missing field ${k}`), `${k} empty`);
  }
  assert.deepEqual(check({ registry: reg('MOB-01', { 'السبب الجذري': 'غير مذكور في المصدر', 'الحل الجذري': 'غير مذكور في المصدر' }) }), []);
});

test('scanClosure scans every text file but not tools/fixtures', () => {
  const dir = tmp();
  put(dir, 'registry/a.md', `host ${IP1}\n`);
  put(dir, 'REGISTRY.md', `mail ${MAIL}\n`);
  put(dir, 'requirements/r.md', `call ${PH1}\n`);
  put(dir, 'README.md', 'clean\n');
  put(dir, 'tools/fixtures/leak.txt', `host ${IP2}\n`);
  const p = scanClosure(dir);
  assert.equal(p.length, 3, p.join('|'));
  assert.ok(p.some((m) => m.startsWith('registry/a.md:1') && m.includes('ip')));
  assert.ok(p.some((m) => m.startsWith('REGISTRY.md:1') && m.includes('email')));
  assert.ok(p.some((m) => m.startsWith('requirements/r.md:1') && m.includes('phone')));
});

test('a source whose ids all repeat an earlier source is not reported as empty', () => {
  const dir = tmp();
  put(dir, 'sources/agent-reports/a.txt', '| SEC-1 | t |\n');
  put(dir, 'sources/agent-reports/b.txt', '| SEC-1 | t |\n');
  const { problems } = collectSources(dir);
  assert.deepEqual(problems, []);
  put(dir, 'sources/agent-reports/c.txt', 'nothing\n');
  assert.ok(has(collectSources(dir).problems, 'c.txt'));
});

test('NEW and UI ids are collected from plans, new.md and headings of any part', () => {
  const dir = tmp();
  put(dir, 'plans/p1.md', '| NEW-401 | x |\n');
  put(dir, 'plans/p2.md', '| UI-9 | x |\n');
  put(dir, 'registry/new.md', '### NEW-402: x\n');
  put(dir, 'registry/mob.md', '### NEW-403: y\n\nrefers NEW-402 again\n');
  const { ids } = collectSources(dir);
  for (const id of ['NEW-401', 'UI-09', 'NEW-402', 'NEW-403']) assert.ok(ids.has(id), id);
});

test('NEW and UI ids count only where defined, not when mentioned in prose', () => {
  const dir = tmp();
  put(dir, 'plans/p1.md', '- task 5: from `NEW-101`.\nsee NEW-102 here\n');
  put(dir, 'plans/p2.md', '| NEW-12 | title |\n| **UI-3** | t |\n**NEW-13: bold definition.**\n');
  put(dir, 'registry/mob.md', '### NEW-14: y\n\nrefers NEW-103 again\n');
  const { ids } = collectSources(dir);
  for (const id of ['NEW-12', 'UI-03', 'NEW-13', 'NEW-14']) assert.ok(ids.has(id), id);
  for (const id of ['NEW-101', 'NEW-102', 'NEW-103']) assert.ok(!ids.has(id), id);
});

test('a NEW id defined only in a plan and absent from the registry is missing', () => {
  const dir = tmp();
  put(dir, 'plans/p.md', '| NEW-77 | x |\n');
  put(dir, 'registry/mob.md', reg('MOB-01'));
  assert.ok(has(checkItems(loadClosure(dir)), 'missing NEW-77'));
});

test('gitHas reports an unknown commit as not found', () => {
  assert.equal(gitHas(here)('0000000'), false);
});

test('CLI runs every requested mode and merges the problems', () => {
  const dir = tmp();
  put(dir, 'registry/mob.md', reg('MOB-01', {
    'الحالة': 'أُصلحت وتحقق إصلاحها', 'حالة الإنتاج': 'مُصلحة في الإنتاج', 'الدليل': 'x (abcdef1, 2026-11-30)',
  }));
  put(dir, 'sources/leak.txt', `host ${IP1}\n`);
  const r = spawnSync(process.execPath, [path.join(here, 'registry-check.mjs'), '--dir', dir, '--verify-commits', '--sources', '--recheck-archive'], { encoding: 'utf8' });
  assert.equal(r.status, 1);
  assert.ok(r.stderr.includes('MOB-01: commit abcdef1 not found'), r.stderr);
  assert.ok(r.stderr.includes('sources/leak.txt:1: ip address'), r.stderr);
  assert.ok(r.stderr.includes('not reproducible'), r.stderr);
});

test('recheckArchive names the missing interpreter', () => {
  const dir = archiveDir('s\n', 'Q-1\n');
  const p = recheckArchive(dir, { run: () => ({ status: null, stdout: '', error: 'python not found' }) });
  assert.ok(has(p, 'not reproducible: python not found'));
  const q = recheckArchive(dir, { run: () => ({ status: 0, stdout: 'Q-1\n', interpreter: 'python3' }) });
  assert.deepEqual(q, []);
});

test('commit token needs a hex letter; decimal numbers are not commits', () => {
  assert.deepEqual(commitTokens('2026-11-30 1234567'), []);
  assert.deepEqual(commitTokens('x (91390f802, 2026-11-30)'), ['91390f802']);
  const bad = check({ registry: reg('MOB-01', { 'الحالة': 'أُصلحت وتحقق إصلاحها', 'حالة الإنتاج': 'مُصلحة في الإنتاج', 'الدليل': 'commit 1234567 on 2026-11-30' }) });
  assert.ok(has(bad, 'MOB-01: evidence needs commit and date'));
});

test('verifyCommits reports a commit git does not know', () => {
  const items = parseItems(reg('MOB-01', { 'الحالة': 'أُصلحت وتحقق إصلاحها', 'حالة الإنتاج': 'مُصلحة في الإنتاج', 'الدليل': 'x (91390f802, abcdef1, 2026-11-30)' }));
  const asked = [];
  const p = verifyCommits(items, { exists: (sha) => { asked.push(sha); return sha === '91390f802'; } });
  assert.deepEqual(asked, ['91390f802', 'abcdef1']);
  assert.deepEqual(p, ['MOB-01: commit abcdef1 not found']);
});

test('normalizeId strips excess leading zeros of audit ids only', () => {
  assert.equal(normalizeId('SEC-001'), 'SEC-01');
  assert.equal(normalizeId('SEC-0014'), 'SEC-14');
  assert.equal(normalizeId('NEW-101'), 'NEW-101');
  assert.equal(normalizeId('REQ-0001'), 'REQ-0001');
});

function archiveDir(script, result, header = '') {
  const dir = tmp();
  put(dir, 'evidence/archive-open-ids/command.txt', `# note\n${header}# ---- archive_open.py ----\n${script}`);
  put(dir, 'evidence/archive-open-ids/result.txt', result);
  return dir;
}

test('recheckArchive passes when the stored script reproduces result.txt', () => {
  const dir = archiveDir('print("x")\n', 'Q-1\nQ-2\n');
  const run = (script) => {
    assert.ok(fs.readFileSync(script, 'utf8').includes('print("x")'));
    return { status: 0, stdout: 'Q-1\r\nQ-2\r\n' };
  };
  assert.deepEqual(recheckArchive(dir, { run }), []);
});

test('recheckArchive accepts the ids the ruling adds by hand', () => {
  const dir = archiveDir('s\n', 'Q-1\nQ-57\nQ-61\n', '# Ruling (controller): Q-57, Q-61 have no status column and are added as open\n');
  assert.deepEqual(recheckArchive(dir, { run: () => ({ status: 0, stdout: 'Q-1\n' }) }), []);
});

test('recheckArchive diffs output and result.txt', () => {
  const dir = archiveDir('s\n', 'Q-1\nQ-3\n');
  const p = recheckArchive(dir, { run: () => ({ status: 0, stdout: 'Q-1\nQ-2\n' }) });
  assert.ok(has(p, 'only in script output: Q-2'));
  assert.ok(has(p, 'only in result.txt: Q-3'));
});

// ---------- Task 4b: the stored archive script itself (evidence/archive-open-ids/command.txt), run by recheckArchive ----------

// A copy of the repository layout: the real command.txt, an archive made of `archiveMd`, and result.txt = the expected open ids.
function archiveRepo(archiveMd, expectedOpen) {
  const root = tmp();
  const cmd = fs.readFileSync(path.join(here, '..', 'evidence', 'archive-open-ids', 'command.txt'), 'utf8');
  put(root, 'docs/closure/evidence/archive-open-ids/command.txt', cmd);
  put(root, 'docs/archive/AUDIT.md', archiveMd);
  put(root, 'docs/closure/evidence/archive-open-ids/result.txt', expectedOpen.join('\n') + '\n');
  return path.join(root, 'docs', 'closure');
}

// the controller's ruling adds these whatever the archive holds
const RULED_OPEN = ['Q-57', 'Q-61', 'Q-63', 'Q-65', 'Q-68'];

test('archive script: a closed verdict that names a remainder is open, in every phrasing found in the archive', () => {
  const md = fs.readFileSync(path.join(here, 'fixtures/archive-remainders.md'), 'utf8');
  const expected = [
    // «المتبقي (لرشاد)», «لم تُبنَ», «لم يُلمس», «بلا اختبار», «لم يُشغَّل على جوال», «بصراحة… ما زال», «قرار رشاد»,
    // «الباقي 4 … تُرقّى», «لم يُضف», «تنتظر إعادة الرسم», «قرار منتج لم أخترعه»
    'RA-FX-01', 'RA-FX-02', 'RA-FX-03', 'RA-FX-04', 'RA-FX-05', 'RA-FX-06', 'RA-FX-07', 'RA-FX-08', 'RA-FX-09', 'RA-FX-10', 'RA-FX-11',
    'RA-FX-12', // a marker nobody has reviewed keeps the row open (fail closed), even when it only quotes the screen
    'RA-FX-15', // the second of two rows pasted on one line
    'Q-901', // a decided question with no status column, read by its verdict: «يبقى لرشاد …»
    'Q-903', // a question no table classifies and no reviewed list names
    'RA-FX-21', // a «ما صار» fix row whose text says the picture is not drawn yet
    'RA-FX-30', // an id written only in prose
    ...RULED_OPEN,
  ];
  // closed: RA-FX-13 (plain fix), RA-FX-14 (its own status, not its neighbour's), Q-40 (an open question the ruling routes
  // to the requirements matrix), Q-902 (decided and done; the options before the verdict are not read), RA-FX-20 (a fix row)
  assert.deepEqual(recheckArchive(archiveRepo(md, expected)), []);
});

test('archive script: a reviewed exemption holds only for the exact text that was reviewed', () => {
  const real = fs.readFileSync(path.join(here, '..', '..', 'archive', 'RELEASE_AUDIT.md'), 'utf8')
    .split(/\r?\n/).find((l) => l.startsWith('| RA-MO-185 |'));
  assert.ok(real, 'the archive holds the RA-MO-185 row');
  const md = '| المعرّف | الدرجة | البُعد | المشكلة | الحال |\n|---|---|---|---|---|\n' + real + '\n'
    + '| RA-AD-03 | مانع | وظيفة | نسخة معدّلة | **أُصلحت**: «فعّل» ينتظر أول يوم، بنص غير نص الأرشيف |\n';
  // RA-MO-185 («مهام مفتوحة» quotes the screen) was judged descriptive and stays closed; RA-AD-03 was judged on other text
  assert.deepEqual(recheckArchive(archiveRepo(md, ['RA-AD-03', ...RULED_OPEN])), []);
});

test('recheckArchive says when the stored script is not reproducible', () => {
  const dir = tmp();
  put(dir, 'evidence/archive-open-ids/command.txt', 'just prose, no script\n');
  put(dir, 'evidence/archive-open-ids/result.txt', 'Q-1\n');
  assert.ok(has(recheckArchive(dir, { run: () => ({ status: 0, stdout: '' }) }), 'not reproducible'));
  const d2 = archiveDir('s\n', 'Q-1\n');
  assert.ok(has(recheckArchive(d2, { run: () => ({ status: 1, stdout: '', error: 'boom' }) }), 'not reproducible'));
  assert.ok(has(recheckArchive(tmp(), { run: () => ({ status: 0, stdout: '' }) }), 'not reproducible'));
});
