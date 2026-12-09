import { countedWords } from '../voice/count-words';

/**
 * D129 (docs/project/LANGUAGE.md): the guests' refusals a count is said in,
 * one catalog. The count passes `countedWords` (LANGUAGE §4.6): «5000 ضيف»,
 * «150 ضيفًا», «3 ضيوف».
 */
export const GUEST_COPY = {
  /** D99: the plan holds [max] guests and already has [count]. */
  planFull: (max: number, count: number): string =>
    `تتسع الخطة لـ${countedWords(max, {
      one: 'ضيف واحد',
      two: 'ضيفين',
      few: 'ضيوف',
      many: 'ضيفًا',
      other: 'ضيف',
    })} على الأكثر، وفيها الآن ${count}.`,
  /**
   * SEC-07: the card's place is the wedding's own place; it changes with
   * the right to edit the plan, not the guests' right alone.
   */
  cardPlaceNeedsPlanRight: 'مكان العرس يغيّره من يعدّل بيانات الخطة. بقية البطاقة محفوظة كما هي.',
  /** D200: the bride's guest brings at most her seats less her own. */
  companionsOverSeats: 'عدد المرافقين أكبر من المقاعد المخصّصة للضيفة.',
} as const;
