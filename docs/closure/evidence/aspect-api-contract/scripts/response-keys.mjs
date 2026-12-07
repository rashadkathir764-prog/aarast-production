// Response keys the phone reads (json['x'] / map['x'] in mobile/lib/**/models and data) that appear NOWHERE as a word
// in backend/src, backend prisma schema or the public site: such a key can never be satisfied by the server.
// Also admin-web: property names read from API types vs backend. Read-only.
// Usage: node response-keys.mjs <repoRoot>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = process.argv[2];
const BACKSLASH = String.fromCharCode(92);
function walk(d, exts, out = []) {
  for (const n of readdirSync(d)) {
    if (['node_modules', '.dart_tool', 'build', 'dist', '.git', 'generated'].includes(n)) continue;
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, exts, out);
    else if (exts.some((e) => n.endsWith(e))) out.push(f);
  }
  return out;
}
// everything the server can name
let serverText = '';
for (const f of walk(join(root, 'backend/src'), ['.ts'])) serverText += '\n' + readFileSync(f, 'utf8');
for (const f of walk(join(root, 'backend/prisma'), ['.prisma'])) serverText += '\n' + readFileSync(f, 'utf8');
const serverWords = new Set(serverText.match(/[A-Za-z_][A-Za-z0-9_]*/g));

const missing = new Map();
let total = 0;
const seenKeys = new Set();
for (const f of walk(join(root, 'mobile/lib/features'), ['.dart'])) {
  const rel = relative(root, f).split(BACKSLASH).join('/');
  if (!/\/(models|data)\//.test(rel)) continue;
  const lines = readFileSync(f, 'utf8').split('\n');
  lines.forEach((line, i) => {
    if (/^\s*\/\//.test(line)) return;
    for (const m of line.matchAll(/\b(?:json|map|data|item|row|raw|payload|body|source|summary|parsed)\[\s*'([A-Za-z][A-Za-z0-9_]*)'\s*\]/g)) {
      const key = m[1];
      total++;
      seenKeys.add(key);
      if (!serverWords.has(key)) {
        if (!missing.has(key)) missing.set(key, []);
        missing.get(key).push(rel + ':' + (i + 1));
      }
    }
  });
}
console.log('key reads scanned:', total, ' distinct keys:', seenKeys.size, ' keys the server never names:', missing.size);
for (const [k, locs] of missing) console.log(k, '->', locs.slice(0, 3).join(', '), locs.length > 3 ? '(+' + (locs.length - 3) + ')' : '');
