// Arabic user-facing strings that live in more than one file / layer. Read-only.
// Usage: node dup-strings.mjs <repoRoot> [minLen]
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = process.argv[2];
const minLen = Number(process.argv[3] || 14);
const BACKSLASH = String.fromCharCode(92);
const AR = /[؀-ۿ]/;

function walk(d, exts, skip, out = []) {
  for (const n of readdirSync(d)) {
    if (n === 'node_modules' || n === '.dart_tool' || n === 'build' || n === 'dist' || n === '.git') continue;
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, exts, skip, out);
    else if (exts.some((e) => n.endsWith(e)) && !skip.some((s) => s.test(f.split(BACKSLASH).join('/')))) out.push(f);
  }
  return out;
}

const layers = [
  { name: 'backend', dir: 'backend/src', exts: ['.ts'], skip: [/\.spec\.ts$/, /\.test\.ts$/] },
  { name: 'mobile', dir: 'mobile/lib', exts: ['.dart', '.arb'], skip: [/\/l10n\/app_localizations/] },
  { name: 'admin', dir: 'admin-web/src', exts: ['.ts', '.tsx'], skip: [/\.test\.tsx?$/] },
  { name: 'public-site', dir: 'deploy/public-site', exts: ['.js', '.html'], skip: [/\.test\.mjs$/] },
];

const table = new Map(); // text -> Map(layer -> Set(file:line))
function add(text, layer, loc) {
  const t = text.replace(/\s+/g, ' ').trim();
  if (t.length < minLen || !AR.test(t)) return;
  if (!table.has(t)) table.set(t, new Map());
  const m = table.get(t);
  if (!m.has(layer)) m.set(layer, new Set());
  m.get(layer).add(loc);
}

for (const L of layers) {
  let base;
  try {
    base = join(root, L.dir);
    statSync(base);
  } catch {
    continue;
  }
  for (const f of walk(base, L.exts, L.skip)) {
    const rel = relative(root, f).split(BACKSLASH).join('/');
    const src = readFileSync(f, 'utf8');
    if (f.endsWith('.arb')) {
      let j;
      try {
        j = JSON.parse(src);
      } catch {
        continue;
      }
      for (const [k, v] of Object.entries(j)) if (typeof v === 'string' && !k.startsWith('@')) add(v, L.name, rel + '#' + k);
      continue;
    }
    // line comments dropped; strings extracted with a small state machine (handles escapes)
    const lines = src.split('\n');
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (/^\s*(\/\/|\*|\/\*)/.test(line)) continue;
      const re = /(['"`])((?:(?!\1)[^\\\n]|\\.)*)\1/g;
      let m;
      while ((m = re.exec(line))) {
        const s = m[2];
        if (/\$\{|\$[A-Za-z_]/.test(s) && !AR.test(s)) continue;
        add(s, L.name, rel + ':' + (i + 1));
      }
    }
  }
}

const rows = [];
for (const [text, m] of table) {
  const files = new Set();
  for (const set of m.values()) for (const loc of set) files.add(loc.split(/[:#]/)[0]);
  if (files.size >= 2) rows.push({ text, layers: [...m.keys()], files: [...files], locs: [...m].flatMap(([l, s]) => [...s].map((x) => l + ':' + x)) });
}
rows.sort((a, b) => b.layers.length - a.layers.length || b.files.length - a.files.length);
console.log('total distinct strings >=', minLen, 'chars with Arabic:', table.size);
console.log('in 2+ files:', rows.length, ' in 2+ layers:', rows.filter((r) => r.layers.length > 1).length);
const cross = rows.filter((r) => r.layers.length > 1);
console.log('\n== CROSS-LAYER (same text in more than one of backend/mobile/admin/public-site) ==');
for (const r of cross) console.log(JSON.stringify({ layers: r.layers, text: r.text.slice(0, 90), locs: r.locs.slice(0, 5) }));
console.log('\n== SAME LAYER, 3+ FILES ==');
for (const r of rows.filter((x) => x.layers.length === 1 && x.files.length >= 3).slice(0, 60)) console.log(JSON.stringify({ layer: r.layers[0], n: r.files.length, text: r.text.slice(0, 90), files: r.files.slice(0, 4) }));
