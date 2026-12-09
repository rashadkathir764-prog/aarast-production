import 'reflect-metadata';

import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  ContributionAction,
  ContributionEntityType,
  PaymentScheduleStatus,
  Prisma,
  WeddingCostStatus,
  WeddingPlanStatus,
  WeddingTaskStatus,
} from '@prisma/client';
import { findConversationProviderId } from '../src/conversations/conversation-lifecycle';
import { ContributorScopeService } from '../src/modules/collaboration/internal/contributor-scope.service';
import { PermissionService } from '../src/modules/collaboration/internal/permission.service';
import { FinancePortService } from '../src/modules/finance/infrastructure/finance-port.service';
import { catalogWithoutMoneyLinks } from './support/owner-ports';
import { ProviderReadService } from '../src/modules/marketplace/infrastructure/provider-read.service';
import { PlanReadService } from '../src/modules/planning/infrastructure/plan-read.service';
import { TasksPortService } from '../src/modules/tasks/infrastructure/tasks-port.service';

// The notifications service used to walk the planning plans, their members,
// the due tasks and payment schedules, the contribution history, the
// provider row and the conversation's provider itself, and to lock the plan,
// member, task, cost, schedule and provider rows with its own SQL. Each
// owner now serves the read and takes the lock on the caller's client with
// the statement notifications ran.

function recorder() {
  const calls: Array<[string, unknown]> = [];
  const sql = (query: { strings: string[]; values: unknown[] }) => ({
    sql: query.strings.join('?').replace(/\s+/g, ' ').trim(),
    values: query.values,
  });
  const delegate = (table: string, results: Record<string, unknown>) =>
    Object.fromEntries(
      Object.entries(results).map(([method, result]) => [
        method,
        async (args: unknown) => { calls.push([`${table}.${method}`, args]); return result; },
      ]),
    );
  const tx = {
    $queryRaw: async (query: { strings: string[]; values: unknown[] }) => { calls.push(['$queryRaw', sql(query)]); return [{ id: 'row' }]; },
    weddingPlan: delegate('weddingPlan', { findMany: [{ id: 'plan-1' }] }),
    sharedMember: delegate('sharedMember', {}),
    contributionEvent: delegate('contributionEvent', {
      findMany: [
        { entityId: 'task-1', entityType: ContributionEntityType.TASK, historyScope: { weddingPlanId: 'plan-1' }, contributorTenure: { actorUserId: 'user-1' } },
        { entityId: 'cost-1', entityType: ContributionEntityType.WEDDING_COST, historyScope: { weddingPlanId: 'plan-1' }, contributorTenure: { actorUserId: null } },
      ],
    }),
    weddingTask: delegate('weddingTask', { findMany: [{ id: 'task-1', weddingPlanId: 'plan-1' }], findUnique: { id: 'task-1', weddingPlanId: 'plan-1' }, findFirst: { id: 'task-1' } }),
    // RA-BE-53: a due schedule is read against what its cost still owes.
    // D174: and against the agreement's other pending dates.
    paymentSchedule: delegate('paymentSchedule', { findMany: [{ id: 'schedule-1', weddingCostId: 'cost-1', amount: new Prisma.Decimal('100'), dueDate: new Date('2026-09-20T00:00:00.000Z'), status: PaymentScheduleStatus.PENDING, createdAt: new Date('2026-09-01T00:00:00.000Z'), weddingCost: { weddingPlanId: 'plan-1', totalAmount: new Prisma.Decimal('1000'), paidAmount: new Prisma.Decimal('0'), mahrDeferredAmount: null } }], findFirst: { id: 'schedule-1' } }),
    provider: delegate('provider', { findUnique: { id: 'provider-1', userId: 'user-1' } }),
    conversation: delegate('conversation', { findUnique: { providerId: 'provider-1' } }),
  } as unknown as Prisma.TransactionClient;
  return { tx, calls };
}

const before = new Date('2026-09-24T20:59:59.999Z');

test('planning lists the plans in a status and locks plan rows in id order', async () => {
  const { tx, calls } = recorder();
  const plans = new PlanReadService();
  assert.deepEqual(await plans.listPlansInStatus(tx, WeddingPlanStatus.PLANNING), [{ id: 'plan-1' }]);
  assert.deepEqual(await plans.lockPlanRowsForShareInTransaction(tx, []), []);
  assert.deepEqual(await plans.lockPlanRowsForShareInTransaction(tx, ['plan-2', 'plan-1', 'plan-2']), [{ id: 'row' }]);
  assert.deepEqual(calls, [
    ['weddingPlan.findMany', { where: { status: WeddingPlanStatus.PLANNING } }],
    ['$queryRaw', { sql: 'SELECT "id" FROM "WeddingPlan" WHERE "id" = ANY(?::text[]) ORDER BY "id" ASC FOR SHARE', values: [['plan-1', 'plan-2']] }],
  ]);
});

test('collaboration locks every membership row of the plans and lists the live actors\' qualifying contributions', async () => {
  const { tx, calls } = recorder();
  const permissions = new PermissionService({} as any, new PlanReadService());
  await permissions.lockPlanMembershipsForShareInTransaction(tx, []);
  await permissions.lockPlanMembershipsForShareInTransaction(tx, ['plan-2', 'plan-1']);
  const scope = new ContributorScopeService({} as any);
  const rules = [
    { entityType: ContributionEntityType.TASK, actions: [ContributionAction.CREATED, ContributionAction.COMPLETED] },
    { entityType: ContributionEntityType.WEDDING_COST, actions: [ContributionAction.CREATED, ContributionAction.COMPLETED, ContributionAction.PAYMENT_RECORDED] },
  ];
  assert.deepEqual(await scope.listQualifyingContributionsInTransaction(tx, [], ['user-1'], rules), []);
  assert.deepEqual(await scope.listQualifyingContributionsInTransaction(tx, ['plan-1'], [], rules), []);
  assert.deepEqual(await scope.listQualifyingContributionsInTransaction(tx, ['plan-1'], ['user-1'], rules), [
    { entityId: 'task-1', entityType: ContributionEntityType.TASK, weddingPlanId: 'plan-1', actorUserId: 'user-1' },
  ]);
  assert.deepEqual(calls, [
    ['$queryRaw', { sql: 'SELECT "id" FROM "SharedMember" WHERE "weddingPlanId" = ANY(?::text[]) ORDER BY "weddingPlanId" ASC, "id" ASC FOR SHARE', values: [['plan-1', 'plan-2']] }],
    ['contributionEvent.findMany', {
      where: {
        historyScope: { weddingPlanId: { in: ['plan-1'] } },
        contributorTenure: { actorUserId: { in: ['user-1'] } },
        entityId: { not: null },
        OR: [
          { entityType: ContributionEntityType.TASK, action: { in: [ContributionAction.CREATED, ContributionAction.COMPLETED] } },
          { entityType: ContributionEntityType.WEDDING_COST, action: { in: [ContributionAction.CREATED, ContributionAction.COMPLETED, ContributionAction.PAYMENT_RECORDED] } },
        ],
      },
      select: {
        entityId: true,
        entityType: true,
        historyScope: { select: { weddingPlanId: true } },
        contributorTenure: { select: { actorUserId: true } },
      },
    }],
  ]);
});

test('tasks serves the assigned and due tasks, the contributor visibility check and the task locks', async () => {
  const { tx, calls } = recorder();
  const tasks = new TasksPortService();
  assert.deepEqual(await tasks.listAssignedTasks(tx, 'user-1', []), []);
  assert.deepEqual(await tasks.listAssignedTasks(tx, 'user-1', ['plan-1']), [{ id: 'task-1', weddingPlanId: 'plan-1' }]);
  assert.deepEqual(await tasks.listDueTasks(tx, { weddingPlanIds: [], dueBefore: before }), []);
  assert.deepEqual(await tasks.listDueTasks(tx, { weddingPlanIds: ['plan-1'], dueBefore: before, taskIds: [] }), []);
  assert.equal((await tasks.listDueTasks(tx, { weddingPlanIds: ['plan-1'], dueBefore: before })).length, 1);
  assert.equal((await tasks.listDueTasks(tx, { weddingPlanIds: ['plan-1'], dueBefore: before, taskIds: ['task-1'] })).length, 1);
  assert.deepEqual(await tasks.lockTaskForShareInTransaction(tx, 'task-1', 'plan-1'), { id: 'task-1', weddingPlanId: 'plan-1' });
  assert.equal(await tasks.lockTaskForShareInTransaction(tx, 'task-1', 'plan-9'), null);
  await tasks.lockTaskRowsForShareInTransaction(tx, []);
  await tasks.lockTaskRowsForShareInTransaction(tx, ['task-2', 'task-1']);
  assert.equal(await tasks.isTaskVisibleToContributor(tx, 'plan-1', 'task-1', 'user-1', ['task-9']), true);

  const dueWhere = (ids?: string[]) => ({
    ...(ids ? { id: { in: ids } } : {}),
    weddingPlanId: { in: ['plan-1'] },
    OR: [{ dueDate: { not: null, lte: before } }],
    status: { notIn: [WeddingTaskStatus.DONE, WeddingTaskStatus.CANCELLED] },
  });
  assert.deepEqual(calls, [
    ['weddingTask.findMany', { where: { weddingPlanId: { in: ['plan-1'] }, assigneeUserId: 'user-1' }, select: { id: true, weddingPlanId: true } }],
    ['weddingTask.findMany', { where: dueWhere() }],
    ['weddingTask.findMany', { where: dueWhere(['task-1']) }],
    ['$queryRaw', { sql: 'SELECT "id" FROM "WeddingTask" WHERE "id" = ? AND "weddingPlanId" = ? FOR SHARE', values: ['task-1', 'plan-1'] }],
    ['weddingTask.findUnique', { where: { id: 'task-1' } }],
    ['$queryRaw', { sql: 'SELECT "id" FROM "WeddingTask" WHERE "id" = ? AND "weddingPlanId" = ? FOR SHARE', values: ['task-1', 'plan-9'] }],
    ['weddingTask.findUnique', { where: { id: 'task-1' } }],
    ['$queryRaw', { sql: 'SELECT "id" FROM "WeddingTask" WHERE "id" = ANY(?::text[]) ORDER BY "id" ASC FOR SHARE', values: [['task-1', 'task-2']] }],
    // V1 checklist 4.10: never a task private to another account.
    ['weddingTask.findFirst', {
      where: {
        id: 'task-1',
        weddingPlanId: 'plan-1',
        AND: [
          { OR: [{ privateToUserId: null }, { privateToUserId: 'user-1' }] },
          { OR: [{ assigneeUserId: 'user-1' }, { id: { in: ['task-9'] } }] },
        ],
      },
      select: { id: true },
    }],
  ]);
});

test('CODE-01: tasks names the plans with an open task whose own reminder time is in the window, every plan at once', async () => {
  const { tx, calls } = recorder();
  const tasks = new TasksPortService();
  const window = { from: new Date('2026-07-10T09:00:00.000Z'), to: new Date('2026-07-11T09:00:00.000Z') };
  assert.deepEqual(await tasks.listPlanIdsWithReminderTimeIn(tx, window), ['plan-1']);
  assert.deepEqual(calls, [
    ['weddingTask.findMany', {
      where: {
        reminderAt: { gte: window.from, lte: window.to },
        status: { notIn: [WeddingTaskStatus.DONE, WeddingTaskStatus.CANCELLED] },
      },
      select: { weddingPlanId: true },
      distinct: ['weddingPlanId'],
    }],
  ]);
});

test('finance serves the due schedules, the schedules of contributed costs, the visibility check and the row locks', async () => {
  const { tx, calls } = recorder();
  const finance = new FinancePortService(catalogWithoutMoneyLinks);
  assert.deepEqual(await finance.listDuePaymentSchedules(tx, { weddingPlanIds: [], dueBefore: before }), []);
  assert.deepEqual(await finance.listDuePaymentSchedules(tx, { weddingPlanIds: ['plan-1'], dueBefore: before, scheduleIds: [] }), []);
  assert.equal((await finance.listDuePaymentSchedules(tx, { weddingPlanIds: ['plan-1'], dueBefore: before })).length, 1);
  assert.equal((await finance.listDuePaymentSchedules(tx, { weddingPlanIds: ['plan-1'], dueBefore: before, scheduleIds: ['schedule-1'] })).length, 1);
  // D106: with a reminder day of its own, a date further out than the window.
  assert.equal((await finance.listDuePaymentSchedules(tx, { weddingPlanIds: ['plan-1'], dueBefore: before, remindBefore: before })).length, 1);
  assert.deepEqual(await finance.listPaymentScheduleIdsForCosts(tx, [{ weddingPlanId: 'plan-1', costIds: [] }]), []);
  assert.deepEqual(await finance.listPaymentScheduleIdsForCosts(tx, [{ weddingPlanId: 'plan-1', costIds: ['cost-1'] }]), [{ id: 'schedule-1', weddingPlanId: 'plan-1' }]);
  assert.equal(await finance.isPaymentScheduleOfCosts(tx, 'plan-1', 'schedule-1', []), false);
  assert.equal(await finance.isPaymentScheduleOfCosts(tx, 'plan-1', 'schedule-1', ['cost-1']), true);
  await finance.lockCostRowsForShareInTransaction(tx, []);
  await finance.lockCostRowsForShareInTransaction(tx, ['cost-2', 'cost-1']);
  await finance.lockPaymentScheduleRowsForShareInTransaction(tx, ['schedule-1']);

  const dueWhere = (ids?: string[]) => ({
    ...(ids ? { id: { in: ids } } : {}),
    dueDate: { lte: before },
    status: PaymentScheduleStatus.PENDING,
    weddingCost: { weddingPlanId: { in: ['plan-1'] }, status: { not: WeddingCostStatus.CANCELLED } },
  });
  // V1 checklist 4.10: a private cost reminds only its account. RA-BE-53:
  // the cost's total and paid come too, so a reminder names what is due.
  // D171: and the mahr's deferred part, whose dates are the advance's.
  const include = { weddingCost: { select: { weddingPlanId: true, title: true, partyName: true, providerId: true, privateToUserId: true, totalAmount: true, paidAmount: true, mahrDeferredAmount: true } } };
  // D174: a due date's open part is read against ALL its agreement's
  // pending dates, the ones outside the window too.
  const agreementDates = ['paymentSchedule.findMany', {
    where: { weddingCostId: { in: ['cost-1'] }, status: PaymentScheduleStatus.PENDING },
    select: { id: true, weddingCostId: true, amount: true, dueDate: true, status: true, createdAt: true },
  }];
  assert.deepEqual(calls, [
    ['paymentSchedule.findMany', { where: dueWhere(), include }],
    agreementDates,
    ['paymentSchedule.findMany', { where: dueWhere(['schedule-1']), include }],
    agreementDates,
    ['paymentSchedule.findMany', {
      where: {
        OR: [{ dueDate: { lte: before } }, { remindAt: { lte: before } }],
        status: PaymentScheduleStatus.PENDING,
        weddingCost: { weddingPlanId: { in: ['plan-1'] }, status: { not: WeddingCostStatus.CANCELLED } },
      },
      include,
    }],
    agreementDates,
    ['paymentSchedule.findMany', { where: { OR: [{ weddingCost: { weddingPlanId: 'plan-1', id: { in: ['cost-1'] } } }] }, select: { id: true, weddingCost: { select: { weddingPlanId: true } } } }],
    ['paymentSchedule.findFirst', { where: { id: 'schedule-1', weddingCost: { weddingPlanId: 'plan-1', id: { in: ['cost-1'] } } }, select: { id: true } }],
    ['$queryRaw', { sql: 'SELECT "id" FROM "WeddingCost" WHERE "id" = ANY(?::text[]) ORDER BY "id" ASC FOR SHARE', values: [['cost-1', 'cost-2']] }],
    ['$queryRaw', { sql: 'SELECT "id" FROM "PaymentSchedule" WHERE "id" = ANY(?::text[]) ORDER BY "id" ASC FOR SHARE', values: [['schedule-1']] }],
  ]);
});

test('marketplace locks the user\'s provider row for share and messaging names a conversation\'s provider', async () => {
  const { tx, calls } = recorder();
  assert.deepEqual(await new ProviderReadService().lockOwnedProviderForShareInTransaction(tx, 'user-1'), { id: 'provider-1', userId: 'user-1' });
  assert.equal(await findConversationProviderId(tx, 'conversation-1'), 'provider-1');
  assert.deepEqual(calls, [
    ['$queryRaw', { sql: 'SELECT "id" FROM "Provider" WHERE "userId" = ? FOR SHARE', values: ['user-1'] }],
    ['provider.findUnique', { where: { userId: 'user-1' } }],
    ['conversation.findUnique', { where: { id: 'conversation-1' }, select: { providerId: true } }],
  ]);
});
