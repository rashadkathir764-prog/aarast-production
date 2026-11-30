// Task 13e: reads the "A11Y|" lines printed by the probe test and writes one
// row per (run, screen, guideline) with the number of failing nodes and the
// first three node labels with their measured numbers.
// Usage: node a11y-summary.mjs <out.tsv> <run-name>=<log> [<run-name>=<log> ...]
import fs from 'node:fs';

const [outFile, ...runs] = process.argv.slice(2);
if (!outFile || runs.length === 0) {
  console.error('usage: node a11y-summary.mjs <out.tsv> <name>=<log> ...');
  process.exit(2);
}
const rows = [];
for (const spec of runs) {
  const [name, log] = spec.split('=');
  const text = fs.readFileSync(log, 'utf8').replace(/\r\n/g, '\n');
  for (const line of text.split('\n')) {
    if (!line.startsWith('A11Y|')) continue;
    const parts = line.split('|');
    const [, tag, screen, guideline, result] = parts;
    const reason = parts.slice(5).join('|');
    const nodes = reason
      .split(/SemanticsNode#\d+/)
      .slice(1)
      .map((chunk) => {
        const label = (chunk.match(/label: "([^"]*)"/) ?? [])[1] ?? '(no label)';
        const rect = (chunk.match(/Rect\.fromLTRB\(([^)]*)\)/) ?? [])[1] ?? '';
        const size = (chunk.match(/found (Size\([^)]*\))/) ?? [])[1];
        const ratio = (chunk.match(/but found ([0-9.]+) for a font size of ([0-9.]+)/) ?? []);
        const measured = size ?? (ratio[1] ? `ratio ${ratio[1]} at ${ratio[2]}px` : '');
        return `${label} [${rect}] ${measured}`.trim();
      });
    rows.push([
      name,
      tag,
      screen,
      guideline,
      result,
      result === 'FAIL' ? String(Math.max(nodes.length, 1)) : '0',
      nodes.slice(0, 3).join(' ;; '),
    ]);
  }
}
const header = ['run', 'size_scale', 'screen', 'guideline', 'result', 'failing_nodes', 'first_nodes'];
fs.writeFileSync(
  outFile,
  [header, ...rows].map((r) => r.join('\t')).join('\n') + '\n',
);
const fail = rows.filter((r) => r[4] === 'FAIL').length;
const pass = rows.filter((r) => r[4] === 'PASS').length;
const other = rows.length - fail - pass;
console.log(`rows ${rows.length}, PASS ${pass}, FAIL ${fail}, other ${other}`);
