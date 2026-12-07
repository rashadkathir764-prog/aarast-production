// Task 13e: compares the node ports in inventory.mjs (contract id, plan-shell
// access) with what the app itself answered (route_contracts_probe_test).
// Usage: node port-check.mjs <routes.tsv> <flutter-log>
import fs from 'node:fs';

const [routesTsv, log] = process.argv.slice(2);
const mine = new Map();
for (const line of fs.readFileSync(routesTsv, 'utf8').split('\n')) {
  if (!line || line.startsWith('#') || line.startsWith('path\t')) continue;
  const c = line.split('\t');
  // shell routes: the port's path-map answer; explicit routes: the path-map
  // answer is the bracket "[path-map says X]" or, when absent, the same word.
  const g = c[3].match(/^WeddingPlanContextGate(?:\(explicit\))?:(\w+)(?: \[path-map says (\w+)\])?$/);
  const access = g ? (g[2] ?? g[1]) : '';
  mine.set(c[0], { contract: c[7], access });
}
let compared = 0;
let bad = 0;
let accessCompared = 0;
for (const line of fs.readFileSync(log, 'utf8').split('\n')) {
  if (!line.startsWith('ROUTE|')) continue;
  const [, path, contract, access] = line.trim().split('|');
  const m = mine.get(path);
  if (!m) {
    console.log(`MISSING in inventory: ${path}`);
    bad++;
    continue;
  }
  compared++;
  if (m.contract !== contract) {
    console.log(`CONTRACT DIFFERS ${path}: port=${m.contract} app=${contract}`);
    bad++;
  }
  if (m.access) {
    accessCompared++;
    if (m.access !== access) {
      console.log(`ACCESS DIFFERS ${path}: port=${m.access} app=${access}`);
      bad++;
    }
  }
}
console.log(`compared ${compared} routes (${accessCompared} with plan-shell access), differences ${bad}`);
process.exit(bad === 0 ? 0 : 1);
