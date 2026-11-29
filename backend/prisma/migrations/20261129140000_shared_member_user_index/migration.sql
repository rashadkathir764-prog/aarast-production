-- CODE-09: a person's memberships are read by "userId" alone on every plan
-- list, and deleting an account cascades on it. The unique key leads with
-- "weddingPlanId", so neither read could use it.
CREATE INDEX "SharedMember_userId_idx" ON "SharedMember"("userId");
