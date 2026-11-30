// ARCH-03 re-derivation (t8, 2026-11-30). Read-only over git.
// For every non-merge commit reachable from <rev> whose author date is in [since, until],
// and every test file that already existed (status M with --no-renames) under
//   backend/test, backend/scripts/smoke, mobile/test (*_test.dart), admin-web/src (*.test.ts|tsx),
// count the changed lines (+/-) that carry an assertion or expectation keyword; import lines are excluded.
// Prints "<commit, first 12 hex> <author date> <count> <path>" for each commit x file with count > 0.
// Usage: node arch03-test-edits.mjs <repo> <rev> <since YYYY-MM-DD> <until YYYY-MM-DD>
import { execFileSync } from 'node:child_process';

const [repo, rev, since, until] = process.argv.slice(2);
const git = (...args) => execFileSync('git', ['-C', repo, ...args], { encoding: 'utf8', maxBuffer: 1 << 30 });

const isTest = (p) =>
  (/^backend\/test\/.+\.(ts|js)$/.test(p))
  || (/^backend\/scripts\/smoke\/.+\.(ts|js)$/.test(p))
  || (/^mobile\/test\/.+_test\.dart$/.test(p))
  || (/^admin-web\/src\/.+\.test\.(ts|tsx)$/.test(p));

const KEYWORD = /\b(assert\w*|expect\w*|equal|deepEqual|strictEqual|deepStrictEqual|notEqual|match|doesNotMatch|throws?|rejects|doesNotReject|doesNotThrow|ok|fail|toBe\w*|toEqual|toThrow\w*|toHave\w*|toContain|isTrue|isFalse|isNull|isNotNull|findsOneWidget|findsNothing|findsWidgets|findsNWidgets|findsAtLeastNWidgets)\b/;
const IMPORT = /^\s*(import\b|export\s+(\*|\{[^}]*\})\s+from\b|\}\s*from\s|from\s+['"]|(const|let|var)\s+(\{[^}]*\}|\w+)\s*=\s*require\()/;

const rows = git('log', '--no-merges', '--format=%H %ad', '--date=short', rev)
  .trim().split('\n').map((l) => l.split(' '))
  .filter(([, d]) => d >= since && d <= until)
  .reverse();

for (const [sha, date] of rows) {
  const changed = git('show', '--format=', '--name-status', '--no-renames', sha)
    .trim().split('\n').filter(Boolean).map((l) => l.split('\t'))
    .filter(([st, p]) => st === 'M' && isTest(p));
  for (const [, p] of changed) {
    let n = 0;
    for (const line of git('show', '--format=', '-U0', '--no-renames', sha, '--', p).split('\n')) {
      if (!/^[+-]/.test(line) || /^(\+\+\+|---)( |$)/.test(line)) continue;
      const body = line.slice(1);
      if (IMPORT.test(body)) continue;
      if (KEYWORD.test(body)) n += 1;
    }
    if (n > 0) console.log(`${sha.slice(0, 12)} ${date} ${n} ${p}`);
  }
}
