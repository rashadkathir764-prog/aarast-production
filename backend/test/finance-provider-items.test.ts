import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import type { Prisma } from "@prisma/client";
import { FinancePortService } from "../src/modules/finance/infrastructure/finance-port.service";
import type { CatalogReadPort } from "../src/modules/catalog/public/catalog-read.port";

// D205 (NEW-981, Rashad 2026-12-09: «الخدمة بند مال يأخذ مزوّدًا فقط»): the
// home's «4 من 7» counts the plan's items a provider's offer lands in, by
// «ابحث»'s rule (G40); an item no provider serves is not a service.
test("a plan's provider items are those a directory category lands in", async () => {
  const items = [
    { id: "hall", name: "القاعة", normalizedName: "القاعة" },
    { id: "suit", name: "بدلة العريس", normalizedName: "بدلة العريس" },
  ];
  const client = {
    budgetCategory: { findMany: async () => items },
  } as unknown as Prisma.TransactionClient;
  const catalog = {
    listActiveCategories: async () => [
      {
        id: "cat-venue",
        nameAr: "القاعات",
        slug: "venue",
        showForGroom: true,
        showForBride: true,
      },
    ],
    listMoneyCatalogItems: async () => [
      {
        nameAr: "القاعة",
        persona: null,
        showForGroom: true,
        showForBride: true,
        providerCategorySlugs: ["venue"],
      },
    ],
  } as unknown as CatalogReadPort;

  const ids = await new FinancePortService(catalog).listProviderItemIds(
    client,
    "plan-1",
    "GROOM",
  );

  assert.deepEqual(ids, ["hall"]);
});
