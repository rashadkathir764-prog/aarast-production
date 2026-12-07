'use strict';
// Mini regression test for dart-metrics.cjs. Expected values follow Sonar's cognitive-complexity rules.
// usage: node dart-metrics.test.cjs   (writes only to the OS temp folder)
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');

const src = `
void braceless(int a, int b) {
  if (a == 0) return;
  try { if (b > 0) { g(); } } catch (e) { h(); }
}
void elseBlock(bool a, bool b) {
  if (a) { x(); } else { if (b) { y(); } }
}
void nullAware(int? a, int b) {
  var z = a ?? b;
}
void nested(bool a, bool b) {
  if (a) {
    for (var i = 0; i < 3; i++) {
      if (b && a) { x(); }
    }
  }
}
`;
// expected cognitive: braceless 3 (if +1, inner if +1 at nest 0 because try does not nest, catch +1);
// elseBlock 4 (if 1, else 1, inner if 1+1); nullAware 0 (?? is not counted); nested 1 + 2 + 3 + 1 = 7 (if, for at nest1, if at nest2, && once)
const expected = { braceless: 3, elseBlock: 4, nullAware: 0, nested: 7 };

const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'dart-metrics-test-'));
fs.mkdirSync(path.join(dir, 'lib'));
fs.writeFileSync(path.join(dir, 'lib', 'sample.dart'), src);
const out = path.join(dir, 'out.json');
execFileSync('node', [path.join(__dirname, 'dart-metrics.cjs'), path.join(dir, 'lib'), out], { stdio: 'pipe' });
const fns = JSON.parse(fs.readFileSync(out, 'utf8')).fns;
let failed = 0;
for (const [name, want] of Object.entries(expected)) {
  const f = fns.find((x) => x.name === name);
  const got = f ? f.cog : 'missing';
  const ok = got === want;
  if (!ok) failed++;
  console.log(`${ok ? 'PASS' : 'FAIL'} ${name}: cognitive expected ${want}, got ${got}`);
}
fs.rmSync(dir, { recursive: true, force: true });
process.exit(failed ? 1 : 0);
