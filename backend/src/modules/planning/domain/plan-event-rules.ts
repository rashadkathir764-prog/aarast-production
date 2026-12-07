/**
 * D65: the wedding's events (b12, b13) and the rules every write keeps.
 * Pure: no Nest, no Prisma at run time. The phone owns the labels
 * («السمرة», «المقيل», …); the server keeps the kind and the facts.
 */

export const PLAN_EVENT_TYPES = [
  'WEDDING',
  'SAMRA',
  'MAQEEL',
  'HAFLA',
  'NASHMA',
  'AQD',
  'LUNCH',
  'DINNER',
  'HENNA',
  'SUBHIYA',
  'CUSTOM',
] as const;
export type PlanEventKind = (typeof PLAN_EVENT_TYPES)[number];

export const PLAN_EVENT_TIME_SLOTS = [
  'DUHA',
  'DHUHR',
  'AFTER_DHUHR',
  'AFTER_ASR',
  'AFTER_MAGHRIB',
  'AFTER_ISHA',
  'EXACT',
] as const;
export type PlanEventSlot = (typeof PLAN_EVENT_TIME_SLOTS)[number];

export const PLAN_EVENT_TITLE_MAX = 60;
export const PLAN_EVENT_PLACE_MAX = 120;
export const PLAN_EVENT_PERSON_MAX = 60;
export const PLAN_EVENT_NOTE_MAX = 120;
/** D116: each occasion's own address and map link (the card's limits). */
export const PLAN_EVENT_ADDRESS_MAX = 160;
export const PLAN_EVENT_MAP_URL_MAX = 500;

/** D116: a map link a guest may open: a whole HTTPS link. */
export function isAcceptableEventMapUrl(value: string): boolean {
  if (value.length > PLAN_EVENT_MAP_URL_MAX) return false;
  try {
    return new URL(value).protocol === 'https:';
  } catch {
    return false;
  }
}

/**
 * D181: a place picked on the map, in decimal degrees, as the phone sends it
 * (`MapPin.latitudeText`): both or neither, inside the Earth's range.
 */
export function cleanEventPin(
  latitude: string | null | undefined,
  longitude: string | null | undefined,
): { latitude: string | null; longitude: string | null } {
  const lat = cleanEventText(latitude);
  const lng = cleanEventText(longitude);
  if (lat === null && lng === null) return { latitude: null, longitude: null };
  const degrees = (value: string | null, limit: number) =>
    value !== null && /^-?\d{1,3}(\.\d{1,12})?$/.test(value) && Math.abs(Number(value)) <= limit;
  if (!degrees(lat, 90) || !degrees(lng, 180)) {
    throw new PlanEventRuleViolation(
      'EVENT_PIN_INVALID',
      'latitude and longitude go together, within ±90 and ±180',
    );
  }
  return { latitude: lat, longitude: lng };
}

/**
 * Six decimals (about 11 cm), trailing zeros dropped: what a link carries.
 * The phone's `MapPin.degrees` writes the same (guest_invitation_fixtures).
 */
export function pinDegrees(value: string | number): string {
  let text = Number(value).toFixed(6);
  if (text.includes('.')) text = text.replace(/0+$/, '').replace(/\.$/, '');
  return text === '-0' ? '0' : text;
}

/** D181: the link to a picked place every phone opens, with no key. */
export function pinMapLink(latitude: string | number, longitude: string | number): string {
  return `https://www.google.com/maps/search/?api=1&query=${pinDegrees(latitude)},${pinDegrees(longitude)}`;
}

/**
 * D181: the map link an occasion's guests receive: its place picked on the
 * map when there is one, else the link pasted for it (D116 keeps both).
 */
export function guestMapLink(event: {
  latitude: { toString(): string } | string | null;
  longitude: { toString(): string } | string | null;
  mapUrl: string | null;
}): string | null {
  if (event.latitude != null && event.longitude != null) {
    return pinMapLink(event.latitude.toString(), event.longitude.toString());
  }
  return event.mapUrl ?? null;
}

/** A plan holds at most this many events (a wedding has a handful). */
export const PLAN_EVENTS_MAX = 30;

export type PlanEventRuleCode =
  | 'EVENT_TYPE_EXISTS'
  | 'EVENT_CUSTOM_TITLE_REQUIRED'
  | 'EVENT_WEDDING_DATE_IS_PLAN_DATE'
  | 'EVENT_IS_MAIN'
  | 'EVENT_EXACT_TIME_REQUIRED'
  | 'EVENT_EXACT_TIME_INVALID'
  | 'EVENT_DATE_INVALID'
  | 'EVENT_LIMIT_REACHED'
  | 'EVENT_MAP_URL_INVALID'
  | 'EVENT_PIN_INVALID';

export class PlanEventRuleViolation extends Error {
  constructor(
    readonly code: PlanEventRuleCode,
    message: string,
  ) {
    super(message);
  }
}

/** The plan's party, which decides the customary nights (JOURNEY_PROFILE). */
export type PlanEventParty = 'GROOM' | 'BRIDE' | 'HELPER' | null;

/**
 * b12's «اقتراحات»: the customary kinds the plan has not added yet, in the
 * order they come in the week, then «مناسبة ثانية». The groom's nights are
 * السمرة and المقيل; the bride's الحفلة and النسمة (JOURNEY_PROFILE); a
 * helper's plan offers both sets. «العشاء» joins the drawn «عقد القران» and
 * «الغداء» because the day's programme ends with it (C8). Q-58 (D127): the
 * bride's week opens with her henna night («الحناء», النقش, before الحفلة)
 * and her wedding is followed by «الصبحية», so her plan (and a helper's)
 * is offered both; a groom's plan is not.
 */
export function suggestedEventTypes(
  party: PlanEventParty,
  existing: readonly PlanEventKind[],
): PlanEventKind[] {
  const groomNights: PlanEventKind[] = ['SAMRA', 'MAQEEL'];
  const brideNights: PlanEventKind[] = ['HENNA', 'HAFLA', 'NASHMA'];
  const nights =
    party === 'GROOM'
      ? groomNights
      : party === 'BRIDE'
        ? brideNights
        : [...groomNights, ...brideNights];
  const after: PlanEventKind[] = party === 'GROOM' ? [] : ['SUBHIYA'];
  const taken = new Set(existing);
  return [
    ...[...nights, 'AQD', 'LUNCH', 'DINNER', ...after].filter(
      (type) => !taken.has(type as PlanEventKind),
    ),
    'CUSTOM',
  ] as PlanEventKind[];
}

const SLOT_ORDER: Record<PlanEventSlot, number> = {
  DUHA: 9 * 60,
  DHUHR: 12 * 60,
  AFTER_DHUHR: 13 * 60,
  AFTER_ASR: 15 * 60 + 30,
  AFTER_MAGHRIB: 18 * 60,
  AFTER_ISHA: 19 * 60 + 30,
  EXACT: 0,
};

/** Minutes into the day an event starts by, for ordering one day's events. */
export function eventStartMinutes(
  slot: PlanEventSlot | null,
  exactTime: string | null,
): number {
  if (slot === 'EXACT' && exactTime) {
    const [hours, minutes] = exactTime.split(':').map(Number);
    return hours * 60 + minutes;
  }
  return slot ? SLOT_ORDER[slot] : 24 * 60;
}

/** «2027-01-21» from a `YYYY-MM-DD` text; anything else breaks the rule. */
export function parseEventDay(value: string): Date {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw new PlanEventRuleViolation('EVENT_DATE_INVALID', 'The day must be YYYY-MM-DD');
  }
  const day = new Date(`${value}T00:00:00.000Z`);
  if (Number.isNaN(day.getTime()) || day.toISOString().slice(0, 10) !== value) {
    throw new PlanEventRuleViolation('EVENT_DATE_INVALID', 'The day does not exist');
  }
  return day;
}

/** The calendar day of a stored `@db.Date` (UTC midnight). */
export function eventDayText(day: Date): string {
  return day.toISOString().slice(0, 10);
}

/**
 * The plan's wedding day as Sana'a reads it (UTC+3). The plan keeps it as
 * the start of that day in Sana'a or as UTC midnight; both land on it.
 */
export function planDayText(weddingDate: Date): string {
  return new Date(weddingDate.getTime() + 3 * 60 * 60 * 1000)
    .toISOString()
    .slice(0, 10);
}

export interface PlanEventFacts {
  type: PlanEventKind;
  title: string | null;
  date: Date | null;
  timeSlot: PlanEventSlot | null;
  exactTime: string | null;
}

/**
 * What every stored event keeps: a CUSTOM one has a name, the main event
 * keeps no day of its own (it is the plan's wedding date, changed through
 * «أجّل العرس»), and «ساعة محددة» carries its hour and only then.
 */
export function assertEventFacts(facts: PlanEventFacts): void {
  if (facts.type === 'CUSTOM' && !(facts.title ?? '').trim()) {
    throw new PlanEventRuleViolation(
      'EVENT_CUSTOM_TITLE_REQUIRED',
      'A custom event needs its name',
    );
  }
  if (facts.type === 'WEDDING' && facts.date !== null) {
    throw new PlanEventRuleViolation(
      'EVENT_WEDDING_DATE_IS_PLAN_DATE',
      "The main event's day is the plan's wedding date",
    );
  }
  if (facts.timeSlot === 'EXACT') {
    if (!facts.exactTime) {
      throw new PlanEventRuleViolation(
        'EVENT_EXACT_TIME_REQUIRED',
        'An exact time needs its hour',
      );
    }
    if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(facts.exactTime)) {
      throw new PlanEventRuleViolation(
        'EVENT_EXACT_TIME_INVALID',
        'The hour must be HH:mm',
      );
    }
  } else if (facts.exactTime !== null) {
    throw new PlanEventRuleViolation(
      'EVENT_EXACT_TIME_REQUIRED',
      'An hour is kept only with «ساعة محددة»',
    );
  }
}

/** Trims a free text; an empty one is no value. */
export function cleanEventText(value: string | null | undefined): string | null {
  const text = value?.trim() ?? '';
  return text.length === 0 ? null : text;
}
