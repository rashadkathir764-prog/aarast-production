import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import { Prisma, SharedMemberRole } from "@prisma/client";
import { WeddingCostsService } from "../src/wedding-costs/wedding-costs.service";
import { QuoteReadService } from "../src/modules/marketplace/infrastructure/quote-read.service";

// SEC-04 (audit 2026-11-29): an agreement's party number («رقم الطرف»: the
// hall's, the photographer's) went to every member who reads the money.
// Phones stay with the members who manage the section, as a guest's does;
// a member who reads the money and does not manage it sees the party's name.

function costRow() {
  const now = new Date("2026-11-01T00:00:00.000Z");
  return {
    id: "cost-1",
    weddingPlanId: "plan-1",
    budgetCategoryId: "category-1",
    budgetCategory: { name: "القاعة" },
    providerId: null,
    quoteOfferId: null,
    title: "حجز القاعة",
    partyName: "قاعة الفرح",
    partyPhone: "+967777000001",
    totalAmount: new Prisma.Decimal("900000"),
    paidAmount: new Prisma.Decimal("100000"),
    agreementDate: now,
    status: "PARTIALLY_PAID",
    payer: "GROOM",
    payerName: null,
    note: null,
    privateToUserId: null,
    entryKind: "AGREEMENT",
    estimateCover: null,
    estimatePart: null,
    _count: { payments: 1, paymentSchedules: 0 },
    createdAt: now,
    updatedAt: now,
  };
}

function serviceFor(member: { canViewMoney: boolean; canManageMoney: boolean }) {
  const context = {
    plan: { id: "plan-1", ownerUserId: "owner-1", estimatedBudget: null, currency: "YER" },
    isOwner: false,
    sharedMember: {
      id: "member-1",
      weddingPlanId: "plan-1",
      userId: "member-user",
      role: SharedMemberRole.GROOM,
      canManageProviders: false,
      canManageTasks: false,
      canManageGuests: false,
      canViewMoney: member.canViewMoney,
      canManageMoney: member.canManageMoney,
      canInviteMembers: false,
    },
  };
  const tx = {
    weddingCost: {
      findMany: async ({ where }: { where: any }) =>
        where?.privateToUserId ? [] : [costRow()],
      findFirst: async () => costRow(),
      count: async () => 1,
    },
  };
  const prisma = {
    $transaction: async (operation: (client: typeof tx) => unknown) => operation(tx),
    weddingCost: {
      findUnique: async () => ({ id: "cost-1", weddingPlanId: "plan-1" }),
      findFirst: async () => ({ id: "cost-1", weddingPlanId: "plan-1" }),
    },
  };
  const permissions = {
    assertMoneyReadableInTransaction: async () => context,
    liveAuthorizationFilter: async () => ({}),
    canManageMoney: (ctx: typeof context) => Boolean(ctx.sharedMember?.canManageMoney),
  };
  const providers = { getProviders: async () => [] };
  const scope = { qualifyingEntityIdsInTransaction: async () => null };
  return new WeddingCostsService(
    prisma as any,
    permissions as any,
    providers as any,
    new QuoteReadService(),
    scope as any,
    {} as any,
  );
}

test("a member who reads the money and does not manage it gets no party number", async () => {
  const service = serviceFor({ canViewMoney: true, canManageMoney: false });

  const list = await service.listCosts({ id: "member-user" } as any, "plan-1", {} as any);
  assert.equal(list.items.length, 1);
  assert.equal(list.items[0].partyName, "قاعة الفرح");
  assert.equal(list.items[0].partyPhone, null);

  const one = await service.getCost({ id: "member-user" } as any, "cost-1");
  assert.equal(one.partyPhone, null);
});

test("a member who manages the money gets the party number", async () => {
  const service = serviceFor({ canViewMoney: true, canManageMoney: true });

  const list = await service.listCosts({ id: "member-user" } as any, "plan-1", {} as any);
  assert.equal(list.items[0].partyPhone, "+967777000001");

  const one = await service.getCost({ id: "member-user" } as any, "cost-1");
  assert.equal(one.partyPhone, "+967777000001");
});
