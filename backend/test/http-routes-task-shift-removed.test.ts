import 'reflect-metadata';

import assert from 'node:assert/strict';
import test, { after, before } from 'node:test';
import { WeddingPlanTasksController } from '../src/tasks/tasks.controller';
import { TasksService } from '../src/tasks/tasks.service';
import { type TestApp, startHttpApp } from './support/http-app';

// D148 (DEC-13, SEC-06, CODE-07): the route that moved every open task of a
// plan by a number of days, on its own, is gone. It moved tasks private to
// another account, and no screen called it. A wedding that is postponed still
// moves its open tasks, in the plan's own save (`moveOpenTasks`, see
// wedding-date-move.test.ts).

const PLAN_ID = '3f8e2d6a-9b1c-4e57-8a42-5c0d7e91b2f3';
const calls: string[] = [];

let app: TestApp;

before(async () => {
  app = await startHttpApp(
    [WeddingPlanTasksController],
    [
      {
        provide: TasksService,
        useValue: new Proxy(
          {},
          {
            // Not a thenable: answering `then` would make Nest await this
            // provider forever.
            get: (_target, name) =>
              name === 'then' || typeof name === 'symbol'
                ? undefined
                : async () => {
                    calls.push(String(name));
                    return { shifted: 1 };
                  },
          },
        ),
      },
    ],
  );
});

after(async () => {
  await app.close();
});

test('POST tasks/shift-due-dates is not a route: a signed-in owner gets 404 and nothing is called', async () => {
  calls.length = 0;
  const token = app.tokenFor({ id: 'user-owner' });

  const response = await app.request(
    'POST',
    `/api/v1/wedding-plans/${PLAN_ID}/tasks/shift-due-dates`,
    { token, body: { days: 30 } },
  );

  assert.equal(response.status, 404);
  assert.deepEqual(calls, []);
});

test('the tasks service no longer has a stand-alone shift of every open task', () => {
  assert.equal(
    (TasksService.prototype as unknown as Record<string, unknown>).shiftOpenDueDates,
    undefined,
  );
});
