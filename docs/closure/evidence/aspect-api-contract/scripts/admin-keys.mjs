// Property names in admin-web api.ts type blocks that the server never names (read-only).
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';
const root = process.argv[2];
const BS = String.fromCharCode(92);
function walk(d, exts, out = []) {
  for (const n of readdirSync(d)) {
    if (['node_modules', 'dist', '.git'].includes(n)) continue;
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, exts, out);
    else if (exts.some((e) => n.endsWith(e))) out.push(f);
  }
  return out;
}
let serverText = '';
for (const f of walk(join(root, 'backend/src'), ['.ts'])) serverText += '\n' + readFileSync(f, 'utf8');
for (const f of walk(join(root, 'backend/prisma'), ['.prisma'])) serverText += '\n' + readFileSync(f, 'utf8');
const words = new Set(serverText.match(/[A-Za-z_][A-Za-z0-9_]*/g));
let total = 0;
const miss = new Map();
for (const f of walk(join(root, 'admin-web/src/features'), ['api.ts', 'admin-methods.ts', 'transport.ts'])) {
  const rel = relative(root, f).split(BS).join('/');
  const src = readFileSync(f, 'utf8');
  // only inside `type X = {` and `interface X {` blocks
  for (const blk of src.matchAll(/(?:type\s+\w+\s*=\s*\{|interface\s+\w+[^{]*\{)([\s\S]*?)\n\}/g)) {
    for (const m of blk[1].matchAll(/^\s{2}([A-Za-z_][A-Za-z0-9_]*)\??:/gm)) {
      total++;
      if (!words.has(m[1])) {
        if (!miss.has(m[1])) miss.set(m[1], []);
        miss.get(m[1]).push(rel);
      }
    }
  }
}
console.log('type properties scanned:', total, ' not named by the server:', miss.size);
for (const [k, v] of miss) console.log(k, '->', [...new Set(v)].join(', '));
