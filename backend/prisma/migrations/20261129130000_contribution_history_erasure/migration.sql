-- SEC-02 (audit 2026-11-29, D63): a plan's contribution history went on for
-- ever after the plan was erased. The erasure marked its history scope
-- DELETED and kept every event, and the events hold what members did with
-- the plan's money and tasks: an agreement's title and amounts, a task's
-- title and day. Nobody can read them (the plan is gone), and the privacy
-- policy promises a deleted plan's data leaves the live database.
--
-- ContributionEvent stays append-only. As the payment ledger (RA-BE-180,
-- 20261125150000_ledger_erasure_function), an event is deleted only inside
-- `aarast_erase_contribution_scope`, which takes one history scope and
-- deletes its events only when that scope's plan is being erased: its plan
-- was deleted and its 30 days are over (Q-45), or the plan's owner asked for
-- the account's deletion and its day has come (D63). For any other scope it
-- refuses, and nothing is deleted. The trigger accepts a DELETE only when it
-- runs as the function's owner and the statement is the function's own (its
-- frame in the PL/pgSQL call stack). No session setting opens it, and no
-- statement of the runtime role. The runtime role is given EXECUTE on it by
-- deploy/dokploy/postgres/least-privilege.sql, as every routine here.
--
-- The scope and the members' tenures stay: they carry no title, amount or
-- name, only that someone took part and when.
--
-- The events of scopes already DELETED (plans erased before this release)
-- are removed here, inside this migration's own transaction, with the
-- trigger disabled around that one statement and enabled before it commits.
BEGIN;

CREATE FUNCTION "aarast_erase_contribution_scope"(erased_scope_id TEXT)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  removed INTEGER;
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM "ContributorHistoryScope" scope
    JOIN "WeddingPlan" plan ON plan."id" = scope."weddingPlanId"
    LEFT JOIN "User" owner ON owner."id" = plan."ownerUserId"
    WHERE scope."id" = erased_scope_id
      AND (
        (plan."deletionRequestedAt" IS NOT NULL AND plan."deletionScheduledFor" <= (now() AT TIME ZONE 'UTC'))
        OR (owner."deletionRequestedAt" IS NOT NULL AND owner."deletionScheduledFor" <= (now() AT TIME ZONE 'UTC'))
      )
  ) THEN
    RAISE EXCEPTION 'ContributionEvent is append-only: scope % is not being erased', erased_scope_id;
  END IF;
  DELETE FROM "ContributionEvent" WHERE "historyScopeId" = erased_scope_id;
  GET DIAGNOSTICS removed = ROW_COUNT;
  RETURN removed;
END $$;

REVOKE ALL ON FUNCTION "aarast_erase_contribution_scope"(TEXT) FROM PUBLIC;

CREATE OR REPLACE FUNCTION "reject_contribution_event_mutation"()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
  call_stack TEXT;
  eraser_owner NAME;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    RAISE EXCEPTION USING
      ERRCODE = '55000',
      MESSAGE = 'ContributionEvent is append-only';
  END IF;
  SELECT pg_get_userbyid(routine.proowner) INTO eraser_owner
  FROM pg_proc routine
  WHERE routine.oid = 'public.aarast_erase_contribution_scope(text)'::regprocedure;
  GET DIAGNOSTICS call_stack = PG_CONTEXT;
  IF current_user <> eraser_owner
     OR call_stack !~ E'(^|\n)PL/pgSQL function aarast_erase_contribution_scope\\(text\\) line [0-9]+ at SQL statement(\n|$)' THEN
    RAISE EXCEPTION USING
      ERRCODE = '55000',
      MESSAGE = 'ContributionEvent is append-only';
  END IF;
  RETURN OLD;
END $$;

ALTER TABLE "ContributionEvent" DISABLE TRIGGER "ContributionEvent_append_only";

DELETE FROM "ContributionEvent" AS event
USING "ContributorHistoryScope" AS scope
WHERE scope."id" = event."historyScopeId"
  AND scope."status" = 'DELETED'::"ContributionScopeStatus";

ALTER TABLE "ContributionEvent" ENABLE TRIGGER "ContributionEvent_append_only";

COMMIT;
