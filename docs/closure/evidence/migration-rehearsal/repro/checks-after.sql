-- Rehearsal checks after main's three migrations (owner role, read-only).
BEGIN TRANSACTION READ ONLY;

-- 1. The three are recorded applied, with each one's own duration.
SELECT migration_name, started_at IS NOT NULL AS started, finished_at IS NOT NULL AS finished,
       rolled_back_at IS NULL AS not_rolled_back, applied_steps_count, logs IS NULL AS no_error_log,
       round(extract(epoch FROM (finished_at - started_at)) * 1000) AS duration_ms
FROM _prisma_migrations
WHERE migration_name >= '20261129130000'
ORDER BY started_at;
SELECT count(*) AS applied_total, count(*) FILTER (WHERE finished_at IS NULL OR rolled_back_at IS NOT NULL) AS not_clean
FROM _prisma_migrations;

-- 2. Events by scope status (the DELETED ones must be 0, the rest unchanged).
SELECT scope."status", split_part(scope."id", '-', 5) AS kind, count(DISTINCT scope."id") AS scopes, count(event."id") AS events
FROM "ContributorHistoryScope" scope
LEFT JOIN "ContributionEvent" event ON event."historyScopeId" = scope."id"
GROUP BY 1, 2 ORDER BY 1, 2;
SELECT 'erased_member_events_in_live_scopes' AS what, count(*) FROM "ContributionEvent" e
WHERE e."contributorTenureId" LIKE 'syn-r-syn-m-gone-%';
-- The scopes and tenures of the DELETED plans stay (the migration removes events only).
SELECT 'deleted_scopes' AS what, count(*) FROM "ContributorHistoryScope" WHERE "status" = 'DELETED'
UNION ALL SELECT 'tenures_of_deleted_scopes', count(*) FROM "ContributorTenure" r JOIN "ContributorHistoryScope" s ON s."id" = r."historyScopeId" WHERE s."status" = 'DELETED'
UNION ALL SELECT 'tenures_total', count(*) FROM "ContributorTenure";

-- 3. The trigger is enabled again ('O' = enabled in origin mode).
SELECT tgname, tgenabled FROM pg_trigger WHERE tgrelid = '"ContributionEvent"'::regclass AND NOT tgisinternal;

-- 4. The eraser: SECURITY DEFINER, owned by the migrator, EXECUTE for the
-- runtime role, none for PUBLIC.
SELECT p.oid::regprocedure AS routine, pg_get_userbyid(p.proowner) AS owner, p.prosecdef AS security_definer,
       p.proacl::text AS acl,
       has_function_privilege('aarast_runtime', p.oid, 'EXECUTE') AS runtime_can_execute,
       EXISTS (SELECT 1 FROM aclexplode(p.proacl) a WHERE a.grantee = 0) AS public_has_grant
FROM pg_proc p WHERE p.proname IN ('aarast_erase_contribution_scope', 'reject_contribution_event_mutation');

-- 5. Both indexes exist and are valid.
SELECT i.indexrelid::regclass AS index, i.indisvalid AS valid, i.indisready AS ready, pg_get_indexdef(i.indexrelid)
FROM pg_index i WHERE i.indexrelid::regclass::text IN ('"SharedMember_userId_idx"', '"WeddingTask_reminderAt_idx"');

-- 6. Every table still belongs to the migrator.
SELECT pg_get_userbyid(c.relowner) AS owner, count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind IN ('r', 'i', 'S') GROUP BY 1;
COMMIT;
