'use strict';
// usage: node summarize.cjs <metrics.json> <label>
const fs = require('fs');
const [file, label] = process.argv.slice(2);
const d = JSON.parse(fs.readFileSync(file, 'utf8'));
const fns = d.fns;
const pct = (arr, p) => { const s = [...arr].sort((a, b) => a - b); return s[Math.min(s.length - 1, Math.floor(s.length * p))]; };
const bucket = (arr, edges) => {
  const r = edges.map(() => 0); r.push(0);
  for (const v of arr) { let i = 0; while (i < edges.length && v > edges[i]) i++; r[i]++; }
  return r;
};
const line = (s) => console.log(s);
line(`## ${label}`);
line(`files=${d.files} lines=${d.totalLines} functions=${fns.length}`);
for (const [k, edges, th] of [['cyc', [5, 10, 15, 20, 30], 15], ['cog', [5, 10, 15, 25, 50], 15], ['len', [30, 60, 100, 200], 100], ['nest', [2, 3, 4, 5], 4]]) {
  const v = fns.map((f) => f[k]);
  const b = bucket(v, edges);
  const lab = [`<=${edges[0]}`, ...edges.slice(1).map((e, i) => `${edges[i] + 1}-${e}`), `>${edges[edges.length - 1]}`];
  line(`${k}: p50=${pct(v, 0.5)} p90=${pct(v, 0.9)} p99=${pct(v, 0.99)} max=${Math.max(...v)} | ` + lab.map((l, i) => `${l}:${b[i]}`).join(' '));
  line(`  count ${k}>${th}: ${v.filter((x) => x > th).length}`);
}
line(`cyc>10: ${fns.filter((f) => f.cyc > 10).length}; cog>15: ${fns.filter((f) => f.cog > 15).length}; cog>25: ${fns.filter((f) => f.cog > 25).length}; len>100: ${fns.filter((f) => f.len > 100).length}; nest>=5: ${fns.filter((f) => f.nest >= 5).length}`);
line('top20 by cognitive:');
const top = [...fns].sort((a, b) => b.cog - a.cog || b.cyc - a.cyc).slice(0, 20);
line('rank | cog | cyc | len | nest | file:line | name');
top.forEach((f, i) => line(`${i + 1} | ${f.cog} | ${f.cyc} | ${f.len} | ${f.nest} | ${f.file}:${f.line} | ${f.name}`));
line('top5 by cyclomatic:');
[...fns].sort((a, b) => b.cyc - a.cyc).slice(0, 5).forEach((f, i) => line(`${i + 1} | cyc ${f.cyc} | cog ${f.cog} | ${f.file}:${f.line} | ${f.name}`));
line('top5 by length:');
[...fns].sort((a, b) => b.len - a.len).slice(0, 5).forEach((f, i) => line(`${i + 1} | len ${f.len} | cyc ${f.cyc} | ${f.file}:${f.line} | ${f.name}`));
const classes = d.fileStats.flatMap((f) => f.classes.map((c) => ({ ...c, file: f.file })));
line(`classes=${classes.length}; classes with >20 methods: ${classes.filter((c) => c.methods > 20).length}; >40 methods: ${classes.filter((c) => c.methods > 40).length}; ctor deps >=8: ${classes.filter((c) => c.ctorDeps >= 8).length}; ctor deps >=12: ${classes.filter((c) => c.ctorDeps >= 12).length}`);
line('top10 classes by methods (responsibility proxy):');
[...classes].sort((a, b) => b.methods - a.methods).slice(0, 10).forEach((c, i) => line(`${i + 1} | methods ${c.methods} | ctorDeps ${c.ctorDeps} | lines ${c.lines} | ${c.file} | ${c.name}`));
line('top10 classes by constructor deps (coupling proxy):');
[...classes].sort((a, b) => b.ctorDeps - a.ctorDeps).slice(0, 10).forEach((c, i) => line(`${i + 1} | ctorDeps ${c.ctorDeps} | methods ${c.methods} | ${c.file} | ${c.name}`));
const fl = d.fileStats;
line(`files >500 lines: ${fl.filter((f) => f.lines > 500).length}; >1000: ${fl.filter((f) => f.lines > 1000).length}; >2000: ${fl.filter((f) => f.lines > 2000).length}`);
line('top5 files by lines (secondary metric):');
[...fl].sort((a, b) => b.lines - a.lines).slice(0, 5).forEach((f, i) => line(`${i + 1} | ${f.lines} | ${f.file}`));
