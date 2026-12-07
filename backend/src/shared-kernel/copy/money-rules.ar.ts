/**
 * D129 (docs/project/LANGUAGE.md): the words the mahr is recorded with (a06,
 * C1, D59) and the bride's deferred mahr that D174 added (docs/project/money/
 * MODEL.md R6). A refusal has no reader to address (D55), so it is a
 * statement in no gender. The groom's mahr party («أهل العروسة») stays in
 * the code: it is stored data, renamed with its migration (D138).
 */
export const MONEY_RULE_COPY = {
  /** The groom's mahr item and agreement, as c02 draws them. */
  groomMahrItemName: 'المهر',
  /** The bride's mahr sources, as c05 draws them. */
  brideMahrReceived: 'المهر من العريس',
  brideMahrRest: 'باقي المهر',
  /** R6: the bride's deferred mahr, money still to come to her. */
  mahrDeferredSourceName: 'مؤخّر المهر',
  mahrNotForPlan: 'يُسجَّل المهر في خطة العريس أو العروس.',
  mahrAlreadyRecorded: 'المهر مسجّل في هذه الخطة، وتعديله يكون من المال.',
  /** RA-MO-344: a delete made from an older read of the agreement. */
  costChangedBeforeDelete: 'تغيّر الاتفاق من جهاز آخر قبل الحذف، فلم يُحذف.',
  /** RA-MO-344: an edit or a delete made from an older read of a payment date. */
  scheduleChangedBeforeEdit: 'تغيّر موعد الدفعة من جهاز آخر. بعد تحديث الشاشة يمكن التعديل من جديد.',
  scheduleChangedBeforeDelete: 'تغيّر موعد الدفعة من جهاز آخر قبل الحذف، فلم يُحذف.',
  /** D112 (Q-27). */
  mahrKeptItemAgreements:
    'في الخطة بند «المهر» وعليه اتفاق من قبل، فحُسب هو المهر ولم يُسجَّل المبلغ المكتوب. وإن كان المبلغ مختلفًا فتعديله من المال.',
} as const;
