-- D116: a plan's wedding row is known everywhere as `wedding_<plan>`: the
-- migration that made the rows used it, the server falls back to it, and the
-- phone matches what a guest was told by it before it has read the plan's
-- occasions. Rows made with a generated id (plans made after D116, and the
-- rows from before it) are renamed to it here, with the sends that named them.

-- What each send named: the old id becomes the fixed one.
UPDATE "GuestInvitationSend" AS send
SET "events" = (
  SELECT COALESCE(jsonb_agg(
    CASE
      WHEN named->>'planEventId' = event."id"
        THEN jsonb_set(named, '{planEventId}', to_jsonb('wedding_' || event."weddingPlanId"))
      ELSE named
    END
    ORDER BY position
  ), '[]'::jsonb)
  FROM jsonb_array_elements(send."events") WITH ORDINALITY AS item(named, position)
)
FROM "PlanEvent" AS event
WHERE event."type" = 'WEDDING'
  AND event."id" <> 'wedding_' || event."weddingPlanId"
  AND event."weddingPlanId" = send."weddingPlanId"
  AND jsonb_typeof(send."events") = 'array'
  AND send."events" @> jsonb_build_array(jsonb_build_object('planEventId', event."id"));

-- The row itself; the invites and the sends that point at it follow
-- (their foreign keys update in cascade).
UPDATE "PlanEvent"
SET "id" = 'wedding_' || "weddingPlanId"
WHERE "type" = 'WEDDING'
  AND "id" <> 'wedding_' || "weddingPlanId"
  AND NOT EXISTS (
    SELECT 1 FROM "PlanEvent" AS taken WHERE taken."id" = 'wedding_' || "PlanEvent"."weddingPlanId"
  );
