// The one place a number meets a counted Arabic noun (LANGUAGE.md §4.6).
// Write the five forms once per noun; the rule below picks the right one.

export type CountForms = {
  /** 1: the noun alone («تقييم واحد»). */
  one: string;
  /** 2: the dual («تقييمان», or «تقييمين» where the sentence needs it). */
  two: string;
  /** 3 to 10: the plural («3 تقييمات»). */
  few: string;
  /** 11 to 99: the accusative singular («11 تقييمًا»; a feminine keeps «صورة»). */
  many: string;
  /** 0 and 100 and up when the last two digits are 00 to 02 («100 تقييم»). */
  hundred: string;
};

/**
 * «تقييم واحد», «تقييمان», «3 تقييمات», «11 تقييمًا», «100 تقييم», «103 تقييمات».
 * [shown] is the figure as the page writes it («1,203»), when not bare.
 */
export function countWords(count: number, forms: CountForms, shown: string = String(count)): string {
  if (count === 1) return forms.one;
  if (count === 2) return forms.two;
  // Past 99 the word follows the last two digits.
  const rest = count % 100;
  if (rest <= 2) return `${shown} ${forms.hundred}`;
  if (rest <= 10) return `${shown} ${forms.few}`;
  return `${shown} ${forms.many}`;
}
