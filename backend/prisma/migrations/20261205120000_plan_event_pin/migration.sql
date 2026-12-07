-- D181 (L2): an occasion's place picked on the map, both coordinates or
-- neither; its link reaches the guests before a pasted one. Additive and
-- nullable: every occasion before it keeps its link and address (D116).
ALTER TABLE "PlanEvent" ADD COLUMN     "latitude" DECIMAL(10,7),
ADD COLUMN     "longitude" DECIMAL(10,7);
