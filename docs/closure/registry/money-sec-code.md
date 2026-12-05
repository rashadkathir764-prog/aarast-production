# المال والأمان وجودة الكود

بنود تقارير وكلاء MONEY وSEC وCODE، وبنود TEST التي لا تخص الجوال ولا المعمارية.

### MONEY-01: رفض عرض يعيد سعره لعضو قد لا يحق له رؤية المال
- الجزء: المال
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 27)
- الملفات: `backend/src/marketplace/marketplace.service.ts:681-707` (`rejectQuoteOffer`)، `:985-1021` (`findAccessibleQuoteOfferOrThrow`)؛ `backend/src/marketplace/marketplace.presenter.ts:550-565`؛ `backend/test/quote-provider-notifications.test.ts`
- السبب الجذري: المقدِّم كان يعرض المال افتراضًا (`showFinancials = true`)، ومسار الرفض لا يمرر الرؤية.
- الحل الجذري: البحث عن العرض يقول هل يرى القارئ السعر، والقبول والرفض يمررانه، والرؤية صارت معاملًا إلزاميًا بلا افتراض في المقدِّمات الثلاثة (6ddc5fa58). والنداءات الأخرى التي سمّاها المصدر: `provider-dashboard.service.ts:1524` هو عرض المزود نفسه بسعره، وهذا صحيح.
- الدليل: 2026-11-30 على 05b3ca83c. زرع خطأ: `rejectQuoteOffer` يرد بالسعر دائمًا (`marketplace.service.ts:706` `showFinancials` ← `true`) ← `node --test -r ts-node/register test/quote-provider-notifications.test.ts` يفشل (17، فشل 1: «rejecting an offer as a member who does not read the money answers without its price»)؛ وبعد الإرجاع ينجح (17، فشل 0) (`evidence/MONEY-01/`). الاختبار يرفض عرضًا بعضو بلا حق المال من الخدمة نفسها ويقرأ الرد، فهو مسار العيب. أساس الخطورة (وقائع الخادم وحدها، لا سلوك الجوال): (1) من يصل: `PATCH :id/reject` (`marketplace.controller.ts:322-329`) لا يقبله الخادم إلا لمن يقرأ الخطة ولقسم المزودين فيها حياة، وهو إما يرى الخطة كلها أو صاحب هذا الطلب بعينه (`marketplace.service.ts:1000-1015`)، ثم لمن له إدارة المزودين (`quote-offer-rejection.ts:76`)؛ وللطلب الشخصي صاحبه وحده (`marketplace.service.ts:1017-1019`). فالواصل عضو مدعوّ في الخطة نفسها، لا غريب ولا عضو في خطة أخرى. (2) ما يتسرب قبل الإصلاح: `amount` و`currency` (`marketplace.presenter.ts:558-559`)، وأسعار بنود العرض (`modules/marketplace/public/quote-offer-versions.ts:99`)، وتغيّرات السعر في `changes` (`:118` و`:219-222`). (3) لمن: عضو لا تسمح صلاحيته بقراءة المال (`permission.service.ts:386` `canViewMoney` كاذبة)، وهذا ما تمنعه قاعدة المنتج «بيانات المال خاصة؛ لا يراها العضو المشترك إلا بإذن». هذا الأساس يدعم «عالية» لا «حرجة»: تسرب مال حقيقي لمن منعته الصلاحية، لكنه محصور في أعضاء الخطة نفسها وفي عرض واحد كل مرة. وتسرب الواجهة البرمجية قائم لمن يحمل الرمز مهما فعل الجوال. حالة الإنتاج: 6ddc5fa58 ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main` على الخادم، ثم إعادة تشغيل الأمر أعلاه بعد أي تغيير في `marketplace.service.ts`.
- المرحلة: P-RELEASE
- معيار القبول: رد رفض العرض لعضو بلا حق المال فيه `amount` و`currency` فارغان، ولا أسعار بنود ولا تغيرات سعر.
- القرار: الخطورة هنا «عالية» وهي دون «حرجة» المصدر؛ تُعرض الدرجة على رشاد ليقرّها أو يرفعها.
- حالة الوكيل: broken
- خطورة الوكيل: critical (privacy)

### MONEY-02: إعادة حجز عرض بعد إلغاء اتفاقه تترك حجزًا مؤكدًا بلا اتفاق حي
- الجزء: المال
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 28)
- الملفات: `backend/src/marketplace/quote-offer-acceptance.ts:406-417`؛ `backend/src/modules/finance/infrastructure/finance-port.service.ts` (`reopenCostFromAcceptedOffer`)؛ `backend/scripts/smoke/booking-smoke.ts:320-345`
- السبب الجذري: «اتفاق واحد لكل عرض» نُفّذ «أي صف بهذا العرض» أيًّا كانت حالته، فالصف الملغى يُعدّ موجودًا.
- الحل الجذري: طلب الحجز يعيد فتح اتفاق العرض الملغى تحت قفل صفه، بالحالة التي تعطيها دفعاته (0d7826445، D140).
- الدليل: 2026-11-30 على 05b3ca83c، على PostgreSQL حقيقي. زرع خطأ: شرط إعادة الفتح لا يتحقق أبدًا (`quote-offer-acceptance.ts:413`) ← `npm run -s smoke:booking` يفشل عند `booking-smoke.ts:337` (`'CANCELLED' !== 'OPEN'`)؛ وبعد الإرجاع ينجح (17 فحصًا، `exit=0`) (`evidence/MONEY-02/`). والفحص يرفض، ويلغي الاتفاق، ويطلب الحجز ثانية، ويؤكد، ثم يقرأ المال، وهو مسار العيب نفسه. سبب خفض الخطورة من حرجة: يحتاج المسار رفضًا ثم إلغاء الاتفاق ثم طلبًا ثانيًا ثم تأكيدًا، والنقص بمبلغ حجز واحد في خطة واحدة (LIVE_RISKS يقدّرها متوسطة). حالة الإنتاج: 0d7826445 ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main`، ثم `npm run -s smoke:booking` بعد أي تغيير في `quote-offer-acceptance.ts`.
- المرحلة: P-RELEASE
- معيار القبول: بعد الرفض والإلغاء وإعادة الطلب والتأكيد: اتفاق واحد مفتوح، و`costs.total` يشمله.
- القرار: D140 قرر إعادة فتح الاتفاق الملغى (الخيار الذي ترك المصدر قراره لرشاد).
- حالة الوكيل: wrong-logic
- خطورة الوكيل: critical (money understated)

### MONEY-03: «منها المهر» تحت الرقم الكبير في الرئيسية قد يكون أكبر من الرقم نفسه
- الجزء: المال
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 29)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:204-208`؛ `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart`
- السبب الجذري: كرت الرئيسية حسب جزء المهر من المهر نفسه (`mahr.total - mahr.settled`)، لا من نصيب صاحب الخطة الذي يرسله الخادم.
- الحل الجذري: الكرت يقرأ `outstanding.ownerMahr` من الخادم (`funding?.ownerMahrLeft`) لخطة الحساب وخطة الجوال (32707c9f8، D140).
- الدليل: 2026-11-30 على 05b3ca83c. زرع خطأ: `aarast_dashboard_money_card.dart:208` يعود `mahr.total - mahr.settled` ← `flutter test --no-pub` لستة ملفات (منها `dashboard_money_card_figures_test.dart`) يفشل (`+88 -1`: «Q-53 one figure leads the card a mahr the family pays is no part of what is on him»)؛ وبعد الإرجاع `+89: All tests passed!` (`evidence/MONEY-03/`). الاختبار يرسم الكرت بمهر تدفعه العائلة، وهو مثال المصدر. حالة الإنتاج: الجوال (القاعدة B): 32707c9f8 ليس في a3e6fe82d، ولم تُبنَ نسخة APK من `main` بعده.
- إثبات الإغلاق: نسخة APK جديدة من `main`، وإعادة تشغيل الأمر أعلاه بعد أي تغيير في الكرت.
- المرحلة: P-RELEASE
- معيار القبول: مهر تدفعه العائلة لا يظهر جزءًا من «المتبقي عليك» في الرئيسية ولا في تبويب المال.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: high

### MONEY-04: «متاح منها» تعني رقمين مختلفين داخل التطبيق
- الجزء: المال
- الخطورة: عالية
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 30)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:150`؛ `mobile/lib/features/finance/screens/money_overview_screen.budget_figures.dart:47-54`؛ `mobile/lib/features/finance/screens/money_overview_screen.items_view.dart:305-316`؛ `backend/src/dashboard/dashboard.service.ts` (`moneySummary.budgetLeft`)
- السبب الجذري: تسمية واحدة من حقلين، وتبويب البنود يحسب رقمه في الجوال.
- الحل الجذري: «متاح منها» هو `expected.budgetLeft` من الخادم في الرئيسية والملخص والبنود (32707c9f8، D140).
- الدليل: 2026-11-30 على 05b3ca83c، ثلاثة أخطاء مزروعة كل منها وحده، وكل مرة `flutter test --no-pub` للملفات الستة نفسها: (1) الرئيسية تعود إلى `remainingBudgetForDisplay` (`aarast_dashboard_money_card.dart:150`) ← يفشل (`+88 -1`: «the budget's free part is the one the money tab says») (`evidence/MONEY-04/home/`). (2) الملخص يترك `expected.budgetLeft` (`money_overview_screen.budget_figures.dart:50`) ← يفشل (`+88 -1`: «the budget's free part counts the estimates still open») (`evidence/MONEY-04/summary/`). (3) تبويب البنود يحسب الرقم في الجوال مرة أخرى (`money_overview_screen.items_view.dart:315`) ← ينجح (`+89`) (`evidence/MONEY-04/items/`)، وينجح أيضًا مع كل اختبارات `test/features/finance` و`test/features/home` و`test/features/wedding_plans` (`+637: All tests passed!`) (`evidence/MONEY-04/items-wide/`). وبعد كل إرجاع: `+89` و`+637` بلا فشل. فالرئيسية والملخص مثبتان، وتبويب البنود، وهو الشاشة التي كانت تقول الرقم الآخر في مثال المصدر، لا يثبته أي اختبار: النقطة 2 من القاعدة A ناقصة له. حالة الإنتاج: الجوال (القاعدة B): 32707c9f8 ليس في a3e6fe82d.
- إثبات الإغلاق: اختبار لتبويب البنود بميزانية 10 مليون، واتفاقات 4 مليون، وتقديرات مفتوحة 3 مليون، و`expected.budgetLeft` من الخادم: يقول 3 مليون، ويفشل إن حُسب الرقم في الجوال.
- المرحلة: P-TEST
- معيار القبول: الملخص والرئيسية والبنود تقول الرقم نفسه للتثبيت نفسه، وكل واحد منها يفشل له اختبار إن تُرك حقل الخادم.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: high

### MONEY-05: للخادم قاعدتان لما يطلبه موعد دفعة معلّق
- الجزء: المال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 31)
- الملفات: `backend/src/modules/finance/domain/payment-schedule-policy.ts:32-40` (`scheduleAmountDue`)؛ `backend/src/modules/finance/domain/money-timeline-policy.ts:106-126` (`openScheduleAmounts`)؛ `backend/src/wedding-costs/wedding-costs.service.ts:2475-2482`؛ `backend/src/modules/finance/infrastructure/finance-port.service.ts:69-74`، `:653`؛ `backend/src/modules/finance/infrastructure/money-picture.ts:310-314`
- السبب الجذري: مبلغ العرض وسقف وقت الدفع لم يُفصلا في دالة واحدة.
- الحل الجذري: يبقى `scheduleAmountDue` سقف الدفع، ويُرسل الجزء المفتوح المشترك (`openScheduleAmounts`) `amountDue` في ردود المواعيد وفي العدادات، وتُحذف النسخة في `finance-port`.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): ردود المواعيد (`wedding-costs.service.ts:2477`) وموعد «الدفعة القادمة» (`money-picture.ts:313`) وبنود الرئيسية والتذكيرات (`finance-port.service.ts:653` عبر `amountDueOf` في `:69-74`) كلها تقص كل موعد وحده بما بقي على الاتفاق، أما الخط الزمني فيقسم الباقي بين المواعيد (`money-timeline-policy.ts:106-126`). مثال المصدر: اتفاق 1000 دُفع منه 600، وموعدان 500 و600: الأولى تقول 400 و400، والثاني 400 ثم 0. لم يُشغَّل مثال على قاعدة.
- إثبات الإغلاق: اختبار خادم: موعدان على اتفاق واحد بعد دفعة مباشرة يعطيان الأرقام نفسها في المواعيد والالتزامات والرئيسية.
- المرحلة: P-MONEY
- معيار القبول: دالة واحدة للجزء المفتوح تقرؤها كل الردود، و`grep scheduleAmountDue` يجده في مسار الدفع وحده.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MONEY-06: الجوال يحسب أرقام المال بنفسه
- الجزء: المال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 32)
- الملفات: `mobile/lib/features/wedding_plans/screens/wedding_plan_dashboard_screen.dart:44-57`؛ `mobile/lib/features/finance/screens/money_overview_screen.payments.dart:163`، `:384`، `:581`؛ `mobile/lib/features/finance/screens/cost_details_screen.dart:204-213`؛ `mobile/lib/features/finance/screens/money_overview_screen.funding.dart:115`؛ `mobile/lib/features/finance/widgets/money_cover_words.dart:153`؛ `mobile/lib/features/finance/screens/money_overview_screen.items_view.dart:315`
- السبب الجذري: صورة المال من الخادم تنقصها هذه الحقول (دين C12، والمجموع لكل دافع، و«الزائد» لكل بند).
- الحل الجذري: تُضاف الحقول إلى `MoneyPicture` ويُحذف الحساب في Dart.
- الدليل: 2026-11-30 على 05b3ca83c: `grep -rn "fold<num>\|fold<double>\|fold(0" mobile/lib/features/finance mobile/lib/features/wedding_plans/widgets/dashboard` يجد 21 موضعًا، منها `afterWeddingFrom` (`wedding_plan_dashboard_screen.dart:57`: `paid = value(spent) + value(loanRepaid)`) و`_scheduledOver` (`cost_details_screen.dart:204-213`). بعضها في `finance_local_money_summary.dart` لخطة الجوال، وهو حساب مقصود لخطة بلا خادم.
- إثبات الإغلاق: grep لحساب المال في Dart في الملفات المذكورة لا يجد إلا خطة الجوال، واختبار التطابق يغطي الحقول الجديدة.
- المرحلة: P-MONEY
- معيار القبول: كل رقم مال على شاشة لخطة حساب يأتي من حقل في رد الخادم.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MONEY-07: Q-24 (نصيب صاحب الخطة من الاتفاق المشترك) مسجّل قرارًا ولم يُبنَ
- الجزء: المال
- الخطورة: متوسطة
- الحالة: مكررة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/money.txt (السطر 33)
- الملفات: `docs/project/DECISIONS.md:116` (D112 Q-24)؛ `backend/src/modules/finance/domain/payer-policy.ts:16`
- السبب الجذري: نص القرار لم يُصحَّح بعد التراجع عن العمل.
- الحل الجذري: يُصحَّح سطر Q-24 في D112 إلى ما يفعله الكود، أو يُبنى النصيب؛ يقرر رشاد.
- الدليل: 2026-11-30 على 05b3ca83c: `DECISIONS.md:116` ما زال يقول إن النصيب يُكتب مع الاتفاق، و`payer-policy.ts:16` يضع المشترك كله على صاحب الخطة. هو بند Q-24 نفسه، وهناك القرار والدليل.
- إثبات الإغلاق: كما في Q-24.
- المرحلة: P-DEC
- معيار القبول: كما في Q-24.
- مكرر من: Q-24
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MONEY-08: قد تُسجَّل دفعة مرتين حين يعيد الجوال إرسالها بعد نافذة الإعادة
- الجزء: المال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 34)
- الملفات: `backend/src/platform/idempotency/idempotency.interceptor.ts:98-103` (`IDEMPOTENCY_TTL_HOURS`، الافتراض 168)، `:330`؛ `backend/test/idempotency-interceptor.test.ts:560`؛ `mobile/lib/core/offline/sync_queue.dart`، `offline_sync_service.dart`
- السبب الجذري: عمر الإعادة في الخادم وعمر الطابور في الجوال غير مربوطين.
- الحل الجذري: تُحفظ مفاتيح المال على الأقل ما دام الجوال قد يحمل تغييرًا، أو يسأل الجوال صاحبه عن تغيير مال أقدم من النافذة.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): الرد المحفوظ ينتهي بعد 168 ساعة افتراضًا (`idempotency.interceptor.ts:98-103`، `:330`)، والاختبار «an expired completed key can be safely reused» (`idempotency-interceptor.test.ts:560`) يثبت أن المفتاح المنتهي يُكتب من جديد. والجوال لا يحدّ عمر الطابور: `grep -rn "Duration(days\|inDays\|createdAt.isBefore" mobile/lib/core/offline` لا يجد إلا حساب الدقائق للعرض (`offline_status_widgets.dart:579`). لم يُشغَّل فحص يعيد دفعة بعد انتهاء مفتاحها.
- إثبات الإغلاق: فحص على قاعدة معزولة: دفعة تُكتب، ثم يُعاد طلبها بالمفتاح نفسه بعد انتهاء نافذته، فلا تُكتب دفعة ثانية.
- المرحلة: P-MONEY
- معيار القبول: لا طريق يكتب دفعة مرتين من طلب واحد مهما تأخرت إعادته.
- حالة الوكيل: partial / unverified
- خطورة الوكيل: medium

### MONEY-09: الخادم يقبل دفعة بتاريخ في المستقبل
- الجزء: المال
- الخطورة: منخفضة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 35)
- الملفات: `backend/src/wedding-costs/wedding-costs.service.ts:905` (`paidAt: this.optionalDate(dto.paidAt, "paidAt") ?? new Date()`)؛ `mobile/lib/features/finance/widgets/payment_entry_form.dart:184` (`lastDate: DateUtils.dateOnly(now)`)
- السبب الجذري: القاعدة في الجوال وحده.
- الحل الجذري: يرفض الخادم `paidAt` بعد اليوم بتوقيت صنعاء، إن أكد رشاد القاعدة.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `wedding-costs.service.ts:905` يقبل أي تاريخ صالح، والجوال وحده يمنع ما بعد اليوم (`payment_entry_form.dart:184`).
- إثبات الإغلاق: اختبار واجهة يرسل `paidAt` غدًا فيُرفض بـ400، بعد القرار.
- المرحلة: P-DEC
- معيار القبول: قرار مكتوب، ثم اختبار يطابقه.
- القرار: هل يرفض الخادم دفعة تاريخها بعد اليوم (بتوقيت صنعاء)؟
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-10: الدفعات تتجاوز فحص «الخطة تنتظر الحذف»
- الجزء: المال
- الخطورة: منخفضة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 36)
- الملفات: `backend/src/modules/collaboration/internal/permission.service.ts:281-287`؛ `backend/test/owner-gaps-phase1.test.ts`
- السبب الجذري: خيار واحد (`settlement`) يتجاوز حالتين مختلفتين: الأرشفة وانتظار الحذف.
- الحل الجذري: مع `settlement` يبقى فحص انتظار الحذف (`if (!options?.settlement || isPlanDeletionPending(context.plan))`) (f8c3155d8).
- الدليل: 2026-11-30 على 05b3ca83c. زرع خطأ: الشرط يعود `if (!options?.settlement)` (`permission.service.ts:284`) ← `node --test -r ts-node/register test/owner-gaps-phase1.test.ts` يفشل (4، فشل 1: «settlement never writes into a plan waiting out its deletion»)؛ وبعد الإرجاع ينجح (4، فشل 0) (`evidence/MONEY-10/`). الاختبار يسدد في خطة تنتظر الحذف، وهو مسار العيب. حالة الإنتاج: f8c3155d8 ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main`، ثم الأمر أعلاه بعد أي تغيير في `permission.service.ts`.
- المرحلة: P-RELEASE
- معيار القبول: دفعة في خطة تنتظر الحذف ترد 409 `PLAN_DELETION_PENDING`.
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-11: حذف بند يكشف أن لغيرك اتفاقًا خاصًا عليه
- الجزء: المال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 37)
- الملفات: `backend/src/budget-categories/budget-categories.service.ts:389-394`؛ `backend/src/modules/finance/infrastructure/budget-category.repository.ts:104-106`؛ `backend/src/money/money-budget.service.ts:198-204`
- السبب الجذري: العدّ لا يطبّق مرشّح الخصوصية.
- الحل الجذري: يُعدّ ما يراه السائل وحده، أو يُرد رفض محايد.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `countBudgetCategoryCosts` (`budget-category.repository.ts:104-106`) هو `tx.weddingCost.count({ where: { budgetCategoryId: id } })` بلا مرشّح، ويُرد 409 «Move or delete this category costs…» (`budget-categories.service.ts:389-394`)، والقائمة نفسها تعدّ ما يراه السائل (`budget-category.repository.ts:35-41`، `scopedCostIds`). وحفظ الميزانية كاملة يرفض بند مستخدمًا بالعدّ غير المرشّح أيضًا (`money-budget.service.ts:198-204`، `_count.weddingCosts`). لم يُشغَّل مثال.
- إثبات الإغلاق: اختبار: للشريك اتفاق خاص على بند، وصاحب الخطة يحذف البند: لا 409 يكشفه.
- المرحلة: P-MONEY
- معيار القبول: لا رد من الخادم يختلف بوجود اتفاق خاص لغير السائل.
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-12: جواب المساعد لا يُفحص من «أقساط»
- الجزء: المال
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/money.txt (السطر 38)
- الملفات: `backend/src/dashboard/assistant/assistant.service.ts:339-345`؛ `backend/src/shared-kernel/copy/banned-words.ar.ts:7-17`؛ `backend/test/assistant.test.ts:933-949`
- السبب الجذري: الاعتماد على طاعة النموذج للتعليمة.
- الحل الجذري: جواب المساعد يمر بـ`withoutBannedWords` قبل أن يعود (f8c3155d8). يبقى أن يمسك المرشّح صيغ المفرد كلها، وأن يثبت اختبارٌ مسار الخدمة.
- الدليل: 2026-11-30 على 05b3ca83c. (1) الاختبار الذي أضافه الإصلاح (`assistant.test.ts:933-949`) يستدعي `withoutBannedWords` مباشرة، لا خدمة المساعد: زرعتُ إرجاع الجواب كما كتبه النموذج (`assistant.service.ts:344` `reply.text`) مع أربعة أخطاء أخرى، وشغّلت كل اختبارات الخادم دفعة واحدة `node --test -r ts-node/register test/*.test.ts` ← لم يفشل غير الاختبارين البيئيين اللذين يفشلان على القاعدة أيضًا (`evidence/NEW-04/planted-together/`)؛ والزرع وحده مع `test/assistant.test.ts` ← ينجح (34، فشل 0) (`evidence/MONEY-12/`). فالنقطتان 2 و3 من القاعدة A ناقصتان لمسار الخدمة. (2) المرشّح نفسه لا يمسك المفرد المصرّف: «قسطًا» و«قسطك» و«قسطه» و«قسطين» تمر كما هي، والجمع وحده يُستبدل (`evidence/MONEY-12/inflections/`). حالة الإنتاج: f8c3155d8 ليس في a3e6fe82d، فالجواب في الإنتاج يمر بلا مرشّح.
- إثبات الإغلاق: اختبار لخدمة المساعد بنموذج وهمي يرد «ادفع قسطك الأول»، فيعود الجواب بلا «قسط»، ويفشل إن أُزيل `withoutBannedWords` من `assistant.service.ts`.
- المرحلة: P-TEST
- معيار القبول: لا صيغة من «قسط» أو «أقساط» تصل في جواب المساعد، واختبار الخدمة يفشل بدون المرشّح.
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-13: كود ووثائق تدّعي ما ليس صحيحًا
- الجزء: المال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/money.txt (السطر 39)
- الملفات: `mobile/lib/features/finance/models/money_headline.dart:1-4`؛ `docs/project/MONEY_TERMS.md:62`؛ `mobile/lib/features/finance/models/wedding_cost.dart:389` (`dueSchedulesTotal`)؛ `mobile/test/features/finance/due_schedules_total_test.dart`
- السبب الجذري: بقايا إعادة هيكلة.
- الحل الجذري: تُصحَّح الوثيقة والتعليق، وتُحذف الدالة الميتة واختبارها.
- الدليل: 2026-11-30 على 05b3ca83c: `money_headline.dart:1-4` يقول إن كرت الرئيسية وملخص التبويب يقولان منه، و`MONEY_TERMS.md:62` يقول «بالنموذج المشترك `moneyHeadline`»، و`grep -rn "moneyHeadline(" mobile/lib` يجد نداءً واحدًا في الإنتاج (`money_overview_screen.answer.dart:195`). و`dueSchedulesTotal` (`wedding_cost.dart:389`) لا يناديه كود إنتاج (يذكره تعليق في `:275` وحده)، وله اختباره.
- إثبات الإغلاق: grep لـ`dueSchedulesTotal` لا يجد شيئًا، ونص `MONEY_TERMS.md` و`money_headline.dart` يطابق من ينادي `moneyHeadline`.
- المرحلة: P-MONEY
- معيار القبول: لا وثيقة ولا تعليق يدّعي استعمالًا لا يوجد.
- حالة الوكيل: wrong-logic (docs)
- خطورة الوكيل: low

### SEC-01: رموز واتساب للتطبيق كله يستنفدها غريب من ثلاث شبكات، فيتوقف الدخول برمز ورمز المدير للجميع
- الجزء: الأمان والخصوصية
- الخطورة: عالية
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 28)
- الملفات: `backend/src/modules/identity/internal/auth/otp-dispatch-quota.service.ts:300-390`؛ `backend/src/modules/identity/internal/auth/auth.service.ts:2416-2425` (`issueOtp`)، `:3121-3152` (`requestAdminPasswordReset`)، `:2351-2371` (`requestOtp`)؛ `backend/src/platform/config/runtime-environment.ts:26`؛ `deploy/aws/compose.yml:227`
- السبب الجذري: عدّاد واحد للتطبيق كله يصرفه من لا حساب له، وفي حد ثلاثة أضعاف سقف العنوان الواحد.
- الحل الجذري: رمز دخول المدير صار يُعدّ في يوم خاص به (40) (f8c3155d8). والباقي: اليوم العام نفسه (150، D92) يبقى يستنفده غريب، واستعادة كلمة مرور المدير ما زالت تُعدّ في اليوم العام. يقرر رشاد حد الرموز العامة.
- الدليل: 2026-11-30 على 05b3ca83c. (1) الجزء المُصلح يمر بالاختبار في خدمة الحصة وحدها: `test/otp-dispatch-quota.test.ts` «the administration's sign-in codes keep their own day» يستدعي `consume(..., 'ADMIN_SIGN_IN')` بيده. زرعتُ إرجاع رمز المدير إلى اليوم العام في مكان ربطه (`auth.service.ts:2423` دائمًا `"PUBLIC"`) مع أربعة أخطاء أخرى، وشغّلت كل اختبارات الخادم دفعة واحدة `node --test -r ts-node/register test/*.test.ts` ← 3351 اختبارًا، لم يفشل غير الاختبارين البيئيين اللذين يفشلان على القاعدة أيضًا (`evidence/NEW-04/planted-together/`)؛ والزرع نفسه وحده مع ملفات الرموز والمدير الخمسة (`otp-dispatch-quota` و`auth-otp-mode` و`admin-auth-session-security` و`admin-password-recovery` و`auth-challenge-cleanup`) ← كلها تنجح (21 و27 و11 و10 و2، فشل 0) (`evidence/SEC-01/`). فالنقطتان 2 و3 من القاعدة A ناقصتان للربط. (2) الباقي قائم: `requestAdminPasswordReset` يعدّ في اليوم العام (`auth.service.ts:3129`: `this.otpDispatchQuota.consume(phone, context)` بلا جمهور، فالافتراض `'PUBLIC'`)، واليوم العام نفسه (`otp-dispatch-quota.service.ts:375-388`) يصرفه `POST /api/v1/auth/otp/request` لأي رقم (`auth.service.ts:2351-2371`). (3) وحدود الرقم نفسه مشتركة بين اليومين، فيُقفل غريبٌ رمزَ مدير بعينه: انظر NEW-301. و`docs/project/STATUS.md:16` يذكر «حد الرموز العامة» و«استعادة كلمة مرور المدير» بين ما ينتظر رشاد. حالة الإنتاج: f8c3155d8 ليس في a3e6fe82d. (4) انظر NEW-936 (لا حارس واحد لما يخرج من الرقم) وNEW-937 (نافذة ثابتة ولا حد للدقيقة والساعة) وNEW-938 (توقف OpenWA يصرف الحصة)، من `studies/openwa.md` (2026-12-05).
- إثبات الإغلاق: اختبار لـ`AuthService` يبدأ دخول مدير بعد استنفاد اليوم العام ويصل إلى `mfaRequired: true`، ويفشل إن أُعيد `"PUBLIC"` في `auth.service.ts:2423`؛ وقرار مكتوب في اليوم العام واستعادة كلمة مرور المدير.
- المرحلة: P-DEC P-LIVE
- معيار القبول: بعد 150 رمزًا عامًا يصل المدير إلى رمزه في الدخول وفي استعادة كلمة المرور، ويثبت ذلك اختبار يمر بـ`AuthService`.
- القرار: هل يبقى حد الرموز العامة كما في D92 (150 لنافذة 24 ساعة يصرفها من لا حساب له)، وهل تُخرج استعادة كلمة مرور المدير منه كما خرج دخوله؟
- حالة الوكيل: broken
- خطورة الوكيل: high

### SEC-02: محو الحساب أو الخطة يُبقي عناوين الاتفاقات ومبالغها وعناوين المهام في سجل المساهمات للأبد
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 29)
- الملفات: `backend/src/modules/collaboration/infrastructure/collaboration-erasure.service.ts:7-35`؛ `backend/prisma/migrations/20261129130000_contribution_history_erasure/migration.sql`؛ `backend/scripts/smoke/account-deletion-smoke.ts:460-475`
- السبب الجذري: صُمم السجل تدقيقًا يُضاف إليه ولا يُمحى، بلا طريق محو.
- الحل الجذري: دالة القاعدة `aarast_erase_contribution_scope` تحذف أحداث نطاق خطة يحين محوها وحدها، والمحو يستدعيها ما دام النطاق يسمّي خطته، والترحيل يحذف أحداث الخطط الممحوة من قبل (0043ffd3a، D140).
- الدليل: 2026-11-30 على 05b3ca83c، على PostgreSQL حقيقي. زرع خطأ: حذف استدعاء الدالة من `collaboration-erasure.service.ts:18-25` ← `npm run -s smoke:account-deletion` يفشل («FAIL: the erased plan's history holds no event: no title, no amount»، `account-deletion-smoke.ts:470`)؛ وبعد الإرجاع ينجح (`Overall Result: PASS`) (`evidence/SEC-02/`). الفحص يمحو صاحب خطة فيها اتفاق مشارك ويعدّ أحداث نطاقها، وهو مسار العيب. ما لا يمحوه الإصلاح عمدًا: أحداث مشارك محا حسابه في خطة غيره تبقى، بقرار Q-22 («يبقى في الخطة»). سبب خفض الخطورة من عالية: بعد المحو لا يقرأ هذه الأحداث أحد (النطاق `DELETED`)، فالأثر بقاء بيانات في القاعدة لا كشفها لشخص. حالة الإنتاج: 0043ffd3a ليس في a3e6fe82d، ونشره يحمل ترحيلًا يحذف.
- إثبات الإغلاق: نشر `main` بترحيله، ثم على الخادم: `SELECT count(*) FROM "ContributionEvent" e JOIN "ContributorHistoryScope" s ON s.id=e."historyScopeId" WHERE s.status='DELETED'` يساوي 0 (قراءة يجريها رشاد).
- المرحلة: P-RELEASE
- معيار القبول: لا حدث في نطاق خطة ممحوة، والفحص أعلاه يفشل إن أُزيل استدعاء الدالة.
- حالة الوكيل: broken
- خطورة الوكيل: high

### SEC-03: بعد محو عضو، يُعرض رقم صاحب الخطة للمزودين دون موافقته
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 30)
- الملفات: `backend/src/modules/marketplace/infrastructure/marketplace-erasure.service.ts:274-286`؛ `backend/test/account-deletion.test.ts`؛ `backend/test/erasure-ports.test.ts`
- السبب الجذري: نقل الطلبات لصاحب الخطة نسخ موافقة العضو على مشاركة رقمه.
- الحل الجذري: النقل يضع `shareContact: false`، فرقم صاحب الخطة لا يصل إلا باختياره (0043ffd3a، D140).
- الدليل: 2026-11-30 على 05b3ca83c. زرع خطأ: حذف `shareContact: false` (`marketplace-erasure.service.ts:284`) ← `node --test -r ts-node/register test/account-deletion.test.ts` يفشل (19، فشل 1: «Q-22: a member's request in another person's plan passes to that plan's owner, who is told») و`test/erasure-ports.test.ts` يفشل (12، فشل 1: «Q-22: marketplace hands the requests of another person's plan to its owner»)؛ وبعد الإرجاع ينجحان (19 و12، فشل 0) (`evidence/SEC-03/`). الاختباران يمران بنقل الطلبات ويقرآن ما يُكتب، وهو مسار العيب. سبب خفض الخطورة من متوسطة: لا يقع إلا بعد محو عضو، وفي طلباته التي شارك فيها رقمه (LIVE_RISKS يقدّرها منخفضة). حالة الإنتاج: 0043ffd3a ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main`، ثم الأمران أعلاه بعد أي تغيير في `marketplace-erasure.service.ts`.
- المرحلة: P-RELEASE
- معيار القبول: بعد محو العضو يرد `GET /api/v1/provider/me/quote-requests/:id` بـ`contactPhone: null`.
- حالة الوكيل: broken
- خطورة الوكيل: medium

### SEC-04: رقم طرف الاتفاق يصل لمن يقرأ المال ولا يديره
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 31)
- الملفات: `backend/src/modules/finance/public/wedding-cost.presenter.ts:60-90`؛ `backend/src/wedding-costs/wedding-costs.service.ts`؛ `backend/test/wedding-cost-party-phone.test.ts`
- السبب الجذري: المقدِّم بلا مدخل صلاحية.
- الحل الجذري: مقدِّم الاتفاق يأخذ القرار معاملًا إلزاميًا، والقراءة تسأل صلاحية العضو، فلا رقم لمن لا يدير المال (6b6da09d6، D140).
- الدليل: 2026-11-30 على 05b3ca83c. زرع خطأ: `partyPhone: showPartyPhone || true ? …` (`wedding-cost.presenter.ts:87`) ← `node --test -r ts-node/register test/wedding-cost-party-phone.test.ts` يفشل (2، فشل 1: «a member who reads the money and does not manage it gets no party number»)؛ وبعد الإرجاع ينجح (2، فشل 0)؛ و`test/contributor-money-marketplace-scope.test.ts` ينجح في الحالتين (8) (`evidence/SEC-04/`). الاختبار يقرأ الاتفاقات بعضو يقرأ المال ولا يديره، وهو مسار العيب. سبب خفض الخطورة من متوسطة: الرقم رقم عمل لطرف (قاعة، مصور) يصل لعضو في الخطة له حق قراءة المال (LIVE_RISKS يقدّرها منخفضة). حالة الإنتاج: 6b6da09d6 ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main`، ثم الأمر أعلاه بعد أي تغيير في مقدِّم الاتفاق.
- المرحلة: P-RELEASE
- معيار القبول: `GET /api/v1/wedding-plans/:weddingPlanId/costs` لعضو `canViewMoney:true, canManageMoney:false` يرد كل `items[].partyPhone` فارغًا.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### SEC-05: شريك خُفّض إلى غير شريك يبقى في غرف المحادثة الحية
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 32)
- الملفات: `backend/src/modules/collaboration/internal/sharing.service.ts:1315-1349`؛ `backend/src/modules/messaging/infrastructure/messaging-participation.service.ts:68-81`؛ `backend/test/sharing-membership-journey.test.ts`؛ `backend/test/messaging-participation-port.test.ts`
- السبب الجذري: السحب كان يقع على فقد حق المزودين وحده، فتغيير الدور وحده لا يسحب شيئًا، والمقبس الحي يبقى في الغرفة.
- الحل الجذري: المراسلة تسمّي المحادثات التي يقرؤها العضو بصفته شريكًا فقط، وتغيير الحقوق يسحبها كما يسحب فقد حق المزودين (f3de39a3d).
- الدليل: 2026-11-30 على 05b3ca83c، خطآن مزروعان كل منهما وحده. (1) فرع «لم يعد شريكًا» لا يسحب شيئًا (`sharing.service.ts:1338` `revokedConversationIds = []`) ← `node --test -r ts-node/register test/sharing-membership-journey.test.ts` يفشل (14، فشل 1: «SEC-05: a partner made a helper who still manages providers leaves the live rooms of the plan's other conversations») (`evidence/SEC-05/`). (2) المراسلة لا تسمّي شيئًا (`messaging-participation.service.ts:74` يرد `[]` دائمًا) ← `test/messaging-participation-port.test.ts` يفشل (8، فشل 2) و`sharing-membership-journey.test.ts` يفشل (فشل 1) (`evidence/SEC-05/messaging/`). وبعد كل إرجاع ينجح الملفان (14 و8، فشل 0). الاختبار يغيّر دور الشريك إلى مساعد يبقى له حق المزودين، ويقرأ حدث سحب الغرف، وهو مسار العيب في الخادم. إغلاق المقبس نفسه عند الحدث يثبته فحص `smoke:phase2-conversation-revocation` (لم أشغّله هنا). حالة الإنتاج: f3de39a3d ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main`، ثم الأمران أعلاه بعد أي تغيير في تغيير الحقوق أو المراسلة.
- المرحلة: P-RELEASE
- معيار القبول: بعد `PATCH` الشريك إلى `{role:"FAMILY"}` لا تصل رسالة مزود في محادثة لم يطلبها إلى مقبسه.
- حالة الوكيل: broken
- خطورة الوكيل: medium

### SEC-06: مساعد بحق المهام يحرّك كل مهام الخطة المفتوحة، والخاصة منها
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 33)
- الملفات: `backend/src/tasks/tasks.service.ts:258-285`؛ `backend/src/modules/tasks/infrastructure/task-work.repository.ts:313-321`؛ `backend/src/tasks/tasks.controller.ts:50`
- السبب الجذري: الحارس الوحيد `assertTaskManageableInTransaction`، والاستعلام بلا مرشّح مشارك ولا مرشّح خاص.
- الحل الجذري: يُحصر المسار في صاحب الخطة والشريكين، أو يُرشَّح بـ`privateToUserId IS NULL OR = actor` ونطاق المشارك.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `tasks.service.ts:271-275` يطلب حق المهام وحده، والتعليق `:267-270` (RA-BE-116) يقول إن تحريك كل المهام لمن يدير المهام؛ و`task-work.repository.ts:318-320` `WHERE "weddingPlanId" = … AND "dueDate" >= … AND "status" IN ('TODO','IN_PROGRESS')` بلا `privateToUserId`. فمهمة خاصة لحساب آخر، وهي «غير موجودة» له في كل مسار آخر (`tasks.service.ts:991-993`)، تتحرك. ما يحدّ الوصول: لا نداء لهذا المسار في التطبيق (CODE-07)، فيلزم طلب مباشر للواجهة. لم يُشغَّل مثال.
- الإصلاح: 2026-12-05 (D148، DEC-13) في شجرة العمل، دون commit بعد: حُذف المسار `POST …/wedding-plans/:weddingPlanId/tasks/shift-due-dates` ودالته `shiftDueDates` في `tasks.controller.ts`، و`TasksService.shiftOpenDueDates`، و`ShiftTaskDatesDto`، وسكربت الدخان `task-shift-smoke.js` مع سطره في `package.json` و`all-smoke.js` و`phase0-source-guard.js` و`docs/SCRIPTS.md`. بقيت `shiftOpenTaskDates` (تأجيل العرس `moveOpenTasks`). الاختبار: `backend/test/http-routes-task-shift-removed.test.ts` («POST tasks/shift-due-dates is not a route: a signed-in owner gets 404 and nothing is called» و«the tasks service no longer has a stand-alone shift of every open task»)، وبقي `backend/test/wedding-date-move.test.ts` يثبت أن تأجيل العرس ينقل المهام المفتوحة. تنبيه: دالة تأجيل العرس نفسها تحرك المهام الخاصة لغير المؤجِّل أيضًا (سلوك صحيح بنص DEC-13).
- إثبات الإغلاق: عضو FAMILY بحق المهام يرسل `POST …/wedding-plans/:weddingPlanId/tasks/shift-due-dates {"days":730}`: يرد 403، أو يحرك مهامه وحدها، ومهمة خاصة لغيره لا تتحرك.
- المرحلة: P-LIVE
- معيار القبول: لا مسار يغيّر مهمة خاصة لحساب آخر.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### SEC-07: حق الضيوف يعيد كتابة عنوان العرس ورابط خريطته، ومسار المناسبات يحفظهما لحق تعديل الخطة
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 34)
- الملفات: `backend/src/guests/guest-rsvp.service.ts:817-849`؛ `backend/test/guest-rsvp.test.ts`
- السبب الجذري: مسار البطاقة يطلب حق الضيوف ثم يكتب مكان حدث العرس، وهو مكان يحميه حق تعديل الخطة.
- الحل الجذري: تغيير المكان من البطاقة يحتاج حق تعديل الخطة، وإلا 403 `INVITATION_CARD_PLACE_NEEDS_PLAN_RIGHT` (f8c3155d8).
- الدليل: 2026-11-30 على 05b3ca83c. زرع خطأ: حق الضيوف يكفي لتغيير المكان (`guest-rsvp.service.ts:836` `canManagePlan` ← `canManageGuests`) ← `node --test -r ts-node/register test/guest-rsvp.test.ts` يفشل (38، فشل 4، منها «a member with the guests right writes the card, not the wedding's place»)؛ وبعد الإرجاع ينجح (38، فشل 0) (`evidence/SEC-07/`). الاختبار يحفظ البطاقة بعضو له حق الضيوف وحده ويقرأ المكان، وهو مسار العيب. حالة الإنتاج: f8c3155d8 ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main`، ثم الأمر أعلاه بعد أي تغيير في البطاقة.
- المرحلة: P-RELEASE
- معيار القبول: عضو `canManageGuests:true, canEditPlan:false` يرسل `PUT .../guests/invitation-card {"mapUrl":"https://evil.example"}` فيرد 403.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### SEC-08: حساب المدير يسقط بيد من يملك واتساب المدير
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 35)
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts:3121-3152` (الطلب)، `:3236-3260` (التأكيد)، `:1462-1471` (الدخول)
- السبب الجذري: الاستعادة والعامل الثاني عامل واحد، فالاستيلاء على واتساب واحد أو شريحة واحدة يعطي المدير كله.
- الحل الجذري: قرار من رشاد: قناة ثانية للاستعادة (بريد المدير المربوط أو Google)، أو استعادة يوافق عليها مدير آخر.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `requestAdminPasswordReset` يثبت المدير برمز واتساب للرقم وحده (`auth.service.ts:3147-3152`، `OtpPurpose.ADMIN_RESET_PASSWORD`)، والدخول بعدها كلمة مرور والرمز نفسه (`:1462-1471`). و`docs/project/STATUS.md:16` يذكر «استعادة كلمة مرور المدير» بين القرارات المنتظرة.
- إثبات الإغلاق: الاستعادة تطلب شيئًا غير رمز الرقم، باختبار.
- المرحلة: P-DEC
- معيار القبول: قرار مكتوب، ثم اختبار يطابقه.
- القرار: بأي عامل ثانٍ تُستعاد كلمة مرور المدير: بريده المربوط، أو Google، أو موافقة مدير آخر؟
- حالة الوكيل: partial
- خطورة الوكيل: medium

### SEC-09: أخطاء التوزيع تتيح لمدير مال غير شريك أن يستنتج ميزانية صاحب الخطة
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 36)
- الملفات: `backend/src/budget-categories/budget-categories.service.ts:424-455`
- السبب الجذري: فحص ملاءمة التوزيع للميزانية العامة يرد بنصه على المشاركين.
- الحل الجذري: للمشاركين يُترك فحص الخطة كلها، أو يُرد رفض محايد واحد.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `budget-categories.service.ts:432-436` يرد «Set the general budget before allocating money to categories»، و`:446-455` يرد مخالفة «داخل الميزانية» لأي سائل، بلا نظر في كونه مشاركًا، و`money-summary` يخفي `totalBudget` عن المشاركين عمدًا. فطلبات `PATCH` متتالية بمبالغ مختلفة تحصر الميزانية. لم يُشغَّل مثال.
- إثبات الإغلاق: FINANCE_MANAGER يرسل `PATCH /api/v1/budget-categories/:id {"allocatedAmount":N}` بقيم متتالية فلا يستطيع حصر الميزانية.
- المرحلة: P-MONEY
- معيار القبول: الرد على المشارك لا يختلف باختلاف الميزانية العامة.
- حالة الوكيل: broken
- خطورة الوكيل: low

### SEC-10: اتفاق خاص لحساب آخر يكشف نفسه عبر 409
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: مكررة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 37)
- الملفات: `backend/src/modules/finance/infrastructure/budget-category.repository.ts:104-106`؛ `backend/src/budget-categories/budget-categories.service.ts:389-394`؛ `backend/src/money/money-budget.service.ts:198-204`
- السبب الجذري: العدّ بلا مرشّح خصوصية.
- الحل الجذري: كما في MONEY-11.
- الدليل: 2026-11-30 على 05b3ca83c: العيب نفسه الذي في MONEY-11 (العدّ غير المرشّح في `budget-category.repository.ts:105`، و`_count.weddingCosts` في `money-budget.service.ts:198-204`)، وهناك الدليل كاملًا.
- إثبات الإغلاق: كما في MONEY-11.
- المرحلة: P-MONEY
- معيار القبول: كما في MONEY-11.
- مكرر من: MONEY-11
- حالة الوكيل: broken
- خطورة الوكيل: low

### SEC-11: المساعد يبقى له تعديل المهمة وحذفها ما دام أُسندت إليه أو أكملها
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 38)
- الملفات: `backend/src/tasks/tasks.service.ts:983-1004` (`assertTaskInMutationScope`)
- السبب الجذري: المهمة المسندة تُعدّ من عمل المساعد، بلا حد زمني ولا مدة عضوية.
- الحل الجذري: قرار من رشاد: هل المهمة المسندة «عمل خاص» يحذفه المسند إليه ويعيد إسناده؟
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `tasks.service.ts:995` `if (task.assigneeUserId === actorUserId) return;`، و`:996-1002` يكتفي بأي `CREATED` أو `COMPLETED` في سجله.
- إثبات الإغلاق: اختبار يطابق القرار: مساعد أُسندت إليه مهمة ثم أُزيل إسناده يحاول حذفها.
- المرحلة: P-DEC
- معيار القبول: قرار مكتوب، واختبار يطابقه.
- القرار: هل يحذف المساعد مهمة أُسندت إليه أو أكملها، ويعيد إسنادها، بلا حد؟
- حالة الوكيل: unverified (rule)
- خطورة الوكيل: low

### SEC-12: أي أحد يلغي رمز الضحية المعلّق بطلب رمز جديد
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 39)
- الملفات: `backend/src/modules/identity/infrastructure/auth-otp.repository.ts:47-56` (`replaceActive`)؛ `backend/src/modules/identity/internal/auth/auth.service.ts:2351-2371`
- السبب الجذري: كل رمز جديد يستهلك كل رمز نشط للرقم والغرض نفسيهما.
- الحل الجذري: يبقى الرمز الذي بيد الضحية صالحًا مع الجديد، أو تُربط رموز `VERIFY_PHONE` بالحساب الطالب.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `replaceActive` يعلّم كل رمز نشط للرقم والغرض مستهلكًا (`auth-otp.repository.ts:50-56`) قبل إنشاء الجديد، و`requestOtp` العام يقبل `LOGIN` و`VERIFY_PHONE` لأي رقم (`auth.service.ts:2357-2365` يرفض أغراض المدير وحدها). الانتظار بين الرموز (60 ثانية) وسقف الرقم يحدّانه ولا يمنعان قفلًا موجّهًا (انظر NEW-301). وطلب `VERIFY_PHONE` العام والطلب من داخل الجلسة لربط رقم يتشاركان صف رمز واحد بمفتاح الرقم والغرض (`OtpCode` بلا حساب طالب)، فيُبطل أحدهما رمز الآخر: هذا ع10 في `studies/auth-methods.md`، وهو الحل الثاني في هذا البند (ربط الرمز بالحساب الطالب)، فلا بند مكرر له.
- إثبات الإغلاق: اختبار: الضحية تطلب رمزًا، ثم يطلب غريب رمزًا للرقم نفسه، فيبقى رمز الضحية مقبولًا.
- المرحلة: P-LIVE
- معيار القبول: طلب غريب لا يبطل رمزًا بيد صاحب الرقم.
- حالة الوكيل: broken
- خطورة الوكيل: low

### SEC-13: تسوية الدفعة تتجاوز قاعدة «تنتظر الحذف، للقراءة»
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: مكررة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 40)
- الملفات: `backend/src/modules/collaboration/internal/permission.service.ts:281-287`
- السبب الجذري: كما في MONEY-10.
- الحل الجذري: كما في MONEY-10 (f8c3155d8).
- الدليل: 2026-11-30 على 05b3ca83c: العيب نفسه الذي في MONEY-10، ورسالة الإصلاح f8c3155d8 تسمّيه «MONEY-10 (SEC-13)». الزرع وإعادة التشغيل في `evidence/MONEY-10/`.
- إثبات الإغلاق: كما في MONEY-10.
- المرحلة: P-RELEASE
- معيار القبول: كما في MONEY-10.
- مكرر من: MONEY-10
- حالة الوكيل: wrong-logic
- خطورة الوكيل: low

### SEC-14: نصّا 404 مختلفان يكشفان وجود معرف فرعي في خطة أخرى
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/sec.txt (السطر 41)
- الملفات: `backend/src/tasks/tasks.service.ts:869-877` (`findTaskOrThrow`)؛ `backend/src/guests/guests.service.ts:1334-1340` (`findGuestOrThrow`)؛ `backend/src/wedding-costs/wedding-costs.service.ts:2101-2109`
- السبب الجذري: البحث عن المعرف يرد قبل فحص الخطة.
- الحل الجذري: نص 404 واحد يُقرَّر بعد فحص الخطة.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `findTaskOrThrow` و`findGuestOrThrow` يردان «Task not found» و«Guest not found» لمعرف غير موجود قبل أي فحص للخطة، ومعرف حقيقي من خطة أخرى يمضي إلى فحص الخطة فيرد «Wedding plan not found». المعرفات عشوائية، فالأثر قليل.
- إثبات الإغلاق: اختبار: معرف غير موجود ومعرف من خطة أخرى يردان النص نفسه.
- المرحلة: P-RELEASE
- معيار القبول: رد 404 واحد للحالتين في المهام والضيوف والاتفاقات.
- حالة الوكيل: partial
- خطورة الوكيل: low

### CODE-01: فحص التذكير يقفل النظام كله في معاملة واحدة، كل خمس دقائق وكل ساعة
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 13)
- الملفات: `backend/src/notifications/notifications.service.ts:862-900`، `:1238` (`timeout: 120_000`)؛ `backend/src/notifications/notification-reminders.scheduler.ts:25`، `:40`؛ `backend/src/modules/identity/infrastructure/user-lifecycle-lock.repository.ts:21`، `:39`؛ `backend/prisma/migrations/20261129150000_task_reminder_time_index/migration.sql`
- السبب الجذري: الفحص يبدأ من «كل خطة حية» ثم يقفل كل شيء ويعيد قراءته، بدل أن يبدأ من الصفوف التي حان وقتها.
- الحل الجذري: فحص الخمس دقائق يبدأ من الخطط التي فيها مهمة حان «ذكّرني» لها، وبلا شيء لا يقفل شيئًا، وفهرس على `WeddingTask.reminderAt` (ae7815d4e). يبقى فحص الساعة كما هو.
- الدليل: 2026-11-30 على 05b3ca83c. (1) زرع خطأ: فرع البداية من وقت التذكير لا يتحقق (`notifications.service.ts:870`) ← `node --test -r ts-node/register test/task-due-reminders.test.ts` يفشل (12، فشل 1: «CODE-01: the five-minute scan with no «ذكّرني» time due locks no account and no plan»)، و`test/notification-owner-ports.test.ts` ينجح (6)؛ وبعد الإرجاع ينجحان (12 و6، فشل 0) (`evidence/CODE-01/`). (2) الفهرس: على قاعدة مؤقتة بكل ترحيلات 05b3ca83c يستعمل الاستعلام `WeddingTask_reminderAt_idx`، وبعد حذف الفهرس (الزرع) يصير قراءة كاملة للجدول (`evidence/CODE-09/`، ويُعاد من المستودع بـ`explain-indexes.js` هناك). وهذا الفهرس أيضًا بلا حارس: حذفه من المخطط والترحيل معًا لا يُفشل `schema-equivalence`، فالإصلاح مثبت الآن ولا شيء يمنع رجوعه. (3) الباقي قائم: فحص الساعة ما زال يبدأ من كل خطط `PLANNING` و`ARCHIVED` (`notifications.service.ts:877-880`) ثم يقفل حسابات أصحابها وأعضائها كلهم (`:893`)، والقفل يبني `IN (${Prisma.join(sortedUserIds)})` بمعامل لكل حساب (`user-lifecycle-lock.repository.ts:21`، `:39`)، والمعاملة مهلتها 120 ثانية (`:1238`). سبب خفض الخطورة من عالية: لا عطل بحجم اليوم، والمصدر نفسه يقول «fine at today's volume» (LIVE_RISKS يقدّرها منخفضة). حالة الإنتاج: ae7815d4e ليس في a3e6fe82d.
- إثبات الإغلاق: قاعدة اختبار بنحو 5 آلاف خطة و10 آلاف عضو: زمن فحص الساعة، وتعديلات خطط بالتوازي لا تنتظره، و`EXPLAIN` لاستعلامات البداية.
- المرحلة: P-OPS
- معيار القبول: فحص الساعة يبدأ من الصفوف التي حان وقتها، ويقفل خطة واحدة في كل معاملة قصيرة، ويوجد فحص آلي يفشل إن غاب `WeddingTask_reminderAt_idx` عن المخطط أو عن القاعدة المبنية من الترحيلات (يُكتب في مرحلة لاحقة؛ لم يُكتب هنا).
- حالة الوكيل: partial (fine at today's volume, fails at scale)
- خطورة الوكيل: high

### CODE-02: كل سياق مقسوم على مجلدين بأسماء مختلفة وتخطيطين
- الجزء: جودة الكود
- الخطورة: عالية
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/code.txt (السطر 14)
- الملفات: `ARCHITECTURE.md:9-25`؛ `backend/src/*` مقابل `backend/src/modules/*`؛ `backend/src/tasks/tasks.service.ts:87`
- السبب الجذري: نقل توقف في منتصفه.
- الحل الجذري: قرار من رشاد بإكماله (مجلد واحد لكل سياق، سياقًا سياقًا، مع تحديث بيانات البوابات بإذنه) أو باعتماد الحال.
- الدليل: 2026-11-30 على 05b3ca83c: `ls backend/src` يجد مجلدات جذرية للأعمال (`wedding-costs` و`money` و`budget-categories` و`conversations` و`dashboard` و`timeline` و`admin` و`push` وغيرها) بجانب `backend/src/modules/` بأسماء السياقات (`finance` و`messaging` و`insights` و`backoffice` و`notifications`)، و`ARCHITECTURE.md:9-25` يقول إن السياق «اتحاد مجلده الجذري و`src/modules/<context>`». و`tasks.service.ts:87` يستورد `../modules/tasks/infrastructure/task-work.repository`. و`docs/project/STATUS.md:16` يذكر «خريطة إعادة الهيكلة (إكمال أو اعتماد)» بين القرارات المنتظرة.
- إثبات الإغلاق: كل سياق تحت مجلد واحد ولا مجلد أعمال في الجذر، أو قرار مكتوب يعتمد الحال.
- المرحلة: P-DEC P-ARCH
- معيار القبول: قرار مكتوب، ثم بنية تطابقه.
- القرار: يُكمَل النقل إلى مجلد واحد لكل سياق، أم يُعتمد الحال ويُكتب في `ARCHITECTURE.md`؟
- حالة الوكيل: works-proven (as a trip hazard)
- خطورة الوكيل: high (handover)

### CODE-03: ملفات مصدر مثبّتة ببصمة SHA-256 تدفع التحقق خارج كائنات الطلب
- الجزء: جودة الكود
- الخطورة: عالية
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/code.txt (السطر 15)
- الملفات: `backend/architecture/r12b-planning-public-contracts.json`؛ `backend/architecture/r12c-zero-cross-context-dependencies.json`؛ `backend/scripts/architecture/r12b-planning-public-contracts-scan.cjs`؛ `backend/src/tasks/dto/create-plan-task.dto.ts:20`؛ `backend/src/wedding-plans/wedding-plans.service.ts:821-847`
- السبب الجذري: البوابات تثبّت بايتات الملف بدل السلوك.
- الحل الجذري: 32707c9f8 جعل اختبار معمارية واحدًا يقرأ ملف عقد الرئيسية عند حفظ السلالة بدل بصمته الحية. والباقي: قرار من رشاد باستبدال تثبيت البايتات باختبارات عقد سلوكية، ثم إعادة القواعد إلى كائنات الطلب.
- الدليل: 2026-11-30 على 05b3ca83c. سطر تعليق واحد في `backend/src/tasks/dto/create-task.dto.ts`، بلا أي تغيير في قاعدة ← `node scripts/architecture/r12b-planning-public-contracts-scan.cjs --check` يخرج `exit=2` («ERROR - R12B Planning public contracts validation failed»)؛ وبعد الإرجاع `exit=0` («PASS - R12B Planning public contracts: stage=strict (closed)…») (`evidence/CODE-03/`). البصمات باقية: 191 حقل `sha256` في `r12b-planning-public-contracts.json` و309 في `r12c-zero-cross-context-dependencies.json`. والالتفاف باقٍ: `CreatePlanTaskDto extends CreateTaskDto` (`create-plan-task.dto.ts:20`)، وفحوص الطول في الخدمة (`wedding-plans.service.ts:821-847`، `withinLength`).
- إثبات الإغلاق: تغيير قاعدة في كائن طلب يُبقي البوابات خضراء، واختبار سلوك يمسك تراجعًا حقيقيًا.
- المرحلة: P-DEC P-ARCH
- معيار القبول: تعليق في كائن طلب لا يُفشل بوابة، وتغيير قاعدة فيه يُفشل اختبار سلوك.
- القرار: هل تُستبدل بصمات ملفات R12B وR12C باختبارات عقد سلوكية؟ السؤال في DEC-05 في `docs/closure/DECISIONS_PENDING.md` (تقاعد فحوص المعمارية التي تفحص نفسها، ومنها r12b وr12c ببدائل).
- حالة الوكيل: works-proven
- خطورة الوكيل: high (handover)

### CODE-04: الرقم نفسه يُحسب مرتين في كل سياق، وزوج منها يختلف فعلًا
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 16)
- الملفات: `backend/src/modules/finance/infrastructure/money-picture.ts:184-197`؛ `backend/src/dashboard/dashboard.service.ts`؛ `backend/src/shared-kernel/time/business-day.ts` (`paymentDueSoonEnd`)؛ `backend/test/payment-due-soon-window.test.ts:22-30`؛ `backend/src/modules/guests/infrastructure/guests-port.service.ts:43`؛ `backend/src/guests/guests.service.ts:841`، `:860-864`، `:1187`؛ `backend/src/modules/tasks/infrastructure/tasks-port.service.ts:133-145`
- السبب الجذري: لا دالة واحدة مالكة لكل رقم.
- الحل الجذري: «قريبًا» نافذة واحدة في `shared-kernel/time` يقرؤها الطرفان (f8c3155d8). والباقي: عدّادات المهام والضيوف مرتان، وقاعدتا «ضيف ناقص»، وأسماء متعددة للرقم الواحد.
- الدليل: 2026-11-30 على 05b3ca83c. (1) زرع خطأ في السطر الذي يحرسه الاختبار: `money-picture.ts:185` يعود إلى بداية اليوم السابع ← `node --test -r ts-node/register test/payment-due-soon-window.test.ts` يفشل (2، فشل 1: «the home and the money tab read the one window»)، و`money-tab-rules.test.ts` (32) و`dashboard-summary-presenter.test.ts` (22) ينجحان؛ وبعد الإرجاع تنجح الثلاثة (`evidence/CODE-04/`). لكن الاختبار الذي فشل يطابق نص المصدر بتعبير نمطي (`payment-due-soon-window.test.ts:22-30`، `assert.match(source, /const dueSoonEnd = paymentDueSoonEnd\(today\);/)`). فزرعتُ الخطأ في السلوك مع بقاء السطر المحروس: مرشّح «قريبًا» في `money-picture.ts:196` يُسقط اليوم السابع، مع أربعة أخطاء أخرى، وشغّلت كل اختبارات الخادم ← لم يفشل غير الاختبارين البيئيين (`evidence/NEW-04/planted-together/`)؛ والزرع وحده مع الملفات الثلاثة ← تنجح (2 و22 و32) (`evidence/CODE-04/behaviour/`). فلا اختبار يمر بصورة المال بموعد بعد سبعة أيام: النقطة 3 من القاعدة A ناقصة. (2) الباقي قائم: الضيف الناقص في منفذ الرئيسية `name: ''` (`guests-port.service.ts:43`) وفي الخدمة `!guest.name.trim()` (`guests.service.ts:841`، `:1187`)؛ والملخص يرد `confirmedGuests` و`declinedGuests` و`notAttending` لرقمين (`guests.service.ts:860-864`)؛ وعدّادات المهام في المنفذ عدّ SQL (`tasks-port.service.ts:133-145`) وفي الخدمة حلقة. سبب خفض الخطورة من عالية: الزوج الذي اختلف فعلًا («قريبًا») مُصلح على `main`، والباقي ازدواج لم يُرَ له اختلاف ظاهر. حالة الإنتاج: f8c3155d8 ليس في a3e6fe82d.
- إثبات الإغلاق: اختبار وحدة لصورة المال وللرئيسية بموعد بعد سبعة أيام تمامًا، يفشل إن أُسقط اليوم السابع من أي مرشّح؛ وتثبيت ضيوف ومهام واحد يُقرأ من الطرفين.
- المرحلة: P-TEST
- معيار القبول: كل رقم له دالة واحدة يقرؤها المنفذ والملخص، والاختبار يمر بالسلوك لا بنص المصدر.
- حالة الوكيل: wrong-logic (due-soon, from reading; not run); partial (the others)
- خطورة الوكيل: medium-high

### CODE-05: نحو عشر كتابات يدوية ليوم العمل بتوقيت UTC+3
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 17)
- الملفات: `backend/src/shared-kernel/time/business-day.ts:1`؛ `backend/src/modules/finance/infrastructure/money-picture.ts:599-607`؛ `backend/src/wedding-costs/wedding-costs.service.ts:2606-2613`؛ `backend/src/marketplace/booking-policy.ts:34`؛ `backend/src/modules/finance/domain/money-timeline-policy.ts:5`؛ `backend/src/modules/guests/domain/guest-invitations.ts:212`؛ `backend/src/modules/marketplace/public/featured-placement.ts:20`؛ `backend/src/modules/planning/domain/plan-event-rules.ts:153`؛ `backend/src/shared-kernel/time/quiet-hours.ts:7`؛ `backend/src/shared-kernel/voice/day-words.ts:14`
- السبب الجذري: لا وحدة وقت واحدة مفروضة.
- الحل الجذري: يبقى `business-day.ts` (ومعه مساعد لليوم المحفوظ `@db.Date`)، ويُستورد في كل مكان.
- الدليل: 2026-11-30 على 05b3ca83c: `grep -rn "3 \* 60 \* 60 \* 1000" backend/src` يجد 12 سطرًا في 10 ملفات (المذكورة)، و`startOfTodayInRiyadh` مكتوب في `money-picture.ts:599` وفي `wedding-costs.service.ts` (نسخة خاصة تُستدعى في `:1300` و`:2492`).
- إثبات الإغلاق: grep لثابت الفرق يجد ملفًا واحدًا.
- المرحلة: P-ARCH
- معيار القبول: يوم العمل يُحسب في `shared-kernel/time` وحده.
- حالة الوكيل: works-proven (duplication)
- خطورة الوكيل: medium

### CODE-06: خدمات ضخمة، ونسخة ثانية من تحقق المال في استيراد الخطة
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 18)
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts` (3625 سطرًا)؛ `backend/src/modules/collaboration/internal/sharing.service.ts` (2865)؛ `backend/src/wedding-costs/wedding-costs.service.ts` (2655)؛ `backend/src/provider-dashboard/provider-dashboard.service.ts` (2466)؛ `backend/src/notifications/notifications.service.ts` (2324)؛ `backend/src/wedding-plans/wedding-plans.service.ts:615` (`importLocalPlan`)
- السبب الجذري: أُضيفت الميزات حيث كان الكود.
- الحل الجذري: تقسيم على الحدود التي سمّاها المصدر، صنف لكل حد، والاستيراد يستدعي محقق المال عبر منفذ المال، ومحلل نصوص وتواريخ واحد في `shared-kernel`.
- الدليل: 2026-11-30 على 05b3ca83c: `wc -l` يعطي الأحجام المذكورة (أكبر مما في المصدر)، و`importLocalPlan` يبدأ في `wedding-plans.service.ts:615`، و15 ملفًا في `backend/src` تكتب `private optionalDate|requiredText|optionalText` لنفسها (`grep -rln`).
- إثبات الإغلاق: الأحجام تنقص، ومحقق واحد يقرؤه الاستيراد و`wedding-costs`.
- المرحلة: P-ARCH
- معيار القبول: لا ملف خدمة فوق حد يقرره رشاد، ومحلل التاريخ واحد.
- حالة الوكيل: works-proven
- خطورة الوكيل: medium (handover)

### CODE-07: نقاط وصول ميتة وكود ميت، بعضه تبقيه الاختبارات حيًا
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 19)
- الملفات: `backend/src/modules/identity/api/me.controller.ts`؛ `backend/src/modules/identity/api/auth.controller.ts:406`؛ `backend/src/tasks/tasks.controller.ts:50`؛ `backend/src/admin/admin.controller.ts:75`؛ `admin-web/src/features/dashboard/api.ts:61-65`
- السبب الجذري: لا شيء يفحص وجود من ينادي.
- الحل الجذري: بعد موافقة رشاد يُحذف كل مسار مع خدماته واختباراته، أو يُوصل.
- الدليل: 2026-11-30 على 05b3ca83c: المسارات `POST /api/v1/auth/logout-all` (`auth.controller.ts:406`) و`POST …/tasks/shift-due-dates` (`tasks.controller.ts:50`) و`GET /admin/reports/overview` (`admin.controller.ts:75`) ما زالت موجودة، و`grep -rn "logout-all\|shift-due-dates\|reports/overview"` في `mobile/lib` و`admin-web/src` لا يجد إلا `getReportOverview` في `admin-web/src/features/dashboard/api.ts:61`، وهذه لا يناديها أحد. ولم أُعد فحص بقية القائمة واحدًا واحدًا.
- الإصلاح: 2026-12-05 (D148، DEC-13) جزئي، في شجرة العمل دون commit بعد: حُذف من القائمة مسار `POST …/tasks/shift-due-dates` وحده، بالاختبار `backend/test/http-routes-task-shift-removed.test.ts`. بقية المسارات (`logout-all` و`/admin/reports/overview` و`me.controller.ts` وغيرها) لم تُقرَّر بعد، فالبند يبقى مفتوحًا.
- إثبات الإغلاق: الفحص نفسه لا يجد مسارًا بلا من ينادي.
- المرحلة: P-ARCH
- معيار القبول: قائمة المسارات بلا نداء فارغة، أو كل مسار فيها موافق عليه بقرار.
- القرار: أي هذه المسارات يُحذف وأيها يُوصل؟
- حالة الوكيل: works-proven
- خطورة الوكيل: medium

### CODE-08: صف واحد لحصة الرموز في معاملة SERIALIZABLE يحوّل الدخولات المتزامنة إلى «تعذّر الإرسال»
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 20)
- الملفات: `backend/src/modules/identity/infrastructure/otp-dispatch-quota.repository.ts:42-110`؛ `backend/scripts/smoke/phase2-auth-lifecycle-concurrency-smoke.ts`
- السبب الجذري: عزل Serializable لزيادة ذرّية.
- الحل الجذري: كل عدّ زيادة ذرّية واحدة ترد الصف كما صار، والرفض يرجع العدّات قبله، بعزل Read Committed (038424eae).
- الدليل: 2026-11-30 على 05b3ca83c، على PostgreSQL حقيقي. زرع خطأ: العزل `Serializable` مرة أخرى (`otp-dispatch-quota.repository.ts:110`) ← `npm run -s smoke:phase2-auth-lifecycle-concurrency` يفشل («concurrent sign-in codes were refused»، 13 ردًا «لم نتمكن من إرسال الرمز على واتساب…» من 20 دخولًا متزامنًا)؛ وبعد الإرجاع ينجح (`PASS - Authentication lifecycle serializes account changes…`) (`evidence/CODE-08/`). الفحص يرسل عشرين دخولًا في اللحظة نفسها، وهو مسار العيب. حالة الإنتاج: 038424eae ليس في a3e6fe82d.
- إثبات الإغلاق: نشر `main`، ثم الفحص أعلاه بعد أي تغيير في حصة الرموز.
- المرحلة: P-RELEASE
- معيار القبول: 50 طلب رمز متوازيًا لأرقام مختلفة: صفر `OTP_DELIVERY_UNAVAILABLE`.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### CODE-09: لا فهرس على `SharedMember.userId`، وهو في المسار الساخن
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 21)
- الملفات: `backend/prisma/schema/collaboration.prisma:127`؛ `backend/prisma/migrations/20261129140000_shared_member_user_index/migration.sql`
- السبب الجذري: لم يُضف الفهرس قط.
- الحل الجذري: ترحيل جديد بـ`@@index([userId])` (f3de39a3d).
- الدليل: 2026-11-30: قاعدة مؤقتة على PostgreSQL المحلي بكل ترحيلات 05b3ca83c (156)، وفحص التسلسل مطفأ: `EXPLAIN SELECT "weddingPlanId" FROM "SharedMember" WHERE "userId" = …` يستعمل `Bitmap Index Scan on "SharedMember_userId_idx"` (كلفة 4.17). زرع الخطأ: `DROP INDEX "SharedMember_userId_idx"` (المخطط قبل الإصلاح) ← الخطة تقرأ المفتاح الفريد الذي يبدأ بـ`weddingPlanId` كله (`SharedMember_weddingPlanId_userId_key`، كلفة 7.97). ثم حُذفت القاعدة. التجربة تُعاد من المستودع وحده: `explain-indexes.js` ومعه `command.txt` و`result.txt` في `evidence/CODE-09/`، وأُعيد تشغيلها بنسختها هناك في 2026-11-30 بالنتيجة نفسها. وهي زرع من الطريق (أ) من القاعدة A: العيب هو `DROP INDEX` داخل السكربت نفسه، فلا `change.patch` لأن لا ملف منتج تغيّر. وفحص تطابق الترحيلات والمخطط نجح على القاعدة (`evidence/TEST-05/`)، لكنه لا يحرس الفهرس: لو حُذف الفهرس من المخطط ومن الترحيل معًا لبقيا متطابقين ولم يفشل. فالإصلاح مثبت الآن، ولا شيء في الاختبارات يمنع رجوعه. حد الدليل: الجداول فارغة، فهو يثبت أي فهرس تستعمله الخطة، لا الزمن بحجم الإنتاج. حالة الإنتاج: f3de39a3d ليس في a3e6fe82d، ونشره يحمل الترحيل.
- إثبات الإغلاق: بعد النشر، `EXPLAIN` على الخادم يُظهر `SharedMember_userId_idx` (قراءة يجريها رشاد).
- المرحلة: P-RELEASE
- معيار القبول: قراءة العضويات بـ`userId` تستعمل `SharedMember_userId_idx`، ويوجد فحص آلي يفشل إن غاب هذا الفهرس عن المخطط أو عن القاعدة المبنية من الترحيلات (يُكتب في مرحلة لاحقة؛ لم يُكتب هنا).
- حالة الوكيل: partial
- خطورة الوكيل: medium

### CODE-10: ثلاثة مقدِّمات للعرض بقواعد خصوصية مختلفة
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 22)
- الملفات: `backend/src/marketplace/marketplace.presenter.ts:490-545`؛ `backend/src/conversations/conversations.service.ts:1233-1282`؛ `backend/src/provider-dashboard/provider-dashboard.service.ts:2446-2465`
- السبب الجذري: مفهوم واحد بثلاثة مقدِّمات.
- الحل الجذري: مقدِّم واحد للطلب والعرض بحقول صريحة وكائن رؤية واحد، ويُسأل رشاد عن قاعدة `contactName`.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `toQuoteResponse` يرد `contactName: quote.contactName` بلا فحص (`marketplace.presenter.ts:511`) ويحجب الرقم وحده؛ ومقدِّم المحادثة ينشر `...safe` (`conversations.service.ts:1248`، `:1256`)، فأي عمود جديد يخرج افتراضًا، ويحجب `contactName` بـ`canViewContact` (`:1280`)؛ و`toQuoteOfferResponse` في لوحة المزود (`provider-dashboard.service.ts:2446-2465`) نسخة من مقدِّم السوق بالمال كاملًا (وهو حقه لعرضه).
- إثبات الإغلاق: اختبار لقطات لحقول كل جمهور.
- المرحلة: P-ARCH
- معيار القبول: مقدِّم واحد، وقائمة حقول صريحة لا نشر فيها.
- القرار: هل يُعرض اسم صاحب الطلب (`contactName`) لمن لا يرى رقمه؟
- حالة الوكيل: wrong-logic (inconsistency proven; which rule is right is the owner's)
- خطورة الوكيل: medium

### CODE-11: عقد الأخطاء تخمين بالحروف العربية، وقيمة تعداد خاطئة في الاستعلام تعطي 500
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 23)
- الملفات: `backend/src/notifications/notifications.service.ts:2241-2250`؛ `backend/src/notifications/notifications.controller.ts:29-33`؛ `backend/src/marketplace/bookings.controller.ts:95`؛ `admin-web/src/platform/api/client.ts:247`، `:260-261`؛ `mobile/lib/core/network/api_client.dart:991`
- السبب الجذري: لا فهرس أخطاء، ومعاملات الاستعلام خارج كائنات الطلب.
- الحل الجذري: نوع إشعار مجهول في صندوق الإشعارات صار 400 `NOTIFICATION_TYPE_UNKNOWN` (f3de39a3d). والباقي: كائنات طلب للاستعلام، وأخطاء برموز وفهرس نصوص، وأخطاء التحقق 400.
- الدليل: 2026-11-30 على 05b3ca83c. (1) زرع خطأ: فحص النوع لا يتحقق أبدًا (`notifications.service.ts:2244`) ← `node --test -r ts-node/register test/notification-logic.test.ts` يفشل (13، فشل 1: «CODE-11: an unknown notice type in the inbox filter is a 400, not a database error»)؛ وبعد الإرجاع ينجح (13، فشل 0) (`evidence/CODE-11/`). (2) الباقي قائم: العميلان يعرضان رسالة الخادم إن كان فيها حرف عربي فقط (`admin-web/src/platform/api/client.ts:247`، `:260-261`؛ `mobile/lib/core/network/api_client.dart:991`)؛ و`grep` يعدّ 526 `throw new …Exception("…")` بنص خام مقابل 128 بكائن برمز في `backend/src`؛ ومعاملات استعلام خام باقية (`notifications.controller.ts:29-33`، `bookings.controller.ts:95` `@Query("month") month: string`). حالة الإنتاج: f3de39a3d ليس في a3e6fe82d.
- إثبات الإغلاق: `?type=FOO` و`?month=FOO` يردان 400، وفحص يجد صفرًا من `throw` بنص خام.
- المرحلة: P-ARCH
- معيار القبول: كل رفض من الخادم برمز، والعميلان يقرآن الرمز لا الحروف.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### CODE-12: قفل صندوق الأحداث القديم يُحسب من حجز الدفعة كلها، فيرسل مرتين حين يتعدد الخادم
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 24)
- الملفات: `backend/src/platform/outbox/outbox.worker.ts:15-17`، `:60-90`؛ `backend/src/push/firebase-push.client.ts`؛ `deploy/aws/compose.yml:157`
- السبب الجذري: عمر القفل للدفعة لا للحدث.
- الحل الجذري: دفعات أصغر، أو تجديد `lockedAt` لكل حدث، ومهلة على FCM.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): `batchSize = 100` و`staleLockMs = 2 * 60_000` (`outbox.worker.ts:15-17`)، والحجز يضع `"lockedAt" = NOW()` للدفعة كلها (`:80-84`). سبب خفض الخطورة من متوسطة: في الإنتاج خادم واحد (`deploy/aws/compose.yml:157`)، فلا عامل ثانٍ يعيد حجز ذيل الدفعة اليوم.
- إثبات الإغلاق: عاملان على مستقبل بطيء وهمي: كل تنبيه يُرسل مرة.
- المرحلة: P-OPS
- معيار القبول: لا حدث يُرسل مرتين بعاملين.
- حالة الوكيل: partial (latent: one backend today, deploy/aws/compose.yml:157)
- خطورة الوكيل: low-med

### CODE-13: طريقتان لتجنب حفظ رمز حامل في جدول الإعادة
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 25)
- الملفات: `backend/src/platform/idempotency/idempotency.interceptor.ts:143`، `:417-425`؛ `backend/src/guests/guest-rsvp.controller.ts:88`، `:103`
- السبب الجذري: آليتان، ومسار حامل جديد يسهل نسيانه.
- الحل الجذري: الزخرفة `@SkipIdempotencyStore()` على كل مسار يرد رمزًا حاملًا، وتُحذف التعابير النمطية.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): قائمة تعابير `isOneTimeInviteBearerRoute` (`idempotency.interceptor.ts:417-425`) بجانب الزخرفة (`:143`)، ومسارا رابط الدعوة `POST :id/invitation-link` و`:id/invitation-link/replace` (`guest-rsvp.controller.ts:88`، `:103`) بلا زخرفة، والرد فيه الرابط بالرمز، فيُحفظ حتى 168 ساعة.
- إثبات الإغلاق: اختبار يثبت أن لا رد محفوظ فيه رمز `/rsvp/`.
- المرحلة: P-ARCH
- معيار القبول: آلية واحدة، وكل مسار يرد رمزًا لا يُحفظ رده.
- حالة الوكيل: partial
- خطورة الوكيل: low

### CODE-14: نص SQL قفل صف المزود منسوخ سبع مرات
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 26)
- الملفات: `backend/src/modules/marketplace/infrastructure/marketplace-write-lock.repository.ts:6`، `:9`؛ `marketplace-quote-mutation.repository.ts:46`، `:189`؛ `provider-dashboard.repository.ts:115`؛ `provider-profile-change.repository.ts:126`؛ `marketplace-erasure.service.ts:36`
- السبب الجذري: لا أداة قفل واحدة.
- الحل الجذري: دالة قفل واحدة في بنية السوق.
- الدليل: 2026-11-30 على 05b3ca83c: `grep -rn 'SELECT "id" FROM "Provider"' backend/src` يجد سبعة أسطر `FOR UPDATE` أو `FOR SHARE` في الملفات المذكورة.
- إثبات الإغلاق: grep يجد تعريفًا واحدًا.
- المرحلة: P-ARCH
- معيار القبول: قفل صف المزود يُكتب في دالة واحدة.
- حالة الوكيل: works-proven
- خطورة الوكيل: low

### CODE-15: صفحة سجل التدقيق في لوحة الإدارة تطلب N+1 طلبًا ثقيلًا
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 27)
- الملفات: `admin-web/src/features/audit/AuditLogsPage.tsx:153-182`؛ `admin-web/src/App.tsx:44-46`
- السبب الجذري: قائمة السجل لا ترد الأسماء.
- الحل الجذري: القائمة ترد اسم الفاعل والهدف، مقروءة دفعة واحدة عبر منافذ أصحابها.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): الصفحة تجمع لكل فاعل أو هدف مختلف طلبًا (`AuditLogsPage.tsx:159-171`)، و`userName` و`providerName` في `App.tsx:44-46` يناديان `getUser(id)` و`getProvider(id)` كاملين لقراءة اسم.
- إثبات الإغلاق: طلب واحد لكل صفحة.
- المرحلة: P-ADMIN
- معيار القبول: فتح صفحة سجل من 40 صفًا يرسل طلبًا واحدًا.
- حالة الوكيل: works-proven
- خطورة الوكيل: low

### CODE-16: اختبارات تفحص نص المصدر لا السلوك
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/code.txt (السطر 28)
- الملفات: `admin-web/src/test/contracts/AdminPaginationContract.test.ts`، `AdminRbacAuditContract.test.ts`، `ProviderLifecycleContract.test.ts`؛ `backend/test/payment-due-soon-window.test.ts:22-30`
- السبب الجذري: عادة.
- الحل الجذري: تُستبدل باختبارات سلوك مرسوم (في صفحات الإدارة اختبارات تفاعل حقيقية بالفعل).
- الدليل: 2026-11-30 على 05b3ca83c: الملفات الثلاثة فيها 52 `toContain` على نص المصدر (12 و26 و14)، و80 ملف اختبار في `backend/test` يقرأ ملفًا بـ`readFileSync` ويطابقه بتعبير نمطي (بعضها اختبارات معمارية مقصودة). ومثال جديد أضافته الجولة نفسها: `payment-due-soon-window.test.ts:22-30` يحرس إصلاح CODE-04 بنص السطر، وزرع الخطأ في السلوك مع بقاء السطر لم يُفشل شيئًا (`evidence/NEW-04/planted-together/`).
- إثبات الإغلاق: تغيير المنطق المحروس يُفشل اختبار سلوك.
- المرحلة: P-TEST
- معيار القبول: كل اختبار يحرس قاعدة يفشل حين تتغير القاعدة، لا حين يتغير نص سطر.
- حالة الوكيل: works-proven
- خطورة الوكيل: medium (handover)

### CODE-17: الإعدادات تُقرأ من `process.env` في كل مكان
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/code.txt (السطر 29)
- الملفات: 36 ملفًا في `backend/src`، منها `backend/src/media/media-storage.service.ts` (11 قراءة)
- السبب الجذري: لا إعدادات مكتوبة الأنواع.
- الحل الجذري: مزوّد إعدادات واحد بأنواع.
- الدليل: 2026-11-30 على 05b3ca83c: `grep -rln "process.env" backend/src --include=*.ts` يجد 36 ملفًا، و`media-storage.service.ts` 11 قراءة. قيم الإنتاج يُتحقق منها عند الإقلاع (`runtime-environment.ts`).
- إثبات الإغلاق: grep يجد `process.env` في وحدة الإعدادات وحدها.
- المرحلة: P-ARCH
- معيار القبول: كل إعداد يُقرأ من مزوّد واحد.
- حالة الوكيل: works-proven
- خطورة الوكيل: low

### TEST-02: Q-7 (سعر العرض لمن يقرأ المال فقط) غير مختبر على رد «طلباتي»
- الجزء: الفحوص
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- الإصلاح: 2026-12-05 (`e1bacfccb`): اختبار خدمة في `backend/test/marketplace-my-quote-authorization.test.ts` يقرأ «طلباتي» عبر `MarketplaceService.findMyQuoteRequests` لمساعد بلا حق المال فلا يجد المبلغ ولا العملة ولا الميزانية ولا أسعار السطور، ولصاحب الخطة يجدها. التشغيل: 16/16. والزرع الثاني تحقق منه المنسّق بنفسه: `myQuoteVisibility(quote, moneyHidden)` في `marketplace.service.ts` استُبدل بـ`{ budget: true, contact: true }` ففشل الاختبار (15 نجح، 1 فشل)، ثم أُعيد السطر كما كان (`git diff` بلا فرق). وزرع المقدِّم يفشل `marketplace-presenter.test.ts` منذ 6ddc5fa58.
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 32)
- الملفات: `backend/src/marketplace/marketplace.presenter.ts:490-545`؛ `backend/src/marketplace/marketplace.service.ts:709-722`؛ `backend/test/marketplace-presenter.test.ts:414-`؛ `backend/test/marketplace-my-quote-authorization.test.ts:549-595`
- السبب الجذري: الاختبارات تقف عند كائن الرؤية، وربط المقدِّم غير مثبت.
- الحل الجذري: اختبار مقدِّم يفحص كل حقل مال في طلب يُقرأ بلا مال (6ddc5fa58). والباقي: ما طلبه المصدر من فحص يقرأ «طلباتي» بمساعد بلا مال، فيمر بالخدمة والمقدِّم معًا.
- الدليل: 2026-11-30 على 05b3ca83c. (1) الخطأ المزروع 10 من مراجعة الفحوص: المقدِّم يعطي سعر كل عرض أيًّا كان القارئ (`marketplace.presenter.ts:529` `visibility.budget` ← `true`؛ النداء بلا معامل لم يعد يُترجم لأن المعامل صار إلزاميًا) ← `node --test -r ts-node/register test/marketplace-presenter.test.ts` يفشل (11، فشل 1: «Q-7: a quote read without the money carries no budget, price, line price or price change»)، والملفان الآخران ينجحان؛ وبعد الإرجاع تنجح الثلاثة (`evidence/TEST-02/`). (2) لكن زرع الخطأ في موضع ربط «طلباتي»: `findMyQuoteRequests` يمرر رؤية كاملة للمقدِّم (`marketplace.service.ts:720`) و`myQuoteVisibility` سليمة ← تنجح الملفات الأربعة كلها (13 و11 و8 و17، فشل 0) (`evidence/TEST-02/call-site/`). فرد «طلباتي» نفسه، وهو ما سمّاه البند، لا يمر به اختبار: النقطة 3 من القاعدة A ناقصة. (3) أعاد المراجع النهائي الزرعين يوم 2026-12-01 فطابقا المحفوظ: زرع المقدِّم يُفشل اختبار Q-7 (نجح 10، فشل 1)، وزرع موضع الربط تنجح معه الملفات الأربعة (13 و11 و8 و17). فنصف البند مُصلح ومحروس (المقدِّم، 6ddc5fa58) ونصفه فجوة ثابتة لا عدم تحقق، والحالة «أُصلحت جزئيًا» كشبيهه TEST-03 (جولة الإصلاح X1، النتيجة ث5).
- إثبات الإغلاق: فحص على قاعدة معزولة أو اختبار خدمة: مساعد بلا حق المال يطلب `GET /api/v1/me/quote-requests` فيرد `amount` و`currency` و`budgetMin` و`budgetMax` فارغة، ويفشل الفحص بالزرع في `marketplace.service.ts:720`.
- المرحلة: P-TEST
- معيار القبول: الزرعان (المقدِّم وموضع الربط) يفشل كل منهما اختبارًا.
- حالة الوكيل: partial
- خطورة الوكيل: critical (privacy)

### TEST-03: عدّ التخمين الخاطئ للرمز مثبت لرمز الدخول وحده، وعشرة فحوص رموز أخرى قد تفقد العدّ دون أن يُرى
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 33)
- الملفات: `backend/scripts/smoke/phase1-identity-smoke.ts` (`assertWrongCodesCountOnEveryPhonePath`، وربط الرقم الأول)؛ `backend/src/modules/identity/internal/auth/auth.service.ts:448`، `:532`، `:574`، `:683`، `:954`، `:1470`، `:2011`، `:2152`، `:2162`، `:2600`، `:2797`، `:2982`، `:3054`، `:3242`
- السبب الجذري: السلامة قائمة على عرف في النداء، والاختبارات تغطي نداءً واحدًا.
- الحل الجذري: فحص الهوية صار يعطي خمسة رموز خاطئة للدخول والتسجيل واستعادة كلمة المرور وحذف الحساب من الويب، وأربعة لربط الرقم الأول (3d109ffa5، 91390f802). والباقي: بقية المسارات، أو نقل «الرمي بعد الحفظ» إلى مساعد واحد.
- الدليل: 2026-11-30 على 05b3ca83c، على PostgreSQL حقيقي. (1) الخطأ المزروع 13: رمز خاطئ في ربط الرقم الأول يُرمى داخل معاملته (`auth.service.ts:683` `return false` ← `throw this.otpInvalid()`) ← `npm run -s smoke:phase1-identity` يفشل («wrong codes on the first number are counted»، `0 !== 4`) (`evidence/TEST-03/`). (2) تشغيل القاعدة الأول في المجلد نفسه فشل عند `phase1-identity-smoke.ts:318` (`undefined !== 400`) والجهاز تحت حمل ثقيل؛ أعدته بعد خفة الحمل فنجح (`PASS - Phase 1 hierarchy, token realms, OTP ceilings, and login lockouts remain safe.`، `evidence/TEST-03/base-rerun/`). انظر NEW-302. (3) زرع الخطأ نفسه في رمز دخول المدير (`auth.service.ts:1471` `return { otpInvalid }` ← `throw this.otpInvalid()`) ← الفحص ينجح (`evidence/TEST-03/admin-sign-in/`)، ولا يفشل به أي اختبار وحدة (`evidence/NEW-04/planted-together/`). فمسارات بلا عدّ مثبت: دخول المدير (`:1470`)، واستعادة كلمة مرور المدير (`:3242`)، وتغيير الرقم (`:2011`، `:2152`، `:2162`)، وكود الدعوة (`:2797`)، وطرق الدخول (`:448`، `:532`، `:574`).
- إثبات الإغلاق: الفحص يعطي خمسة رموز خاطئة لكل غرض في `OtpPurpose` ويقرأ `attempts`، ويفشل بالزرع في `auth.service.ts:1471`.
- المرحلة: P-TEST
- معيار القبول: كل موضع `outcome === "invalid"` في `auth.service.ts` يمر به فحص يقرأ العدّ بعد الرفض.
- حالة الوكيل: partial
- خطورة الوكيل: high (security)

### TEST-05: سبع مجموعات فحص لا تجري في أي بوابة ولا في CI، ومنها فحص الترحيلات مقابل المخطط
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 35)
- الملفات: `scripts/gates.mjs:84-88`؛ `.github/workflows/ci.yml:105`؛ `backend/scripts/smoke/all-smoke.js`؛ `backend/test/smoke-suites-wired.test.ts`؛ `backend/package.json:64-67`
- السبب الجذري: لا قاعدة تُلزم كل مجموعة ببوابة.
- الحل الجذري: الخمس تجري في البوابة الكاملة وCI، و`smoke:all` يجري السجل، واختبار حارس يفشل حين لا تكون مجموعة في بوابة إلا إن ذكر سببه (4c402c0a6).
- الدليل: 2026-11-30 على 05b3ca83c. (1) زرع خطأ: إخراج `smoke:schema-equivalence` من البوابة الكاملة (`scripts/gates.mjs:87`) ← `node --test -r ts-node/register test/smoke-suites-wired.test.ts` يفشل (1، فشل 1: «every smoke suite runs in a gate, or says why not»)؛ وبعد الإرجاع ينجح (`evidence/TEST-05/gate/`). (2) وما طلبه إثبات الإغلاق في المصدر: `@@unique([weddingPlanId, name])` في المخطط بلا ترحيل (`backend/prisma/schema/finance.prisma`) ← `npm run -s smoke:schema-equivalence` يفشل («Migration history and the Prisma schema differ»)؛ وبعد الإرجاع ينجح («PASS - schema equivalence: migrations replayed on the isolated database match prisma/schema») (`evidence/TEST-05/`). و`contributor-history-smoke.js` له اسم الآن (`smoke:contributor-history`، `package.json:67`). والاستثناء الوحيد المسمّى في الحارس `openwa-otp-smoke.js` (يحتاج جلسة OpenWA حية).
- إثبات الإغلاق: الأمران أعلاه بعد أي تغيير في `gates.mjs` أو `ci.yml` أو `all-smoke.js`.
- المرحلة: P-REVIEW
- معيار القبول: كل ملف `*-smoke.*` في بوابة أو مسمّى بسببه، والحارس يفشل بغير ذلك.
- حالة الوكيل: broken (unrun)
- خطورة الوكيل: high

### TEST-07: لا شيء يختبر موعدًا يقع اليوم بالضبط (لا متأخر ولا فائت)
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 37)
- الملفات: `backend/src/modules/finance/domain/money-timeline-policy.ts:172`، `:479`؛ `backend/test/money-tab-rules.test.ts`
- السبب الجذري: فجوة عند حد التاريخ.
- الحل الجذري: حالة بموعد اليوم وموعد أمس تثبّت `isOverdue` و`late` معًا (91390f802).
- الدليل: 2026-11-30 على 05b3ca83c، خطآن مزروعان كل منهما وحده (3 و4 من مراجعة الفحوص): `money-timeline-policy.ts:172` `<` ← `<=` (`evidence/TEST-07/mutant-3/`)، و`:479` `<` ← `<=` (`evidence/TEST-07/mutant-4/`) ← في الحالتين `node --test -r ts-node/register test/money-tab-rules.test.ts` يفشل (32، فشل 1: «D102, D103: a payment due today is not overdue and not late; yesterday's is both»)؛ وبعد الإرجاع ينجح (32، فشل 0). وما طلبه الحل من «سيناريو تثبيت» بجانب حالة الوحدة لم يُضف، والزرعان يقتلهما اختبار الوحدة.
- إثبات الإغلاق: الأمر أعلاه بعد أي تغيير في `money-timeline-policy.ts`.
- المرحلة: P-REVIEW
- معيار القبول: الزرعان 3 و4 يفشل كل منهما اختبارًا.
- حالة الوكيل: partial
- خطورة الوكيل: medium (money)

### TEST-08: حين نقل D127 إنشاء الاتفاق إلى طلب الحجز، أُعيدت كتابة اختبار سباق الاتفاق المكرر ولم يُستبدل
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 38)
- الملفات: `backend/scripts/smoke/booking-smoke.ts:174-185`، `:320-345`، `:392-405`؛ `backend/scripts/smoke/phase2-quote-concurrency-smoke.ts`
- السبب الجذري: الإثبات لم ينتقل مع السلوك.
- الحل الجذري: فحص سباق: طلبا حجز متوازيان على عرض واحد يعطيان اتفاقًا واحدًا بلا 500.
- الدليل: 2026-11-30 على 05b3ca83c (قراءة): كل `requestBooking` في الفحوص يُنتظر واحدًا بعد واحد (`booking-smoke.ts:392-395` حلقة `for` ثم `await`)، والسباقات الموجودة على تأكيد المزود (`:174-177`، `:397-401`)، لا على طلب الحجز. ورسالة 0d7826445 تسمّي «TEST-08 (part)»، وما أضافه حالة إعادة حجز متتالية (`:320-345`)، لا سباق.
- إثبات الإغلاق: الفحص الجديد يجري، ويفشل إن أُزيل قفل صف الاتفاق أو قيد `quoteOfferId @unique`.
- المرحلة: P-TEST
- معيار القبول: سباق طلبي حجز على عرض واحد ينتهي باتفاق واحد وبلا خطأ 500.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### TEST-11: CI والبوابة المحلية افترقا، ووثيقة الفحوص تقول إنهما متطابقان، و`smoke:all` يقف عند أول فشل
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 41)
- الملفات: `.github/workflows/ci.yml:12-21`؛ `scripts/gates.mjs:76`، `:115`؛ `docs/qa/README.md:58-62`؛ `backend/scripts/smoke/all-smoke.js:94`
- السبب الجذري: قائمتان تُكتبان باليد.
- الحل الجذري: تُبنى قائمة CI من `gates.mjs` أو العكس، و`all-smoke` يجري إلى النهاية.
- الدليل: 2026-11-30 على 05b3ca83c: `security:prisma-config-merge` و`git diff --check` في `gates.mjs:76` و`:115` وليسا في `ci.yml` (`grep`)؛ وفحص `docker compose … config --quiet` للتجربة في `ci.yml:19` وليس في `gates.mjs`؛ و`all-smoke.js:94` `if (!passed) break;`؛ و`docs/qa/README.md:61` يقول إن القائمة «carries every check CI runs».
- إثبات الإغلاق: مقارنة القائمتين لا تجد فرقًا، وتشغيل `smoke:all` بمجموعة فاشلة يكمل البقية.
- المرحلة: P-TEST
- معيار القبول: كل فحص في CI موجود في البوابة والعكس، أو مذكور سبب غيابه.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### TEST-13: تأكيدات ضعيفة
- الجزء: الفحوص
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 43)
- الملفات: `backend/scripts/smoke/onboarding-active-plan-smoke.js:431`؛ `backend/scripts/smoke/money-apis-smoke.js:1006`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: يُؤكد الحكم بقيمته.
- الدليل: 2026-11-30 على 05b3ca83c: `onboarding-active-plan-smoke.js:431` يتحقق من `typeof summary.body?.coverage?.verdict === 'string'`، و`money-apis-smoke.js:1006` يقبل `403` أو `404`.
- إثبات الإغلاق: الفحصان يؤكدان القيمة نفسها (الحكم بعينه، والرمز بعينه).
- المرحلة: P-TEST
- معيار القبول: لا تأكيد في الفحصين يقبل قيمتين أو نوعًا بدل قيمة.
- حالة الوكيل: low
- خطورة الوكيل: low
