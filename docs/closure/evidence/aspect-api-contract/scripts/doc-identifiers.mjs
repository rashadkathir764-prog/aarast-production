// camelCase identifiers written in backticks in docs/backend/API_CONTRACT.md that no source (backend/src, prisma,
// mobile/lib, admin-web/src, deploy/public-site) names: stale or misspelt field names. Read-only.
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';
const root = process.argv[2];
function walk(d, exts, out = []) {
  for (const n of readdirSync(d)) {
    if (['node_modules', '.dart_tool', 'build', 'dist', '.git'].includes(n)) continue;
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, exts, out);
    else if (exts.some((e) => n.endsWith(e))) out.push(f);
  }
  return out;
}
const words = new Set();
for (const [dir, exts] of [['backend/src', ['.ts']], ['backend/prisma', ['.prisma']], ['mobile/lib', ['.dart']], ['admin-web/src', ['.ts', '.tsx']], ['deploy/public-site', ['.js', '.html']]]) {
  for (const f of walk(join(root, dir), exts)) for (const w of readFileSync(f, 'utf8').match(/[A-Za-z_][A-Za-z0-9_]*/g) || []) words.add(w);
}
const md = readFileSync(join(root, 'docs/backend/API_CONTRACT.md'), 'utf8');
const lines = md.split('\n');
const missing = new Map();
let total = 0;
lines.forEach((line, i) => {
  if (line.startsWith('| ')) return; // generated table
  for (const m of line.matchAll(/`([a-z][a-z0-9]*[A-Z][A-Za-z0-9]*)`/g)) {
    total++;
    if (!words.has(m[1])) {
      if (!missing.has(m[1])) missing.set(m[1], []);
      missing.get(m[1]).push(i + 1);
    }
  }
});
console.log('camelCase identifiers in backticks:', total, ' named by no source:', missing.size);
for (const [k, v] of missing) console.log(k, 'API_CONTRACT.md:' + v.slice(0, 4).join(','));
