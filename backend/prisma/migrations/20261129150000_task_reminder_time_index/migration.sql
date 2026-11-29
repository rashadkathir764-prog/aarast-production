-- CODE-01: the five-minute reminder scan starts from the tasks whose own
-- reminder time fell in the last day, across every plan.
CREATE INDEX "WeddingTask_reminderAt_idx" ON "WeddingTask"("reminderAt");
