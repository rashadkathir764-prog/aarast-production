// A text's length as the reader sees it, the way the server counts it
// (backend/src/shared-kernel/text/text-length.ts, RA-BE-16): «مُحَمَّد» is 4
// characters, not 8 code points. `Intl.Segmenter` is in every browser the
// panel supports; its type is in a newer library than the build's, so the
// one call is typed here.
type GraphemeSegmenter = { segment(input: string): Iterable<unknown> };
type SegmenterConstructor = new (
  locale: undefined,
  options: { granularity: 'grapheme' },
) => GraphemeSegmenter;

const Segmenter = (Intl as unknown as { Segmenter?: SegmenterConstructor }).Segmenter;
const graphemes = Segmenter ? new Segmenter(undefined, { granularity: 'grapheme' }) : null;

export function characterCount(value: string): number {
  if (!graphemes) return Array.from(value).length;
  let count = 0;
  for (const _segment of graphemes.segment(value)) count++;
  return count;
}
