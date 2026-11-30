'use strict';
const fs = require('fs'), path = require('path');
process.chdir(process.argv[2]);
function walk(d, a) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) walk(p, a); else if (e.name.endsWith('.dart')) a.push(path.relative('.', p).replace(/\\/g, '/')); } return a; }
const files = walk('.', []); const set = new Set(files); const adj = new Map();
for (const f of files) {
  const t = fs.readFileSync(f, 'utf8'); const o = []; let m; const re = /^\s*(import|export)\s+'([^']+)'/gm;
  while ((m = re.exec(t))) { const s = m[2]; const tg = s.startsWith('package:aarast_mobile/') ? s.slice(22) : (!s.includes(':') ? path.posix.normalize(path.posix.join(path.posix.dirname(f), s)) : null); if (tg && set.has(tg)) o.push(tg); }
  adj.set(f, o);
}
function cyc(start) { const q = [[start]]; const seen = new Set([start]); while (q.length) { const p = q.shift(); for (const w of adj.get(p[p.length - 1])) { if (w === start) return p.concat(start); if (!seen.has(w)) { seen.add(w); q.push(p.concat(w)); } } } return null; }
for (const s of ['features/finance/finance_api.dart', 'features/chat/chat_api.dart', 'core/routing/app_router.dart', 'features/guests/guests_api.dart']) console.log(s + '\n  ' + (cyc(s) || ['none']).join('\n  -> ') + '\n');
