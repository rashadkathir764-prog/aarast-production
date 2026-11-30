#!/usr/bin/env bash
# Aspects 12 and 9 (offline and performance), read-only checks, 2026-11-30.
# Run from Git Bash:  bash docs/closure/evidence/aspect-offline/scripts/run-all.sh
# Every output is captured with trailing spaces stripped (the root gate runs git diff --check).
cd /d/ && cd /d/projects/aarast || exit 1
E=docs/closure/evidence/aspect-offline
strip() { sed 's/[[:space:]]*$//'; }

# 9: findMany calls whose arguments never name `take`.
node $E/scripts/scan-findmany.mjs backend/src | strip > $E/findmany.txt

# 9: loops that await a database call (the N+1 shape).
node $E/scripts/scan-loop-queries.mjs backend/src | strip > $E/loops.txt

# 12: how many writes can wait on the phone, by door.
{
  echo "queued call sites (.queued( in mobile/lib): $(grep -rn '\.queued(' mobile/lib --include=*.dart | wc -l)"
  echo "serverOnly call sites (.serverOnly( in mobile/lib): $(grep -rn '\.serverOnly(' mobile/lib --include=*.dart | wc -l)"
  echo "queue entity types (entityType: ' literals), by count:"
  grep -rhn "entityType: '" mobile/lib --include=*.dart | grep -o "entityType: '[a-z_]*'" | sort | uniq -c | sort -rn
  echo "plan-scoped queue entity types in offline_tables.dart:"
  sed -n '/planScopedQueueEntityTypes = {/,/};/p' mobile/lib/core/offline/offline_tables.dart
  echo "stores that keep a waiting write or a draft (files naming SealedQueueStore, SensitiveValueVault or SharedPreferences):"
  grep -rl "SealedQueueStore\|SensitiveValueVault\|SharedPreferences" mobile/lib --include=*.dart | sort
  echo "age limit on the phone queue (any Duration(days / inDays / createdAt.isBefore under core/offline):"
  grep -rn "Duration(days\|inDays\|createdAt.isBefore" mobile/lib/core/offline || echo "none"
  echo "retry budget: SyncQueueItem.maxAutoRetries"
  grep -n "maxAutoRetries = " mobile/lib/core/offline/sync_queue.dart
  echo "isNotNow statuses:"
  grep -n "const {401, 408, 429, 502, 503, 504}" mobile/lib/core/network/api_client.dart
} 2>&1 | strip > $E/inventory-counts.txt

# 12: the server side of the seven days.
{
  grep -n "RESERVATION_TTL_HOURS\|RESPONSE_TTL_HOURS\|IN_FLIGHT_WINDOW_MS =" backend/src/platform/idempotency/idempotency.interceptor.ts | head -12
  grep -n "STALLED_RESERVATION_AGE_MS\|CLEANUP_INTERVAL_MS =\|completedAt: { not: null }" backend/src/platform/idempotency/idempotency-cleanup.scheduler.ts
  grep -n "model IdempotencyKey" -A18 backend/prisma/schema/platform.prisma | grep -n "unique\|index"
  echo "test: an expired completed key can be safely reused (idempotency-interceptor.test.ts):"
  grep -n "an expired completed key can be safely reused" backend/test/idempotency-interceptor.test.ts
} 2>&1 | strip > $E/idempotency-ttl.txt

# 12: the idempotency test file alone (no database, no network).
( cd /d/ && cd /d/projects/aarast/backend && node --test -r ts-node/register test/idempotency-interceptor.test.ts 2>&1 ) | strip | grep -v "duration_ms" > $E/idempotency-test.txt

# 12: how many tests each offline suite holds (counting, not running).
{
  for f in mobile/test/offline/*.dart mobile/test/core/offline/*.dart mobile/test/features/more/side_outboxes_test.dart mobile/test/features/chat/chat_provider_reliability_test.dart mobile/test/features/provider_portal/provider_offline_test.dart; do
    printf '%s %s\n' "$f" "$(grep -c "^\s*\(test\|testWidgets\)(" $f)"
  done
} 2>&1 | strip > $E/offline-test-counts.txt

# 9: what already measures performance, and what builds exist locally.
{
  echo "load test script: backend/scripts/load/load-test.js; npm script:"
  grep -n '"load:test"' backend/package.json
  echo "mentions of load:test or load-test in .github and scripts/gates.mjs:"
  grep -rn "load:test\|load-test" .github scripts/gates.mjs || echo "none"
  echo "admin-web/dist (a local build, ignored by git): size and gzip size"
  for f in admin-web/dist/assets/*.js admin-web/dist/assets/*.css; do
    node -e "const z=require('zlib'),fs=require('fs');const b=fs.readFileSync(process.argv[1]);console.log(process.argv[1].split('/').pop(),'bytes='+b.length,'gzip='+z.gzipSync(b).length)" "$f"
  done
  echo "mobile/build release apk (a local build, ignored by git):"
  ls -l --time-style=long-iso mobile/build/app/outputs/flutter-apk/app-release.apk | awk '{print $5" bytes", $6, $7}'
  echo "size or time budget words in the gates and the docs (none expected):"
  grep -rn -i "size budget\|bundle size\|apk size\|latency budget\|performance budget" scripts docs/qa .github || echo "none"
} 2>&1 | strip > $E/perf-existing.txt
