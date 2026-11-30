-- Read-only. What 20261129130000_contribution_history_erasure will delete:
-- the ContributionEvent rows whose history scope is DELETED. The join and
-- the WHERE are the migration's own DELETE, unchanged.
BEGIN TRANSACTION READ ONLY;

SELECT count(*) AS events_in_deleted_scopes
FROM "ContributionEvent" AS event
JOIN "ContributorHistoryScope" AS scope ON scope."id" = event."historyScopeId"
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus";

SELECT count(*) AS events_in_other_scopes
FROM "ContributionEvent" AS event
JOIN "ContributorHistoryScope" AS scope ON scope."id" = event."historyScopeId"
WHERE scope."status" <> 'DELETED'::"ContributionScopeStatus";

SELECT count(*) AS deleted_scopes_with_events
FROM "ContributorHistoryScope" AS scope
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus"
  AND EXISTS (SELECT 1 FROM "ContributionEvent" AS event WHERE event."historyScopeId" = scope."id");

-- A DELETED scope whose plan row still exists would mean a plan lost its
-- history before its erasure finished. Expected 0 (at a3e6fe82d DELETED is
-- written only by the final erasure, which then deletes the plan row).
SELECT count(*) AS deleted_scopes_whose_plan_still_exists
FROM "ContributorHistoryScope" AS scope
JOIN "WeddingPlan" AS plan ON plan."id" = scope."weddingPlanId"
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus";

COMMIT;
