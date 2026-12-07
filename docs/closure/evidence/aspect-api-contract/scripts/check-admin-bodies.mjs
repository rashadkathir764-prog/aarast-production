// Admin-web request bodies (object literal after `body:` in apiRequest calls) vs the backend DTO class of the matched route.
// Usage: node check-admin-bodies.mjs <repoRoot> <backend-routes.json> <admin-calls.json>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';
const [root, bf] = process.argv.slice(2);
const BS = String.fromCharCode(92);
const backend = JSON.parse(readFileSync(bf, 'utf8'));
function walk(d, exts, out = []) {
  for (const n of readdirSync(d)) {
    if (['node_modules', 'dist', '.git'].includes(n)) continue;
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, exts, out);
    else if (exts.some((e) => n.endsWith(e)) && !/\.test\./.test(n)) out.push(f);
  }
  return out;
}
const tsFiles = walk(join(root, 'backend/src'), ['.ts']).filter((f) => !f.endsWith('.spec.ts'));
const cache = new Map();
const text = (f) => (cache.has(f) ? cache.get(f) : (cache.set(f, readFileSync(f, 'utf8')), cache.get(f)));
function findClass(name) {
  const re = new RegExp(String.raw`(?:export\s+)?(?:abstract\s+)?class\s+` + name + String.raw`\b([^{]*)\{`);
  for (const f of tsFiles) {
    const m = re.exec(text(f));
    if (m) return { src: text(f), header: m[1], start: m.index + m[0].length };
  }
  return null;
}
function fieldsOf(name, seen = new Set()) {
  if (seen.has(name)) return new Map();
  seen.add(name);
  const c = findClass(name);
  if (!c) return null;
  let depth = 1;
  let i = c.start;
  for (; i < c.src.length && depth > 0; i++) {
    if (c.src[i] === '{') depth++;
    else if (c.src[i] === '}') depth--;
  }
  const body = c.src.slice(c.start, i - 1);
  const fields = new Map();
  let d = 0;
  let pending = '';
  for (const l of body.split('\n')) {
    const sd = d;
    for (const ch of l) {
      if ('{(['.includes(ch)) d++;
      else if ('})]'.includes(ch)) d--;
    }
    const pm = sd === 0 && !/^\s*@/.test(l) ? l.match(/^\s*(?:readonly\s+)?([A-Za-z_]\w*)(\?|!)?\s*[:=;]/) : null;
    if (pm) {
      fields.set(pm[1], { optional: pm[2] === '?' || /@IsOptional|@ValidateIf/.test(pending + l) });
      pending = '';
    } else pending += l + '\n';
  }
  const ext = c.header.match(/extends\s+([A-Za-z0-9_.]+)(?:\(([^)]*)\))?/);
  if (ext) {
    const base = /^(PartialType|OmitType|PickType|IntersectionType)$/.test(ext[1]) ? (ext[2] || '').split(',')[0].trim() : ext[1];
    const opt = ext[1] === 'PartialType';
    const p = base && /^[A-Za-z0-9_]+$/.test(base) ? fieldsOf(base, seen) : null;
    if (p) for (const [k, v] of p) if (!fields.has(k)) fields.set(k, { optional: opt || v.optional });
  }
  return fields;
}
function bodyType(r) {
  const lines = text(join(root, r.file)).split('\n');
  const chunk = lines.slice(r.line - 1, r.line + 30).join('\n');
  const end = chunk.indexOf('{', chunk.indexOf(r.handler + '('));
  const sig = chunk.slice(0, end > 0 ? end : chunk.length);
  const m = sig.match(/@Body\([^)]*\)\s*[A-Za-z_]\w*\s*:\s*([A-Za-z_][\w.<>]*)/);
  return m ? m[1] : null;
}
function match(p, method) {
  const s = p.split('/').filter(Boolean);
  const norm = (x) => x.split('/').filter(Boolean).map((t) => (t.startsWith(':') ? ':p' : t));
  const ms = backend.filter((b) => b.method === method && norm(b.path).length === s.length && norm(b.path).every((t, i) => t === s[i] || t === ':p' || s[i] === ':p'));
  const spec = ms.filter((b) => norm(b.path).every((t, i) => t === s[i] || (t === ':p' && s[i] === ':p')));
  return spec.length ? spec : ms;
}
function objKeys(s, open) {
  let depth = 0;
  let q = null;
  const keys = [];
  let spread = false;
  let seg = '';
  for (let i = open; i < s.length; i++) {
    const c = s[i];
    if (q) {
      if (c === BS) i++;
      else if (c === q) q = null;
      continue;
    }
    if (c === "'" || c === '"' || c === '`') q = c;
    else if ('{(['.includes(c)) {
      depth++;
      if (depth === 1) seg = '';
      continue;
    } else if ('})]'.includes(c)) {
      depth--;
      if (depth === 0) {
        const t = seg.trim();
        if (t) {
          const k = t.match(/^([A-Za-z_]\w*)/);
          if (k) keys.push(k[1]);
        }
        return { keys, spread };
      }
    }
    if (depth === 1) {
      if (c === ',') {
        const t = seg.trim();
        if (t.startsWith('...')) spread = true;
        else {
          const k = t.match(/^['"]?([A-Za-z_]\w*)['"]?\s*(?::|$)/);
          if (k) keys.push(k[1]);
        }
        seg = '';
      } else seg += c;
    }
  }
  return { keys, spread };
}
const calls = JSON.parse(readFileSync(process.argv[4], 'utf8'));
let checked = 0;
let emptyOk = 0;
let ok = 0;
const bad = [];
const skipped = [];
for (const c of calls) {
  if (!c.path || c.method === 'GET' || c.method === 'DELETE') continue;
  const src = readFileSync(join(root, c.file), 'utf8');
  const lineStart = src.split('\n').slice(0, c.line - 1).join('\n').length;
  const from = src.indexOf('apiRequest', lineStart);
  const stmt = src.slice(from, from + 1500);
  const bm = stmt.match(/\bbody\s*:\s*/);
  const where = c.file + ':' + c.line + ' ' + c.method + ' ' + c.path;
  const routes = match(c.path, c.method);
  if (!routes.length) continue;
  const dtoName = bodyType(routes[0]);
  if (!bm) {
    if (dtoName) skipped.push(where + ' -> sends no body, DTO ' + dtoName);
    continue;
  }
  const afterBody = stmt.slice(bm.index + bm[0].length);
  if (afterBody[0] !== '{') {
    skipped.push(where + ' -> body is ' + afterBody.slice(0, 30).split('\n')[0] + ' (not a literal), DTO ' + dtoName);
    continue;
  }
  const open = from + bm.index + bm[0].length;
  const { keys, spread } = objKeys(src, open);
  if (!dtoName) {
    if (keys.length === 0) {
      // an empty object to a handler that reads no body is harmless (ValidationPipe has nothing to refuse)
      emptyOk++;
      continue;
    }
    bad.push(where + ' sends [' + keys + '] but the handler has no @Body DTO');
    continue;
  }
  const fields = fieldsOf(dtoName);
  if (!fields) {
    skipped.push(where + ' -> DTO ' + dtoName + ' class not found');
    continue;
  }
  checked++;
  const extra = keys.filter((k) => !fields.has(k));
  const reqMissing = spread ? [] : [...fields].filter(([k, v]) => !v.optional && !keys.includes(k)).map(([k]) => k);
  if (extra.length || reqMissing.length) bad.push(where + ' -> ' + dtoName + ': extra=[' + extra + '] requiredNotSent=[' + reqMissing + ']');
  else ok++;
}
console.log('admin write calls with a literal body checked:', checked, ' ok:', ok, ' empty {} to a handler without a body DTO (harmless):', emptyOk, ' mismatches:', bad.length, ' skipped:', skipped.length);
for (const b of bad) console.log('MISMATCH ' + b);
for (const s of skipped) console.log('SKIPPED  ' + s);
