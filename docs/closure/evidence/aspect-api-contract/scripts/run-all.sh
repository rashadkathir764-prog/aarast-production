#!/usr/bin/env bash
# Reruns every read-only check of aspect-api-contract (aspects 3, 4, 5) from the repo root.
# Usage (Git Bash): cd /d/ && cd /d/projects/aarast && bash docs/closure/evidence/aspect-api-contract/scripts/run-all.sh <out-dir>
# Each result is captured with trailing spaces stripped (the root gate runs `git diff --check`).
set -u
E=docs/closure/evidence/aspect-api-contract
S=$E/scripts
OUT=${1:-$E}
D=$OUT/data
mkdir -p "$D"
strip() { sed 's/[[:space:]]*$//'; }

node $S/extract-backend.mjs . | strip > $D/backend-routes.json
node $S/extract-mobile.mjs . | strip > $D/mobile-calls.json
node $S/extract-admin.mjs . | strip > $D/admin-calls.json

node $S/compare-doc-table.mjs $D/backend-routes.json docs/backend/API_CONTRACT.md 2>&1 | strip > $OUT/docs-table-compare.txt
ALL=1 node $S/compare-routes.mjs $D/backend-routes.json $D/mobile-calls.json $D/admin-calls.json $S/manual-calls.json $S/overrides.json 2>&1 | strip > $OUT/routes-compare.txt
node $S/shadow-check.mjs $D/backend-routes.json 2>&1 | strip > $OUT/route-shadowing.txt
node $S/check-bodies.mjs . $D/backend-routes.json $D/mobile-calls.json $S/overrides.json 2>&1 | strip > $OUT/bodies-mobile.txt
node $S/check-admin-bodies.mjs . $D/backend-routes.json $D/admin-calls.json 2>&1 | strip > $OUT/bodies-admin.txt
node $S/response-keys.mjs . 2>&1 | strip > $OUT/response-keys-mobile.txt
node $S/admin-keys.mjs . 2>&1 | strip > $OUT/response-keys-admin.txt
node $S/doc-identifiers.mjs . 2>&1 | strip > $OUT/doc-identifiers.txt
node $S/dup-strings.mjs . 14 2>&1 | strip > $OUT/strings-duplicates.txt
node $S/lang-scan.mjs . 2>&1 | strip > $OUT/lang-scan.txt
node $S/catalog-drift.mjs . 2>&1 | strip > $OUT/catalog-drift.txt
node $S/code-text-parity.mjs . 2>&1 | strip > $OUT/code-text-parity.txt
{ node scripts/docs-sync.mjs --check 2>&1; echo "exit=$?"; } | strip > $OUT/docs-sync.txt
{ node scripts/docs-verify.mjs 2>&1; echo "exit=$?"; } | strip > $OUT/docs-verify.txt
