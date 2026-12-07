import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';
import type { NextFunction, Request, Response } from 'express';
import {
  APP_UPDATE_REQUIRED,
  MONEY_HORIZONS_CLIENT_CONTRACT,
  clientContractGate,
  minClientContract,
} from '../src/platform/http/client-contract';

// RA-BE-01: an app older than MIN_CLIENT_CONTRACT is told to update (426)
// before any route runs, so its offline queue pauses instead of dropping a
// write a newer server refuses.

function run(minimum: number, header: string | undefined) {
  let passed = false;
  let status: number | undefined;
  let body: unknown;
  const request = {
    header: (name: string) => (name === 'x-aarast-contract' ? header : undefined),
  } as unknown as Request;
  const response = {
    status(code: number) {
      status = code;
      return this;
    },
    json(value: unknown) {
      body = value;
      return this;
    },
  } as unknown as Response;
  clientContractGate(minimum)(request, response, (() => {
    passed = true;
  }) as NextFunction);
  return { passed, status, body };
}

test('with no minimum every app is served', () => {
  assert.equal(run(0, '1').passed, true);
  assert.equal(run(0, undefined).passed, true);
});

test('an app at or above the minimum is served', () => {
  assert.equal(run(2, '2').passed, true);
  assert.equal(run(2, '3').passed, true);
});

test('an older app is told to update, with a code the app reads', () => {
  for (const header of ['1', '0', 'abc', '1.5', '']) {
    const answer = run(2, header);
    assert.equal(answer.passed, false, header);
    assert.equal(answer.status, 426, header);
    assert.equal((answer.body as { code: string }).code, APP_UPDATE_REQUIRED);
  }
});

test('a request without the header passes: the admin panel, the web, old pilots', () => {
  assert.equal(run(5, undefined).passed, true);
});

test('MIN_CLIENT_CONTRACT is read once and checked', () => {
  assert.equal(minClientContract({}), 0);
  assert.equal(minClientContract({ MIN_CLIENT_CONTRACT: ' 3 ' }), 3);
  assert.throws(() => minClientContract({ MIN_CLIENT_CONTRACT: '-1' }));
  assert.throws(() => minClientContract({ MIN_CLIENT_CONTRACT: 'two' }));
});

// D174-3 (BUILD_PLAN B3 «contract floor rises»): `funding.shortfall` changed
// meaning (the money in hand's, by the wedding). The app built for it says
// contract 2; once the owner raises the live floor to it, an app built
// before it is told to update instead of reading the new numbers with the
// old words.
test('contract floor rises: the money with two horizons is contract 2', () => {
  assert.equal(MONEY_HORIZONS_CLIENT_CONTRACT, 2);
  const floor = minClientContract({ MIN_CLIENT_CONTRACT: String(MONEY_HORIZONS_CLIENT_CONTRACT) });
  const older = run(floor, '1');
  assert.equal(older.passed, false);
  assert.equal(older.status, 426);
  assert.equal((older.body as { code: string }).code, APP_UPDATE_REQUIRED);
  assert.equal(run(floor, '2').passed, true);
  // The app sends the contract it was built for: at least this one.
  const app = readFileSync(
    path.resolve(__dirname, '../../mobile/lib/core/network/api_contract.dart'),
    'utf8',
  );
  const built = Number(/const int apiContractVersion = (\d+);/u.exec(app)?.[1]);
  assert.ok(built >= MONEY_HORIZONS_CLIENT_CONTRACT, `the app says contract ${built}`);
});
