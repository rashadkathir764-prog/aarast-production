-- Rehearsal state read (owner role, read-only).
BEGIN TRANSACTION READ ONLY;
SELECT 'users' AS what, count(*) FROM "User" WHERE "id" LIKE 'syn-%'
UNION ALL SELECT 'plans', count(*) FROM "WeddingPlan" WHERE "id" LIKE 'syn-%'
UNION ALL SELECT 'shared_members', count(*) FROM "SharedMember"
UNION ALL SELECT 'tasks', count(*) FROM "WeddingTask"
UNION ALL SELECT 'tasks_with_reminder', count(*) FROM "WeddingTask" WHERE "reminderAt" IS NOT NULL
UNION ALL SELECT 'scopes', count(*) FROM "ContributorHistoryScope"
UNION ALL SELECT 'tenures', count(*) FROM "ContributorTenure"
UNION ALL SELECT 'events_total', count(*) FROM "ContributionEvent";

SELECT scope."status", (scope."weddingPlanId" IS NULL) AS plan_gone, split_part(scope."id", '-', 5) AS kind,
       count(DISTINCT scope."id") AS scopes, count(event."id") AS events
FROM "ContributorHistoryScope" scope
LEFT JOIN "ContributionEvent" event ON event."historyScopeId" = scope."id"
GROUP BY 1, 2, 3 ORDER BY 1, 3;

SELECT 'erased_member_events_in_live_scopes' AS what, count(*) FROM "ContributionEvent" e
JOIN "ContributorTenure" r ON r."id" = e."contributorTenureId"
WHERE r."id" LIKE 'syn-r-syn-m-gone-%';

SELECT tgname, tgenabled FROM pg_trigger WHERE tgrelid = '"ContributionEvent"'::regclass AND NOT tgisinternal;
COMMIT;
