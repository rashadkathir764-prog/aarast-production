import fs from 'node:fs';
const [,, listing, doneJson, outJson, outTxt] = process.argv;
const coords = new Map();
for (const line of fs.readFileSync(listing, 'utf8').split('\n')) {
  if (!/^[+\\| ]*---/.test(line)) continue;
  const body = line.replace(/^[+\\| ]*--- /, '');
  if (body.startsWith('project ')) continue;
  const m = body.match(/^([^:\s]+):([^:\s]+):(\S+)(?: -> (\S+))?/);
  if (!m) continue;
  coords.set(`${m[1]}:${m[2]}@${m[4] || m[3]}`, { name: `${m[1]}:${m[2]}`, version: m[4] || m[3] });
}
const done = new Set(JSON.parse(fs.readFileSync(doneJson, 'utf8')).map(x => `${x.name}@${x.version}`));
const missing = [...coords].filter(([k]) => !done.has(k)).map(([, v]) => v);
const res = await fetch('https://api.osv.dev/v1/querybatch', {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ queries: missing.map(v => ({ package: { ecosystem: 'Maven', name: v.name }, version: v.version })) }),
});
const j = await res.json();
const out = missing.map((v, i) => ({ ecosystem: 'Maven', name: v.name, version: v.version, vulns: ((j.results[i] || {}).vulns || []).map(x => x.id) }));
fs.writeFileSync(outJson, JSON.stringify(out, null, 1) + '\n');
const hits = out.filter(o => o.vulns.length);
fs.writeFileSync(outTxt, `total in tree ${coords.size}; already queried ${coords.size - missing.length}; queried now ${out.length} withHits ${hits.length}\n` + hits.map(o => `${o.name} ${o.version} ${o.vulns.join(',')}`).join('\n') + (hits.length ? '\n' : ''));
