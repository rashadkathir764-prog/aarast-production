#!/usr/bin/env node
// NEW-925 check. Read-only. Compares, for every id:
//   (1) the severity in LIVE_RISKS.md (its two risk tables and each "### <ids>: ..." section's «الخطورة» line)
//       with the registry's «الخطورة»;
//   (2) the production status in LIVE_RISKS.md's «المعرف ← حالة الإنتاج» table with the registry's «حالة الإنتاج»;
//   (3) the severity of every «مكررة» item with the severity of the item named in its «مكرر من» line
//       (a mismatch is a duplicate graver than its original).
// Usage: node check.mjs <LIVE_RISKS.md> <registry dir>
// Prints one line per mismatch and a final "mismatches=N". Exit 0 when N is 0, else 1.
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const { parseItemsDetailed } = await import(pathToFileURL(path.join(here, '../../tools/registry-check.mjs')).href);

const [livePath, regDir] = process.argv.slice(2);
if (!livePath || !regDir) {
  console.error('usage: node check.mjs <LIVE_RISKS.md> <registry dir>');
  process.exit(2);
}
const reg = new Map();
for (const f of fs.readdirSync(regDir).filter((n) => n.endsWith('.md')).sort()) {
  for (const it of parseItemsDetailed(fs.readFileSync(path.join(regDir, f), 'utf8')).items) reg.set(it.id, it);
}
const SEV = ['حرجة', 'عالية', 'متوسطة', 'منخفضة'];
const ids = (s) => [...String(s).matchAll(/(?<![A-Za-z0-9-])[A-Z]+(?:-[A-Z]+)*-\d+(?![A-Za-z0-9-])/g)].map((m) => m[0]);
const out = [];
const regSev = (id) => reg.get(id)?.fields['الخطورة'];

const lines = fs.readFileSync(livePath, 'utf8').split(/\r?\n/);
const cells = (l) => l.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map((c) => c.trim());

// (1a) risk tables: a header row with «المعرف» and «الخطورة»
let head = null;
let checkedRows = 0;
lines.forEach((l, i) => {
  if (!l.startsWith('|')) { head = null; return; }
  const c = cells(l);
  if (c.includes('المعرف') && c.includes('الخطورة')) { head = c; return; }
  if (!head || /^-+$/.test(c[0].replace(/[:\s]/g, ''))) return;
  const rowIds = ids(c[head.indexOf('المعرف')]);
  const sevCell = c[head.indexOf('الخطورة')];
  checkedRows++;
  const mixed = [...sevCell.matchAll(/(\d+)\s*(حرجة|عالية|متوسطة|منخفضة)/g)];
  if (mixed.length) {
    // "2 متوسطة و4 منخفضة": compare the counts with the registry's severities of the row's ids
    const want = Object.fromEntries(mixed.map((m) => [m[2], Number(m[1])]));
    const got = {};
    for (const id of rowIds) got[regSev(id)] = (got[regSev(id)] ?? 0) + 1;
    const same = Object.keys({ ...want, ...got }).every((k) => (want[k] ?? 0) === (got[k] ?? 0));
    if (!same) out.push(`severity, table row (line ${i + 1}) ${rowIds.join(' ')}: LIVE_RISKS ${JSON.stringify(want)} registry ${JSON.stringify(got)}`);
    return;
  }
  const s = SEV.find((v) => sevCell.includes(v));
  for (const id of rowIds) {
    if (!reg.has(id)) { out.push(`severity, table row (line ${i + 1}) ${id}: not in the registry`); continue; }
    if (s !== regSev(id)) out.push(`severity, table row (line ${i + 1}) ${id}: LIVE_RISKS ${s} registry ${regSev(id)}`);
  }
});

// (1b) sections: "### <ids>: ..." then a "- **الخطورة:** X" line before the next heading
let secIds = null;
let checkedSections = 0;
lines.forEach((l, i) => {
  if (/^#{1,6}\s/.test(l)) {
    secIds = /^###\s/.test(l) ? ids(l.split(':')[0]) : null;
    return;
  }
  const m = /^- \*\*الخطورة:\*\*\s*(.*)$/.exec(l);
  if (!m || !secIds || !secIds.length) return;
  checkedSections++;
  const s = SEV.find((v) => m[1].startsWith(v));
  for (const id of secIds) {
    if (!reg.has(id)) { out.push(`severity, section (line ${i + 1}) ${id}: not in the registry`); continue; }
    if (s !== regSev(id)) out.push(`severity, section (line ${i + 1}) ${id}: LIVE_RISKS ${s} registry ${regSev(id)}`);
  }
});

// (2) production table: header «المعرف» and «حالة الإنتاج»
head = null;
let checkedProd = 0;
lines.forEach((l, i) => {
  if (!l.startsWith('|')) { head = null; return; }
  const c = cells(l);
  if (c.includes('المعرف') && c.includes('حالة الإنتاج')) { head = c; return; }
  if (!head || /^-+$/.test(c[0].replace(/[:\s]/g, ''))) return;
  const p = c[head.indexOf('حالة الإنتاج')];
  for (const id of ids(c[head.indexOf('المعرف')])) {
    checkedProd++;
    const r = reg.get(id)?.fields['حالة الإنتاج'];
    if (!reg.has(id)) out.push(`production (line ${i + 1}) ${id}: not in the registry`);
    else if (p !== r) out.push(`production (line ${i + 1}) ${id}: LIVE_RISKS ${p} registry ${r}`);
  }
});

// (3) duplicates against their original
let checkedDups = 0;
for (const it of reg.values()) {
  if (it.fields['الحالة'] !== 'مكررة') continue;
  const orig = (ids(it.fields['مكرر من'] ?? ''))[0];
  checkedDups++;
  if (!orig || !reg.has(orig)) { out.push(`duplicate ${it.id}: original ${orig ?? '(none)'} not in the registry`); continue; }
  // A duplicate graver than its original means the original understates the defect; a milder duplicate is harmless,
  // because the original governs.
  if (SEV.indexOf(regSev(it.id)) < SEV.indexOf(regSev(orig))) out.push(`duplicate ${it.id} (${regSev(it.id)}) graver than original ${orig} (${regSev(orig)})`);
}

console.log(`checked: table rows=${checkedRows}; sections=${checkedSections}; production ids=${checkedProd}; duplicates=${checkedDups}`);
for (const o of out) console.log(o);
console.log(`mismatches=${out.length}`);
process.exit(out.length ? 1 : 0);
