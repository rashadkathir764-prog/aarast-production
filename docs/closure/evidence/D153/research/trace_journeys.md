# Journeys (Explore agent, static read; taps from the money tab)
1 Pay a dated schedule: Summary row → save = 2; Payments tab = 3; «+» = 4. Form prefilled with due amount; date today, past only; method chips none selected. Partial = edit amount (+1), helper text OK. No undo except reversal. Item page «سجّل دفعة» opens EMPTY free amount = 5 taps (+picker).
  Overdue: summary red _LateDueCard shows only the FIRST late item.
2 Direct expense: only item page «مصروف دفعته» (small text link) = 5 taps if item exists (else create item first). Not in «+». Guards exist: open agreement in item; same amount same item same day. Toast action «افتح الاتفاق» not expense-aware.
3 New agreement: FAB → «إضافة اتفاق» → item → amount → «على دفعات» → save = 6. estimateCover default WHOLE; cover question only if item has estimate/allocation; WHOLE note «التقدير يسقط»; PART +1 tap. Payer under collapsed «تفاصيل أكثر».
4 Source: 5 taps; «+» has no source entry. Loan ~7 taps with repayment chips. Pledge arrived: 3 taps; no partial arrival.
5 Reverse: 6 taps, reason required, permanent. Cancel/delete: from ⋯ on agreement page; locked if payments. Edit below paid blocked inline.
6 Budget: 6 taps to set total via ⋯ menu; distribution writes allocatedAmount; item page/form writes estimatedAmount; item page hides estimate button when item has allocation and no estimate (shows «المخصص له»).
7 Mahr: «هل اتفقتم على المهر؟» total, «سلّمت منه», due date of remainder only; NO مقدّم/مؤخّر; no toast on save; needs connection.
8 Father pays vs father gives: payer under «تفاصيل أكثر»; source «دعم الأهل»; only protection is explanatory text in «مساهمات الأهل»; no guard on sources/payments.
9 Next/enough: home «الخطوة التالية» (if server names a due) 1 tap to pay; money tab next-3 after ~1 scroll.
10 Payers screen: rows not tappable (dead end); reversed payments disappear here but struck in «المدفوع».
States: money tab loading/error only first load; empty plan opens on البنود; read-only note; archived note.
Copy: no «أقساط»; compact amounts produced at runtime by compactMoneyFigure/moneyCoverFigure/mahrWords (D152 to remove).
