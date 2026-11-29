/**
 * LANGUAGE.md: «القسط» and «الأقساط» are banned in what the app says; the
 * word is «دفعة». Text the app did not write itself (the assistant's answer)
 * is held to it before it reaches the reader (MONEY-12). Other words of the
 * root («التقسيط», financing the app does not offer) keep their meaning.
 */
export function withoutBannedWords(text: string): string {
  // A word starts after a non-Arabic character; و، ف، ب may lead it.
  const start = '(^|[^\\u0600-\\u06FF])([وفب]?)';
  return text
    .replace(/ال[أا]قساط/gu, 'الدفعات') // والأقساط، بالأقساط
    .replace(/لل[أا]قساط/gu, 'للدفعات')
    .replace(new RegExp(`${start}[أا]قساط`, 'gu'), '$1$2دفعات')
    .replace(/القسط(?![؀-ۿ])/gu, 'الدفعة')
    .replace(/للقسط(?![؀-ۿ])/gu, 'للدفعة')
    .replace(new RegExp(`${start}قسط(?![\\u0600-\\u06FF])`, 'gu'), '$1$2دفعة');
}
