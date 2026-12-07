// Compare client call sites (mobile + admin) with backend routes, both directions.
// Usage: node compare-routes.mjs <backend-routes.json> <mobile-calls.json> <admin-calls.json> <manual-calls.json>
import { readFileSync } from 'node:fs';

const [bf, mf, af, xf, of] = process.argv.slice(2);
const ov = of ? JSON.parse(readFileSync(of, 'utf8')) : { methods: {}, notCall: [] };
const backend = JSON.parse(readFileSync(bf, 'utf8')).map((r) => ({
  ...r,
  segs: r.path.split('/').filter(Boolean).map((s) => (s.startsWith(':') ? ':p' : s)),
}));
const mobile = JSON.parse(readFileSync(mf, 'utf8')).filter((r) => !r.prefixCheck);
const admin = JSON.parse(readFileSync(af, 'utf8')).filter((r) => r.path);
const manual = xf ? JSON.parse(readFileSync(xf, 'utf8')) : [];

const clients = [];
for (const r of mobile) {
  const where = r.file + ':' + r.line;
  if (ov.notCall.includes(where)) continue;
  const methods = r.methods.length ? r.methods : ov.methods[where] || [];
  clients.push({ side: 'mobile', where, path: r.path, methods, how: r.methods.length ? r.how : ov.methods[where] ? 'override' : '' });
}
for (const r of admin) clients.push({ side: 'admin', where: r.file + ':' + r.line, path: r.path, methods: [r.method], how: 'apiRequest' });
for (const r of manual) clients.push({ side: r.side, where: r.where, path: r.path, methods: r.methods, how: 'manual' });

function matches(path) {
  const segs = path.split('/').filter(Boolean);
  return backend.filter((b) => {
    if (b.segs.length !== segs.length) return false;
    return b.segs.every((s, i) => s === segs[i] || s === ':p' || segs[i] === ':p');
  });
}

const used = new Set();
const out = { noRoute: [], methodMismatch: [], methodUnknown: [], ok: [] };
for (const c of clients) {
  const ms = matches(c.path);
  if (!ms.length) {
    out.noRoute.push(c);
    continue;
  }
  // exact-literal matches shadow param matches
  const segs = c.path.split('/').filter(Boolean);
  const specific = ms.filter((b) => b.segs.every((s, i) => s === segs[i] || (s === ':p' && segs[i] === ':p')));
  const pool = specific.length ? specific : ms;
  if (!c.methods.length) {
    pool.forEach((b) => used.add(b.method + ' ' + b.path));
    out.methodUnknown.push({ ...c, backendMethods: [...new Set(pool.map((b) => b.method))] });
    continue;
  }
  const hit = ms.filter((b) => c.methods.includes(b.method));
  if (!hit.length) {
    out.methodMismatch.push({ ...c, backendMethods: [...new Set(ms.map((b) => b.method + ' ' + b.path))] });
    continue;
  }
  hit.forEach((b) => used.add(b.method + ' ' + b.path));
  out.ok.push(c);
}
// methodUnknown: if path has exactly one backend method alternative, count as used (done above)
const unused = backend.filter((b) => !used.has(b.method + ' ' + b.path));

console.log('clients', clients.length, 'ok', out.ok.length, 'noRoute', out.noRoute.length, 'methodMismatch', out.methodMismatch.length, 'methodUnknown', out.methodUnknown.length);
console.log('backend routes', backend.length, 'used', backend.length - unused.length, 'unused', unused.length);
if (process.env.ALL === '1') {
  console.log('\n== MATCHED (side | where | methods | path) ==');
  for (const c of out.ok) console.log([c.side, c.where, c.methods.join('|'), c.path].join(' | '));
}
console.log('\n== NO ROUTE ==');
for (const c of out.noRoute) console.log(c.side, c.where, c.methods.join('|') || '?', c.path);
console.log('\n== METHOD MISMATCH ==');
for (const c of out.methodMismatch) console.log(c.side, c.where, c.methods.join('|'), c.path, '=> backend has', c.backendMethods.join(', '));
console.log('\n== METHOD UNKNOWN ==');
for (const c of out.methodUnknown) console.log(c.side, c.where, c.path, '=> backend', c.backendMethods.join(','));
console.log('\n== UNUSED BACKEND ROUTES ==');
const byFile = new Map();
for (const b of unused) {
  if (!byFile.has(b.file)) byFile.set(b.file, []);
  byFile.get(b.file).push(b);
}
for (const [f, list] of byFile) {
  console.log('-', f, list.length);
  for (const b of list) console.log('    ', b.method, b.path, b.handler + ':' + b.line);
}
