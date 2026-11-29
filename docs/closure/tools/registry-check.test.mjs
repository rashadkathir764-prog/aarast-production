import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  parseItems,
  normalizeId,
  checkItems,
  scanSources,
  collectSourceIds,
  loadClosure,
} from './registry-check.mjs';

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
    decisions: '### DEC-01: x\n- كان: ق-8\n- المرحلة: P-DEC\n',
    sourceIds: ['ق-7', 'ق-8'],
  });
  assert.ok(has(p, 'old decision ق-7 not mapped'));
  assert.ok(!has(p, 'old decision ق-8 not mapped'));
});

test('old decision A-number mapped passes', () => {
  const p = check({
    decisions: '### DEC-02: x\n- كان: A1، ق-3\n- المرحلة: P-DEC\n',
    sourceIds: ['A1', 'ق-3'],
  });
  assert.deepEqual(p, []);
});

test('audit risk without RISK item pointing at it fails', () => {
  const none = check({ sourceIds: ['R16-01'] });
  assert.ok(has(none, 'missing risk R16-01'));
  const ok = check({
    registry: '### RISK-01: x\n- المصدر: audit-report-2026-11-29.html R16-01\n- المرحلة: P-LIVE\n',
    sourceIds: ['R16-01'],
  });
  assert.deepEqual(ok, []);
});

test('sources leak check', () => {
  const dir = tmp();
  put(dir, 'a.txt', 'server at 10.1.2.3 here\n');
  put(dir, 'b.txt', 'mail a@b.com now\n');
  put(dir, 'c.txt', 'call +967771234567 now\n');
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
  put(dir, 'v.txt', 'built v1.2.3.4\npkg@1.2.3.4\nversion 1.2.3.4\n"version": "5.6.7.8"\n');
  assert.deepEqual(scanSources(dir), []);
});

test('aws account id is flagged', () => {
  const dir = tmp();
  put(dir, 'arn.txt', 'role arn:aws:iam::123456789012:role/x\n');
  put(dir, 'acc.txt', 'account id: 210987654321\n');
  const p = scanSources(dir);
  assert.equal(p.length, 2);
  assert.ok(p.every((m) => m.includes('aws account')));
});

test('scan recurses and skips binary files', () => {
  const dir = tmp();
  put(dir, 'deep/er/x.txt', '10.9.8.7\n');
  fs.writeFileSync(path.join(dir, 'bin.dat'), Buffer.from([0, 1, 2, 0, 49, 48, 46, 49, 46, 50, 46, 51]));
  const p = scanSources(dir);
  assert.equal(p.length, 1);
  assert.ok(p[0].includes('x.txt'));
});

test('scan of a missing directory is empty', () => {
  assert.deepEqual(scanSources(path.join(tmp(), 'nope')), []);
});

test('collectSourceIds reads the six sources', () => {
  const dir = tmp();
  put(dir, 'sources/agent-reports/a.txt', '| SEC-1 | title |\n| MONEY-3 | t |\nnot a row\n');
  put(dir, 'plans/2026-11-30-phase-0-design.md', 'see NEW-101 and UI-7 and NEW-205\n');
  put(dir, 'evidence/archive-open-ids/result.txt', 'RA-MO-345\nRA-BE-53\nJ2-08\nQ-24\n');
  put(dir, 'evidence/owner-requirements/ids.txt', 'REQ-0001\nREQ-0002\n');
  put(dir, 'sources/master-plan-draft-2026-11-30.txt', 'القرار ق-7 والتعديل A2 وق-12\n');
  put(
    dir,
    'sources/audit-report-2026-11-29.html',
    '<h2>15. x</h2><ul><li>no</li></ul><h2>16. المخاطر</h2><ul><li>risk one</li><li>risk two</li></ul><h2>17. y</h2><ul><li>no</li></ul>',
  );
  const ids = collectSourceIds(dir);
  for (const id of [
    'SEC-01', 'MONEY-03', 'NEW-101', 'NEW-205', 'UI-07', 'RA-MO-345', 'RA-BE-53', 'J2-08', 'Q-24',
    'REQ-0001', 'REQ-0002', 'ق-7', 'ق-12', 'A2', 'R16-01', 'R16-02',
  ]) {
    assert.ok(ids.has(id), `missing ${id}`);
  }
  assert.ok(!ids.has('R16-03'));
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
