// For every error code the phone maps to its own text (api_client.dart _localizedServerMessage), find the text the
// server sends with the same code, and say whether they match. Read-only.
// Usage: node code-text-parity.mjs <repoRoot>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = process.argv[2];
const BACKSLASH = String.fromCharCode(92);
const AR = /[؀-ۿ]/;
const norm = (s) => s.replace(/\s+/g, ' ').trim();

const dart = readFileSync(join(root, 'mobile/lib/core/network/api_client.dart'), 'utf8');
const start = dart.indexOf('static String? _localizedServerMessage');
const end = dart.indexOf('\n  }\n', start);
const block = dart.slice(start, end);
const mobile = new Map();
// split on `'CODE' =>`
const parts = block.split(/\n\s*(?:\/\/[^\n]*\n\s*)*'([A-Z][A-Z0-9_]+)'\s*=>/);
for (let i = 1; i < parts.length; i += 2) {
  const code = parts[i];
  const body = parts[i + 1];
  const texts = [...body.matchAll(/(['"])((?:(?!\1)[^\\\n]|\\.)*)\1/g)].map((m) => norm(m[2])).filter((t) => AR.test(t));
  mobile.set(code, texts);
}

function walk(d, out = []) {
  for (const n of readdirSync(d)) {
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, out);
    else if (n.endsWith('.ts') && !/\.(spec|test)\.ts$/.test(n)) out.push(f);
  }
  return out;
}
const files = walk(join(root, 'backend/src'));
const srcs = files.map((f) => [relative(root, f).split(BACKSLASH).join('/'), readFileSync(f, 'utf8')]);

const rows = [];
for (const [code, texts] of mobile) {
  const hits = [];
  for (const [rel, src] of srcs) {
    for (const found of src.matchAll(new RegExp('[\'"]' + code + '[\'"]', 'g'))) {
      const idx = found.index;
      const around = src.slice(Math.max(0, idx - 300), idx + 300);
      const lits = [...around.matchAll(/(['"`])((?:(?!\1)[^\\\n]|\\.)*)\1/g)].map((m) => norm(m[2])).filter((t) => AR.test(t) && t.length > 8);
      const line = src.slice(0, idx).split('\n').length;
      hits.push({ where: rel + ':' + line, lits });
    }
  }
  const serverTexts = new Set(hits.flatMap((h) => h.lits));
  const same = texts.filter((t) => serverTexts.has(t));
  rows.push({ code, mobileTexts: texts.length, serverSites: hits.length, serverArabic: serverTexts.size, same: same.length });
}
console.log('codes mapped on the phone:', mobile.size);
console.log('with the same text also on the server:', rows.filter((r) => r.same > 0).length);
console.log('with a server site but different Arabic text (possible drift):', rows.filter((r) => r.same === 0 && r.serverArabic > 0).length);
console.log('with no server site found (phone-only or dead mapping):', rows.filter((r) => r.serverSites === 0).length);
console.log('\n== code | mobile texts | server sites | server arabic | same');
for (const r of rows) console.log([r.code, r.mobileTexts, r.serverSites, r.serverArabic, r.same].join(' | '));
