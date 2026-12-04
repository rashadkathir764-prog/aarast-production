# المتطلبات: القرارات من D100 إلى D141، وأسئلة القرارين D112 وD127

المصدر صفوف القرارات من D100 فما بعد في `docs/project/DECISIONS.md` (رقم السطر في كل بند)، وأسئلة D112 وD127 بنصها في `docs/archive/DESIGN_STATUS.md` (الأسطر 128 إلى 214).
بنوده من المهمة 12ب، ومعرفاتها من REQ-2001، والحالة الأساس `05b3ca83c` (كود المنتج في الفرع مطابق له)؛ الأوامر في `evidence/REQ-2xxx/command.txt` ونتائجها في `evidence/REQ-2xxx/result.txt`.

## كيف يُقرأ

- **الحكم:** «يعمل ومثبت» حين يفعل الكود القاعدة ونجح اليوم اختبار يغطيها أو فحص على قاعدة حقيقية. «جزئي» حين تحقق جزء منها، أو حين يقول بند السجل إنها «أُصلحت ولم يكتمل التحقق» أو «أُصلحت جزئيًا». «لا يعمل» حين لا يفعلها الكود. «بمنطق خاطئ» حين يفعل غيرها. «لم يُتحقق منه» حين لم يُشغَّل ما يثبتها (فحوص الجوال ممنوعة في هذه المهمة، فما لا تثبته القراءة يبقى هنا)، أو حين ليست سلوكًا في الكود.
- **اختبارات الجوال:** لم يُشغَّل هنا `flutter`. ما يُذكر ناجحًا منها هو تشغيل المهمة 12أ على الأساس نفسه في اليوم نفسه (`evidence/REQ-1xxx/`، 50 ملفًا، «+573: All tests passed!»)، أو تشغيل وكيل السجل المذكور.
- **سطر `البناء`** يقارن نص القرار بالكود في المواضع الحاسمة، و**سطر `المنطق`** يفحص الحدود والصلاحيات والمال واللغة والعمل بلا اتصال والسباق والحالة الفارغة.
- **سطرا `يعدّل` و`عدّله`:** الأول للقرار السابق الذي غيّره هذا القرار، والثاني للقرار اللاحق الذي غيّر هذا المتطلب.
- **التعارض مع طلبات صاحب المشروع** في سطر `يتعارض مع`، ولا يُحسم هنا أيهما يغلب.

## القرارات من D100 إلى D111

### REQ-2001: D100، معيار «جاهز للنشر» هو التجربة المغلقة على Google Play
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:121 (D100)
- التاريخ: 2026-11-08
- المتطلب: «جاهز» يعني صفر موانع وصفر عيب من الدرجة 1 في الرحلات الأساسية، وكل البوابات خضراء بـ`--full --strict`، ونسخة إصدار متحقق منها؛ والدرجتان 2 و3 تُصلحان بعد المختبرين، ولا تدقيق شامل جديد قبل الإطلاق.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D111 (ألغى «لا تدقيق شامل قبل الإطلاق»)، وقرار طريقة العمل 2026-11-21 (يُصلح كل عيب مثبت في جولة الجاهزية بدل تأجيل الدرجتين 2 و3)
- الملفات: `scripts/gates.mjs`؛ `docs/project/STATUS.md` (قسم «ما ثبت وما لم يثبت»)
- الاختبار: لا اختبار؛ معيار لا سلوك
- الدليل: قراءة 2026-11-30: `STATUS.md` يذكر `--full --strict` ناجحًا (35 من 35) في 2026-11-29، ولا نسخة إصدار موقعة متحقق منها، ولا شيء على جوال حقيقي. لم أُشغّل البوابة الكاملة هنا.
- البناء: المعيار مكتوب، وشرطه الثالث (نسخة إصدار متحقق منها) لم يتحقق بعد.
- المنطق: الشرط «صفر درجة 1 معروفة» يعتمد على سجل مفتوح؛ والسجل اليوم فيه بنود «مفتوحة ومؤكدة» عالية الخطورة، فالمعيار لم يُبلغ.
- الحكم: لم يُتحقق منه
- المرحلة: P-RELEASE
- القرار: D100
- يتعارض مع: REQ-0109 (لا يُعلن «جاهز» إلا بعد مراجعة كل النطاق وإصلاح العيوب المثبتة والتحقق على أندرويد والنشر والاستعادة)، تعارضًا ضعيفًا: نص D100 القديم يؤجل الدرجتين 2 و3 ويمنع تدقيقًا شاملًا، لكن هذين الشرطين عدّلهما D111 وقرار 2026-11-21 (وهذا البند حالته «عدّله قرار لاحق»)، وREQ-0109 نفسه مبني على قرار 2026-11-21؛ فالتعارض اليوم مع النص القديم لا مع الساري. لم يُحسم، والحسم لرشاد.

### REQ-2002: D101، بطاقة رصيد لملخص المال (ملغى بـD102)
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:120 (D101)
- التاريخ: 2026-11-08
- المتطلب: لا يُعمل بـD101؛ ملخص المال يتبع D102.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D102 (2026-11-09)
- الملفات: `mobile/lib/features/finance/screens/money_overview_screen.dart:144-150` (أربعة تبويبات، لا بطاقة رصيد واحدة)
- الاختبار: لا اختبار يخص D101
- الدليل: قراءة 2026-11-30: التبويب على صورة D102. بندا السجل المرتبطان: RA-MO-40 (ملخص المال يقول 14 رقمًا، «أُصلحت ولم يكتمل التحقق») وRA-MO-39 («مفتوحة ومؤكدة»، كسر التاريخ بين سطرين).
- البناء: الملغى غير مبني، كما يجب.
- المنطق: لا شيء يُفحص في قرار ملغى.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D101
- مرتبط بالسجل: RA-MO-39، RA-MO-40

### REQ-2003: D102، تبويب المال بأربعة تبويبات، وثلاثة أرقام لا تُجمع
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:119 (D102)
- التاريخ: 2026-11-09
- المتطلب: الملخص والبنود والدفعات و«من وين»، كل واحد يجيب سؤالًا؛ والتزامات العرس كلها، ونصيب العريس، وديون السلف ثلاثة أرقام لا تُجمع.
- حالة المتطلب: قائم
- يعدّل: D101 (يلغيه)، وD67 (يستثني تبويب المال من التجميد)
- الملفات: `mobile/lib/features/finance/screens/money_overview_screen.dart:144-150`؛ `backend/src/modules/finance/domain/money-plan-policy.ts:234-236` (`owner` و`ownerMahr` و`others`)؛ `backend/src/modules/finance/domain/money-timeline-policy.ts:302-335` (`weddingDuesByMonth` بلا السلف)
- الاختبار: `backend/test/money-tab-rules.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح 128 من 128، وفيه «D102, D103: a payment due today is not overdue and not late»؛ وS1 (قاعدة حقيقية) نجح 133 من 133، وفيه «D102: what is left is said on whom» و«the wedding dues by month leave the loan out» و«the loan's repayments are in the list, apart from the wedding dues».
- البناء: كما قيل. التبويب الرابع يظهر فقط حين يحمل الملخص `funding`، أي لصاحب الخطة، وهذا يوافق السطر «قانوني» (مصادر الفلوس لصاحب الخطة فقط).
- المنطق: الأرقام الثلاثة منفصلة في الخادم (`outstanding.owner` و`others` و`loanOutstanding`). الصلاحية: الغريب لا يقرأ شيئًا (S1: «the money tab is the plan's: a stranger reads nothing»).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D102
- مرتبط بالسجل: RA-MO-136، RA-MO-142

### REQ-2004: D103، «فلوسك تكفي» تُحسب بالمواعيد في كل مكان
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:88 (D103)
- التاريخ: 2026-11-09
- المتطلب: يبدأ الحساب من «معك»، وينقص ما على صاحب الخطة بتاريخه (نصيبه، والمهر معه، وسداد السلف)، ويزيد الموعود فقط إن كان له يوم لم يفت؛ ما لا موعد له في الآخر؛ نصيب الأهل والتقديرات لا تُحسب؛ والنتيجة تقول التاريخ، وخطوات الحساب تُعرض.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D113 (في الرئيسية شارة قصيرة بدل الجملة الكاملة)
- الملفات: `backend/src/modules/finance/domain/money-timeline-policy.ts:414-476` (`coverageOf`)، `:494-522` (`run`)، `:531-536` (`coverageVerdict`)؛ `backend/src/modules/finance/infrastructure/money-picture.ts:121` (اليوم من منتصف ليل صنعاء)
- الاختبار: `backend/test/money-tab-rules.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح، وفيه عشرة اختبارات D103 (الموعود بلا يوم أو فات يومه لا يُحسب، الخارج قبل الداخل في اليوم نفسه، نصيب الأهل ليس عليه، المتأخر يُحسب اليوم، السلفة الموعودة تأتي بسدادها). S1 نجح: «D103: the coverage walks his money on its days, the promise on its day» و«the photographer the father pays is not on him». زرع خطأ (يُحسب الموعود الذي فات يومه) أفشل «D103: a pledge with no day, or one whose day passed, is not counted»، وبعد الإرجاع نجح 32 من 32 (`evidence/REQ-2004/`).
- البناء: كما قيل سطرًا بسطر: `:423` يأخذ سطور صاحب المال وحدها، `:435-437` يسقط الموعود بلا يوم أو فات يومه، `:484` يجعل المتأخر يُحسب اليوم، `:500-506` يضع ما بلا موعد في الآخر والخارج قبل الداخل. التقديرات لا تدخل `listObligations` أصلًا.
- المنطق: سليم في الحدود: موعود يومه اليوم يُحسب (المقارنة مع بداية اليوم)، ودفعة يومها اليوم ليست متأخرة (TEST-07). ما يبقى: الحكم على الشاشة بـ`COVERED_IF_PLEDGES` غير مثبت باختبار جوال (TEST-01، «أُصلحت جزئيًا»).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D103
- مرتبط بالسجل: TEST-01، TEST-07، MOB-19

### REQ-2005: D103 (توضيحا المرحلة D والمراجعة)، «ينقصك» أعمق نقص، ويُقال مع حكم النقص وحده
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:88 (D103، توضيح المرحلة D وتوضيح المراجعة)
- التاريخ: 2026-11-09
- المتطلب: «ينقصك» هو أعمق ما تنزل إليه الفلوس، ويُقال من أول يوم تنقص فيه؛ والنقص يُقال مع حكم «ينقصك» وحده؛ وسلفة موعودة سدادها قبل وصولها لا تجعل «يكفي» ومعه تنبيه نقص.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/money-timeline-policy.ts:366-377` (`firstShort` و`deepest`)، `:545-549` (`coverageShortfall`)
- الاختبار: `backend/test/money-tab-rules.test.ts`
- الدليل: 2026-11-30: B1 نجح، وفيه «D103: the deepest dip is what is needed, not the first one» و«D103: enough in total but late: the shortfall is on the day it falls» و«RA-BE-115: a shortfall is said only with the verdict that the money falls short».
- البناء: كما قيل: `coverageShortfall` يرد `withPledges.deepest` فقط حين الحكم `SHORT`.
- المنطق: سليم؛ الرقم لا يصغّر النقص لأنه الأعمق لا الأول.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D103

### REQ-2006: D104، «معك» = ما وصل − ما دفعه من فلوسه − ما سدّده من السلف، ولا ينزل تحت الصفر
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:87 (D104)
- التاريخ: 2026-11-09
- المتطلب: «معك» = اللي وصل − اللي دفعه صاحب الخطة من فلوسه − اللي سدّده من السلف، ولا ينزل تحت الصفر؛ وسداد السلفة يطلع من الجيب.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/infrastructure/money-picture.ts:506-585` (`summarizeFunding`، السطران 566-567)
- الاختبار: `backend/test/funding-in-hand.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح («D104: what he repaid on a loan leaves his hands»، «D104: repayments never take «معك» below zero»)، وS1 نجح («D104: «معك» is received less his payments less his loan repayments»). زرع خطأ (السداد لا يخرج من «معك») أفشل اختبارين، وبعد الإرجاع نجح 3 من 3 (`evidence/REQ-2006/`).
- البناء: كما قيل في `:566-567`.
- المنطق: دفعة غير صاحب الخطة لا تُخصم (D59)، والسلفة الموعودة لا يُسدَّد منها (G33). الصفر حدّ: من دفع من مال لم يسجله يرى «معك 0» لا رقمًا سالبًا، فلا يُقال «يكفي» بمال غير موجود.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D104

### REQ-2007: D105، التكلفة المتوقعة: الاتفاقات زائد تقدير ما لم يُحسم، بلا تكرار
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:86 (D105)
- التاريخ: 2026-11-09
- المتطلب: لكل بند: اتفاقاته زائد تقدير الجزء الذي لم يُحسم؛ اتفاق `WHOLE` (الافتراضي وكل ما سبق) يُسقط التقدير، و`PART` بقيمة يُبقي الباقي، والمصروف جزء بقيمته؛ والميزانية لبنود العرس والمهر خارجها (C1).
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D114 (المهر يدخل الميزانية حين يختار صاحب الخطة)
- الملفات: `backend/src/modules/finance/domain/expected-cost-policy.ts:52-94` (`expectedItem`)، `:123-139` (`estimateCoverOf`)
- الاختبار: `backend/test/money-tab-rules.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح، وفيه سبعة اختبارات D105 (الكامل يستبدل التقدير أرخص أو أغلى، الجزء يُبقي الباقي بلا تكرار، كامل واحد يحسم البند بجانب الأجزاء، اتفاق قبل D105 يحسم البند كله). S1 نجح («D105: each item is expected at its agreements and the estimate they did not settle»، «D105: a part agreement is saved with what it settles»).
- البناء: كما قيل؛ `:66-67` يأخذ `estimatePart ?? totalAmount` للجزء، و`:79` لا يتجاوز التقدير.
- المنطق: الأجزاء التي تتجاوز التقدير لا تُنتج باقيًا سالبًا (`settled` لا يزيد على التقدير). التقدير صفر تقدير حقيقي لا غياب (`?? null`).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D105

### REQ-2008: D105، تحذير «فوق الميزانية» من المتوقع في التطبيق كله، والتكلفة «المسجّلة» ما دام بند بلا تقدير
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:86 (D105 وتوضيح المراجعة)
- التاريخ: 2026-11-09
- المتطلب: التحذيران يُحسبان من المتوقع لا من الاتفاقات وحدها، في كل الشاشات؛ والتكلفة لا تُعرض نهائية ما دام بند بلا تقدير؛ وبند «ما أحتاجها» لا يتوقع شيئًا فوق اتفاقاته؛ و«جزء» بلا مبلغ هو مبلغ الاتفاق نفسه.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/expected-cost-policy.ts:75-77`، `:92`؛ `mobile/lib/features/finance/widgets/money_budget_words.dart:56-64`
- الاختبار: `backend/test/money-tab-rules.test.ts`؛ `mobile/test/features/finance/money_items_tab_test.dart` (تشغيل 12أ)
- الدليل: 2026-11-30: B1 نجح («D105: an item expected over its allocation alerts before its agreements pass it»، «D105: an item's cost is unknown until an estimate or a whole agreement covers it»، «RA-BE-112: an item the owner does not need expects nothing beyond what was agreed in it»)، وS1 نجح («D105: the early warning is the expected cost, before any agreement»). وفي تشغيل 12أ نجح `money_items_tab_test.dart` وفيه «over the budget by the estimates: said everywhere alike».
- البناء: كما قيل في الخادم؛ والجوال يقرأ التحذير من الخادم.
- المنطق: «متاح منها» كان رقمين مختلفين داخل التطبيق (MONEY-04)، وأصلحه D140؛ بند السجل يقول «أُصلحت ولم يكتمل التحقق».
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D105
- مرتبط بالسجل: MONEY-04، RA-MO-313، RA-MO-314

### REQ-2009: D106، تغيير الاستحقاق اتفاق جديد يحفظ أول موعد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:85 (D106)
- التاريخ: 2026-11-09
- المتطلب: تغيير الاستحقاق يغيّر متى تُعتبر الدفعة متأخرة، ويحفظ أول موعد كان (`rescheduledFrom`).
- حالة المتطلب: قائم
- الملفات: `backend/src/wedding-costs/wedding-costs.service.ts:1398-1423`
- الاختبار: `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: S1 نجح («RA-BE-109: a date that asks less than its amount can be moved, and keeps its first day»، «D106: moving back to its first day is not a reschedule, and the reminder goes back to the default»).
- البناء: كما قيل؛ `:1405` يبقي أول موعد عبر النقلات المتتالية، و`:1419-1420` يمسحه إن رجع الموعد إلى يومه الأول.
- المنطق: نقل الموعد يعيد التذكير الخاص إلى الافتراضي (`:1409-1410`)، فلا يبقى يوم تذكير بعد الاستحقاق الجديد. المقارنة بيوم صنعاء لا بالساعة.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D106

### REQ-2010: D106، التذكير الخاص يغيّر يوم التنبيه وحده
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:85 (D106)
- التاريخ: 2026-11-09
- المتطلب: لكل دفعة تذكير خاص (`remindAt`) بين اليوم والاستحقاق يغيّر يوم التنبيه فقط؛ وبدونه تنبيه تلقائي خلال الأسبوع قبل الموعد وعند التأخر؛ والإيقاف الكلي من الإعدادات.
- حالة المتطلب: قائم
- الملفات: `backend/src/wedding-costs/wedding-costs.service.ts:2552-2563` (`remindAtFor`)؛ `backend/src/modules/finance/infrastructure/finance-port.service.ts:625`
- الاختبار: `backend/test/plan-reminders.test.ts`، `backend/test/reminder-schedule.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح («D106: a date with a reminder day of its own is reminded on that day, not the default week»، «D106: a moved due day or a chosen reminder day reminds again»)، وS1 نجح («D106: a reminder day of its own moves only the reminder»، «D106: the reminder day is between today and the due day»).
- البناء: كما قيل.
- المنطق: الحدود مفحوصة (بين اليوم والاستحقاق). فحص التذكير كل خمس دقائق كان يقفل كل الخطط (CODE-01) وأُصلح في جولة الإصلاح؛ لم أُعد فحصه.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D106
- مرتبط بالسجل: CODE-01

### REQ-2011: D106، الدفعة الجزئية على موعد تنقص مبلغه في المعاملة نفسها، وعكسها يرجّعه
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:85 (D106)
- التاريخ: 2026-11-09
- المتطلب: دفعة حرة مربوطة بالموعد (`lowersScheduleId`) تنقص مبلغه بقدرها في المعاملة نفسها، وعكسها يرجّع المبلغ، فدفتر الدفعات للإضافة فقط.
- حالة المتطلب: قائم
- الملفات: `backend/src/wedding-costs/wedding-costs.service.ts:1756-1790` (`payPartOfSchedule`)، `:1154-1157` (العكس)، `:1584-1599` (معاملة متسلسلة وقفل الاتفاق ثم الموعد)
- الاختبار: `backend/scripts/smoke/money-apis-smoke.js`؛ `backend/test/money-tab-rules.test.ts`
- الدليل: 2026-11-30: S1 نجح («D106: paying less than a date asks lowers the date by it, in one go»، «reversing the partial payment gives the date its amount back»، «a date with a partial payment is not deleted»، «never more than what is left on the agreement»)، وB1 نجح («D106: a date lowered by a partial payment says what was paid towards it»).
- البناء: كما قيل.
- المنطق: السباق مغطى: المعاملة `runSerializableTransaction` وتقفل الاتفاق والموعد قبل القراءة (`:1585`، `:1598-1599`). الموعد الذي عليه دفعة جزئية لا يُحذف.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D106

### REQ-2012: D107، المصروف اتفاق مدفوع كاملًا يوم تسجيله
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:84 (D107)
- التاريخ: 2026-11-09
- المتطلب: المصروف نوع من الاتفاق (`entryKind = EXPENSE`) يُسجَّل مدفوعًا كاملًا ويحمل علامته.
- حالة المتطلب: قائم
- الملفات: `backend/src/wedding-costs/wedding-costs.service.ts:317`، `:383`؛ `backend/src/modules/finance/domain/wedding-cost-aggregate.ts:67-71`، `:115-136`
- الاختبار: `backend/test/money-tab-rules.test.ts`، `backend/test/finance-domain-policies.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح («D107: an expense is a part of the estimate at its own value»، «taking an expense's payment back takes the expense back»)، وS1 نجح («D107: an expense paid in part is refused, in Arabic»، «an expense is paid in full and settles a part of its item at its value»، «an expense's amount is its payment»).
- البناء: كما قيل.
- المنطق: عكس دفعة المصروف يلغيه فلا يبقى دين عليه (RA-BE-130).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D107

### REQ-2013: D107، الجوال يسأل قبل مصروف قد يكون دفعة على اتفاق مفتوح أو تكرارًا في اليوم نفسه
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:84 (D107)
- التاريخ: 2026-11-09
- المتطلب: الجوال يمنع مصروفًا في بند عليه اتفاق مفتوح حتى يختار «مصروف ثاني» أو يسجّلها دفعة على الاتفاق، ويسأل عن المبلغ نفسه في البند نفسه في اليوم نفسه.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/finance/screens/cost_form_screen.dart:766-830` (`_openAgreementsFor`، `_sameToday`، `_duplicateGuards`)
- الاختبار: `mobile/test/features/finance/money_items_tab_test.dart:599`، `:651`، `:714`
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30 (`evidence/REQ-1xxx/`)، وفيه «an expense where an agreement is open asks first» و«the payment goes on the agreement instead» و«the same amount in the same item today asks first».
- البناء: كما قيل؛ الزر «لا، هذا مصروف آخر» هو «مصروف ثاني».
- المنطق: الحارس في الجوال وحده بنص القرار؛ جوالان أو تغيير من الطابور بلا اتصال قد يسجلان المبلغ مرتين ولا يرفض الخادم. و«اليوم نفسه» يُقاس بتوقيت الجوال (`toLocal`) لا بتوقيت صنعاء.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D107

### REQ-2014: D108، مساهمات الأهل لكل شخص
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:83 (D108)
- التاريخ: 2026-11-09
- المتطلب: مصدر الفلوس يحمل اسم من عطاه (`contributorName`، يطابق اسم الدافع بعد طي المسافات)، فيجمع الخادم لكل شخص ما عطاه ووصل، وما وعد به، وما دفعه مباشرة، وما بقي عليه؛ والمدفوع مباشرة لا يدخل «وصلك»؛ والكلام بلا جنس مفترض.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/family-contributions-policy.ts:6-9` (`contributorKey`)، `:73-116` (`familyContributions`)
- الاختبار: `backend/test/money-tab-rules.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح («D108: one line per person: what they gave, promised, paid for him, still owe»، «D108: names match after folding spaces and case, nothing else»)، وS1 نجح («D108: a source names who gave it»، «D108: the father is one person: gave, promised, still owes»).
- البناء: كما قيل، والطي يزيد حالة الأحرف على المسافات (لا أثر في العربية).
- المنطق: سليم في المال. لم أفحص صيغة الجنس في نص الجوال.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D108

### REQ-2015: D108 (توضيحان)، دعم الأهل والهدايا من الاسم الذي سُجّل به، والاسم المساهم يغلب
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:83 (D108، توضيح المرحلة G وتوضيح المراجعة)
- التاريخ: 2026-11-09
- المتطلب: مصدر «دعم الأهل» أو «رفد ونقوط» بلا اسم مساهم هو من الاسم الذي سُجّل به، والاسم المساهم يغلب؛ المدخرات والسلفة والمهر ليست مساعدة أحد؛ قاعدة قراءة في الخادم ونسخة في الجوال بلا ترحيل.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/family-contributions-policy.ts:52-64` (`sourcePerson`)؛ `mobile/lib/features/finance/data/finance_local_money_plan.family.dart:17` (`_sourcePerson`)
- الاختبار: `backend/test/money-tab-rules.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح («D108: family support and gifts are from the one they were recorded as»)، وS1 نجح بالنص نفسه.
- البناء: جزئيًا كما قيل: `:58` يجعل الاسم المساهم يغلب في كل نوع عدا السلفة، فمدخرات أو مهر كُتب عليه اسم مساهم يُعدّ مساعدة ذلك الشخص، والقرار يقول إنها ليست مساعدة أحد. الجوال لا يكتب الاسم إلا لدعم الأهل والهدايا (بحسب توضيح المراجعة)، فالحالة تحتاج تطبيقًا آخر أو طلبًا مباشرًا.
- المنطق: الأثر صغير ولا يمس «معك»؛ يمس سطر الشخص في «من وين» فقط.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D108

### REQ-2016: D109، التقدير غير المخصص، في الخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:82 (D109)
- التاريخ: 2026-11-09
- المتطلب: لكل بند تقدير حر (`estimatedAmount`) قبل الميزانية ويقدر يتعداها؛ المخصص اختياري بقواعده؛ بدون تقدير يقوم المخصص مقامه؛ الصفر تقدير؛ والجوال الذي لا يعرف التقدير يحفظ الميزانية ولا يمسحه.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/expected-cost-policy.ts:58-62`؛ `backend/src/money/money-budget.service.ts:388-396`؛ `backend/src/modules/finance/infrastructure/budget-category.repository.ts:67`
- الاختبار: `backend/test/money-tab-rules.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 نجح («D109: without an estimate the allocation stands in; the owner's estimate wins»)، وS1 نجح («D109: estimates are saved apart from allocations, and may pass the budget»، «an item with only an allocation is estimated by it; one with neither is unknown»، «a budget saved by a phone that sends no estimate keeps the estimates»).
- البناء: كما قيل: الغياب (`undefined`) يُبقي التقدير، والفارغ يمسحه.
- المنطق: سليم، والصفر يُحفظ تقديرًا.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D109

### REQ-2017: D109 (التنفيذ)، شاشة البند تسأل رقمًا واحدًا هو التقدير، و«خذها من الاحتياط» أولًا
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:82 (D109، تنفيذ المرحلة E)
- التاريخ: 2026-11-09
- المتطلب: شاشة البند تسأل رقمًا واحدًا اختياريًا هو التقدير بلا ميزانية لازمة وبتحذير لو عدّاها؛ المخصص من «توزيع الميزانية»؛ والبند الذي زاد عن مخصصه يُعرض عليه «خذها من الاحتياط» حين يكفي، قبل الخيارين الآخرين.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/finance/screens/budget_category_details_screen.item.dart`؛ `mobile/lib/features/finance/screens/budget_category_form_screen.dart`
- الاختبار: `mobile/test/features/finance/money_items_tab_test.dart:534`، `:573`
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30، وفيه «an estimate of its own: free, may pass the budget» و«over its share: from the reserve when it covers it».
- البناء: كما قيل بحسب الاختبارين؛ لم أقرأ الشاشة سطرًا بسطر.
- المنطق: لم يُفحص على التطبيق الحقيقي.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D109

### REQ-2018: D110، شاشات العريس والعروسة تأخذ ترتيب الرئيسية المعتمد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:118 (D110)
- التاريخ: 2026-11-11
- المتطلب: الرئيسية وباقي شاشات العرسان تأخذ ترتيب الرئيسية الذي اعتمده رشاد، شاشة شاشة بعد كلمته، مع بقاء الألوان والخط والعُدّة وبطاقة العد والمزودين بتبويباتهم الأربعة.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D111 (ألغى «توقف بعد كل شاشة»)، وD134 (الرئيسية المعتمدة تبقى كلها)، وقرار طريقة العمل 2026-11-27 (خطة واحدة قصيرة بدل خطط الجولة)
- يعدّل: D67 (استثناء من التجميد في الترتيب وحده)
- الملفات: `docs/superpowers/plans/2026-11-11-groom-screens-home-language.md` (الخطة موجودة)
- الاختبار: لا اختبار؛ قرار عمل وشكل
- الدليل: قراءة 2026-11-30: لا سجل لكلمة رشاد على كل شاشة بعد الرئيسية خارج الأرشيف.
- البناء: لم يُتحقق منه بالصور.
- المنطق: لا يُحكم على الشكل من الكود.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D110

### REQ-2019: D111، جرد كل شيء قبل النشر بالأبعاد الثلاثة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:117 (D111)
- التاريخ: 2026-11-12
- المتطلب: جرد على فرعه بلا دمج إلا بأمر رشاد؛ كل شاشة بالوظيفة والتجربة والشكل؛ المخاطر الحرجة قبل الشاشات؛ قاعدة مال أو صلاحية غير محسومة لا تُخترع؛ ولكل شاشة سجل.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: قرار طريقة العمل 2026-11-27 (ألغى «سجل لكل شاشة» وأغلق `RELEASE_AUDIT` في الأرشيف)
- يعدّل: D100 («لا تدقيق شامل قبل الإطلاق») وخطة D110 («توقف بعد كل شاشة»)
- الملفات: `AGENTS.md` (قسم «How the work is done»)؛ `docs/archive/RELEASE_AUDIT.md` (الدفعات 1 إلى 9)
- الاختبار: لا اختبار؛ قرار عمل
- الدليل: قراءة 2026-11-30: الدفعات التسع مسجلة في الأرشيف، وقاعدة «لا تُخترع قاعدة مال» في `AGENTS.md`.
- البناء: لا سلوك في الكود.
- المنطق: لا يُحكم عليه هنا.
- الحكم: لم يُتحقق منه
- المرحلة: P-REVIEW
- القرار: D111

## أسئلة قواعد العمل داخل D112 (ستة وعشرون سؤالًا؛ لا سؤال برقم 15)

المصدر نص D112 في `docs/project/DECISIONS.md:116`، وما نُفّذ في `docs/archive/DESIGN_STATUS.md` (الأسطر 155 إلى 214). ما له بند في السجل بمعرّفه يأخذ بندًا قصيرًا يشير إليه ولا يعيد فحصه.

### REQ-2020: D112 (Q-1)، تبديل عريس وعروسة يُقفل بعد أول مال أو مهر
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-1)؛ docs/archive/DESIGN_STATUS.md:161
- التاريخ: 2026-11-12
- المتطلب: لا تتغير الخطة بين عريس وعروسة بعد أن يُسجَّل فيها مال أو مهر.
- حالة المتطلب: قائم
- الملفات: `backend/src/wedding-plans/wedding-plans.service.ts:335-350` (409 `PLAN_PERSONA_LOCKED`)
- الاختبار: `backend/scripts/smoke/money-apis-smoke.js` (الحالة المرفوضة)؛ `backend/test/budget-includes-mahr.test.ts` (الحالة المسموحة وحدها)
- الدليل: 2026-11-30: S1 نجح («D112 Q-1: groom or bride is fixed by the first money recorded»)، وB1 نجح («D114: a persona that changes (before any money) takes the mahr back out of the budget»).
- البناء: كما قيل، بالقاعدة نفسها التي تقفل العملة (`hasRecordedMoney`).
- المنطق: الفحص داخل معاملة التعديل؛ لم أفحص هل تُقفل الخطة أمام كتابة مال متزامنة. الجوال لا شاشة تبديل فيه.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D112

### REQ-2021: D112 (Q-2)، سداد على سلفة موعودة يُرفض
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-2)؛ docs/archive/DESIGN_STATUS.md:162
- التاريخ: 2026-11-12
- المتطلب: لا يُعلَّم سداد «مدفوعًا» على سلفة لم تصل، وسلفة لها سداد مدفوع لا ترجع موعودة.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/finance-violation.ts:131` (`FINANCE_LOAN_NOT_RECEIVED`)؛ `mobile/lib/features/finance/screens/funding_sources_screen.dart`
- الاختبار: `backend/test/finance-domain-policies.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`؛ `mobile/test/features/finance/funding_sources_test.dart` (لم يُشغَّل)
- الدليل: 2026-11-30: B1 نجح («D112 Q-2: a promised loan is not paid back, and a loan paid back in part does not go back to promised»)، وS1 نجح بفحصين بالمعنى نفسه.
- البناء: كما قيل في الخادم؛ وتخطيط مواعيد سداد لسلفة موعودة بقي مسموحًا، وهذه قراءة المنفّذ («الممنوع أن يُدفع ما لم يصل»).
- المنطق: سليم مع D103 (السلفة الموعودة لا تُسدَّد حتى تصل).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D112

### REQ-2022: D112 (Q-3)، دفعة من الطابور أكبر مما بقي: تُرفض ويُعرض تسجيل ما بقي
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-3)؛ docs/archive/DESIGN_STATUS.md:164
- التاريخ: 2026-11-12
- المتطلب: دفعة موعد من الطابور صار مبلغها أكبر مما بقي تُرفض ويُسأل صاحبها، ويُعرض عليه تسجيل ما بقي.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/finance-violation.ts` (`FINANCE_PAYMENT_EXCEEDS_REMAINING` بجملة الباقي)؛ لا شيء في `mobile/lib` يقرأ الرمز
- الاختبار: `backend/test/finance-domain-policies.test.ts:58-75`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B1 وS1 نجحا («D112 Q-3: the refusal says what is left on the agreement»). البحث عن `FINANCE_PAYMENT_EXCEEDS_REMAINING` في `mobile/lib`: صفر.
- البناء: لا كما قيل: الرفض يقول الباقي، والجوال يعرض جملة الخادم مع «احذفه»؛ ولا عرض لتسجيل ما بقي. الأرشيف يسجّل أن المنفّذ اختار ذلك عمدًا («زر سجّل الباقي كان سيكتب مبلغًا لم يكتبه صاحبه») ولم يُصحَّح سطر القرار.
- المنطق: اختيار المنفّذ أسلم في المال من نص القرار، لكن القرار والكود مختلفان.
- الحكم: جزئي
- المرحلة: P-DEC
- القرار: D112
- نتيجة جديدة: NEW-750

### REQ-2023: D112 (Q-4)، حفظ قديم للميزانية يُرفض برقم نسخة
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-4)؛ docs/archive/DESIGN_STATUS.md:163
- التاريخ: 2026-11-12
- المتطلب: حفظ الميزانية من قراءة قديمة يُرفض برقم نسخة.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/public/budget-version.ts:31` (`BUDGET_CHANGED_ELSEWHERE`)
- الاختبار: `backend/test/budget-version.test.ts`، `backend/test/changed-elsewhere.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B2 نجح («a save made from an older read of the budget is refused, and writes nothing»)، وS1 نجح بأربعة فحوص Q-4.
- البناء: كما قيل؛ «رقم النسخة» بصمة من محتوى الميزانية لا عمود (قرار المنفّذ).
- المنطق: البصمة تتغير بأي طريق تغيّرت به الميزانية، فلا تُنسى. وتتغير مع اختيار D114.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D112

### REQ-2024: D112 (Q-5)، حد رموز لكل رقم من كل عنوان، وسقف أعلى للرقم
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-5)؛ docs/archive/DESIGN_STATUS.md:179
- التاريخ: 2026-11-12
- المتطلب: حصة الرقم تُحسب لكل عنوان يطلب، وللرقم سقف أعلى عبر كل العناوين، حتى لا يقفل غريب صاحب الرقم.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/internal/auth/otp-dispatch-quota.service.ts:320` (`OTP_LIMIT_PHONE_CEILING`)
- الاختبار: `backend/test/otp-dispatch-quota.test.ts:213`، `:243`
- الدليل: 2026-11-30: B2 نجح («Q-5: a stranger using up a number does not close its owner out»، «Q-5: the number keeps a ceiling across every address»).
- البناء: كما قيل.
- المنطق: يرفع كلفة قفل الضحية ولا يمنعه (الأرشيف يقولها صراحة)، وكل طلب جديد ما زال يلغي رمز صاحب الرقم الساري (SEC-12 «مفتوحة ومؤكدة»).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D112
- مرتبط بالسجل: SEC-12، SEC-01

### REQ-2025: D112 (Q-6)، صور «حفلات النساء» بروابط موقّعة قصيرة العمر
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-6)؛ بند السجل Q-6
- التاريخ: 2026-11-12
- المتطلب: صور ألبوم «حفلات النساء» في مسار خاص بروابط موقّعة قصيرة العمر.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-6
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-6 (`evidence/registry-merge/fragments/verify-t7a-money-sec-code.md`): «مفتوحة ومؤكدة»، والصور روابط عامة. لم يُعَد فحصه هنا.
- البناء: لم يُبنَ.
- المنطق: كما في بند السجل.
- الحكم: لا يعمل
- المرحلة: P-DEC
- القرار: D112
- مرتبط بالسجل: Q-6

### REQ-2026: D112 (Q-7)، سعر العرض لمن يقرأ المال فقط
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-7)؛ بند السجل Q-7
- التاريخ: 2026-11-12
- المتطلب: سعر العرض لمن يقرأ مال الخطة فقط، كما في الدردشة.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-7
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-7: «أُصلحت ولم يكتمل التحقق» (زرع خطأ أفشل الاختبار، وينقص فحص على قاعدة حقيقية). ومعه MONEY-01 (رفض العرض كان يعيد سعره، «أُصلحت وتحقق إصلاحها») وREQ-1250 من 12أ. لم يُعَد فحصه هنا.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-TEST
- القرار: D112
- مرتبط بالسجل: Q-7، MONEY-01، TEST-02

### REQ-2027: D112 (Q-8)، منع اللقطات على شاشات المال والقفل مفعّل
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-8)؛ docs/archive/DESIGN_STATUS.md:176
- التاريخ: 2026-11-12
- المتطلب: حين يكون قفل التطبيق مفعّلًا: منع اللقطات وغطاء قائمة التطبيقات على شاشات المال فقط.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/security/screen_protection.dart:9-90` (`MoneyScreenShield`)؛ `mobile/lib/features/shell/widgets/plan_shell_chrome.dart:150`؛ `mobile/lib/features/account_contexts/widgets/wedding_plan_context_gate.dart:95-99`
- الاختبار: `mobile/test/core/security/money_screen_shield_test.dart` (لم يُشغَّل)
- الدليل: قراءة 2026-11-30: الدرع في الموضعين اللذين يمر بهما كل المال. لا بوابة تبني تطبيق أندرويد (`FLAG_SECURE` في `MainActivity`)، ولم يُجرَّب على جهاز.
- البناء: كما قيل بالقراءة.
- المنطق: لا يُثبت إلا على جهاز (اللقطة وقائمة التطبيقات الأخيرة).
- الحكم: لم يُتحقق منه
- المرحلة: P-MOB
- القرار: D112

### REQ-2028: D112 (Q-9)، دعوة برقم غير رقم الحساب: الخروج أولًا دائمًا
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-9)؛ docs/archive/DESIGN_STATUS.md:172
- التاريخ: 2026-11-12
- المتطلب: الجوال لا يبدّل حسابه لقبول دعوة برقم آخر؛ يُطلب الخروج أولًا دائمًا.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/auth/providers/auth_controller.sign_in.dart:475-510` (`INVITE_NEEDS_SIGN_OUT`)
- الاختبار: `mobile/test/features/auth/auth_controller_session_guard_test.dart`، `mobile/test/features/sharing/invite_access_screen_test.dart:521` (لم يُشغَّلا)
- الدليل: قراءة 2026-11-30 فقط.
- البناء: كما قيل بالقراءة.
- المنطق: يحمي ما لم يُرسل من الطابور (C58).
- الحكم: لم يُتحقق منه
- المرحلة: P-MOB
- القرار: D112

### REQ-2029: D112 (Q-10)، استيراد الضيوف من جهات الاتصال بإفصاح قبل الإذن
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-10)؛ بند السجل Q-10
- التاريخ: 2026-11-12
- المتطلب: الاستيراد الجماعي يبقى، بإفصاح ظاهر قبل طلب الإذن وبند «جهات الاتصال» في أمان البيانات.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-10
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-10: «أُصلحت ولم يكتمل التحقق» (لم يُجرَّب على جوال، ونموذج Play غير مملوء). ومعه REQ-1251 من 12أ. لم يُعَد فحصه هنا.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-RELEASE
- القرار: D112
- مرتبط بالسجل: Q-10

### REQ-2030: D112 (Q-11)، الخادم يفك ربط الإشعارات مع إلغاء الجلسات
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-11)؛ بند السجل Q-11
- التاريخ: 2026-11-12
- المتطلب: إلغاء جلسات الحساب يحرر تسجيلات الإشعار التي سبقته.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-11
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-11: «أُصلحت ولم يكتمل التحقق» (زرع خطأ أفشل الاختبار، وينقص فحص على قاعدة حقيقية). ومعه REQ-1252 من 12أ. لم يُعَد فحصه هنا.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-TEST
- القرار: D112
- مرتبط بالسجل: Q-11

### REQ-2031: D112 (Q-12)، أرقام اليمن والخليج
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-12)؛ بند السجل Q-12
- التاريخ: 2026-11-12
- المتطلب: تُقبل أرقام اليمن والخليج الست؛ وإلى أن يُبنى تقول الرسالة «نقبل الأرقام اليمنية فقط».
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-12
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-12: «أُصلحت جزئيًا» (الرسالة نُفّذت، وقبول أرقام الخليج لم يبدأ). لم يُعَد فحصه هنا.
- البناء: جزؤه المؤقت فقط.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-DEC
- القرار: D112
- مرتبط بالسجل: Q-12

### REQ-2032: D112 (Q-13)، خطة الطرف الثاني على الجوال: شريط هادئ بدل نافذة
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-13)؛ docs/archive/DESIGN_STATUS.md:173
- التاريخ: 2026-11-12
- المتطلب: اختيار «خلّها لصاحبتها» يُحفظ للحساب والخطة، وشريط هادئ أعلى الهيكل بدل النافذة عند كل فتح.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/onboarding/screens/local_plan_migration_screen.dart:43`؛ `mobile/lib/features/onboarding/data/guest_onboarding_storage.dart:128`؛ `mobile/lib/features/home/screens/dashboard_entry_screen.dart:60-99`
- الاختبار: `mobile/test/features/onboarding/local_plan_migration_screen_test.dart` (تشغيل 12أ)؛ `mobile/test/features/shell/phone_plan_kept_strip_test.dart` و`guest_onboarding_storage_test.dart` (لم يُشغَّلا)
- الدليل: `local_plan_migration_screen_test.dart` نجح في تشغيل 12أ في 2026-11-30، وفيه حفظ الجواب (السطر 113). الشريط نفسه لم يُشغَّل اختباره.
- البناء: كما قيل بالقراءة. والأرشيف يسجّل ناقصًا: هيكل المشارك بلا الشريط، وشاشة الدخول بلا اختبار للحالتين.
- المنطق: حساب آخر على الجوال لا يقرأ الجواب (بحسب الأرشيف).
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D112

### REQ-2033: D112 (Q-14)، الخادم يقول أي حد رموز وكم مدته
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-14)؛ بند السجل Q-14
- التاريخ: 2026-11-12
- المتطلب: رفض حد الرموز يحمل نوع الحد ومدته.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-14
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-14: «أُصلحت جزئيًا» (الخادم يرسل المدة، وعدّاد «أعد الإرسال» في الجوال ثابت 60 ثانية). لم يُعَد فحصه هنا.
- البناء: في الخادم فقط.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D112
- مرتبط بالسجل: Q-14

### REQ-2034: D112 (Q-16)، تقدّم بداية لم تكتمل يبقى، ويسقط تاريخه إن صار ماضيًا
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-16)؛ docs/archive/DESIGN_STATUS.md:175
- التاريخ: 2026-11-12
- المتطلب: الإجابات المحفوظة من بداية لم تكتمل ترجع، عدا يوم عرس صار ماضيًا.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/welcome_gateway/screens/smart_welcome_screen.dart`
- الاختبار: `mobile/test/features/welcome_gateway/smart_welcome_screen_test.dart:1440` (لم يُشغَّل)
- الدليل: قراءة 2026-11-30 فقط.
- البناء: لم أقرأ مسار الاستئناف سطرًا بسطر.
- المنطق: لم يُفحص حد «اليوم نفسه».
- الحكم: لم يُتحقق منه
- المرحلة: P-MOB
- القرار: D112

### REQ-2035: D112 (Q-17)، المشارك بلا اتصال يرى نسخته «قديمة» ويُقفل فقط حين يرد الخادم بالسحب
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-17)؛ docs/archive/DESIGN_STATUS.md:166
- التاريخ: 2026-11-12
- المتطلب: المشارك بلا اتصال يرى نسخة جواله بعلامة «قديمة»، ويُقفل فقط حين يرد الخادم بسحب الصلاحية.
- حالة المتطلب: قائم
- يعدّل: الإقفال المسبق في الكود منذ 2026-08-01
- الملفات: `mobile/lib/features/account_contexts/providers/account_context_controller.dart:354`، `:797`؛ `mobile/lib/features/account_contexts/widgets/wedding_plan_context_gate.dart:82`؛ `mobile/lib/features/wedding_plans/screens/participant_home_screen.dart:299`
- الاختبار: `mobile/test/features/shell/participant_shell_test.dart:798` (تشغيل 12أ)؛ ثلاثة ملفات `account_context_*` (لم تُشغَّل)
- الدليل: `participant_shell_test.dart` نجح في تشغيل 12أ في 2026-11-30.
- البناء: كما قيل بالقراءة.
- المنطق: مال المشارك الذي سُحبت صلاحيته يبقى على جواله حتى يرد الخادم؛ هذا ثمن القرار، والسجل فيه TEST-06 (مسح المال عند فقد الصلاحية لا يُختبر على المخزن الحقيقي).
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D112
- مرتبط بالسجل: TEST-06

### REQ-2036: D112 (Q-18)، الشريك يرى رئيسية المشارك ومعها المال والمساعد
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-18)؛ بند السجل Q-18
- التاريخ: 2026-11-12
- المتطلب: الشريك على رئيسية المشارك، ومعها سطر المال وباب المساعد.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-18
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-18: «أُصلحت ولم يكتمل التحقق» (لا رحلة فيها شريك). لم يُعَد فحصه هنا.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D112
- مرتبط بالسجل: Q-18

### REQ-2037: D112 (Q-19)، «+» للمشارك حسب صلاحيته
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-19)؛ docs/archive/DESIGN_STATUS.md:168
- التاريخ: 2026-11-12
- المتطلب: زر «+» في هيكل المشارك بحسب صلاحيته.
- حالة المتطلب: قائم
- يعدّل: D34 (كان هيكل المشارك بلا «+»)
- الملفات: `mobile/lib/features/shell/widgets/plan_quick_add.dart:178`؛ `mobile/lib/features/shell/screens/participant_plan_shell.dart:169`
- الاختبار: `mobile/test/features/shell/plan_quick_add_test.dart:47` (لم يُشغَّل)
- الدليل: قراءة 2026-11-30 فقط. الأرشيف يسجّل ناقصًا: لا اختبار واجهة يضغط الزر لمشارك يدير المال.
- البناء: كما قيل بالقراءة.
- المنطق: الزر يتبع صلاحية الخادم، والخادم يرفض ما ليس له.
- الحكم: لم يُتحقق منه
- المرحلة: P-MOB
- القرار: D112

### REQ-2038: D112 (Q-20)، في أسبوع العرس ويومه دفعة أو مهمة اليوم في سطر واحد
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-20)؛ docs/archive/DESIGN_STATUS.md:169
- التاريخ: 2026-11-12
- المتطلب: في أسبوع العرس ويومه تظهر دفعة أو مهمة موعدها اليوم في سطر واحد.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D134 (السطر انتقل من الرئيسية إلى شاشة «أسبوع العرس»)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_moments.dart:141-170` (`_TodayDue`)؛ `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_week_page.dart:246`
- الاختبار: `mobile/test/features/wedding_plans/aarast_dashboard_sharing_test.dart:165`، `:197` (يرسم `WeddingWeekView`؛ لم يُشغَّل)
- الدليل: قراءة 2026-11-30: السطر مرسوم في صفحة الأسبوع وحدها، كما يقول D134.
- البناء: كما قيل بعد تعديل D134. مفتاح السطر ما زال `aarast-home-today` باسم الرئيسية.
- المنطق: «أخفِ المبالغ» يخفي مبلغ الدفعة (بحسب الأرشيف).
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D112

### REQ-2039: D112 (Q-21)، الخطة المؤرشفة يقرؤها صاحبها، والسداد وحده متاح
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-21 وتكملته)؛ بند السجل Q-21
- التاريخ: 2026-11-13
- المتطلب: الخطة المؤرشفة لصاحبها للقراءة، ويبقى سداد المتفق عليه وحده، واسم الحالة «الذكريات».
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-21
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-21: «أُصلحت جزئيًا» (سداد السلفة من «من وين» غير متاح في الذكريات، وأجزاء أخرى). ومعه REQ-1253 من 12أ. لم يُعَد فحصه هنا.
- البناء: جزئيًا.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D112
- مرتبط بالسجل: Q-21

### REQ-2040: D112 (Q-22)، ما سجّله مشارك حُذف حسابه يبقى في الخطة باسمه
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-22)؛ بند السجل Q-22
- التاريخ: 2026-11-12
- المتطلب: ما سجّله المشارك يبقى في الخطة بعد حذف حسابه، باسمه.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-22
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-22: «أُصلحت جزئيًا» (يبقى ما سجّله، والاسم لا يُحفظ). لم يُعَد فحصه هنا.
- البناء: بلا الاسم.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D112
- مرتبط بالسجل: Q-22

### REQ-2041: D112 (Q-23)، الزر العائم «+» بلا كلمة حين تحته محتوى
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-23)؛ docs/archive/DESIGN_STATUS.md:157
- التاريخ: 2026-11-12
- المتطلب: الزر العائم علامة «+» بلا كلمة حين يكون تحته محتوى، والكلمة في الصفحة القصيرة أو الفارغة.
- حالة المتطلب: قائم
- يعدّل: D33 (تفصيل له)
- الملفات: `mobile/lib/features/shell/widgets/plan_shell_chrome.dart:15`، `:48`؛ `mobile/lib/features/shell/widgets/plan_quick_add_sheet.dart:132`
- الاختبار: `mobile/test/features/shell/aarast_plan_chrome_test.dart:156`
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30.
- البناء: كما قيل.
- المنطق: لم يُرَ على التطبيق الحقيقي (الأرشيف).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D112

### REQ-2042: D112 (Q-24)، نصيب صاحب الخطة من الاتفاق المشترك يُكتب معه
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-24)؛ بند السجل Q-24
- التاريخ: 2026-11-12
- المتطلب: نصيب صاحب الخطة من الاتفاق المشترك يُكتب مع الاتفاق، والافتراضي كله.
- حالة المتطلب: غير واضح
- الملفات: كما في بند السجل Q-24
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-24: «قرار ينتظر الاعتماد»؛ المنفّذ تراجع عنه بسبب مثبت، والكود يضع المشترك كله على صاحب الخطة، وسطر D112 لم يُصحَّح (MONEY-07 مكرر منه). لم يُعَد فحصه هنا.
- البناء: لا؛ نص القرار غير مبني.
- المنطق: الحال اليوم آمنة (لا يُقال «يكفي» بأقل من الحقيقة)، لكن سجل القرارات يقول غير ما يفعله الكود.
- الحكم: لا يعمل
- المرحلة: P-DEC
- القرار: D112
- مرتبط بالسجل: Q-24، MONEY-07

### REQ-2043: D112 (Q-25)، المبالغ ريالات صحيحة في كل مكان
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-25)؛ docs/archive/DESIGN_STATUS.md:158
- التاريخ: 2026-11-12
- المتطلب: كل مبلغ يرسله الشخص رقم صحيح، والكسر يُرفض.
- حالة المتطلب: قائم
- الملفات: `backend/src/shared-kernel/money/money.ts:90` (`MONEY_AMOUNT_NOT_WHOLE`)؛ `mobile/lib/features/finance/widgets/money_input_formatter.dart`
- الاختبار: `backend/test/shared-kernel-money.test.ts:49`، `backend/test/financial-integrity.test.ts`، `backend/test/provider-price-validation.test.ts`؛ `backend/scripts/smoke/money-apis-smoke.js`
- الدليل: 2026-11-30: B2 نجح («Q-25: an amount a person sends is whole; a fraction is refused by its own code»، «a settling amount takes a whole amount, or exactly the fraction owed»)، وS1 نجح («D112 Q-25: an amount with a fraction is refused, in Arabic, by its own code»).
- البناء: كما قيل في الخادم. خانات الجوال لم أُشغّل اختبارها.
- المنطق: الصف القديم بكسر يُسدَّد بكسره بالضبط (لا يعلق دين بكسر).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D112

### REQ-2044: D112 (Q-26)، باقي مهر «ما بيوصل» يبقى مستحقًا ويُعلَّم
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-26)؛ بند السجل Q-26
- التاريخ: 2026-11-12
- المتطلب: باقي مهر موعود «ما بيوصل» يبقى مستحقًا ويُعلَّم «ما وصل».
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-26
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-26: «أُصلحت ولم يكتمل التحقق» (لم يُشغَّل على التطبيق الحقيقي). لم يُعَد فحصه هنا.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D112
- مرتبط بالسجل: Q-26

### REQ-2045: D112 (Q-27)، مهر يُكتب والخطة فيها بند «المهر» له اتفاقات يُرفض بسبب
- الجزء: أسئلة D112
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-27)؛ بند السجل Q-27
- التاريخ: 2026-11-12
- المتطلب: كتابة مهر والخطة فيها بند «المهر» له اتفاقات تُرفض بجملة تقول السبب.
- حالة المتطلب: قائم
- الملفات: `backend/src/money/money-budget.service.ts:334-339` (الرفض عند `:337`)؛ `backend/src/modules/finance/infrastructure/mahr.repository.ts:196-203` (`mahrKeptItemAgreements`، 409 `MAHR_ITEM_HAS_AGREEMENTS`)
- الاختبار: `backend/scripts/smoke/mahr-smoke.js:404` («D112 Q-27: the typed mahr is refused with its reason, in Arabic»)؛ `mobile/test/features/finance/mahr_money_test.dart:822`
- الدليل: بند السجل Q-27، حالته «أُصلحت وتحقق إصلاحها»، أُعيد تشغيل دليله في 2026-11-30 على 05b3ca83c: `evidence/Q-27/` (زرع خطأ في `money-budget.service.ts:337` فأفشل `npm run -s smoke:mahr` على قاعدة حقيقية بـ«D112 Q-27: the typed mahr is refused…»، وبعد الإرجاع 69 نجح وفشل 0). ومعه REQ-1254 من 12أ. لم أُعد التشغيل في هذه الجولة؛ الاعتماد على ذلك الدليل.
- البناء: كما قيل: الشرط في `:337` يرمي الرفض.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-REVIEW
- القرار: D112
- مرتبط بالسجل: Q-27

## القرارات من D113 إلى D126

### REQ-2046: D113، كرت المال في الرئيسية يقول حكم «تكفي» بشارة قصيرة، وطوله ثابت
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:115 (D113)
- التاريخ: 2026-11-13
- المتطلب: شارة «✓ تكفي» أو «تكفي بشرط الموعود» أو «✕ ينقصك X» بجانب الرقم؛ الجملة الكاملة في تبويب المال؛ «معك» و«موعود» بجانب الرقم؛ وطول الكرت ثابت مهما زادت البيانات.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D135 (محتوى الكرت تحت الرقم)
- يعدّل: D103 (في الرئيسية وحدها)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:38-40`، `:218-236` (`_VerdictChip`)، `:279-281`
- الاختبار: `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30. بندا السجل: TEST-01 (حكم `COVERED_IF_PLEDGES` على الشاشة غير مثبت، «أُصلحت جزئيًا») وTEST-04 (اختبارات الكرت تحقن الحكم ثم تجده، «أُصلحت ولم يكتمل التحقق»).
- البناء: كما قيل بالقراءة.
- المنطق: الحكم من الخادم (`funding.verdict`)، ومع «أخفِ المبالغ» يختفي رقم النقص. ما يُثبت الشارة الوسطى على الشاشة ناقص بحكم TEST-01.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D113
- مرتبط بالسجل: TEST-01، TEST-04

### REQ-2047: D114، الميزانية تشمل المهر أو لا باختيار صاحب الخطة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:114 (D114)
- التاريخ: 2026-11-14
- المتطلب: سؤال واحد في خطة العريس «الميزانية تشمل المهر؟» (`budgetIncludesMahr`)، والافتراضي «لا تشمل»؛ حين تشمل يدخل المهر في المتفق والمدفوع والباقي وتحذير «فوق الميزانية»؛ خطة العروسة لا تُسأل؛ ولا يُقال «العرس» على رقم هو مهر.
- حالة المتطلب: قائم
- يعدّل: C1 وD55 وD105 (المهر خارج الميزانية دائمًا)
- الملفات: `backend/src/dashboard/dashboard-setup.contracts.ts` (`budgetIncludesMahr`)؛ `mobile/lib/features/finance/widgets/money_budget_words.dart:28-45`
- الاختبار: `backend/test/budget-includes-mahr.test.ts`؛ `mobile/test/features/finance/local_budget_includes_mahr_test.dart` (تشغيل 12أ)
- الدليل: 2026-11-30: B1 نجح، وفيه أربعة عشر اختبارًا D114 (منها «writing the choice on a plan that does not pay the mahr is refused with its reason» و«a persona that changes (before any money) takes the mahr back out of the budget»). وفي تشغيل 12أ نجح `local_budget_includes_mahr_test.dart`، وتحقق المهمة 11 من `money_mahr_in_budget_test.dart` (REQ-0076).
- البناء: كما قيل.
- المنطق: سليم في الحدود: الاختيار يغيّر رقم نسخة الميزانية (Q-4)، وتشغيله فوق مخصصات لا تتسع حال «فوق الميزانية» لا خطأ.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D114
- مرتبط بالسجل: RA-MO-313، RA-MO-314

### REQ-2048: D115، رابط الدعوة أول رابط في الرسالة، والصورة خاصة تُقرأ برمز الدعوة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:113 (D115)
- التاريخ: 2026-11-14
- المتطلب: صورة البطاقة في معاينة الرابط على واتساب؛ رابط الدعوة أول رابط والخريطة بعده؛ الصورة خاصة في التخزين وتُقرأ برمز الدعوة؛ والإرسال من جوال صاحب الخطة واحدة بعد الأخرى.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D116 (لا اعتماد على معاينة الرابط لإظهار الصورة)
- يعدّل: D83
- الملفات: `backend/src/modules/collaboration/internal/invitation-delivery.service.ts`؛ `backend/src/guests/guest-rsvp.service.ts`
- الاختبار: `backend/test/guest-rsvp.test.ts`، `backend/test/invite-delivery.test.ts`
- الدليل: 2026-11-30: B3 نجح («the invitation link comes before every map link in the message»، «the guest page and the crawler read the card photo through the link, never the bucket address»، «a photo that cannot be signed is not offered to the guest's page»).
- البناء: كما قيل فيما بقي ساريًا منه.
- المنطق: الصورة لا تُفتح للعموم، والرابط الميت يرد 204 للمعاينة.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D115

### REQ-2049: D116، المناسبات: كل ضيف مدعو للعرس، ولكل مناسبة ردّ ومرافقون ورقم نسخة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:89 (D116)
- التاريخ: 2026-11-15
- المتطلب: كل ضيف مدعو للعرس تلقائيًا ويُدعى لمناسبات أخرى بردّ ومرافقين لكل واحدة؛ لكل مناسبة رقم نسخة يرتفع حين يتغير اليوم أو الوقت أو المكان أو الخريطة؛ لكل خطة صف عرس دائم؛ كل ردّ يحفظ النسخة التي ردّ عليها؛ وقارئ واحد في الخادم وتوأمه في الجوال يحرسهما ملف سيناريوهات مشترك.
- حالة المتطلب: قائم
- يعدّل: D83 (موقع العرس انتقل من البطاقة إلى صفه)
- الملفات: `backend/src/modules/guests/domain/invitation-card.ts`؛ `backend/prisma/schema/guests.prisma` (`GuestEventInvite`)
- الاختبار: `backend/test/guest-events-d83.test.ts`، `backend/test/guest-invitation-fixtures.test.ts`، `backend/test/guest-rsvp.test.ts`
- الدليل: 2026-11-30: B3 نجح («D116: the owner records a guest's answer to an event, at its version»، «an answer the owner records to the wedding is at the wedding row's version»، «a changed guest still says what they were told»، «a changed occasion is told to the guests who hold the old one, and a confirmation before it asks again»). بندا السجل RA-BE-74 وRA-BE-75 «أُصلحت وتحقق إصلاحها». توأم الجوال لم يُشغَّل اختباره هنا.
- البناء: كما قيل في الخادم.
- المنطق: من أكّد قبل التغيير يُطلب منه التأكيد من جديد، فلا يبقى ردّ على موعد قديم محسوبًا.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D116
- مرتبط بالسجل: RA-BE-74

### REQ-2050: D116، رابط الضيف شخصي ثابت، والقاعدة تحفظ بصمته فقط
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:89 (D116، «الرابط»)
- التاريخ: 2026-11-15
- المتطلب: الرابط يُشتق في الخادم من سرّ ورقم الضيف ورقم نسخة، والقاعدة تحفظ بصمته؛ والقديم يبقى يفتح حتى يطلب صاحب الخطة «رابط جديد».
- حالة المتطلب: قائم
- الملفات: `backend/src/guests/guest-rsvp.service.ts`
- الاختبار: `backend/test/guest-rsvp.test.ts`، `backend/test/invite-delivery.test.ts`
- الدليل: 2026-11-30: B3 نجح («D116: the link is the same on every send; replacing it is what retires the old one»، «the stable link is the guest's and its version's alone»، «the last random link sent before stable links keeps opening until the link is replaced»، «only the hash is kept, and nothing is sent yet»).
- البناء: كما قيل.
- المنطق: سليم؛ وتسريب الرابط يكشف ردود ذلك الضيف وحده حتى يُستبدل.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D116

### REQ-2051: D116، سجل الإرسال، و«وصلته» من الإرسال المؤكد وحده، و«فتح الرابط» بعد رسم الصفحة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:89 (D116، «السجل»)
- التاريخ: 2026-11-15
- المتطلب: كل إرسال سطر؛ «وصلته» من الإرسال الذي أكّده صاحب الخطة وحده؛ و«فتح الرابط» تسجله الصفحة بعد أن تُرسم للزائر، لا طلب الصفحة ولا معاينة واتساب.
- حالة المتطلب: قائم
- الملفات: `backend/src/guests/guest-rsvp.service.ts`؛ `deploy/public-site/invite.js`
- الاختبار: `backend/test/guest-rsvp.test.ts`؛ `deploy/public-site/rsvp-page.test.mjs`
- الدليل: 2026-11-30: B3 نجح («D116: a send counts only once the person says it was sent»، «only whoever may send to the guest settles their send»، «the page drawn in a browser marks the link opened, once; the head a crawler reads does not»)، وP1 نجح 24 من 24. RA-BE-75 «أُصلحت وتحقق إصلاحها».
- البناء: كما قيل.
- المنطق: سليم.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D116
- مرتبط بالسجل: RA-BE-75

### REQ-2052: D116، الإرسال على خطوتين من واتساب صاحب الخطة، والنص من الخادم وحده، والبطاقة بثلاث صور
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:89 (D116، «الإرسال» و«البطاقة»)
- التاريخ: 2026-11-15
- المتطلب: النص برابط واتساب الرسمي إلى رقم الضيف ورابط الرد أوله، ثم صورة البطاقة بمشاركة أندرويد، ثم «أرسلتها؟»؛ النص يكتبه الخادم وحده والجوال يعاين بتوأم؛ البطاقة جاهزة كاملة بلا قص أو صورة داخل تصميم أعرست أو بلا صورة؛ ولا مجموعات ولا إرسال تلقائي.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/guests/domain/invitation-card.ts`؛ `mobile/lib/features/guests/` (الإرسال والمعاينة)
- الاختبار: `backend/test/guest-rsvp.test.ts`؛ اختبارات الجوال للإرسال لم تُشغَّل
- الدليل: 2026-11-30: B3 نجح («D116: the card says what its picture is, a photo drawn in or a ready card shown whole»، «D116: a text too long for WhatsApp drops its map links, and says they are behind the link»، «an invitation of its own for one occasion names that occasion»). الخطوتان على الجوال لم تُشغَّلا.
- البناء: جزء الخادم كما قيل؛ جزء الجوال لم يُقرأ سطرًا بسطر.
- المنطق: المشاركة على أندرويد وآيفون لم تُجرَّب على جهاز (REQ-0087 قائم).
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D116

### REQ-2053: D117، شريط التنقل السفلي بلغة التطبيق
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:90 (D117)
- التاريخ: 2026-11-18
- المتطلب: ورقة بيضاء بزوايا 24 من فوق وظل خفيف، والمختار بتعبئة لون الخطة وكلام أبيض؛ كل التبويبات بعرض واحد (أيقونة 20 فوق اسم 12)، و56 للتبويب؛ شريط واحد للعرسان والمشارك والمزود؛ يُراجع بعين رشاد.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/shell/widgets/aarast_plan_chrome.dart:21-110`؛ `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:106` (`md = 20`)، `:139` (`navigationTab = field = 56`)؛ `mobile/lib/features/provider_portal/widgets/provider_portal_bottom_nav.dart:27`
- الاختبار: `mobile/test/features/shell/aarast_plan_chrome_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30. القراءة: الشريط حدّ شعري (`Border.all`) بلا ظل.
- البناء: كما قيل إلا «ظل خفيف»: لا ظل في الكود (والتعليق يقول «a hairline edge»)، وهذا يوافق D3.
- المنطق: المراجعة بعين رشاد على جواله لم تُسجَّل.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D117

### REQ-2054: D118، طبقة المقاسات في نظام التصميم، واختبار يمنع المقاس المكتوب باليد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:91 (D118)
- التاريخ: 2026-11-18
- المتطلب: كل مقاس من `aarast_v3_foundations.dart`؛ حقل واحد بارتفاع 56 والمبلغ 64؛ علامات 32 و40 و56 و72؛ صور بنسب؛ تسعة أدوار للخط؛ عرض 560 و400؛ واختبار `aarast_size_ratchet_test.dart` يفشل على أي مقاس مكتوب باليد.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:116-149` (`field = 56`، `fieldAmount = 64`)، `:287` (560)، `:290` (400)
- الاختبار: `mobile/test/core/widgets/aarast_size_ratchet_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30. `AuthTextField` غير موجود في `mobile/lib` (بحث 2026-11-30).
- البناء: كما قيل في الثوابت والترس.
- المنطق: المراجعة بعين رشاد لم تُسجَّل.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D118

### REQ-2055: D119، حجم خط الجوال يُؤخذ نصفه بحد 1.15، و«خط كبير» حتى 1.3
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:92 (D119)
- التاريخ: 2026-11-18
- المتطلب: التطبيق يأخذ نصف زيادة الجوال فوق العادي بحد 1.15؛ «خط كبير» يزيد درجة حتى 1.3؛ والأصغر من العادي كما هو.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D126 (فوق 1.5 يُمرَّر حجم النظام كما هو)
- يعدّل: D30
- الملفات: `mobile/lib/core/preferences/device_preferences.dart:33-71` (`textScalerFor`)
- الاختبار: `mobile/test/core/preferences/device_preferences_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30.
- البناء: كما قيل (`:66-70`).
- المنطق: مستخدم جواله على 1.4 يرى 1.15 فقط، أي يُصغَّر خطه عن اختياره لحل مشكلة الحجم.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D119
- يتعارض مع: REQ-0056 («ولا تُحل مشكلة الحجم بتصغير الخط»)؛ D119 يأخذ نصف حجم خط الجوال لأن الكروت انتفخت.

### REQ-2056: D120، «استكشف» مرحلي: الاتجاه يتبع العدد، والمزود صف
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:93 (D120)
- التاريخ: 2026-11-19
- المتطلب: أثناء تصفح الدليل كله كل نوع قسم بترتيب الكتالوج: نوع فيه أكثر من خمسة مزودين صف بالعرض، وأقل منه قائمة قصيرة (ثلاثة و«الكل»)، «وإلا صار صف بكرت واحد»؛ والمزود في القائمة صف بصورة مربعة 72.
- حالة المتطلب: قائم
- يعدّل: ما قرره رشاد 2026-11-18 (صف لكل نوع فيه مزودان)
- الملفات: `mobile/lib/features/marketplace/screens/provider_marketplace_screen.results.dart:127-130` (كل قسم `_Shelf`)، `:347-420` (`_Shelf` بالعرض دائمًا)؛ `mobile/lib/features/marketplace/models/provider_shelves.dart` (`providerShelfLimit = 8`)
- الاختبار: `mobile/test/features/marketplace/directory_answer_test.dart` (تشغيل 12أ؛ لا يفحص قاعدة العدد)
- الدليل: قراءة 2026-11-30: حين يُعرض الدليل كله يُرسم كل قسم رفًّا أفقيًا أيًّا كان عدده، ولا مسار لقائمة الثلاثة. الرفوف جاءت من `REFINEMENT_SPEC.md` 2.7 (D131)، وD131 يقول «الشكل ينتظر اعتماد رشاد»، وD134 يقول إن المزودين ينتظرون قراره.
- البناء: لا كما قيل؛ قسم بمزود واحد صار رفًّا بكرت واحد، وهو ما رفضه D120 نصًّا.
- المنطق: لا قرار مسجل يعدّل D120، والشكل الحالي ينتظر الاعتماد.
- الحكم: لا يعمل
- المرحلة: P-UX
- القرار: D120
- نتيجة جديدة: NEW-751

### REQ-2057: D121، «أهلًا فيك» كما كانت قبل 2026-11-22
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:94 (D121)
- التاريخ: 2026-11-23
- المتطلب: شريط السماء المرسوم فوق، والأبواب بطاقات بيضاء على `canvas`، والدخول تحت؛ وصورة الألعاب النارية في الفتح وصورة العروسة في «أنت العريس ولا العروسة؟».
- حالة المتطلب: قائم
- يعدّل: قرار 2026-11-22 وتعديله الأول (يلغيهما)
- الملفات: `mobile/lib/features/welcome_gateway/`؛ `mobile/assets/images/journey/celebration_sky.jpg`
- الاختبار: لا اختبار شغّلته؛ شكل
- الدليل: قراءة 2026-11-30: صورة الألعاب النارية موجودة (`aarast_journey_art.dart:230`). STATUS يذكر صور شاشة البداية الثلاث بين ما ينتظر رشاد (مصدرها).
- البناء: لم يُتحقق منه بالصور.
- المنطق: لا يُحكم على الشكل من الكود.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D121

### REQ-2058: D122، الفتح بليل `#0E2A33`، والألعاب النارية في أول فتح فقط
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:95 (D122)
- التاريخ: 2026-11-23
- المتطلب: شاشة النظام والنافذة خلف التطبيق بلون الليل، والألعاب النارية ترحيب أول فتح على الجوال فقط، وكل فتح بعده يدخل مباشرة؛ وانتظار التحقق في ليل الفتح يقول ما يجري بعد ثانية فقط.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D123 («ع» صارت الاسم كاملًا)
- يعدّل: D0 (في الفتح وحده)
- الملفات: `mobile/android/app/src/main/res/values/colors.xml` (`splash_color`)؛ `mobile/lib/features/auth/screens/splash_screen.dart:17-48`؛ `mobile/lib/app.dart:534-541` (`_OpeningWait.quiet = 1000ms`)
- الاختبار: `mobile/test/core/config/native_brand_assets_test.dart:91` (تشغيل 12أ)؛ `mobile/test/features/auth/opening_first_launch_test.dart` (لم يُشغَّل)
- الدليل: `native_brand_assets_test.dart` نجح في تشغيل 12أ في 2026-11-30 ويفحص `#0E2A33`. «أول فتح فقط» لم يُشغَّل اختباره.
- البناء: كما قيل بالقراءة.
- المنطق: STATUS يسجل شريطًا فاتحًا فوق السماء على المحاكي (UI-06 في السجل).
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D122
- مرتبط بالسجل: UI-06

### REQ-2059: D122، الحساب المعروف يُفتح فورًا، ورفض الخادم (401) وحده ينهي الجلسة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:95 (D122)
- التاريخ: 2026-11-23
- المتطلب: الحساب المعروف على الجوال يُفتح فورًا وجواب الخادم يتبعه، ورفضه (401) وحده ينهي الجلسة.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/auth/providers/auth_controller.session.dart:77-98`، `:141-144`
- الاختبار: اختبارات `auth_controller` لم تُشغَّل
- الدليل: قراءة 2026-11-30: انقطاع الشبكة و5xx و429 و408 تُبقي الحساب على آخر قراءة، و401 وحده ينهي الجلسة.
- البناء: كما قيل بالقراءة.
- المنطق: سليم مع العمل بلا اتصال (ما لم يُرسل لا يُمسح بخطأ مؤقت).
- الحكم: لم يُتحقق منه
- المرحلة: P-MOB
- القرار: D122

### REQ-2060: D123، شاشة النظام اسم «اعّرست» كاملًا على ليل الفتح
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:96 (D123)
- التاريخ: 2026-11-23
- المتطلب: أبيض بنقطة الزعفران بحجم `AarastV3Icon.feature` في مركز الشاشة على أندرويد 12+ وما قبله وآيفون؛ والصفحة بعدها ترسمه في المكان نفسه؛ والأيقونة لم تتغير.
- حالة المتطلب: قائم
- يعدّل: D122
- الملفات: `mobile/lib/core/experience_v3/aarast_journey.dart:1715` (`JourneyLaunchMark`)؛ `mobile/lib/features/auth/screens/splash_screen.dart:48`
- الاختبار: `mobile/test/core/config/native_brand_assets_test.dart:39`، `:76` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30، ويفحص الاسم على ليل الفتح في ملفات أندرويد.
- البناء: كما قيل في الملفات الأصلية. آيفون لم يُفحص.
- المنطق: الانتقال من شاشة النظام إلى الصفحة لا يُرى إلا على جهاز.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D123

### REQ-2061: D124، رشاد فوّض أسئلة الجولتين برأي المنفّذ المكتوب
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:97 (D124)
- التاريخ: 2026-11-24
- المتطلب: الأسئلة من Q-33 إلى Q-49 (ثم Q-52) تُحسم بخيار «رأيي» المكتوب، وكل ما يقابلها من بنود RA يُصلح عليه؛ ولا يشمل الدمج في `main` والدعم والكيان القانوني والقانون الحاكم والنطاق والنشر والتجربة على جوال حقيقي.
- حالة المتطلب: قائم
- الملفات: `docs/archive/DESIGN_STATUS.md` (الأسطر 84 إلى 115)
- الاختبار: لا اختبار؛ تفويض
- الدليل: قراءة 2026-11-30: الأسئلة Q-33 إلى Q-52 محسومة في الأرشيف، وبنود RA المقابلة في السجل (منها RA-AD-22 وRA-MO-338 وRA-BE-155). `STATUS.md` يقول إن `main` دُمج فيه فرع التدقيق «بتفويضه» بعد 2026-11-28 («انت المسئول على المشروع بالكامل»)، ولا سطر في `DECISIONS.md` يرفع استثناء الدمج من D124 ومن قرار 2026-11-27.
- البناء: لا سلوك في الكود. لكل سؤال من Q-33 إلى Q-52 بنده: REQ-2124 إلى REQ-2141، وQ-35 في REQ-2088، وQ-49 في REQ-2063.
- المنطق: سجل القرارات لا يقول من أذن بدمج 2026-11-29.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC
- القرار: D124
- مرتبط بالسجل: RA-AD-22، RA-MO-338

### REQ-2062: D125، أول كلمة مرور تحتاج رمزًا للرقم الحالي
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:98 (D125)
- التاريخ: 2026-11-24
- المتطلب: إضافة أول كلمة مرور تحتاج رمزًا للرقم الحالي، حتى لا يُتجاوز إصلاح تغيير الرقم (RA-BE-141).
- حالة المتطلب: قائم
- يعدّل: D76 («إضافة أول كلمة مرور تكفيها جلسة قائمة»)
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts`
- الاختبار: `backend/test/auth-app-password-phone-proof.test.ts`
- الدليل: 2026-11-30: B3 نجح («a first password needs the code sent to the account's current number»، «a first password signs no phone out and releases no push registration»، «an admin session cannot set the application password»).
- البناء: كما قيل.
- المنطق: سليم. D76 لم يُعلَّم في سجل القرارات بأنه عُدّل.
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D125

### REQ-2063: D126 (Q-49)، فوق 1.5 يُمرَّر خط النظام كما هو، ولونان بحساب WCAG
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:99 (D126)
- التاريخ: 2026-11-24
- المتطلب: فوق تكبير 1.5 يُمرَّر `TextScaler` النظام كما هو بلا «خط كبير»؛ و`textFaint` إلى `#66726F` (4.5:1) و`fieldEdge` `#838E8B` (3:1).
- حالة المتطلب: قائم
- يعدّل: D119 (فوق 1.5)
- الملفات: `mobile/lib/core/preferences/device_preferences.dart:50-65`؛ `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:21`، `:27`
- الاختبار: `mobile/test/core/preferences/device_preferences_test.dart`، `mobile/test/core/theme/accessibility_contrast_test.dart` (تشغيل 12أ)
- الدليل: الملفان نجحا في تشغيل 12أ في 2026-11-30، والقيمتان في الكود كما في القرار.
- البناء: كما قيل.
- المنطق: الحد قفزة: جوال على 1.5 يرى 1.15، وعلى 1.51 يرى 1.51. ضعيف البصر بين 1.15 و1.5 يُصغَّر خطه.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D126
- يتعارض مع: REQ-0056 (عبر D119 الذي يبقى ساريًا حتى 1.5)

## القرار D127 وأسئلة نقد التجربة بأربعة مستخدمين، ثم D128

المصدر نص D127 في `docs/project/DECISIONS.md:100`، والأسئلة بنصها في `docs/archive/DESIGN_STATUS.md` (الأسطر 130 إلى 151)، وما نُفّذ في `docs/archive/RELEASE_AUDIT.md` (القسم 1.6).

### REQ-2064: D127، ثلاثة أجوبة من رشاد، والباقي برأي المنفّذ، وثلاثة تنتظر معلومة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:100 (D127)
- التاريخ: 2026-11-25
- المتطلب: Q-54 وQ-55 وQ-57 بخيار رشاد، وبقية الأسئلة من Q-53 إلى Q-74 برأي المنفّذ المكتوب، وQ-61 وQ-63 وQ-68 تنتظر معلومة من رشاد.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D128 (أجوبة Q-61 وQ-63 وQ-68)، وD135 (سطر Q-54 خرج من الرئيسية)
- الملفات: انظر البنود REQ-2065 إلى REQ-2086
- الاختبار: انظر البنود
- الدليل: من البنود الاثنين والعشرين: ثمانية عشر «يعمل ومثبت» (منها Q-54 بعد تعديل D135)، واثنان «جزئي» (Q-55 وQ-61)، واثنان «لم يُتحقق منه» (Q-63 وQ-68).
- البناء: كل الأسئلة نُفّذت كما قيل، عدا ما يذكره كل بند.
- المنطق: Q-59 يخالف REQ-0045 (انظر REQ-2071)، وسباق طلب الحجز بعد Q-55 بلا اختبار (TEST-08).
- الحكم: جزئي
- المرحلة: P-REVIEW
- القرار: D127
- مرتبط بالسجل: TEST-08

### REQ-2065: D127 (Q-53)، تعريف واحد للرقم الكبير في كرت المال، و«منها المهر X» تحته
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-53)؛ docs/archive/DESIGN_STATUS.md:130
- التاريخ: 2026-11-25
- المتطلب: الرقم الكبير في كرت المال بالرئيسية له تعريف واحد (ما على صاحب الخطة، المهر معه)، ويُكتب «منها المهر X» تحته إن كان فيه.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:195-212`
- الاختبار: `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart`، `bride_home_test.dart`، `mobile/test/features/home/local_guest_dashboard_test.dart` (تشغيل 12أ)
- الدليل: الملفات الثلاثة نجحت في تشغيل 12أ في 2026-11-30. «منها المهر» يقرأ `outstanding.ownerMahr` من الخادم (MONEY-03، «أُصلحت وتحقق إصلاحها»).
- البناء: كما قيل.
- المنطق: لا يكون «منها المهر» أكبر من الرقم بعد D140.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D127
- مرتبط بالسجل: MONEY-03

### REQ-2066: D127 (Q-54)، سطر «اتفقت على» يقول «منها المهر X، برّا الميزانية»
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-54، اختيار رشاد)؛ docs/archive/DESIGN_STATUS.md:131
- التاريخ: 2026-11-25
- المتطلب: في كرت المال بالرئيسية، سطر «اتفقت على» يقول «منها المهر X، برّا الميزانية» حين لا تشمله الميزانية.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D135 (السطر خرج من الرئيسية وبقي في تبويب المال)
- يعدّل: قرار 2026-11-17 في هذا السطر
- الملفات: `mobile/lib/features/finance/widgets/money_budget_words.dart:41-45` (الملاحظة «منها المهر X، خارج الميزانية»)؛ `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:292` (الرئيسية تأخذ أول خانتين بلا ملاحظة)
- الاختبار: `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart` (تشغيل 12أ)
- الدليل: قراءة 2026-11-30: الملاحظة تُكتب في تبويب المال، والرئيسية لا ترسمها. الكلمة «خارج الميزانية» لا «برّا الميزانية» (ترحيل D129 وD138).
- البناء: كما عدّله D135.
- المنطق: `STATUS.md` يذكر السطر بين ما ينتظر نظرة رشاد («يُرجَع إن أراده»).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2067: D127 (Q-55)، اختيار العرض لا يسجّل شيئًا في المال، والاتفاق مع طلب الحجز
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-55، اختيار رشاد)؛ docs/archive/DESIGN_STATUS.md:132
- التاريخ: 2026-11-25
- المتطلب: اختيار العرض لا يسجّل شيئًا في المال، والاتفاق ينشأ حين يُطلب الحجز.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/bookings.service.ts:173-198`
- الاختبار: `backend/test/bookings-service.test.ts`
- الدليل: 2026-11-30: B2 نجح («Q-55: asking for the booking writes the offer's agreement in the money, once»، «Q-55: an agreement an older acceptance already wrote is left as it is»). بند السجل TEST-08 «مفتوحة ومؤكدة»: لا اختبار لطلبَي حجز متزامنين بعد نقل إنشاء الاتفاق.
- البناء: كما قيل.
- المنطق: «once» مثبت لطلبين متتاليين لا متزامنين؛ السباق لم يُفحص.
- الحكم: جزئي
- المرحلة: P-TEST
- القرار: D127
- مرتبط بالسجل: TEST-08، MONEY-02

### REQ-2068: D127 (Q-56)، الإلغاء يسأل عن الاتفاق في نافذته
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-56)؛ docs/archive/DESIGN_STATUS.md:133
- التاريخ: 2026-11-25
- المتطلب: نافذة إلغاء الحجز تسأل: يُشال الاتفاق من المال أو يبقى (دفعة عربون).
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/marketplace/widgets/quote_decision_sheets.dart:97`؛ `mobile/lib/features/marketplace/screens/provider_requests_screen.dart`
- الاختبار: `mobile/test/features/marketplace/provider_requests_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30. الأرشيف: يسأل فقط إن لم تُسجَّل على الاتفاق دفعة.
- البناء: كما قيل.
- المنطق: إعادة طلب الحجز بعد الإلغاء تعيد الاتفاق بدفعاته (D140، MONEY-02).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D127
- مرتبط بالسجل: MONEY-02

### REQ-2069: D127 (Q-57)، رقم العروسة لا يذهب للمزود إلا إن شغّلته
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-57، اختيار رشاد)؛ بند السجل Q-57
- التاريخ: 2026-11-25
- المتطلب: في خطة العروسة رقمها لا يذهب للمزود مع طلب العرض إلا إذا شغّلته؛ خطة العريس كما هي.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/marketplace/screens/quote_request_screen.dart:76-83` (`_shareContact` يعود `!context.journeyProfile.isBride` ما لم تختر)
- الاختبار: `mobile/test/features/marketplace/quote_request_screen_test.dart:135` و`:166` («Q-57: a bride's phone stays with her unless she switches it on»، «Q-57: the bride switches her phone on and it goes»)
- الدليل: بند السجل Q-57، حالته «أُصلحت وتحقق إصلاحها»، أُعيد تشغيل دليله في 2026-11-30 على 05b3ca83c: `evidence/Q-57/` (زرع الافتراض صحيحًا في كل خطة أفشل الاختبارين `+11 -2`، وبعد الإرجاع `+13: All tests passed!`). ومعه REQ-1255 من 12أ. لم أُعد التشغيل في هذه الجولة (فحوص الجوال ممنوعة).
- البناء: كما قيل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-RELEASE
- القرار: D127
- مرتبط بالسجل: Q-57

### REQ-2070: D127 (Q-58)، «الحناء» و«الصبحية» نوعا مناسبة لخطة العروسة
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-58)؛ docs/archive/DESIGN_STATUS.md:135
- التاريخ: 2026-11-25
- المتطلب: «الحناء» و«الصبحية» نوعا مناسبة يُقترحان لخطة العروسة.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/planning/domain/plan-event-rules.ts:16-17`، `:87-107` (`suggestedEventTypes`)؛ `mobile/lib/features/wedding_day/models/plan_event.dart:20`، `:47`
- الاختبار: `backend/test/plan-event-rules.test.ts:43-58`، `backend/test/plan-event-guest-words.test.ts:38`؛ `mobile/test/features/wedding_day/plan_events_test.dart` (تشغيل 12أ)
- الدليل: 2026-11-30: B2 نجح، والاختبار يفحص أن العروسة والمساعد يُقترح لهما النوعان والعريس لا. والملف الجوال نجح في تشغيل 12أ.
- البناء: كما قيل، ويُقترحان لخطة المساعد أيضًا.
- المنطق: سليم.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2071: D127 (Q-59)، ثلاث صور على الأقل مع تقديم المزود
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-59)؛ docs/archive/DESIGN_STATUS.md:136
- التاريخ: 2026-11-25
- المتطلب: المزود يقدّم بثلاث صور عمل على الأقل، ولا يُعتمد ملفه إلا بثلاث صور لم يرفضها الفريق.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/marketplace/public/provider-review.ts:35` (`PROVIDER_PHOTOS_REQUIRED`)؛ `backend/src/provider-dashboard/dto/apply-provider.dto.ts:81`
- الاختبار: `backend/test/provider-lifecycle-review-fixes.test.ts`، `backend/test/provider-portfolio.test.ts`؛ `mobile/test/features/provider_portal/provider_join_test.dart` (تشغيل 12أ)
- الدليل: 2026-11-30: B2 نجح، وفيه ستة اختبارات Q-59 (منها «an application with fewer than three work photos is refused before anything is read or written» و«a profile is approved only with three work photos the team did not refuse»).
- البناء: كما قيل.
- المنطق: الرسالة عربية لأن التطبيق القديم يعرض نص الخادم كما هو.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D127
- يتعارض مع: REQ-0045 («قبل المراجعة: البيانات الأساسية وخدمة واحدة على الأقل بسعرها؛ والصور وباقي الخدمات بعد الاعتماد»)؛ Q-59 قرره المنفّذ بالتفويض ويطلب الصور قبل المراجعة.

### REQ-2072: D127 (Q-60)، «يحتاج تعديل» والإيقاف وقرار الاستلام ونتيجة الصور تصل جوال المزود
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-60)؛ docs/archive/DESIGN_STATUS.md:137
- التاريخ: 2026-11-25
- المتطلب: هذه القرارات تصل جوال المزود إشعارًا.
- حالة المتطلب: قائم
- يعدّل: Q-48 (كانت داخل التطبيق فقط)
- الملفات: `backend/src/push/push-notification.policy.ts:47`
- الاختبار: `backend/test/provider-push.test.ts`
- الدليل: 2026-11-30: B2 نجح («Q-60: the team's answer to a claim and to his photos reaches the phone»، «the lock screen says which decision came, never the name, the reason or a figure»، «the new pushes go on the messages channel and wait out the quiet hours»).
- البناء: كما قيل.
- المنطق: سليم في الخصوصية (بلا أسماء ولا أرقام على شاشة القفل). الوصول إلى جوال حقيقي غير مثبت (REL-16).
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D127

### REQ-2073: D127 (Q-61)، مدة مراجعة المزود
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-61)؛ بند السجل Q-61
- التاريخ: 2026-11-25
- المتطلب: مدة المراجعة التي يُوعد بها المزود (تنتظر معلومة من رشاد؛ أجاب D128: لا عدد أيام، والنص «نراجع طلبك ونبلغك فور اعتماده»).
- حالة المتطلب: غير واضح
- الملفات: كما في بند السجل Q-61
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-61: «أُصلحت ولم يكتمل التحقق»؛ التطبيق لا يعد بمدة، والنص ليس نص D128 حرفيًا، ولا اختبار. لم يُعَد فحصه هنا.
- البناء: المعنى كما قيل، والنص غيره.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D127
- مرتبط بالسجل: Q-61

### REQ-2074: D127 (Q-62)، العرض المرسل يثبت سعره، والسعر العام يتغير فورًا
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-62، «يبقى»)؛ docs/archive/DESIGN_STATUS.md:139
- التاريخ: 2026-11-25
- المتطلب: يبقى كما هو: العرض المرسل يحمل سعره، والسعر العام والباقات تتغير فورًا.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/marketplace.prisma:329` (`amount` على العرض نفسه)
- الاختبار: لا اختبار يسمّيه؛ قراءة المخطط
- الدليل: قراءة 2026-11-30: مبلغ العرض عمود في صف العرض، لا يُقرأ من سعر الخدمة.
- البناء: كما قيل.
- المنطق: المزود يرفع سعره العام بعد أن رأته العروسة، ولا يمس عرضًا أُرسل.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2075: D127 (Q-63)، ريال صنعاء أم عدن
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-63)؛ بند السجل Q-63
- التاريخ: 2026-11-25
- المتطلب: العملة ريال صنعاء أم عدن (تنتظر معلومة من رشاد؛ أجاب D128: ريال صنعاء).
- حالة المتطلب: غير واضح
- الملفات: كما في بند السجل Q-63
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-63: «قرار ينتظر الاعتماد»؛ رمز واحد «ر.ي» ولا نص يقول «صنعاء». لم يُعَد فحصه هنا.
- البناء: لا شيء يُبنى قبل قرار ما يُعرض.
- المنطق: كما في بند السجل.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC
- القرار: D127
- مرتبط بالسجل: Q-63

### REQ-2076: D127 (Q-64)، فترات تقويم المزود و«حجز من برا» بعد النسخة الأولى
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-64)؛ docs/archive/DESIGN_STATUS.md:141
- التاريخ: 2026-11-25
- المتطلب: لا فترات (المقيل والسمرة) ولا «حجز من برا» في تقويم المزود في النسخة الأولى.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/marketplace.prisma:459-467` (`ProviderBlockedDate`: يوم فقط، بلا فترة ولا مصدر)
- الاختبار: لا اختبار؛ قراءة المخطط
- الدليل: قراءة 2026-11-30: اليوم المغلق يوم كامل بلا فترة.
- البناء: كما قيل (غير مبني).
- المنطق: سليم مع REQ-0044 (بلا فترات في النسخة الأولى).
- الحكم: يعمل ومثبت
- المرحلة: P-DEC
- القرار: D127

### REQ-2077: D127 (Q-65)، طلب الحجز يحتاج صلاحية المال
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-65)؛ بند السجل Q-65
- التاريخ: 2026-11-25
- المتطلب: المساعد بلا صلاحية مال لا يطلب حجزًا.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل Q-65
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-65: «أُصلحت وتحقق إصلاحها» (زرع خطأ أفشل الاختبار). ومعه REQ-1256 من 12أ. وفي B2 اليوم نجح «Q-65: a member without the money right cannot ask for the booking».
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-REVIEW
- القرار: D127
- مرتبط بالسجل: Q-65

### REQ-2078: D127 (Q-66)، سطر المال في رئيسية المشارك يبقى للشريك وحده
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-66، «يبقى»)؛ docs/archive/DESIGN_STATUS.md:143
- التاريخ: 2026-11-25
- المتطلب: سطر المال في رئيسية المشارك للشريك وحده، لا لكل من يرى المال.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/screens/participant_home_screen.dart:254-255`، `:483`
- الاختبار: `mobile/test/features/shell/participant_shell_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30.
- البناء: كما قيل (`partner = role == 'GROOM' || role == 'BRIDE'`).
- المنطق: `STATUS.md` يذكره بين ما ينتظر رشاد («رأي المنفّذ أن يبقى للشريك وحده»).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2079: D127 (Q-67)، الجنس يُحفظ مع المشارك
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-67)؛ docs/archive/DESIGN_STATUS.md:144
- التاريخ: 2026-11-25
- المتطلب: جنس المشارك يُحفظ ويُسأل عند الإضافة، والسجل يتبعه.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/collaboration/api/dto/create-plan-invite.dto.ts:41`
- الاختبار: `backend/test/sharing-membership-journey.test.ts`، `backend/test/sharing-permission-ceiling.test.ts`؛ `mobile/test/features/sharing/participant_gender_test.dart` (تشغيل 12أ)
- الدليل: 2026-11-30: B2 نجح، وفيه أربعة اختبارات Q-67 (منها «the gender the owner gives a participant is kept on the invite and the member» و«an app from before sends no gender, and the participant has none»). والملف الجوال نجح في تشغيل 12أ.
- البناء: كما قيل.
- المنطق: الجنس اختياري؛ مشارك بلا جنس يُخاطب بالصيغة الافتراضية.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2080: D127 (Q-68)، نطاق باسم التطبيق
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-68)؛ بند السجل Q-68
- التاريخ: 2026-11-25
- المتطلب: رابط الدعوة على نطاق باسم التطبيق، ونص الرسالة يذكر الدور (تنتظر معلومة من رشاد؛ أجاب D128: لا نطاق بعد).
- حالة المتطلب: غير واضح
- الملفات: كما في بند السجل Q-68
- الاختبار: كما في بند السجل
- الدليل: بند السجل Q-68: «متطلب خارجي»؛ الرابط على نطاق آخر. لم يُعَد فحصه هنا.
- البناء: ينتظر النطاق.
- المنطق: كما في بند السجل.
- الحكم: لم يُتحقق منه
- المرحلة: P-RELEASE
- القرار: D127
- مرتبط بالسجل: Q-68، REL-02

### REQ-2081: D127 (Q-69)، صفحة الدعوة تقول لمستخدم آيفون إن التطبيق لأندرويد الآن
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-69)؛ docs/archive/DESIGN_STATUS.md:146
- التاريخ: 2026-11-25
- المتطلب: صفحة الدعوة تقول لمستخدم الآيفون إن التطبيق لأندرويد الآن.
- حالة المتطلب: قائم
- الملفات: `deploy/public-site/invite.js:15`؛ `deploy/public-site/invite.html` (`iphone-note`)
- الاختبار: `deploy/public-site/public-site.test.mjs:124`
- الدليل: 2026-11-30: P1 نجح 24 من 24.
- البناء: كما قيل، بلا قائمة انتظار ولا موعد (رأي المنفّذ في الأرشيف اقترح حفظ الرقم، والقرار لم يطلبه).
- المنطق: صيغة بلا جنس (RA-OP-31).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2082: D127 (Q-70)، «افتحه» للتغيير المرفوض في المزامنة
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-70)؛ docs/archive/DESIGN_STATUS.md:147
- التاريخ: 2026-11-25
- المتطلب: التغيير المرفوض يفتح عنصره ليُصلح ويُرسل، لا الحذف وحده.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/offline/offline_status_widgets.dart:443`
- الاختبار: `mobile/test/core/offline/offline_status_widgets_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30. الأرشيف: يفتح المهمة والضيف والاتفاق والدفعة.
- البناء: كما قيل للأنواع الأربعة؛ والسجل يقول إن 9 من 16 نوع تغيير بلا اسم (MOB-16).
- المنطق: ما ليس له شاشة يبقى بالحذف وحده.
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D127
- مرتبط بالسجل: MOB-16

### REQ-2083: D127 (Q-71)، دمج خطة الجوال في خطة الحساب بعد النسخة الأولى
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-71)؛ docs/archive/DESIGN_STATUS.md:148
- التاريخ: 2026-11-25
- المتطلب: لا خيار «ادمجها في خطتي» في النسخة الأولى.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/onboarding/screens/local_plan_migration_screen.dart`
- الاختبار: لا اختبار؛ بحث
- الدليل: بحث 2026-11-30 عن «ادمجها» في `mobile/lib`: صفر.
- البناء: كما قيل (غير مبني).
- المنطق: سليم.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC
- القرار: D127

### REQ-2084: D127 (Q-72)، البند الذي له مخصص يقول المخصص وحده
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-72)؛ docs/archive/DESIGN_STATUS.md:149
- التاريخ: 2026-11-25
- المتطلب: «المخصص» وحده، ويختفي «حط تقدير» ما دام موجودًا.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/finance/screens/budget_category_details_screen.item.dart:39`
- الاختبار: `mobile/test/features/finance/money_items_tab_test.dart:511` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30 («a share of the budget: said alone, no estimate offered»).
- البناء: كما قيل، إلا أن تقديرًا كتبه صاحبه يبقى ظاهرًا مع المخصص (قرار المنفّذ: منه تُحسب التكلفة المتوقعة وتنبيه التجاوز، D109).
- المنطق: الاستثناء أصح من نص السؤال: إخفاؤه كان يترك تنبيهًا محسوبًا من رقم لا تعرضه الشاشة.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2085: D127 (Q-73)، غير الموثّق بعد الموثّق في نتائج المزودين
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-73)؛ docs/archive/DESIGN_STATUS.md:150
- التاريخ: 2026-11-25
- المتطلب: المزود غير الموثّق يأتي بعد الموثّق في الترتيب.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/provider-ranking.ts:36`
- الاختبار: `backend/test/provider-availability-ranking.test.ts`
- الدليل: 2026-11-30: B2 نجح («Q-73: unverified providers come after verified ones, each band in today's order»، «Q-73: the list reads verifiedAt, so an unchecked provider ranks below a checked one»).
- البناء: كما قيل.
- المنطق: سليم، والترتيب داخل كل شريحة كما كان.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D127

### REQ-2086: D127 (Q-74)، السعر في عرض المزود يُكتب بفواصل أثناء الكتابة
- الجزء: أسئلة D127
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-74)؛ docs/archive/DESIGN_STATUS.md:151
- التاريخ: 2026-11-25
- المتطلب: تجميع أرقام السعر أثناء الكتابة في عرض المزود («520,000»).
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/provider_portal/screens/provider_offer_screen.dart:219`
- الاختبار: `mobile/test/features/provider_portal/provider_audit_fixes_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30، وبوابة حدود الجوال نجحت في تشغيل 12أ («strict R9 mobile boundary check passed»).
- البناء: كما قيل.
- المنطق: سليم.
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D127

### REQ-2087: D128، أجوبة Q-61 وQ-63 وQ-68
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:101 (D128)
- التاريخ: 2026-11-26
- المتطلب: لا عدد أيام لمراجعة المزود والنص «نراجع طلبك ونبلغك فور اعتماده»؛ ريال صنعاء؛ ولا نطاق باسم التطبيق بعد.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/provider_portal/screens/provider_apply_screen.dart:541`؛ `mobile/lib/features/provider_portal/widgets/provider_join_parts.dart:325`؛ `mobile/lib/core/utils/currency_label.dart:12-32`
- الاختبار: لا اختبار للنص
- الدليل: بنود السجل Q-61 (المعنى بلا مدة، والنص غير نص القرار) وQ-63 (لا نص «صنعاء») وQ-68 (لا نطاق). لم يُعَد فحصها هنا.
- البناء: الجواب الأول بمعناه لا بنصه؛ الثاني والثالث لا يطلبان كودًا.
- المنطق: سليم مع REQ-0041 (ريال صنعاء) وREQ-0045 (لا مدة).
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D128
- مرتبط بالسجل: Q-61، Q-63، Q-68

## القرارات من D129 إلى D141

### REQ-2088: D129 (Q-35)، فصحى مبسطة دافئة من مصدر نصوص واحد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:102 (D129)
- التاريخ: 2026-11-26
- المتطلب: كل نص يقرؤه المستخدم من `lib/l10n/parts/*.arb` في الجوال وفهارس `backend/src/shared-kernel/copy/` في الخادم؛ «الإشعار» لا «التنبيه»؛ أدوات العدد والمال بصيغ العربية الست؛ ترس لا يرجع يعدّ النصوص واللهجة الباقية في الكود؛ ومنع كامل للهجة في `arb`.
- حالة المتطلب: قائم
- يعدّل: Q-35 (صوت اللهجة)، وسطر «لغة» في `DECISIONS.md:44`
- الملفات: `backend/src/shared-kernel/copy/`؛ `mobile/lib/l10n/parts/`؛ `mobile/lib/core/utils/arabic_count.dart:12-58`؛ `docs/project/LANGUAGE.md`
- الاختبار: `backend/test/copy-language.test.ts`؛ `mobile/test/core/copy/one_dialect_test.dart`، `mobile/test/core/copy/one_word_for_one_thing_test.dart` (تشغيل 12أ)
- الدليل: 2026-11-30: B3 نجح («a count agrees with its noun by its last two digits»، «every catalog word keeps the language's rules»، «the Arabic still typed outside the catalog only goes down»)، وملفا الجوال نجحا في تشغيل 12أ. بحث «تنبيه» في نصوص الجوال والخادم واللوحة: صفر. بند السجل MOB-13 «مفتوحة ومؤكدة»: 466 ملفًا في `lib` خارج `l10n` فيها حروف عربية، و41 فقط تستعمل مصدر النصوص.
- البناء: الترس والمنع في `arb` والصيغ الست مبنية؛ «مصدر واحد» غير صحيح بعد (الترحيل «قسمًا بعد قسم» بنص القرار).
- المنطق: الترس يمنع الزيادة ولا يضمن النقص إلى الصفر. ووثيقة `PRODUCT.md` ما زالت تقول «عربي يمني» (DOC-14).
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D129
- مرتبط بالسجل: MOB-13، DOC-14

### REQ-2089: D130، الخطوة التالية إجراء واحد يرتّبه الخادم وحده بسياسة مكتوبة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:103 (D130)
- التاريخ: 2026-11-26
- المتطلب: الخطوة التالية في الرئيسية يرتّبها الخادم وحده بالسياسة المكتوبة في `REFINEMENT_SPEC.md` 2.1، والجوال يعرض.
- حالة المتطلب: قائم
- الملفات: `backend/src/dashboard/dashboard-next-steps.ts`؛ `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_focus.dart:56`
- الاختبار: `backend/test/dashboard-next-step-order.test.ts`، `dashboard-next-step-policy.test.ts`، `dashboard-next-step-service.test.ts`
- الدليل: 2026-11-30: B3 نجح، وفيه «home next step: only the owner records the mahr; the money steps need money rights» و«rules 5 to 7: offers before the setup chain» و«2.1 (2): in the wedding's last week an unconfirmed booking is the next step».
- البناء: كما قيل في الخادم.
- المنطق: الإجراء حسب الصلاحية (المهر لصاحب الخطة، وخطوات المال لمن يديره).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D130

### REQ-2090: D130، هيكل الرئيسية وميزانية مساحتها، و«—» للمجهول
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:103 (D130)
- التاريخ: 2026-11-26
- المتطلب: الهيرو المعتمد وحده بلا صفحات احتفال؛ تحت الخطوة التالية «يحتاج متابعة N»؛ البطاقات الخمس في كل المراحل حسب الصلاحية؛ المجهول «—» لا صفر؛ والمساحة 676 نقطة على 360×800.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D134 (التصورات مرفوضة شكلًا، والرئيسية المعتمدة تبقى؛ منطق الخادم باقٍ)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart:194-197` (حتى ثلاثة بنود بعد الخطوة الأولى)؛ `docs/project/refinement/home-space.md`
- الاختبار: لا اختبار شغّلته
- الدليل: قراءة 2026-11-30: لا «يحتاج متابعة N» في الكود؛ `REFINEMENT_SPEC.md` 2.1 يقول «حتى بندين آخرين»، والكود يرسم حتى ثلاثة. الوثيقتان والكود ثلاثة أشياء مختلفة.
- البناء: الشكل رُفض بـD134، فلا يُحكم عليه بنص D130.
- المنطق: لم يُفحص «—» على الشاشة.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D130
- نتيجة جديدة: NEW-752

### REQ-2091: D131، «متاح» لا تُقال أبدًا، و«مغلق/محجوز يوم عرسك» بدليل فقط
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:104 (D131)
- التاريخ: 2026-11-26
- المتطلب: لا يُقال «متاح» أبدًا؛ «مغلق يوم عرسك» ليوم أغلقه المزود، و«محجوز يوم عرسك» فقط إن حدّد المزود طاقته وامتلأت.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/provider-ranking.ts`؛ `mobile/lib/features/marketplace/`
- الاختبار: `backend/test/provider-availability-ranking.test.ts`
- الدليل: 2026-11-30: B2 نجح (الملف كله). بحث «متاح» صفةً للتوفر في كود السوق: صفر (رسالة خطأ واحدة «هذه الخدمة غير متاحة»).
- البناء: كما قيل.
- المنطق: سليم مع REQ-0093 (غياب الحجز ليس دليل توفر).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D131

### REQ-2092: D131، «الأنسب» معرّف، والسعر وترتيبه داخل القسم المختار، وأربعة قرارات تنتظر
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:104 (D131)
- التاريخ: 2026-11-26
- المتطلب: «الأنسب» معرّف في `PROVIDER_RANKING.md`، والسعر وترتيبه داخل القسم المختار؛ الشكل ينتظر الاعتماد؛ وأربعة قرارات تنتظر رشاد (الطاقة اليومية، ووحدة السعر، و«مميز» إلى «إعلان»، وسعة القاعة).
- حالة المتطلب: غير واضح
- الملفات: `docs/project/PROVIDER_RANKING.md`؛ `backend/src/marketplace/provider-ranking.ts`
- الاختبار: `backend/test/provider-availability-ranking.test.ts`
- الدليل: 2026-11-30: B2 نجح، وفيه ««الأقل سعرًا» orders by his lowest rial price, the unpriced after, unclaimed last». `STATUS.md` (ينتظر رشاد، البند 6) يذكر القرارات الأربعة.
- البناء: الترتيب كما قيل؛ الباقي ينتظر.
- المنطق: الشكل الحالي يخالف D120 (REQ-2056).
- الحكم: جزئي
- المرحلة: P-DEC
- القرار: D131

### REQ-2093: D132، حالات إرسال الإشعارات الصادقة في الخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:105 (D132)
- التاريخ: 2026-11-26
- المتطلب: لا يُسجَّل «أُرسل» وFirebase معطل؛ أخبار أسبوع العرس العاجلة تتجاوز ساعات الليل؛ ردود الضيوف إشعار واحد كل 3 ساعات على الأكثر؛ وما يغطيه كل مفتاح من قاعدة الخادم نفسها.
- حالة المتطلب: قائم
- الملفات: `backend/src/push/push-notification.policy.ts`
- الاختبار: `backend/test/push-notifications.test.ts`، `backend/test/notification-push-state.test.ts`، `backend/test/quiet-hours.test.ts`، `backend/test/b4-notifications.test.ts`
- الدليل: 2026-11-30: B3 نجح («a server without Firebase records DISABLED instead of finishing as if sent»، «Firebase's acceptance is recorded as ACCEPTED with the count of phones, never as delivered»، «the wedding week's urgent news comes through the night: 8 days before held, 7 through»، «the guests' replies push at most once every three hours per plan»).
- البناء: كما قيل.
- المنطق: «قُبل» لا يُقال «وصل»، وهذا صادق.
- الحكم: يعمل ومثبت
- المرحلة: P-OPS
- القرار: D132

### REQ-2094: D132، الجوال: سؤال الإذن في أندرويد 13+، وسبع حالات، ولا نجاح قبل جوالين حقيقيين
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:105 (D132)
- التاريخ: 2026-11-26
- المتطلب: سؤال الإذن يعمل في أندرويد 13 فما فوق؛ حال الجوال سبع حالات منها القناة المقفلة و«لم يكتمل الربط»؛ ولا يُعلن النجاح قبل وصول الإشعار إلى جوالين حقيقيين.
- حالة المتطلب: قائم
- الملفات: `mobile/android/app/src/main/AndroidManifest.xml:4` (`POST_NOTIFICATIONS`)؛ `mobile/lib/core/push/push_notifications_controller.dart:36-58` (`PushPhoneState`: سبع قيم)
- الاختبار: لا اختبار جوال شغّلته
- الدليل: قراءة 2026-11-30: الإذن في البيان والحالات السبع موجودة. `STATUS.md`: «لم يثبت ... وصول الإشعارات عبر Firebase»، والجوالان غير موصولين منذ 2026-11-25.
- البناء: كما قيل بالقراءة.
- المنطق: شرط القرار نفسه (جوالان حقيقيان) لم يتحقق، فلا يصح القول إنها تعمل.
- الحكم: لم يُتحقق منه
- المرحلة: P-RELEASE
- القرار: D132
- مرتبط بالسجل: REL-16

### REQ-2095: D133، المرجع التنافسي، ولا إعادة تصميم ثالثة، والتصورات في `refs/proposals`
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:106 (D133)
- التاريخ: 2026-11-26
- المتطلب: دراسة التطبيقات العشرة محفوظة في `docs/project/research/competitive/`؛ يُحفظ الشكل المعتمد ويُضاف المنطق الصحيح وحده؛ كل تغيير بصورة مقارنة وقياس؛ والتصورات السابقة في `refs/proposals/*` لا في فروع.
- حالة المتطلب: قائم
- الملفات: `docs/project/research/competitive/apps/` (10)؛ `refs/proposals/` (5 مراجع)؛ `AGENTS.md` (قسم «Screens»)
- الاختبار: لا اختبار؛ أمر بحث
- الدليل: 2026-11-30: `git for-each-ref refs/proposals` يرد خمسة (home-D130، providers-D131، settings-D132، working-2026-11-26، working-2026-11-27)، والمجلد فيه عشرة تطبيقات.
- البناء: كما قيل.
- المنطق: صورة المقارنة لكل تغيير قاعدة عمل لا تُفحص من الكود.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D133

### REQ-2096: D134، الرئيسية المعتمدة تبقى كلها، وأسبوع العرس بطاقة وشاشة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:112 (D134)
- التاريخ: 2026-11-27
- المتطلب: تصورات الرئيسية الأربعة مرفوضة؛ أسبوع العرس بطاقة نحيفة تحت «الخطوة الجاية» من أول ما يتحدد التاريخ، تفتح شاشة «أسبوع العرس» برأسها صورة الألعاب النارية الحقيقية (`celebration_sky.jpg`)؛ سطر Q-20 انتقل إلى شاشة الأسبوع؛ والأرقام من أداة المبالغ المشتركة.
- حالة المتطلب: قائم
- يعدّل: D130 (في الشكل)، وQ-20 في D112 (مكان السطر)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_week_page.dart:246`؛ `mobile/lib/core/experience_v3/aarast_journey_art.dart:230`
- الاختبار: `mobile/test/features/wedding_plans/home_wedding_days_test.dart` (تشغيل 12أ)؛ `wedding_week_screen_test.dart` (لم يُشغَّل)
- الدليل: `home_wedding_days_test.dart` نجح في تشغيل 12أ في 2026-11-30. اختبار الشاشة نفسها لم يُشغَّل.
- البناء: كما قيل بالقراءة.
- المنطق: سليم مع REQ-0068.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D134

### REQ-2097: D135، كرت المال في الرئيسية بارتفاع واحد: الرقم وحكمه، ثم شريط وسطر برقمين
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:111 (D135)
- التاريخ: 2026-11-27
- المتطلب: الكرت هو الرقم وحكمه و«معك/موعود»، ثم شريط واحد وسطر واحد برقمين: «الميزانية» و«فاضي منها» أو «فوق الميزانية بـ»، وبلا ميزانية «اتفقت على» و«دفعت»؛ ما عدا ذلك في تبويب المال؛ و«منها المهر» تحت الرقم باقٍ.
- حالة المتطلب: قائم
- يعدّل: Q-54 في D127 (السطر خرج من الرئيسية)، وتنفيذ D113
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:285-298` (`take(2)`)، `:300-311` (الشريط)
- الاختبار: `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart` (تشغيل 12أ)
- الدليل: الملف نجح في تشغيل 12أ في 2026-11-30.
- البناء: كما قيل؛ الكلمة في الكود «متاح منها» لا «فاضي منها» (D140 وMONEY_TERMS).
- المنطق: مع ميزانية بلا رقم «متاح» (نسخة قديمة أو بلا اتصال) يأخذ السطر «الميزانية» و«اتفقت على». `REFINEMENT_SPEC.md` 2.2 ما زال يقول «لا شريط في الرئيسية»، وD135 بعده.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D135
- يتعارض مع: REQ-0082 (ثلاثة أجوبة المالك، منها سطر «منها المهر … خارج الميزانية» الذي اختاره لكرت الرئيسية في Q-54)، جزئيًا: D135 يقول إنه قرار رشاد على صور التطبيق الحقيقي وينص على أنه يعدّل Q-54، فهو أقرب إلى تعديل من المالك نفسه منه إلى مخالفة لجوابه، وREQ-0082 يذكر D135 في سطر القرار؛ والسطر أُخرج من الرئيسية وبقي في تبويب المال. `STATUS.md` يعرضه عليه للنظر، والحسم لرشاد.

### REQ-2098: D135، حذف «خط الفلوس» من تبويب المال
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:111 (D135)
- التاريخ: 2026-11-27
- المتطلب: حُذف شريط النقاط من اليوم إلى العرس فوق «الدفعات الجاية» بكلمة رشاد «ما له داعي».
- حالة المتطلب: قائم
- يعدّل: طلب رشاد في 2026-11-17
- الملفات: `mobile/lib/features/finance/screens/money_overview_screen.answer.dart:473-477`
- الاختبار: لا اختبار؛ بحث
- الدليل: بحث 2026-11-30 عن «خط الفلوس» في `mobile/lib`: تعليق واحد يقول إنه حُذف.
- البناء: كما قيل.
- المنطق: الحكم فوق القائمة يقول متى تنقص الفلوس.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D135

### REQ-2099: D136، المبلغ المختصر يبدأ برقمه دائمًا، والأيام بأداة واحدة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:110 (D136)
- التاريخ: 2026-11-28
- المتطلب: «1 مليون»، «2 مليون»، «2 ألف»، ولا «مليونان» ولا «ألفان»؛ والأيام بـ`arabicDays` و`arabicDayWord` في كل التطبيق.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/utils/money_formatters.dart:50`، `:70-75`؛ `mobile/lib/core/utils/arabic_count.dart:59`، `:71`
- الاختبار: `mobile/test/core/utils/compact_money_figure_test.dart`، `arabic_count_test.dart` (لم يُشغَّلا)؛ `dashboard_money_card_figures_test.dart` (تشغيل 12أ)
- الدليل: قراءة 2026-11-30: كاتب المبلغ المختصر بلا صيغة مثنى أصلًا (`million(one:, few:, many:)`). «مليونان» و«ألفان» موجودتان في `amount_words.dart:33`، `:40` فقط، وهو تهجئة المبلغ تحت خانة الإدخال لا المبلغ المختصر.
- البناء: كما قيل.
- المنطق: التهجئة تحت الخانة تبقى بالمثنى («مليونا ريال»)، وهذا خارج نص القرار.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D136

### REQ-2100: D137 (1 و2)، «محجوز لك» بالأخضر، و«ضمن بندك» قاعدة واحدة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:109 (D137، البندان 1 و2)
- التاريخ: 2026-11-28
- المتطلب: المزود الذي حجزته الخطة نفسها «محجوز لك يوم عرسك» بالأخضر؛ و«ضمن بندك» أقل سعر لا يتجاوز مبلغ البند، وفوقه «أعلى من بندك»، وحُذفت «أقل من بندك» وهامش 20%.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/marketplace/providers/marketplace_provider.dart:213`؛ `mobile/lib/features/marketplace/models/provider_budget_match_intent.dart:22-24`؛ `mobile/lib/features/marketplace/widgets/provider_result_card.dart:248-249`
- الاختبار: اختبارات السوق لهذين البندين لم تُشغَّل
- الدليل: قراءة 2026-11-30: القاعدة الواحدة في البطاقة والصفحة. «أقل من بندك» باقية في `cost_form_screen.pieces.dart:300`، وهي مقارنة مبلغ الاتفاق بباقي البند في نموذج الاتفاق، لا في السوق.
- البناء: كما قيل بالقراءة.
- المنطق: لم يُفحص على الشاشة.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D137

### REQ-2101: D137 (3 و4)، رئيسية المشارك يوم العرس تُبقي المتأخرة وما بلا موعد، و«قيّم المزوّدين» فقط لمن يحق له ولم يقيّم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:109 (D137، البندان 3 و4)
- التاريخ: 2026-11-28
- المتطلب: رئيسية المشارك يوم العرس تبقي المهام المتأخرة والتي بلا موعد مع مهام اليوم؛ و«قيّم المزوّدين» تظهر فقط ما دام للقارئ مزوّد يحق له تقييمه ولم يقيّمه.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/screens/wedding_plan_dashboard_screen.dart:653-658`؛ `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_journey.dart:428-474`
- الاختبار: لم أجد اختبارًا يسمّي البندين، ولم يُشغَّل شيء
- الدليل: قراءة 2026-11-30: بطاقة «قيّم مزوّديك» في رئيسية صاحب الخطة تظهر حين `acceptedProviders > 0`، ولم أجد في الجوال شرط «لم يقيّمه بعد»؛ ولم أتتبع عدّ الخادم. موضع البند 3 لم أجده بالبحث.
- البناء: لم يُتحقق منه.
- المنطق: إن كان الشرط عدد المزودين المقبولين وحده، فالبطاقة تبقى بعد التقييم.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D137

### REQ-2102: D137 (5)، مواعيد الاتفاق الواحد تتقاسم باقيه في الرئيسية كما في تبويب المال
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:109 (D137، البند 5)
- التاريخ: 2026-11-28
- المتطلب: مواعيد الدفع المعلّقة للاتفاق الواحد تتقاسم باقيه بالترتيب في الرئيسية كما في تبويب المال.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/infrastructure/finance-port.service.ts:583-592` (قائمة المواعيد للرئيسية تتقاسم)؛ `:653` و`:69-74` (`amountDueOf` لبنود الرئيسية والتذكيرات يقص كل موعد وحده)
- الاختبار: `backend/test/money-tab-rules.test.ts` (للقاعدة في تبويب المال)
- الدليل: 2026-11-30: B1 نجح («RA-BE-53: dates of one agreement never ask together for more than it owes»). بند السجل MONEY-05 «مفتوحة ومؤكدة»: للخادم قاعدتان، وبنود الرئيسية والتذكيرات على الثانية.
- البناء: جزئيًا: قائمة المواعيد في الرئيسية كما قيل، و«الخطوة التالية» والتذكيرات لا.
- المنطق: موعدان 500 و600 على اتفاق باقيه 400 يُقالان في الخطوة التالية بمبلغ غير ما في تبويب المال.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D137
- مرتبط بالسجل: MONEY-05

### REQ-2103: D137 (6 و7)، «لم يصل الدليل» حين يفشل الخادم فعلًا، وملاحظة سعر الخدمة تبدأ فارغة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:109 (D137، البندان 6 و7)
- التاريخ: 2026-11-28
- المتطلب: ملاحظة «لم يصل الدليل» تُقال حين يفشل الخادم فعلًا لا أثناء انتظاره؛ وملاحظة سعر الخدمة عند المزود تبدأ فارغة لا «حسب الخدمة».
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/marketplace/providers/marketplace_provider.dart:244`
- الاختبار: لم يُشغَّل شيء
- الدليل: قراءة 2026-11-30: البحث عن «حسب الخدمة» في `mobile/lib`: صفر.
- البناء: البند 7 كما قيل بالبحث؛ البند 6 مقروء في التعليق ولم أتتبع الحالة.
- المنطق: لم يُفحص.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D137

### REQ-2104: D138، اكتمل ترحيل النصوص إلى الفصحى، وما يُطابَق بالاسم في القاعدة لا يتغير
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:108 (D138)
- التاريخ: 2026-11-28
- المتطلب: العامية الباقية في كود الجوال 6 كلمات كلها أسماء بيانات، وسطور الفشل بالعامية صفر، و«تنبيه» صفر؛ أسماء القائمة المرجعية و`GROOM_MAHR_PARTY` و«باقي المهر» تبقى حتى ترحيل بيانات؛ والرسالة التي لا تعرف قارئها محايدة.
- حالة المتطلب: قائم
- الملفات: `mobile/test/core/copy/one_dialect_test.dart:20` (`_dialectLeftInCode = 6`)
- الاختبار: `mobile/test/core/copy/one_dialect_test.dart` (تشغيل 12أ)؛ `backend/test/copy-language.test.ts`
- الدليل: 2026-11-30: ملف الجوال نجح في تشغيل 12أ، وB3 نجح. بحث «تنبيه»: صفر. وبوابات المعمارية نجحت في تشغيل 12أ (بصمة نص الدعوة).
- البناء: كما قيل.
- المنطق: ترك أسماء البيانات سليم (تغييرها يفصل الخطط عن بنودها). `STATUS.md` يذكرها مؤجلة.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D138
- مرتبط بالسجل: DOC-14

### REQ-2105: D139 (1 و2)، الجوال برمز واتساب واحد، وGoogle وApple زر واحد للدخول والإنشاء بلا دمج تلقائي
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:107 (D139، 1 و2)
- التاريخ: 2026-11-29
- المتطلب: الرقم ثم رمز واتساب واحد يدخل الحساب أو ينشئه (D75 باقٍ)؛ «المتابعة باستخدام Google/Apple» زر واحد؛ ولا دمج تلقائي: Gmail موثّق مسجّل بحساب آخر يُطلب الدخول به ثم الربط.
- حالة المتطلب: قائم
- يعدّل: D76 («إثبات الرقم ينشئ حسابًا فقط، ولا يدخل حسابًا موجودًا»)
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts`
- الاختبار: `backend/test/account-methods.test.ts`، `backend/test/account-sign-in-policy.test.ts`
- الدليل: 2026-11-30: B3 نجح («D139 (2): a Google sign-in whose verified Gmail belongs to an account is not merged into a new one»، «only Google-managed and verified Gmail mailboxes can be enrolled at Google sign-up»).
- البناء: كما قيل في الخادم.
- المنطق: سليم في الأمان (لا استيلاء على حساب بالبريد). D76 لم يُعلَّم في السجل بأنه عُدّل.
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D139

### REQ-2106: D139 (3)، شاشة الدخول كما اعتمدها رشاد بالصور
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:107 (D139، 3)
- التاريخ: 2026-11-29
- المتطلب: الرقم ثم «أرسل الرمز»، ثم «أو»، ثم زرّا Google وApple عريضان بمواصفاتهما، ثم البريد رابطًا؛ «آخر دخول» شارة؛ حساب Google المأذون يُعرض تلقائيًا على أندرويد؛ Apple مخفي حتى العضوية، وعلى iOS يُخفى Google ما لم يكن Apple متاحًا.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/auth/widgets/sign_in_alternatives.dart:25`؛ `mobile/lib/features/auth/widgets/provider_continue_button.dart:12`؛ `mobile/lib/features/auth/data/native_account_provider.dart:87`، `:120-127`؛ `mobile/lib/features/auth/providers/auth_controller.dart:175-176`؛ `mobile/test/prototype/now_sign_in/out/` (صور الاعتماد)
- الاختبار: اختبارات الشاشة لم تُشغَّل
- الدليل: قراءة 2026-11-30: القطع كلها موجودة بأسمائها، وصور الاعتماد في المجلد.
- البناء: كما قيل بالقراءة.
- المنطق: قاعدة App Store 4.8 مطبقة في الكود. لم يُرَ على جهاز.
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D139

### REQ-2107: D139 (4)، الرقم اختياري ويُطلب عند الحاجة فقط
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:107 (D139، 4)
- التاريخ: 2026-11-29
- المتطلب: قبول دعوة مشاركة أو طلب عرض من مزوّد يطلب ربط الرقم برمز واتساب ثم يكمل.
- حالة المتطلب: قائم
- الملفات: `backend/src/shared-kernel/phone/phone-required.ts:12` (`PHONE_REQUIRED`)
- الاختبار: `backend/test/phone-required.test.ts`
- الدليل: 2026-11-30: B3 نجح («accepting an invitation without a verified number answers PHONE_REQUIRED, not «not found»»، «a quote request without a verified number answers PHONE_REQUIRED before it is sent»).
- البناء: كما قيل في الخادم؛ إكمال الجوال بعد الربط لم يُشغَّل.
- المنطق: سليم مع Q-57 (رقم العروسة لا يذهب إلا إن شغّلته).
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D139

### REQ-2108: D139 (5)، ربط طريقة أو فكّها، والتأكيد في المكان، ولا تُفك آخر طريقة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:107 (D139، 5)
- التاريخ: 2026-11-29
- المتطلب: للحساب ذي الرقم يكفي رمز واتساب إلى رقمه؛ والحساب بلا رقم يحتاج دخولًا في آخر عشر دقائق وإلا يؤكد نفسه في مكانه بإحدى طرقه دون جلسة جديدة؛ إشعار بكل ربط وفك؛ الفك ينهي الجلسات الأخرى؛ ولا تُفك آخر طريقة.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts:553-588` (`removeAccountMethod`: 409 `ACCOUNT_LAST_METHOD`، وإنهاء الجلسات الأخرى، والإشعار)، `:596-640` (`confirmAccountSignIn`)
- الاختبار: `backend/test/account-methods.test.ts`؛ `backend/scripts/smoke/phase1-identity-smoke.ts` (آخر طريقة؛ لم يُشغَّل)
- الدليل: 2026-11-30: B3 نجح («D139 (5): Google is not linked to an account with a number without the number's code, and is not even checked»، «an old session of an account without a number must confirm first»، «confirming by the account's own Google renews this session only»، «another Google confirms nothing and writes nothing»، «an Apple link keeps its credential and tells the owner»). رفض آخر طريقة مقروء في `:567-571` ولا يُختبر إلا في الفحص على القاعدة.
- البناء: كما قيل.
- المنطق: الرقم يُعدّ طريقة (`signInMethodCount`)، والفحص داخل المعاملة نفسها.
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D139

### REQ-2109: D139 (6)، يُسأل المستخدم قبل أن يمسح دخولُ حساب آخر تغييرات لم تُرسل
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:107 (D139، 6)
- التاريخ: 2026-11-29
- المتطلب: قبل أن يمسح دخول حساب آخر تغييرات لم تُرسل من الجوال يُسأل المستخدم.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/auth/providers/auth_controller.dart:282-286` (`unsentChangesPrompt`)؛ `mobile/lib/features/auth/data/auth_repository.dart:252`؛ `mobile/lib/features/auth/models/account_methods.dart:3-7`
- الاختبار: لم يُشغَّل
- الدليل: قراءة 2026-11-30 فقط.
- البناء: كما قيل بالقراءة.
- المنطق: سليم مع C58 وQ-9.
- الحكم: لم يُتحقق منه
- المرحلة: P-MOB
- القرار: D139

### REQ-2110: D139 (7)، التحقق من Google مباشر بلا Firebase، وFirebase للوحة الإدارة وحدها
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:107 (D139، 7)
- التاريخ: 2026-11-29
- المتطلب: التطبيق يتحقق من رمز Google مباشرة، وFirebase للوحة الإدارة وحدها.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/internal/auth/admin-account-provider.ts:2-7`
- الاختبار: `backend/test/account-sign-in-policy.test.ts:66-102`
- الدليل: 2026-11-30: B3 نجح («Google is verified directly: a token for this app passes, with its subject and Gmail»، «Google refuses a token issued for another audience»، «Google refuses a token of another issuer, a forged signature and an expired token»، «Google is not offered without an accepted client ID»).
- البناء: كما قيل.
- المنطق: سليم.
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D139

### REQ-2111: D139 (8)، لوحة الإدارة: Google أو Apple أو البريد يُربط برمز إلى جوال المسؤول، ويبقى رمز واتساب لكل دخول
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:107 (D139، 8)
- التاريخ: 2026-11-29
- المتطلب: طرق الدخول للوحة تُربط من جلسة إدارة برمز إلى جوال المسؤول، ويبقى رمز واتساب لكل دخول.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts:1194-1197`، `:1249-1255` (الطريق المربوط يفتح تحدي الرمز دائمًا)، `:1164-1188` (كلمة المرور على جهاز متذكَّر تتجاوز الرمز، D97)، `:1266-1270`
- الاختبار: `backend/test/admin-auth-session-security.test.ts`، `backend/test/admin-trusted-device.test.ts`
- الدليل: 2026-11-30: B4 نجح 18 من 18، وفيه «a verified Google identity opens the MFA challenge of an explicitly linked administrator only».
- البناء: كما قيل للطرق المربوطة. «لكل دخول» لا يصدق على دخول كلمة المرور من جهاز متذكَّر (D97).
- المنطق: نص D139 (8) يخالف حرفيًا استثناء D97 القائم؛ لا تعارض في الكود، بل في الصياغة.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D139
- نتيجة جديدة: NEW-752

### REQ-2112: D140، «متاح منها» هو الباقي من الميزانية بالتقديرات الحالية في كل الشاشات
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:27 (D140)
- التاريخ: 2026-11-29
- المتطلب: «متاح منها» في كل الشاشات هو `expected.budgetLeft`.
- حالة المتطلب: قائم
- الملفات: كما في بند السجل MONEY-04
- الاختبار: كما في بند السجل
- الدليل: بند السجل MONEY-04: «أُصلحت ولم يكتمل التحقق». بُني في جولة الإصلاح (32707c9f8). لم يُعَد فحصه هنا.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D140
- مرتبط بالسجل: MONEY-04

### REQ-2113: D140، «منها المهر» هو `outstanding.ownerMahr`
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:27 (D140)
- التاريخ: 2026-11-29
- المتطلب: «منها المهر» تحت الرقم الكبير هو نصيب صاحب الخطة من المهر الباقي كما يرسله الخادم.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:204-208` (`funding?.ownerMahrLeft`، السطر 208)
- الاختبار: `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart:806` (مجموعة «Q-53 one figure leads the card»)
- الدليل: بند السجل MONEY-03، حالته «أُصلحت وتحقق إصلاحها» (32707c9f8)، أُعيد تشغيل دليله في 2026-11-30 على 05b3ca83c: `evidence/MONEY-03/` (زرع `mahr.total - mahr.settled` في `:208` أفشل `+88 -1`، وبعد الإرجاع `+89: All tests passed!`). لم أُعد التشغيل في هذه الجولة (فحوص الجوال ممنوعة).
- البناء: كما قيل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D140
- مرتبط بالسجل: MONEY-03

### REQ-2114: D140، طلب حجز العرض نفسه بعد إلغاء اتفاقه يعيد ذلك الاتفاق بدفعاته
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:27 (D140)
- التاريخ: 2026-11-29
- المتطلب: إعادة طلب حجز العرض نفسه بعد إلغاء اتفاقه تعيد الاتفاق الملغى بدفعاته.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-offer-acceptance.ts:406-417` (الشرط عند `:413`)؛ `backend/src/modules/finance/infrastructure/finance-port.service.ts:1045` (`reopenCostFromAcceptedOffer`)
- الاختبار: `backend/scripts/smoke/booking-smoke.ts:319-345` (يفشل عند `:337`)
- الدليل: بند السجل MONEY-02، حالته «أُصلحت وتحقق إصلاحها» (0d7826445)، أُعيد تشغيل دليله في 2026-11-30 على 05b3ca83c: `evidence/MONEY-02/` (زرع الشرط لا يتحقق أبدًا أفشل `npm run -s smoke:booking`، وبعد الإرجاع 17 نجح، `exit=0`). لم أُعد التشغيل في هذه الجولة. وسباق طلبين متزامنين بلا اختبار (TEST-08).
- البناء: كما قيل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D140
- مرتبط بالسجل: MONEY-02، TEST-08

### REQ-2115: D140، رقم الطرف في الاتفاق لمن يدير المال فقط
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:27 (D140)
- التاريخ: 2026-11-29
- المتطلب: رقم جوال الطرف في الاتفاق يصل لمن يدير المال فقط، لا لمن يقرؤه.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/public/wedding-cost.presenter.ts:67-87` (`partyPhone: showPartyPhone ? cost.partyPhone : null` عند `:87`)؛ `backend/src/wedding-costs/wedding-costs.service.ts:2350-2375`
- الاختبار: `backend/test/wedding-cost-party-phone.test.ts:92` («a member who reads the money and does not manage it gets no party number»)
- الدليل: بند السجل SEC-04، حالته «أُصلحت وتحقق إصلاحها» (6b6da09d6)، أُعيد تشغيل دليله في 2026-11-30 على 05b3ca83c: `evidence/SEC-04/` (زرع `showPartyPhone || true` أفشل الاختبار، وبعد الإرجاع نجح 2 وفشل 0). لم أُعد التشغيل في هذه الجولة.
- البناء: كما قيل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D140
- مرتبط بالسجل: SEC-04

### REQ-2116: D140، سجل مساهمات الخطة يُحذف معها عند محوها
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:27 (D140)
- التاريخ: 2026-11-29
- المتطلب: محو الخطة يحذف سجل مساهماتها.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/collaboration/infrastructure/collaboration-erasure.service.ts:12-25` (استدعاء `aarast_erase_contribution_scope` عند `:20`)؛ `backend/prisma/migrations/20261129130000_contribution_history_erasure/migration.sql`
- الاختبار: `backend/scripts/smoke/account-deletion-smoke.ts:460-475` («the erased plan's history holds no event: no title, no amount»)
- الدليل: بند السجل SEC-02، حالته «أُصلحت وتحقق إصلاحها» (0043ffd3a، ومعه ترحيل يحذف سجل الخطط الممحوّة)، أُعيد تشغيل دليله في 2026-11-30 على 05b3ca83c: `evidence/SEC-02/` (حذف الاستدعاء أفشل `npm run -s smoke:account-deletion` بعد 29 فحصًا، وبعد الإرجاع 64 نجح، `Overall Result: PASS`). لم أُعد التشغيل في هذه الجولة. أحداث مشارك محا حسابه في خطة غيره تبقى بقرار Q-22.
- البناء: كما قيل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D140
- مرتبط بالسجل: SEC-02

### REQ-2117: D140، نقل طلب العضو المحذوف لصاحب الخطة لا ينقل إذن مشاركة رقمه
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:27 (D140)
- التاريخ: 2026-11-29
- المتطلب: حين يُنقل طلب عرض من عضو محذوف إلى صاحب الخطة لا يُعرض رقم صاحب الخطة للمزود بلا موافقته.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/marketplace/infrastructure/marketplace-erasure.service.ts:270-290` (`shareContact: false` عند `:284`)
- الاختبار: `backend/test/account-deletion.test.ts:832`؛ `backend/test/erasure-ports.test.ts:148` (كلاهما «Q-22: …»)
- الدليل: بند السجل SEC-03، حالته «أُصلحت وتحقق إصلاحها» (0043ffd3a)، أُعيد تشغيل دليله في 2026-11-30 على 05b3ca83c: `evidence/SEC-03/` (حذف `shareContact: false` أفشل الاختبارين، وبعد الإرجاع نجحا: 19 و12، فشل 0). لم أُعد التشغيل في هذه الجولة.
- البناء: كما قيل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D140
- مرتبط بالسجل: SEC-03

### REQ-2118: D141، الـworktree مسموح، والمؤقت بلا فرع ويُزال بعد حفظ أدلته
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:163 (D141)
- التاريخ: 2026-11-30
- المتطلب: الـworktree مسموح للعمل المعزول وللتجارب؛ المؤقت منه بلا فرع ويُزال بعد حفظ أدلته في `docs/closure/evidence/`؛ ولا فرع جديد.
- حالة المتطلب: قائم
- يعدّل: قرار طريقة العمل 2026-11-27 («ولا worktree»)، والجملة القديمة في `AGENTS.md`
- الملفات: `AGENTS.md:50`؛ `docs/project/DECISIONS.md:154`
- الاختبار: لا اختبار؛ أمر بحث
- الدليل: 2026-11-30: `AGENTS.md:50` يقول القاعدة. `git worktree list`: 14، منها 12 بلا فرع على 05b3ca83c (بعضها لمهام المرحلة صفر الجارية) وواحد على الفرع `codex/account-sign-in`. سطر 2026-11-27 في `DECISIONS.md:154` ما زال يقول «لا فرع ولا worktree جديد» بلا إشارة إلى D141.
- البناء: القاعدة مكتوبة كما قيل؛ «يُزال بعد حفظ أدلته» لا يُحكم عليه قبل انتهاء المهام.
- المنطق: سطر 2026-11-27 يناقض D141 لمن يقرؤه وحده (DOC-10).
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC
- القرار: D141
- مرتبط بالسجل: DOC-10

## أسئلة الملاحظات والتقييم الشامل التي حسمها D116 وD124

المصدر `docs/archive/DESIGN_STATUS.md` (الأسطر 84 إلى 115). الأسئلة الخمسة الأولى من ملاحظات الاستخدام (2026-11-14)، أجاب رشاد عن ثلاثة منها في D116؛ والباقي من التقييم الشامل (2026-11-24) حُسم بخيار «رأيي» تحت D124 (ومدّه المنسّق إلى ما بعد Q-49). السؤالان Q-35 وQ-49 لهما REQ-2088 وREQ-2063، فلا يتكرران هنا.

### REQ-2119: D116 (Q-28)، مكان وخريطة لكل مناسبة، ودعوة وتذكير لمناسبة واحدة
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:84 (Q-28)؛ docs/project/DECISIONS.md:89 (D116)
- التاريخ: 2026-11-15
- المتطلب: لكل مناسبة عنوان ورابط خريطة والرسالة تكتب موقع كل مناسبة، ودعوة وتذكير لمناسبة واحدة؛ والبطاقة والرابط واحد للضيف (أجاب رشاد: أ وب معًا).
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/planning.prisma` (`PlanEvent`)؛ `backend/src/guests/guest-rsvp.service.ts`
- الاختبار: `backend/test/guest-rsvp.test.ts`، `backend/test/guest-events-d83.test.ts`
- الدليل: 2026-11-30: B3 نجح («D116: an invitation of its own for one occasion names that occasion, within the wedding»، «D116: an occasion added after the invitation is what the guest is told next, alone»، «the invitation link comes before every map link in the message»).
- البناء: كما أجاب رشاد، وتفصيله في REQ-2049 وREQ-2052.
- المنطق: سليم.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D116

### REQ-2120: D116 (Q-29)، الإرسال للضيوف من واتساب صاحب الخطة يدويًا، ورسالة المهمة تبقى سؤالًا
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:85 (Q-29)؛ docs/project/DECISIONS.md:89 (D116)
- التاريخ: 2026-11-15
- المتطلب: للضيوف الخيار (أ): من واتساب العريس الشخصي يدويًا بلا مكتبات غير رسمية، وطبقة الإرسال تتسع للقناة الرسمية لاحقًا. رسالة من أُسندت له مهمة لم تُحسم.
- حالة المتطلب: غير واضح
- الملفات: انظر REQ-2052
- الاختبار: انظر REQ-2052
- الدليل: جزء الضيوف كما في REQ-2052 (جزء الخادم مثبت، والخطوتان على الجوال لم تُشغَّلا). رسالة المهمة بلا قرار (NEW-601 من المهمة 11، وREQ-0090).
- البناء: جزء الضيوف كما قيل؛ جزء المهمة غير محسوم.
- المنطق: لا إرسال من الخادم ولا مكتبة غير رسمية، فلا خطر على رقم الرموز.
- الحكم: جزئي
- المرحلة: P-DEC
- القرار: D116

### REQ-2121: Q-30، مراجعة قاعدة D114 (الميزانية والمهر) بلا جواب
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:86 (Q-30)
- التاريخ: 2026-11-14
- المتطلب: يُعتمد ما صاغه المنفّذ في D114 كما هو (الافتراضي «لا تشمل»، والخطط السابقة لا تُسأل، وخطة العروسة لا تُسأل)، أو يُغيَّر؛ رأي المنفّذ «كما هو».
- حالة المتطلب: غير واضح
- الملفات: انظر REQ-2047
- الاختبار: `backend/test/budget-includes-mahr.test.ts`
- الدليل: لا سطر قرار يجيب Q-30، وD114 نفسه يقول «تُراجَع إن رأى رشاد غيرها». القاعدة كما هي مثبتة في REQ-2047 (B1 نجح، وفيه «D114 off: the owner's numbers stay as today, the mahr outside the budget»).
- البناء: كما صاغها المنفّذ.
- المنطق: لا رقم يتغير على أحد دون أن يختار.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC
- القرار: لا قرار يجيبه؛ القاعدة D114

### REQ-2122: D116 (Q-31)، التذكير لمن لم يؤكد المناسبة المختارة، ومن عنده موعد قديم يصله «تغيير»
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:87 (Q-31)؛ docs/project/DECISIONS.md:89 (D116)
- التاريخ: 2026-11-15
- المتطلب: التذكير لمن وصلتهم الدعوة ولم يردّوا على المناسبة المختارة، ومن عنده موعد أو مكان قديم يصله «تغيير» لا تذكير؛ و«ذكّر الكل» حلّت محلّها شاشة الإرسال.
- حالة المتطلب: قائم
- الملفات: `backend/src/guests/guest-rsvp.service.ts`؛ شاشة الإرسال في `mobile/lib/features/guests/`
- الاختبار: `backend/test/guest-rsvp.test.ts`
- الدليل: 2026-11-30: B3 نجح («D116: a changed occasion is told to the guests who hold the old one, and a confirmation before it asks again»، «a changed guest still says what they were told»). شاشة الإرسال لم تُشغَّل.
- البناء: قاعدة الخادم كما قيل.
- المنطق: لم أفحص على الجوال من يُعرض في «وصلتهم وما ردّوا».
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D116

### REQ-2123: Q-32، لا كلمة «الخادم» أمام المستخدم
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:88 (Q-32)
- التاريخ: 2026-11-14
- المتطلب: تُستبدل كلمة «الخادم» في نصوص المستخدم بكلام بلا مصطلح (رأي المنفّذ: نعم، في جولة نصوص واحدة).
- حالة المتطلب: غير واضح
- الملفات: `mobile/lib/l10n/parts/`؛ `backend/src/shared-kernel/copy/`
- الاختبار: لا اختبار؛ بحث
- الدليل: بحث 2026-11-30: «الخادم» في ملفات `arb` وفهارس نصوص الخادم وسلاسل الجوال (بلا التعليقات): صفر. وتشغيل 12أ وجد 9 مواضع في `mobile/lib` كلها تعليقات (`evidence/REQ-1xxx/result.txt`).
- البناء: النتيجة متحققة، ولا سطر قرار يحسم السؤال؛ جاءت مع ترحيل النصوص (D129 وD138).
- المنطق: سليم.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: لا قرار يجيبه؛ تحقق مع D129 وD138

### REQ-2124: D124 (Q-33)، المساعد يرى محادثات طلباته فقط
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:96 (Q-33)؛ بند السجل RA-BE-139
- التاريخ: 2026-11-24
- المتطلب: عضو بصلاحية المزودين يرى محادثات طلباته فقط، كما الحجوزات والطلبات (الخيار أ).
- حالة المتطلب: قائم
- الملفات: كما في بند السجل RA-BE-139
- الاختبار: `backend/test/conversation-helper-threads.test.ts`
- الدليل: بند السجل RA-BE-139: «أُصلحت وتحقق إصلاحها». وفي B5 اليوم نجح الملف (ثلاثة عشر اختبارًا RA-BE-139، منها «a helper's thread is read by him, the owner and a partner, and not by another helper»).
- البناء: كما قيل.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D124
- مرتبط بالسجل: RA-BE-139

### REQ-2125: D124 (Q-34)، حجز رفضه المزود يبقى ويُقال، مع «احذف البند؟»
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:97 (Q-34)؛ بند السجل RA-BE-138
- التاريخ: 2026-11-24
- المتطلب: البند يبقى ويُقال في لحظة الحجز وفي «يحتاج انتباهك» مع «احذف البند؟» (الخيار ب الآن، وأ لاحقًا).
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D127 (Q-55: الاتفاق لا يُنشأ عند اختيار العرض بل مع طلب الحجز)
- الملفات: كما في بند السجل RA-BE-138
- الاختبار: `backend/test/bookings-service.test.ts`، `backend/test/b5-review-money.test.ts`
- الدليل: بند السجل RA-BE-138: «أُصلحت ولم يكتمل التحقق». واليوم نجح في B1 وB2 («RA-BE-138: a provider's decline keeps the item, marks it and says so; asking again clears it»، «an item whose booking fell through stays agreed and is named for attention»).
- البناء: كما قيل.
- المنطق: لا يُحذف مال بصمت.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D124
- مرتبط بالسجل: RA-BE-138

### REQ-2126: D124 (Q-36)، التوفر على الصف ومنع الطلب ليوم مقفول، وترتيب لا يدفن الجديد
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:99 (Q-36)
- التاريخ: 2026-11-24
- المتطلب: تاريخ العرس في «استكشف» وحاله على الصف، ومنع الطلب والعرض والقبول ليوم مقفول أو ممتلئ (أ)؛ وترتيب بتقييم ممهّد واكتمال الملف وسرعة الرد ودفعة للجديد (ب).
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D131 («متاح» لا تُقال، والتوفر بالدليل فقط؛ الرأي الأصلي كان «فاضي يوم ٢١» على الصف)
- الملفات: `backend/src/marketplace/provider-ranking.ts`
- الاختبار: `backend/test/provider-availability-ranking.test.ts`، `backend/test/quote-provider-notifications.test.ts`، `backend/test/featured-placement.test.ts`
- الدليل: 2026-11-30: B2 وB5 نجحا («a new provider with a full profile is not buried under an old one with no reviews, and the lift ends»، ««الأعلى تقييمًا» orders by the smoothed rating, without the featured lift, unclaimed last»، «a decline can be followed by a new request for another day»).
- البناء: كما قيل، بالصيغة التي عدّلها D131.
- المنطق: سليم مع REQ-0093.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D124

### REQ-2127: D124 (Q-37)، نص دعوة المشارك على واتساب باسم الداعي والخطة
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:100 (Q-37)
- التاريخ: 2026-11-24
- المتطلب: يُفتح قفل R7 لنص D81 باسم الداعي الأول وعنوان الخطة، بلا صيغة جنس.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D138 (النص رُحّل إلى الفصحى وحُدّثت بصمته)
- الملفات: `backend/src/modules/collaboration/internal/invitation-delivery.service.ts`
- الاختبار: `backend/test/invite-delivery.test.ts`، `backend/test/architecture-r6-sharing-otp-transport.test.ts`
- الدليل: 2026-11-30: B3 نجح («invite message is private, in one neutral Yemeni voice, and rejects an unsafe public origin (RA-BE-156, RA-OP-33)»). بوابات المعمارية نجحت في تشغيل 12أ.
- البناء: كما قيل. اسم الاختبار ما زال يقول «Yemeni voice» بعد ترحيل D138.
- المنطق: الرابط ما زال على نطاق غير نطاق التطبيق (Q-68).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D124

### REQ-2128: D124 (Q-38)، «يشوف بس» لا يدعو أعضاء
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:101 (Q-38)
- التاريخ: 2026-11-24
- المتطلب: يُمنع حق الدعوة لمن يشوف بس (الخيار أ، كما D52).
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/collaboration/internal/sharing.service.ts`
- الاختبار: `backend/test/sharing-permission-ceiling.test.ts`
- الدليل: 2026-11-30: B2 نجح («RA-BE-157 (Q-38): «يشوف بس» is never given the right to invite members»، «explicit finance plus invite delegation may be passed on but not enlarged»).
- البناء: كما قيل.
- المنطق: سليم مع D52 وD80.
- الحكم: يعمل ومثبت
- المرحلة: P-MOB
- القرار: D124

### REQ-2129: D124 (Q-39)، تعديلات المزود بعد الاعتماد تنتظر المراجعة
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:102 (Q-39)؛ بند السجل RA-BE-152
- التاريخ: 2026-11-24
- المتطلب: طابور إعادة مراجعة يبقي الاسم والشعار والغلاف القديمة حتى الموافقة (الخيار أ).
- حالة المتطلب: قائم
- الملفات: كما في بند السجل RA-BE-152
- الاختبار: `backend/test/provider-profile-change.test.ts`
- الدليل: بند السجل RA-BE-152: «أُصلحت جزئيًا». واليوم نجح الملف في B5 (أحد عشر اختبارًا RA-BE-152).
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-ADMIN
- القرار: D124
- مرتبط بالسجل: RA-BE-152

### REQ-2130: D124 (Q-40)، وعد تذكير استلام مهر العروسة
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:103 (Q-40)؛ بند السجل RA-MO-321
- التاريخ: 2026-11-24
- المتطلب: بحكم D124 يُؤخذ «رأيي»، وهو (أ): يُحذف الوعد «ونذكّرك بموعد استلامه» من النص الآن.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/screens/mahr_screen.dart:164-168` (الوعد باقٍ)؛ `backend/test/money-funding-reminders-push.test.ts:17` («Q-40: the reminder is built»)
- الاختبار: `backend/test/money-funding-reminders-push.test.ts`
- الدليل: 2026-11-30: B5 نجح («RA-BE-188: promised money is reminded the day before and on the day»، «RA-BE-187, RA-BE-188: the hourly scan reminds money and promised money»). بند السجل RA-MO-321: «أُصلحت ولم يكتمل التحقق».
- البناء: لا كما قيل: بُني الخيار (ب) (التذكير نفسه) وبقي الوعد، خلاف «رأيي (أ)» المكتوب، ولا سطر يسجل التحويل.
- المنطق: (ب) يجعل الوعد صادقًا، وهو أصح للمستخدم من حذفه؛ المخالفة في السجل لا في السلوك.
- الحكم: جزئي
- المرحلة: P-DEC
- القرار: D124
- مرتبط بالسجل: RA-MO-321
- نتيجة جديدة: NEW-752

### REQ-2131: D124 (Q-41)، ما يُرسل للمساعد هو ما تذكره الموافقة، بلا أسماء، وسقف لكل مستخدم
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:104 (Q-41)
- التاريخ: 2026-11-24
- المتطلب: يُرسل ما تذكره الموافقة فقط بلا أسماء، وموافقة المالك شرط لمال المالك، وسقف شهري لكل مستخدم (الخيار أ).
- حالة المتطلب: قائم
- الملفات: `backend/src/dashboard/assistant/assistant.service.ts`؛ `mobile/lib/features/wedding_plans/data/plan_assistant_api.dart`
- الاختبار: `backend/test/assistant.test.ts`، `backend/test/identity-user-ports.test.ts`
- الدليل: 2026-11-30: B5 نجح («RA-BE-160: the model receives what the consent names, and never a name»، «RA-BE-161: a partner sends the plan's money only with the owner's stored consent»، «RA-BE-165: each account has its own monthly cap, one dollar unless configured»، «a partner's assistant never reads the owner's funding»). RA-BE-165 في السجل «أُصلحت وتحقق إصلاحها».
- البناء: كما قيل.
- المنطق: سليم في الخصوصية والمال؛ الحجز قبل سؤال النموذج خطوة واحدة فلا يتجاوز السقف بطلبين متزامنين («the budget check and the reservation are one step»).
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D124
- مرتبط بالسجل: RA-BE-165

### REQ-2132: D124 (Q-42)، المحادثة تبقى مفتوحة للكتابة بلا إشعارات جوال بعد 30 يومًا من انتهائها
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:105 (Q-42)؛ بند السجل RA-BE-170
- التاريخ: 2026-11-24
- المتطلب: بعد الرفض أو الإلغاء أو الانتهاء تبقى المحادثة مفتوحة للكتابة، وتتوقف إشعارات الجوال بعد 30 يومًا (الخيار أ).
- حالة المتطلب: قائم
- الملفات: كما في بند السجل RA-BE-170
- الاختبار: `backend/test/conversation-push-window.test.ts`
- الدليل: بند السجل RA-BE-170: «أُصلحت جزئيًا» (حجز يُنهيه إيقاف المزود لا يضبط التوقيت). واليوم نجح الملف في B5.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D124
- مرتبط بالسجل: RA-BE-170

### REQ-2133: D124 (Q-43)، صاحب العرس يحدد المرافقين لكل ضيف، والافتراضي صفر
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:106 (Q-43)
- التاريخ: 2026-11-24
- المتطلب: سقف المرافقين في رد الضيف يحدده صاحب العرس لكل ضيف، والافتراضي 0 (الخيار أ).
- حالة المتطلب: قائم
- الملفات: `backend/src/guests/guest-rsvp.service.ts`؛ `deploy/public-site/invite.js`
- الاختبار: `backend/test/guest-rsvp.test.ts`؛ `deploy/public-site/rsvp-page.test.mjs`
- الدليل: 2026-11-30: B3 نجح («RA-BE-173: the guest brings at most the companions the owner gave them, none by default»، «bad tokens, too many companions and archived plans are refused»)، وP1 نجح.
- البناء: كما قيل.
- المنطق: الحد في الخادم، فلا تتجاوزه الصفحة.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D124

### REQ-2134: D124 (Q-44)، معاينة واتساب بلا صورة البطاقة ولا الموعد ولا المكان
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:107 (Q-44)؛ بند السجل RA-OP-29
- التاريخ: 2026-11-24
- المتطلب: المعاينة بشعار التطبيق والاسمين فقط (الخيار أ).
- حالة المتطلب: قائم
- يعدّل: D115 (كانت الصورة في المعاينة)
- الملفات: كما في بند السجل RA-OP-29
- الاختبار: `backend/test/guest-rsvp.test.ts`
- الدليل: بند السجل RA-OP-29: «أُصلحت وتحقق إصلاحها». واليوم نجح في B3 «a photo that cannot be signed is not offered to the guest's page (the preview never names a photo)».
- البناء: كما في بند السجل.
- المنطق: الصورة الخاصة لا تبقى في رسالة بعد الأرشفة.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D124
- مرتبط بالسجل: RA-OP-29

### REQ-2135: D124 (Q-45)، حذف الخطة بعد 30 يومًا، ومدد احتفاظ مكتوبة، وسجل المساهمات بلا أسماء
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:108 (Q-45)
- التاريخ: 2026-11-24
- المتطلب: حذف الخطة يمسح الضيوف والدعوات بعد 30 يومًا، ومدد مكتوبة لكل نوع في السياسة، وسجل المساهمات بلا أسماء بعد الحذف (الخيار أ)، ويلزمه رأي قانوني.
- حالة المتطلب: قائم
- الملفات: `backend/src/wedding-plans/wedding-plans.controller.ts`؛ مدد الاحتفاظ في `backend/src/`
- الاختبار: `backend/test/plan-deletion.test.ts`، `backend/test/retention-periods.test.ts`، `backend/test/erased-plans.test.ts`، `backend/test/erased-accounts.test.ts`
- الدليل: 2026-11-30: B5 نجح («Q-45: the owner deletes a plan; it waits 30 days, closed to its members»، «Q-45: after 30 days the plan is erased with everything in it»، خمسة اختبارات RA-BE-179 لمدد الاحتفاظ، وخمسة RA-OP-32 لقائمة إعادة الحذف بعد الاسترجاع). بند السجل RA-BE-176 «قرار ينتظر الاعتماد» (مدة احتفاظ سجل المساهمات نفسه رأي قانوني).
- البناء: كما قيل، والرأي القانوني باقٍ لرشاد.
- المنطق: سليم مع D140 (سجل الخطة الممحوّة يُحذف، SEC-02).
- الحكم: جزئي
- المرحلة: P-RELEASE
- القرار: D124
- مرتبط بالسجل: RA-BE-176، SEC-02

### REQ-2136: D124 (Q-46)، تأجيل العرس ينقل ما كان من اليوم فصاعدًا، وأحداث ما بعده تظهر
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:109 (Q-46)؛ بند السجل RA-BE-182
- التاريخ: 2026-11-24
- المتطلب: ينتقل ما كان من اليوم فصاعدًا فقط والماضي يبقى؛ وأحداث ما بعد العرس (الصبحية) تظهر في رئيسية ما بعد العرس (الخيار أ).
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/planning/infrastructure/plan-events.repository.ts`؛ `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart` («برنامج بعد العرس»)
- الاختبار: `backend/test/wedding-date-move.test.ts`
- الدليل: 2026-11-30: B5 نجح («moving the wedding moves only the events dated from today in Sana'a»، «moving the wedding moves only the open tasks dated from today»). بند السجل RA-BE-182 «أُصلحت وتحقق إصلاحها». جزء الجوال (RA-MO-352) مقروء فقط.
- البناء: الخادم كما قيل؛ رئيسية ما بعد العرس ترسم «برنامج بعد العرس» بالقراءة.
- المنطق: اليوم بتوقيت صنعاء.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D124
- مرتبط بالسجل: RA-BE-182

### REQ-2137: D124 (Q-47)، «تأجل وما حددنا موعد» يمسح التاريخ ويوقف العد والتذكيرات
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:110 (Q-47)
- التاريخ: 2026-11-24
- المتطلب: خيار «تأجل وما حددنا موعد» يمسح التاريخ ويوقف العد والتذكيرات (الخيار أ).
- حالة المتطلب: قائم
- الملفات: `backend/src/wedding-plans/dto/update-wedding-plan.dto.ts`؛ `mobile/lib/features/wedding_plans/widgets/postpone_sheet.dart`
- الاختبار: `backend/test/wedding-date-move.test.ts`؛ `mobile/test/features/wedding_plans/postpone_sheet_test.dart` (تشغيل 12أ)
- الدليل: 2026-11-30: B5 نجح (««تأجل وما حددنا موعد» clears the day and moves nothing»، «a wedding day before today is refused when it is set or changed»)، وملف الجوال نجح في تشغيل 12أ.
- البناء: كما قيل.
- المنطق: يوم اليوم بتوقيت صنعاء ليس ماضيًا أيًّا كانت الساعة.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D124

### REQ-2138: D124 (Q-48)، ما يصل جوال المزود: الطلب الجديد وقبول العرض ورفضه واعتماد الحساب
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:111 (Q-48)؛ بند السجل RA-BE-186
- التاريخ: 2026-11-24
- المتطلب: الطلب الجديد وقبول العرض ورفضه واعتماد الحساب تصل جوال المزود، والتقييمات لا (الخيار أ).
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D127 (Q-60: «يحتاج تعديل» والإيقاف وقرار الاستلام ونتيجة الصور تصل أيضًا)
- الملفات: `backend/src/push/push-notification.policy.ts:47`
- الاختبار: `backend/test/provider-push.test.ts`
- الدليل: بند السجل RA-BE-186: «أُصلحت وتحقق إصلاحها». واليوم نجح في B2 «a new request splits: the customer's acknowledgement stays in the inbox, the provider's notice pushes».
- البناء: كما قيل، وزاد عليه Q-60.
- المنطق: كما في بند السجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D124
- مرتبط بالسجل: RA-BE-186

### REQ-2139: D124 (Q-50)، العمليات تقرأ البلاغات والإغلاق للمشرف بسبب يصل المبلِّغ
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:112 (Q-50)؛ بند السجل RA-AD-22
- التاريخ: 2026-11-24
- المتطلب: العمليات تقرأ البلاغات والمشرف يبقى بلا إيقاف؛ والإغلاق بسبب يُحفظ ويصل المبلِّغ (الخيار أ).
- حالة المتطلب: قائم
- الملفات: كما في بند السجل RA-AD-22
- الاختبار: `backend/test/conversation-report-closing.test.ts`، `backend/test/admin-owner-ports.test.ts`
- الدليل: بند السجل RA-AD-22: «أُصلحت جزئيًا». واليوم نجح في B5 ثمانية اختبارات Q-50 (منها «a report is not closed without the reason its reporter is told»). `STATUS.md` يعرض على رشاد أسماء أزرار غيّرها ترحيل النصوص.
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-ADMIN
- القرار: D124
- مرتبط بالسجل: RA-AD-22

### REQ-2140: D124 (Q-51)، كل مشارك يقرأ كل حجوزات الخطة بلا مبالغ، والتصرف لصاحب الطلب
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:114 (Q-51)؛ بند السجل RA-MO-338
- التاريخ: 2026-11-24
- المتطلب: كل مشارك يقرأ كل حجوزات الخطة بلا مبالغ في الموضعين، والتأكيد والإلغاء لصاحب الطلب (الخيار أ).
- حالة المتطلب: قائم
- الملفات: كما في بند السجل RA-MO-338
- الاختبار: `backend/test/bookings-service.test.ts`
- الدليل: بند السجل RA-MO-338: «أُصلحت ولم يكتمل التحقق». واليوم نجح في B2 «RA-MO-338: every participant reads the plan's bookings; acting stays with the request's side».
- البناء: كما في بند السجل.
- المنطق: كما في بند السجل.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D124
- مرتبط بالسجل: RA-MO-338

### REQ-2141: D124 (Q-52)، طلب الحذف من خارج التطبيق برمز واتساب ومهلة 30 يومًا
- الجزء: أسئلة D116 وD124
- المصدر: docs/archive/DESIGN_STATUS.md:115 (Q-52)
- التاريخ: 2026-11-25
- المتطلب: صفحة حذف على الموقع برمز واتساب على الرقم المسجّل، ثم مهلة الثلاثين يومًا نفسها ويلغيها الدخول؛ والبريد والرقم والجهة القانونية والقانون الحاكم من رشاد، وإصدار الصور يفشل ما دامت فارغة.
- حالة المتطلب: قائم
- الملفات: `deploy/public-site/` (صفحة الحذف)؛ `backend/test/web-account-deletion.test.ts`
- الاختبار: `backend/test/web-account-deletion.test.ts`؛ `deploy/public-site/delete-account-page.test.mjs`، `deploy/public-site/contact-render.test.mjs`
- الدليل: 2026-11-30: B5 نجح («the code is the deletion's own purpose, asked with the caller's address and phone»، «only the deletion's own code proves the number; a wrong one counts»، «the in-app request and the page's share one scheduling of the deletion»)، وP2 نجح 11 من 11 («the release check fails until every value is set»). لا بند Q-52 في السجل، ولا ملف `verify-archive-missed.md` اليوم، ففُحص هنا.
- البناء: كما قيل؛ القيم الأربع لم تُملأ (REQ-0117 «غير واضح»).
- المنطق: سليم؛ والنسخة المنشورة لا تصدر ما دامت القيم ناقصة.
- الحكم: جزئي
- المرحلة: P-RELEASE
- القرار: D124
