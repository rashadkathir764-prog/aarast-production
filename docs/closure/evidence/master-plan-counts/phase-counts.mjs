#!/usr/bin/env node
// Per-phase counts for docs/closure/MASTER_PLAN.md, read from the `- المرحلة:` lines.
// Read-only: reads docs/closure/registry/*.md, docs/closure/requirements/*.md and
// docs/closure/DECISIONS_PENDING.md, prints to stdout, writes nothing.
// Usage (from the repository root): node phase-counts.mjs

import { readFileSync, readdirSync } from 'node:fs';

const PHASES = ['P-REG', 'P-DEC', 'P-LIVE', 'P-TEST', 'P-ARCH', 'P-MONEY', 'P-MOB', 'P-UX', 'P-ADMIN', 'P-RELEASE', 'P-OPS', 'P-HANDOVER', 'P-REVIEW'];
const CLOSED = new Set(['أُصلحت وتحقق إصلاحها', 'مكررة', 'ثبت عدم صحتها', 'إيجابية']);
const SEV = ['حرجة', 'عالية', 'متوسطة', 'منخفضة', 'غير محددة بعد'];

const blocks = (file) => {
  const text = readFileSync(file, 'utf8');
  return text.split(/^### /m).slice(1).map((b) => {
    const id = b.slice(0, b.indexOf(':')).trim();
    const get = (k) => { const m = b.match(new RegExp(`^- ${k}:[ \\t]*(.*)$`, 'm')); return m ? m[1].trim() : ''; };
    return { id, file, sev: get('الخطورة'), status: get('الحالة'), prod: get('حالة الإنتاج'), phases: get('المرحلة').split(/\s+/).filter(Boolean), dec: get('حالة القرار') };
  });
};

const out = [];
const print = (s = '') => out.push(s);
const problems = [];

// registry
const reg = readdirSync('docs/closure/registry').filter((f) => f.endsWith('.md')).sort()
  .flatMap((f) => blocks(`docs/closure/registry/${f}`));
const ids = new Set();
for (const it of reg) {
  if (ids.has(it.id)) problems.push(`duplicate id ${it.id}`);
  ids.add(it.id);
  for (const p of it.phases) if (!PHASES.includes(p)) problems.push(`${it.id}: unknown phase ${p}`);
  if (!it.phases.length) problems.push(`${it.id}: no phase`);
}
print(`registry items: ${reg.length} (files: ${readdirSync('docs/closure/registry').filter((f) => f.endsWith('.md')).length}); items with more than one phase: ${reg.filter((x) => x.phases.length > 1).length}`);
print('closed = أُصلحت وتحقق إصلاحها | مكررة | ثبت عدم صحتها | إيجابية; open = every other status');
print('');
print('phase | items | open | open critical | open high | prod live (قائمة في الإنتاج) | by status');
for (const p of PHASES) {
  const xs = reg.filter((x) => x.phases.includes(p));
  const open = xs.filter((x) => !CLOSED.has(x.status));
  const st = {};
  for (const x of xs) st[x.status] = (st[x.status] || 0) + 1;
  print(`${p} | ${xs.length} | ${open.length} | ${open.filter((x) => x.sev === 'حرجة').length} | ${open.filter((x) => x.sev === 'عالية').length} | ${xs.filter((x) => x.prod === 'قائمة في الإنتاج').length} | ${Object.entries(st).map(([k, n]) => `${k} ${n}`).join('، ')}`);
}
print('');
print('open critical and high items per phase (id severity status prod)');
for (const p of PHASES) {
  const xs = reg.filter((x) => x.phases.includes(p) && !CLOSED.has(x.status) && (x.sev === 'حرجة' || x.sev === 'عالية'));
  print(`${p}: ${xs.map((x) => `${x.id}(${x.sev === 'حرجة' ? 'C' : 'H'})`).join(' ') || '-'}`);
}
print('');
print('totals by status');
const st = {};
for (const x of reg) st[x.status] = (st[x.status] || 0) + 1;
print(Object.entries(st).map(([k, n]) => `${k} ${n}`).join('، '));
print('totals by severity');
print(SEV.map((s) => `${s} ${reg.filter((x) => x.sev === s).length}`).join('، '));
print(`open items: ${reg.filter((x) => !CLOSED.has(x.status)).length}; open critical: ${reg.filter((x) => !CLOSED.has(x.status) && x.sev === 'حرجة').length}; open high: ${reg.filter((x) => !CLOSED.has(x.status) && x.sev === 'عالية').length}`);
print(`production live (قائمة في الإنتاج): ${reg.filter((x) => x.prod === 'قائمة في الإنتاج').length}; لم يُتحقق منها: ${reg.filter((x) => x.prod === 'لم يُتحقق منها').length}`);
print('');

// requirements
const req = readdirSync('docs/closure/requirements').filter((f) => f.endsWith('.md')).sort()
  .flatMap((f) => blocks(`docs/closure/requirements/${f}`));
print(`requirements: ${req.length}`);
print(PHASES.map((p) => `${p} ${req.filter((x) => x.phases.includes(p)).length}`).join(', '));
print('');

// decisions
const dec = blocks('docs/closure/DECISIONS_PENDING.md').filter((x) => /^DEC-\d+$/.test(x.id));
print(`decisions: ${dec.length}`);
for (const p of PHASES) {
  const xs = dec.filter((x) => x.phases.includes(p));
  print(`${p} ${xs.length}: ${xs.map((x) => x.id).join(' ') || '-'}`);
}
print('');
print(`checks: ${problems.length ? problems.join('; ') : 'ok'}`);
process.stdout.write(out.join('\n') + '\n');
process.exitCode = problems.length ? 1 : 0;
