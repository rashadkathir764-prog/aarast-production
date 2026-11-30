// Read-only: finds `for (...) { ... }` loops (and `.map(async`, `.forEach(async`) whose
// body awaits a database-looking call (find*, count, create*, update*, delete*, upsert,
// $queryRaw). This is the N+1 shape. A heuristic list for manual review; writes nothing.
import fs from 'node:fs';
import path from 'node:path';

const root = process.argv[2];
const files = [];
(function walk(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) walk(p);
    else if (p.endsWith('.ts')) files.push(p);
  }
})(root);
files.sort();

const dbCall = /await\s+[\w.$]*\.(findMany|findFirst|findUnique|findUniqueOrThrow|findFirstOrThrow|count|create|createMany|update|updateMany|delete|deleteMany|upsert|\$queryRaw|\$executeRaw)\b/;
const loopStart = /\bfor\s*(await\s*)?\(|\.map\(\s*async|\.forEach\(\s*async/g;
let total = 0;
const rows = [];
for (const f of files) {
  const s = fs.readFileSync(f, 'utf8');
  let m;
  loopStart.lastIndex = 0;
  while ((m = loopStart.exec(s)) !== null) {
    const open = s.indexOf('{', m.index);
    if (open === -1) continue;
    let depth = 0;
    let j = open;
    for (; j < s.length; j++) {
      if (s[j] === '{') depth++;
      else if (s[j] === '}') {
        depth--;
        if (depth === 0) break;
      }
    }
    const body = s.slice(open, j + 1);
    if (dbCall.test(body)) {
      total++;
      const line = s.slice(0, m.index).split('\n').length;
      rows.push(path.relative(root, f).split(path.sep).join('/') + ':' + line);
    }
  }
}
console.log('loops_with_db_await=' + total);
for (const r of rows) console.log(r);
