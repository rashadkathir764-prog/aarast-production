import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";

// SEC-02 (audit 2026-11-29, D63): an erased plan's contribution history kept
// the titles and amounts members recorded, for ever. The events stay
// append-only; only the database's eraser deletes them, for a scope whose
// plan is being erased, as the payment ledger's eraser does (RA-BE-180).

const root = join(__dirname, "..");
// The text Git stores (CRLF on a Windows checkout, LF in CI).
const read = (path: string) =>
  readFileSync(join(root, path), "utf8").replace(/\r\n/g, "\n");
const migration = read(
  "prisma/migrations/20261129130000_contribution_history_erasure/migration.sql",
);

test("the history's eraser runs as its owner, on a fixed path, for a plan being erased only", () => {
  assert.match(migration, /CREATE FUNCTION "aarast_erase_contribution_scope"\(erased_scope_id TEXT\)/);
  assert.match(migration, /SECURITY DEFINER\s+SET search_path = public, pg_temp/);
  assert.match(migration, /REVOKE ALL ON FUNCTION "aarast_erase_contribution_scope"\(TEXT\) FROM PUBLIC;/);
  for (const due of [
    /plan\."deletionRequestedAt" IS NOT NULL AND plan\."deletionScheduledFor" <= \(now\(\) AT TIME ZONE 'UTC'\)/,
    /owner\."deletionRequestedAt" IS NOT NULL AND owner\."deletionScheduledFor" <= \(now\(\) AT TIME ZONE 'UTC'\)/,
  ]) {
    assert.match(migration, due);
  }
  assert.match(migration, /JOIN "WeddingPlan" plan ON plan\."id" = scope\."weddingPlanId"/);
  assert.match(migration, /DELETE FROM "ContributionEvent" WHERE "historyScopeId" = erased_scope_id;/);
  assert.match(migration, /RAISE EXCEPTION 'ContributionEvent is append-only: scope % is not being erased'/);
});

test("the events' trigger takes a delete only from inside the eraser, as its owner, and never an update", () => {
  const trigger = migration.slice(
    migration.indexOf('CREATE OR REPLACE FUNCTION "reject_contribution_event_mutation"'),
    migration.indexOf('ALTER TABLE "ContributionEvent" DISABLE TRIGGER'),
  );
  assert.doesNotMatch(trigger, /current_setting|set_config/);
  assert.match(trigger, /IF TG_OP = 'UPDATE' THEN\s+RAISE EXCEPTION USING\s+ERRCODE = '55000',\s+MESSAGE = 'ContributionEvent is append-only';/);
  assert.match(trigger, /current_user <> eraser_owner/);
  assert.match(trigger, /'public\.aarast_erase_contribution_scope\(text\)'::regprocedure/);
  assert.match(trigger, /GET DIAGNOSTICS call_stack = PG_CONTEXT/);
  assert.match(
    trigger,
    /PL\/pgSQL function aarast_erase_contribution_scope\\\\\(text\\\\\) line \[0-9\]\+ at SQL statement/,
  );
});

test("the history of plans already erased is removed inside the migration, the trigger back on", () => {
  const disable = migration.indexOf('ALTER TABLE "ContributionEvent" DISABLE TRIGGER "ContributionEvent_append_only";');
  const remove = migration.indexOf('DELETE FROM "ContributionEvent" AS event');
  const enable = migration.indexOf('ALTER TABLE "ContributionEvent" ENABLE TRIGGER "ContributionEvent_append_only";');
  assert.ok(migration.trimStart().startsWith("--"));
  assert.ok(migration.indexOf("BEGIN;") < disable);
  assert.ok(disable < remove && remove < enable);
  assert.ok(enable < migration.lastIndexOf("COMMIT;"));
  assert.match(
    migration.slice(remove, enable),
    /scope\."status" = 'DELETED'::"ContributionScopeStatus"/,
  );
});
