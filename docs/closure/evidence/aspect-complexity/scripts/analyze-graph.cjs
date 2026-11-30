'use strict';
// usage: node analyze-graph.cjs <depcruise.json> <label> <backend|admin>
const fs = require('fs');
const [file, label, mode] = process.argv.slice(2);
const d = JSON.parse(fs.readFileSync(file, 'utf8'));
const L = (s) => console.log(s);
L(`## ${label}`);
L(`cruised modules (incl. external)=${d.summary.totalCruised}; dependencies=${d.summary.totalDependenciesCruised}; rule violations error=${d.summary.error} warn=${d.summary.warn} info=${d.summary.info}`);
const src = d.modules.filter((m) => m.source.startsWith('src/') && !m.source.startsWith('node_modules'));
const nodes = new Set(src.map((m) => m.source));
const adj = new Map();
let edges = 0, typeOnly = 0, circFlag = 0, external = 0;
const pkgs = new Set();
for (const m of src) {
  const outs = [];
  for (const dep of m.dependencies) {
    if (dep.coreModule) continue;
    if (dep.resolved && nodes.has(dep.resolved)) {
      if (dep.resolved === m.source) continue;
      outs.push(dep.resolved); edges++;
      if (dep.dependencyTypes.includes('type-only') || dep.dependencyTypes.includes('import-type')) typeOnly++;
      if (dep.circular) circFlag++;
    } else if (dep.resolved && dep.resolved.includes('node_modules')) {
      external++; const mm = dep.resolved.match(/node_modules\/((?:@[^/]+\/)?[^/]+)/); if (mm) pkgs.add(mm[1]);
    }
  }
  adj.set(m.source, [...new Set(outs)]);
}
const n = nodes.size;
const uniqEdges = [...adj.values()].reduce((a, v) => a + v.length, 0);
L(`source modules=${n}; unique internal edges=${uniqEdges} (raw ${edges}); type-only edges=${typeOnly}; edges flagged circular by depcruise=${circFlag}; external package imports=${external} across ${pkgs.size} packages`);
L(`density: avg fan-out=${(uniqEdges / n).toFixed(2)}; edges/nodes^2=${(uniqEdges / (n * n)).toFixed(5)}`);
// fan-in
const fin = new Map([...nodes].map((x) => [x, 0]));
for (const [, outs] of adj) for (const o of outs) fin.set(o, fin.get(o) + 1);
const fout = new Map([...adj].map(([k, v]) => [k, v.length]));
const top = (m, k) => [...m].sort((a, b) => b[1] - a[1]).slice(0, k).map(([f, c]) => `${c} ${f}`).join('\n    ');
L(`  fan-out p90=${pct([...fout.values()], 0.9)} max=${Math.max(...fout.values())}; files with fan-out>=20: ${[...fout.values()].filter((v) => v >= 20).length}; >=30: ${[...fout.values()].filter((v) => v >= 30).length}`);
L(`  top10 fan-out:\n    ${top(fout, 10)}`);
L(`  top10 fan-in:\n    ${top(fin, 10)}`);
function pct(a, p) { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length * p)]; }
// Tarjan SCC
let idx = 0; const st = []; const on = new Set(); const index = new Map(); const low = new Map(); const sccs = [];
function sc(v) {
  index.set(v, idx); low.set(v, idx); idx++; st.push(v); on.add(v);
  for (const w of adj.get(v) || []) {
    if (!index.has(w)) { sc(w); low.set(v, Math.min(low.get(v), low.get(w))); } else if (on.has(w)) low.set(v, Math.min(low.get(v), index.get(w)));
  }
  if (low.get(v) === index.get(v)) { const c = []; let w; do { w = st.pop(); on.delete(w); c.push(w); } while (w !== v); if (c.length > 1) sccs.push(c); }
}
for (const v of nodes) if (!index.has(v)) sc(v);
L(`file-level cycles (SCCs with >1 file): ${sccs.length}; files in cycles: ${sccs.reduce((a, c) => a + c.length, 0)}; largest SCC: ${sccs.length ? Math.max(...sccs.map((c) => c.length)) : 0}`);
sccs.sort((a, b) => b.length - a.length).slice(0, 5).forEach((c, i) => L(`  scc${i + 1} size ${c.length}: ${c.slice(0, 6).join(', ')}${c.length > 6 ? ', ...' : ''}`));
// type-only-free cycles? skip
// context mapping
let ctxOf;
if (mode === 'backend') {
  const ctxs = [['identity', ['auth', 'users', 'me', 'contexts']], ['planning', ['wedding-plans', 'onboarding']], ['finance', ['money', 'budget-categories', 'wedding-costs']], ['collaboration', ['sharing', 'contribution-history']], ['tasks', ['tasks']], ['guests', ['guests']], ['marketplace', ['marketplace', 'provider-dashboard']], ['messaging', ['conversations']], ['notifications', ['notifications', 'push']], ['catalog', ['catalogs']], ['media', ['media']], ['insights', ['dashboard', 'timeline']], ['backoffice', ['admin']]];
  ctxOf = (f) => {
    const p = f.split('/'); // src/<root>/...
    if (p[1] === 'modules') return p[2];
    if (p[1] === 'platform') return 'platform';
    for (const [c, roots] of ctxs) if (roots.includes(p[1])) return c;
    return 'other(' + p[1] + ')';
  };
} else {
  ctxOf = (f) => { const p = f.split('/'); return p[1] === 'features' ? 'features/' + p[2] : p[1]; };
}
const cm = new Map(); const ctxAdj = new Map();
for (const [f, outs] of adj) for (const o of outs) {
  const a = ctxOf(f), b = ctxOf(o); if (a === b) continue;
  cm.set(`${a}->${b}`, (cm.get(`${a}->${b}`) || 0) + 1);
  if (!ctxAdj.has(a)) ctxAdj.set(a, new Set()); ctxAdj.get(a).add(b);
}
const ctxs = new Set([...nodes].map(ctxOf));
L(`contexts/areas=${ctxs.size}; cross-area file edges=${[...cm.values()].reduce((a, b) => a + b, 0)} (${((([...cm.values()].reduce((a, b) => a + b, 0)) / uniqEdges) * 100).toFixed(1)}% of edges); distinct area pairs=${cm.size}`);
// area cycles
const aidx = new Map(), alow = new Map(), ast = [], aon = new Set(), asccs = []; let ai = 0;
function asc(v) { aidx.set(v, ai); alow.set(v, ai); ai++; ast.push(v); aon.add(v); for (const w of ctxAdj.get(v) || []) { if (!aidx.has(w)) { asc(w); alow.set(v, Math.min(alow.get(v), alow.get(w))); } else if (aon.has(w)) alow.set(v, Math.min(alow.get(v), aidx.get(w))); } if (alow.get(v) === aidx.get(v)) { const c = []; let w; do { w = ast.pop(); aon.delete(w); c.push(w); } while (w !== v); if (c.length > 1) asccs.push(c); } }
for (const v of ctxs) if (!aidx.has(v)) asc(v);
L(`area-level cycles (SCC>1): ${asccs.length}; ${asccs.map((c) => `{${c.join(',')}} size ${c.length}`).join('; ') || 'none'}`);
const mutual = [...cm.keys()].filter((k) => { const [a, b] = k.split('->'); return cm.has(`${b}->${a}`) && a < b; });
L(`mutual (bidirectional) area pairs: ${mutual.length}: ${mutual.slice(0, 12).join(', ')}`);
L('top15 cross-area edges:');
[...cm].sort((a, b) => b[1] - a[1]).slice(0, 15).forEach(([k, c]) => L(`  ${c} ${k}`));
// instability per area
const ca = new Map(), ce = new Map();
for (const [k, c] of cm) { const [a, b] = k.split('->'); ce.set(a, (ce.get(a) || 0) + c); ca.set(b, (ca.get(b) || 0) + c); }
L('area instability I=Ce/(Ca+Ce) (Ca=incoming file edges, Ce=outgoing):');
[...ctxs].sort().forEach((c) => { const a = ca.get(c) || 0, e = ce.get(c) || 0; L(`  ${c}: Ca=${a} Ce=${e} I=${(a + e ? e / (a + e) : 0).toFixed(2)}`); });
// layers
const layer = (f) => {
  if (/^src\/(platform|shared-kernel)\//.test(f)) return 'platform';
  if (/\.controller\.tsx?$/.test(f)) return 'controller';
  if (/\.module\.ts$/.test(f)) return 'module';
  if (/\.(dto|dtos)\.ts$/.test(f) || /\/dto\//.test(f)) return 'dto';
  if (/\/infrastructure\//.test(f) || /\.repository\.ts$/.test(f)) return 'infrastructure';
  if (/\/domain\//.test(f)) return 'domain';
  if (/\/public\//.test(f)) return 'public';
  if (/\.service\.ts$/.test(f) || /\/internal\//.test(f)) return 'service';
  return 'other';
};
if (mode === 'backend') {
  const lm = new Map();
  const viol = { 'domain->(controller|service|infrastructure)': [], 'infrastructure->(controller|service)': [], 'service->controller': [], 'dto->(service|infrastructure|controller)': [], 'controller->infrastructure (skips service)': [] };
  for (const [f, outs] of adj) for (const o of outs) {
    const a = layer(f), b = layer(o); lm.set(`${a}->${b}`, (lm.get(`${a}->${b}`) || 0) + 1);
    if (a === 'domain' && ['controller', 'service', 'infrastructure'].includes(b)) viol['domain->(controller|service|infrastructure)'].push(`${f} -> ${o}`);
    if (a === 'infrastructure' && ['controller', 'service'].includes(b)) viol['infrastructure->(controller|service)'].push(`${f} -> ${o}`);
    if (a === 'service' && b === 'controller') viol['service->controller'].push(`${f} -> ${o}`);
    if (a === 'dto' && ['service', 'infrastructure', 'controller'].includes(b)) viol['dto->(service|infrastructure|controller)'].push(`${f} -> ${o}`);
    if (a === 'controller' && b === 'infrastructure') viol['controller->infrastructure (skips service)'].push(`${f} -> ${o}`);
  }
  L('layer-edge matrix (by filename/dir classification):');
  [...lm].sort((a, b) => b[1] - a[1]).slice(0, 25).forEach(([k, c]) => L(`  ${c} ${k}`));
  for (const [k, v] of Object.entries(viol)) { L(`layer violation ${k}: ${v.length}`); v.slice(0, 6).forEach((x) => L(`    ${x}`)); }
  // controllers/services importing prisma client or PrismaService
  const prismaImporters = { controller: [], service: [], other: [] };
  for (const m of src) {
    const hit = m.dependencies.some((x) => /prisma\.service|@prisma\/client/.test(x.module));
    if (!hit) continue;
    const l = layer(m.source);
    (l === 'controller' ? prismaImporters.controller : l === 'infrastructure' ? [] : l === 'service' ? prismaImporters.service : prismaImporters.other).push(m.source);
  }
  L(`files importing PrismaService/@prisma/client outside infrastructure: controllers=${prismaImporters.controller.length} services(.service.ts|internal)=${prismaImporters.service.length} other=${prismaImporters.other.length}`);
  prismaImporters.controller.slice(0, 10).forEach((x) => L(`    controller: ${x}`));
}
