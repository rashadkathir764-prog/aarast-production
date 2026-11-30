'use strict';
// usage: node dart-graph.cjs <mobile-dir>   (read-only)
const fs = require('fs');
const path = require('path');
const root = process.argv[2];
const lib = path.join(root, 'lib');
const L = (s) => console.log(s);
function walk(dir, acc) { for (const e of fs.readdirSync(dir, { withFileTypes: true })) { const p = path.join(dir, e.name); if (e.isDirectory()) walk(p, acc); else if (e.name.endsWith('.dart')) acc.push(p); } return acc; }
const files = walk(lib, []).map((f) => path.relative(lib, f).replace(/\\/g, '/'));
const set = new Set(files);
const owner = new Map(files.map((f) => [f, f])); // part file -> library file
const imports = new Map();
const re = /^\s*(import|export|part)\s+'([^']+)'/gm;
for (const f of files) {
  const text = fs.readFileSync(path.join(lib, f), 'utf8');
  const outs = [];
  let m;
  while ((m = re.exec(text))) {
    const [, kind, spec] = m;
    let target = null;
    if (spec.startsWith('package:aarast_mobile/')) target = spec.slice('package:aarast_mobile/'.length);
    else if (!spec.includes(':')) target = path.posix.normalize(path.posix.join(path.posix.dirname(f), spec));
    if (!target || !set.has(target)) continue;
    outs.push({ kind, target });
    if (kind === 'part') owner.set(target, f);
  }
  imports.set(f, outs);
}
const lib_of = (f) => { let x = f; const seen = new Set(); while (owner.get(x) !== x && !seen.has(x)) { seen.add(x); x = owner.get(x); } return x; };
const libs = new Set(files.map(lib_of));
const adj = new Map([...libs].map((l) => [l, new Set()]));
let rawEdges = 0;
for (const [f, outs] of imports) for (const { kind, target } of outs) {
  if (kind === 'part') continue;
  const a = lib_of(f), b = lib_of(target);
  if (a === b) continue;
  adj.get(a).add(b); rawEdges++;
}
const edges = [...adj.values()].reduce((a, s) => a + s.size, 0);
L(`## mobile (lib)`);
L(`dart files=${files.length}; libraries after merging 'part' files=${libs.size}; part files=${files.length - libs.size}; unique library edges=${edges} (raw ${rawEdges})`);
L(`density: avg fan-out=${(edges / libs.size).toFixed(2)}; edges/nodes^2=${(edges / (libs.size ** 2)).toFixed(5)}`);
const fout = new Map([...adj].map(([k, v]) => [k, v.size]));
const fin = new Map([...libs].map((l) => [l, 0])); for (const [, s] of adj) for (const t of s) fin.set(t, fin.get(t) + 1);
const top = (m, k) => [...m].sort((a, b) => b[1] - a[1]).slice(0, k).map(([f, c]) => `${c} ${f}`).join('\n    ');
const sorted = [...fout.values()].sort((a, b) => a - b);
L(`  fan-out p90=${sorted[Math.floor(sorted.length * 0.9)]} max=${sorted[sorted.length - 1]}; libs with fan-out>=20: ${sorted.filter((v) => v >= 20).length}; >=30: ${sorted.filter((v) => v >= 30).length}`);
L(`  top10 fan-out:\n    ${top(fout, 10)}`);
L(`  top10 fan-in:\n    ${top(fin, 10)}`);
function scc(nodes, adjf) {
  let idx = 0; const st = [], on = new Set(), index = new Map(), low = new Map(), out = [];
  function go(v) { index.set(v, idx); low.set(v, idx); idx++; st.push(v); on.add(v); for (const w of adjf(v)) { if (!index.has(w)) { go(w); low.set(v, Math.min(low.get(v), low.get(w))); } else if (on.has(w)) low.set(v, Math.min(low.get(v), index.get(w))); } if (low.get(v) === index.get(v)) { const c = []; let w; do { w = st.pop(); on.delete(w); c.push(w); } while (w !== v); if (c.length > 1) out.push(c); } }
  for (const v of nodes) if (!index.has(v)) go(v);
  return out;
}
const sccs = scc(libs, (v) => adj.get(v));
L(`library-level cycles (SCC>1): ${sccs.length}; libraries in cycles: ${sccs.reduce((a, c) => a + c.length, 0)}; largest: ${sccs.length ? Math.max(...sccs.map((c) => c.length)) : 0}`);
sccs.sort((a, b) => b.length - a.length).slice(0, 5).forEach((c, i) => L(`  scc${i + 1} size ${c.length}: ${c.slice(0, 5).join(', ')}${c.length > 5 ? ', ...' : ''}`));
// areas
const area = (f) => { const p = f.split('/'); if (p[0] === 'features') return 'features/' + p[1]; if (p[0] === 'core') return 'core/' + p[1]; return p.length === 1 ? 'root:' + p[0] : p[0]; };
const cm = new Map(), aadj = new Map();
for (const [a, s] of adj) for (const b of s) { const x = area(a), y = area(b); if (x === y) continue; cm.set(`${x}->${y}`, (cm.get(`${x}->${y}`) || 0) + 1); if (!aadj.has(x)) aadj.set(x, new Set()); aadj.get(x).add(y); }
const areas = new Set([...libs].map(area));
const featAreas = [...areas].filter((a) => a.startsWith('features/'));
L(`areas=${areas.size} (features=${featAreas.length}); cross-area edges=${[...cm.values()].reduce((a, b) => a + b, 0)} (${(([...cm.values()].reduce((a, b) => a + b, 0)) / edges * 100).toFixed(1)}%); distinct area pairs=${cm.size}`);
const asc = scc(areas, (v) => aadj.get(v) || []);
L(`area-level cycles (SCC>1): ${asc.length}; ${asc.map((c) => `size ${c.length}: {${c.join(',')}}`).join(' | ') || 'none'}`);
const fadj = new Map(); for (const [k] of cm) { const [x, y] = k.split('->'); if (x.startsWith('features/') && y.startsWith('features/')) { if (!fadj.has(x)) fadj.set(x, new Set()); fadj.get(x).add(y); } }
const fsc = scc(featAreas, (v) => fadj.get(v) || []);
L(`feature-to-feature cycles (SCC>1): ${fsc.length}; ${fsc.map((c) => `size ${c.length}: {${c.join(',')}}`).join(' | ') || 'none'}`);
const f2f = [...cm].filter(([k]) => k.split('->').every((x) => x.startsWith('features/')));
L(`feature->feature library edges=${f2f.reduce((a, [, c]) => a + c, 0)}; distinct feature pairs=${f2f.length}`);
const mutual = f2f.map(([k]) => k).filter((k) => { const [a, b] = k.split('->'); return cm.has(`${b}->${a}`) && a < b; });
L(`mutual feature pairs: ${mutual.length}: ${mutual.join(', ')}`);
L('top15 feature->feature edges:');
f2f.sort((a, b) => b[1] - a[1]).slice(0, 15).forEach(([k, c]) => L(`  ${c} ${k}`));
const coreToFeat = [...cm].filter(([k]) => k.startsWith('core/') && k.split('->')[1].startsWith('features/'));
L(`core->features (inversion) library edges: ${coreToFeat.reduce((a, [, c]) => a + c, 0)}`);
coreToFeat.sort((a, b) => b[1] - a[1]).slice(0, 8).forEach(([k, c]) => L(`  ${c} ${k}`));
// layers inside features
const layer = (f) => { const p = f.split('/'); if (p[0] !== 'features') return p[0] === 'core' ? 'core' : p[0]; const seg = p[2] || ''; if (['data', 'models', 'providers', 'screens', 'widgets'].includes(seg)) return seg; return 'feature-root'; };
const lv = { 'data->(screens|widgets|providers)': [], 'models->(screens|widgets|providers|data)': [], 'providers->(screens|widgets)': [], 'core->features': [], 'shared->features': [] };
const lm = new Map();
for (const [a, s] of adj) for (const b of s) {
  const x = layer(a), y = layer(b); lm.set(`${x}->${y}`, (lm.get(`${x}->${y}`) || 0) + 1);
  if (x === 'data' && ['screens', 'widgets', 'providers'].includes(y)) lv['data->(screens|widgets|providers)'].push(`${a} -> ${b}`);
  if (x === 'models' && ['screens', 'widgets', 'providers', 'data'].includes(y)) lv['models->(screens|widgets|providers|data)'].push(`${a} -> ${b}`);
  if (x === 'providers' && ['screens', 'widgets'].includes(y)) lv['providers->(screens|widgets)'].push(`${a} -> ${b}`);
  if (x === 'core' && y !== 'core' && b.startsWith('features/')) lv['core->features'].push(`${a} -> ${b}`);
  if (x === 'shared' && b.startsWith('features/')) lv['shared->features'].push(`${a} -> ${b}`);
}
L('layer-edge matrix (top 15):'); [...lm].sort((a, b) => b[1] - a[1]).slice(0, 15).forEach(([k, c]) => L(`  ${c} ${k}`));
for (const [k, v] of Object.entries(lv)) { L(`layer violation ${k}: ${v.length}`); v.slice(0, 5).forEach((x) => L(`    ${x}`)); }
// UI importing storage/network directly? screens importing data/*_api
const screenToApi = []; for (const [a, s] of adj) if (layer(a) === 'screens') for (const b of s) if (/_api\.dart$|\/data\//.test(b)) screenToApi.push(`${a} -> ${b}`);
L(`screens importing data layer directly (skipping providers): ${screenToApi.length}`); screenToApi.slice(0, 5).forEach((x) => L(`    ${x}`));
