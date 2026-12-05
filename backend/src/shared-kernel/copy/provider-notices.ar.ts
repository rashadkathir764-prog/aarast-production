/**
 * D129 (docs/project/LANGUAGE.md): the words of the team's notices to a
 * provider about his own listing, in the voice providers are spoken to in
 * (D55, D70).
 */

export const PROVIDER_NOTICE_COPY = {
  /** D157: the team moved his business to another category. */
  categoryChanged: (categoryName: string): { title: string; body: string } => ({
    title: 'غيّرنا فئة نشاطك',
    body: `صار نشاطك في فئة «${categoryName}»، ويظهر للعرسان فيها.`,
  }),
};
