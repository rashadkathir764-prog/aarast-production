import assert from "node:assert/strict";
import test from "node:test";
import { listActiveProviderPackages } from "../src/modules/marketplace/infrastructure/marketplace-core.repository";

// Owner, 2026-12-09: a paused service takes its packages with it. The
// package list asked only that the package be active, so a package tied to
// a paused service stayed on the provider's page and in his card's price.

test("a couple is shown a package only while its service is active, or it has none", async () => {
  let asked: any = null;
  const client = {
    providerPackage: {
      findMany: async (args: unknown) => {
        asked = args;
        return [];
      },
    },
  } as any;
  await listActiveProviderPackages(client, "provider-1");
  assert.equal(asked.where.providerId, "provider-1");
  assert.equal(asked.where.isActive, true);
  assert.deepEqual(asked.where.OR, [{ serviceId: null }, { service: { isActive: true } }]);
});
