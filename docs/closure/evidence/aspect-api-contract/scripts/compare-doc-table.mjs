// Compare backend routes (own extractor) with the docs-sync table in API_CONTRACT.md.
import { readFileSync } from 'node:fs';
const routes = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const md = readFileSync(process.argv[3], 'utf8');
const doc = new Set();
for (const line of md.split('\n')) {
  const m = line.match(/^\| (GET|POST|PATCH|PUT|DELETE) \| `([^`]+)` \|/);
  if (m) doc.add(m[1] + ' ' + m[2]);
}
const own = new Set(routes.map((r) => r.method + ' ' + r.path));
const onlyOwn = [...own].filter((x) => !doc.has(x));
const onlyDoc = [...doc].filter((x) => !own.has(x));
console.log('own', own.size, 'doc', doc.size);
console.log('only in own extractor:', onlyOwn.length, onlyOwn);
console.log('only in docs table:', onlyDoc.length, onlyDoc);
// duplicates
const seen = new Map();
for (const r of routes) {
  const k = r.method + ' ' + r.path;
  seen.set(k, (seen.get(k) || 0) + 1);
}
console.log('duplicate method+path:', [...seen].filter(([, n]) => n > 1));
