// Read-only: lists every `.findMany(` call under a source folder and whether its
// argument text (balanced parens) mentions `take`. Deterministic, writes nothing.
// A call whose arguments are built elsewhere (a variable) is counted as "without take".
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
let total = 0;
let noTake = 0;
const rows = [];
for (const f of files) {
  const s = fs.readFileSync(f, 'utf8');
  let i = 0;
  while ((i = s.indexOf('.findMany(', i)) !== -1) {
    const start = i + '.findMany'.length;
    let depth = 0;
    let j = start;
    for (; j < s.length; j++) {
      if (s[j] === '(') depth++;
      else if (s[j] === ')') {
        depth--;
        if (depth === 0) break;
      }
    }
    const args = s.slice(start, j + 1);
    const line = s.slice(0, i).split('\n').length;
    const hasTake = /\btake\b/.test(args);
    total++;
    if (!hasTake) {
      noTake++;
      rows.push(path.relative(root, f).split(path.sep).join('/') + ':' + line);
    }
    i = j;
  }
}
console.log('findMany total=' + total + ' without_take=' + noTake);
for (const r of rows) console.log(r);
