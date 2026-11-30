// CODE-09 / CODE-01 probe: replay every migration of 05b3ca83c on a new,
// throwaway database on the local PostgreSQL, read the query plans of the two
// hot reads with sequential scans disabled, drop each index (the planted
// fault) and read the plan again, then drop the database. Never prints a URL.
'use strict';
const path = require('path');
const fs = require('fs');
const { execFileSync } = require('child_process');
const backend = process.argv[2];
const { PrismaClient } = require(path.join(backend, 'node_modules', '@prisma', 'client'));

function envUrl() {
  const text = fs.readFileSync(path.join(backend, '.env'), 'utf8');
  const line = text.split(/\r?\n/).find((l) => /^\s*DATABASE_URL\s*=/.test(l));
  return line.replace(/^\s*DATABASE_URL\s*=\s*/, '').replace(/^["']|["']$/g, '');
}
function withDb(url, name) {
  const u = new URL(url);
  u.pathname = '/' + name;
  u.search = '';
  return u.toString();
}
async function plan(client, sql) {
  const rows = await client.$queryRawUnsafe(`EXPLAIN ${sql}`);
  return rows.map((r) => r['QUERY PLAN']).join(' | ');
}

(async () => {
  const base = envUrl();
  const name = `aarast_t7a_explain_${Date.now().toString(36)}`;
  if (!/^aarast_t7a_explain_[a-z0-9]+$/.test(name)) throw new Error('bad name');
  const admin = new PrismaClient({ datasources: { db: { url: withDb(base, 'postgres') } } });
  await admin.$executeRawUnsafe(`CREATE DATABASE "${name}"`);
  console.log(`created throwaway database ${name}`);
  const url = withDb(base, name);
  try {
    execFileSync(process.execPath, [path.join(backend, 'node_modules', 'prisma', 'build', 'index.js'), 'migrate', 'deploy'], {
      cwd: backend,
      env: { ...process.env, DATABASE_URL: url },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    const db = new PrismaClient({ datasources: { db: { url } } });
    const applied = await db.$queryRawUnsafe('SELECT count(*)::int AS n FROM "_prisma_migrations" WHERE finished_at IS NOT NULL');
    console.log(`migrations applied: ${applied[0].n}`);
    const idx = await db.$queryRawUnsafe(`SELECT indexname FROM pg_indexes WHERE indexname IN ('SharedMember_userId_idx','WeddingTask_reminderAt_idx') ORDER BY 1`);
    console.log(`indexes present: ${idx.map((r) => r.indexname).join(', ')}`);
    await db.$transaction(async (tx) => {
      await tx.$executeRawUnsafe('SET LOCAL enable_seqscan = off');
      const q1 = `SELECT "weddingPlanId" FROM "SharedMember" WHERE "userId" = 'probe-user'`;
      const q2 = `SELECT "weddingPlanId" FROM "WeddingTask" WHERE "reminderAt" >= now() - interval '1 day' AND "reminderAt" <= now()`;
      console.log(`CODE-09 with the index: ${await plan(tx, q1)}`);
      console.log(`CODE-01 with the index: ${await plan(tx, q2)}`);
      await tx.$executeRawUnsafe('DROP INDEX "SharedMember_userId_idx"');
      await tx.$executeRawUnsafe('DROP INDEX "WeddingTask_reminderAt_idx"');
      console.log(`CODE-09 index dropped (planted): ${await plan(tx, q1)}`);
      console.log(`CODE-01 index dropped (planted): ${await plan(tx, q2)}`);
    });
    await db.$disconnect();
  } finally {
    await admin.$executeRawUnsafe(`DROP DATABASE IF EXISTS "${name}" WITH (FORCE)`);
    console.log(`dropped throwaway database ${name}`);
    await admin.$disconnect();
  }
})().catch((error) => {
  console.error(`probe failed: ${String(error && error.message).replace(/postgres(ql)?:\/\/\S+/g, '[url]')}`);
  process.exit(1);
});
