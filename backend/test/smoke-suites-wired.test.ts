import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";

// TEST-05 (audit 2026-11-29): 14 phase suites rotted unseen until they
// joined a gate, and five more suites (the migrations replayed against the
// schema, the reference catalog, two data migrations, the contribution
// history's 28 checks) ran in none. Every suite now runs in the full gate
// and CI, or is named here with why it does not.

const smoke = join(__dirname, "..", "scripts", "smoke");
const read = (name: string) => readFileSync(join(smoke, name), "utf8");

/** Suites the gates do not run, and why. */
const RUN_ELSEWHERE: Record<string, string> = {
  "openwa-otp-smoke.js": "needs a live OpenWA session: run by hand on the OpenWA host",
};

const root = join(__dirname, "..", "..");
const gates = readFileSync(join(root, "scripts", "gates.mjs"), "utf8");
const ci = readFileSync(join(root, ".github", "workflows", "ci.yml"), "utf8");

/** Suites run by their own npm script (run-isolated-smoke modes and files). */
const OWN_SCRIPT: Record<string, string> = {
  "schema-equivalence-smoke.js": "smoke:schema-equivalence",
  "reference-catalog-smoke.js": "smoke:reference-catalog",
  "contributor-history-migration-smoke.js": "smoke:contributor-history-migration",
  "guest-phone-migration-smoke.js": "smoke:guest-phone-migration",
};

test("every smoke suite runs in a gate, or says why not", () => {
  const aggregators = [read("all-smoke.js"), read("phases-smoke.js")].join("\n");
  // The runner and the aggregators are not suites.
  const suites = readdirSync(smoke).filter((name) =>
    /-smoke\.(js|ts)$/.test(name) &&
    !["all-smoke.js", "phases-smoke.js", "run-isolated-smoke.js"].includes(name),
  );
  assert.ok(suites.length > 40, `found ${suites.length} suites`);
  const unrun = suites.filter((name) => {
    if (aggregators.includes(`'${name}'`)) return false;
    const script = OWN_SCRIPT[name];
    if (script && gates.includes(`'${script}'`) && ci.includes(`npm run ${script}`)) return false;
    return !RUN_ELSEWHERE[name];
  });
  assert.deepEqual(unrun, [], `in no gate: ${unrun.join(", ")}`);
});
