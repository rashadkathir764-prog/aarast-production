-- State Prisma leaves after the failed 20261129130000 (owner role, read-only).
BEGIN TRANSACTION READ ONLY;
SELECT migration_name, started_at IS NOT NULL AS started, finished_at IS NOT NULL AS finished,
       rolled_back_at IS NOT NULL AS rolled_back, applied_steps_count, left(logs, 160) AS logs_head
FROM _prisma_migrations WHERE migration_name >= '20261129120000' ORDER BY started_at;
SELECT count(*) AS eraser_exists FROM pg_proc WHERE proname = 'aarast_erase_contribution_scope';
SELECT position('call_stack' IN prosrc) > 0 AS trigger_function_is_the_new_one FROM pg_proc WHERE proname = 'reject_contribution_event_mutation';
SELECT tgname, tgenabled FROM pg_trigger WHERE tgrelid = '"ContributionEvent"'::regclass AND NOT tgisinternal;
SELECT count(*) AS events_in_deleted_scopes FROM "ContributionEvent" e JOIN "ContributorHistoryScope" s ON s."id" = e."historyScopeId" WHERE s."status" = 'DELETED';
SELECT count(*) AS events_total FROM "ContributionEvent";
SELECT count(*) AS new_indexes FROM pg_class WHERE relname IN ('SharedMember_userId_idx', 'WeddingTask_reminderAt_idx');
SELECT count(*) AS sessions_left_in_aborted_transaction FROM pg_stat_activity WHERE datname = current_database() AND state LIKE 'idle in transaction%';
COMMIT;
