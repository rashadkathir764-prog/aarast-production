import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Prisma } from '@prisma/client';
import { composeMoneyPlan } from '../src/modules/finance/domain/money-plan-policy';
import { summarizeFunding } from '../src/modules/finance/infrastructure/money-picture';

// «معك» (D59, D104, MODEL R1): what was received, less what the owner's own
// money paid, less what he repaid on loans; never below zero (RA-BE-17: an
// owner who paid more than he recorded as received, with money from outside
// the app, read «معك −500,000»; D174: what was recorded beyond it is said,
// `unrecordedSpend`). D174 B2: the rule is the plan's one (money-plan-policy,
// which the phone's copy is held to); the sources' own totals stay
// `summarizeFunding`'s. What he lacks is the coverage's, in money-tab-rules.

const d = (value: number) => new Prisma.Decimal(value);
const today = new Date('2026-11-07T00:00:00.000Z');

function source(
  kind: 'SAVINGS' | 'LOAN',
  amount: number,
  repaid: Array<{ amount: number; status: 'PAID' | 'PLANNED' | 'CANCELLED' }> = [],
) {
  return {
    id: `${kind}-${amount}`,
    weddingPlanId: 'plan-1',
    kind,
    sourceName: kind === 'LOAN' ? 'خالي أحمد' : 'مدخراتي',
    sourcePhone: null,
    amount: d(amount),
    status: 'RECEIVED' as const,
    receivedAt: null,
    expectedAt: null,
    note: null,
    contributorName: null,
    createdAt: today,
    updatedAt: today,
    repayments: repaid.map((repayment, index) => ({
      id: `r-${index}`,
      fundingSourceId: `${kind}-${amount}`,
      amount: d(repayment.amount),
      dueDate: today,
      paidAt: repayment.status === 'PAID' ? today : null,
      status: repayment.status,
      note: null,
      createdAt: today,
      updatedAt: today,
    })),
  };
}

/** The plan's money with one agreement his own money paid `paid` on. */
function inHand(sources: ReturnType<typeof source>[], paid: number) {
  const plan = composeMoneyPlan({
    today,
    zero: d(0),
    budget: null,
    mahrPays: true,
    items: [{ id: 'hall', kind: 'WEDDING', allocatedAmount: null, estimatedAmount: null, notNeeded: false }],
    costs: [
      {
        id: 'hall',
        budgetCategoryId: 'hall',
        title: 'القاعة',
        totalAmount: d(paid),
        paid: d(paid),
        payer: 'GROOM',
        payerName: null,
        ownerMoney: true,
      },
    ],
    schedules: [],
    sources,
  });
  return { plan, totals: summarizeFunding(sources as never, { today }) };
}

test('RA-BE-17: an owner who paid more than he recorded has nothing in hand', () => {
  const { plan } = inHand([source('SAVINGS', 1_000_000)], 1_500_000);
  assert.equal(plan.funds?.cash.toString(), '0');
  assert.equal(plan.costs.paidByOwner.toString(), '1500000');
  // D174 (MODEL R1): what he recorded beyond what reached him is said.
  assert.equal(plan.funds?.unrecordedSpend.toString(), '500000');
});

test('D104: what he repaid on a loan leaves his hands', () => {
  const { plan, totals } = inHand(
    [
      source('SAVINGS', 1_000_000),
      source('LOAN', 1_000_000, [
        { amount: 300_000, status: 'PAID' },
        { amount: 300_000, status: 'PLANNED' },
        { amount: 100_000, status: 'CANCELLED' },
      ]),
    ],
    500_000,
  );
  // 2,000,000 received − 500,000 paid − 300,000 repaid; what is planned or
  // cancelled has not left.
  assert.equal(plan.funds?.cash.toString(), '1200000');
  assert.equal(totals.loanRepaid, '300000');
  assert.equal(totals.loanOutstanding, '700000');
});

test('D104: repayments never take «معك» below zero', () => {
  const { plan } = inHand([source('LOAN', 500_000, [{ amount: 400_000, status: 'PAID' }])], 300_000);
  assert.equal(plan.funds?.cash.toString(), '0');
  assert.equal(plan.funds?.unrecordedSpend.toString(), '200000');
});
