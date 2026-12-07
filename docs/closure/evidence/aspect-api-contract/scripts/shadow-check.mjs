// Route shadowing: a parameter route registered BEFORE a static route that it also matches
// (same method, same segment count). Nest registers in declaration order inside a controller, and
// controllers in module order, so inside one controller file the order is the file order.
// Also across controllers that share a base. Read-only. Usage: node shadow-check.mjs <backend-routes.json>
import { readFileSync } from 'node:fs';
const routes = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const segs = (p) => p.split('/').filter(Boolean);
const issues = [];
for (let i = 0; i < routes.length; i++) {
  const a = routes[i];
  const sa = segs(a.path);
  if (!sa.some((s) => s.startsWith(':'))) continue;
  for (let j = 0; j < routes.length; j++) {
    if (i === j) continue;
    const b = routes[j];
    if (b.method !== a.method) continue;
    const sb = segs(b.path);
    if (sb.length !== sa.length) continue;
    if (sb.some((s) => s.startsWith(':') && !sa[sb.indexOf(s)]?.startsWith(':')) && false) continue;
    // b is the more specific one: it has a literal where a has a param, and elsewhere they agree
    let moreSpecific = false;
    let matches = true;
    for (let k = 0; k < sa.length; k++) {
      const pa = sa[k].startsWith(':');
      const pb = sb[k].startsWith(':');
      if (pa && !pb) moreSpecific = true;
      else if (!pa && pb) {
        matches = false;
        break;
      } else if (!pa && !pb && sa[k] !== sb[k]) {
        matches = false;
        break;
      }
    }
    if (!matches || !moreSpecific) continue;
    const sameFile = a.file === b.file;
    const aFirst = sameFile ? a.line < b.line : null;
    issues.push({ param: a.method + ' ' + a.path + ' @' + a.file + ':' + a.line, literal: b.method + ' ' + b.path + ' @' + b.file + ':' + b.line, sameFile, paramDeclaredFirst: aFirst });
  }
}
console.log('param route + more specific literal route (same method, same depth):', issues.length);
for (const x of issues) console.log((x.sameFile ? (x.paramDeclaredFirst ? 'SHADOWED?  ' : 'ok(order)   ') : 'cross-file  ') + x.param + '  vs  ' + x.literal);
