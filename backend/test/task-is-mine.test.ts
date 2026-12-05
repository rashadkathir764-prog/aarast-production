import "reflect-metadata";

import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ContributionAction,
  ContributionEntityType,
  SharedMemberRole,
  WeddingTaskPriority,
  WeddingTaskStatus,
} from "@prisma/client";
import { TasksService } from "../src/tasks/tasks.service";
import { tasksService } from "./support/owner-ports";

// A partner reads every task of the plan, so the phone cannot tell
// his own («لي», «بقية مهامك») from the list. Each task says it: `isMine`.

const now = new Date("2026-12-05T09:00:00.000Z");

function memberContext(role: SharedMemberRole, userId: string) {
  return {
    plan: {
      id: "plan-1",
      ownerUserId: "owner-1",
      weddingDate: null,
      status: "ACTIVE",
    },
    isOwner: false,
    sharedMember: {
      id: `member-${userId}`,
      weddingPlanId: "plan-1",
      userId,
      role,
      canManageTasks: true,
      canManageGuests: false,
      authorityVersion: 1,
      receiveNotifications: true,
      createdAt: now,
      updatedAt: now,
    },
  } as any;
}

function ownerContext() {
  return {
    plan: {
      id: "plan-1",
      ownerUserId: "owner-1",
      weddingDate: null,
      status: "ACTIVE",
    },
    isOwner: true,
    sharedMember: null,
  } as any;
}

function task(id: string, assigneeUserId: string | null) {
  return {
    id,
    weddingPlanId: "plan-1",
    assigneeUserId,
    responsibleName: null,
    responsiblePhone: null,
    responsibleSource: null,
    title: `Task ${id}`,
    description: null,
    dueDate: null,
    taskCategory: null,
    reminderAt: null,
    status: WeddingTaskStatus.TODO,
    priority: WeddingTaskPriority.MEDIUM,
    privateToUserId: null,
    linkedBudgetCategoryId: null,
    linkedCostId: null,
    linkedScheduleId: null,
    autoClosedAt: null,
    createdAt: now,
    updatedAt: now,
    checklistItems: [],
  };
}

const assignedToPartner = task("t-his", "partner-1");
const addedByPartner = task("t-added", "noura-1");
const noura = task("t-noura", "noura-1");
const nobody = task("t-nobody", null);
// A private task writes no contribution event; it is its account's own.
const keptByPartner = { ...task("t-kept", null), privateToUserId: "partner-1" };
const plainTasks = [assignedToPartner, addedByPartner, noura, nobody, keptByPartner];

function serviceFor(context: any, contributions: Record<string, string[]>) {
  const prisma = {
    weddingTask: {
      findMany: async () => plainTasks,
      findUnique: async ({ where }: any) =>
        plainTasks.find((item) => item.id === where.id) ?? null,
      findFirst: async ({ where }: any) =>
        plainTasks.find((item) => item.id === where.id) ?? null,
    },
  } as any;
  const permissions = {
    assertPlanReadable: async () => context,
    assertPlanReadableInTransaction: async () => context,
    canManageTasks: () => true,
    canViewMoney: () => false,
    // The membership stands; this test is about which tasks are whose.
    liveAuthorizationFilter: async () => ({}),
  } as any;
  const scope = {
    qualifyingEntityIds: async (
      _planId: string,
      actorUserId: string,
      entityTypes: readonly ContributionEntityType[],
      actions: readonly ContributionAction[],
    ) => {
      assert.deepEqual(entityTypes, [ContributionEntityType.TASK]);
      assert.deepEqual(actions, [
        ContributionAction.CREATED,
        ContributionAction.COMPLETED,
      ]);
      return contributions[actorUserId] ?? [];
    },
  } as any;
  return tasksService(
    prisma,
    permissions,
    { notifyTaskDue: async () => undefined },
    {},
    scope,
  ) as TasksService;
}

function mineById(tasks: { id: string; isMine: boolean }[]) {
  return Object.fromEntries(tasks.map((item) => [item.id, item.isMine]));
}

test("a partner's task list holds every task and marks only his own as his", async () => {
  const service = serviceFor(
    memberContext(SharedMemberRole.GROOM, "partner-1"),
    { "partner-1": [addedByPartner.id] },
  );
  const tasks = await service.findForPlan({ id: "partner-1" } as any, "plan-1");

  assert.deepEqual(mineById(tasks), {
    "t-his": true,
    "t-added": true,
    "t-noura": false,
    "t-nobody": false,
    "t-kept": true,
  });
});

test("a partner reading one task by id is told whether it is his", async () => {
  const service = serviceFor(
    memberContext(SharedMemberRole.BRIDE, "partner-1"),
    { "partner-1": [addedByPartner.id] },
  );
  const partner = { id: "partner-1" } as any;

  assert.equal((await service.findOne(partner, noura.id)).isMine, false);
  assert.equal((await service.findOne(partner, addedByPartner.id)).isMine, true);
});

test("a helper's scoped list keeps only their tasks, each marked as theirs", async () => {
  const service = serviceFor(
    memberContext(SharedMemberRole.CONTRIBUTOR, "helper-1"),
    { "helper-1": [nobody.id] },
  );
  const tasks = await service.findForPlan({ id: "helper-1" } as any, "plan-1");

  assert.deepEqual(mineById(tasks), { "t-nobody": true });
});

test("the owner is told only the tasks given to them are theirs", async () => {
  const ownerTask = task("t-owner", "owner-1");
  plainTasks.push(ownerTask);
  try {
    const service = serviceFor(ownerContext(), {});
    const tasks = await service.findForPlan({ id: "owner-1" } as any, "plan-1");

    assert.equal(mineById(tasks)["t-owner"], true);
    assert.equal(mineById(tasks)["t-nobody"], false);
  } finally {
    plainTasks.pop();
  }
});

test("a partner's own writes answer with the task marked as his or not", async () => {
  const created = task("t-new", null);
  let current: any = noura;
  const recorded: string[] = [];
  const prisma: any = {
    weddingTask: {
      create: async () => created,
      findUnique: async ({ where }: any) =>
        where.id === created.id ? created : current,
      update: async ({ data }: any) => {
        current = { ...current, ...data, updatedAt: new Date(now.getTime() + 1) };
        return current;
      },
    },
    $queryRaw: async () => [{ id: noura.id }],
  };
  prisma.$transaction = async (operation: (tx: any) => Promise<unknown>) =>
    operation(prisma);
  const context = memberContext(SharedMemberRole.GROOM, "partner-1");
  const permissions = {
    assertPlanReadable: async () => context,
    assertPlanReadableInTransaction: async () => context,
    assertTaskManageableInTransaction: async () => context,
    canManageTasks: () => true,
    canViewMoney: () => false,
  } as any;
  const history = {
    recordForContextInTransaction: async (_tx: unknown, _context: unknown, input: any) => {
      if (input.action === ContributionAction.CREATED) recorded.push(input.entityId);
    },
  };
  const scope = {
    qualifyingEntityIdsInTransaction: async (
      _tx: unknown,
      _planId: string,
      actorUserId: string,
    ) => (actorUserId === "partner-1" ? [...recorded] : []),
  };
  const service = tasksService(
    prisma,
    permissions,
    { notifyTaskDue: async () => undefined },
    history,
    scope,
  ) as TasksService;
  const partner = { id: "partner-1" } as any;

  const made = await service.create(partner, "plan-1", { title: created.title } as any);
  const edited = await service.update(partner, noura.id, { title: "Renamed" } as any);

  assert.equal(made.isMine, true);
  assert.equal(edited.isMine, false);
});
