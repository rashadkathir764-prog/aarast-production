const RIYADH_OFFSET_MS = 3 * 60 * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;

export function startOfRiyadhDay(now = new Date()): Date {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Riyadh',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(now);
  const value = (type: Intl.DateTimeFormatPartTypes) =>
    Number(parts.find((part) => part.type === type)?.value ?? '0');
  return new Date(
    Date.UTC(value('year'), value('month') - 1, value('day')) -
      RIYADH_OFFSET_MS,
  );
}

export function endOfRiyadhDay(start: Date): Date {
  return new Date(start.getTime() + DAY_MS - 1);
}

/** The business day [start] opens (`startOfRiyadhDay`), as `YYYY-MM-DD`. */
export function riyadhCalendarDay(start: Date): string {
  return new Date(start.getTime() + RIYADH_OFFSET_MS).toISOString().slice(0, 10);
}

/**
 * The last instant a payment date is «due soon» for the business day that
 * opens at [today] (`startOfRiyadhDay`): the end of the seventh day after
 * it, the seventh day whole. One window for the home and the money tab: the
 * money tab's ended at the seventh day's first instant, so a date exactly a
 * week away was due soon on one screen and not on the other (CODE-04).
 */
export function paymentDueSoonEnd(today: Date): Date {
  return new Date(endOfRiyadhDay(today).getTime() + 7 * DAY_MS);
}
