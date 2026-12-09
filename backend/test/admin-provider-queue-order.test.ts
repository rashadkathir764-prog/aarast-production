import assert from "node:assert/strict";
import test from "node:test";
import { ProviderStatus } from "@prisma/client";
import { MarketplaceAdminRepository } from "../src/modules/marketplace/infrastructure/marketplace-admin.repository";

// Review 2026-12-09: «الأقدم أولًا» was sorted on the desk after it read the
// newest 1000, so past them the oldest waiting were never shown, and the
// server's pages had no stable order. The server orders the queue: since
// when each waits (the send back, or the first send), then the id.

const day = (value: string) => new Date(`${value}T08:00:00.000Z`);
const rows = [
  { id: "p-new", createdAt: day("2026-12-05"), resubmittedAt: null },
  { id: "p-back", createdAt: day("2026-11-01"), resubmittedAt: day("2026-12-07") },
  { id: "p-old", createdAt: day("2026-11-20"), resubmittedAt: null },
  { id: "p-tie-b", createdAt: day("2026-11-25"), resubmittedAt: null },
  { id: "p-tie-a", createdAt: day("2026-11-25"), resubmittedAt: null },
];

function client() {
  return {
    provider: {
      count: async () => rows.length,
      findMany: async (args: any) =>
        args.where?.id?.in
          ? rows.filter((row) => args.where.id.in.includes(row.id)).reverse()
          : rows.map((row) => ({ ...row })),
    },
  } as any;
}

test("the review queue is ordered on the server, oldest waiting first", async () => {
  const repository = new MarketplaceAdminRepository();
  const filter = {
    statuses: [ProviderStatus.PENDING],
    cityId: null,
    categoryId: null,
    search: null,
    resubmitted: null,
    queueOrder: true,
  };
  const first = await repository.listProviders(client(), filter, { skip: 0, take: 3 });
  assert.equal(first.total, 5);
  assert.deepEqual(first.items.map((row: any) => row.id), ["p-old", "p-tie-a", "p-tie-b"]);
  const second = await repository.listProviders(client(), filter, { skip: 3, take: 3 });
  assert.deepEqual(second.items.map((row: any) => row.id), ["p-new", "p-back"]);
});
