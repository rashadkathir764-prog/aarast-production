import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import {
  BadRequestException,
  ConflictException,
  HttpException,
  NotFoundException,
  UnprocessableEntityException,
} from "@nestjs/common";
import type { CallHandler, ExecutionContext } from "@nestjs/common";
import { AdminAuditPhase, AdminRole, ProviderStatus, UserRole, UserStatus } from "@prisma/client";
import { AsyncResource } from "node:async_hooks";
import { defer, firstValueFrom, from } from "rxjs";
import { AdminAuditInterceptor } from "../src/admin/admin-audit.interceptor";
import { adminService } from "./support/owner-ports";
import {
  type AdminAuditChange,
  runAuditedAdminRequest,
} from "../src/modules/backoffice/public/admin-audit-change";

// D157 (DEC-94, NEW-931): the team changes an approved provider's category
// with a written reason; the audit log keeps the reason and the category
// before and after. Safe and limited: only a provider past review, a
// category that is there and active, never his own listing, and never over
// a category change he is still waiting on.

const reviewer = { id: "reviewer-admin", role: UserRole.ADMIN, adminMfa: true } as any;
const REASON = "سجّل في قسم القاعات وهو مصور، طلب ذلك بالهاتف";

const CATEGORIES: Record<string, { nameAr: string; isActive: boolean }> = {
  "category-1": { nameAr: "قاعات", isActive: true },
  "category-2": { nameAr: "تصوير", isActive: true },
  "category-off": { nameAr: "قسم موقوف", isActive: false },
};

function categoryPrisma(options: {
  status?: ProviderStatus;
  ownerId?: string | null;
  primaryCategoryId?: string;
  pending?: { primaryCategoryId: string | null; businessName: string | null } | null;
  exists?: boolean;
} = {}) {
  const writes: any[] = [];
  const locks: string[] = [];
  const now = new Date();
  const ownerId = options.ownerId === undefined ? "provider-owner" : options.ownerId;
  const exists = options.exists ?? true;
  const state = {
    id: "provider-1",
    userId: ownerId,
    cityId: "city-1",
    primaryCategoryId: options.primaryCategoryId ?? "category-1",
    businessName: "عدسة",
    ownerName: null,
    phone: "+967777123456",
    whatsapp: null,
    email: null,
    description: null,
    address: null,
    logoUrl: null,
    coverUrl: null,
    status: options.status ?? ProviderStatus.ACTIVE,
    resubmittedAt: null,
    resubmitCount: 0,
    reopenedAt: null,
    reviewedAt: null,
    reviewedById: null,
    verifiedAt: null,
    verifiedById: null,
    erasedAt: null,
    ratingAverage: 0,
    ratingCount: 0,
    _count: { services: 0, packages: 0, quoteRequests: 0, reviews: 0 },
    services: [],
    packages: [],
    portfolioItems: [],
    createdAt: now,
    updatedAt: now,
  };
  const pending = options.pending ?? null;
  const tx = {
    $queryRaw: async (query: any) => {
      const text = query.strings?.join("") ?? String(query);
      if (text.includes('FROM "User"')) {
        locks.push("users");
        return [
          ...(ownerId
            ? [{ id: ownerId, role: UserRole.PROVIDER, adminRole: null, status: UserStatus.ACTIVE }]
            : []),
          { id: "reviewer-admin", role: UserRole.ADMIN, adminRole: AdminRole.OPERATIONS, status: UserStatus.ACTIVE },
        ]
          .filter((user, index, all) => all.findIndex((u) => u.id === user.id) === index)
          .sort((left, right) => left.id.localeCompare(right.id));
      }
      if (text.includes('FROM "ProviderCategory"')) {
        locks.push("category");
        const ids: string[] = query.values.find((value: unknown) => Array.isArray(value));
        return ids.filter((id) => CATEGORIES[id]).map((id) => ({ id }));
      }
      if (text.includes('FROM "Provider"')) {
        locks.push("provider");
        return exists ? [{ id: "provider-1" }] : [];
      }
      throw new Error(`Unexpected lock: ${text}`);
    },
    providerFeaturedPeriod: { findMany: async () => [] },
    portfolioItem: { findMany: async () => [] },
    providerProfileChange: {
      findFirst: async ({ where }: any) => {
        assert.equal(where.providerId, "provider-1");
        assert.equal(where.status, "PENDING");
        return pending ? { id: "change-1", ...pending } : null;
      },
    },
    provider: {
      findUnique: async () => (exists ? { ...state } : null),
      update: async ({ where, data }: any) => {
        assert.equal(where.id, "provider-1");
        writes.push(data);
        Object.assign(state, data);
        return { ...state };
      },
    },
    providerCategory: {
      count: async ({ where }: any) =>
        where.id.in.filter((id: string) => CATEGORIES[id]?.isActive).length,
      findMany: async ({ where }: any) =>
        (where?.id?.in ?? Object.keys(CATEGORIES))
          .filter((id: string) => CATEGORIES[id])
          .map((id: string) => ({
            id,
            nameAr: CATEGORIES[id]!.nameAr,
            nameEn: null,
            slug: id,
            icon: null,
            showForGroom: true,
            showForBride: true,
            isActive: CATEGORIES[id]!.isActive,
            sortOrder: 0,
          })),
    },
    city: {
      findMany: async () => [
        { id: "city-1", nameAr: "صنعاء", nameEn: null, countryCode: "YE", sortOrder: 0, isActive: true },
      ],
    },
    user: { findMany: async () => [] },
  };
  return {
    writes,
    locks,
    prisma: { $transaction: async (operation: any) => operation(tx) } as any,
  };
}

function service(prisma: any, notices: any[] = []) {
  return adminService(
    prisma,
    { disconnectUser: () => undefined } as any,
    {
      createNotificationInTransaction: async (_tx: unknown, notice: any) => {
        notices.push(notice);
        return null;
      },
    } as any,
  );
}

async function refusal(promise: Promise<unknown>): Promise<HttpException> {
  try {
    await promise;
  } catch (error) {
    assert.ok(error instanceof HttpException, `expected an HTTP refusal, got ${String(error)}`);
    return error;
  }
  assert.fail("expected the change to be refused");
}

function codeOf(error: HttpException): unknown {
  return (error.getResponse() as { code?: unknown }).code;
}

test("the team moves an approved provider to another category, and the audit keeps before and after", async () => {
  const { prisma, writes, locks } = categoryPrisma();
  const change: AdminAuditChange = { before: null, after: null };

  const provider = await runAuditedAdminRequest(change, () =>
    service(prisma).changeProviderCategory(reviewer, "provider-1", {
      categoryId: "category-2",
      reason: REASON,
    }),
  );

  assert.deepEqual(writes, [{ primaryCategoryId: "category-2" }]);
  assert.equal(provider.primaryCategory?.id, "category-2");
  assert.equal(provider.primaryCategory?.nameAr, "تصوير");
  assert.deepEqual(change, {
    before: { categoryId: "category-1" },
    after: { categoryId: "category-2" },
  });
  // The order setProviderVerified takes: the accounts, the provider, then the catalog.
  assert.deepEqual(locks, ["users", "provider", "category"]);
});

test("the audit row of the change carries the reason typed and the category before and after (RA-AD-23)", async () => {
  const { prisma } = categoryPrisma();
  const rows: any[] = [];
  const interceptor = new AdminAuditInterceptor({
    append: async (row: any) => {
      rows.push(row);
    },
  } as any);
  const body = { categoryId: "category-2", reason: `  ${REASON}  ` };
  const request = {
    method: "PATCH",
    baseUrl: "/admin",
    route: { path: "/providers/:id/category" },
    params: { id: "provider-1" },
    body,
    user: { id: "reviewer-admin", role: UserRole.ADMIN, adminRole: AdminRole.OPERATIONS },
  };
  const context = {
    switchToHttp: () => ({ getRequest: () => request, getResponse: () => ({ statusCode: 200 }) }),
  } as unknown as ExecutionContext;
  // Nest binds the handler to the async context `handle()` is called in.
  const handler = {
    handle: () =>
      defer(
        AsyncResource.bind(() =>
          from(service(prisma).changeProviderCategory(reviewer, "provider-1", body)),
        ),
      ),
  } as CallHandler;

  await firstValueFrom(interceptor.intercept(context, handler));

  assert.deepEqual(
    rows.map((row) => [row.phase, row.action, row.targetId, row.reason]),
    [
      [AdminAuditPhase.ATTEMPT, "PATCH /admin/providers/:id/category", "provider-1", REASON],
      [AdminAuditPhase.SUCCEEDED, "PATCH /admin/providers/:id/category", "provider-1", REASON],
    ],
  );
  assert.deepEqual(rows[1].before, { categoryId: "category-1" });
  assert.deepEqual(rows[1].after, { categoryId: "category-2" });
});

test("a suspended provider passed review, so his category can be changed too", async () => {
  const { prisma, writes } = categoryPrisma({ status: ProviderStatus.SUSPENDED });
  await service(prisma).changeProviderCategory(reviewer, "provider-1", {
    categoryId: "category-2",
    reason: REASON,
  });
  assert.deepEqual(writes, [{ primaryCategoryId: "category-2" }]);
});

test("a listing with no account yet (V1 4.18) can be moved", async () => {
  const { prisma, writes } = categoryPrisma({ ownerId: null });
  const notices: any[] = [];
  await service(prisma, notices).changeProviderCategory(reviewer, "provider-1", {
    categoryId: "category-2",
    reason: REASON,
  });
  assert.deepEqual(writes, [{ primaryCategoryId: "category-2" }]);
  // No account, no one to tell.
  assert.deepEqual(notices, []);
});

// D157: the provider is told his business now shows under the new category,
// on the notice that opens his profile (as a decided change of his own
// does). The reason is the team's record and stays in the audit log.
test("the provider is told the category his business now shows under", async () => {
  const { prisma } = categoryPrisma();
  const notices: any[] = [];
  await service(prisma, notices).changeProviderCategory(reviewer, "provider-1", {
    categoryId: "category-2",
    reason: REASON,
  });
  assert.equal(notices.length, 1);
  const [notice] = notices;
  assert.equal(notice.userId, "provider-owner");
  assert.equal(notice.type, "PROVIDER_PROFILE_CHANGE_REVIEWED");
  assert.equal(notice.title, "غيّرنا فئة نشاطك");
  assert.equal(notice.body, "صار نشاطك في فئة «تصوير»، ويظهر للعرسان فيها.");
  assert.equal(notice.routeTarget, "/provider/dashboard?tab=profile");
  assert.equal(notice.entityType, "Provider");
  assert.equal(notice.entityId, "provider-1");
  assert.equal(notice.data.recipientAudience, "PROVIDER");
  assert.ok(!JSON.stringify(notice).includes(REASON), "the reason stays with the team");
});

test("a refused change tells the provider nothing", async () => {
  const { prisma } = categoryPrisma();
  const notices: any[] = [];
  await refusal(
    service(prisma, notices).changeProviderCategory(reviewer, "provider-1", {
      categoryId: "category-1",
      reason: REASON,
    }),
  );
  assert.deepEqual(notices, []);
});

test("an application still in review or refused is not moved here", async () => {
  for (const status of [
    ProviderStatus.PENDING,
    ProviderStatus.NEEDS_CHANGES,
    ProviderStatus.REJECTED,
  ]) {
    const { prisma, writes } = categoryPrisma({ status });
    const error = await refusal(
      service(prisma).changeProviderCategory(reviewer, "provider-1", {
        categoryId: "category-2",
        reason: REASON,
      }),
    );
    assert.ok(error instanceof ConflictException, status);
    assert.equal(codeOf(error), "PROVIDER_CATEGORY_NOT_APPROVED");
    assert.equal(writes.length, 0);
  }
});

test("the same category is refused", async () => {
  const { prisma, writes } = categoryPrisma();
  const error = await refusal(
    service(prisma).changeProviderCategory(reviewer, "provider-1", {
      categoryId: "category-1",
      reason: REASON,
    }),
  );
  assert.ok(error instanceof ConflictException);
  assert.equal(codeOf(error), "PROVIDER_CATEGORY_UNCHANGED");
  assert.equal(writes.length, 0);
});

test("a category that is stopped or not there is refused", async () => {
  for (const categoryId of ["category-off", "category-missing"]) {
    const { prisma, writes } = categoryPrisma();
    const error = await refusal(
      service(prisma).changeProviderCategory(reviewer, "provider-1", {
        categoryId,
        reason: REASON,
      }),
    );
    assert.ok(error instanceof UnprocessableEntityException, categoryId);
    assert.equal(codeOf(error), "PROVIDER_CATEGORY_UNAVAILABLE");
    assert.equal(writes.length, 0);
  }
});

test("an admin who owns the provider cannot change his own listing", async () => {
  const { prisma, writes } = categoryPrisma({ ownerId: "reviewer-admin" });
  const error = await refusal(
    service(prisma).changeProviderCategory(reviewer, "provider-1", {
      categoryId: "category-2",
      reason: REASON,
    }),
  );
  assert.ok(error instanceof BadRequestException);
  assert.equal(codeOf(error), "PROVIDER_OWN_LISTING");
  assert.equal(writes.length, 0);
});

test("a provider that is not there is not found", async () => {
  const { prisma, writes } = categoryPrisma({ exists: false });
  await assert.rejects(
    service(prisma).changeProviderCategory(reviewer, "provider-1", {
      categoryId: "category-2",
      reason: REASON,
    }),
    NotFoundException,
  );
  assert.equal(writes.length, 0);
});

test("his own waiting request for a category is decided first, so the two paths never overwrite each other", async () => {
  const { prisma, writes } = categoryPrisma({
    pending: { primaryCategoryId: "category-2", businessName: null },
  });
  const error = await refusal(
    service(prisma).changeProviderCategory(reviewer, "provider-1", {
      categoryId: "category-2",
      reason: REASON,
    }),
  );
  assert.ok(error instanceof ConflictException);
  assert.equal(codeOf(error), "PROVIDER_CATEGORY_CHANGE_PENDING");
  assert.equal(writes.length, 0);

  // A waiting request that asks only for a new name does not stand in the way.
  const other = categoryPrisma({ pending: { primaryCategoryId: null, businessName: "عدسة الذهب" } });
  await service(other.prisma).changeProviderCategory(reviewer, "provider-1", {
    categoryId: "category-2",
    reason: REASON,
  });
  assert.deepEqual(other.writes, [{ primaryCategoryId: "category-2" }]);
});

test("the reason is a written sentence: ten characters or more once trimmed, counted as the reader sees them", async () => {
  for (const reason of ["", "   ", "  قسم خطأ  ", "مُحَمَّدٌ قال"]) {
    // «مُحَمَّدٌ قال» is 13 code points and 8 characters on the screen.
    const { prisma, writes, locks } = categoryPrisma();
    const error = await refusal(
      service(prisma).changeProviderCategory(reviewer, "provider-1", {
        categoryId: "category-2",
        reason,
      }),
    );
    assert.ok(error instanceof BadRequestException, JSON.stringify(reason));
    assert.equal(codeOf(error), "PROVIDER_CATEGORY_REASON_REQUIRED");
    assert.equal(writes.length, 0);
    assert.equal(locks.length, 0);
  }
  const { prisma, writes } = categoryPrisma();
  await service(prisma).changeProviderCategory(reviewer, "provider-1", {
    categoryId: "category-2",
    reason: "  نشاطه تصوير  ",
  });
  assert.equal(writes.length, 1);
});
