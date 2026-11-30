// Deterministic read-only extractor: admin-web/src apiRequest(...) call sites -> JSON.
// Usage: node extract-admin.mjs <repoRoot>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = process.argv[2];
const BACKSLASH = String.fromCharCode(92);

function walk(d, out = []) {
  for (const n of readdirSync(d)) {
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, out);
    else if (/\.(ts|tsx)$/.test(n) && !/\.test\.(ts|tsx)$/.test(n)) out.push(f);
  }
  return out;
}

// returns index just after the matching close paren for the open paren at `i`
function matchParen(s, i) {
  let depth = 0;
  let q = null;
  for (let k = i; k < s.length; k++) {
    const c = s[k];
    if (q) {
      if (c === BACKSLASH) k++;
      else if (q === '`' && c === '$' && s[k + 1] === '{') {
        // skip nested expression
        let d2 = 0;
        for (let j = k + 1; j < s.length; j++) {
          if (s[j] === '{') d2++;
          else if (s[j] === '}') {
            d2--;
            if (d2 === 0) {
              k = j;
              break;
            }
          }
        }
      } else if (c === q) q = null;
      continue;
    }
    if (c === "'" || c === '"' || c === '`') q = c;
    else if (c === '(') depth++;
    else if (c === ')') {
      depth--;
      if (depth === 0) return k + 1;
    }
  }
  return -1;
}

const records = [];
for (const file of walk(join(root, 'admin-web', 'src'))) {
  const src = readFileSync(file, 'utf8');
  const rel = relative(root, file).split(BACKSLASH).join('/');
  const re = /\bapiRequest\s*(<[^()]*?(?:\([^()]*\)[^()]*?)*>)?\s*\(/g;
  let m;
  while ((m = re.exec(src))) {
    if (/export\s+async\s+function\s+apiRequest\s*$/.test(src.slice(Math.max(0, m.index - 40), m.index))) continue;
    const open = m.index + m[0].length - 1;
    const close = matchParen(src, open);
    if (close < 0) continue;
    const args = src.slice(open + 1, close - 1);
    const line = src.slice(0, m.index).split('\n').length;
    // first argument text up to a top-level comma
    let firstEnd = args.length;
    {
      let depth = 0;
      let q = null;
      for (let k = 0; k < args.length; k++) {
        const c = args[k];
        if (q) {
          if (c === BACKSLASH) k++;
          else if (q === '`' && c === '$' && args[k + 1] === '{') {
            let d2 = 0;
            for (let j = k + 1; j < args.length; j++) {
              if (args[j] === '{') d2++;
              else if (args[j] === '}') {
                d2--;
                if (d2 === 0) {
                  k = j;
                  break;
                }
              }
            }
          } else if (c === q) q = null;
          continue;
        }
        if (c === "'" || c === '"' || c === '`') q = c;
        else if ('([{'.includes(c)) depth++;
        else if (')]}'.includes(c)) depth--;
        else if (c === ',' && depth === 0) {
          firstEnd = k;
          break;
        }
      }
    }
    const first = args.slice(0, firstEnd).trim();
    const rest = args.slice(firstEnd + 1);
    const mm = rest.match(/method:\s*['"](GET|POST|PATCH|PUT|DELETE)['"]/);
    const methodVar = !mm && /method\s*[:,}]/.test(rest) ? 'dynamic' : null;
    let path = null;
    let kind = 'expr';
    const lit = first.match(/^(['"`])([\s\S]*)\1$/);
    if (lit) {
      kind = lit[1] === '`' ? 'template' : 'string';
      let t = lit[2];
      // ${...} directly after a non-slash char is a query suffix, drop it; otherwise a path param
      t = t.replace(/\$\{(?:[^{}]|\{[^{}]*\})*\}/g, (all, off) => {
        const prev = t[off - 1];
        return prev === '/' ? ':p' : '\u0000Q';
      });
      t = t.split('\u0000Q')[0];
      path = t.split('?')[0];
    }
    records.push({
      file: rel,
      line,
      first: first.length > 140 ? first.slice(0, 140) + '...' : first,
      kind,
      path,
      method: mm ? mm[1] : methodVar ? '?' : 'GET',
      methodVar,
    });
  }
}
console.log(JSON.stringify(records, null, 1));
