#!/usr/bin/env bash
# Reproduces every figure in result.txt. Read-only on the repository.
# Run from Git Bash: cd /d/ && cd /d/projects/aarast && bash docs/closure/evidence/aspect-complexity/run-all.sh <work-dir>
# <work-dir> is an empty folder outside the repository (holds the jscpd install and raw json).
set -u
W="${1:?work dir}"
R=D:/projects/aarast
E=$R/docs/closure/evidence/aspect-complexity/scripts
mkdir -p "$W"

echo "# 1. TypeScript function metrics (typescript from backend/node_modules; tests and .d.ts excluded)"
node "$E/ts-metrics.cjs" $R/backend $R/backend/src "$W/be.json"
node "$E/ts-metrics.cjs" $R/backend $R/admin-web/src "$W/ad.json"
node "$E/summarize.cjs" "$W/be.json" backend
node "$E/summarize.cjs" "$W/ad.json" admin-web

echo "# 2. Dart function metrics (heuristic brace matcher; no analyzer API)"
node "$E/dart-metrics.test.cjs"
node "$E/dart-metrics.cjs" $R/mobile/lib "$W/mo.json"
node "$E/summarize.cjs" "$W/mo.json" mobile

echo "# 3. dependency-cruiser 18.1.0 (the version pinned in backend/package.json)"
( cd $R/backend && npx depcruise --config .dependency-cruiser.cjs src --metrics -T json > "$W/dc-backend.json" )
( cd $R/admin-web && node ../backend/node_modules/dependency-cruiser/bin/dependency-cruise.mjs --config "$E/dc-admin-config.cjs" src --metrics -T json > "$W/dc-admin.json" )
node "$E/analyze-graph.cjs" "$W/dc-backend.json" backend backend
node "$E/analyze-graph.cjs" "$W/dc-admin.json" admin-web admin
node "$E/dart-graph.cjs" $R/mobile
echo "-- shortest import cycles through chosen mobile libraries"
node "$E/dart-cycle-example.cjs" $R/mobile/lib

echo "# 4. Duplication: jscpd 4.0.5 installed in the work dir only"
mkdir -p "$W/jscpd-tool" && ( cd "$W/jscpd-tool" && npm init -y >/dev/null 2>&1 && npm install jscpd@4.0.5 --no-audit --no-fund >/dev/null 2>&1 )
J="$W/jscpd-tool/node_modules/.bin/jscpd"
for mode in "10 80" "6 50"; do
  set -- $mode
  echo "-- min-lines $1 min-tokens $2"
  "$J" $R/backend/src --format typescript --min-lines $1 --min-tokens $2 --ignore "**/*.spec.ts,**/*.d.ts" --reporters console --silent 2>&1 | grep -i "Found"
  "$J" $R/admin-web/src --format typescript,tsx --min-lines $1 --min-tokens $2 --ignore "**/*.test.ts,**/*.test.tsx,**/*.d.ts" --reporters console --silent 2>&1 | grep -i "Found"
  "$J" $R/mobile/lib --format dart --min-lines $1 --min-tokens $2 --ignore "**/*.g.dart,**/*.freezed.dart,**/l10n/**,**/generated/**" --reporters console --silent 2>&1 | grep -i "Found"
done

echo "# 5. dart analyze"
( cd $R/mobile && dart analyze --no-fatal-warnings lib 2>&1 | tail -3 )
