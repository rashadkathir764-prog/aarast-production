import { describe, expect, it } from 'vitest';

import { countWords } from './countWords';

const REVIEWS = {
  one: 'تقييم واحد',
  two: 'تقييمان',
  few: 'تقييمات',
  many: 'تقييمًا',
  hundred: 'تقييم',
};

describe('countWords', () => {
  it.each([
    [1, 'تقييم واحد'],
    [2, 'تقييمان'],
    [3, '3 تقييمات'],
    [10, '10 تقييمات'],
    [11, '11 تقييمًا'],
    [99, '99 تقييمًا'],
    [100, '100 تقييم'],
    [102, '102 تقييم'],
    [103, '103 تقييمات'],
    [111, '111 تقييمًا'],
  ])('writes %i as «%s»', (count, expected) => {
    expect(countWords(count, REVIEWS)).toBe(expected);
  });

  it('writes the figure as the page shows it, and picks the form by the count', () => {
    expect(countWords(1203, REVIEWS, '1,203')).toBe('1,203 تقييمات');
    expect(countWords(1250, REVIEWS, '1,250')).toBe('1,250 تقييمًا');
    // One and two are words, never the figure.
    expect(countWords(2, REVIEWS, '2')).toBe('تقييمان');
  });
});
