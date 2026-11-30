// Aspect 7 probe (read-only): parse backend/prisma/schema/*.prisma and print,
// per model, every relation (fields -> target, onDelete, onUpdate) and every
// index / unique / id. Deterministic: files and models in sorted order.
// Limit: it sees only what the schema declares. The migrations also create
// partial and expression indexes Prisma cannot express; db-probe.js reads
// those from the replayed database.
// usage: node schema-inventory.js <backend dir> <out-json>
'use strict';
const fs = require('fs');
const path = require('path');

const backend = process.argv[2];
const outJson = process.argv[3];
const dir = path.join(backend, 'prisma', 'schema');
const files = fs.readdirSync(dir).filter((f) => f.endsWith('.prisma')).sort();

const models = {};
for (const file of files) {
  const text = fs.readFileSync(path.join(dir, file), 'utf8');
  const re = /^model\s+(\w+)\s*\{([\s\S]*?)^\}/gm;
  let m;
  while ((m = re.exec(text))) {
    const name = m[1];
    const body = m[2];
    const model = { file, fields: {}, relations: [], indexes: [] };
    for (const raw of body.split(/\r?\n/)) {
      const line = raw.replace(/\/\/.*$/, '').trim();
      if (!line) continue;
      if (line.startsWith('@@')) {
        const k = line.match(/^@@(\w+)\(\[([^\]]*)\]/);
        if (k) model.indexes.push({ kind: k[1], cols: k[2].split(',').map((s) => s.trim().replace(/\(.*\)$/, '')) });
        continue;
      }
      const f = line.match(/^(\w+)\s+(\w+)(\[\])?(\?)?\s*(.*)$/);
      if (!f) continue;
      const [, fname, ftype, list, opt, attrs] = f;
      model.fields[fname] = { type: ftype, list: !!list, optional: !!opt, attrs };
      if (/@id\b/.test(attrs)) model.indexes.push({ kind: 'id', cols: [fname] });
      if (/@unique\b/.test(attrs)) model.indexes.push({ kind: 'unique', cols: [fname] });
      const r = attrs.match(/@relation\(([^)]*\][^)]*|[^)]*)\)/);
      if (r && /fields:/.test(r[1])) {
        const fields = r[1].match(/fields:\s*\[([^\]]*)\]/)[1].split(',').map((s) => s.trim());
        const od = r[1].match(/onDelete:\s*(\w+)/);
        const ou = r[1].match(/onUpdate:\s*(\w+)/);
        model.relations.push({
          field: fname,
          target: ftype,
          optional: !!opt,
          fields,
          onDelete: od ? od[1] : `(default ${opt ? 'SetNull' : 'Restrict'})`,
          onUpdate: ou ? ou[1] : '(default Cascade)',
        });
      }
    }
    models[name] = model;
  }
}

const names = Object.keys(models).sort();
const lines = [];
lines.push(`models: ${names.length}`);
let rel = 0;
const byKind = {};
for (const n of names) {
  for (const r of models[n].relations) {
    rel += 1;
    byKind[r.onDelete] = (byKind[r.onDelete] || 0) + 1;
  }
}
lines.push(`relations with fields: ${rel}`);
lines.push(`onDelete: ${Object.keys(byKind).sort().map((k) => `${k}=${byKind[k]}`).join(', ')}`);
// Foreign-key columns not covered by a leading index prefix.
lines.push('');
lines.push('== foreign keys whose columns are not the leading columns of any index/unique/id declared in the schema');
for (const n of names) {
  const mod = models[n];
  for (const r of mod.relations) {
    const covered = mod.indexes.some((ix) => r.fields.every((c, i) => ix.cols[i] === c));
    if (!covered) lines.push(`${n}.${r.fields.join('+')} -> ${r.target} onDelete=${r.onDelete} (${mod.file})`);
  }
}
lines.push('');
lines.push('== all relations: model.fields -> target onDelete onUpdate');
for (const n of names) {
  for (const r of models[n].relations) {
    lines.push(`${n}.${r.fields.join('+')} -> ${r.target} onDelete=${r.onDelete} onUpdate=${r.onUpdate}`);
  }
}
lines.push('');
lines.push('== indexes per model');
for (const n of names) {
  lines.push(`${n}: ${models[n].indexes.map((i) => `${i.kind}(${i.cols.join(',')})`).join(' ')}`);
}
lines.push('');
lines.push('== id-like String columns with no relation (no foreign key)');
for (const n of names) {
  const mod = models[n];
  const fk = new Set(mod.relations.flatMap((r) => r.fields));
  for (const [f, d] of Object.entries(mod.fields)) {
    if (d.type === 'String' && /(Id|By)$/.test(f) && f !== 'id' && !fk.has(f) && !/@id/.test(d.attrs)) lines.push(`${n}.${f}${d.optional ? '?' : ''}`);
  }
}
fs.writeFileSync(outJson, JSON.stringify(models, null, 1));
console.log(lines.join('\n'));
