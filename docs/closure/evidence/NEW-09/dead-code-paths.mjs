// Lists code paths cited in docs/**/*.md (outside archive, closure, superpowers) and root *.md
// that do not exist in the tree at the given commit, read from the root, from backend/,
// admin-web/, mobile/, or from the doc's own folder.
// Usage: node dead-code-paths.mjs <repo> <rev>
import { execFileSync } from 'node:child_process';
const [repo, rev] = process.argv.slice(2);
const git = (...a) => execFileSync('git', ['-C', repo, ...a], { encoding: 'utf8', maxBuffer: 1 << 28 });
const tree = new Set(git('ls-tree', '-r', '--name-only', rev).split('\n').filter(Boolean));
const dirs = new Set();
for (const f of tree) { const p = f.split('/'); for (let i = 1; i < p.length; i++) dirs.add(p.slice(0, i).join('/')); }
const docs = [...tree].filter((f) => f.endsWith('.md') && (f.startsWith('docs/') || !f.includes('/'))
  && !/^docs\/(archive|closure|superpowers)\//.test(f));
const re = /(?<![\w/.-])((?:backend|mobile|admin-web|scripts|deploy|src|lib|test)\/[A-Za-z0-9_\-./]+\.(?:ts|tsx|dart|mjs|cjs|js|json|prisma|ps1|sh|yml|yaml))(?![\w/-])/g;
let total = 0, dead = 0;
for (const f of docs) {
  const lines = git('show', `${rev}:${f}`).split('\n');
  lines.forEach((line, i) => {
    for (const m of line.matchAll(re)) {
      if (m[1].includes('*') || m[1].includes('<')) continue;
      total += 1;
      const cands = [m[1], `backend/${m[1]}`, `admin-web/${m[1]}`, `mobile/${m[1]}`,
        f.split('/').slice(0, -1).concat(m[1]).join('/')];
      if (!cands.some((c) => tree.has(c) || dirs.has(c))) { dead += 1; console.log(`${f}:${i + 1} ${m[1]}`); }
    }
  });
}
console.log(`SUMMARY docs=${docs.length} cited-code-paths=${total} missing=${dead}`);
