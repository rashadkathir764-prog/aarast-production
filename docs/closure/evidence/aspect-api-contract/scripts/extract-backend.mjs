// Deterministic read-only extractor: backend controllers -> routes JSON.
// Usage: node extract-backend.mjs <repoRoot>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = process.argv[2];
const BACKSLASH = String.fromCharCode(92);

function walk(d, out = []) {
  for (const n of readdirSync(d)) {
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, out);
    else if (n.endsWith('.controller.ts')) out.push(f);
  }
  return out;
}

const routes = [];
for (const file of walk(join(root, 'backend', 'src'))) {
  const src = readFileSync(file, 'utf8');
  const re = /@(Controller|Get|Post|Patch|Put|Delete|All)\s*\(\s*(?:\[([^\]]*)\]|(?:(['"`])([^'"`]*)\3))?/g;
  let base = '';
  let m;
  while ((m = re.exec(src))) {
    const line = src.slice(0, m.index).split('\n').length;
    const arg = m[4] !== undefined ? m[4] : '';
    if (m[1] === 'Controller') {
      base = arg;
      continue;
    }
    const full =
      '/' +
      [base, arg]
        .map((s) => s.replace(/^\/+|\/+$/g, ''))
        .filter(Boolean)
        .join('/');
    const after = src.slice(m.index + m[0].length, m.index + m[0].length + 1500);
    const h = after.match(/\n\s*(?:async\s+)?([A-Za-z0-9_]+)\s*\(/);
    routes.push({
      method: m[1].toUpperCase(),
      path: full,
      handler: h ? h[1] : '?',
      file: relative(root, file).split(BACKSLASH).join('/'),
      line,
    });
  }
}
console.log(JSON.stringify(routes, null, 1));
