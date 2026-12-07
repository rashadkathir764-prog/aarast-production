-- Rehearsal probes as the RUNTIME role after main's migrations. Each probe is
-- its own statement; errors are expected for the refused ones (run without
-- ON_ERROR_STOP). The successful eraser calls change data on purpose.
\set ON_ERROR_STOP off
\echo '== P1 direct DELETE of a live plan event (expect: refused, append-only)'
DELETE FROM "ContributionEvent" WHERE "historyScopeId" = 'syn-s-syn-p-live-0001';
\echo '== P2 direct UPDATE of a live plan event (expect: refused, append-only)'
UPDATE "ContributionEvent" SET "snapshot" = '{}' WHERE "historyScopeId" = 'syn-s-syn-p-live-0001';
\echo '== P3 direct DELETE of a due plan event (expect: refused even though the plan is due)'
DELETE FROM "ContributionEvent" WHERE "historyScopeId" = 'syn-s-syn-p-due-1';
\echo '== P4 runtime cannot disable the trigger (expect: must be owner)'
ALTER TABLE "ContributionEvent" DISABLE TRIGGER "ContributionEvent_append_only";
\echo '== P5 eraser on a live plan scope (expect: refused, not being erased)'
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-live-0002');
\echo '== P6 eraser on a plan in its 30-day grace (expect: refused)'
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-grace-1');
\echo '== P7 eraser on a plan whose owner asked account deletion, 10 days left (expect: refused)'
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-ownergrace-1');
\echo '== P8 eraser on an archived scope (expect: refused)'
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-arch-1');
\echo '== P9 eraser on a DELETED scope whose plan row is gone (expect: refused; nothing left anyway)'
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-del-01');
\echo '== P10 eraser on a scope id that does not exist (expect: refused)'
SELECT "aarast_erase_contribution_scope"('syn-s-no-such-scope');
\echo '== P11 eraser on a plan whose own 30 days are over (expect: 30 removed)'
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-due-1') AS removed;
\echo '== P12 eraser on a plan whose owner account deletion day has come (expect: 30 removed)'
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-ownerdue-1') AS removed;
\echo '== P13 main final erasure of due-2, exactly as collaboration-erasure.service.ts at 05b3ca83c then the plan rows (expect: commit)'
BEGIN;
SELECT "aarast_erase_contribution_scope"("id") AS "removed"
FROM "ContributorHistoryScope" WHERE "weddingPlanId" IN ('syn-p-due-2') ORDER BY "id" ASC;
UPDATE "ContributorTenure" SET "endedAt" = (now() AT TIME ZONE 'UTC'), "endReason" = 'PLAN_DELETED', "sharedMemberId" = NULL, "updatedAt" = (now() AT TIME ZONE 'UTC')
WHERE "endedAt" IS NULL AND "historyScopeId" IN (SELECT "id" FROM "ContributorHistoryScope" WHERE "weddingPlanId" IN ('syn-p-due-2'));
UPDATE "ContributorHistoryScope" SET "status" = 'DELETED', "deletedAt" = (now() AT TIME ZONE 'UTC'), "updatedAt" = (now() AT TIME ZONE 'UTC')
WHERE "weddingPlanId" IN ('syn-p-due-2');
DELETE FROM "WeddingTask" WHERE "weddingPlanId" = 'syn-p-due-2';
DELETE FROM "SharedMember" WHERE "weddingPlanId" = 'syn-p-due-2';
DELETE FROM "WeddingPlan" WHERE "id" = 'syn-p-due-2';
COMMIT;
\echo '== P15 the trigger function cannot be called directly (expect: refused)'
SELECT "reject_contribution_event_mutation"();
\echo '== P16 events left per probed scope'
SELECT "historyScopeId", count(*) FROM "ContributionEvent"
WHERE "historyScopeId" IN ('syn-s-syn-p-live-0001', 'syn-s-syn-p-live-0002', 'syn-s-syn-p-grace-1', 'syn-s-syn-p-ownergrace-1',
  'syn-s-syn-p-arch-1', 'syn-s-syn-p-due-1', 'syn-s-syn-p-due-2', 'syn-s-syn-p-ownerdue-1')
GROUP BY 1 ORDER BY 1;
SELECT "id", "status", "weddingPlanId" IS NULL AS plan_gone FROM "ContributorHistoryScope" WHERE "id" IN ('syn-s-syn-p-due-1', 'syn-s-syn-p-due-2', 'syn-s-syn-p-ownerdue-1') ORDER BY 1;
