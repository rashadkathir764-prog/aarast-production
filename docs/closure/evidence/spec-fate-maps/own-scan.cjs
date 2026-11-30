// read-only: counts direct Prisma delegate accesses outside owner infrastructure, per context
// (approximate grep, not the project's own scanner). Usage: node own-scan.cjs <path-to-backend>
const fs = require('fs');
const path = require('path');
const root = process.argv[2];
const reg = JSON.parse(fs.readFileSync(path.join(root, 'architecture/ownership-registry.json'), 'utf8'));
const owner = {};
for (const [o, ms] of Object.entries(reg.owners)) for (const m of ms) owner[m[0].toLowerCase() + m.slice(1)] = o;
const rootToCtx = {};
for (const [c, rs] of Object.entries(reg.currentRoots)) for (const r of rs) rootToCtx[r] = c;
const files = [];
(function walk(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) walk(p); else if (p.endsWith('.ts')) files.push(p); } })(path.join(root, 'src'));
const res = {};
const re = /\b(?:prisma|tx|db|client|this\.prisma|this\.db|transaction)\.([a-z][A-Za-z]+)\.(?:findMany|findFirst|findUnique|findFirstOrThrow|findUniqueOrThrow|create|createMany|update|updateMany|upsert|delete|deleteMany|count|aggregate|groupBy)\b/g;
for (const f of files) {
  const rel = path.relative(path.join(root, 'src'), f).replace(/\\/g, '/');
  const parts = rel.split('/');
  let ctx;
  if (parts[0] === 'modules') ctx = parts[1];
  else if (parts[0] === 'platform') ctx = 'platform';
  else if (parts[0] === 'shared-kernel') continue;
  else ctx = rootToCtx[parts[0]] || 'unknown:' + parts[0];
  const inInfra = parts[0] === 'modules' && parts[2] === 'infrastructure';
  const src = fs.readFileSync(f, 'utf8');
  let m;
  while ((m = re.exec(src))) {
    const d = m[1];
    if (!(d in owner)) continue;
    const o = owner[d];
    const kind = inInfra ? (o === ctx ? 'own-infra' : 'foreign-in-infra') : (o === ctx ? 'own-outside-infra' : 'foreign-outside-infra');
    res[ctx] = res[ctx] || {};
    res[ctx][kind] = (res[ctx][kind] || 0) + 1;
  }
}
for (const c of Object.keys(res).sort()) console.log(c.padEnd(15), JSON.stringify(res[c]));
