-- After main's migrations, the a3e6fe82d code path (what runs after a
-- rollback.sh to a3e6fe82d): the final erasure of a plan WITHOUT the eraser,
-- exactly the statements of collaboration-erasure.service.ts and
-- erasure-graph.ts at a3e6fe82d. Run as the RUNTIME role on a live plan
-- whose deletion is made due first.
\set ON_ERROR_STOP on
\echo '== P20 old-code final erasure of syn-p-live-2000 on the migrated database (expect: commit, events kept)'
BEGIN;
UPDATE "WeddingPlan" SET "deletionRequestedAt" = (now() AT TIME ZONE 'UTC') - interval '31 days',
  "deletionScheduledFor" = (now() AT TIME ZONE 'UTC') - interval '1 day' WHERE "id" = 'syn-p-live-2000';
UPDATE "ContributorTenure" SET "endedAt" = (now() AT TIME ZONE 'UTC'), "endReason" = 'PLAN_DELETED', "sharedMemberId" = NULL, "updatedAt" = (now() AT TIME ZONE 'UTC')
WHERE "endedAt" IS NULL AND "historyScopeId" IN (SELECT "id" FROM "ContributorHistoryScope" WHERE "weddingPlanId" IN ('syn-p-live-2000'));
UPDATE "ContributorHistoryScope" SET "status" = 'DELETED', "deletedAt" = (now() AT TIME ZONE 'UTC'), "updatedAt" = (now() AT TIME ZONE 'UTC')
WHERE "weddingPlanId" IN ('syn-p-live-2000');
DELETE FROM "WeddingTask" WHERE "weddingPlanId" = 'syn-p-live-2000';
DELETE FROM "SharedMember" WHERE "weddingPlanId" = 'syn-p-live-2000';
DELETE FROM "WeddingPlan" WHERE "id" = 'syn-p-live-2000';
COMMIT;
SELECT count(*) AS events_left_in_the_erased_scope FROM "ContributionEvent" WHERE "historyScopeId" = 'syn-s-syn-p-live-2000';
\echo '== P21 the eraser cannot clean that scope afterwards: its plan row is gone (expect: refused)'
\set ON_ERROR_STOP off
SELECT "aarast_erase_contribution_scope"('syn-s-syn-p-live-2000');
