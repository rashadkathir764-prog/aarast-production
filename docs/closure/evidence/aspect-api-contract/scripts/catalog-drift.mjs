// Compare Arabic literals of the backend default catalogs with the mobile starter catalogs (both directions).
import { readFileSync } from 'node:fs';
const root = process.argv[2];
const AR = /[\u0600-\u06FF]/;
function lits(file) {
  const src = readFileSync(root + '/' + file, 'utf8');
  const out = new Map();
  src.split('\n').forEach((line, i) => {
    if (/^\s*\/\//.test(line)) return;
    for (const m of line.matchAll(/(['"])((?:(?!\1)[^\\n]|\.)*)\1/g)) {
      const t = m[2].replace(/\s+/g, ' ').trim();
      if (AR.test(t) && t.length >= 4) out.set(t, (out.get(t) || []).concat(i + 1));
    }
  });
  return out;
}
const be = lits('backend/src/catalogs/reference-catalog.defaults.ts');
const mo = new Map([...lits('mobile/lib/features/finance/models/money_starter_catalog.dart'), ...lits('mobile/lib/features/tasks/models/task_starter_catalog.dart')]);
const onlyBe = [...be.keys()].filter((k) => !mo.has(k));
const onlyMo = [...mo.keys()].filter((k) => !be.has(k));
console.log('backend literals', be.size, 'mobile literals', mo.size, 'common', be.size - onlyBe.length);
console.log('only backend (' + onlyBe.length + '):', JSON.stringify(onlyBe.slice(0, 40)));
console.log('only mobile (' + onlyMo.length + '):', JSON.stringify(onlyMo.slice(0, 60)));
