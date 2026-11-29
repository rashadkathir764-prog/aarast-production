#!/usr/bin/env node
// Closure registry checker. Node built-ins only.
//   node registry-check.mjs                 check the registry, requirements and decisions
//   node registry-check.mjs --require-all   a missing expected input is a failure
//   node registry-check.mjs --sources       scan sources/ and evidence/ for leaked personal data
//   --dir <closureDir>                      default: the folder above this tool
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

export const STATUSES = [
  'مفتوحة ومؤكدة',
  'أُصلحت وتحقق إصلاحها',
  'أُصلحت ولم يكتمل التحقق',
  'أُصلحت جزئيًا',
  'مكررة',
  'إيجابية',
  'ثبت عدم صحتها',
  'قرار ينتظر الاعتماد',
  'متطلب خارجي',
  'مؤجلة باعتماد صريح',
  'لم يُتحقق منها',
];

export const PRODUCTION_STATUSES = [
  'قائمة في الإنتاج',
  'مُصلحة في الإنتاج',
  'لا تنطبق',
  'لم يُتحقق منها',
];

export const PHASES = [
  'P-REG', 'P-DEC', 'P-LIVE', 'P-TEST', 'P-ARCH', 'P-MONEY', 'P-MOB',
  'P-UX', 'P-ADMIN', 'P-RELEASE', 'P-OPS', 'P-HANDOVER', 'P-REVIEW',
];

const [S_OPEN, S_FIXED, S_UNVERIFIED, S_PARTIAL, S_DUP, S_POSITIVE, S_FALSE, S_DECISION, S_EXTERNAL, S_DEFERRED, S_UNKNOWN] = STATUSES;

// Statuses that still carry work: they need a phase; the first, third and fourth also need acceptance and proof.
const NEEDS_PHASE = new Set([S_OPEN, S_UNVERIFIED, S_PARTIAL, S_DECISION, S_EXTERNAL, S_DEFERRED, S_UNKNOWN]);
const NEEDS_PROOF = new Set([S_OPEN, S_UNVERIFIED, S_PARTIAL]);
const NEEDS_COMMIT_DATE = new Set([S_FIXED, S_PARTIAL]);

const HEADING_RE = /^###\s+([A-Z][A-Za-z0-9]*(?:-[A-Za-z0-9]+)+)\s*:\s*(.*)$/;
const FIELD_RE = /^-\s+([^:：]+?)\s*[:：]\s*(.*)$/;
// IDs found in source files: RA-MO-345, SEC-1, J2-08, Q-24, NEW-101 ...
const SRC_ID = '[A-Z][A-Z0-9]*(?:-[A-Z]{2,})*-\\d+';
const SRC_ID_RE = new RegExp(`(?<![A-Za-z0-9-])${SRC_ID}(?![A-Za-z0-9-])`, 'g');

const OLD_DECISION_RE = /ق-\d+|(?<![A-Za-z0-9])A\d+(?![A-Za-z0-9])/g;
const isOldDecision = (id) => /^ق-\d+$/.test(id) || /^A\d+$/.test(id);
const isRiskSource = (id) => /^R16-\d+$/.test(id);

export function normalizeId(raw) {
  const id = String(raw).trim();
  const m = /^([A-Z]+)-(\d)$/.exec(id);
  if (m && m[1] !== 'Q') return `${m[1]}-0${m[2]}`;
  return id;
}

export function parseItems(markdown) {
  const items = [];
  let cur = null;
  for (const line of String(markdown).split(/\r?\n/)) {
    const h = HEADING_RE.exec(line);
    if (h) {
      cur = { id: normalizeId(h[1]), title: h[2].trim(), fields: {} };
      items.push(cur);
      continue;
    }
    if (/^#{1,3}\s/.test(line)) {
      cur = null;
      continue;
    }
    if (!cur) continue;
    const f = FIELD_RE.exec(line);
    if (f && !(f[1] in cur.fields)) cur.fields[f[1].trim()] = f[2].trim();
  }
  return items;
}

const kindOf = (id) => (id.startsWith('REQ-') ? 'req' : id.startsWith('DEC-') ? 'dec' : id.startsWith('RISK-') ? 'risk' : 'reg');
const normDecisionToken = (t) => t.replace(/^ق-0*(\d+)$/, 'ق-$1');

function checkPhase(id, fields, required, out) {
  const raw = fields['المرحلة'];
  if (!raw) {
    if (required) out.push(`${id}: no phase`);
    return;
  }
  for (const code of raw.split(/[\s,،+/]+/).filter(Boolean)) {
    if (!PHASES.includes(code)) out.push(`${id}: unknown phase ${code}`);
  }
}

export function checkItems({ registry = [], requirements = [], decisions = [], sourceIds = new Set() }) {
  const out = [];
  const all = [...registry, ...requirements, ...decisions];
  const seen = new Set();
  for (const it of all) {
    const id = normalizeId(it.id);
    if (seen.has(id)) out.push(`duplicate ${id}`);
    seen.add(id);
  }

  for (const it of all) {
    const id = normalizeId(it.id);
    const f = it.fields;
    const kind = kindOf(id);
    const status = f['الحالة'];

    if (kind !== 'reg') {
      checkPhase(id, f, true, out);
      if (status && !STATUSES.includes(status)) out.push(`${id}: invalid status ${status}`);
      if (kind === 'req') {
        if (f['حالة المتطلب'] && !['قائم', 'عدّله قرار لاحق', 'غير واضح'].includes(f['حالة المتطلب'])) {
          out.push(`${id}: invalid requirement state ${f['حالة المتطلب']}`);
        }
        if (f['الحكم'] && !['يعمل ومثبت', 'جزئي', 'لا يعمل', 'بمنطق خاطئ', 'لم يُتحقق منه'].includes(f['الحكم'])) {
          out.push(`${id}: invalid verdict ${f['الحكم']}`);
        }
      }
      continue;
    }

    if (!status || !STATUSES.includes(status)) {
      out.push(`${id}: invalid status ${status ?? '(none)'}`);
    }
    if (!f['حالة الإنتاج']) out.push(`${id}: no production status`);
    else if (!PRODUCTION_STATUSES.includes(f['حالة الإنتاج'])) out.push(`${id}: invalid production status ${f['حالة الإنتاج']}`);

    checkPhase(id, f, NEEDS_PHASE.has(status), out);
    if (NEEDS_PROOF.has(status)) {
      if (!f['معيار القبول']) out.push(`${id}: no acceptance`);
      if (!f['إثبات الإغلاق']) out.push(`${id}: no proof`);
    }
    if (NEEDS_COMMIT_DATE.has(status)) {
      const ev = f['الدليل'] ?? '';
      if (!/(?<![0-9a-f])[0-9a-f]{7,40}(?![0-9a-f])/.test(ev) || !/\d{4}-\d{2}-\d{2}/.test(ev)) {
        out.push(`${id}: evidence needs commit and date`);
      }
    }
    if (status === S_DUP) {
      const target = f['مكرر من'];
      if (!target) out.push(`${id}: duplicate without target`);
      else if (!seen.has(normalizeId(target))) out.push(`${id}: duplicate of unknown ${target}`);
    }
  }

  const mappedDecisions = new Set();
  for (const it of decisions) {
    for (const t of it.fields['كان']?.match(OLD_DECISION_RE) ?? []) mappedDecisions.add(normDecisionToken(t));
  }
  const riskText = all.filter((it) => kindOf(normalizeId(it.id)) === 'risk').map((it) => it.fields['المصدر'] ?? '').join('\n');

  for (const raw of [...sourceIds].sort()) {
    const id = normalizeId(raw);
    if (isOldDecision(id)) {
      if (!mappedDecisions.has(normDecisionToken(id))) out.push(`old decision ${id} not mapped`);
    } else if (isRiskSource(id)) {
      if (!riskText.includes(id)) out.push(`missing risk ${id}`);
    } else if (!seen.has(id)) {
      out.push(`missing ${id}`);
    }
  }
  return out;
}

// ---------- reading the closure folder ----------

const readText = (p) => fs.readFileSync(p, 'utf8');
const isFile = (p) => fs.existsSync(p) && fs.statSync(p).isFile();
const listMd = (dir) => (fs.existsSync(dir) ? fs.readdirSync(dir).filter((n) => n.endsWith('.md')).sort().map((n) => path.join(dir, n)) : []);
const listTxt = (dir) => (fs.existsSync(dir) ? fs.readdirSync(dir).filter((n) => n.endsWith('.txt')).sort().map((n) => path.join(dir, n)) : []);

export const SOURCE_FILES = {
  design: 'plans/2026-11-30-phase-0-design.md',
  archive: 'evidence/archive-open-ids/result.txt',
  owner: 'evidence/owner-requirements/ids.txt',
  draft: 'sources/master-plan-draft-2026-11-30.txt',
  audit: 'sources/audit-report-2026-11-29.html',
};

export function loadClosure(closureDir) {
  const missing = [];
  const parse = (p) => parseItems(readText(p));
  const one = (rel) => {
    const p = path.join(closureDir, rel);
    if (isFile(p)) return parse(p);
    missing.push(rel);
    return [];
  };
  const many = (folder) => {
    const files = listMd(path.join(closureDir, folder));
    if (!files.length) missing.push(`${folder}/*.md`);
    return files.flatMap(parse);
  };

  const registry = [...one('REGISTRY.md'), ...many('registry')];
  const requirements = [...one('REQUIREMENTS.md'), ...many('requirements')];
  const decisions = one('DECISIONS_PENDING.md');

  if (!listTxt(path.join(closureDir, 'sources/agent-reports')).length) missing.push('sources/agent-reports/*.txt');
  for (const rel of Object.values(SOURCE_FILES)) if (!isFile(path.join(closureDir, rel))) missing.push(rel);

  return { registry, requirements, decisions, sourceIds: collectSourceIds(closureDir), missing };
}

export function collectSourceIds(closureDir) {
  const ids = new Set();
  const add = (raw) => ids.add(normalizeId(raw));
  const tryRead = (rel) => {
    const p = path.join(closureDir, rel);
    return isFile(p) ? readText(p) : '';
  };

  // 1. table rows "| <ID> |" in the agent reports
  const rowRe = new RegExp(`^\\s*\\|\\s*(${SRC_ID})\\s*\\|`);
  for (const p of listTxt(path.join(closureDir, 'sources/agent-reports'))) {
    for (const line of readText(p).split(/\r?\n/)) {
      const m = rowRe.exec(line);
      if (m) add(m[1]);
    }
  }
  // 2. NEW-n and UI-n in the design
  for (const m of tryRead(SOURCE_FILES.design).matchAll(/(?<![A-Za-z0-9-])(?:NEW|UI)-\d+(?![A-Za-z0-9-])/g)) add(m[0]);
  // 3 and 4. archive ids and owner requirement ids
  for (const rel of [SOURCE_FILES.archive, SOURCE_FILES.owner]) {
    for (const m of tryRead(rel).matchAll(SRC_ID_RE)) add(m[0]);
  }
  // 5. old decisions
  for (const m of tryRead(SOURCE_FILES.draft).matchAll(OLD_DECISION_RE)) ids.add(normDecisionToken(m[0]));
  // 6. risks of section 16 of the audit report, numbered in order of appearance
  const html = tryRead(SOURCE_FILES.audit);
  const start = /<h[1-3][^>]*>\s*(?:16|١٦)(?![0-9٠-٩])/.exec(html);
  if (start) {
    const rest = html.slice(start.index + start[0].length);
    const next = rest.search(/<h[1-3][\s>]/);
    const section = next === -1 ? rest : rest.slice(0, next);
    let n = [...section.matchAll(/<li[\s>]/g)].length;
    if (n === 0) n = [...section.matchAll(/<tr[^>]*>(?:(?!<\/tr>)[\s\S])*?<td/g)].length;
    for (let i = 1; i <= n; i++) ids.add(`R16-${String(i).padStart(2, '0')}`);
  }
  return ids;
}

// ---------- leak scan ----------

const IPV4_RE = /(?<![\d.])(?<![vV@])(?<!version[\s:="']*)(\d{1,3}(?:\.\d{1,3}){3})(?!\d|\.\d)/gi;
const EMAIL_RE = /[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}/g;
const PHONE_RE = /\+9(?:67|66|71|74|65|73|68)\d{7,9}|(?<!\d)00(?:967|966|971|974|965|973|968)\d{7,9}(?!\d)/g;
const AWS_RES = [
  /arn:aws[\w-]*:[\w-]*:[\w-]*:(?<![\d])\d{12}(?!\d)/g,
  /account[\s_-]*(?:id)?[\s:="']*\d{12}(?!\d)/gi,
];

function walk(dir) {
  if (!fs.existsSync(dir)) return [];
  const out = [];
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) out.push(...walk(p));
    else if (e.isFile()) out.push(p);
  }
  return out.sort();
}

function isBinary(buf) {
  return buf.subarray(0, 8000).includes(0);
}

export function scanSources(dir) {
  const problems = [];
  for (const file of walk(dir)) {
    const buf = fs.readFileSync(file);
    if (isBinary(buf)) continue;
    const rel = path.relative(dir, file).split(path.sep).join('/');
    buf.toString('utf8').split(/\r?\n/).forEach((line, i) => {
      const at = `${rel}:${i + 1}`;
      for (const m of line.matchAll(IPV4_RE)) {
        if (m[1].split('.').every((o) => Number(o) <= 255)) problems.push(`${at}: ip address`);
      }
      if (EMAIL_RE.test(line)) problems.push(`${at}: email`);
      EMAIL_RE.lastIndex = 0;
      if (PHONE_RE.test(line)) problems.push(`${at}: phone number`);
      PHONE_RE.lastIndex = 0;
      for (const re of AWS_RES) {
        if (re.test(line)) problems.push(`${at}: aws account id`);
        re.lastIndex = 0;
      }
    });
  }
  return problems;
}

// ---------- command line ----------

function main(argv) {
  const dirIdx = argv.indexOf('--dir');
  const closureDir = dirIdx >= 0 ? path.resolve(argv[dirIdx + 1]) : path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  let problems = [];

  if (argv.includes('--sources')) {
    for (const sub of ['sources', 'evidence']) problems.push(...scanSources(path.join(closureDir, sub)).map((p) => `${sub}/${p}`));
  } else {
    const c = loadClosure(closureDir);
    const requireAll = argv.includes('--require-all');
    for (const m of c.missing) {
      if (requireAll) problems.push(`missing input ${m}`);
      else console.warn(`warning: input not present yet: ${m}`);
    }
    problems.push(...checkItems(c));
  }

  if (problems.length) {
    console.error(problems.join('\n'));
    console.error(`FAIL: ${problems.length} problem(s)`);
    return 1;
  }
  console.log('OK');
  return 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  process.exitCode = main(process.argv.slice(2));
}
