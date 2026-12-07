-- Migration rehearsal seed (containment step 2). SYNTHETIC data only: every
-- id starts with "syn-", every name and title is made up. Run as the RUNTIME
-- role (aarast_runtime) on the a3e6fe82d schema, before the three migrations
-- of 05b3ca83c. The runtime role has no TEMPORARY right (least-privilege.sql),
-- so the clock is a psql variable and the plan's kind is read from its id.
-- The erased plans and accounts are erased with the same statements, in the
-- same order, as erasure-graph.ts and collaboration-erasure.service.ts do at
-- a3e6fe82d (markPlansDeletedInTransaction, closeActorTenuresInTransaction,
-- the plan's rows, detachUserInTransaction, the user row).
--
-- What it makes:
--   live plans            2000 plans, 15 members each, 50 tasks each (40% with a reminder),
--                         one ACTIVE history scope each, 3 tenures, 5 events per tenure
--   erased plans (Q-45)   30 plans, erased 15 days ago by the plan's own deletion:
--                         scope DELETED, plan row gone, 3 tenures x 25 events kept
--   erased accounts (D63) 10 owners whose account was erased with their plan:
--                         scope DELETED, plan and user rows gone, 4 tenures (owner + 3) x 25 events kept
--   erased members        5 members (accounts erased) of live plans: tenure closed
--                         ACCOUNT_DELETED, user row gone, their 10 events stay in an ACTIVE scope
--   grace plans           5 plans whose deletion was asked 5 days ago (25 days left):
--                         scope ACTIVE, 3 tenures x 10 events
--   due plans             2 plans whose 30 days ended yesterday, purge not run yet:
--                         scope ACTIVE, 3 tenures x 10 events
--   owner due             1 plan whose owner's account deletion day has come: ACTIVE, 30 events
--   owner in grace        1 plan whose owner asked account deletion, 10 days left: ACTIVE, 30 events
--   archived              3 plans with an ARCHIVED scope, 3 tenures x 10 events
\set ON_ERROR_STOP on
SELECT (now() AT TIME ZONE 'UTC')::timestamp(3) AS clock \gset

BEGIN;

-- Users -------------------------------------------------------------------
INSERT INTO "User" ("id", "name", "updatedAt")
SELECT 'syn-u-' || lpad(g::text, 5, '0'), 'مستخدم تجريبي ' || g, :'clock'::timestamp
FROM generate_series(1, 6000) AS g;

INSERT INTO "User" ("id", "name", "updatedAt", "deletionRequestedAt", "deletionScheduledFor") VALUES
  ('syn-u-ownerdue',   'مالك حذف حسابه حان', :'clock'::timestamp, :'clock'::timestamp - interval '31 days', :'clock'::timestamp - interval '1 day'),
  ('syn-u-ownergrace', 'مالك حذف حسابه بعد', :'clock'::timestamp, :'clock'::timestamp - interval '20 days', :'clock'::timestamp + interval '10 days');
INSERT INTO "User" ("id", "name", "updatedAt", "deletionRequestedAt", "deletionScheduledFor")
SELECT 'syn-u-accdel-' || lpad(g::text, 2, '0'), 'مالك ممحو ' || g, :'clock'::timestamp,
       :'clock'::timestamp - interval '45 days', :'clock'::timestamp - interval '15 days'
FROM generate_series(1, 10) AS g;
INSERT INTO "User" ("id", "name", "updatedAt", "deletionRequestedAt", "deletionScheduledFor")
SELECT 'syn-u-gone-' || g, 'عضو ممحو ' || g, :'clock'::timestamp,
       :'clock'::timestamp - interval '40 days', :'clock'::timestamp - interval '10 days'
FROM generate_series(1, 5) AS g;

-- Plans: the kind is the id's third part (live, del, accdel, grace, due,
-- ownerdue, ownergrace, arch) and n its last.
INSERT INTO "WeddingPlan" ("id", "ownerUserId", "title", "updatedAt", "deletionRequestedAt", "deletionScheduledFor")
SELECT p.id, p.owner, 'خطة تجريبية ' || p.id, :'clock'::timestamp,
  CASE p.kind
    WHEN 'del'   THEN :'clock'::timestamp - interval '45 days'
    WHEN 'grace' THEN :'clock'::timestamp - interval '5 days'
    WHEN 'due'   THEN :'clock'::timestamp - interval '31 days'
  END,
  CASE p.kind
    WHEN 'del'   THEN :'clock'::timestamp - interval '15 days'
    WHEN 'grace' THEN :'clock'::timestamp + interval '25 days'
    WHEN 'due'   THEN :'clock'::timestamp - interval '1 day'
  END
FROM (
  SELECT 'syn-p-live-' || lpad(g::text, 4, '0') AS id, 'syn-u-' || lpad(g::text, 5, '0') AS owner, 'live' AS kind FROM generate_series(1, 2000) g
  UNION ALL SELECT 'syn-p-del-' || lpad(g::text, 2, '0'), 'syn-u-' || lpad((2000 + g)::text, 5, '0'), 'del' FROM generate_series(1, 30) g
  UNION ALL SELECT 'syn-p-accdel-' || lpad(g::text, 2, '0'), 'syn-u-accdel-' || lpad(g::text, 2, '0'), 'accdel' FROM generate_series(1, 10) g
  UNION ALL SELECT 'syn-p-grace-' || g, 'syn-u-' || lpad((2100 + g)::text, 5, '0'), 'grace' FROM generate_series(1, 5) g
  UNION ALL SELECT 'syn-p-due-' || g, 'syn-u-' || lpad((2200 + g)::text, 5, '0'), 'due' FROM generate_series(1, 2) g
  UNION ALL SELECT 'syn-p-ownerdue-1', 'syn-u-ownerdue', 'ownerdue'
  UNION ALL SELECT 'syn-p-ownergrace-1', 'syn-u-ownergrace', 'ownergrace'
  UNION ALL SELECT 'syn-p-arch-' || g, 'syn-u-' || lpad((2300 + g)::text, 5, '0'), 'arch' FROM generate_series(1, 3) g
) AS p;

-- Members: 15 per plan, distinct users (k * 389 mod 6000 is distinct for k = 1..15).
INSERT INTO "SharedMember" ("id", "weddingPlanId", "userId", "role", "canManageTasks", "updatedAt")
SELECT 'syn-m-' || p."id" || '-' || k, p."id",
       'syn-u-' || lpad(((((regexp_replace(p."id", '^.*-', ''))::int
                          + CASE WHEN split_part(p."id", '-', 3) = 'live' THEN 0 ELSE 2000 END
                          + k * 389) % 6000) + 1)::text, 5, '0'),
       CASE WHEN k = 1 THEN 'BRIDE'::"SharedMemberRole" WHEN k <= 3 THEN 'FAMILY'::"SharedMemberRole" ELSE 'HELPER'::"SharedMemberRole" END,
       k <= 3, :'clock'::timestamp
FROM "WeddingPlan" p, generate_series(1, 15) k
WHERE p."id" LIKE 'syn-p-%';

-- The owners whose accounts will be erased are members of their own plans.
INSERT INTO "SharedMember" ("id", "weddingPlanId", "userId", "role", "canManageTasks", "updatedAt")
SELECT 'syn-m-' || p."id" || '-owner', p."id", p."ownerUserId", 'GROOM', true, :'clock'::timestamp
FROM "WeddingPlan" p WHERE p."id" LIKE 'syn-p-accdel-%';

-- The members whose accounts will be erased: one each in live plans 1..5.
INSERT INTO "SharedMember" ("id", "weddingPlanId", "userId", "role", "canManageTasks", "updatedAt")
SELECT 'syn-m-gone-' || g, 'syn-p-live-' || lpad(g::text, 4, '0'), 'syn-u-gone-' || g, 'HELPER', true, :'clock'::timestamp
FROM generate_series(1, 5) g;

-- Tasks: 50 per plan, 40% with a reminder spread over the last and next 60 days.
INSERT INTO "WeddingTask" ("id", "weddingPlanId", "title", "updatedAt", "dueDate", "reminderAt")
SELECT 'syn-t-' || p."id" || '-' || k, p."id", 'مهمة تجريبية ' || k, :'clock'::timestamp,
       :'clock'::timestamp + ((k - 25) || ' days')::interval,
       CASE WHEN k % 5 IN (0, 1) THEN :'clock'::timestamp
         + ((((regexp_replace(p."id", '^.*-', ''))::int * 37 + k * 11) % 120 - 60) || ' days')::interval
         + ((k % 24) || ' hours')::interval END
FROM "WeddingPlan" p, generate_series(1, 50) k
WHERE p."id" LIKE 'syn-p-%';

-- History scopes: one per plan.
INSERT INTO "ContributorHistoryScope" ("id", "weddingPlanId", "status", "archivedAt", "historyCoverageStartsAt", "updatedAt")
SELECT 'syn-s-' || p."id", p."id",
       CASE WHEN p."id" LIKE 'syn-p-arch-%' THEN 'ARCHIVED'::"ContributionScopeStatus" ELSE 'ACTIVE'::"ContributionScopeStatus" END,
       CASE WHEN p."id" LIKE 'syn-p-arch-%' THEN :'clock'::timestamp - interval '3 days' END,
       :'clock'::timestamp - interval '90 days', :'clock'::timestamp
FROM "WeddingPlan" p WHERE p."id" LIKE 'syn-p-%';

-- Tenures: the plan's first three members (and an erased owner), active.
INSERT INTO "ContributorTenure" ("id", "historyScopeId", "actorUserId", "actorReference", "sharedMemberId",
  "joinedAt", "trackingStartedAt", "roleAtTrackingStart", "updatedAt")
SELECT 'syn-r-' || m."id", 'syn-s-' || m."weddingPlanId", m."userId",
       encode(sha256(convert_to('syn-actor:' || m."userId", 'UTF8')), 'hex'), m."id",
       :'clock'::timestamp - interval '80 days', :'clock'::timestamp - interval '80 days', m."role", :'clock'::timestamp
FROM "SharedMember" m
WHERE m."id" LIKE 'syn-m-%' AND m."id" ~ '-(1|2|3|owner)$' AND m."id" NOT LIKE 'syn-m-gone-%';
INSERT INTO "ContributorTenure" ("id", "historyScopeId", "actorUserId", "actorReference", "sharedMemberId",
  "joinedAt", "trackingStartedAt", "roleAtTrackingStart", "updatedAt")
SELECT 'syn-r-' || m."id", 'syn-s-' || m."weddingPlanId", m."userId",
       encode(sha256(convert_to('syn-actor:' || m."userId", 'UTF8')), 'hex'), m."id",
       :'clock'::timestamp - interval '60 days', :'clock'::timestamp - interval '60 days', m."role", :'clock'::timestamp
FROM "SharedMember" m
WHERE m."id" LIKE 'syn-m-gone-%';

-- Events: TASK CREATED events with a title and a day in the snapshot (the
-- content SEC-02 is about). Count per tenure depends on the plan's kind.
INSERT INTO "ContributionEvent" ("id", "historyScopeId", "contributorTenureId", "section", "entityType", "entityId",
  "action", "snapshot", "snapshotHash", "dedupeKey", "eventFingerprint", "provenance", "requiredPermission", "occurredAt")
SELECT 'syn-e-' || r."id" || '-' || e, r."historyScopeId", r."id", 'TASKS', 'TASK',
       'syn-t-' || substr(r."historyScopeId", 7) || '-' || e,
       'CREATED', jsonb_build_object('title', 'مهمة تجريبية ' || e, 'dueDate', to_char(:'clock'::timestamp + (e || ' days')::interval, 'YYYY-MM-DD')),
       encode(sha256(convert_to('snap:' || r."id" || ':' || e, 'UTF8')), 'hex'),
       'syn-dedupe-' || e,
       encode(sha256(convert_to('fp:' || r."id" || ':' || e, 'UTF8')), 'hex'),
       'RUNTIME', 'MANAGE_TASKS', :'clock'::timestamp - interval '30 days' + (e || ' minutes')::interval
FROM "ContributorTenure" r
CROSS JOIN LATERAL generate_series(1,
  CASE WHEN r."id" LIKE 'syn-r-syn-m-gone-%' THEN 2
       WHEN r."historyScopeId" LIKE 'syn-s-syn-p-live-%' THEN 5
       WHEN r."historyScopeId" LIKE 'syn-s-syn-p-del-%' OR r."historyScopeId" LIKE 'syn-s-syn-p-accdel-%' THEN 25
       ELSE 10 END) AS e
WHERE r."id" LIKE 'syn-r-%';

COMMIT;

-- Final erasure of the 30 deleted plans (Q-45), as at a3e6fe82d:
-- markPlansDeletedInTransaction, then the plan's rows, then the plan.
BEGIN;
UPDATE "ContributorTenure" SET "endedAt" = :'clock'::timestamp - interval '15 days', "endReason" = 'PLAN_DELETED', "sharedMemberId" = NULL,
  "updatedAt" = :'clock'::timestamp
WHERE "endedAt" IS NULL AND "historyScopeId" IN (
  SELECT "id" FROM "ContributorHistoryScope" WHERE "weddingPlanId" LIKE 'syn-p-del-%');
UPDATE "ContributorHistoryScope" SET "status" = 'DELETED', "deletedAt" = :'clock'::timestamp - interval '15 days', "updatedAt" = :'clock'::timestamp
WHERE "weddingPlanId" LIKE 'syn-p-del-%';
DELETE FROM "WeddingTask" WHERE "weddingPlanId" LIKE 'syn-p-del-%';
DELETE FROM "SharedMember" WHERE "weddingPlanId" LIKE 'syn-p-del-%';
DELETE FROM "WeddingPlan" WHERE "id" LIKE 'syn-p-del-%';
COMMIT;

-- Account erasure of the 10 owners (D63) with their plans, as at a3e6fe82d:
-- the plan graph (markPlansDeleted, closeActorTenures), detachUser, the user row.
BEGIN;
UPDATE "ContributorTenure" SET "endedAt" = :'clock'::timestamp - interval '15 days', "endReason" = 'PLAN_DELETED', "sharedMemberId" = NULL,
  "updatedAt" = :'clock'::timestamp
WHERE "endedAt" IS NULL AND "historyScopeId" IN (
  SELECT "id" FROM "ContributorHistoryScope" WHERE "weddingPlanId" LIKE 'syn-p-accdel-%');
UPDATE "ContributorHistoryScope" SET "status" = 'DELETED', "deletedAt" = :'clock'::timestamp - interval '15 days', "updatedAt" = :'clock'::timestamp
WHERE "weddingPlanId" LIKE 'syn-p-accdel-%';
UPDATE "ContributorTenure" SET "endedAt" = :'clock'::timestamp - interval '15 days', "endReason" = 'ACCOUNT_DELETED', "sharedMemberId" = NULL,
  "updatedAt" = :'clock'::timestamp
WHERE "actorUserId" LIKE 'syn-u-accdel-%' AND "endedAt" IS NULL;
DELETE FROM "WeddingTask" WHERE "weddingPlanId" LIKE 'syn-p-accdel-%';
DELETE FROM "SharedMember" WHERE "weddingPlanId" LIKE 'syn-p-accdel-%';
DELETE FROM "WeddingPlan" WHERE "id" LIKE 'syn-p-accdel-%';
UPDATE "ContributorTenure" SET "actorUserId" = NULL, "updatedAt" = :'clock'::timestamp WHERE "actorUserId" LIKE 'syn-u-accdel-%';
DELETE FROM "SharedMember" WHERE "userId" LIKE 'syn-u-accdel-%';
DELETE FROM "User" WHERE "id" LIKE 'syn-u-accdel-%';
COMMIT;

-- Account erasure of the 5 members of live plans: closeActorTenures,
-- unassign their tasks, detachUser, the user row. Their events stay in the
-- live plans' history.
BEGIN;
UPDATE "ContributorTenure" SET "endedAt" = :'clock'::timestamp - interval '10 days', "endReason" = 'ACCOUNT_DELETED', "sharedMemberId" = NULL,
  "updatedAt" = :'clock'::timestamp
WHERE "actorUserId" LIKE 'syn-u-gone-%' AND "endedAt" IS NULL;
UPDATE "WeddingTask" SET "assigneeUserId" = NULL WHERE "assigneeUserId" LIKE 'syn-u-gone-%';
UPDATE "ContributorTenure" SET "actorUserId" = NULL, "updatedAt" = :'clock'::timestamp WHERE "actorUserId" LIKE 'syn-u-gone-%';
DELETE FROM "SharedMember" WHERE "userId" LIKE 'syn-u-gone-%';
DELETE FROM "User" WHERE "id" LIKE 'syn-u-gone-%';
COMMIT;
