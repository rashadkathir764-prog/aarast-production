// Aspect 7 probe, version 2 (correction round 1, 2026-11-30).
// What changed from db-probe.js: the writes section no longer rolls the
// transaction back. The first version tried every write between SAVEPOINT and
// RELEASE SAVEPOINT inside a transaction that ended in ROLLBACK; a deferred
// constraint trigger (DEFERRABLE INITIALLY DEFERRED) runs at COMMIT or at SET
// CONSTRAINTS ... IMMEDIATE, never at RELEASE SAVEPOINT, so every "ACCEPTED"
// the first version printed only meant "no immediate constraint objected".
// Version 2: each attempt runs in its own transaction that is really committed
// (the fixture is committed first, with its own deferred checks passing). The
// outcome is "refused at statement N" (an immediate constraint) or "refused at
// COMMIT" (a deferred trigger) or "accepted and committed". The throwaway
// databases are dropped at the end, which is the cleanup. A short method check
// shows the old method's blind spot next to the new method.
// Everything else (catalog reads, EXPLAIN, timed delete) is the version 1 code;
// the timed section now starts with SET CONSTRAINTS ALL IMMEDIATE so its
// synthetic rows are validated by the deferred triggers too.
//
// Replays every migration on a throwaway PostgreSQL that this probe's runner
// started in its own Docker container (the digest production pins), then reads
// the real catalog:
//   1. schema vs migrations (prisma migrate diff, both directions),
//   2. foreign keys, their ON DELETE action, and whether an index leads with
//      the referencing column,
//   3. append-only triggers, deferred triggers and CHECK constraints, tried with
//      really committed writes,
//   4. EXPLAIN (sequential scans disabled) of the queries the static
//      inventory found with no leading index, plus controls,
//   5. one foreign key without an index, timed on synthetic rows.
// The base URL comes from the environment (PROBE_PG_URL) and is never
// printed; error text is scrubbed of URLs. Both databases are dropped.
// PROBE_PRISMA_CONFIG (optional): a prisma config file passed with --config, so
// the project's prisma.config.ts (which loads backend/.env) is not used.
// usage: node db-probe-v2.js <backend dir>
'use strict';
const path = require('path');
const { spawnSync } = require('child_process');

const backend = process.argv[2];
const { PrismaClient } = require(path.join(backend, 'node_modules', '@prisma', 'client'));
const prismaCli = path.join(backend, 'node_modules', 'prisma', 'build', 'index.js');
const scrub = (s) => String(s).replace(/postgres(ql)?:\/\/\S+/g, '[url]');

function withDb(url, name) {
  const u = new URL(url);
  u.pathname = '/' + name;
  u.search = '';
  return u.toString();
}
function prisma(args, env) {
  const cfg = process.env.PROBE_PRISMA_CONFIG ? ['--config', process.env.PROBE_PRISMA_CONFIG] : [];
  const r = spawnSync(process.execPath, [prismaCli, ...args, ...cfg], {
    cwd: backend, env: { ...process.env, ...env }, encoding: 'utf8', maxBuffer: 16 * 1024 * 1024, timeout: 600_000,
  });
  return { status: r.status, out: scrub(`${r.stdout || ''}${r.stderr || ''}`) };
}
async function plan(tx, sql) {
  const rows = await tx.$queryRawUnsafe(`EXPLAIN ${sql}`);
  return rows.map((r) => r['QUERY PLAN'].trim()).join(' | ');
}
const firstErrorLine = (e) => {
  const text = scrub(`${e.meta?.message || ''}\n${e.message}`);
  const line = text.split(/\r?\n/).filter((l) => /ERROR|violat|append-only|constraint|invalid|does not match|not being erased/i.test(l)).slice(-1)[0];
  return (line || text.split(/\r?\n/).filter((l) => l.trim()).slice(-1)[0] || 'unknown error').trim().slice(0, 220);
};

const EXPLAINS = [
  // label, source of the query, SQL equivalent
  ['control: payments of one cost', 'wedding-costs (CostPayment by weddingCostId)',
    `SELECT id FROM "CostPayment" WHERE "weddingCostId" = 'x' ORDER BY "paidAt"`],
  ['control: costs of one plan', 'finance (WeddingCost by weddingPlanId,status)',
    `SELECT id FROM "WeddingCost" WHERE "weddingPlanId" = 'x' AND status = 'OPEN'`],
  ['control: contribution dedupe key (NEW-754)', 'contribution-history (unique contributorTenureId,dedupeKey)',
    `SELECT id FROM "ContributionEvent" WHERE "contributorTenureId" = 'x' AND "dedupeKey" = 'k'`],
  ['control: what an actor contributed in a plan (relation filters)', 'src/modules/collaboration/infrastructure/sharing.repository.ts:388, contributor-scope.repository.ts:15',
    `SELECT DISTINCT "entityId" FROM "ContributionEvent" WHERE "historyScopeId" IN (SELECT id FROM "ContributorHistoryScope" WHERE "weddingPlanId" = 'x') AND "contributorTenureId" IN (SELECT id FROM "ContributorTenure" WHERE "actorUserId" = 'u') AND "entityType" IN ('TASK') AND action IN ('CREATED') AND "entityId" IS NOT NULL`],
  ['FK action: guests of a deleted group (ON DELETE SET NULL)', 'DELETE /api/v1/guest-groups/:id (guests.service.ts:795)',
    `SELECT 1 FROM "Guest" WHERE "groupId" = 'x'`],
  ['FK action: accounts whose active plan is purged (ON DELETE SET NULL)', 'hourly plan purge (plan-deletion-purge.scheduler.ts:16)',
    `SELECT 1 FROM "User" WHERE "activeWeddingPlanId" = 'x'`],
  ['FK action: requests naming a deleted service (ON DELETE SET NULL)', 'a provider deletes a service',
    `SELECT 1 FROM "QuoteRequest" WHERE "serviceId" = 'x'`],
  ['hourly booking reminders', 'src/modules/marketplace/infrastructure/marketplace-booking.repository.ts:519 (booking-reminders.scheduler.ts:17, every hour)',
    `SELECT id FROM "Booking" WHERE status = 'CONFIRMED' AND "eventDate" >= now() AND "eventDate" <= now() + interval '2 days' ORDER BY "eventDate", id`],
  ['hourly booking auto-complete', 'src/modules/marketplace/infrastructure/marketplace-booking.repository.ts:325 (bookings.service.ts:662)',
    `SELECT id FROM "Booking" WHERE status = 'CONFIRMED' AND "eventDate" < now() - interval '2 days' AND "completedAt" IS NULL AND "notHappenedAt" IS NULL`],
  ['daily read-notification retention', 'src/modules/notifications/infrastructure/notifications-retention.scheduler.ts:16',
    `SELECT id FROM "Notification" WHERE "readAt" < now() - interval '180 days'`],
  ['otp cleanup', 'src/modules/identity/infrastructure/auth-cleanup.repository.ts:67',
    `SELECT id FROM "OtpCode" WHERE "expiresAt" < now()`],
  ['erasure: private costs of an account', 'src/modules/finance/infrastructure/finance-port.service.ts:135,154',
    `SELECT id FROM "WeddingCost" WHERE "privateToUserId" = 'x'`],
  ['erasure: private tasks of an account', 'src/modules/tasks/infrastructure/tasks-port.service.ts:341',
    `SELECT id FROM "WeddingTask" WHERE "privateToUserId" = 'x'`],
  ['erasure: invites an account sent', 'src/modules/collaboration/infrastructure/collaboration-erasure.service.ts:79',
    `SELECT id FROM "PlanInvite" WHERE "inviterUserId" = 'x'`],
  ['erasure: conversation events by actor', 'src/modules/messaging/infrastructure/messaging-erasure.service.ts:82',
    `SELECT id FROM "ConversationEvent" WHERE "actorUserId" = 'x'`],
  ['hourly scan start (CODE-01)', 'src/modules/planning/infrastructure/plan-read.service.ts:78',
    `SELECT id FROM "WeddingPlan" WHERE status IN ('PLANNING','ARCHIVED')`],
  ['expired pending offers of a conversation', 'src/modules/marketplace/infrastructure/quote-read.service.ts:243',
    `SELECT o.id FROM "QuoteOffer" o JOIN "QuoteRequest" r ON r.id = o."quoteRequestId" WHERE r."conversationId" = 'x' AND o.status = 'PENDING' AND o."validUntil" <= now() ORDER BY o."validUntil" DESC LIMIT 20`],
  ['readable bookings of a plan', 'src/modules/marketplace/infrastructure/quote-read.service.ts:31',
    `SELECT b.id FROM "Booking" b JOIN "QuoteRequest" r ON r.id = b."quoteRequestId" WHERE r."weddingPlanId" = 'x' AND b.status IN ('REQUESTED','CONFIRMED')`],
];

// One fixture per attempt, committed: a cost of 1000 with 400 paid and a ledger
// of one payment of 400, plus one fresh audit row. The fixture's own deferred
// checks must pass at its COMMIT, which already shows the triggers run.
async function makeFixture(db, n) {
  const k = `p7${n}`;
  await db.$transaction(async (tx) => {
    const ex = (sql) => tx.$executeRawUnsafe(sql);
    await ex(`INSERT INTO "User" (id, name, "updatedAt") VALUES ('${k}u', 'probe', now())`);
    await ex(`INSERT INTO "WeddingPlan" (id, "ownerUserId", title, "updatedAt") VALUES ('${k}p', '${k}u', 'probe', now())`);
    await ex(`INSERT INTO "BudgetCategory" (id, "weddingPlanId", name, "normalizedName", "updatedAt") VALUES ('${k}c', '${k}p', 'probe', 'probe', now())`);
    await ex(`INSERT INTO "WeddingCost" (id, "weddingPlanId", "budgetCategoryId", title, "totalAmount", "paidAmount", status, "updatedAt") VALUES ('${k}k', '${k}p', '${k}c', 'probe', 1000, 400, 'PARTIALLY_PAID', now())`);
    await ex(`INSERT INTO "CostPayment" (id, "weddingCostId", amount) VALUES ('${k}pay', '${k}k', 400)`);
    await ex(`INSERT INTO "AdminAuditLog" (id, "eventId", "actorUserId", "actorAdminRole", action, method, route, phase)
      VALUES ('${k}a', '${k}e', '${k}u', (enum_range(NULL::"AdminRole"))[1], 'probe', 'POST', '/probe', (enum_range(NULL::"AdminAuditPhase"))[1])`);
  });
  return k;
}
// Runs the steps in ONE transaction and really commits. Returns where it was stopped.
async function tryWrites(db, steps) {
  let done = 0;
  try {
    await db.$transaction(async (tx) => {
      for (const s of steps) { await tx.$executeRawUnsafe(s); done += 1; }
    });
    return 'ACCEPTED and committed';
  } catch (e) {
    const where = done === steps.length ? 'refused at COMMIT (a deferred trigger)' : `refused at statement ${done + 1} (an immediate constraint)`;
    return `${where}: ${firstErrorLine(e)}`;
  }
}

(async () => {
  const base = process.env.PROBE_PG_URL;
  if (!base) throw new Error('PROBE_PG_URL is not set');
  const admin = new PrismaClient({ datasources: { db: { url: withDb(base, 'postgres') } } });
  const main = 'aspect7_main';
  const shadow = 'aspect7_shadow';
  const mainUrl = withDb(base, main);
  const shadowUrl = withDb(base, shadow);
  await admin.$executeRawUnsafe(`DROP DATABASE IF EXISTS "${main}" WITH (FORCE)`);
  await admin.$executeRawUnsafe(`DROP DATABASE IF EXISTS "${shadow}" WITH (FORCE)`);
  await admin.$executeRawUnsafe(`CREATE DATABASE "${main}"`);
  await admin.$executeRawUnsafe(`CREATE DATABASE "${shadow}"`);
  const version = await admin.$queryRawUnsafe('SHOW server_version');
  console.log(`server_version: ${version[0].server_version}`);
  try {
    // 1. migrations
    const deploy = prisma(['migrate', 'deploy'], { DATABASE_URL: mainUrl });
    console.log(`== migrate deploy: exit ${deploy.status}`);
    if (deploy.status !== 0) { console.log(deploy.out); throw new Error('migrate deploy failed'); }
    const db = new PrismaClient({ datasources: { db: { url: mainUrl } } });
    const applied = await db.$queryRawUnsafe('SELECT count(*)::int AS n FROM "_prisma_migrations" WHERE finished_at IS NOT NULL');
    console.log(`migrations applied: ${applied[0].n}`);

    // 2. schema vs migrations
    const d1 = prisma(['migrate', 'diff', '--from-migrations', 'prisma/migrations', '--to-schema-datamodel', 'prisma/schema',
      '--shadow-database-url', shadowUrl, '--exit-code'], { DATABASE_URL: mainUrl });
    console.log(`== migrate diff --from-migrations prisma/migrations --to-schema-datamodel prisma/schema --exit-code: exit ${d1.status} (0 = no difference, 2 = difference)`);
    console.log(d1.out.trim().split(/\r?\n/).map((l) => `  ${l}`).join('\n'));
    const d2 = prisma(['migrate', 'diff', '--from-url', mainUrl, '--to-schema-datamodel', 'prisma/schema', '--script', '--exit-code'], { DATABASE_URL: mainUrl });
    console.log(`== migrate diff --from-url <replayed db> --to-schema-datamodel prisma/schema --script --exit-code: exit ${d2.status}`);
    console.log(d2.out.trim().split(/\r?\n/).map((l) => `  ${l}`).join('\n'));

    // 3. catalog
    const fks = await db.$queryRawUnsafe(`
      SELECT c.conname, c.conrelid::regclass::text AS tbl, c.confrelid::regclass::text AS ref, c.confdeltype::text AS del,
        (SELECT string_agg(a.attname, ',' ORDER BY k.ord) FROM unnest(c.conkey) WITH ORDINALITY k(attnum, ord)
           JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = k.attnum) AS cols,
        (SELECT string_agg(ic.relname || CASE WHEN i.indpred IS NOT NULL THEN ' (partial)' ELSE '' END, '; ' ORDER BY ic.relname)
           FROM pg_index i JOIN pg_class ic ON ic.oid = i.indexrelid
           WHERE i.indrelid = c.conrelid AND i.indkey[0] = c.conkey[1]) AS leading_index
      FROM pg_constraint c JOIN pg_namespace n ON n.oid = c.connamespace
      WHERE c.contype = 'f' AND n.nspname = 'public'
      ORDER BY 2, 1`);
    const delName = { a: 'NO ACTION', r: 'RESTRICT', c: 'CASCADE', n: 'SET NULL', d: 'SET DEFAULT' };
    const tally = {};
    for (const f of fks) tally[delName[f.del]] = (tally[delName[f.del]] || 0) + 1;
    console.log(`== foreign keys in the replayed database: ${fks.length} (${Object.keys(tally).sort().map((k) => `${k} ${tally[k]}`).join(', ')})`);
    const bare = fks.filter((f) => !f.leading_index);
    console.log(`foreign keys with no index whose first column is the referencing column: ${bare.length}`);
    for (const f of bare) console.log(`  ${f.tbl}(${f.cols}) -> ${f.ref} ON DELETE ${delName[f.del]}`);
    console.log('foreign keys whose referenced row deletion reaches money or audit tables (CASCADE / SET NULL into them):');
    const moneyTables = new Set(['"WeddingCost"', '"CostPayment"', '"PaymentSchedule"', '"FundingSource"', '"LoanRepayment"', '"BudgetCategory"', '"CostReceipt"', '"ContributionEvent"', '"ContributorTenure"', '"AdminAuditLog"', '"QuoteOffer"', '"Booking"', '"QuoteRequest"']);
    for (const f of fks.filter((x) => moneyTables.has(x.tbl) && (x.del === 'c' || x.del === 'n'))) {
      console.log(`  ${f.tbl}(${f.cols}) -> ${f.ref} ON DELETE ${delName[f.del]}`);
    }
    const idxTotal = await db.$queryRawUnsafe(`SELECT count(*)::int AS n, count(*) FILTER (WHERE i.indpred IS NOT NULL)::int AS partial,
        count(*) FILTER (WHERE i.indexprs IS NOT NULL)::int AS expr FROM pg_index i JOIN pg_class c ON c.oid = i.indrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public'`);
    console.log(`indexes in the replayed database: ${idxTotal[0].n} (partial ${idxTotal[0].partial}, on expressions ${idxTotal[0].expr})`);
    const checks = await db.$queryRawUnsafe(`SELECT count(*)::int AS n FROM pg_constraint c JOIN pg_namespace n ON n.oid = c.connamespace WHERE c.contype = 'c' AND n.nspname = 'public'`);
    console.log(`CHECK constraints: ${checks[0].n}`);
    const trg = await db.$queryRawUnsafe(`SELECT t.tgname, c.relname FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace WHERE NOT t.tgisinternal AND n.nspname = 'public' ORDER BY 2, 1`);
    console.log(`user triggers: ${trg.map((t) => `${t.relname}.${t.tgname}`).join(', ')}`);
    const deferred = await db.$queryRawUnsafe(`SELECT t.tgname, c.relname, t.tginitdeferred AS initially_deferred FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace WHERE NOT t.tgisinternal AND t.tgdeferrable AND n.nspname = 'public' ORDER BY 2, 1`);
    console.log(`deferrable constraint triggers (they run at COMMIT, not at the statement): ${deferred.length}`);
    for (const t of deferred) console.log(`  ${t.relname}.${t.tgname} (initially ${t.initially_deferred ? 'deferred' : 'immediate'})`);
    const moneyTypes = await db.$queryRawUnsafe(`SELECT table_name, column_name, data_type, numeric_precision, numeric_scale
        FROM information_schema.columns WHERE table_schema = 'public'
        AND (column_name ILIKE '%amount%' OR column_name ILIKE '%price%' OR column_name ILIKE '%budget%' OR column_name ILIKE '%cost%')
        AND data_type NOT IN ('text', 'boolean', 'timestamp without time zone', 'USER-DEFINED', 'jsonb', 'ARRAY')
        ORDER BY 1, 2`);
    console.log('money-named numeric columns: ' + moneyTypes.map((c) => `${c.table_name}.${c.column_name} ${c.data_type}(${c.numeric_precision ?? ''},${c.numeric_scale ?? ''})`).join('; '));
    const floats = await db.$queryRawUnsafe(`SELECT table_name, column_name FROM information_schema.columns WHERE table_schema = 'public'
        AND data_type IN ('double precision', 'real') ORDER BY 1, 2`);
    console.log(`float columns: ${floats.map((c) => `${c.table_name}.${c.column_name}`).join(', ') || 'none'}`);

    // 4a. method check: the blind spot of version 1, shown next to the fix
    console.log('== method check (why version 1 was wrong): a paid figure that disagrees with the ledger, in one transaction');
    {
      const k = await makeFixture(db, 0);
      const probeRelease = await db.$transaction(async (tx) => {
        await tx.$executeRawUnsafe('SAVEPOINT s');
        await tx.$executeRawUnsafe(`UPDATE "WeddingCost" SET "paidAmount" = 100 WHERE id = '${k}k'`);
        await tx.$executeRawUnsafe('RELEASE SAVEPOINT s');
        try {
          await tx.$executeRawUnsafe('SET CONSTRAINTS ALL IMMEDIATE');
          return 'no error';
        } catch (e) { return `error: ${firstErrorLine(e)}`; }
      }).catch((e) => `error at the transaction end: ${firstErrorLine(e)}`);
      console.log(`  version 1 method: UPDATE, RELEASE SAVEPOINT -> no error (a deferred trigger does not run there); then SET CONSTRAINTS ALL IMMEDIATE -> ${probeRelease}`);
    }

    // 4b. writes tried, each in its own really committed transaction
    console.log('== writes tried (each in its own transaction that is really committed; synthetic rows only)');
    console.log('   outcomes: refused at statement N = an immediate constraint stopped it; refused at COMMIT = a deferred trigger stopped it; ACCEPTED and committed = nothing in the database stopped it');
    const ATTEMPTS = [
      ['payment of a negative amount', (k) => [`INSERT INTO "CostPayment" (id, "weddingCostId", amount) VALUES ('${k}neg', '${k}k', -5)`]],
      ['paid above the total', (k) => [`UPDATE "WeddingCost" SET "paidAmount" = 1500 WHERE id = '${k}k'`]],
      ['paid figure that disagrees with its ledger (ledger 400, figure set to 100)', (k) => [`UPDATE "WeddingCost" SET "paidAmount" = 100 WHERE id = '${k}k'`]],
      ['a payment that takes the ledger past the total (ledger 400 + 900 > total 1000), figure untouched', (k) => [`INSERT INTO "CostPayment" (id, "weddingCostId", amount) VALUES ('${k}over', '${k}k', 900)`]],
      ['a payment of 100 with the paid figure untouched (ledger 500, figure 400)', (k) => [`INSERT INTO "CostPayment" (id, "weddingCostId", amount) VALUES ('${k}lag', '${k}k', 100)`]],
      ['cost marked PAID while the ledger holds 400 of 1000 (figure untouched)', (k) => [`UPDATE "WeddingCost" SET status = 'PAID' WHERE id = '${k}k'`]],
      ['control: a payment of 100 together with the figure set to 500, one transaction', (k) => [
        `INSERT INTO "CostPayment" (id, "weddingCostId", amount) VALUES ('${k}ok', '${k}k', 100)`,
        `UPDATE "WeddingCost" SET "paidAmount" = 500 WHERE id = '${k}k'`]],
      ['funding source of a negative amount', (k) => [`INSERT INTO "FundingSource" (id, "weddingPlanId", kind, "sourceName", amount, "updatedAt") VALUES ('${k}f', '${k}p', 'SAVINGS', 'probe', -1, now())`]],
      ['plan in an unsupported currency', (k) => [`UPDATE "WeddingPlan" SET currency = 'EUR' WHERE id = '${k}p'`]],
      ['edit a recorded payment', (k) => [`UPDATE "CostPayment" SET amount = 1 WHERE id = '${k}pay'`]],
      ['delete a recorded payment', (k) => [`DELETE FROM "CostPayment" WHERE id = '${k}pay'`]],
      ['delete a cost that has a payment', (k) => [`DELETE FROM "WeddingCost" WHERE id = '${k}k'`]],
      ['delete a plan that has money', (k) => [`DELETE FROM "WeddingPlan" WHERE id = '${k}p'`]],
      ['delete a fresh audit row', (k) => [`DELETE FROM "AdminAuditLog" WHERE id = '${k}a'`]],
      ['edit a fresh audit row', (k) => [`UPDATE "AdminAuditLog" SET action = 'changed' WHERE id = '${k}a'`]],
    ];
    let n = 1;
    for (const [label, steps] of ATTEMPTS) {
      const k = await makeFixture(db, n);
      n += 1;
      console.log(`  ${label}: ${await tryWrites(db, steps(k))}`);
    }

    // 5. plans
    console.log('== EXPLAIN with enable_seqscan = off (empty tables: proves which index a plan can use, not timing)');
    console.log('   verdicts: NO USABLE INDEX = a sequential scan even with it disabled; WHOLE INDEX READ = the index used does not lead with a column the query filters on (PostgreSQL 16 has no skip scan, so the whole index is read); index lookup = the leading column is filtered');
    const leading = new Map((await db.$queryRawUnsafe(`SELECT ic.relname AS idx, a.attname AS col FROM pg_index i
        JOIN pg_class ic ON ic.oid = i.indexrelid JOIN pg_attribute a ON a.attrelid = i.indrelid AND a.attnum = i.indkey[0]`)).map((r) => [r.idx, r.col]));
    await db.$transaction(async (tx) => {
      await tx.$executeRawUnsafe('SET LOCAL enable_seqscan = off');
      for (const [label, src, sql] of EXPLAINS) {
        const p = await plan(tx, sql);
        let verdict;
        if (/Seq Scan/.test(p) && /cost=10000000000/.test(p)) verdict = 'NO USABLE INDEX';
        else {
          const used = [...p.matchAll(/(?:Index Only Scan|Index Scan|Bitmap Index Scan)(?: Backward)? (?:using|on) "([^"]+)"/g)].map((m) => m[1]);
          const whole = used.filter((ix) => leading.has(ix) && !sql.includes(`"${leading.get(ix)}"`) && !new RegExp(`\\b${leading.get(ix)}\\b`).test(sql));
          verdict = whole.length ? `WHOLE INDEX READ (${whole.map((ix) => `${ix} leads with ${leading.get(ix)}`).join('; ')})` : 'index lookup';
        }
        console.log(`${label} [${verdict}] <- ${src}`);
        console.log(`  ${p.replace(/ \| JIT:.*$/, '')}`);
      }
    });

    // 6. one foreign key without an index, timed on synthetic rows
    // (no user data: generated names only), rolled back. The timing needs the
    // rollback; SET CONSTRAINTS ALL IMMEDIATE makes the deferred triggers
    // validate the synthetic rows instead of leaving them unchecked.
    console.log('== timed: DELETE of one guest group (DELETE /api/v1/guest-groups/:id) with 200000 synthetic guests in 200 plans, then the same with an index on Guest(groupId)');
    await db.$transaction(async (tx) => {
      const ex = (sql) => tx.$executeRawUnsafe(sql);
      await ex('SET CONSTRAINTS ALL IMMEDIATE');
      await ex(`INSERT INTO "User" (id, name, "updatedAt") VALUES ('s7u', 'synthetic', now())`);
      await ex(`INSERT INTO "WeddingPlan" (id, "ownerUserId", title, "updatedAt") SELECT 's7p' || g, 's7u', 'synthetic', now() FROM generate_series(1, 200) g`);
      await ex(`INSERT INTO "GuestGroup" (id, "weddingPlanId", name, "updatedAt") SELECT 's7g' || g, 's7p' || g, 'group', now() FROM generate_series(1, 200) g`);
      await ex(`INSERT INTO "Guest" (id, "weddingPlanId", name, "normalizedName", "groupId", "updatedAt")
        SELECT 's7x' || p || '_' || n, 's7p' || p, 'guest ' || n, 'guest ' || n, 's7g' || p, now()
        FROM generate_series(1, 200) p, generate_series(1, 1000) n`);
      await ex('ANALYZE "Guest"');
      await ex(`INSERT INTO "GuestGroup" (id, "weddingPlanId", name, "updatedAt") VALUES ('s7empty', 's7p1', 'empty group', now())`);
      const timed = async (label) => {
        for (const [gid, what] of [['s7g7', 'a group of 1000 guests'], ['s7empty', 'an empty group']]) {
          await ex('SAVEPOINT t');
          const rows = await tx.$queryRawUnsafe(`EXPLAIN (ANALYZE, TIMING ON) DELETE FROM "GuestGroup" WHERE id = '${gid}'`);
          const lines = rows.map((r) => r['QUERY PLAN'].trim());
          const trig = lines.filter((l) => /Trigger for constraint|Execution Time/.test(l));
          console.log(`  ${label}, ${what}: ${trig.join(' | ')}`);
          await ex('ROLLBACK TO SAVEPOINT t');
        }
      };
      await timed('as built by the migrations');
      await timed('as built by the migrations (second run, warm cache)');
      await ex(`CREATE INDEX "probe_Guest_groupId_idx" ON "Guest"("groupId") WHERE "groupId" IS NOT NULL`);
      await timed('with a probe index on Guest(groupId)');
      throw new Error('ROLLBACK_PROBE');
    }, { timeout: 300_000 }).catch((e) => { if (!String(e.message).includes('ROLLBACK_PROBE')) throw e; });
    await db.$disconnect();
  } finally {
    await admin.$executeRawUnsafe(`DROP DATABASE IF EXISTS "${main}" WITH (FORCE)`);
    await admin.$executeRawUnsafe(`DROP DATABASE IF EXISTS "${shadow}" WITH (FORCE)`);
    console.log('dropped the throwaway databases aspect7_main and aspect7_shadow');
    await admin.$disconnect();
  }
})().catch((error) => {
  console.error(`probe failed: ${scrub(error && error.message)}`);
  process.exit(1);
});
