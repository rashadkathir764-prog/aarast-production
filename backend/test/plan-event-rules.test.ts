import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  assertEventFacts,
  cleanEventPin,
  eventStartMinutes,
  guestMapLink,
  parseEventDay,
  pinDegrees,
  planDayText,
  PlanEventRuleViolation,
  suggestedEventTypes,
} from '../src/modules/planning/domain/plan-event-rules';
import { changesWhatGuestsWereTold } from '../src/modules/planning/infrastructure/plan-events.repository';
import { PlanReadService } from '../src/modules/planning/infrastructure/plan-read.service';

// D65: the wedding's events (b12, b13) and the rules every write keeps.

const facts = (extra: Partial<Parameters<typeof assertEventFacts>[0]> = {}) => ({
  type: 'SAMRA' as const,
  title: null,
  date: null,
  timeSlot: null,
  exactTime: null,
  ...extra,
});

function code(run: () => void): string | null {
  try {
    run();
    return null;
  } catch (error) {
    assert.ok(error instanceof PlanEventRuleViolation);
    return error.code;
  }
}

test('suggestions follow the plan party and skip what the plan has', () => {
  assert.deepEqual(suggestedEventTypes('GROOM', ['WEDDING']), [
    'SAMRA', 'MAQEEL', 'AQD', 'LUNCH', 'DINNER', 'CUSTOM',
  ]);
  // b12: السمرة and المقيل added, so the drawn «عقد القران», «الغداء» and
  // «مناسبة ثانية» remain, with «العشاء» of the day's programme (C8).
  assert.deepEqual(suggestedEventTypes('GROOM', ['WEDDING', 'SAMRA', 'MAQEEL']), [
    'AQD', 'LUNCH', 'DINNER', 'CUSTOM',
  ]);
  assert.deepEqual(suggestedEventTypes('BRIDE', ['HAFLA']), [
    'HENNA', 'NASHMA', 'AQD', 'LUNCH', 'DINNER', 'SUBHIYA', 'CUSTOM',
  ]);
  assert.deepEqual(suggestedEventTypes(null, []).slice(0, 5), [
    'SAMRA', 'MAQEEL', 'HENNA', 'HAFLA', 'NASHMA',
  ]);
  // Q-58 (D127): a bride's plan is offered her henna night before her
  // party, and «الصبحية» after the wedding; a groom's plan is offered neither.
  assert.deepEqual(suggestedEventTypes('BRIDE', ['WEDDING']), [
    'HENNA', 'HAFLA', 'NASHMA', 'AQD', 'LUNCH', 'DINNER', 'SUBHIYA', 'CUSTOM',
  ]);
  assert.deepEqual(suggestedEventTypes('BRIDE', ['HENNA', 'SUBHIYA']), [
    'HAFLA', 'NASHMA', 'AQD', 'LUNCH', 'DINNER', 'CUSTOM',
  ]);
  assert.ok(!suggestedEventTypes('GROOM', []).includes('HENNA'));
  assert.ok(!suggestedEventTypes('GROOM', []).includes('SUBHIYA'));
  assert.deepEqual(suggestedEventTypes('HELPER', []).slice(-2), ['SUBHIYA', 'CUSTOM']);
  // A custom event never removes «مناسبة ثانية».
  const withCustom = suggestedEventTypes('GROOM', ['CUSTOM']);
  assert.equal(withCustom[withCustom.length - 1], 'CUSTOM');
});

test('a custom event needs a name; the main event keeps no day of its own', () => {
  assert.equal(code(() => assertEventFacts(facts({ type: 'CUSTOM', title: '  ' }))), 'EVENT_CUSTOM_TITLE_REQUIRED');
  assert.equal(code(() => assertEventFacts(facts({ type: 'CUSTOM', title: 'الحناء' }))), null);
  assert.equal(
    code(() => assertEventFacts(facts({ type: 'WEDDING', date: new Date('2027-01-21T00:00:00Z') }))),
    'EVENT_WEDDING_DATE_IS_PLAN_DATE',
  );
  assert.equal(code(() => assertEventFacts(facts({ type: 'WEDDING' }))), null);
});

test('«ساعة محددة» carries its hour, and only it does', () => {
  assert.equal(code(() => assertEventFacts(facts({ timeSlot: 'EXACT' }))), 'EVENT_EXACT_TIME_REQUIRED');
  assert.equal(code(() => assertEventFacts(facts({ timeSlot: 'EXACT', exactTime: '25:00' }))), 'EVENT_EXACT_TIME_INVALID');
  assert.equal(code(() => assertEventFacts(facts({ timeSlot: 'EXACT', exactTime: '16:30' }))), null);
  assert.equal(code(() => assertEventFacts(facts({ timeSlot: 'AFTER_ASR', exactTime: '16:30' }))), 'EVENT_EXACT_TIME_REQUIRED');
});

test('days are calendar days; the plan day is read in Sanaa', () => {
  assert.equal(parseEventDay('2027-01-19').toISOString(), '2027-01-19T00:00:00.000Z');
  assert.equal(code(() => parseEventDay('2027-02-30')), 'EVENT_DATE_INVALID');
  assert.equal(code(() => parseEventDay('19/01/2027')), 'EVENT_DATE_INVALID');
  // Stored as the start of the day in Sanaa (21:00 UTC the day before) or
  // as UTC midnight: both are the 21st.
  assert.equal(planDayText(new Date('2027-01-20T21:00:00.000Z')), '2027-01-21');
  assert.equal(planDayText(new Date('2027-01-21T00:00:00.000Z')), '2027-01-21');
});

test('a day orders by its times: الظهر, بعد العصر, بعد المغرب, بعد العشاء (C8)', () => {
  const order = ['AFTER_ISHA', 'DHUHR', 'AFTER_MAGHRIB', 'AFTER_ASR', 'DUHA', 'AFTER_DHUHR'] as const;
  const sorted = [...order].sort((a, b) => eventStartMinutes(a, null) - eventStartMinutes(b, null));
  assert.deepEqual(sorted, ['DUHA', 'DHUHR', 'AFTER_DHUHR', 'AFTER_ASR', 'AFTER_MAGHRIB', 'AFTER_ISHA']);
  assert.equal(eventStartMinutes('EXACT', '16:30'), 16 * 60 + 30);
  // An event without a time comes last in its day.
  assert.ok(eventStartMinutes(null, null) > eventStartMinutes('AFTER_ISHA', null));
});

// D181 (L2): an occasion's place picked on the map is kept as two decimal
// degrees, both or neither, inside the Earth's range; its guests receive the
// one map link the phone builds too (`MapPin.mapLink`).
test('a picked place: both coordinates or neither, inside the range', () => {
  assert.deepEqual(cleanEventPin(' 15.369445 ', '44.191006'), {
    latitude: '15.369445',
    longitude: '44.191006',
  });
  assert.deepEqual(cleanEventPin(null, null), { latitude: null, longitude: null });
  assert.deepEqual(cleanEventPin('', ' '), { latitude: null, longitude: null });
  const refused = (latitude: string | null, longitude: string | null) => {
    try {
      cleanEventPin(latitude, longitude);
      return null;
    } catch (error) {
      assert.ok(error instanceof PlanEventRuleViolation);
      return error.code;
    }
  };
  assert.equal(refused('15.3', null), 'EVENT_PIN_INVALID');
  assert.equal(refused(null, '44.2'), 'EVENT_PIN_INVALID');
  assert.equal(refused('90.5', '44.2'), 'EVENT_PIN_INVALID');
  assert.equal(refused('15.3', '-180.01'), 'EVENT_PIN_INVALID');
  assert.equal(refused('15,3', '44.2'), 'EVENT_PIN_INVALID');
  assert.equal(refused('1e1', '44.2'), 'EVENT_PIN_INVALID');
  assert.equal(refused('-90', '180'), null);
});

test('the guests receive the picked place\'s link, else the pasted one', () => {
  assert.equal(pinDegrees('15.3694450'), '15.369445');
  assert.equal(pinDegrees(44.2), '44.2');
  assert.equal(pinDegrees('-0.0000001'), '0');
  assert.equal(
    guestMapLink({ latitude: '15.3694450', longitude: '44.1910060', mapUrl: 'https://maps.app.goo.gl/x' }),
    'https://www.google.com/maps/search/?api=1&query=15.369445,44.191006',
  );
  assert.equal(
    guestMapLink({ latitude: null, longitude: null, mapUrl: 'https://maps.app.goo.gl/x' }),
    'https://maps.app.goo.gl/x',
  );
  assert.equal(guestMapLink({ latitude: null, longitude: null, mapUrl: null }), null);
});

test('moving the picked place is a change the guests are told of', () => {
  const told = {
    date: null,
    timeSlot: null,
    exactTime: null,
    placeLabel: 'قاعة الندى',
    address: null as string | null,
    mapUrl: null,
    latitude: '15.3542',
    longitude: '44.2067',
  };
  assert.equal(changesWhatGuestsWereTold(told, { ...told }), false);
  // The database's Decimal reads back with its zeros: no change.
  assert.equal(
    changesWhatGuestsWereTold({ ...told, latitude: '15.3542000' }, { ...told }),
    false,
  );
  assert.equal(changesWhatGuestsWereTold(told, { ...told, latitude: '15.36' }), true);
  assert.equal(
    changesWhatGuestsWereTold(told, { ...told, latitude: null, longitude: null }),
    true,
  );
});

// D200 (owner, 2026-12-09): the written address is what guests were told
// too; a new one asks those who said they were coming to confirm again.
test('D200: a new written address is a change; spaces alone are not', async () => {
  const told = {
    date: null,
    timeSlot: null,
    exactTime: null,
    placeLabel: 'قاعة الندى',
    address: 'شارع تعز' as string | null,
    mapUrl: null,
    latitude: null,
    longitude: null,
  };
  assert.equal(changesWhatGuestsWereTold(told, { ...told, address: 'شارع الستين' }), true);
  assert.equal(changesWhatGuestsWereTold(told, { ...told, address: null }), true);
  assert.equal(changesWhatGuestsWereTold(told, { ...told, address: ' شارع تعز ' }), false);
  assert.equal(
    changesWhatGuestsWereTold({ ...told, address: null }, { ...told, address: '  ' }),
    false,
  );

  // The card's address is the wedding row's (D116): the real write raises
  // its version for a new address, and not for the same one.
  const row = { id: 'wedding_plan-1', mapUrl: null, address: 'شارع تعز' as string | null };
  const updates: any[] = [];
  const tx: any = {
    $executeRaw: async () => 0,
    planEvent: {
      findFirst: async () => ({ ...row }),
      update: async (args: any) => {
        updates.push(args.data);
        if (args.data.address !== undefined) row.address = args.data.address;
        return row;
      },
    },
  };
  const plans = new PlanReadService();
  await plans.setWeddingEventPlace(tx, 'plan-1', { address: 'شارع تعز' });
  await plans.setWeddingEventPlace(tx, 'plan-1', { address: 'شارع الستين' });
  assert.equal(updates[0].version, undefined);
  assert.deepEqual(updates[1].version, { increment: 1 });
});
