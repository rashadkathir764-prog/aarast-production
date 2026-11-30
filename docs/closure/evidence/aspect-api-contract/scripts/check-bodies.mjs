// Field-level check, mobile literal request bodies vs backend DTO classes.
// ValidationPipe is whitelist + forbidNonWhitelisted (backend/src/main.ts:98-102), so a key the DTO does not
// declare is refused with 400; a required DTO key that is never sent is refused too.
// Usage: node check-bodies.mjs <repoRoot> <backend-routes.json> <mobile-calls.json> <overrides.json>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

const [root, bf, mf, of] = process.argv.slice(2);
const backend = JSON.parse(readFileSync(bf, 'utf8'));
const mobile = JSON.parse(readFileSync(mf, 'utf8')).filter((r) => !r.prefixCheck);
const ov = JSON.parse(readFileSync(of, 'utf8'));

function walk(d, out = []) {
  for (const n of readdirSync(d)) {
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, out);
    else if (n.endsWith('.ts') && !n.endsWith('.spec.ts')) out.push(f);
  }
  return out;
}
const tsFiles = walk(join(root, 'backend', 'src'));
const srcCache = new Map();
const text = (f) => {
  if (!srcCache.has(f)) srcCache.set(f, readFileSync(f, 'utf8'));
  return srcCache.get(f);
};

// ---- DTO classes
function findClass(name) {
  const re = new RegExp('export\\s+(?:abstract\\s+)?class\\s+' + name + '\\b([^{]*)\\{');
  for (const f of tsFiles) {
    const s = text(f);
    const m = re.exec(s);
    if (m) return { file: f, src: s, header: m[1], bodyStart: m.index + m[0].length };
  }
  return null;
}
function classBody(src, start) {
  let depth = 1;
  let i = start;
  for (; i < src.length && depth > 0; i++) {
    if (src[i] === '{') depth++;
    else if (src[i] === '}') depth--;
  }
  return src.slice(start, i - 1);
}
function dtoFields(name, seen = new Set()) {
  if (seen.has(name)) return { fields: new Map(), complex: true };
  seen.add(name);
  const c = findClass(name);
  if (!c) return { fields: new Map(), complex: true, missing: true };
  const body = classBody(c.src, c.bodyStart);
  const fields = new Map();
  let complex = false;
  // walk at depth 0 of the class body, collect decorators block + property
  let depth = 0;
  let pending = '';
  let line = '';
  const lines = body.split('\n');
  for (const l of lines) {
    const startDepth = depth;
    for (const ch of l) {
      if (ch === '{' || ch === '(' || ch === '[') depth++;
      else if (ch === '}' || ch === ')' || ch === ']') depth--;
    }
    if (startDepth === 0) {
      const pm = l.match(/^\s*(?:readonly\s+|public\s+|private\s+)?([A-Za-z_]\w*)(\?|!)?\s*[:=;]/);
      if (pm && !/^\s*@/.test(l)) {
        const optional = pm[2] === '?' || /@IsOptional|@ValidateIf|@Allow\(/.test(pending + l);
        fields.set(pm[1], { optional });
        pending = '';
      } else {
        pending += l + '\n';
      }
    } else {
      pending += l + '\n';
    }
  }
  const ext = c.header.match(/extends\s+([A-Za-z0-9_.]+)(?:\(([^)]*)\))?/);
  if (ext) {
    const base = ext[1];
    if (/^(PartialType|OmitType|PickType|IntersectionType)$/.test(base)) {
      complex = true; // mapped type: parent keys partly or wholly inherited
      const arg = (ext[2] || '').split(',')[0].trim();
      if (arg && /^[A-Za-z0-9_]+$/.test(arg)) {
        const p = dtoFields(arg, seen);
        for (const [k, v] of p.fields) if (!fields.has(k)) fields.set(k, { optional: base === 'PartialType' ? true : v.optional });
      }
    } else {
      const p = dtoFields(base, seen);
      for (const [k, v] of p.fields) if (!fields.has(k)) fields.set(k, v);
      if (p.complex) complex = true;
    }
  }
  return { fields, complex };
}

// ---- backend handler -> body DTO type
function bodyType(r) {
  const s = text(join(root, r.file));
  const lines = s.split('\n');
  // look from the decorator line through the handler signature (<= 30 lines)
  const chunk = lines.slice(r.line - 1, r.line + 30).join('\n');
  const end = chunk.indexOf('{', chunk.indexOf(r.handler + '('));
  const sig = chunk.slice(0, end > 0 ? end : chunk.length);
  const m = sig.match(/@Body\([^)]*\)\s*[A-Za-z_]\w*\s*:\s*([A-Za-z_][\w.<>]*)/);
  return m ? m[1] : null;
}

// ---- mobile body keys
const DART_METHOD = new Set();
function mapKeys(src, openIdx) {
  // openIdx points at '{'
  let depth = 0;
  let q = null;
  const keys = [];
  let spread = false;
  let i = openIdx;
  for (; i < src.length; i++) {
    const c = src[i];
    if (q) {
      if (c === String.fromCharCode(92)) i++;
      else if (c === q) q = null;
      continue;
    }
    if (c === "'" || c === '"') {
      if (depth === 1) {
        const m = /^(['"])([^'"\n]+)\1\s*:/.exec(src.slice(i, i + 120));
        if (m) {
          keys.push(m[2]);
          i += m[0].length - 1;
          continue;
        }
      }
      q = c;
    } else if (c === '{' || c === '(' || c === '[') depth++;
    else if (c === '}' || c === ')' || c === ']') {
      depth--;
      if (depth === 0) break;
    } else if (depth === 1 && src.slice(i, i + 3) === '...') spread = true;
  }
  return { keys, spread, end: i };
}

function matchRoutes(p, method) {
  const segs = p.split('/').filter(Boolean);
  const ms = backend.filter((b) => {
    const bs = b.path.split('/').filter(Boolean).map((s) => (s.startsWith(':') ? ':p' : s));
    return b.method === method && bs.length === segs.length && bs.every((s, i) => s === segs[i] || s === ':p' || segs[i] === ':p');
  });
  const specific = ms.filter((b) => {
    const bs = b.path.split('/').filter(Boolean).map((s) => (s.startsWith(':') ? ':p' : s));
    return bs.every((s, i) => s === segs[i] || (s === ':p' && segs[i] === ':p'));
  });
  return specific.length ? specific : ms;
}

const rows = [];
for (const r of mobile) {
  const where = r.file + ':' + r.line;
  if (ov.notCall.includes(where)) continue;
  const methods = r.methods.length ? r.methods : ov.methods[where] || [];
  const writes = methods.filter((m) => m !== 'GET' && m !== 'DELETE');
  if (!writes.length) continue;
  const src = readFileSync(join(root, r.file), 'utf8');
  // locate literal again
  const lines = src.split('\n');
  const lineStart = lines.slice(0, r.line - 1).join('\n').length + (r.line > 1 ? 1 : 0);
  const litIdx = src.indexOf(r.raw, lineStart);
  if (litIdx < 0) continue;
  const after = litIdx + r.raw.length + 1;
  let stmtEnd = src.indexOf(';', after);
  if (stmtEnd < 0) stmtEnd = after + 800;
  const nextLit = src.indexOf('/api/v1', after);
  const regionEnd = Math.min(stmtEnd, nextLit > 0 ? nextLit : stmtEnd, after + 1500);
  const region = src.slice(after, regionEnd);
  let mm = /^\s*,\s*(?:const\s*)?(?:<[^>]*>)?\s*\{/.exec(region) || /\b(?:body|payload|data)\s*:\s*(?:const\s*)?(?:<[^>]*>)?\s*\{/.exec(region);
  let info = { keys: null, spread: false, note: '' };
  if (mm) {
    const open = after + mm.index + mm[0].length - 1;
    const k = mapKeys(src, open);
    info = { keys: k.keys, spread: k.spread, note: '' };
  } else {
    info.note = 'body is a variable or helper call';
    // sweep: every 'key': literal in the 90 lines before the call (over-approximation, for manual review)
    const from = lines.slice(Math.max(0, r.line - 90), r.line).join(' ');
    const found = new Set();
    for (const t of from.matchAll(/['"]([A-Za-z][A-Za-z0-9]*)['"]\s*:/g)) found.add(t[1]);
    info.sweep = [...found];
  }
  for (const method of writes) {
    const routes = matchRoutes(r.path, method);
    rows.push({ where, path: r.path, method, info, routes });
  }
}

const out = { checked: 0, skipped: [], mismatches: [], ok: 0 };
for (const row of rows) {
  if (!row.routes.length) continue;
  const route = row.routes[0];
  const dtoName = bodyType(route);
  if (!row.info.keys) {
    const d2 = dtoName ? dtoFields(dtoName) : null;
    const sweepExtra = d2 && !d2.missing && row.info.sweep ? row.info.sweep.filter((k) => !d2.fields.has(k)) : [];
    out.skipped.push(`${row.where} ${row.method} ${row.path} -> ${dtoName || 'no DTO'}: ${row.info.note}${sweepExtra.length ? ' | sweep keys not in DTO: ' + sweepExtra.join(',') : ''}`);
    continue;
  }
  if (!dtoName) {
    if (row.info.keys.length) out.mismatches.push(`${row.where} ${row.method} ${row.path}: sends [${row.info.keys}] but ${route.handler} (${route.file}:${route.line}) declares no @Body DTO`);
    else out.skipped.push(`${row.where} ${row.method} ${row.path}: empty body, no DTO`);
    continue;
  }
  const dto = dtoFields(dtoName);
  if (dto.missing) {
    out.skipped.push(`${row.where} ${row.method} ${row.path}: DTO ${dtoName} class not found`);
    continue;
  }
  out.checked++;
  const extra = row.info.keys.filter((k) => !dto.fields.has(k));
  const requiredMissing = row.info.spread ? [] : [...dto.fields].filter(([k, v]) => !v.optional && !row.info.keys.includes(k)).map(([k]) => k);
  if (extra.length || requiredMissing.length) {
    out.mismatches.push(
      `${row.where} ${row.method} ${row.path} -> ${dtoName}${dto.complex ? ' (mapped/inherited)' : ''}: extra=[${extra}] requiredNotSent=[${requiredMissing}]${row.info.spread ? ' (spread in body)' : ''}`,
    );
  } else out.ok++;
}
console.log(`checked=${out.checked} ok=${out.ok} mismatches=${out.mismatches.length} skipped=${out.skipped.length}`);
console.log('\n== MISMATCHES (to verify by hand) ==');
for (const m of out.mismatches) console.log(m);
console.log('\n== SKIPPED (body not a literal map) ==');
for (const m of out.skipped) console.log(m);
