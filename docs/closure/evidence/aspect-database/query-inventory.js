// Aspect 7 probe (read-only): inventory every Prisma model call in
// backend/src (TypeScript compiler API, no type checking), take the scalar
// keys of its `where` and `orderBy`, and match them against the indexes the
// schema declares (schema.json from schema-inventory.js).
// A call is "covered" when some index/unique/id of the model has its leading
// column among the where keys used with equality (a plain value, `in`, or
// `equals`), a range, or a compound unique selector. Relation filters (a key
// that is a relation field) are reported apart: they become joins/subqueries.
// A `where` built in a variable or with a spread is "dynamic-where": not
// readable statically.
// Limit: the schema does not declare the partial and expression indexes the
// migrations create, so a NOT-COVERED line here is a candidate only; the
// verdict is db-probe.js's EXPLAIN on the replayed database.
// usage: node query-inventory.js <backend dir> <schema.json> <out.tsv>
'use strict';
const fs = require('fs');
const path = require('path');

const backend = process.argv[2];
const ts = require(path.join(backend, 'node_modules', 'typescript'));
const models = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
const outTsv = process.argv[4];

const delegate = {};
for (const name of Object.keys(models)) delegate[name[0].toLowerCase() + name.slice(1)] = name;
const OPS = new Set([
  'findMany', 'findFirst', 'findFirstOrThrow', 'findUnique', 'findUniqueOrThrow', 'count', 'aggregate', 'groupBy',
  'update', 'updateMany', 'updateManyAndReturn', 'delete', 'deleteMany', 'upsert',
]);

function walk(dir, out) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p, out);
    else if (e.name.endsWith('.ts') && !e.name.endsWith('.spec.ts') && !e.name.endsWith('.d.ts')) out.push(p);
  }
  return out;
}

function propName(p) {
  if (!p.name) return null;
  if (ts.isIdentifier(p.name) || ts.isStringLiteral(p.name)) return p.name.text;
  return null;
}

// Top-level keys of a `where` object literal. AND/OR arrays are flattened
// (their keys are marked as alternatives); spreads are marked as dynamic.
function whereKeys(node, acc, mode) {
  if (!node) return;
  if (ts.isObjectLiteralExpression(node)) {
    for (const p of node.properties) {
      if (ts.isSpreadAssignment(p)) { acc.push({ key: '...spread', kind: 'dynamic', mode }); continue; }
      const k = propName(p);
      if (!k) continue;
      if (k === 'AND' || k === 'OR' || k === 'NOT') {
        const init = p.initializer;
        if (init && ts.isArrayLiteralExpression(init)) for (const el of init.elements) whereKeys(el, acc, k === 'AND' ? mode : k);
        else if (init) whereKeys(init, acc, k === 'AND' ? mode : k);
        continue;
      }
      let kind = 'eq';
      const init = ts.isShorthandPropertyAssignment(p) ? null : p.initializer;
      if (init && ts.isObjectLiteralExpression(init)) {
        const inner = init.properties.map(propName).filter(Boolean);
        if (inner.some((x) => ['some', 'every', 'none', 'is', 'isNot'].includes(x))) kind = 'relation';
        else if (inner.includes('in') || inner.includes('equals')) kind = 'eq';
        else if (inner.some((x) => ['gt', 'gte', 'lt', 'lte'].includes(x))) kind = 'range';
        else if (inner.some((x) => ['contains', 'startsWith', 'endsWith', 'search'].includes(x))) kind = 'text';
        else if (inner.includes('not')) kind = 'not';
        else kind = 'object';
      }
      acc.push({ key: k, kind, mode });
    }
  } else if (ts.isIdentifier(node)) {
    acc.push({ key: `<${node.text}>`, kind: 'dynamic', mode });
  } else {
    acc.push({ key: '<expr>', kind: 'dynamic', mode });
  }
}

function orderKeys(node) {
  const out = [];
  const visit = (n) => {
    if (!n) return;
    if (ts.isArrayLiteralExpression(n)) n.elements.forEach(visit);
    else if (ts.isObjectLiteralExpression(n)) for (const p of n.properties) { const k = propName(p); if (k) out.push(k); }
  };
  visit(node);
  return out;
}

const rows = [];
const files = walk(path.join(backend, 'src'), []);
for (const file of files) {
  const text = fs.readFileSync(file, 'utf8');
  if (!/\.(findMany|findFirst|findUnique|count|aggregate|groupBy|update|delete|upsert)/.test(text)) continue;
  const sf = ts.createSourceFile(file, text, ts.ScriptTarget.Latest, true);
  const visit = (node) => {
    if (ts.isCallExpression(node) && ts.isPropertyAccessExpression(node.expression)) {
      const op = node.expression.name.text;
      const target = node.expression.expression;
      if (OPS.has(op) && ts.isPropertyAccessExpression(target)) {
        const model = delegate[target.name.text];
        if (model) {
          const arg = node.arguments[0];
          let where = null;
          let order = null;
          let dynamicArg = false;
          if (arg && ts.isObjectLiteralExpression(arg)) {
            for (const p of arg.properties) {
              const k = propName(p);
              if (k === 'where') where = ts.isShorthandPropertyAssignment(p) ? p.name : p.initializer;
              if (k === 'orderBy') order = p.initializer;
            }
          } else if (arg) dynamicArg = true;
          const keys = [];
          if (where) whereKeys(where, keys, 'AND');
          const line = sf.getLineAndCharacterOfPosition(node.getStart()).line + 1;
          rows.push({
            file: path.relative(backend, file).replace(/\\/g, '/'),
            line, model, op, keys, order: order ? orderKeys(order) : [], dynamicArg, hasWhere: !!where,
          });
        }
      }
    }
    ts.forEachChild(node, visit);
  };
  visit(sf);
}

function coverage(r) {
  const m = models[r.model];
  if (!r.hasWhere) return r.dynamicArg ? 'dynamic-arg' : 'no-where';
  const and = r.keys.filter((k) => k.mode === 'AND');
  const scalarAnd = and.filter((k) => m.fields[k.key] && k.kind !== 'relation' && models[m.fields[k.key].type] === undefined);
  const usable = new Set(scalarAnd.filter((k) => ['eq', 'range', 'object'].includes(k.kind)).map((k) => k.key));
  // compound unique selector, e.g. where: { weddingPlanId_userId: {...} }
  for (const k of and) if (k.key.includes('_') && !m.fields[k.key]) usable.add(k.key.split('_')[0]);
  if (and.some((k) => k.kind === 'dynamic')) return 'dynamic-where';
  const hit = m.indexes.find((ix) => usable.has(ix.cols[0]));
  if (hit) return `covered:${hit.kind}(${hit.cols.join(',')})`;
  const ors = r.keys.filter((k) => k.mode === 'OR');
  if (and.length === 0 && ors.length) {
    const orCovered = ors.every((k) => m.indexes.some((ix) => ix.cols[0] === k.key));
    return orCovered ? 'covered:OR-branches' : 'NOT-COVERED(OR)';
  }
  if (and.every((k) => k.kind === 'relation' || (m.fields[k.key] && models[m.fields[k.key].type]))) return 'relation-only';
  return 'NOT-COVERED';
}

const out = ['file\tline\tmodel\top\twhere\torderBy\tcoverage'];
const tally = {};
for (const r of rows) {
  const c = coverage(r);
  r.coverage = c;
  const bucket = c.startsWith('covered') ? 'covered' : c;
  tally[bucket] = (tally[bucket] || 0) + 1;
  out.push([r.file, r.line, r.model, r.op,
    r.keys.map((k) => `${k.mode === 'AND' ? '' : k.mode + ':'}${k.key}(${k.kind})`).join(' ') || '-',
    r.order.join(',') || '-', c].join('\t'));
}
fs.writeFileSync(outTsv, out.join('\n') + '\n');
console.log(`files scanned: ${files.length}`);
console.log(`prisma model calls: ${rows.length}`);
for (const k of Object.keys(tally).sort()) console.log(`${k}: ${tally[k]}`);
// Group NOT-COVERED by model + key set.
const groups = {};
for (const r of rows.filter((x) => x.coverage.startsWith('NOT-COVERED'))) {
  const sig = `${r.model} where ${r.keys.map((k) => `${k.mode === 'AND' ? '' : k.mode + ':'}${k.key}(${k.kind})`).join(' ')}`;
  (groups[sig] = groups[sig] || []).push(`${r.file}:${r.line} ${r.op}`);
}
console.log('');
console.log('== not covered by the leading column of any index declared in the schema (grouped; candidates for db-probe.js)');
for (const sig of Object.keys(groups).sort()) console.log(`${sig}  <- ${groups[sig].join('; ')}`);
// orderBy without a matching index (where-equality columns then order column).
console.log('');
console.log('== findMany with orderBy whose first sort column follows no index after the where keys (sorted in memory; harmless on per-plan sets)');
for (const r of rows.filter((x) => x.op === 'findMany' && x.order.length)) {
  const m = models[r.model];
  const eq = new Set(r.keys.filter((k) => k.mode === 'AND' && k.kind === 'eq').map((k) => k.key));
  const first = r.order[0];
  const ok = m.indexes.some((ix) => {
    let i = 0;
    while (i < ix.cols.length && eq.has(ix.cols[i])) i += 1;
    return ix.cols[i] === first || (ix.cols.includes(first) && ix.cols.slice(0, ix.cols.indexOf(first)).every((c) => eq.has(c)));
  });
  if (!ok) console.log(`${r.model} where[${[...eq].join(',')}] orderBy ${r.order.join(',')}  <- ${r.file}:${r.line}`);
}
