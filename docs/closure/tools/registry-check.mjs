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

const REQ_STATES = ['قائم', 'عدّله قرار لاحق', 'غير واضح'];
const REQ_VERDICTS = ['يعمل ومثبت', 'جزئي', 'لا يعمل', 'بمنطق خاطئ', 'لم يُتحقق منه'];
const DEC_REQUIRED = ['كان', 'المشكلة', 'الدليل', 'الخيارات', 'التوصية'];

const [S_OPEN, S_FIXED, S_UNVERIFIED, S_PARTIAL, S_DUP, , , S_DECISION, S_EXTERNAL, S_DEFERRED, S_UNKNOWN] = STATUSES;

// Statuses that still carry work: they need a phase; the first, third and fourth also need acceptance and proof.
const NEEDS_PHASE = new Set([S_OPEN, S_UNVERIFIED, S_PARTIAL, S_DECISION, S_EXTERNAL, S_DEFERRED, S_UNKNOWN]);
const NEEDS_PROOF = new Set([S_OPEN, S_UNVERIFIED, S_PARTIAL]);
const NEEDS_COMMIT_DATE = new Set([S_FIXED, S_PARTIAL]);

const HEADING_RE = /^###\s+([A-Z][A-Za-z0-9]*(?:-[A-Za-z0-9]+)*-[A-Za-z]?\d+)\s*:\s*(.*)$/;
const ANY_HEADING_RE = /^#{1,6}\s/;
const ID_TOKEN_RE = /(?<![A-Za-z0-9-])[A-Z][A-Za-z0-9]*(?:-[A-Za-z0-9]+)*-[A-Za-z]?\d+(?![A-Za-z0-9-])/;
const FIELD_RE = /^-\s+([^:：]+?)\s*[:：]\s*(.*)$/;
// IDs found in source files: RA-MO-345, SEC-1, J2-08, Q-24, NEW-101 ...
const SRC_ID = '[A-Z][A-Z0-9]*(?:-[A-Z]{2,})*-\\d+';
const SRC_ID_RE = new RegExp(`(?<![A-Za-z0-9-])${SRC_ID}(?![A-Za-z0-9-])`, 'g');
const AUDIT_TOKEN_RE = /(?<![A-Za-z0-9-])(?:REL|MOB|MONEY|ARCH|CODE|SEC|DOC|TEST)-\d+(?![A-Za-z0-9-])/;

// Old decisions: ق-7 (any dash, Arabic-Indic digits) and A1.
const OLD_DECISION_RE = /ق[-–—‑]\s?[0-9٠-٩]+|(?<![A-Za-z0-9])A[0-9٠-٩]+(?![A-Za-z0-9])/g;
const isOldDecision = (id) => /^ق-\d+$/.test(id) || /^A\d+$/.test(id);
const isRiskSource = (id) => /^R16-\d+$/.test(id);

function normOldDecision(t) {
  return t
    .replace(/[٠-٩]/g, (d) => '٠١٢٣٤٥٦٧٨٩'.indexOf(d))
    .replace(/[–—‑]/g, '-')
    .replace(/\s/g, '')
    .replace(/^ق-0*(\d+)$/, 'ق-$1')
    .replace(/^A0*(\d+)$/, 'A$1');
}
const oldDecisionTokens = (text) => (text.match(OLD_DECISION_RE) ?? []).map(normOldDecision);

export function normalizeId(raw) {
  const id = String(raw).trim();
  const m = /^([A-Z]+)-(\d)$/.exec(id);
  if (m && m[1] !== 'Q') return `${m[1]}-0${m[2]}`;
  return id;
}

export function parseItemsDetailed(markdown, label = '') {
  const items = [];
  const problems = [];
  let cur = null;
  String(markdown).split(/\r?\n/).forEach((line, i) => {
    const at = `${label || 'input'}:${i + 1}`;
    const h = HEADING_RE.exec(line);
    if (h) {
      cur = { id: normalizeId(h[1]), title: h[2].trim(), fields: {} };
      items.push(cur);
      return;
    }
    if (ANY_HEADING_RE.test(line)) {
      cur = null;
      if (ID_TOKEN_RE.test(line)) problems.push(`${at}: malformed heading (expected "### ID: title")`);
      return;
    }
    if (!cur) return;
    const f = FIELD_RE.exec(line);
    if (!f) return;
    const name = f[1].trim();
    if (name in cur.fields) problems.push(`${at}: ${cur.id}: repeated field ${name}`);
    else cur.fields[name] = f[2].trim();
  });
  return { items, problems };
}

export function parseItems(markdown) {
  return parseItemsDetailed(markdown).items;
}

const kindOf = (id) => (id.startsWith('REQ-') ? 'req' : id.startsWith('DEC-') ? 'dec' : id.startsWith('RISK-') ? 'risk' : 'reg');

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

// null when the duplicate chain is sound, else the problem text.
function duplicateProblem(id, fields, byId) {
  const target = fields['مكرر من'];
  if (!target) return 'duplicate without target';
  let cur = normalizeId(target);
  if (cur === id) return 'duplicate of itself';
  if (!byId.has(cur)) return `duplicate of unknown ${target}`;
  const seen = new Set([id]);
  for (;;) {
    if (seen.has(cur)) return 'duplicate cycle';
    seen.add(cur);
    const n = byId.get(cur);
    if (!n || n.fields['الحالة'] !== S_DUP) return null;
    const next = n.fields['مكرر من'];
    if (!next) return null; // that item reports its own problem
    cur = normalizeId(next);
    if (!byId.has(cur)) return null;
  }
}

export function checkItems({ registry = [], requirements = [], decisions = [], sourceIds = new Set(), problems = [] }) {
  const out = [...problems];
  const all = [...registry, ...requirements, ...decisions];
  const byId = new Map();
  for (const it of all) {
    const id = normalizeId(it.id);
    if (byId.has(id)) out.push(`duplicate ${id}`);
    else byId.set(id, it);
  }

  for (const it of all) {
    const id = normalizeId(it.id);
    const f = it.fields;
    const kind = kindOf(id);
    const status = f['الحالة'];
    const need = (label) => {
      if (!f[label]) out.push(`${id}: missing field ${label}`);
    };

    if (status && !STATUSES.includes(status)) out.push(`${id}: invalid status ${status}`);

    if (kind === 'reg' || kind === 'risk') {
      if (!status) out.push(`${id}: invalid status (none)`);
      if (!f['حالة الإنتاج']) out.push(`${id}: no production status`);
      else if (!PRODUCTION_STATUSES.includes(f['حالة الإنتاج'])) out.push(`${id}: invalid production status ${f['حالة الإنتاج']}`);
      checkPhase(id, f, NEEDS_PHASE.has(status), out);
      if (NEEDS_PROOF.has(status)) {
        if (!f['معيار القبول']) out.push(`${id}: no acceptance`);
        if (!f['إثبات الإغلاق']) out.push(`${id}: no proof`);
      }
    } else if (kind === 'req') {
      checkPhase(id, f, true, out);
      need('التاريخ');
      if (!f['حالة المتطلب']) need('حالة المتطلب');
      else if (!REQ_STATES.includes(f['حالة المتطلب'])) out.push(`${id}: invalid requirement state ${f['حالة المتطلب']}`);
      if (!f['الحكم']) need('الحكم');
      else if (!REQ_VERDICTS.includes(f['الحكم'])) out.push(`${id}: invalid verdict ${f['الحكم']}`);
    } else {
      checkPhase(id, f, true, out);
      for (const label of DEC_REQUIRED) need(label);
    }

    if (NEEDS_COMMIT_DATE.has(status)) {
      const ev = f['الدليل'] ?? '';
      if (!/(?<![0-9a-f])[0-9a-f]{7,40}(?![0-9a-f])/.test(ev) || !/\d{4}-\d{2}-\d{2}/.test(ev)) {
        out.push(`${id}: evidence needs commit and date`);
      }
    }
    if (status === S_DUP) {
      const p = duplicateProblem(id, f, byId);
      if (p) out.push(`${id}: ${p}`);
    }
  }

  const mappedDecisions = new Set();
  for (const it of decisions) for (const t of oldDecisionTokens(it.fields['كان'] ?? '')) mappedDecisions.add(t);
  const riskText = all.filter((it) => kindOf(normalizeId(it.id)) === 'risk').map((it) => it.fields['المصدر'] ?? '').join('\n');

  for (const raw of [...sourceIds].sort()) {
    const id = normalizeId(raw);
    if (isOldDecision(id)) {
      if (!mappedDecisions.has(normOldDecision(id))) out.push(`old decision ${id} not mapped`);
    } else if (isRiskSource(id)) {
      if (!riskText.includes(id)) out.push(`missing risk ${id}`);
    } else if (!byId.has(id)) {
      out.push(`missing ${id}`);
    }
  }
  return out;
}

// ---------- reading the closure folder ----------

const readText = (p) => fs.readFileSync(p, 'utf8');
const isFile = (p) => fs.existsSync(p) && fs.statSync(p).isFile();
const listExt = (dir, ext) => (fs.existsSync(dir) ? fs.readdirSync(dir).filter((n) => n.endsWith(ext)).sort().map((n) => path.join(dir, n)) : []);

export const SOURCE_FILES = {
  design: 'plans/2026-11-30-phase-0-design.md',
  archive: 'evidence/archive-open-ids/result.txt',
  owner: 'evidence/owner-requirements/ids.txt',
  draft: 'sources/master-plan-draft-2026-11-30.txt',
  audit: 'sources/audit-report-2026-11-29.html',
};

export function loadClosure(closureDir) {
  const missing = [];
  const problems = [];
  const parse = (p, rel) => {
    const r = parseItemsDetailed(readText(p), rel);
    problems.push(...r.problems);
    return r.items;
  };
  const one = (rel) => {
    const p = path.join(closureDir, rel);
    if (isFile(p)) return parse(p, rel);
    missing.push(rel);
    return [];
  };
  const many = (folder) => {
    const files = listExt(path.join(closureDir, folder), '.md');
    if (!files.length) missing.push(`${folder}/*.md`);
    return files.flatMap((p) => parse(p, `${folder}/${path.basename(p)}`));
  };

  const registry = [...one('REGISTRY.md'), ...many('registry')];
  const requirements = [...one('REQUIREMENTS.md'), ...many('requirements')];
  const decisions = one('DECISIONS_PENDING.md');

  if (!listExt(path.join(closureDir, 'sources/agent-reports'), '.txt').length) missing.push('sources/agent-reports/*.txt');
  for (const rel of Object.values(SOURCE_FILES)) if (!isFile(path.join(closureDir, rel))) missing.push(rel);

  const src = collectSources(closureDir);
  problems.push(...src.problems);
  return { registry, requirements, decisions, sourceIds: src.ids, problems, missing };
}

export function collectSources(closureDir) {
  const ids = new Set();
  const problems = [];
  const add = (raw) => ids.add(normalizeId(raw));
  const tryRead = (rel) => {
    const p = path.join(closureDir, rel);
    return isFile(p) ? readText(p) : null;
  };
  const zeroCheck = (rel, before) => {
    if (ids.size === before) problems.push(`${rel}: source present but yielded no ids`);
  };

  // 1. table rows in the agent reports: first cell (or second, after a number) is the ID
  const cellId = (cell) => {
    const c = (cell ?? '').replace(/[*`_\s]/g, '');
    return new RegExp(`^${SRC_ID}$`).test(c) ? c : null;
  };
  for (const p of listExt(path.join(closureDir, 'sources/agent-reports'), '.txt')) {
    const rel = `sources/agent-reports/${path.basename(p)}`;
    const before = ids.size;
    readText(p).split(/\r?\n/).forEach((line, i) => {
      const at = `${rel}:${i + 1}`;
      if (/^\s*\|/.test(line)) {
        const cells = line.trim().replace(/^\|/, '').split('|');
        const hit = cellId(cells[0]) ?? cellId(cells[1]);
        if (hit) add(hit);
        else if (AUDIT_TOKEN_RE.test(cells[0] ?? '') || AUDIT_TOKEN_RE.test(cells[1] ?? '')) {
          problems.push(`${at}: table row holds an audit id that was not captured`);
        }
      } else if (/^\s*[*`]*(?:REL|MOB|MONEY|ARCH|CODE|SEC|DOC|TEST)-\d+[*`]*\s*\|/.test(line)) {
        problems.push(`${at}: split row (the line does not start with "|")`);
      }
    });
    zeroCheck(rel, before);
  }

  // 2. NEW-n and UI-n in the design
  let text = tryRead(SOURCE_FILES.design);
  if (text !== null) {
    const before = ids.size;
    for (const m of text.matchAll(/(?<![A-Za-z0-9-])(?:NEW|UI)-\d+(?![A-Za-z0-9-])/g)) add(m[0]);
    zeroCheck(SOURCE_FILES.design, before);
  }
  // 3 and 4. archive ids and owner requirement ids
  for (const rel of [SOURCE_FILES.archive, SOURCE_FILES.owner]) {
    text = tryRead(rel);
    if (text === null) continue;
    const before = ids.size;
    for (const m of text.matchAll(SRC_ID_RE)) add(m[0]);
    zeroCheck(rel, before);
  }
  // 5. old decisions
  text = tryRead(SOURCE_FILES.draft);
  if (text !== null) {
    const before = ids.size;
    for (const t of oldDecisionTokens(text)) ids.add(t);
    zeroCheck(SOURCE_FILES.draft, before);
  }
  // 6. risks of section 16: rows with <td> in the <details> whose summary number is 16 (Arabic-Indic or ASCII)
  text = tryRead(SOURCE_FILES.audit);
  if (text !== null) {
    const start = /<summary[^>]*>\s*<span class="num">\s*(?:16|١٦)\s*<\/span>/.exec(text);
    let n = 0;
    if (start) {
      const end = text.indexOf('</details>', start.index);
      const section = text.slice(start.index, end === -1 ? undefined : end);
      n = section.split(/<tr[\s>]/).slice(1).filter((r) => /<td[\s>]/.test(r)).length;
    } else {
      problems.push(`${SOURCE_FILES.audit}: section 16 not found`);
    }
    for (let i = 1; i <= n; i++) ids.add(`R16-${String(i).padStart(2, '0')}`);
    if (n === 0) problems.push(`${SOURCE_FILES.audit}: section 16 yielded no risks`);
  }
  return { ids, problems };
}

export function collectSourceIds(closureDir) {
  return collectSources(closureDir).ids;
}

// ---------- leak scan ----------

const IPV4_RE = /(?<![\d.])(?<![vV])(?<!version[\s:="']*)(\d{1,3}(?:\.\d{1,3}){3})(?!\d|\.\d)/gi;
const EMAIL_RE = /[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}/g;
const PHONE_RES = [
  /(?:\+|(?<!\d)00)\s?9(?:67|66|71|74|65|73|68)(?:[\s.-]?\d){7,9}(?!\d)/g,
  /(?<!\d)9(?:67|66|71|74|65|73|68)\d{8,9}(?!\d)/g,
];
const AWS_RES = [
  /arn:aws[\w-]*:[\w-]*:[\w-]*:(?<![\d])\d{12}(?!\d)/g,
  /account[\s_-]*(?:id)?[\s:="']*\d{12}(?!\d)/gi,
];
const IMAGE_EXT = new Set(['.png', '.jpg', '.jpeg', '.gif', '.webp', '.ico', '.bmp']);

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

// text of a file, or null when it is binary
function decode(buf) {
  if (buf[0] === 0xff && buf[1] === 0xfe) return buf.subarray(2).toString('utf16le');
  if (buf[0] === 0xfe && buf[1] === 0xff) {
    const b = Buffer.from(buf.subarray(2, 2 + ((buf.length - 2) & ~1)));
    return b.swap16().toString('utf16le');
  }
  if (buf.subarray(0, 8000).includes(0)) return null;
  return buf.toString('utf8');
}

function hits(re, line) {
  const r = re.test(line);
  re.lastIndex = 0;
  return r;
}

export function scanSources(dir) {
  const problems = [];
  for (const file of walk(dir)) {
    const rel = path.relative(dir, file).split(path.sep).join('/');
    const text = decode(fs.readFileSync(file));
    if (text === null) {
      if (!IMAGE_EXT.has(path.extname(file).toLowerCase())) problems.push(`${rel}: not scanned (binary file)`);
      continue;
    }
    text.split(/\r?\n/).forEach((line, i) => {
      const at = `${rel}:${i + 1}`;
      for (const m of line.matchAll(IPV4_RE)) {
        if (m[1].split('.').every((o) => Number(o) <= 255)) problems.push(`${at}: ip address`);
      }
      if (hits(EMAIL_RE, line)) problems.push(`${at}: email`);
      if (PHONE_RES.some((re) => hits(re, line))) problems.push(`${at}: phone number`);
      for (const re of AWS_RES) if (hits(re, line)) problems.push(`${at}: aws account id`);
    });
  }
  return problems;
}

// ---------- command line ----------

function main(argv) {
  const dirIdx = argv.indexOf('--dir');
  const closureDir = dirIdx >= 0 ? path.resolve(argv[dirIdx + 1]) : path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  const problems = [];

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
