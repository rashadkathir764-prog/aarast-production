import { describe, expect, it } from 'vitest';
import { characterCount } from './characterCount';

describe('characterCount', () => {
  it('counts a character as the reader sees it, as the server does', () => {
    expect(characterCount('')).toBe(0);
    expect(characterCount('قسم خطأ')).toBe(7);
    // 13 code points, 8 characters on the screen.
    expect(characterCount('مُحَمَّدٌ قال')).toBe(8);
  });
});
