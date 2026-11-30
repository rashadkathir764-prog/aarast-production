// Deterministic read-only extractor: mobile/lib string literals '/api/v1/...' -> JSON.
// Each record: file, line, raw literal, normalised path (query stripped, $x -> :p), method candidates.
// Usage: node extract-mobile.mjs <repoRoot>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = process.argv[2];
const BACKSLASH = String.fromCharCode(92);

function walk(d, out = []) {
  for (const n of readdirSync(d)) {
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, out);
    else if (n.endsWith('.dart')) out.push(f);
  }
  return out;
}

const CALLS = [
  [/_reads\.[A-Za-z]+\s*\(\s*(?:path:\s*)?$/, 'GET'],
  [/getJsonList\s*\($/, 'GET'],
  [/getJson\s*\($/, 'GET'],
  [/_getJsonMapList\s*\($/, 'GET'],
  [/\bblobList\s*\($/, 'GET'],
  [/\bblob\s*\($/, 'GET'],
  [/postJsonWithReceiveTimeout\s*\($/, 'POST'],
  [/postJsonWithBearer\s*\($/, 'POST'],
  [/postJson\s*\($/, 'POST'],
  [/patchJson\s*\($/, 'PATCH'],
  [/putJsonCancellable\s*\($/, 'PUT'],
  [/putJson\s*\($/, 'PUT'],
  [/deleteJsonWithData\s*\($/, 'DELETE'],
  [/deleteJson\s*\($/, 'DELETE'],
];

const records = [];
for (const file of walk(join(root, 'mobile', 'lib'))) {
  const src = readFileSync(file, 'utf8');
  const rel = relative(root, file).split(BACKSLASH).join('/');
  const lineStarts = [0];
  for (let i = 0; i < src.length; i++) if (src[i] === '\n') lineStarts.push(i + 1);
  const lineOf = (idx) => {
    let lo = 0;
    let hi = lineStarts.length - 1;
    while (lo < hi) {
      const mid = (lo + hi + 1) >> 1;
      if (lineStarts[mid] <= idx) lo = mid;
      else hi = mid - 1;
    }
    return lo + 1;
  };
  const re = /(['"])(\/api\/v1[^'"\n]*)\1/g;
  let m;
  while ((m = re.exec(src))) {
    const ls = src.lastIndexOf('\n', m.index) + 1;
    const lineText = src.slice(ls, src.indexOf('\n', m.index));
    if (/^\s*\/\//.test(lineText)) continue; // comments
    const raw = m[2];
    const isPrefixCheck = /(startsWith|endsWith|==)\s*\(?\s*$/.test(src.slice(Math.max(0, m.index - 30), m.index)) ||
      /request\.path\s*==\s*$/.test(src.slice(Math.max(0, m.index - 30), m.index));
    let p = raw.split('?')[0];
    // a $x / ${x} right after "/" is a path parameter; after any other char it is a query suffix
    p = p.replace(/\$\{[^}]*\}|\$[A-Za-z_][A-Za-z0-9_]*/g, (all, off) => (p[off - 1] === '/' ? ':p' : '\u0000Q'));
    p = p.split('\u0000Q')[0];
    // methods
    const prevSemi = src.lastIndexOf(';', m.index);
    const stmtStart = Math.max(prevSemi + 1, m.index - 320);
    let stmtEnd = src.indexOf(';', m.index);
    if (stmtEnd < 0 || stmtEnd > m.index + 700) stmtEnd = m.index + 700;
    const before = src.slice(stmtStart, m.index);
    const around = src.slice(stmtStart, stmtEnd);
    const set = new Set();
    let how = '';
    const mm = around.match(/method:\s*([^,\n]+)/);
    if (mm) {
      for (const t of mm[1].matchAll(/['"](GET|POST|PATCH|PUT|DELETE)['"]/g)) set.add(t[1]);
      if (set.size) how = 'method-arg';
    }
    const mut = before.match(/_mutation\(\s*['"](GET|POST|PATCH|PUT|DELETE)['"]\s*,\s*$/);
    if (mut) {
      set.add(mut[1]);
      how = 'mutation-helper';
    }
    if (!set.size) {
      // nearest call name immediately before (allow `_path(` wrapper, ternary operands, newlines)
      const tail = before.replace(/\s+/g, ' ');
      let best = null;
      for (const [rx, meth] of CALLS) {
        const r = new RegExp(rx.source.replace('$', '') + '\\s*(?:[^;{}]*?)$');
        const mt = tail.match(new RegExp(rx.source.replace('$', '') + '[^;]*$'));
        if (mt && (!best || mt.index > best.index)) best = { index: mt.index, meth };
      }
      if (best) {
        set.add(best.meth);
        how = 'call-name';
      }
    }
    records.push({
      file: rel,
      line: lineOf(m.index),
      raw,
      path: p,
      methods: [...set],
      how,
      prefixCheck: isPrefixCheck,
    });
  }
}
console.log(JSON.stringify(records, null, 1));
