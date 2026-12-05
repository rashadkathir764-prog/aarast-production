import "reflect-metadata";

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import {
  BadRequestException,
  ConflictException,
  NotFoundException,
  ValidationPipe,
} from "@nestjs/common";
import {
  ProviderStatus,
  SharedMemberRole,
  WeddingPlanStatus,
  WeddingPersona,
} from "@prisma/client";
import {
  AvailableContextRole,
  ContextsService,
} from "../src/modules/identity/internal/profile/contexts.service";
import { ValidateContextDto } from "../src/modules/identity/api/context-dto/validate-context.dto";
import { PermissionService } from "../src/modules/collaboration/internal/permission.service";
import { PlanReadService } from "../src/modules/planning/infrastructure/plan-read.service";
import { UpdateProfileDto } from "../src/modules/identity/api/user-dto/update-profile.dto";
import { WeddingPlansService } from "../src/wedding-plans/wedding-plans.service";
import { collaborationHistory, collaborationPermissions, ownerPorts, planningOwnerPorts } from "./support/owner-ports";

const currentUser = { id: "user-1" } as any;
const now = new Date("2026-07-25T12:00:00.000Z");

function plan(
  id: string,
  ownerUserId: string,
  title: string,
  options: {
    status?: WeddingPlanStatus;
    updatedAt?: Date;
  } = {},
) {
  return {
    id,
    ownerUserId,
    title,
    city: null,
    location: null,
    weddingDate: null,
    priorities: [],
    estimatedBudget: null,
    currency: "YER",
    onboardingPath: null,
    persona: null,
    onboardingCompletedAt: null,
    importMigrationId: null,
    status: options.status ?? WeddingPlanStatus.PLANNING,
    createdAt: now,
    updatedAt: options.updatedAt ?? now,
  } as any;
}

function membership(
  weddingPlan: ReturnType<typeof plan>,
  options: {
    userId?: string;
    role?: SharedMemberRole;
    canViewMoney?: boolean;
    canEditPlan?: boolean;
    canManageTasks?: boolean;
    canManageGuests?: boolean;
    canManageProviders?: boolean;
    canInviteMembers?: boolean;
    canManageMoney?: boolean;
    authorityVersion?: number;
  } = {},
) {
  return {
    id: `member-${weddingPlan.id}`,
    weddingPlanId: weddingPlan.id,
    userId: options.userId ?? currentUser.id,
    role: options.role ?? SharedMemberRole.VIEWER,
    canViewMoney: options.canViewMoney ?? false,
    canEditPlan: options.canEditPlan ?? false,
    canManageTasks: options.canManageTasks ?? false,
    canManageGuests: options.canManageGuests ?? false,
    canManageProviders: options.canManageProviders ?? false,
    canInviteMembers: options.canInviteMembers ?? false,
    canManageMoney: options.canManageMoney ?? false,
    receiveNotifications: true,
    authorityVersion: options.authorityVersion ?? 1,
    createdAt: now,
    updatedAt: now,
    weddingPlan,
  };
}

function provider(
  id: string,
  userId = currentUser.id,
  status: ProviderStatus = ProviderStatus.PENDING,
) {
  return {
    id,
    userId,
    businessName: `Provider ${id}`,
    status,
  } as any;
}

class FakeContextsPrisma {
  plans: Array<ReturnType<typeof plan>> = [];
  memberships: Array<ReturnType<typeof membership>> = [];
  providers: Array<ReturnType<typeof provider>> = [];
  /** D63: the accounts waiting out their deletion. */
  deletionPendingUserIds = new Set<string>();

  weddingPlan: any;
  user = {
    findMany: async ({ where }: any) =>
      (where.id.in as string[])
        .filter((id) => this.deletionPendingUserIds.has(id))
        .map((id) => ({ id })),
  };

  constructor() {
    // Planning reads its rows through its port: owned plans by owner, the
    // membership plans by id list, one plan by id. A fixture attaches the
    // shared plan to its membership; the planning table sees it too.
    const knownPlans = () => [
      ...this.plans,
      ...this.memberships
        .map((item) => item.weddingPlan)
        .filter((item) => !this.plans.some((known) => known.id === item.id)),
    ];
    this.weddingPlan = {
      findMany: async ({ where }: any) =>
        where.id
          ? knownPlans().filter((item) => where.id.in.includes(item.id))
          : this.plans.filter((item) => item.ownerUserId === where.ownerUserId),
      findUnique: async ({ where }: any) =>
        knownPlans().find((item) => item.id === where.id) ?? null,
      findFirst: async ({ where }: any) =>
        this.plans.find(
          (item) =>
            item.id === where.id && item.ownerUserId === where.ownerUserId,
        ) ?? null,
    };
  }

  sharedMember = {
    findMany: async ({ where }: any) =>
      this.memberships.filter((item) => item.userId === where.userId),
    findUnique: async ({ where }: any) => {
      const key = where.weddingPlanId_userId;
      return (
        this.memberships.find(
          (item) =>
            item.weddingPlanId === key.weddingPlanId &&
            item.userId === key.userId,
        ) ?? null
      );
    },
  };

  provider = {
    findUnique: async ({ where }: any) =>
      this.providers.find((item) => item.userId === where.userId) ?? null,
    findFirst: async ({ where }: any) =>
      this.providers.find(
        (item) => item.id === where.id && item.userId === where.userId,
      ) ?? null,
  };
}

function contextsHarness() {
  const prisma = new FakeContextsPrisma();
  const permissions = new PermissionService({} as any, new PlanReadService());
  return {
    prisma,
    service: new ContextsService(prisma as any, permissions, ownerPorts.plans, ownerPorts.providers),
  };
}

test("owner-only account exposes one trusted owner context", async () => {
  const { prisma, service } = contextsHarness();
  const ownedPlan = plan("plan-owner", currentUser.id, "My wedding");
  ownedPlan.persona = WeddingPersona.GROOM;
  prisma.plans.push(ownedPlan);

  const contexts = await service.list(currentUser);

  assert.equal(contexts.length, 1);
  assert.equal(contexts[0].contextKey, "plan:plan-owner:owner");
  assert.equal(contexts[0].role, AvailableContextRole.OWNER);
  assert.equal(contexts[0].weddingPlanId, "plan-owner");
  assert.equal(contexts[0].providerId, null);
  assert.equal(contexts[0].persona, WeddingPersona.GROOM);
  assert.equal(contexts[0].permissions.canManageMoney, true);
  assert.equal(contexts[0].permissions.canManageProviderProfile, false);
});

test("contributor-only account exposes current stored permissions", async () => {
  const { prisma, service } = contextsHarness();
  const sharedPlan = plan("plan-shared", "owner-2", "Shared wedding");
  prisma.memberships.push(
    membership(sharedPlan, {
      role: SharedMemberRole.FINANCE_MANAGER,
      canViewMoney: true,
      canManageMoney: true,
      canManageProviders: true,
    }),
  );

  const [context] = await service.list(currentUser);

  assert.equal(context.contextKey, "plan:plan-shared:contributor");
  assert.equal(context.role, AvailableContextRole.CONTRIBUTOR);
  assert.equal(context.membershipId, "member-plan-shared");
  assert.equal(context.membershipAuthorityVersion, 1);
  assert.equal(context.permissions.canViewMoney, true);
  assert.equal(context.permissions.canManageMoney, true);
  assert.equal(context.permissions.canManageProviders, true);
  assert.equal(context.permissions.canEditPlan, false);
});

test("FULL plan access mode never elevates stored contributor permissions", async () => {
  const { prisma, service } = contextsHarness();
  prisma.memberships.push(
    membership(plan("plan-viewer", "owner-2", "Viewer plan")),
  );

  const [context] = (await service.list(currentUser)) as Array<any>;

  assert.equal(context.lifecycle, WeddingPlanStatus.PLANNING);
  assert.equal(context.accessMode, "FULL");
  assert.equal(context.permissions.canViewPlan, true);
  assert.equal(context.permissions.canEditPlan, false);
  assert.equal(context.permissions.canManageTasks, false);
  assert.equal(context.permissions.canManageGuests, false);
  assert.equal(context.permissions.canManageProviders, false);
  assert.equal(context.permissions.canInviteMembers, false);
  assert.equal(context.permissions.canManageMoney, false);
});

test("provider-only account is derived from Provider.userId, not appRole", async () => {
  const { prisma, service } = contextsHarness();
  prisma.providers.push(provider("provider-1"));

  const contexts = await service.list({
    ...currentUser,
    role: "USER",
    appRole: "WEDDING_USER",
  });

  assert.deepEqual(contexts.map((item) => item.contextKey), [
    "provider:provider-1",
  ]);
  assert.equal(contexts[0].role, AvailableContextRole.PROVIDER);
  assert.equal(contexts[0].persona, null);
  assert.equal(contexts[0].permissions.canManageProviderProfile, true);
  assert.equal(contexts[0].permissions.canViewPlan, false);
});

test("owner and contributor contexts coexist for different plans", async () => {
  const { prisma, service } = contextsHarness();
  prisma.plans.push(plan("plan-owned", currentUser.id, "Owned"));
  prisma.memberships.push(
    membership(plan("plan-member", "owner-2", "Contributed")),
  );

  const contexts = await service.list(currentUser);

  assert.deepEqual(
    new Set(contexts.map((item) => item.role)),
    new Set([AvailableContextRole.OWNER, AvailableContextRole.CONTRIBUTOR]),
  );
});

test("owner and provider contexts coexist for one account", async () => {
  const { prisma, service } = contextsHarness();
  prisma.plans.push(plan("plan-owned", currentUser.id, "Owned"));
  prisma.providers.push(provider("provider-1"));

  const contexts = await service.list(currentUser);

  assert.deepEqual(contexts.map((item) => item.contextKey), [
    "plan:plan-owned:owner",
    "provider:provider-1",
  ]);
});

test("one account can expose owner, contributor, and provider contexts", async () => {
  const { prisma, service } = contextsHarness();
  prisma.plans.push(plan("plan-owned", currentUser.id, "Owned"));
  prisma.memberships.push(
    membership(plan("plan-member", "owner-2", "Contributed")),
  );
  prisma.providers.push(provider("provider-1"));

  const contexts = await service.list(currentUser);

  assert.deepEqual(contexts.map((item) => item.role), [
    AvailableContextRole.OWNER,
    AvailableContextRole.CONTRIBUTOR,
    AvailableContextRole.PROVIDER,
  ]);
});

test("owner, contributor, and provider contexts expose additive lifecycle-aware fields", async () => {
  const { prisma, service } = contextsHarness();
  prisma.plans.push(plan("plan-owned", currentUser.id, "Owned"));
  prisma.memberships.push(
    membership(plan("plan-member", "owner-2", "Contributed")),
  );
  prisma.providers.push(
    provider("provider-1", currentUser.id, ProviderStatus.ACTIVE),
  );

  const contexts = (await service.list(currentUser)) as Array<any>;

  assert.deepEqual(
    contexts.map(
      ({ contextKey, persona, lifecycle, accessMode, capabilities }) => ({
      contextKey,
      persona,
      lifecycle,
      accessMode,
      capabilities,
      }),
    ),
    [
      {
        contextKey: "plan:plan-owned:owner",
        persona: null,
        lifecycle: WeddingPlanStatus.PLANNING,
        accessMode: "FULL",
        capabilities: {
          canViewProviderProfile: false,
          canManageProviderProfile: false,
          canUseProviderOperations: false,
        },
      },
      {
        contextKey: "plan:plan-member:contributor",
        persona: null,
        lifecycle: WeddingPlanStatus.PLANNING,
        accessMode: "FULL",
        capabilities: {
          canViewProviderProfile: false,
          canManageProviderProfile: false,
          canUseProviderOperations: false,
        },
      },
      {
        contextKey: "provider:provider-1",
        persona: null,
        lifecycle: ProviderStatus.ACTIVE,
        accessMode: "FULL",
        capabilities: {
          canViewProviderProfile: true,
          canManageProviderProfile: true,
          canUseProviderOperations: true,
        },
      },
    ],
  );
});

test("every provider lifecycle reports truthful profile and operation capabilities", async () => {
  const expectations: Record<
    ProviderStatus,
    {
      accessMode: "FULL" | "LIMITED" | "READ_ONLY";
      canManageProviderProfile: boolean;
      canUseProviderOperations: boolean;
    }
  > = {
    [ProviderStatus.ACTIVE]: {
      accessMode: "FULL",
      canManageProviderProfile: true,
      canUseProviderOperations: true,
    },
    [ProviderStatus.PENDING]: {
      accessMode: "LIMITED",
      canManageProviderProfile: true,
      canUseProviderOperations: false,
    },
    [ProviderStatus.NEEDS_CHANGES]: {
      accessMode: "LIMITED",
      canManageProviderProfile: true,
      canUseProviderOperations: false,
    },
    [ProviderStatus.SUSPENDED]: {
      accessMode: "READ_ONLY",
      canManageProviderProfile: false,
      canUseProviderOperations: false,
    },
    [ProviderStatus.REJECTED]: {
      accessMode: "READ_ONLY",
      canManageProviderProfile: false,
      canUseProviderOperations: false,
    },
  };

  for (const status of Object.values(ProviderStatus)) {
    const { prisma, service } = contextsHarness();
    prisma.providers.push(provider(`provider-${status}`, currentUser.id, status));

    const [listed] = (await service.list(currentUser)) as Array<any>;
    const validated = (await service.validate(
      currentUser,
      listed.contextKey,
    )) as any;

    for (const context of [listed, validated]) {
      assert.equal(context.lifecycle, status);
      assert.equal(context.accessMode, expectations[status].accessMode);
      assert.deepEqual(context.capabilities, {
        canViewProviderProfile: true,
        canManageProviderProfile:
          expectations[status].canManageProviderProfile,
        canUseProviderOperations:
          expectations[status].canUseProviderOperations,
      });
      assert.equal(context.isAvailable, true);
      assert.equal(
        context.permissions.canManageProviderProfile,
        expectations[status].canManageProviderProfile,
      );
    }
  }
});

test("multiple contributor plans produce distinct canonical contexts", async () => {
  const { prisma, service } = contextsHarness();
  prisma.memberships.push(
    membership(plan("plan-a", "owner-a", "A")),
    membership(plan("plan-b", "owner-b", "B")),
  );

  const contexts = await service.list(currentUser);

  assert.deepEqual(
    new Set(contexts.map((item) => item.contextKey)),
    new Set(["plan:plan-a:contributor", "plan:plan-b:contributor"]),
  );
});

test("multiple owned plans produce distinct canonical contexts", async () => {
  const { prisma, service } = contextsHarness();
  prisma.plans.push(
    plan("plan-a", currentUser.id, "A"),
    plan("plan-b", currentUser.id, "B"),
  );

  const contexts = await service.list(currentUser);

  assert.deepEqual(
    new Set(contexts.map((item) => item.contextKey)),
    new Set(["plan:plan-a:owner", "plan:plan-b:owner"]),
  );
});

test("an accidental membership on an owned plan does not duplicate it", async () => {
  const { prisma, service } = contextsHarness();
  const owned = plan("plan-owned", currentUser.id, "Owned");
  prisma.plans.push(owned);
  prisma.memberships.push(membership(owned));

  const contexts = await service.list(currentUser);

  assert.deepEqual(contexts.map((item) => item.contextKey), [
    "plan:plan-owned:owner",
  ]);
});

test("validation returns server-owned context fields for every key type", async () => {
  const { prisma, service } = contextsHarness();
  const owned = plan("plan-owned", currentUser.id, "Trusted owned title");
  const shared = plan("plan-shared", "owner-2", "Trusted shared title");
  prisma.plans.push(owned);
  prisma.memberships.push(
    membership(shared, { canViewMoney: true, canManageProviders: true }),
  );
  prisma.providers.push(provider("provider-1"));

  const ownerContext = await service.validate(
    currentUser,
    "plan:plan-owned:owner",
  );
  const contributorContext = await service.validate(
    currentUser,
    "plan:plan-shared:contributor",
  );
  const providerContext = await service.validate(
    currentUser,
    "provider:provider-1",
  );

  assert.equal(ownerContext.displayName, "Trusted owned title");
  assert.equal(contributorContext.displayName, "Trusted shared title");
  assert.equal(contributorContext.permissions.canManageProviders, true);
  assert.equal(providerContext.displayName, "Provider provider-1");
});

test("validation rejects malformed, inaccessible plan, and foreign provider keys", async () => {
  const { prisma, service } = contextsHarness();
  prisma.plans.push(plan("plan-foreign", "owner-2", "Foreign"));
  prisma.providers.push(provider("provider-foreign", "user-2"));

  await assert.rejects(
    service.validate(currentUser, " plan:plan-foreign:owner"),
    BadRequestException,
  );
  await assert.rejects(
    service.validate(currentUser, "plan:plan-foreign:owner"),
    NotFoundException,
  );
  await assert.rejects(
    service.validate(currentUser, "provider:provider-foreign"),
    NotFoundException,
  );
});

test("removing a membership makes the same context key invalid immediately", async () => {
  const { prisma, service } = contextsHarness();
  const shared = plan("plan-shared", "owner-2", "Shared");
  prisma.memberships.push(membership(shared));

  assert.equal(
    (
      await service.validate(
        currentUser,
        "plan:plan-shared:contributor",
      )
    ).weddingPlanId,
    "plan-shared",
  );

  prisma.memberships.length = 0;

  await assert.rejects(
    service.validate(currentUser, "plan:plan-shared:contributor"),
    NotFoundException,
  );
});

test("D63: a plan whose owner waits out his account deletion is closed to its members", async () => {
  const { prisma, service } = contextsHarness();
  prisma.memberships.push(
    membership(plan("plan-waiting", "owner-2", "Waiting")),
    membership(plan("plan-open", "owner-3", "Open")),
  );
  prisma.deletionPendingUserIds.add("owner-2");

  const contexts = await service.list(currentUser);
  assert.deepEqual(
    contexts.map((context) => context.weddingPlanId),
    ["plan-open"],
  );
  await assert.rejects(
    service.validate(currentUser, "plan:plan-waiting:contributor"),
    NotFoundException,
  );

  // Taken back: the plan is the member's again.
  prisma.deletionPendingUserIds.clear();
  assert.equal(
    (await service.validate(currentUser, "plan:plan-waiting:contributor"))
      .weddingPlanId,
    "plan-waiting",
  );
});

test("archived plans stay discoverable but cannot validate as active contexts", async () => {
  const { prisma, service } = contextsHarness();
  prisma.plans.push(
    plan("plan-archived", currentUser.id, "Archived", {
      status: WeddingPlanStatus.ARCHIVED,
    }),
  );

  const [context] = (await service.list(currentUser)) as Array<any>;

  assert.equal(context.lifecycle, WeddingPlanStatus.ARCHIVED);
  assert.equal(context.accessMode, "READ_ONLY");
  assert.equal(context.isAvailable, false);
  assert.equal(context.unavailableReason, "PLAN_ARCHIVED");
  assert.equal(context.permissions.canEditPlan, false);
  assert.equal(context.permissions.canManageTasks, false);
  assert.equal(context.permissions.canManageMoney, false);
  await assert.rejects(
    service.validate(currentUser, "plan:plan-archived:owner"),
    ConflictException,
  );
});

test("findActive returns null when the stored plan no longer exists", async () => {
  let planQueries = 0;
  const prisma = {
    user: {
      findUnique: async () => ({ activeWeddingPlanId: "plan-missing" }),
    },
    sharedMember: { findMany: async () => [] },
    weddingPlan: {
      findFirst: async () => {
        planQueries += 1;
        return null;
      },
    },
  };
  const service = new WeddingPlansService(
    prisma as any,
    collaborationPermissions({}) as any,
    collaborationHistory({}) as any,
    ...planningOwnerPorts,
  );

  const active = await service.findActive(currentUser);

  assert.equal(active, null);
  assert.equal(planQueries, 1);
});

test("findActive never chooses another available plan after access loss", async () => {
  let planQueries = 0;
  const otherPlan = plan("plan-other", currentUser.id, "Other plan");
  const prisma = {
    user: {
      findUnique: async () => ({ activeWeddingPlanId: "plan-revoked" }),
    },
    sharedMember: { findMany: async () => [] },
    weddingPlan: {
      findFirst: async () => {
        planQueries += 1;
        return planQueries === 1 ? null : otherPlan;
      },
    },
  };
  const permissions = {
    assertPlanReadable: async () => ({
      plan: otherPlan,
      isOwner: true,
      sharedMember: null,
    }),
    canViewMoney: () => true,
  };
  const service = new WeddingPlansService(
    prisma as any,
    collaborationPermissions(permissions) as any,
    collaborationHistory({}) as any,
    ...planningOwnerPorts,
  );

  const active = await service.findActive(currentUser);

  assert.equal(active, null);
  assert.equal(planQueries, 1);
});

test("public profile validation rejects appRole while preserving persona updates", async () => {
  const pipe = new ValidationPipe({
    whitelist: true,
    forbidNonWhitelisted: true,
    transform: true,
  });
  const metadata = {
    type: "body" as const,
    metatype: ValidateContextDto,
    data: "",
  };

  await assert.rejects(
    pipe.transform(
      { contextKey: "provider:provider-1", appRole: "PROVIDER" },
      metadata,
    ),
    BadRequestException,
  );

  const profileMetadata = {
    type: "body" as const,
    metatype: UpdateProfileDto,
    data: "",
  };
  await assert.rejects(
    pipe.transform({ appRole: "PROVIDER" }, profileMetadata),
    BadRequestException,
  );
  const profile = await pipe.transform(
    { persona: WeddingPersona.BRIDE },
    profileMetadata,
  );
  assert.equal((profile as { persona: WeddingPersona }).persona, "BRIDE");
});

test("contexts routes are canonical, authenticated, and module-wired", () => {
  const root = join(__dirname, "..");
  const controller = readFileSync(
    join(root, "src/modules/identity/api/contexts.controller.ts"),
    "utf8",
  );
  const appModule = readFileSync(join(root, "src/app.module.ts"), "utf8");

  assert.match(controller, /@Controller\("api\/v1\/contexts"\)/);
  assert.match(controller, /@UseGuards\(JwtAuthGuard\)/);
  assert.match(controller, /@Get\(\)/);
  assert.match(controller, /@Post\("validate"\)/);
  assert.match(appModule, /IdentityModule/);
  assert.doesNotMatch(appModule, /ContextsModule/);
});

test("D59: each plan context carries the reader's form, resolved once by the server", async () => {
  const { prisma, service } = contextsHarness();
  // An invited bride without a persona of her own, helping in محمد's plan:
  // her partner role says she is a woman (the phone used to read the plan's
  // side and spoke to her as a man).
  const groomPlan = plan("plan-groom", "owner-2", "عرس محمد");
  groomPlan.persona = WeddingPersona.GROOM;
  prisma.memberships.push(membership(groomPlan, { role: SharedMemberRole.BRIDE }));
  // Her own plan, then a helper in a bride's plan: the plan's side.
  const ownPlan = plan("plan-own", currentUser.id, "عرس سلمى");
  ownPlan.persona = WeddingPersona.BRIDE;
  prisma.plans.push(ownPlan);
  const sisterPlan = plan("plan-sister", "owner-3", "عرس نورة");
  sisterPlan.persona = WeddingPersona.BRIDE;
  prisma.memberships.push({
    ...membership(sisterPlan, { role: SharedMemberRole.HELPER }),
    id: "member-plan-sister",
  });
  prisma.providers.push(provider("provider-1"));

  const contexts = await service.list({ ...currentUser, persona: null });
  const formOf = (key: string) =>
    contexts.find((context) => context.contextKey === key)?.readerForm;
  assert.equal(formOf("plan:plan-groom:contributor"), "FEMININE");
  assert.equal(formOf("plan:plan-own:owner"), "FEMININE");
  assert.equal(formOf("plan:plan-sister:contributor"), "FEMININE");
  assert.equal(formOf("provider:provider-1"), null);

  // A groom's account is spoken to as a man in a bride's plan (q09, q17).
  const asGroom = await service.validate(
    { ...currentUser, persona: WeddingPersona.GROOM },
    "plan:plan-sister:contributor",
  );
  assert.equal(asGroom.readerForm, "MASCULINE");
});

test("NEW-963: each contributor context carries the member's stored role", async () => {
  const { prisma, service } = contextsHarness();
  // The phone names the membership by its exact role (شريك، مساعد، من الأهل)
  // at every entry; the role is the SharedMember row's, nothing worked out.
  prisma.memberships.push(
    membership(plan("plan-family", "owner-2", "عرس محمد"), {
      role: SharedMemberRole.FAMILY,
    }),
  );
  prisma.memberships.push({
    ...membership(plan("plan-helper", "owner-3", "عرس نورة"), {
      role: SharedMemberRole.HELPER,
    }),
    id: "member-plan-helper",
  });
  prisma.plans.push(plan("plan-own", currentUser.id, "عرس سلمى"));
  prisma.providers.push(provider("provider-1"));

  const contexts = (await service.list(currentUser)) as Array<any>;
  const roleOf = (key: string) =>
    contexts.find((context) => context.contextKey === key)?.memberRole;
  assert.equal(roleOf("plan:plan-family:contributor"), "FAMILY");
  assert.equal(roleOf("plan:plan-helper:contributor"), "HELPER");
  // The owner and the provider are no plan's member.
  assert.equal(roleOf("plan:plan-own:owner"), null);
  assert.equal(roleOf("provider:provider-1"), null);

  const validated = (await service.validate(
    currentUser,
    "plan:plan-helper:contributor",
  )) as any;
  assert.equal(validated.memberRole, "HELPER");
});
