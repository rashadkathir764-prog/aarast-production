# المتطلبات: القرارات من D0 إلى D99، ودراسة الفكرة، والمواصفة المعمارية الأصلية

هذا جزء من مصفوفة التتبع (`REQUIREMENTS.md` فهرسها). بنوده من المهمة 12أ، ومعرفاتها من 1001 إلى 1999.

## كيف يُقرأ

- الحالة الأساس: `main` عند `05b3ca83c`. كل حكم هنا من تشغيل أو بحث جرى في 2026-11-30 على شجرة عمل كود منتجها مطابق لهذا الحفظ. الأوامر في `evidence/REQ-1xxx/command.txt`، ونتائجها في `evidence/REQ-1xxx/result.txt`.
- لا عمود للإنتاج في بنود المتطلبات. الإنتاج يُحكم عليه في السجل.
- مصادر هذا الجزء أربعة: صفوف القرارات D0 إلى D99 في `docs/project/DECISIONS.md` (رقم السطر مذكور في كل بند)، والدراسة `sources/wedding-study.txt`، والمواصفة `sources/2026-08-04-modular-monolith-architecture-design.txt`، وأجوبة أسئلة رشاد من الثامن والعشرين إلى الرابع والسبعين في `docs/archive/DESIGN_STATUS.md` (الأسطر 84 إلى 151).
- النص الكامل للقرارات القديمة في `git show 2492d244:docs/project/DECISIONS.md`. يُذكر حين يختلف الملخص الحالي عنه.

**معنى الحكم في هذا الجزء:**
- «يعمل ومثبت»: الكود في المكان المذكور يفعل القاعدة، واختبار يغطيها نجح اليوم، أو أمر بحث نتيجته محفوظة.
- «جزئي»: تحقق جزء من القاعدة، أو بند في السجل يقول إن جزءًا منها مكسور ولم يُعَد فحصه هنا.
- «لا يعمل»: القاعدة غير موجودة في الكود.
- «بمنطق خاطئ»: الكود يفعل عكسها أو غيرها.
- «لم يُتحقق منه»: لم يُشغَّل ما يثبتها (فحص دخان يحتاج قاعدة بيانات، أو جوال حقيقي)، أو ليست سلوكًا في الكود.

**حالة المتطلب:** «عدّله قرار لاحق» يذكر القرار في سطر `عدّله`. و«غير واضح» حين يختلف السجل الحالي عن نصه الكامل، أو حين لا جواب مسجلًا.

**اقتراحات الدراسة** لها سطر `التصنيف`: «معتمد» (قرار أو كود قائم)، أو «مستقبلي» (لا قرار ولا كود، أو مؤجل بقرار)، أو «ساقط بقرار». والحكم في الساقط يحكم على القاعدة السارية (مثلًا: لا محفظة).

**بنود المواصفة** تسجل الحالة الحقيقية اليوم فقط. لا تحكم هل اعتُمد الانحراف أم لا؛ هذا للمهمة 14.

**القاعدة أ على المتطلبات** (`docs/closure/evidence/verification-rules/status-rule.md`): حين يقوم المتطلب على إصلاح عيب، لا يكفي اختبار ناجح. يلزم أن يُرى فاشلًا بلا الإصلاح، بعيب مزروع أو بتشغيله عند والد حفظ الإصلاح. هذا لم يُجرَ لأي بند هنا: طلبُ إنشاء worktree مؤقت رفضه نظام الصلاحيات مرتين في هذه الجلسة. فكل بند يقوم على إصلاح حكمه «جزئي»، ويذكر دليله حفظ الإصلاح والفحص الناقص. أما ما بُني ميزةً جديدة باختبارها فحكمه من الاختبار الناجح.

## القرارات من D0 إلى D99

### REQ-1001: D0، هوية التطبيق «فيروز»
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:33 (D0)
- التاريخ: 2026-10-22
- المتطلب: هوية التطبيق لون «فيروز» الفيروزي مع لمسات الزعفران، وشاشة الفتح وحدها بلون الليل وباسم «اعّرست».
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D122 وD123 (شاشة الفتح وحدها)
- الملفات: `mobile/lib/core/experience_v3/aarast_journey_profile.dart:180-187`، `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:7`
- الاختبار: `mobile/test/core/config/native_brand_assets_test.dart`
- الدليل: نجح ضمن تشغيل الجوال (50 ملفًا، 573 اختبارًا) في 2026-11-30. السطر 187 يعرّف الليل `0xFF0E2A33` كما في D122.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D0

### REQ-1002: D1، ألوان النص بتباين WCAG AA
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:39 (D1)
- التاريخ: 2026-10-22
- المتطلب: كل لون نص على الورق والخلفية بتباين 4.5:1 على الأقل.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:7`، `mobile/lib/core/theme/aarast_design_tokens.dart`
- الاختبار: `mobile/test/core/theme/accessibility_contrast_test.dart` (السطور 30 و35 و53)
- الدليل: نجح في 2026-11-30 ضمن تشغيل الجوال. D126 غمّق `textFaint` وأضاف `fieldEdge`، والاختبار يقيسهما.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D1

### REQ-1003: D3، لا تدرجات ولا ظلال إلا بطاقة عدّاد الرئيسية
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:40 (D3)
- التاريخ: 2026-10-22
- المتطلب: لا تدرج ولا ظل زخرفي في الواجهة، والاستثناء الوحيد بطاقة العد في الرئيسية.
- حالة المتطلب: غير واضح
- الملفات: `mobile/lib/core/experience_v3/aarast_journey_hero.dart:71` (التدرج الوحيد)، `mobile/lib/core/experience_v3/aarast_journey_art.dart:13`
- الاختبار: `mobile/test/core/widgets/aarast_visual_contract_test.dart:136` («bans production gradients and decorative shadows»)
- الدليل: نجح في 2026-11-30. الاستثناء يستند إلى D45، وD45 لم يعد في السجل الحالي، والسجل يقول إن كل قرار غير مذكور ساقط. فلا يُعرف أيبقى الاستثناء قرارًا ساريًا أم لا.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC
- القرار: D3
- مرتبط بالسجل: DOC-06، NEW-702

### REQ-1004: D4، الاسم «المزودين» لا «الموردون»
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:41 (D4)
- التاريخ: 2026-10-22
- المتطلب: التبويب ونصوصه تقول «المزودين» (مفرده «مزود»).
- حالة المتطلب: قائم
- الملفات: لا موضع (الكلمة الممنوعة غائبة)
- الاختبار: لا اختبار يمنع رجوعها
- الدليل: بحث عن «الموردون» و«الموردين» في `backend/src` و`admin-web/src` و`mobile/lib` و`deploy/public-site`: صفر نتائج (evidence/REQ-1xxx/result.txt، البند 9).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D4

### REQ-1005: D6، الوضع الليلي للنسخة 1.1
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:42 (D6)
- التاريخ: 2026-10-22
- المتطلب: لا وضع ليلي في النسخة الأولى.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/app.dart:141` (`theme: AppTheme.light()` وحده، بلا `darkTheme` ولا `themeMode`)
- الاختبار: `mobile/test/features/more/profile_menu_destinations_test.dart`
- الدليل: نجح في 2026-11-30، والبحث عن `darkTheme` و`themeMode` في `mobile/lib` بلا نتيجة.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D6

### REQ-1006: D8، مقاسات النص من مقياس واحد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:43 (D8)
- التاريخ: 2026-10-23
- المتطلب: كل حجم نص من مقياس واحد في عُدّة الرحلة، ولا رقم يُكتب في الشاشة.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D118 (تسعة أدوار بدل سبعة أحجام)
- الملفات: `mobile/lib/core/experience_v3/aarast_journey.dart:23`
- الاختبار: `mobile/test/core/widgets/aarast_size_ratchet_test.dart`
- الدليل: نجح في 2026-11-30 ضمن تشغيل الجوال.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D8

### REQ-1007: D10، التبويبات بلا شريط عنوان عام
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:58 (D10)
- التاريخ: 2026-10-23
- المتطلب: لا شريط عنوان للقشرة فوق التبويبات، وكل تبويب يسمي نفسه.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/shell/widgets/plan_shell_chrome.dart:17`
- الاختبار: `mobile/test/features/shell/aarast_plan_chrome_test.dart`
- الدليل: نجح في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D10

### REQ-1008: D11، موعد العرس يوم تقويمي بتوقيت صنعاء
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:59 (D11)
- التاريخ: 2026-10-24
- المتطلب: تاريخ العرس يوم لا لحظة، ويُقرأ يومًا بتوقيت صنعاء (UTC+3).
- حالة المتطلب: قائم
- الملفات: `backend/src/shared-kernel/time/business-day.ts:1-26`، `backend/src/dashboard/dashboard-summary.presenter.ts:158`، `backend/src/modules/finance/domain/money-plan-policy.ts:64`
- الاختبار: `backend/test/dashboard-next-step-policy.test.ts`، `backend/test/dashboard-summary-presenter.test.ts`
- الدليل: نجحا في 2026-11-30. الدالة تستعمل `Asia/Riyadh`، وفرقها عن صنعاء صفر (UTC+3 بلا توقيت صيفي). CODE-05 يقول إن الحساب نفسه مكتوب بيد في نحو عشرة ملفات؛ لم يُعد فحص كل نسخة هنا.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D11
- مرتبط بالسجل: CODE-05

### REQ-1009: D22، بعد يوم العرس تصير الرئيسية «ألف مبروك» والديون
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:60 (D22)
- التاريخ: 2026-10-24
- المتطلب: بعد يوم العرس تعرض الرئيسية التهنئة وما بقي من دين (C12).
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart:188`، `mobile/lib/features/home/data/dashboard_summary_sources.dart:223`
- الاختبار: `mobile/test/features/home/local_guest_dashboard_test.dart:322` (خطة الجوال بعد عرسها)
- الدليل: نجح في 2026-11-30. يغطي خطة الجوال وحدها؛ مسار خطة الحساب لم يُشغَّل له اختبار هنا. MONEY-06 يقول إن رقم «بعد العرس» يحسبه الجوال بنفسه (`afterWeddingFrom`).
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D22
- مرتبط بالسجل: MONEY-06

### REQ-1010: D29 وD34، المشاركون على الأدوار الحالية
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:61 (D29، D34)
- التاريخ: 2026-10-24
- المتطلب: ثلاثة أدوار جاهزة للمشارك: مساعد، أهل، «يشوف بس».
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D129 (فصحى مبسطة بدل اللهجة؛ نص D129 لا يذكر «مشاهد» باسمها، والتسمية الحالية «مشاهد» في `participant_access.dart:7-10`)، وD112 (Q-19: «+» للمشارك حسب صلاحيته، يعدّل D34)
- الملفات: `mobile/lib/features/sharing/models/participant_access.dart:7-10` (`HELPER` مساعد، `FAMILY` أهل، `VIEWER` مشاهد)، `backend/prisma/schema/collaboration.prisma:1-12`
- الاختبار: `mobile/test/features/shell/participant_shell_test.dart`، `mobile/test/features/sharing/participant_gender_test.dart`
- الدليل: نجحا في 2026-11-30. الأدوار الثلاثة قائمة، واسم الثالث تغيّر.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D29، D34

### REQ-1011: D33، الزر العائم باقٍ
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:62 (D33)
- التاريخ: 2026-10-25
- المتطلب: زر «+» العائم فوق التبويبات باقٍ بأمر رشاد.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:170`، `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:293`
- الاختبار: `mobile/test/core/theme/app_theme_fab_test.dart`
- الدليل: نجح في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D33

### REQ-1012: D41، العربون دفعة عادية، ولا تأكيد استلام من المزود
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:22 (D41)
- التاريخ: 2026-10-25
- المتطلب: العربون دفعة عادية على بند المزود في المال، ولا نظام تأكيد استلام. وفي السطر الحالي: «ولا قاعات أو فرق بأسمائها في الإصدار الأول».
- حالة المتطلب: غير واضح
- الملفات: `backend/src/admin/admin-featured-placements.ts:54`، `backend/src/admin/admin-featured-placements.ts:157`، `backend/src/admin/admin.service.ts:996`
- الاختبار: `backend/test/featured-placement.test.ts`، `backend/test/provider-lifecycle-review-fixes.test.ts`
- الدليل: نجحا في 2026-11-30. لا جدول ولا مسار للعربون غير الدفعة. النص الكامل لـD41 يقول «no named teams and no periods in V1»، أي الفرق والفترات، لا القاعات؛ والسطر الحالي يقول «قاعات». والفترات أجّلتها Q-64 بعد النسخة الأولى.
- الحكم: جزئي
- المرحلة: P-DEC
- القرار: D41
- مرتبط بالسجل: NEW-702

### REQ-1013: D42، كتالوج المحلات بعد الإصدار الأول
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:144 (D42)
- التاريخ: 2026-10-24
- المتطلب: بيع المحلات بالمخزون والمقاسات والاستلام لا يُبنى في النسخة الأولى.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/marketplace.prisma` (لا حقل مخزون ولا كمية ولا استلام)
- الاختبار: لا اختبار
- الدليل: بحث عن stock وquantity وpickup في `marketplace.prisma`: صفر في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC
- القرار: D42

### REQ-1014: D43، مسار العروسة مبني من الأساس
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:38 (D43)
- التاريخ: 2026-10-24
- المتطلب: لون العروسة وخطابها يتبعان نوع الخطة، من مصدر واحد.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/experience_v3/aarast_journey_profile.dart:8-24`
- الاختبار: `mobile/test/features/wedding_plans/bride_home_test.dart`، `mobile/test/core/theme/plan_accent_leak_test.dart`
- الدليل: نجحا في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D43

### REQ-1015: D48 وD49، دورة حساب المزود، والموافقة تحتاج خدمة فعالة بسعر
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:145 (D48، D49)
- التاريخ: 2026-10-25
- المتطلب: الملف يذهب للمراجعة ويُعتمد فقط بخدمة فعالة سعرها فوق الصفر.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D127 (Q-59: ثلاث صور على الأقل وقت التقديم)
- الملفات: `backend/src/admin/admin.service.ts:996`، `backend/src/modules/marketplace/public/provider-review.ts:8`، `backend/src/provider-dashboard/provider-dashboard.service.ts:412`
- الاختبار: `backend/test/provider-lifecycle-review-fixes.test.ts`
- الدليل: نجح في 2026-11-30. قاعدة الانضمام جاءت إصلاحًا في مراجعة D49، والاختبار أُضيف في `964721969`؛ ينقص إثبات القاعدة أ (يفشل عند `964721969^`).
- الحكم: جزئي
- المرحلة: P-ADMIN
- القرار: D48، D49

### REQ-1016: D50 وD53، نسخ العروض وسحبها وانتهاؤها، ولا تسريب للمبالغ عبر أحداث المحادثة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:146 (D50، D53)
- التاريخ: 2026-10-25
- المتطلب: تعديل العرض قبل القبول نسخة جديدة، ولا مبلغ في أحداث المحادثة أو الإشعارات لمن لا يرى المال.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-notifications.ts:13`
- الاختبار: `backend/test/quote-offer-review-fixes.test.ts`
- الدليل: نجح في 2026-11-30. MONEY-01 يقول إن رفض العرض يعيد سعره لعضو قد لا يرى المال؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D50، D53
- مرتبط بالسجل: MONEY-01

### REQ-1017: D51، الظهور المميز يُدفع خارج التطبيق وتفعّله الإدارة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:23 (D51)
- التاريخ: 2026-10-25
- المتطلب: المزود يدفع خارج التطبيق، والإدارة تفعّل الظهور يدويًا، والعرسان يرون أنه مدفوع.
- حالة المتطلب: قائم
- الملفات: `backend/src/admin/admin-featured-placements.ts:54`
- الاختبار: `backend/test/featured-placement.test.ts`
- الدليل: نجح في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D51

### REQ-1018: D52، كل عضو يقرأ غير المال، و«يشوف بس» لا يعدّل
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:63 (D52)
- التاريخ: 2026-10-25
- المتطلب: كل عضو بأي دور يقرأ أجزاء الخطة غير المالية، والمشاهد لا يعدّل شيئًا.
- حالة المتطلب: قائم
- الملفات: `backend/src/dashboard/dashboard.controller.ts:25`، `backend/src/dashboard/dashboard.service.ts:89`، `backend/src/modules/collaboration/internal/plan-permissions.ts:25-75`
- الاختبار: `backend/test/plan-read-view.test.ts`، `backend/test/stored-permission-boundary.test.ts`، `backend/test/contribution-history-money-access.test.ts`، `backend/test/plan-permissions.test.ts`
- الدليل: نجحت في 2026-11-30. القيمة الافتراضية لرؤية المال `false` لكل الأدوار عدا الشريك وصاحب الخطة ومدير المال.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D52

### REQ-1019: D55، المهر مال للخطة خارج ميزانية العرس، وجهته تتبع نوع الخطة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:24 (D55)
- التاريخ: 2026-10-25
- المتطلب: خطة العريس تدفع المهر، وخطة العروسة تستلمه، وخطة غيرهما بلا مهر (409).
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D114 (الميزانية تشمل المهر أو لا باختيار صاحب الخطة)
- الملفات: `backend/src/modules/finance/infrastructure/mahr.repository.ts:31`، `backend/src/modules/finance/public/finance.port.ts:290`
- الاختبار: `backend/test/b5-review-money.test.ts`، `backend/test/budget-includes-mahr.test.ts`، `mobile/test/features/finance/mahr_money_test.dart`
- الدليل: نجحت في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D55

### REQ-1020: D56، لوحة الإدارة بتنفيذ واحد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:147 (D56)
- التاريخ: 2026-10-25
- المتطلب: لوحة إدارة واحدة، وحُذفت صفحة الإشعارات القديمة بلا تصميم.
- حالة المتطلب: قائم
- الملفات: `admin-web/src/features/` (audit وauth وcatalog وdashboard وmoderation وproviders وusers، بلا notifications)، `backend/src/modules/notifications/public/notifications-admin.port.ts:15`
- الاختبار: `npm run architecture` في `admin-web`
- الدليل: «Admin boundary scan passed (strict: api=0, auth=0, components=0, pages=0)» في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D56

### REQ-1021: D57، مصدر واحد لفئات «ابحث» من الخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:148 (D57)
- التاريخ: 2026-10-25
- المتطلب: الجوال لا يحفظ نسخته من مجموعات الخدمات، والفئات تأتي من الخادم.
- حالة المتطلب: قائم
- الملفات: `backend/src/money/money-summary.service.ts:147` (الخادم يحسب فئات البحث للبند عبر `budgetItemSearchCategories`)، ولا `provider_service_groups.dart` في `mobile/lib`
- الاختبار: `backend/test/budget-item-search-categories.test.ts`
- الدليل: نجح في 2026-11-30، والملف القديم في الجوال غير موجود.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D57

### REQ-1022: D58، كل تنبيه يفتح شاشته من جدول واحد في الخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:64 (D58)
- التاريخ: 2026-10-25
- المتطلب: جدول مسارات واحد لكل نوع إشعار، ولا مسار يُكتب خارجه.
- حالة المتطلب: قائم
- الملفات: `backend/src/shared-kernel/routes/notification-routes.ts:17`
- الاختبار: `backend/test/b4-notifications.test.ts` (ثلاثة اختبارات B-19)
- الدليل: نجحت في 2026-11-30. MOB-07 يقول إن المزود الذي يفتح التطبيق من إشعار يصل صندوق العرسان؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D58
- مرتبط بالسجل: MOB-07

### REQ-1023: D59، قراءة واحدة لأرقام المال، ودفعة غير صاحب الخطة لا تُخصم من «معك»
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:25 (D59)
- التاريخ: 2026-10-25
- المتطلب: دالة واحدة في المال تجمع أرقام الخطة، وما دفعه غيره لا يُنقص «معك».
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/infrastructure/money-picture.ts:44` (`readMoneyPicture`)، `backend/src/dashboard/assistant/assistant.service.ts:493`
- الاختبار: `backend/test/b5-review-money.test.ts`، `backend/test/finance-port.test.ts`، `backend/test/assistant.test.ts`
- الدليل: نجحت في 2026-11-30. CODE-04 يقول إن «قريب الموعد» يُحسب مرتين بحدين مختلفين (الرئيسية والمال)، وMONEY-06 يقول إن الجوال يجمع أرقامًا مالية بنفسه؛ لم يُعد فحصهما هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D59
- مرتبط بالسجل: CODE-04، MONEY-06

### REQ-1024: D60، طاقة الحجز اليومية يحددها المزود، والمتفق والمدفوع والباقي مصدرها واحد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:26 (D60)
- التاريخ: 2026-10-26
- المتطلب: لكل مزود عدد حجوزات في اليوم (1 إلى 20، الافتراضي 1)، وتعريف واحد لـ«محجوز».
- حالة المتطلب: غير واضح
- الملفات: `backend/prisma/schema/marketplace.prisma:133`، `backend/src/dashboard/dashboard.service.ts:358`، `backend/src/dashboard/plan-essentials.ts:5`
- الاختبار: `backend/test/plan-booked-services.test.ts`، `backend/test/bookings-service.test.ts`، `mobile/test/features/provider_portal/provider_bookings_capacity_test.dart`
- الدليل: نجحت في 2026-11-30. لكن D131 يذكر «الطاقة اليومية التي يحددها المزوّد» بين أربعة قرارات تنتظر رشاد، فالقاعدة مفتوحة من جديد.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC
- القرار: D60

### REQ-1025: D61، نافذة واحدة لـ«تم» و«ما صار» بعد يوم الحجز
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:65 (D61)
- التاريخ: 2026-10-28
- المتطلب: المزود يقول «تم» أو «ما صار» من اليوم إلى يومين بعده، وبعدها يكتمل الحجز وحده.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/booking-aftercare.ts:4-18` (`BOOKING_OUTCOME_WINDOW_DAYS = 2`)
- الاختبار: `backend/test/booking-aftercare.test.ts`
- الدليل: نجح في 2026-11-30. D61 إصلاح لنافذتين متعارضتين (B-22)، أول حفظ يذكره `824857355`؛ ينقص إثبات القاعدة أ (يفشل بلا الإصلاح).
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D61

### REQ-1026: D62، صور معرض المزود تُراجع قبل الظهور
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:66 (D62)
- التاريخ: 2026-10-26
- المتطلب: كل صورة جديدة في المعرض تنتظر موافقة الفريق، والعرسان يرون المعتمد فقط.
- حالة المتطلب: قائم
- الملفات: `backend/src/admin/admin-portfolio-review.ts:74`، `backend/src/admin/admin.controller.ts:289`
- الاختبار: `backend/test/provider-portfolio.test.ts`، `mobile/test/features/marketplace/provider_service_gallery_test.dart`
- الدليل: نجحا في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D62

### REQ-1027: D63، حذف الحساب بمهلة 30 يومًا، ومعه الخصوصية وتنزيل البيانات
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:67 (D63)
- التاريخ: 2026-10-28
- المتطلب: طلب الحذف يُنفَّذ بعد 30 يومًا ويلغيه الدخول، ومعه تنزيل البيانات.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/internal/profile/account-deletion.service.ts:64` (`ACCOUNT_DELETION_GRACE_DAYS = 30`) و`:268` (موعد المحو = الطلب + المهلة)، `backend/src/modules/identity/infrastructure/account-erasure.repository.ts:71-78` (قفل المستخدم أثناء الحذف، لا المدة)، `backend/src/admin/admin-data-requests.ts:6`
- الاختبار: `backend/test/account-deletion.test.ts`، `backend/test/account-data-export.test.ts`، `backend/test/web-account-deletion.test.ts`
- الدليل: نجحت في 2026-11-30. SEC-02 يقول إن المحو يُبقي عناوين ومبالغ في سجل المساهمات؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D63
- مرتبط بالسجل: SEC-02

### REQ-1028: D65، المناسبات وأسبوع العرس ويومه مبنية على مناسبات الخطة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:68 (D65)
- التاريخ: 2026-10-28
- المتطلب: `PlanEvent` يملكه التخطيط، وأسبوع العرس ويومه يُقرآن منه.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/planning/domain/plan-event-rules.ts:2`، `backend/src/modules/identity/internal/profile/erasure-graph.ts:139`
- الاختبار: `backend/test/plan-event-rules.test.ts`، `mobile/test/features/wedding_day/plan_events_test.dart`
- الدليل: نجحا في 2026-11-30. D116 وسّع المناسبات (12ب).
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D65

### REQ-1029: D66، دفتر الرفد مؤجل للنسخة 1.1
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:69 (D66)
- التاريخ: 2026-10-29
- المتطلب: لا دفتر رفد في النسخة الأولى.
- حالة المتطلب: قائم
- الملفات: لا نموذج رفد في `backend/prisma/schema/`؛ «رفد ونقوط» نوع مصدر فلوس فقط (`mobile/lib/features/finance/models/funding_source.dart:185`)
- الاختبار: لا اختبار
- الدليل: بحث عن rafd في ملفات المخطط: صفر في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC
- القرار: D66

### REQ-1030: D67، الهوية مجمدة على «فيروز»، ولا إعادة بناء للواجهة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:34 (D67)
- التاريخ: 2026-10-31
- المتطلب: لا هوية جديدة ولا إعادة بناء حتى يستعمل التطبيق ناس حقيقيون.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D102 (تبويب المال مستثنى)، وD110 (ترتيب الرئيسية)، وD111 وD133 (رفع الجودة دون هوية جديدة)
- الملفات: `mobile/lib/core/experience_v3/` (العُدّة)
- الاختبار: `mobile/test/core/widgets/aarast_design_ratchet_test.dart`، `mobile/test/core/widgets/aarast_visual_contract_test.dart`
- الدليل: نجحا في 2026-11-30. التجميد نفسه قرار عملي لا يُقاس بالكود.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D67

### REQ-1031: D68، لون واحد لكل خطة في التبويبات الخمسة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:35 (D68)
- التاريخ: 2026-10-31
- المتطلب: أخضر للعريس ووردي للعروسة في كل التبويبات.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_tiles.dart:4`، `mobile/lib/features/home/screens/local_guest_dashboard_screen.dart:374`
- الاختبار: `mobile/test/core/theme/plan_accent_leak_test.dart`
- الدليل: نجح في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D68

### REQ-1032: D69، طلب الهوية الجديدة أُلغي، و«فيروز» هو المعتمد
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:36 (D69)
- التاريخ: 2026-11-01
- المتطلب: لا هوية بديلة عن «فيروز».
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/experience_v3/aarast_journey_profile.dart:180-187`
- الاختبار: `mobile/test/core/widgets/aarast_visual_contract_test.dart:105` («keeps production colors routed through shared theme tokens»)
- الدليل: نجح في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D69

### REQ-1033: D70، لا يُحفظ جنس للمزود
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:37 (D70)
- التاريخ: 2026-11-01
- المتطلب: لا حقل جنس للمزود، وشاشات حالته بصيغة محايدة، والأزرار القصيرة بصيغة الأمر العامة.
- حالة المتطلب: قائم
- الملفات: نموذج `Provider` في `backend/prisma/schema/marketplace.prisma` بلا gender، `backend/src/shared-kernel/copy/push.ar.ts:6`، `mobile/lib/features/provider_portal/screens/provider_changes_screen.dart:31`
- الاختبار: لا اختبار يفحص حياد نصوص المزود
- الدليل: البحث عن gender في نموذج `Provider`: صفر في 2026-11-30. حياد النصوص لم يُقرأ نصًا نصًا.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D70

### REQ-1034: D71، المهمة تنتظر بندًا أو دفعة وتنتهي لحالها
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:70 (D71)
- التاريخ: 2026-11-01
- المتطلب: المهمة المربوطة تنتهي عند الحجز أو الدفعة وترجع إذا انلغيا، ولا يمس النظام مهمة غيّرها صاحبها بيده.
- حالة المتطلب: قائم
- الملفات: `backend/src/tasks/task-status-patch.ts:8-10`، `backend/src/wedding-costs/wedding-costs.service.ts:791`
- الاختبار: `backend/test/task-links.test.ts`
- الدليل: نجح في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D71

### REQ-1035: D72، الرئيسية لا تُحجب بخطوات ثابتة، و«ما أحتاجها» و«بعدين»
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:71 (D72)
- التاريخ: 2026-11-01
- المتطلب: بطاقة «خطوتك الجاية» واحدة، والقاعة وأخواتها اقتراحات؛ «ما أحتاجها» تخفي، و«بعدين» تخفي 7 أيام، والجواب على البند نفسه.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/expected-cost-policy.ts:13`، `mobile/lib/features/finance/data/finance_api.budget.dart:293`، `mobile/lib/features/finance/models/money_summary.dart:595`
- الاختبار: `backend/test/budget-item-suggestion.test.ts`، `mobile/test/features/finance/budget_item_answer_test.dart`، `mobile/test/features/wedding_plans/aarast_dashboard_focus_test.dart`
- الدليل: نجحت في 2026-11-30. STATUS-07 وUI-03 يقولان إن الرئيسية تقول «ما أحتاجها/بعدين» وشاشة البند «لا أحتاجه/لاحقًا»؛ لم يُعد فحصهما هنا.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D72
- مرتبط بالسجل: STATUS-07، UI-03

### REQ-1036: D73، ربط بند المال بأقسام المزودين صريح
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:72 (D73)
- التاريخ: 2026-11-01
- المتطلب: الرابط محفوظ على بند كتالوج المال (`metadata.providerCategorySlugs`)، والتخمين بالكلمات لبند بلا رابط فقط.
- حالة المتطلب: قائم
- الملفات: `backend/src/catalogs/reference-catalog.service.ts:555`، `backend/src/catalogs/reference-catalog.defaults.ts:246`، `backend/src/admin/admin.presenter.ts:374`
- الاختبار: `backend/test/money-catalog-links.test.ts`، `backend/test/budget-item-search-categories.test.ts`، `backend/test/quote-offer-review-fixes.test.ts`
- الدليل: نجحت في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY
- القرار: D73

### REQ-1037: D74، المقاسات لجوالات الناس ونظام واحد منتظم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:73 (D74)
- التاريخ: 2026-11-03
- المتطلب: كل مسافة وزاوية على شبكة 4 من الرموز، وحقل واحد، ولا رقم مكتوب باليد، وهدف لمس 48.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D118 (طبقة المقاسات: `JourneyFieldBox` بدل `AarastV3Field`، وأدوار الخط)، وD119 وD126 (حجم خط الجوال)
- الملفات: `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:73` و`:91` و`:226`، `mobile/lib/core/experience_v3/aarast_journey.dart:440`
- الاختبار: `mobile/test/core/widgets/aarast_size_ratchet_test.dart`، `mobile/test/core/experience_v3/journey_touch_targets_test.dart`
- الدليل: نجحا في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D74

### REQ-1038: D75، شاشات البداية والحساب برقم ورمز واتساب
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:74 (D75)
- التاريخ: 2026-11-03
- المتطلب: باب محايد بثلاثة طرق، والحساب رقم ورمز واتساب بلا كلمة مرور، ورمز التسجيل لرقم عليه حساب يُدخله، وخطة الجوال لا تُضاف لحساب غير صاحبها، وعنوان الخطة لا يصل المزود.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D139 (طرق الدخول: الجوال وGoogle وApple والبريد؛ الرقم اختياري)، وD76 وD125
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts:924-930`، `backend/src/conversations/conversations.service.ts:124` و`:1152` (عنوان الخطة لا يصل المزود)
- الاختبار: `backend/test/auth-registration-security.test.ts`، `backend/test/auth-app-password-phone-proof.test.ts`
- الدليل: نجحا في 2026-11-30. ترتيب الأبواب وشكلها حسب الموك اب لم يُقارن هنا بالتطبيق الحقيقي.
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D75

### REQ-1039: D76، حدود D75 في النسخة الأولى
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:75 (D76)
- التاريخ: 2026-11-03
- المتطلب: إنشاء الحساب يحتاج رقمًا عليه واتساب، وإثبات الرقم صالح 10 دقائق وينشئ فقط، وأول كلمة مرور تكفيها جلسة قائمة.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D125 (أول كلمة مرور تحتاج رمزًا للرقم الحالي)، وD139 (رمز واحد يدخل أو ينشئ)
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts:493` (صلاحية 10 دقائق)، `:924-930`
- الاختبار: `backend/test/auth-app-password-phone-proof.test.ts:325` («a first password needs the code sent to the account's current number»)
- الدليل: نجح في 2026-11-30، ويثبت التعديل لا النص الأول. التعديل إصلاح RA-BE-141 في `001c71755`، والاختبار عُدّل فيه؛ ينقص إثبات القاعدة أ (يفشل عند `001c71755^`).
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D76

### REQ-1040: D77، فشل حفظ خطة الجوال في الحساب لا يحجب التطبيق
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:76 (D77)
- التاريخ: 2026-11-03
- المتطلب: زر يفتح الخطة المحلية مع شريط «ما انحفظت في حسابك بعد»، والحفظ يُعاد عند رجوع النت، ولا حذف إلا بيد صاحبها.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/home/screens/dashboard_entry_screen.dart:31` و`:131`
- الاختبار: `mobile/test/features/onboarding/local_plan_migration_screen_test.dart`
- الدليل: نجح في 2026-11-30. D77 إصلاح J1-01 (أول حفظ يذكره `c8fc9474b`)؛ ينقص إثبات القاعدة أ، وعلى جوال حقيقي لم يُجرَّب فشل الحفظ ثم رجوع النت.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D77

### REQ-1041: D78، «الخطوة الجاية» لها مصدر واحد مرتب في الخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:77 (D78)
- التاريخ: 2026-11-03
- المتطلب: مكان ثم ميزانية ثم مهر ثم أول اتفاق ثم ضيوف ثم عرض سعر، والمهر لصاحب الخطة فقط، والجوال يعرض ولا يرتب.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D130 (سياسة مكتوبة في REFINEMENT_SPEC 2.1، وتحتها «يحتاج متابعة N»)
- الملفات: `backend/src/dashboard/dashboard-next-steps.ts:88` و`:232`
- الاختبار: `backend/test/dashboard-next-step-policy.test.ts`، `mobile/test/features/wedding_plans/dashboard_guidance_test.dart`
- الدليل: نجحا في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D78

### REQ-1042: D79، المهر داخل «اتفقت على X»
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:78 (D79)
- التاريخ: 2026-11-03
- المتطلب: المهر يبقى داخل «اتفقت على X» في المال والرئيسية، ويُقال «مع المهر».
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D114، وD127 (Q-54)، وD135 (سطر «منها المهر، برّا الميزانية» خرج من الرئيسية إلى تبويب المال)
- الملفات: `mobile/lib/features/finance/screens/money_overview_screen.answer.dart:197`، `mobile/lib/features/finance/widgets/money_budget_words.dart:24`
- الاختبار: `mobile/test/features/finance/mahr_money_test.dart`، `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart`، `mobile/test/features/finance/local_budget_includes_mahr_test.dart`
- الدليل: نجحت في 2026-11-30. MONEY-03 يقول إن «منها المهر» قد يزيد عن الرقم الذي تحته؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D79
- مرتبط بالسجل: MONEY-03

### REQ-1043: D80، حقوق القراءة في الخطة واحدة لكل مشارك
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:79 (D80)
- التاريخ: 2026-11-03
- المتطلب: كل مشارك يقرأ الضيوف والمهام والحجوزات، ويعدّل في قسمه فقط، والمشاهد لا يعدّل، وأرقام الضيوف لصاحب الخطة ولمن أضافهم.
- حالة المتطلب: قائم
- الملفات: `backend/src/guests/guests.service.ts:193` و`:222`، `backend/src/marketplace/bookings.service.ts:309`
- الاختبار: `backend/test/guest-plan-read-d80.test.ts`، `backend/test/bookings-service.test.ts`، `mobile/test/features/guests/guest_details_screen_test.dart`
- الدليل: نجحت في 2026-11-30. SEC-07 يقول إن صلاحية الضيوف تعيد كتابة عنوان العرس وخريطته، وهي لصلاحية تعديل الخطة؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- القرار: D80
- مرتبط بالسجل: SEC-07

### REQ-1044: D81، دعوة المشارك تُرسل تلقائيًا من رقم اعّرست
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:80 (D81)
- التاريخ: 2026-11-03
- المتطلب: الدعوة تذهب من رقم التطبيق بنص يسمّي المرسل والخطة والرابط، ومعها «انسخ الرابط».
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D124 (Q-37: الاسم الأول للداعي وعنوان الخطة)، وD129 (الفصحى بدل اليمني)
- الملفات: `backend/src/modules/collaboration/internal/invitation-delivery.service.ts:24`، `backend/src/modules/collaboration/internal/sharing.service.ts:1738`، `mobile/lib/features/sharing/data/sharing_api.dart:16`
- الاختبار: `backend/test/invite-delivery.test.ts`
- الدليل: نجح في 2026-11-30. الإرسال الفعلي على واتساب يمر بقناة OpenWA ولم يُجرَّب هنا.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D81

### REQ-1045: D82، توسعة بطاقة دعوة الضيوف
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:81 (D82)
- التاريخ: 2026-11-03
- المتطلب: صورة ونص حر وموقع، وربط كل ضيف بمناسبته وردّه، والمواصفة تُعرض على رشاد قبل التنفيذ.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D83 (التفصيل الذي وافق عليه رشاد)، ثم D115، ثم D116
- الملفات: انظر البند REQ-1046
- الاختبار: انظر البند REQ-1046
- الدليل: القرار صار مواصفة في D83 ثم منظومة واحدة في D116 (12ب).
- الحكم: لم يُتحقق منه
- المرحلة: P-UX
- القرار: D82

### REQ-1046: D83، العرس دعوة ضمنية، والبطاقة واحدة، والنص يبنيه الخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:138 (D83)
- التاريخ: 2026-11-03
- المتطلب: كل ضيف مدعو للعرس، والمناسبات الأخرى تُربط به بردّ ومرافقين، والبطاقة محفوظة في الحساب، ونص الرسالة من الخادم وحده، والإرسال من جوال صاحب الخطة.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D115 (صورة البطاقة في معاينة الرابط)، ثم D116 (يعدّل D115: لا اعتماد على معاينة الرابط لإظهار الصورة)، ثم D124 (Q-44 حُسم (أ): المعاينة بلا صورة البطاقة)
- الملفات: `backend/src/guests/dto/create-guest-with-events.dto.ts:14`، `backend/src/guests/dto/set-invitation-card.dto.ts:6`، `backend/src/guests/guest-rsvp.service.ts:134`
- الاختبار: `backend/test/guest-events-d83.test.ts`، `backend/test/guest-rsvp.test.ts`
- الدليل: نجحا في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX
- القرار: D83

### REQ-1047: D84، سبب تعذر الوصول يُقاس ولا يُفترض
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:137 (D84)
- التاريخ: 2026-11-04
- المتطلب: «بدون نت» فقط حين ترفض شبكة الجوال، ومصدر واحد لحالة الوصول، وشاشة «فحص الاتصال».
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/network/server_reachability.dart:160`، `mobile/lib/core/config/build_info.dart:1`
- الاختبار: `mobile/test/core/network/server_reachability_test.dart`
- الدليل: نجح في 2026-11-30. D84 إصلاح (التطبيق قال «بدون نت» والنت شغال)، والاختبار أُضيف في `aaf5431a8`؛ ينقص إثبات القاعدة أ، وشاشة «فحص الاتصال» على جوال لم تُجرَّب.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D84

### REQ-1048: D85، عقد واحد للعمل بدون نت
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:136 (D85)
- التاريخ: 2026-11-04
- المتطلب: كل قراءة عبر `OfflineReads`، وكل كتابة على الخطة عبر `OfflineWrites.queued`، وما يحتاج الطرف الآخر عبر `serverOnly` بسبب مكتوب، والشاشة تعرض نسخة الجوال وتسأل الخادم معًا.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/offline/offline_contract.dart:22` و`:312`، `mobile/lib/core/offline/cached_first_load.dart:26`
- الاختبار: `mobile/test/core/offline/offline_contract_test.dart`، `mobile/test/core/offline/offline_contract_helpers_test.dart`
- الدليل: نجحا في 2026-11-30. TEST-10 يقول إن اختبار العقد يلتقط نداءات dio المكتوبة بنوعها فقط؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D85
- مرتبط بالسجل: TEST-10

### REQ-1049: D86، رحلة المال واحدة على الجوال وبدون نت
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:135 (D86)
- التاريخ: 2026-11-05
- المتطلب: الطابور يبقى عند تبديل السياق، والتغيير التابع ينتظر أصله، والمرفوض يُحذف بزر، وحدود الجوال تطابق الخادم، والملخص بدون نت آخر رد للخادم.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/offline/offline_status_widgets.dart:351` و`:428`
- الاختبار: `mobile/test/offline/money_offline_truth_test.dart`، `mobile/test/offline/offline_sync_error_handling_test.dart`
- الدليل: نجحا في 2026-11-30. في السجل بنود مفتوحة على الطابور نفسه (MOB-08، MOB-14) لم يُعد فحصها هنا.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D86
- مرتبط بالسجل: MOB-08، MOB-14

### REQ-1050: D87، علامة «قديمة» تُقاس لا تُفترض
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:134 (D87)
- التاريخ: 2026-11-06
- المتطلب: العقد يعدّ كل مرة يقدّم فيها نسخة الجوال، والشاشة تُعلَّم «قديمة» إذا ارتفع العدّاد.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/core/offline/cached_first_load.dart:26`، `mobile/lib/app.dart:76`
- الاختبار: `mobile/test/core/offline/offline_contract_helpers_test.dart`
- الدليل: نجح في 2026-11-30. D87 إصلاح (العلامة لم تظهر قط)، والاختبار أُضيف في `6bd7d1744`؛ ينقص إثبات القاعدة أ.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D87

### REQ-1051: D88، «Cannot GET» يعني أن الخادم أقدم من التطبيق
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:133 (D88)
- التاريخ: 2026-11-06
- المتطلب: رد المسار المجهول يصير رسالة واحدة برمز `SERVER_OLDER_THAN_APP`، وصفحة المزود تعرض شعاره حين لا غلاف.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D129 (فصحى مبسطة من مصدر نصوص واحد؛ النص صار «هذه الشاشة تعمل بعد تحديث عندنا، ولا يلزمك شيء.» بلا كلمة «الخادم»). ملاحظة إسناد: Q-32 (إزالة كلمة «الخادم») توصية في `docs/archive/DESIGN_STATUS.md:88` «لم تُنفَّذ» وقتها، ولا يذكرها صف D129 باسمها، فلا تُعدّ قرارًا
- الملفات: `mobile/lib/core/network/api_client.dart:21-26` و`:929-931`
- الاختبار: `mobile/test/core/network/api_client_error_test.dart`
- الدليل: نجح في 2026-11-30. الرمز باقٍ، والنص تغيّر عن نص القرار. D88 إصلاح، وأول اختبار يذكر الرمز في `d96a45814`؛ ينقص إثبات القاعدة أ.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D88

### REQ-1052: D89، المهام على عقد D85
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:132 (D89)
- التاريخ: 2026-11-06
- المتطلب: المهمة نفسها في الطابور، والخطوات الفرعية والتعيين ونقل المواعيد عبر `serverOnly` بسبب مكتوب.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D129 (رسائل المهام بالفصحى بدل اليمني)
- الملفات: `mobile/lib/features/tasks/data/task_timeline_api.dart:34`، `mobile/lib/core/experience_v3/aarast_journey_states.dart:161`
- الاختبار: `mobile/test/features/tasks/task_server_only_test.dart`
- الدليل: نجح في 2026-11-30. D89 إصلاح من تدقيق رحلة المهام، والاختبار أُضيف في `049171621`؛ ينقص إثبات القاعدة أ.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D89

### REQ-1053: D90، المزودون من جهة العرسان على عقد D85
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:131 (D90)
- التاريخ: 2026-11-06
- المتطلب: ما يصل المزود فورًا يمر عبر `serverOnly` بسبب مكتوب، والمفضلة في الطابور.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D129 (الرسائل بالفصحى)
- الملفات: `mobile/lib/features/marketplace/data/marketplace_api.dart:34`
- الاختبار: `mobile/test/features/marketplace/marketplace_server_only_test.dart`
- الدليل: نجح في 2026-11-30. D90 إصلاح من تدقيق رحلة المزودين، والاختبار أُضيف في `c8375c1f3`؛ ينقص إثبات القاعدة أ.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D90

### REQ-1054: D91، كل شاشة لها نسخة تقول «قديمة» حين لا يرد الخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:130 (D91)
- التاريخ: 2026-11-06
- المتطلب: العلامة المقاسة في كل الشاشات بصيغة العقد، ولوحة الإدارة تقول «الخادم على نسخة أقدم».
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/wedding_plans/screens/participant_home_screen.dart:299`
- الاختبار: `mobile/test/features/shell/participant_shell_test.dart`، `mobile/test/core/offline/offline_status_widgets_test.dart`
- الدليل: نجحا في 2026-11-30. لم تُفحص كل الشاشات الثماني المذكورة شاشة شاشة، ولا جزء لوحة الإدارة.
- الحكم: جزئي
- المرحلة: P-MOB
- القرار: D91

### REQ-1055: D92، حدود رموز واتساب، وتنبيه قبل حد التطبيق
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:129 (D92)
- التاريخ: 2026-11-07
- المتطلب: الحد اليومي للتطبيق (افتراضه 150) يبقى، و`/ready` يقول حالته، وفحص AWS يرسل بريدًا قرب الحد، وحد العنوان 10 في 10 دقائق و50 في اليوم.
- حالة المتطلب: قائم
- الملفات: `backend/src/platform/config/runtime-environment.ts:26`، `backend/src/platform/health/readiness.service.ts:74`، `backend/src/modules/identity/internal/auth/otp-dispatch-quota.service.ts:185` و`:289`، `deploy/aws/uptime.yaml` (التنبيه)
- الاختبار: `backend/test/otp-dispatch-quota.test.ts`
- الدليل: نجح في 2026-11-30. SEC-01 يقول إن ثلاث شبكات تستنفد رموز اليوم كلها، وCODE-08 يقول إن صف الحصة الواحد يحوّل الدخول المتزامن إلى «التسليم غير متاح»؛ لم يُعد فحصهما هنا. ووصول البريد من AWS لم يُجرَّب.
- الحكم: جزئي
- المرحلة: P-LIVE
- القرار: D92
- مرتبط بالسجل: SEC-01، CODE-08

### REQ-1056: D93، عقد واحد برقم بين التطبيق والخادم
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:128 (D93)
- التاريخ: 2026-11-07
- المتطلب: التطبيق يرسل `X-Aarast-Contract`، وكل نشر يضيف ولا يكسر، و`MIN_CLIENT_CONTRACT` يرد على الأقدم بـ426 فيتوقف طابوره ولا يُسقط شيئًا.
- حالة المتطلب: قائم
- الملفات: `backend/src/platform/http/client-contract.ts:9-20`، `backend/src/main.ts:85`، `deploy/aws/compose.yml:230`
- الاختبار: `backend/test/client-contract.test.ts`، `mobile/test/core/network/api_contract_test.dart`، `mobile/test/offline/offline_sync_error_handling_test.dart`
- الدليل: نجحت في 2026-11-30. السطر 230 من `compose.yml` يمرر المتغير اليوم، وREL-03 يقول إنه لا يصل؛ يحكم عليه متحققه. وDOC-04 يقول إن إجراء رفع العقد بلا أثر.
- الحكم: يعمل ومثبت
- المرحلة: P-RELEASE
- القرار: D93
- مرتبط بالسجل: REL-03، DOC-04

### REQ-1057: D94، الإبلاغ عن التقييم، والتقييم يبقى حتى يقرر الفريق
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:127 (D94)
- التاريخ: 2026-11-07
- المتطلب: كل حساب غير الكاتب يبلّغ مرة بسبب من ثلاثة، ولا إخفاء تلقائي، والفريق يقرر بلا أسماء المبلّغين.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/marketplace.prisma:626` (`ReviewReport`)، `mobile/lib/features/marketplace/data/marketplace_api.dart:45`، `mobile/lib/core/widgets/report_reason_sheet.dart:10`
- الاختبار: `backend/test/admin-presenter.test.ts`، `mobile/test/features/provider_portal/provider_review_reply_test.dart`
- الدليل: نجحا في 2026-11-30. لم يُشغَّل اختبار يرسل البلاغ نفسه ويتحقق من «مرة لكل حساب».
- الحكم: جزئي
- المرحلة: P-ADMIN
- القرار: D94

### REQ-1058: D95، الإبلاغ عن إجابة مساعد الخطة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:126 (D95)
- التاريخ: 2026-11-07
- المتطلب: «بلّغ عن الإجابة» تحت كل إجابة، والبلاغ وحده يحفظ الإجابة، و20 بلاغًا مفتوحًا لكل حساب، والفريق يقفلها.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/identity.prisma:323` (`AssistantAnswerReport`)، `backend/src/admin/admin.controller.ts:389`، `backend/src/admin/admin-mutation-executor.ts:408`
- الاختبار: `backend/test/assistant.test.ts`، `mobile/test/features/wedding_plans/plan_assistant_test.dart`
- الدليل: نجحا في 2026-11-30. ARCH-12 يقول إن الجدول وُضع تحت الهوية والكود في الرؤى.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- القرار: D95
- مرتبط بالسجل: ARCH-12

### REQ-1059: D96، الظهور المميز لا يُباع داخل التطبيق
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:125 (D96)
- التاريخ: 2026-11-07
- المتطلب: لا عرض بيع ولا رابط دعم للبيع داخل التطبيق، والصف للمزود معلومة بلا إجراء، والعرسان يرون «مميز».
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/featured-period-notices.service.ts:187`، `mobile/lib/features/provider_portal/screens/provider_profile_tab.dart:301`
- الاختبار: `backend/test/featured-placement.test.ts`، `mobile/test/features/provider_portal/provider_profile_test.dart`
- الدليل: نجحا في 2026-11-30. D96 إصلاح RA-ST-06 في `d2a3e182c`؛ ينقص إثبات القاعدة أ (أن الاختبار يفشل والسطر المحذوف موجود).
- الحكم: جزئي
- المرحلة: P-RELEASE
- القرار: D96

### REQ-1060: D97، جهاز المدير يُتذكر 30 يومًا حين يطلب فقط
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:124 (D97)
- التاريخ: 2026-11-07
- المتطلب: خانة «تذكّر هذا الجهاز» غير مؤشرة، والخادم لا يصدر الكوكي إلا بـ`rememberDevice: true`.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts:1423-1427`، `backend/src/modules/identity/api/auth-dto/complete-admin-login.dto.ts:17`
- الاختبار: `backend/test/admin-trusted-device.test.ts`، `admin-web/src/features/auth/LoginPage.test.tsx`، `admin-web/src/features/auth/transport.test.ts`
- الدليل: نجحت في 2026-11-30 (الإدارة: 9 ملفات، 104 اختبارات). القيمة الافتراضية `rememberDevice = false`. الإصلاح RA-AD-11 في `03d281141` غيّر اختباري الإدارة ولم يضف اختبارًا في الخادم، فنصف الخادم بلا اختبار يخصه؛ وينقص إثبات القاعدة أ.
- الحكم: جزئي
- المرحلة: P-ADMIN
- القرار: D97

### REQ-1061: D98، تقييم المزود بعد «ما صار» يتبع السبب
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:123 (D98)
- التاريخ: 2026-11-07
- المتطلب: «ما حضرنا» يبقي تقييم الزبون مفتوحًا، والأسباب الأخرى تغلقه.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/booking-aftercare.ts:20-25`، `backend/src/modules/marketplace/infrastructure/provider-read.service.ts:148`، `backend/src/modules/marketplace/infrastructure/marketplace-booking.repository.ts:509`
- الاختبار: `backend/scripts/smoke/marketplace-smoke.js:720` (فحص دخان يحتاج قاعدة بيانات)
- الدليل: الكود يحمل القاعدة في الموضعين. لا اختبار وحدة يذكر `WE_DID_NOT_ATTEND`، والدخان لم يُشغَّل هنا.
- الحكم: لم يُتحقق منه
- المرحلة: P-TEST
- القرار: D98

### REQ-1062: D99، الخطة تحمل حتى 5000 ضيف، وقائمتها تُقرأ كاملة
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:122 (D99)
- التاريخ: 2026-11-07
- المتطلب: حد 5000 ضيف، والإضافة فوقه تُرفض بسبب عربي، واستيراد خطة الجوال بالحد نفسه، والقائمة كاملة بلا صفحات.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/guests/public/guest-text-limits.ts:18`، `backend/src/guests/guests.service.ts:1381`، `backend/src/modules/guests/infrastructure/guests.repository.ts:14`
- الاختبار: `backend/test/guest-plan-limit-d99.test.ts`، `mobile/test/features/guests/guest_plan_limit_test.dart`
- الدليل: نجحا في 2026-11-30. D99 إصلاح RA-BE-62 في `b8da94025`، واختبار الخادم أُضيف فيه؛ ينقص إثبات القاعدة أ (يفشل عند `b8da94025^`).
- الحكم: جزئي
- المرحلة: P-UX
- القرار: D99

### REQ-1063: الأرقام الخمسة والثلاثون الغائبة عن السجل الحالي
- الجزء: القرارات
- المصدر: docs/project/DECISIONS.md:3 (قاعدة «أي قرار قديم غير مذكور هنا فهو ساقط»)، و`git show 2492d244:docs/project/DECISIONS.md`
- التاريخ: 2026-10-22
- المتطلب: القرارات D2 وD5 وD7 وD9، وD12 إلى D21، وD23 إلى D28، وD30 إلى D32، وD35 إلى D40، وD44 إلى D47، وD54 وD64 ساقطة بنص السجل.
- حالة المتطلب: غير واضح
- الملفات: إحالات صريحة في الكود برقم القرار: `mobile/lib/core/experience_v3/aarast_journey_hero.dart:10` (D45) و`:71` (التدرج)، `mobile/lib/app.dart:153` (D30)، `mobile/lib/core/experience_v3/aarast_v3_foundations.dart:52` (D2). وسلوك يطابق نص قرار ساقط بلا إحالة برقمه: `mobile/lib/features/wedding_plans/screens/mahr_moment_screen.dart:112` (لحظة «سلّمت المهر كاملًا»، وهي D64 y08 في النص الكامل) و`mobile/lib/features/marketplace/widgets/provider_trust_signals.dart:42` (`priceAgeLine`، وهي f03 «آخر تحديث للسعر» في D13 بالنص الكامل). هذان الأخيران لا يحملان ذكرًا لـD64 ولا D13.
- الاختبار: لا اختبار
- الدليل: السجل الحالي يحيل إلى D45 (`DECISIONS.md:40` في صف D3، و`:120` في صف D101) وإلى D30 (`:73` في صف D74، و`:92` في صف D119). أمر البحث: `for n in 2 13 14 30 32 45 64; do grep -nE "\bD$n\b" docs/project/DECISIONS.md | grep -vE "^[0-9]+:\| D$n \|"; done` فأعاد 40 و120 لـD45 و73 و92 لـD30 وصفرًا للباقي (D2 وD13 وD14 وD32 وD64). فلا يحيل السجل الحالي إلى D32 ولا D2؛ الإحالة «D33 تعكس D32» وَ«D43 (D2 delivered)» في النص الكامل القديم وحده (`git show 2492d244:docs/project/DECISIONS.md` السطور 466-467 و477). الكود يحيل إلى D2 في `aarast_v3_foundations.dart:52`. فإما أن بعضها سارٍ ولم يُذكر، أو أن القرارات التي تستند إليها ناقصة.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC
- مرتبط بالسجل: DOC-06، NEW-702

## دراسة الفكرة: كل اقتراح وتصنيفه

المصدر `sources/wedding-study.txt`، وأرقام الأقسام منه. الدراسة غير مؤرخة، وأقدم إشارة إليها في السجل القديم 2026-10-22 («wedding.md section 9»)، فهذا تاريخ بنودها.

### REQ-1101: التمركز: نظام إدارة مالي للزواج أولًا، ثم السوق، ثم الذكاء الاصطناعي
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:7-9، :42-52، :416-427 (الأقسام 1 و5 و20)
- التاريخ: 2026-10-22
- المتطلب: التطبيق لوحة تحكم مالية وتشغيلية للزواج، لا دليل أعراس.
- التصنيف: معتمد
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/` (المال قلب الخطة)، `docs/project/DECISIONS.md:15` (التطبيق يتتبع المال فقط)
- الاختبار: لا اختبار (تمركز لا سلوك)
- الدليل: المال والمهام والضيوف والمزودون كلها داخل الخطة؛ والسوق جزء منها.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC

### REQ-1102: الميزانية: إجمالي، وتقسيم على البنود، ومخطط مقابل مدفوع مقابل باقٍ
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:70-75 (القسم 7.1)
- التاريخ: 2026-10-22
- المتطلب: ميزانية كلية، وبنود لها مخصص وتقدير، والمتفق والمدفوع والباقي.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D105 وD109 (التقدير والمتوقع)، وD114 (المهر داخل الميزانية أو خارجها)
- الملفات: `backend/src/modules/finance/domain/budget-allocation-policy.ts`، `backend/src/modules/finance/domain/expected-cost-policy.ts`، `backend/src/modules/finance/infrastructure/money-picture.ts:44`
- الاختبار: `backend/test/b5-review-money.test.ts`، `backend/test/budget-includes-mahr.test.ts`، `mobile/test/features/finance/money_items_tab_test.dart`
- الدليل: نجحت في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY

### REQ-1103: تنبيه عند تجاوز بند
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:75 (القسم 7.1)
- التاريخ: 2026-10-22
- المتطلب: يُنبَّه صاحب الخطة إذا تجاوز بند حده.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D105 (التحذير من المتوقع لا من الاتفاقات وحدها)، وD109
- الملفات: `backend/src/modules/finance/domain/expected-cost-policy.ts:6` (التكلفة المتوقعة D105 وD109 التي يُقاس بها التجاوز)، `backend/src/dashboard/dashboard.service.ts:415` («فوق الميزانية» بالتكلفة المتوقعة)، `backend/src/dashboard/dashboard-summary.presenter.ts:66`. (السطر 13 السابق في `expected-cost-policy.ts` عن «ما أحتاجها» D72 لا عن التجاوز)
- الاختبار: `backend/test/budget-item-suggestion.test.ts`
- الدليل: نجح في 2026-11-30. قاعدة «فوق الميزانية» نفسها في D105 (12ب).
- الحكم: جزئي
- المرحلة: P-MONEY

### REQ-1104: تسجيل مصروف ودفعة مقدمة
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:77-80 (القسم 7.2)، :130 (القسم 8)
- التاريخ: 2026-10-22
- المتطلب: يُسجَّل المصروف والعربون.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D41 (العربون دفعة عادية)، وD107 (المصروف نوع من الاتفاق)
- الملفات: `backend/src/wedding-costs/wedding-costs.service.ts`، `backend/prisma/schema/finance.prisma` (`WeddingCost`، `CostPayment`)
- الاختبار: `backend/test/finance-port.test.ts`، `mobile/test/offline/money_offline_truth_test.dart`
- الدليل: نجحا في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-MONEY

### REQ-1105: تسجيل دين أو قسط
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:81 (القسم 7.2)، :130
- التاريخ: 2026-10-22
- المتطلب: في الدراسة: «تسجيل دين أو قسط».
- التصنيف: ساقط بقرار
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم. صفّا «قانوني» و«تسمية» في `docs/project/DECISIONS.md:16-17` (الدين مصدر فلوس من نوع سلفة مع جدول سداد، وكلمة «أقساط» ممنوعة) يعدّلان «دين أو قسط»، لكنهما بلا رقم قرار ولا تاريخ
- الملفات: `backend/prisma/schema/finance.prisma` (`FundingSource`، `LoanRepayment`)، `backend/src/shared-kernel/copy/banned-words.ar.ts:2-16`
- الاختبار: `mobile/test/core/copy/one_word_for_one_thing_test.dart:46` (لا «قسط» في نص)
- الدليل: نجح في 2026-11-30. البحث عن «قسط/أقساط» في نصوص الواجهة: لا شيء إلا قاعدة المساعد التي تمنعها. MONEY-12 يقول إن إجابة المساعد لا تُفحص من الكلمة؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- مرتبط بالسجل: MONEY-12

### REQ-1106: تاريخ الاستحقاق، ومن المسؤول عن الدفع
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:82-83 (القسم 7.2)
- التاريخ: 2026-10-22
- المتطلب: لكل دفعة موعد، ولكل اتفاق دافع.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D106 (الاستحقاق غير التذكير)، وD112 (Q-24: نصيب صاحب الخطة من الاتفاق المشترك)
- الملفات: `backend/src/modules/finance/domain/payment-schedule-policy.ts`، `backend/src/modules/finance/domain/payer-policy.ts`
- الاختبار: `backend/test/b5-review-money.test.ts`
- الدليل: نجح في 2026-11-30. MONEY-07 يقول إن Q-24 مسجل محسومًا وغير مبني؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- مرتبط بالسجل: MONEY-07

### REQ-1107: إرفاق صورة إيصال أو اتفاق
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:84 (القسم 7.2)، :326 (القسم 16)
- التاريخ: 2026-10-22
- المتطلب: صورة الإيصال تُرفق بالدفعة أو الاتفاق وتُخزن.
- التصنيف: معتمد
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/finance.prisma:186` (`CostReceipt`)
- الاختبار: `backend/scripts/smoke/cost-receipts-smoke.js` (يحتاج قاعدة بيانات)
- الدليل: النموذج موجود. لا قرار ساري يذكره، والدخان لم يُشغَّل هنا.
- الحكم: لم يُتحقق منه
- المرحلة: P-TEST

### REQ-1108: قائمة مهام جاهزة حسب المدينة والنمط
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:88 (القسم 7.3)، :131 (القسم 8)
- التاريخ: 2026-10-22
- المتطلب: قائمة مهام جاهزة تختلف بالمدينة والنمط.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: C6 (عدد المهام من الكتالوج)، وD43 (قائمة لكل نوع خطة)
- الملفات: `backend/src/catalogs/reference-catalog.defaults.ts`
- الاختبار: `mobile/test/features/wedding_plans/bride_home_test.dart`
- الدليل: القائمة من الكتالوج بنوع الخطة؛ لا شيء يغيّرها بالمدينة، فهذا الجزء غير مبني ولا قرار فيه.
- الحكم: جزئي
- المرحلة: P-DEC

### REQ-1109: مهام للعريس وللعروسة ومشتركة وللأهل
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:89-92 (القسم 7.3)
- التاريخ: 2026-10-22
- المتطلب: كل مهمة لها من يقوم بها.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: C27 وC28 (من يُسند إليه)، وD75 (العريس والعروسة كل واحد خطته)
- الملفات: `backend/src/tasks/tasks.service.ts`، `backend/prisma/schema/tasks.prisma`
- الاختبار: `mobile/test/features/tasks/task_server_only_test.dart`
- الدليل: نجح في 2026-11-30 (التعيين عبر `serverOnly`). SEC-06 وSEC-11 يقولان إن صلاحية المهام تتجاوز حدها؛ لم يُعد فحصهما هنا.
- الحكم: جزئي
- المرحلة: P-UX
- مرتبط بالسجل: SEC-06، SEC-11

### REQ-1110: عدّاد تنازلي ليوم الزواج
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:93 (القسم 7.3)
- التاريخ: 2026-10-22
- المتطلب: الرئيسية تعدّ الأيام إلى العرس.
- التصنيف: معتمد
- حالة المتطلب: غير واضح
- الملفات: `mobile/lib/core/experience_v3/aarast_journey_hero.dart:71`، `backend/src/dashboard/dashboard-summary.presenter.ts:158`
- الاختبار: `backend/test/dashboard-summary-presenter.test.ts`
- الدليل: نجح في 2026-11-30. بطاقة العد قررها D45، وD45 غائب عن السجل الحالي (انظر REQ-1063).
- الحكم: يعمل ومثبت
- المرحلة: P-UX

### REQ-1111: حساب عريس وحساب عروسة وحساب مشترك
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:95-99 (القسم 7.4)
- التاريخ: 2026-10-22
- المتطلب: في الدراسة حساب مشترك بين العروسين.
- التصنيف: ساقط بقرار
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D75 (العريس والعروسة كل واحد خطته، ولا وعد بإضافة الطرف الثاني)
- الملفات: `backend/prisma/schema/collaboration.prisma:1-12` (الدور `GROOM`/`BRIDE` شريك في خطة، لا حساب مشترك)
- الاختبار: `backend/test/plan-permissions.test.ts`
- الدليل: نجح في 2026-11-30. لا حساب مشترك؛ الشريك عضو في خطة الآخر.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC

### REQ-1112: مشاركة محدودة مع الأهل، وإخفاء الديون والمصاريف افتراضيًا
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:60، :100-101، :132، :298-304 (الأقسام 6 و7.4 و8 و14)
- التاريخ: 2026-10-22
- المتطلب: الأهل يرون المهام والمواعيد، والمال مخفي عنهم ما لم يُسمح.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D29 وD34 (الأدوار)، وD52 وD80 (حقوق القراءة)، وصف «قانوني» الثاني (مصادر الفلوس لصاحب الخطة فقط)
- الملفات: `backend/src/modules/collaboration/internal/plan-permissions.ts:15` و`:37-75`
- الاختبار: `backend/test/plan-permissions.test.ts`، `backend/test/stored-permission-boundary.test.ts`، `backend/test/contribution-history-money-access.test.ts`
- الدليل: نجحت في 2026-11-30. رؤية المال `false` افتراضيًا للأهل والمساعد والمشاهد. SEC-04 وSEC-09 وSEC-10 يقولان إن أجزاء من المال تتسرب؛ لم يُعد فحصها هنا.
- الحكم: جزئي
- المرحلة: P-MONEY
- مرتبط بالسجل: SEC-04، SEC-09، SEC-10

### REQ-1113: دليل المزودين: أسعار تقريبية أو باقات، وآخر تحديث للسعر، والأسعار نطاقات لا وعود
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:105-106، :300-301، :314-315 (الأقسام 7.5 و14 و15)
- التاريخ: 2026-10-22
- المتطلب: السعر يُعرض «من X» أو باقات، ومعه آخر تحديث له.
- التصنيف: معتمد
- حالة المتطلب: غير واضح
- الملفات: `mobile/lib/features/marketplace/widgets/provider_details_view.dart:758` («من 250,000 ر.ي»)، `mobile/lib/features/marketplace/widgets/provider_result_card.dart:137`، `mobile/lib/features/marketplace/widgets/provider_trust_signals.dart:14` و`:42`
- الاختبار: `mobile/test/features/marketplace/quote_request_screen_test.dart`
- الدليل: «من X» والباقات معروضة. أما آخر تحديث للسعر فلا يراه العريس: `priceAgeLine` بلا مستعمل، و`latestPriceUpdate` تستعمله شاشة خدمات المزود وحدها (`provider_services_screen.dart:75`). القرار الذي قرره (D13) غائب عن السجل الحالي.
- الحكم: جزئي
- المرحلة: P-UX
- مرتبط بالسجل: STATUS-08، UI-04

### REQ-1114: دليل المزودين: صور، وتقييمات، و«موثّق»
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:107-108، :302 (القسمان 7.5 و14)
- التاريخ: 2026-10-22
- المتطلب: صور المزود وتقييماته، وعلامة توثيقه.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D62 (مراجعة الصور)، وD94 (الإبلاغ عن التقييم)، وD127 (Q-73: غير الموثّق بعد الموثّق)
- الملفات: `mobile/lib/features/marketplace/widgets/provider_result_card.dart:24`، `backend/src/marketplace/provider-ranking.ts:36`
- الاختبار: `backend/test/provider-portfolio.test.ts`، `backend/test/provider-availability-ranking.test.ts`، `mobile/test/features/marketplace/provider_service_gallery_test.dart`
- الدليل: نجحت في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX

### REQ-1115: دليل المزودين: موقع، وواتساب مباشر، وطلب عرض سعر
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:109-111، :134 (القسمان 7.5 و8)
- التاريخ: 2026-10-22
- المتطلب: المدينة والموقع، ورابط واتساب، وطلب عرض سعر بنموذج.
- التصنيف: معتمد
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/marketplace/data/provider_contact_links.dart:3`، `backend/prisma/schema/marketplace.prisma` (`QuoteRequest`)
- الاختبار: `mobile/test/features/marketplace/quote_request_screen_test.dart`، `backend/test/quote-offer-review-fixes.test.ts`
- الدليل: نجحا في 2026-11-30. STATUS-04 يقول إن مدخل «الحي» غير موجود في بيانات المزود.
- الحكم: جزئي
- المرحلة: P-UX
- مرتبط بالسجل: STATUS-04

### REQ-1116: مساعد AI عملي: خطة، وتوزيع ميزانية، ومقارنة عروض، وبدائل أرخص، وما نُسي، ورسالة تفاوض
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:113-119، :347-359 (القسمان 7.6 و17)
- التاريخ: 2026-10-22
- المتطلب: مساعد يجيب بأرقام الخطة ولا يخترع.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D95 (الإبلاغ عن الإجابة)، وD124 (Q-41: ما يُرسل وسقف شهري لكل حساب)
- الملفات: `backend/src/dashboard/assistant/assistant.prompt.ts:85-110` (الأنواع PLAN وBUDGET_SPLIT وCOMPARE_QUOTES وCHEAPER وFORGOTTEN وNEGOTIATION وQUESTION)، `backend/src/dashboard/assistant/assistant-config.ts:18`
- الاختبار: `backend/test/assistant.test.ts`، `mobile/test/features/wedding_plans/plan_assistant_test.dart`
- الدليل: نجحا في 2026-11-30. «ذكّرني بالدفعات» تؤديه الإشعارات لا المساعد. وهل المساعد مفعّل في الإنتاج (مفتاح النموذج) لم يُفحص هنا.
- الحكم: يعمل ومثبت
- المرحلة: P-UX

### REQ-1117: الإصدار الأول: تسجيل برقم الهاتف، والمدينة والتاريخ والميزانية
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:127-129 (القسم 8)
- التاريخ: 2026-10-22
- المتطلب: الحساب برقم الهاتف، والبداية تسأل المدينة والتاريخ والميزانية.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D75 وD76 (رقم ورمز واتساب)، وD139 (Google وApple والبريد، والرقم اختياري)
- الملفات: `backend/src/modules/identity/internal/auth/auth.service.ts:924-930`، `backend/src/onboarding/`
- الاختبار: `backend/test/auth-registration-security.test.ts`
- الدليل: نجح في 2026-11-30. أسئلة البداية لم تُمشَ على التطبيق الحقيقي هنا.
- الحكم: جزئي
- المرحلة: P-UX

### REQ-1118: الإصدار الأول: دليل بسيط في مدينة واحدة، ولوحة إدارة يدوية للموردين
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:133، :135، :269-278 (القسمان 8 و13)
- التاريخ: 2026-10-22
- المتطلب: البدء بمدينة واحدة وفئات قليلة، والفريق يدير المزودين يدويًا.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D128 (Q-63: ريال صنعاء)، وD11 (توقيت صنعاء)
- الملفات: `admin-web/src/features/providers/`، `backend/src/admin/admin.service.ts:996`
- الاختبار: اختبارات `admin-web/src/features/providers` (ضمن 9 ملفات نجحت)
- الدليل: نجحت في 2026-11-30. الدليل غير مقصور بالكود على مدينة؛ قصره قرار تشغيلي لا قرار فيه.
- الحكم: جزئي
- المرحلة: P-DEC

### REQ-1119: لا تقسيط ولا محفظة ولا دفع داخل التطبيق
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:137-141، :179-182، :192-214، :339-344، :392-397 (الأقسام 8 و9.5 و10 و16 و18)
- التاريخ: 2026-10-22
- المتطلب: لا يمسك التطبيق مالًا ولا يقرض، والدفع والتقسيط والتأمين والتوفير المسبق بعد شريك مرخص فقط.
- التصنيف: ساقط بقرار
- حالة المتطلب: قائم
- الملفات: `backend/src/dashboard/assistant/assistant.prompt.ts:93` (المساعد لا ينصح بالاقتراض)
- الاختبار: لا اختبار يمنع دخول مزوّد دفع
- الدليل: لا مكتبة دفع في `backend/package.json` ولا `mobile/pubspec.yaml`، ولا نموذج محفظة في المخطط (بحث 2026-11-30).
- الحكم: يعمل ومثبت
- المرحلة: P-DEC

### REQ-1120: لا حجز مؤكد مع عربون في البداية
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:142 (القسم 8)
- التاريخ: 2026-10-22
- المتطلب: لا تحصيل عربون لتأكيد الحجز.
- التصنيف: ساقط بقرار
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D41 (العربون دفعة عادية)، وD60 (الحجز بطاقة المزود اليومية بلا مال)
- الملفات: `backend/prisma/schema/marketplace.prisma` (`Booking` بلا مبلغ)، `backend/src/marketplace/booking-aftercare.ts`
- الاختبار: `backend/test/bookings-service.test.ts`
- الدليل: نجح في 2026-11-30. الحجز قائم بلا تحصيل؛ التأكيد من المزود.
- الحكم: يعمل ومثبت
- المرحلة: P-DEC

### REQ-1121: لا نظام تقييم معقد، ولا إدارة مدعوين كاملة، ولا ذكاء اصطناعي متقدم في البداية
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:143-145 (القسم 8)
- التاريخ: 2026-10-22
- المتطلب: الدراسة تؤخر هذه الثلاثة.
- التصنيف: ساقط بقرار
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D82 وD83 وD116 (إدارة الضيوف والمناسبات والدعوات مبنية كاملة)، وD95 (المساعد)
- الملفات: `backend/src/guests/guest-rsvp.service.ts`، `backend/prisma/schema/guests.prisma:174` (`GuestInvitationSend`)
- الاختبار: `backend/test/guest-rsvp.test.ts`، `backend/test/guest-events-d83.test.ts`
- الدليل: نجحا في 2026-11-30. القرارات اللاحقة بنت إدارة الضيوف بخلاف اقتراح الدراسة؛ التقييم نجوم ونص.
- الحكم: يعمل ومثبت
- المرحلة: P-UX

### REQ-1122: اشتراك الموردين بباقات، وظهور أعلى مدفوع
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:153-157 (القسم 9.1)
- التاريخ: 2026-10-22
- المتطلب: باقة مجانية، ومدفوعة بظهور أعلى، واحترافية.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D51 (الظهور المميز خارج التطبيق)، وD96 (لا بيع داخل التطبيق)
- الملفات: `backend/src/admin/admin-featured-placements.ts:54`، `backend/prisma/schema/marketplace.prisma` (`ProviderFeaturedPeriod`)
- الاختبار: `backend/test/featured-placement.test.ts`
- الدليل: نجح في 2026-11-30. الظهور المميز مبني؛ مستويات الاشتراك الثلاثة لا نموذج لها (البحث عن PROFESSIONAL في المخطط: صفر)، وكان في السجل القديم صف بلا رقم يقرّها في النسخة الأولى (2026-10-22) وليس في السجل الحالي.
- الحكم: جزئي
- المرحلة: P-DEC

### REQ-1123: عمولة على الحجوزات من المورد
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:159-162 (القسم 9.2)
- التاريخ: 2026-10-22
- المتطلب: عمولة بعد بناء الثقة، من المورد.
- التصنيف: مستقبلي
- حالة المتطلب: غير واضح
- الملفات: لا موضع
- الاختبار: لا اختبار
- الدليل: البحث عن commission وعمولة في `backend/src` و`mobile/lib`: صفر. ولا قرار فيها.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC

### REQ-1124: إعلانات موجهة
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:164-170 (القسم 9.3)
- التاريخ: 2026-10-22
- المتطلب: إعلانات قاعات وفساتين وذهب وأثاث وشهر عسل.
- التصنيف: ساقط بقرار
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D96 (الظهور المميز لا يُعرض للبيع داخل التطبيق، ويبقى البيع بيد الفريق خارجه؛ لا يقول القرار «لا شبكة إعلانات»، وغياب الشبكة من `mobile/pubspec.yaml` وقائع الكود)
- الملفات: لا شبكة إعلانات في `mobile/pubspec.yaml`
- الاختبار: `backend/test/featured-placement.test.ts`
- الدليل: نجح في 2026-11-30. D131 يذكر قرارًا ينتظر رشاد: تسمية «مميز» إلى «إعلان».
- الحكم: يعمل ومثبت
- المرحلة: P-DEC

### REQ-1125: خدمات Premium للمستخدم
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:172-177 (القسم 9.4)
- التاريخ: 2026-10-22
- المتطلب: خطة متقدمة وقوالب ومساعد أوسع وتقارير مصاريف بمقابل.
- التصنيف: مستقبلي
- حالة المتطلب: غير واضح
- الملفات: لا موضع لاشتراك مستخدم
- الاختبار: لا اختبار
- الدليل: لا نموذج اشتراك ولا دفع للمستخدم، ولا قرار فيه. المساعد مجاني بحدود يومية وشهرية (`assistant-config.ts:25-27`).
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC

### REQ-1126: بيانات سوقية مجهولة الهوية وبموافقة واضحة
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:184-190 (القسم 9.6)، :397 (القسم 18)
- التاريخ: 2026-10-22
- المتطلب: متوسطات الأسعار ونطاقات الميزانيات، مجمعة ومجهولة وبموافقة.
- التصنيف: معتمد
- حالة المتطلب: غير واضح
- الملفات: `backend/src/admin/admin-success-report.ts:26` (`SPENDING_MIN_PLANS = 5`)، `backend/src/dashboard/assistant/assistant.service.ts:565` (نطاقات أسعار المزودين للمساعد)
- الاختبار: `backend/test/spending-report.test.ts`، `backend/test/admin-success-report.test.ts`
- الدليل: نجحا في 2026-11-30: تقرير الإدارة يجمع ما اتفقت عليه الخطط لكل بند بلا هوية، ولا يظهر بأقل من خمس خطط. أما «بموافقة واضحة» فلم يُقرأ نص الخصوصية لهذا. ولا قرار ساري يذكر التقرير (G41 في سجل قديم).
- الحكم: جزئي
- المرحلة: P-DEC

### REQ-1127: خطة التحقق من الفكرة والتجربة الأولى
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:232-265، :361-383 (القسمان 12 و18)
- التاريخ: 2026-10-22
- المتطلب: مقابلات، ونموذج بلا تطبيق كامل، ثم تجربة على 100 إلى 300 مستخدم.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D76 (تجربة الأشخاص الخمسة)، وD100 (التجربة المغلقة على Google Play: 12 مختبرًا 14 يومًا)
- الملفات: لا موضع (عمل تشغيلي)
- الاختبار: لا اختبار
- الدليل: ليست سلوكًا في الكود.
- الحكم: لم يُتحقق منه
- المرحلة: P-RELEASE

### REQ-1128: قنوات التسويق: QR في القاعات، ومشاركة القوائم والميزانية على واتساب
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:27، :280-287 (القسمان 3 و13)
- التاريخ: 2026-10-22
- المتطلب: كل قاعة تعطي العريس QR، والقوائم والميزانية تُشارَك برابط أو رسالة.
- التصنيف: مستقبلي
- حالة المتطلب: غير واضح
- الملفات: `mobile/lib/core/utils/whatsapp_share.dart` (المشاركة على واتساب)
- الاختبار: لا اختبار
- الدليل: لا مكتبة QR في `mobile/pubspec.yaml` ولا كود QR (بحث 2026-11-30). D103 يذكر «نص المشاركة»؛ ما الذي يُشارَك بالضبط لم يُفحص هنا. ولا قرار في QR.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC

### REQ-1129: عربي بالكامل، واللهجة اليمنية في النصوص التسويقية
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:27، :293 (القسمان 3 و14)
- التاريخ: 2026-10-22
- المتطلب: الواجهة عربية من اليمين، واللهجة اليمنية مفضلة في التسويق.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D129 (فصحى مبسطة دافئة في التطبيق، وهو الذي يحل محل صوت اللهجة Q-35)
- الملفات: `mobile/lib/l10n/parts/*.arb`، `backend/src/shared-kernel/copy/`
- الاختبار: `mobile/test/core/copy/one_dialect_test.dart`
- الدليل: نجح في 2026-11-30. التسويق خارج الكود. MOB-13 يقول إن «مصدر نصوص واحد» غير صحيح في أغلبه؛ لم يُعد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-UX
- مرتبط بالسجل: MOB-13

### REQ-1130: سريع وخفيف، ويعمل جزئيًا بدون نت
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:11، :294-295، :312 (الأقسام 1 و14 و15)
- التاريخ: 2026-10-22
- المتطلب: تطبيق منخفض الاستهلاك، وجزء من وظائفه بلا نت.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D85 إلى D91 (عقد العمل بدون نت)
- الملفات: `mobile/lib/core/offline/offline_contract.dart:22`
- الاختبار: `mobile/test/core/offline/offline_contract_test.dart`، `mobile/test/offline/money_offline_truth_test.dart`
- الدليل: نجحا في 2026-11-30. «خفيف» لم يُقس (حجم التطبيق واستهلاك البيانات). وTEST-06 يقول إن المخزن الحقيقي (SQLCipher) لا يمر في أي فحص آلي.
- الحكم: جزئي
- المرحلة: P-MOB
- مرتبط بالسجل: TEST-06

### REQ-1131: واتساب جزء من التجربة
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:296، :312 (القسمان 14 و15)
- التاريخ: 2026-10-22
- المتطلب: الرموز والدعوات والتواصل عبر واتساب.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D81 (دعوة المشارك من رقم التطبيق)، وD116 (دعوة الضيوف من واتساب صاحب الخطة يدويًا)
- الملفات: `backend/src/platform/otp-transport/`، `backend/src/modules/collaboration/internal/invitation-delivery.service.ts:24`، `mobile/lib/features/guests/screens/guest_send_screen.dart`
- الاختبار: `backend/test/invite-delivery.test.ts`، `backend/test/otp-dispatch-quota.test.ts`
- الدليل: نجحا في 2026-11-30. القناة غير رسمية بنقطة فشل واحدة (REL-01، RISK-01).
- الحكم: جزئي
- المرحلة: P-LIVE
- مرتبط بالسجل: REL-01، RISK-01

### REQ-1132: لا يطلب بيانات كثيرة في البداية
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:297 (القسم 14)
- التاريخ: 2026-10-22
- المتطلب: البداية تسأل أقل ما يمكن.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D75 (الخطة تُحفظ على الجوال أولًا)، وD139 (الاسم وحده عند إنشاء الحساب)
- الملفات: `backend/src/onboarding/`، `mobile/lib/features/onboarding/`
- الاختبار: `mobile/test/features/onboarding/local_plan_migration_screen_test.dart`
- الدليل: نجح في 2026-11-30. عدد أسئلة البداية لم يُعدّ على التطبيق الحقيقي.
- الحكم: جزئي
- المرحلة: P-UX

### REQ-1133: الخصوصية بين العريس والعروسة
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:58، :298-304، :313 (الأقسام 6 و14 و15)
- التاريخ: 2026-10-22
- المتطلب: لكل طرف ما يخصه، ولا يُكشف إلا ما يختاره.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D75 (كل واحد خطته، وعنوان الخطة لا يصل المزود)، وD127 (Q-57: رقم العروسة لا يذهب للمزود إلا إذا شغّلته)
- الملفات: `backend/src/conversations/conversations.service.ts:1152`، `mobile/lib/features/marketplace/screens/quote_request_screen.dart`
- الاختبار: `mobile/test/features/marketplace/quote_request_screen_test.dart`
- الدليل: نجح في 2026-11-30. Q-57 بند مفتوح في السجل (حُسم ولم يُتحقق منه).
- الحكم: جزئي
- المرحلة: P-MONEY
- مرتبط بالسجل: Q-57

### REQ-1134: تجربة العروسة مستقلة لا ملحق للعريس
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:58 (القسم 6)
- التاريخ: 2026-10-22
- المتطلب: للعروسة خطتها ولونها وخطابها.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D43 وD68 وD75
- الملفات: `mobile/lib/core/experience_v3/aarast_journey_profile.dart:8-24`
- الاختبار: `mobile/test/features/wedding_plans/bride_home_test.dart`، `mobile/test/core/theme/plan_accent_leak_test.dart`
- الدليل: نجحا في 2026-11-30.
- الحكم: يعمل ومثبت
- المرحلة: P-UX

### REQ-1135: الرؤية التقنية الأولى: Flutter وNestJS وPostgreSQL، وإشعارات، ولوحة إدارة، ونظام صلاحيات
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:321-329 (القسم 16)
- التاريخ: 2026-10-22
- المتطلب: هذه المكونات في المرحلة الأولى.
- التصنيف: معتمد
- حالة المتطلب: قائم
- الملفات: `mobile/`، `backend/`، `admin-web/`، `backend/src/push/`، `backend/src/modules/collaboration/internal/plan-permissions.ts`
- الاختبار: `backend/test/push-notifications.test.ts`، `backend/test/plan-permissions.test.ts`
- الدليل: نجحا في 2026-11-30. وصول الإشعار إلى جوال حقيقي شرطه D132 ولم يُجرَّب هنا.
- الحكم: جزئي
- المرحلة: P-RELEASE

### REQ-1136: المرحلة الثانية: توصيات، ومقارنة عروض، وتوقع تجاوز الميزانية، وتصنيف الموردين، وتحليلات أسعار
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:331-337 (القسم 16)
- التاريخ: 2026-10-22
- المتطلب: هذه المزايا بعد الأساس.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D103 وD105 (توقع النقص والتجاوز)، وD131 (ترتيب المزودين)، وD124 (Q-36: التوفر والترتيب، ضمن Q-33 إلى Q-49 المفوّضة)، وD95 (المساعد)
- الملفات: `backend/src/marketplace/provider-ranking.ts:36`، `backend/src/modules/finance/domain/expected-cost-policy.ts`
- الاختبار: `backend/test/provider-availability-ranking.test.ts`، `backend/test/assistant.test.ts`
- الدليل: نجحا في 2026-11-30. مقارنة مزودَين قررها D14 الغائب عن السجل (نصه الكامل في `2492d244:docs/project/DECISIONS.md:448`، «قارن الملفين»، لا إحالة إليه في الكود)؛ تحليلات الأسعار للمستخدم لا موضع لها.
- الحكم: جزئي
- المرحلة: P-DEC

### REQ-1137: المرحلة الثالثة: لوحة بيانات للموردين، وواجهة برمجية للشركاء
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:339-345 (القسم 16)
- التاريخ: 2026-10-22
- المتطلب: إحصاءات للمورد، وواجهة للشركاء.
- التصنيف: مستقبلي
- حالة المتطلب: غير واضح
- الملفات: `backend/prisma/schema/marketplace.prisma` (`ProviderProfileViewDay`، عدّ زيارات الملف)
- الاختبار: لا اختبار شُغّل
- الدليل: عدّ الزيارات موجود في المخطط؛ لا واجهة للشركاء ولا قرار فيها.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC

### REQ-1138: مؤشرات النجاح
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:399-414 (القسم 19)
- التاريخ: 2026-10-22
- المتطلب: قياس من يحدد التاريخ والميزانية، والمصاريف لكل مستخدم، والعودة الأسبوعية، وطلبات العروض وتحويلها.
- التصنيف: مستقبلي
- حالة المتطلب: غير واضح
- الملفات: `backend/src/admin/admin-success-report.ts` (تقرير نجاح في الإدارة)
- الاختبار: `backend/test/admin-success-report.test.ts`
- الدليل: نجح في 2026-11-30. لا أداة تحليلات في `mobile/pubspec.yaml` ولا `backend/package.json`؛ أي المؤشرات العشرة يغطيها التقرير لم يُقرأ مؤشرًا مؤشرًا. ولا قرار فيها.
- الحكم: جزئي
- المرحلة: P-OPS

### REQ-1139: شرائح الموردين: قاعات ومصورون وكوافيرات وفساتين وذهب وأثاث وضيافة وزفات
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:62، :273-278 (القسمان 6 و13)
- التاريخ: 2026-10-22
- المتطلب: فئات المزودين تغطي هذه الأنواع، وتبدأ بالقاعات والتصوير والفساتين.
- التصنيف: معتمد
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D57 (مصدر واحد للفئات)، وD73 (ربط البنود بالفئات)
- الملفات: `backend/prisma/schema/catalog.prisma` (`ProviderCategory`)، `backend/src/catalogs/reference-catalog.defaults.ts`
- الاختبار: `backend/test/budget-item-search-categories.test.ts`
- الدليل: نجح في 2026-11-30. قائمة الفئات المزروعة لم تُطابق اسمًا اسمًا.
- الحكم: جزئي
- المرحلة: P-UX

<!-- spec-section -->

## المواصفة المعمارية: الثوابت والقوانين والأنماط (المهمة 12أ، الجزء الثاني)

الأوامر ونتائجها لهذه البنود في `docs/closure/evidence/spec-fate-maps/command.txt`، والحالة الأساس `05b3ca83c`. اختصارات الأوامر في خانة «الدليل»: **A** هو `cd backend && npm run architecture` (خرج 0 في 2026-11-30)، و**S** هو `node scripts/docs-sync.mjs --check` (يعيد `OK — drift=0 errors=0`)، و**P** هو ستة ملفات اختبار في `backend/test` (`prisma-dmmf-fingerprint` و`prisma-schema-files` و`prisma-r2-manifest` و`architecture-r2-schema-layout` و`architecture-ownership` و`architecture-ports`) ← tests 117، pass 117، fail 0. ربط البنود بمعرفات السجل (`ARCH-` و`NEW-`) يعني أن حكمها هناك لم يُعَد فحصه.

### REQ-1140: ثابت: مسارات HTTP وطرقها وأعلام التوثيق لا تتغير
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:92 (Binding External Invariants)
- التاريخ: 2026-08-04
- المتطلب: لا فرق في مسارات الخادم وطرقها وأعلام التوثيق، ويثبته أن `docs-sync --check` لا يعيد فرقًا وأن جرد المتحكمات في `docs/backend/API_CONTRACT.md` لا يتغير.
- حالة المتطلب: قائم
- الملفات: `scripts/docs-sync.mjs`، `docs/backend/API_CONTRACT.md`
- الاختبار: `node scripts/docs-sync.mjs --check`
- الدليل: S ← `OK — drift=0 errors=0 (check mode)`. هذا يثبت أن الوثيقة المولدة تطابق الكود الحالي، لا أن المسارات لم تتغير منذ 2026-08-04؛ فقرارات لاحقة أضافت مسارات وولّدت الوثيقة من جديد. لم أُعد تشغيل ما يقارن مسارات 2026-08-04 بمسارات اليوم، فالشطر الثاني من المتطلب («جرد المتحكمات لا يتغير») غير مثبت. خُفض الحكم من «يعمل ومثبت» إلى «جزئي» (جولة التصحيح 1).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-02

### REQ-1141: ثابت: المخطط كما هو بلا ترحيل جديد
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:93 (Binding External Invariants)
- التاريخ: 2026-08-04
- المتطلب: فرق `prisma migrate diff` بين المخطط الأحادي القديم والمجلد الجديد فارغ، وتبقى `prisma/migrations/` (75 مجلدًا) بلا مساس، وبلا ترحيل جديد في مهمة التقسيم.
- حالة المتطلب: غير واضح
- الملفات: `backend/prisma/schema/` (14 ملفًا)، `backend/prisma.config.ts:9`، `backend/architecture/published-migrations.json`
- الاختبار: `backend/test/prisma-dmmf-fingerprint.test.ts`، `backend/test/prisma-schema-files.test.ts`، `backend/test/architecture-published-migrations.test.ts`
- الدليل: P ← 117 ناجحًا، وA يعيد `published migrations: pinned=156, modified=0, missing=0, unpinned=0`. النص الحرفي (75 مجلدًا، وصفر جديد) لم يعد صحيحًا: 156 ترحيلًا مثبتًا، أُضيفت 81 بعد المواصفة بقرارات المنتج، لكن لم يُعدَّل أي منها. ولم يُشغَّل `migrate diff` نفسه لأن المخطط الأحادي القديم غير موجود في الشجرة.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-08

### REQ-1142: ثابت: أشكال الردود ورموز الأخطاء ورسائل العربية لا تتغير
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:94 (Binding External Invariants)
- التاريخ: 2026-08-04
- المتطلب: تنجح اختبارات الخادم الموجودة (90 ملفًا) و70 سكربت دخان بلا تعديل في منطقها.
- حالة المتطلب: غير واضح
- الملفات: `backend/test/` (278 ملف اختبار اليوم)، `backend/scripts/smoke/` (87 ملفًا)
- الاختبار: `cd backend && npm test`
- الدليل: لم يُشغَّل الاختبار الكامل ولا الدخان (يحتاجان قاعدة بيانات وساعات). والعددان صارا 278 و87. وما شُغّل اليوم: P ← 117 ناجحًا. وسياسة «لا يتغير المنطق» نقضها ARCH-03 (REQ-1147).
- الحكم: لم يُتحقق منه
- المرحلة: P-TEST
- مرتبط بالسجل: ARCH-03

### REQ-1143: ثابت: مسارات الجوال لا تتغير
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:95 (Binding External Invariants)
- التاريخ: 2026-08-04
- المتطلب: يتجدد `docs/frontend/MOBILE_ROUTES.md` مطابقًا، وتنجح كل اختبارات الجوال (200 ملف).
- حالة المتطلب: قائم
- الملفات: `docs/frontend/MOBILE_ROUTES.md`، `mobile/lib/core/routing/app_router.dart`
- الاختبار: `node scripts/docs-sync.mjs --check`، واختبارات الجوال (493 ملفًا اليوم)
- الدليل: S ← drift=0 (تطابق الوثيقة المولدة). اختبارات الجوال لم تُشغَّل بحكم قيد هذه المهمة (لا `flutter`).
- الحكم: جزئي
- المرحلة: P-MOB

### REQ-1144: ثابت: مسارات لوحة الإدارة لا تتغير
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:96 (Binding External Invariants)
- التاريخ: 2026-08-04
- المتطلب: يتجدد `docs/frontend/ADMIN_ROUTES.md` مطابقًا، وتنجح كل اختبارات اللوحة.
- حالة المتطلب: قائم
- الملفات: `docs/frontend/ADMIN_ROUTES.md`، `admin-web/src/App.tsx`، `admin-web/scripts/admin-boundaries.mjs:11`
- الاختبار: `node scripts/docs-sync.mjs --check`، و`cd admin-web && npm test`
- الدليل: S ← drift=0. و`cd admin-web && npm test` ← Test Files 38 passed (38)، Tests 304 passed (304)، exit 0. و`node scripts/admin-boundaries.mjs --strict` ← `passed (strict: api=0, auth=0, components=0, pages=0)`. لكن ARCH-08: السكربت يثبت `ADMIN_ROUTES.md` بتجزئة ثابتة ولا يقرؤه، فلا يثبت التطابق بنفسه؛ والتطابق مصدره `docs-sync` وحده.
- الحكم: يعمل ومثبت
- المرحلة: P-ADMIN
- مرتبط بالسجل: ARCH-08

### REQ-1145: ثابت: حدود المعاملات ومستويات العزل وترتيب الأقفال كما هي
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:97 (Binding External Invariants)
- التاريخ: 2026-08-04
- المتطلب: مواضع القفل والعزل التسلسلي تُنقل ولا تُعاد كتابتها، وتنجح اختبارات الدخان المتزامنة.
- حالة المتطلب: قائم
- الملفات: `backend/src/platform/database/serializable-transaction.ts:19` (`runRetryableTransaction`)
- الاختبار: سكربتات `backend/scripts/smoke/phase2-*` (تحتاج قاعدة بيانات)
- الدليل: الدالة موجودة في المكان المذكور. لم تُشغَّل سكربتات الدخان (قاعدة بيانات). ولا فحص يقارن ترتيب الأقفال بين حفظ وآخر.
- الحكم: لم يُتحقق منه
- المرحلة: P-TEST

### REQ-1146: ثابت: ملفات النشر كما هي
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:98 (Binding External Invariants)
- التاريخ: 2026-08-04
- المتطلب: `deploy/` وdocker-compose وملفات Docker والمنافذ والنطاقات لا تُمس في مهمة التقسيم.
- حالة المتطلب: غير واضح
- الملفات: `deploy/`، `docker-compose.yml`، `backend/Dockerfile`
- الاختبار: لا فحص
- الدليل: `git log --oneline --since=2026-08-04 -- deploy docker-compose.yml backend/Dockerfile admin-web/Dockerfile` يعيد 88 حفظًا (85 منها في `deploy/`). الثابت كان لمهمة التقسيم، ولا شيء يفرضه اليوم، والتغييرات اللاحقة من قرارات التشغيل.
- الحكم: لم يُتحقق منه
- المرحلة: P-OPS

### REQ-1147: سياسة تعديل الاختبارات: تعديل أسطر الاستيراد وحدها
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:100-104 (Test-change policy)
- التاريخ: 2026-08-04
- المتطلب: الاختبار الموجود لا يُعدَّل إلا سطر استيراد؛ وتعديل توكيد أو إعداد أو قيمة متوقعة علامة توقف، والاختبارات الجديدة ملفات مضافة.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم. وثيقة المواصفة اللاحقة sources/2026-09-01-remaining-target-design.txt:48-49 (البند 9 من «Binding Final Target»: «الاختبارات الموجودة تبقى مرجع سلوك ولا تُضعَف») خففت القاعدة من «لا تُعدَّل إلا الاستيراد» إلى «لا تُضعَف»، لكنها وثيقة لا قرار، ولم يعتمدها رشاد (ARCH-02). ولا يُعرف أي القاعدتين السارية، ولا حارس يفرض أيًّا منهما
- الملفات: `docs/closure/evidence/ARCH-03/testchanges.mjs` (يعدّ أزواج الحفظ والملف المعدَّلة في الاختبارات)، `docs/closure/evidence/ARCH-03/rederived-behavior.txt`. (صُحح الإسناد: الملف السابق `backend/test/architecture-governance-portability.test.ts` لا يمس سياسة الاختبارات)
- الاختبار: لا حارس يفشل على تعديل توكيد: `git grep -il 'test-change\|testchange' -- scripts backend/scripts backend/test .github` لا يعيد ملفًا (2026-11-30)
- الدليل: ARCH-03 (مفتوحة ومؤكدة): 293 زوجًا (حفظ × ملف)، ومئة منها تعديل توقعات مع الكود نفسه. أعدت تشغيل `node docs/closure/evidence/ARCH-03/testchanges.mjs D:/projects/aarast 05b3ca83c 2026-08-11 2026-09-24 | wc -l` في 2026-11-30 فأعاد 293، وهو رقم ARCH-03.
- الحكم: لا يعمل
- المرحلة: P-TEST
- مرتبط بالسجل: ARCH-03

### REQ-1148: القانون الأول: الاستيراد عبر `public/` وحدها
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:150-152 (Import law)
- التاريخ: 2026-08-04
- المتطلب: كود `modules/A/` يستورد من نفسه ومن `modules/B/public/` ومن `shared-kernel/` و`platform/` فقط، واستيراد أي مسار غير `public` لوحدة أخرى مخالفة.
- حالة المتطلب: قائم
- الملفات: `backend/.dependency-cruiser.cjs:37` (قاعدة `context-<name>-cross-context`)، `:84` (`public-cross-owner-type-only`)، `:138` (`platform-no-business-contexts`)، `:144` (`shared-kernel-is-foundational`)
- الاختبار: `backend/test/architecture-dependencies.test.ts`، `backend/test/architecture-r3-contexts.test.ts`
- الدليل: A ← `no dependency violations found (714 modules, 3229 dependencies cruised)` وR3 `illegal=0`. لكن ARCH-05: `public/` فيه 119 ملفًا و8,112 سطرًا من منطق نُقل إليه كما هو (مثل `wedding-location.ts`)، فالقانون يتحقق في الشكل. وNEW-07: مجلد علوي جديد في `src` لا يصنفه أي فحص.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05، NEW-07

### REQ-1149: القانون الثاني: مالك واحد لكل نموذج، والكتابة والقراءة من `infrastructure/` المالك
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:153-156 (Ownership law)
- التاريخ: 2026-08-04
- المتطلب: لكل نموذج Prisma مالك واحد، ولا يقرأ منه ولا يكتب إلا `infrastructure/` المالك، مع استثناء E1 وحده.
- حالة المتطلب: قائم
- الملفات: `backend/scripts/architecture/ownership-scan.cjs`، `backend/architecture/ownership-registry.json`، `backend/test/architecture-ownership.test.ts`
- الاختبار: `architecture-ownership.test.ts` (ضمن P)
- الدليل: A ← `ownership check passed (0 records)`. وفحص مستقل قرأته اليوم (`evidence/spec-fate-maps/own-scan.cjs`، تقريبي) عدّ وصول مفوّضات Prisma المباشر: كله داخل `infrastructure/` المالك في الوحدات، وصفر وصول أجنبي. لكن ARCH-04: الماسح لا يرى عميلًا من نوع `any`، وARCH-06: 58 ملفًا خارج `infrastructure/` تحقن `PrismaService`.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-04، ARCH-06

### REQ-1150: القانون الثالث: نقاء `domain/`
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:157-159 (Purity law)
- التاريخ: 2026-08-04
- المتطلب: لا يستورد `domain/` أي `@nestjs/*` ولا خدمة Prisma وقت التشغيل، ويُسمح بأنواع Prisma المولدة و`Prisma.Decimal`.
- حالة المتطلب: قائم
- الملفات: `backend/.dependency-cruiser.cjs:120` (`domain-no-nest-runtime`)، `:129` (`domain-no-runtime-prisma`)، `backend/src/modules/{backoffice,finance,guests,planning}/domain/`
- الاختبار: `backend/test/architecture-dependencies.test.ts`
- الدليل: A ← صفر مخالفة. و`git grep -ln "@nestjs\|PrismaService" -- src/modules/*/domain` فارغ. ملاحظة: المجلد غير موجود في 9 وحدات من 13 (`identity` و`collaboration` و`marketplace` و`messaging` و`notifications` و`tasks` و`catalog` و`media` و`insights`)، فالقاعدة تحكم على ما هو موجود فقط.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1151: القانون الرابع: لا دورات، و`forwardRef` صفر
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:160-161 (Acyclicity law)
- التاريخ: 2026-08-04
- المتطلب: رسم اعتماديات الوحدات بلا دورة، وعدد `forwardRef` صفر.
- حالة المتطلب: قائم
- الملفات: `backend/.dependency-cruiser.cjs:97` (`no-circular`)، `backend/scripts/architecture/ports-scan.cjs:32-39`
- الاختبار: `backend/test/architecture-ports.test.ts`
- الدليل: A ← `forwardRef=0, globals=0, illegal future imports=0, Nest module cycles=0` وR3 `cycles=0`. و`git grep -c "forwardRef(" -- src` فارغ، و`git grep -n "@Global()" -- src` فارغ.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1152: نمط Public/Full لمنع الدورات
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:163-179 (The Public/Full module pattern)
- التاريخ: 2026-08-04
- المتطلب: لكل وحدة `<Name>PublicModule` يصدّر منافذه فقط، و`<Name>Module` الكاملة تستورد الوحدات العامة وحدها، فتصح علاقة الاتجاهين بلا دورة.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/*/public/*-public.module.ts`، `backend/src/modules/*/*.module.ts`، `ARCHITECTURE.md:37` (Nest Module Binding Pattern)
- الاختبار: `backend/test/architecture-r3-context-modules-a.test.ts`، `architecture-r3-context-modules-b.test.ts`، `architecture-r3-composition.test.ts`
- الدليل: A ← R3 `contexts=13, duplicates=0/3, cycles=0, illegal=0`. `git ls-files 'src/modules/*/public' \| grep public.module` تعيد الوحدات العامة، لكن `insights` ليس له `public/` (بالتصميم) وصيغ الوحدة العامة مجزأة إلى وحدة لكل منفذ (مثل `active-plan-public.module.ts`) لا وحدة عامة واحدة لكل سياق.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-09

### REQ-1153: قرار نقل المعاملة: `Tx` ومعامل `tx` صريح أخير
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:181-193 (Transaction propagation)
- التاريخ: 2026-08-04
- المتطلب: `platform/database/` يصدّر `type Tx = Prisma.TransactionClient` و`runRetryableTransaction`، وكل منفذ يشارك في معاملة المستدعي يأخذ `tx` أخيرًا، والبقية تفتح معاملتها.
- حالة المتطلب: قائم
- الملفات: `backend/src/platform/database/serializable-transaction.ts:19`، `backend/src/modules/guests/infrastructure/guest-rsvp.repository.ts:14` (تعريف محلي لـ`Tx`)
- الاختبار: `backend/test/architecture-ports.test.ts`
- الدليل: `runRetryableTransaction` مصدّرة من المكان المذكور. لكن `Tx` غير مصدّر من `platform/database`: `git grep -n "type Tx " -- src` يعيد خمسة تعريفات محلية (`marketplace/bookings.service.ts:106` و`marketplace/provider-day-availability.ts:6` و`modules/guests/infrastructure/guest-rsvp.repository.ts:14` و`modules/marketplace/infrastructure/marketplace-booking.repository.ts:8` و`wedding-costs/wedding-costs.service.ts:198`). ومكان معامل المعاملة نفسه (أولًا أو أخيرًا) هو التعديل A3 في ق-2 (ARCH-06).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1154: التخطيط الموحد للوحدة
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:132-146 (Module anatomy)
- التاريخ: 2026-08-04
- المتطلب: كل وحدة: `<name>.module.ts` و`public/` (وحدة عامة ومنافذ وقراءة وأحداث) و`api/` و`application/` و`domain/` و`infrastructure/`.
- حالة المتطلب: غير واضح
- الملفات: `backend/src/modules/*` (13 وحدة)
- الاختبار: لا فحص يفرض التخطيط
- الدليل: `git ls-files src/modules/<م>/<طبقة> \| wc -l` للوحدات الثلاث عشرة: `application/` صفر في كل الوحدات، و`api/` موجود في `identity` (31) و`collaboration` فقط، و`domain/` في `backoffice` (1) و`finance` (13) و`guests` و`planning`، و`infrastructure/` في 12 وحدة (88 ملفًا)، و`internal/` في كل وحدة (84 ملفًا) وهي طبقة لا ذكر لها في المواصفة. والتسمية والمجلد `internal` أقرّهما R3 (ARCHITECTURE.md:37).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-01

## المواصفة: سجل ملكية البيانات (صف لكل مالك)

الفحص المشترك: قرأت `backend/architecture/ownership-registry.json` بسكربت `node -e` (قراءة فقط، في `command.txt`) وقارنته بجدول المواصفة (السطور 195-215): كل نموذج ذكرته المواصفة موجود عند المالك نفسه، ولا نموذج منها عند مالك آخر. والمواصفة تعد 48 نموذجًا، والسجل والمخطط اليوم 78 (`grep -h "^model " backend/prisma/schema/*.prisma \| wc -l`)، والزائد من قرارات المنتج.

### REQ-1155: ملكية identity: 8 نماذج
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:202 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: identity يملك `User` و`RefreshToken` و`OtpCode` و`LoginThrottle` و`OtpDispatchQuota` و`AdminLoginChallenge` و`AdminPasswordResetChallenge` و`AccountDeletionReceipt`، ولا يصل إليها غير `infrastructure/` الخاصة به.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: أضيفت ستة نماذج (`EmailAuthChallenge` و`AdminTrustedDevice` و`ErasedAccount` و`DataExport` و`AssistantUsageDay` و`AssistantAnswerReport`). القرارات التي تسندها بمعناها: D139 (دخول البريد: `EmailAuthChallenge`)، وD97 (تذكّر جهاز المدير: `AdminTrustedDevice`)، وD63 (حذف الحساب وتنزيل البيانات: `DataExport`، و`ErasedAccount` منه ولا يسميه)، وD95 (الإبلاغ عن إجابة المساعد: `AssistantAnswerReport`)، وD124 (Q-41: سقف شهري لكل مستخدم للمساعد: `AssistantUsageDay`). ولا يسمّي أيٌّ منها النماذج بأسمائها
- الملفات: `backend/architecture/ownership-registry.json` (المالك identity: 14)، `backend/prisma/schema/identity.prisma` (14 نموذجًا)، `backend/src/modules/identity/infrastructure/` (20 ملفًا)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: الثمانية كلها عند identity في السجل، وعدد نماذج `identity.prisma` يساوي عدد السجل (14). الفحص التقريبي: 172 وصول مباشر لمفوّضات Prisma كلها داخل `identity/infrastructure/`. A ← `ownership check passed (0 records)`. جدولان من الستة (`AssistantUsageDay` و`AssistantAnswerReport`) محل نزاع: ARCH-12.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-12

### REQ-1156: ملكية planning: `WeddingPlan`
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:203 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: planning يملك `WeddingPlan`.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D65 (`PlanEvent`: المناسبات يملكها التخطيط). أما `ErasedPlan` فمن RA-OP-32 (`backend/prisma/schema/planning.prisma:126-130`) ولا قرار برقم له
- الملفات: `backend/prisma/schema/planning.prisma` (3 نماذج)، `backend/src/modules/planning/infrastructure/` (4 ملفات)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: `WeddingPlan` عند planning في السجل. الفحص التقريبي: 34 وصولًا كلها في `planning/infrastructure/`. A ← صفر سجل. الجذور القديمة `wedding-plans` و`onboarding` ما زالت موجودة (REQ-1198) لكنها لا تلمس Prisma مباشرة.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1157: ملكية finance: 4 نماذج
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:204 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: finance يملك `BudgetCategory` و`WeddingCost` و`CostPayment` و`PaymentSchedule`.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D108 (مصدر الفلوس يحمل اسم من عطاه: `FundingSource`)، وD103 وD104 (السلفة في حساب «فلوسك تكفي»: `FundingSource` من نوع سلفة و`LoanRepayment`). أما `CostReceipt` فمن قائمة V1 البند 4.4 (`backend/prisma/schema/finance.prisma:183-185`) ولا قرار برقم له
- الملفات: `backend/prisma/schema/finance.prisma` (7)، `backend/src/modules/finance/infrastructure/` (11 ملفًا)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: الأربعة عند finance. الفحص التقريبي: 121 وصولًا كلها في `finance/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1158: ملكية collaboration: 5 نماذج
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:205 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: collaboration يملك `SharedMember` و`PlanInvite` و`ContributorHistoryScope` و`ContributorTenure` و`ContributionEvent`.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/collaboration.prisma` (5)، `backend/src/modules/collaboration/infrastructure/` (7)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: الخمسة عند collaboration، والسجل والمخطط 5 و5. الفحص التقريبي: 71 وصولًا كلها داخل `collaboration/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1159: ملكية tasks: نموذجان
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:206 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: tasks يملك `WeddingTask` و`WeddingTaskChecklistItem`.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/tasks.prisma` (2)، `backend/src/modules/tasks/infrastructure/` (2)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: النموذجان عند tasks. الفحص التقريبي: 39 وصولًا كلها في `tasks/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1160: ملكية guests: نموذجان
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:207 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: guests يملك `Guest` و`GuestGroup`.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D82 وD83 (بطاقة الدعوة والمناسبات: `GuestInvitationCard` و`GuestEventInvite`)، وD116 وD115 (الإرسال من واتساب صاحب الخطة: `GuestInvitationSend`)
- الملفات: `backend/prisma/schema/guests.prisma` (5)، `backend/src/modules/guests/infrastructure/` (3)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: النموذجان عند guests. الفحص التقريبي: 46 وصولًا كلها في `guests/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1161: ملكية marketplace: 9 نماذج
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:208 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: marketplace يملك `Provider` و`ProviderService` و`ProviderServiceImage` و`ProviderPackage` و`FavoriteProvider` و`ProviderReview` و`QuoteRequest` و`QuoteOffer` و`PlanProviderLink`.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: أُضيف اثنا عشر نموذجًا (منها `Booking` و`BookingChange` و`ProviderBlockedDate` و`ProviderFeaturedPeriod` و`PortfolioItem` و`QuoteOfferVersion`). القرارات التي تسند بعضها: D60 (الحجز وطاقة المزود اليومية: `Booking`)، وD90 (طلب الحجز وطلب تغييره وقبول العرض: `BookingChange` و`QuoteOfferVersion`)، وD51 (`ProviderFeaturedPeriod`)، وD62 (`PortfolioItem`: مراجعة صور المعرض). و`ProviderBlockedDate` وبقية الاثني عشر من بنود B/RA ولا قرار برقم لها
- الملفات: `backend/prisma/schema/marketplace.prisma` (21)، `backend/src/modules/marketplace/infrastructure/` (20)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: التسعة عند marketplace. الفحص التقريبي: 331 وصولًا كلها في `marketplace/infrastructure/`. A ← صفر سجل. والجذور القديمة `marketplace` (48 ملفًا) و`provider-dashboard` (20) ما زالت موجودة (REQ-1198).
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1162: ملكية messaging: 6 نماذج
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:209 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: messaging يملك `Conversation` و`ConversationParticipant` و`ConversationEvent` و`ChatMessage` و`ChatAttachment` و`ConversationReport`.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/messaging.prisma` (6)، `backend/src/modules/messaging/infrastructure/` (7)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: الستة عند messaging. الفحص التقريبي: 48 وصولًا كلها في `messaging/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1163: ملكية notifications: 3 نماذج
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:210 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: notifications يملك `Notification` و`NotificationPreference` و`PushInstallation`.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/notifications.prisma` (3)، `backend/src/modules/notifications/infrastructure/` (6)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: الثلاثة عند notifications. الفحص التقريبي: 60 وصولًا كلها في `notifications/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1164: ملكية catalog: 4 نماذج
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:211 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: catalog يملك `Governorate` و`District` و`City` و`ProviderCategory`.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: أُضيف `AdministrativeLocality` و`ReferenceCatalog` و`ReferenceCatalogItem` و`ReferenceCatalogItemRevision` (D57)
- الملفات: `backend/prisma/schema/catalog.prisma` (8)، `backend/src/modules/catalog/infrastructure/` (5)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: الأربعة عند catalog. الفحص التقريبي: 62 وصولًا كلها في `catalog/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1165: ملكية media: `MediaUploadTicket`
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:212 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: media يملك `MediaUploadTicket`.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/media.prisma` (1)، `backend/src/modules/media/infrastructure/` (1)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: النموذج عند media. الفحص التقريبي: 20 وصولًا كلها في `media/infrastructure/`. A ← صفر سجل.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1166: ملكية backoffice: `AdminAuditLog`
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:213 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: backoffice يملك `AdminAuditLog`.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/backoffice.prisma` (1)، `backend/src/modules/backoffice/infrastructure/` (2)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: النموذج عند backoffice. الفحص التقريبي: وصولان مباشران داخل `backoffice/infrastructure/`. A ← صفر سجل. لكن الجذر القديم `admin` (38 ملفًا) ما زال موجودًا.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1167: ملكية platform: `OutboxEvent` و`IdempotencyKey`
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:214 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: platform يملك `OutboxEvent` و`IdempotencyKey`.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/platform.prisma` (2)، `backend/src/platform/outbox/` (10)، `backend/src/platform/idempotency/` (6)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: النموذجان عند platform في السجل والمخطط. الفحص التقريبي: 28 وصولًا مباشرًا داخل `platform/` (ليس فيها `infrastructure/`؛ المواصفة لا تلزم platform بها).
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1168: ملكية insights: لا جداول، قراءة بالتركيب فقط
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:215 (Data Ownership Registry)
- التاريخ: 2026-08-04
- المتطلب: insights لا يملك جدولًا، ويقرأ من المنافذ فقط.
- حالة المتطلب: غير واضح
- الملفات: `backend/architecture/ownership-registry.json` (insights: [])، `backend/src/dashboard/assistant/assistant.service.ts:442`
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: السجل يضع insights بلا نماذج، والفحص التقريبي لا يجد وصولًا مباشرًا لـPrisma في جذر `dashboard`. لكن جدولي المساعد (`AssistantUsageDay` و`AssistantAnswerReport`) عند identity والكود في `src/dashboard/assistant/` (جذر insights)، ولا سطر قرار يشرح (ARCH-12). والاستثناء الصامت: `insights` ليس له `public/` ولا `application/`.
- الحكم: جزئي
- المرحلة: P-DEC
- مرتبط بالسجل: ARCH-12

### REQ-1169: قواعد السجل: E1 والمفاتيح الأجنبية والقراءة بين الوحدات ومؤشر الخطة النشطة
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:217-233 (Registry rules)
- التاريخ: 2026-08-04
- المتطلب: (2) المفاتيح الأجنبية بين السياقات مسموحة. (3) القراءة بين الوحدات عبر منفذ المالك، ولا `include` لعلاقة وحدة أخرى. (4) `User.activeWeddingPlanId` ملك identity ويكشف `setActivePlanPointer(userId, planId \| null, tx)`. (المتطلب الفرعي (1) عن E1 فُصل في REQ-1262.)
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/public/active-plan.port.ts`، `backend/test/architecture-ownership.test.ts`
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: (2) لا فحص. (3) A صفر سجل ولا `include` أجنبي بالفحص التقريبي. (4) `git grep -l setActivePlanPointer -- src` يعيد 3 ملفات، والمنفذ بصيغة `ActivePlanPort` (4 ملفات). الحكم «جزئي» لأن (2) لا فحص له و(4) باسم منفذ غير المسمى في المواصفة.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-09

### REQ-1262: قاعدة E1: عمود `WeddingPlan.estimatedBudget` يكتبه finance وحده
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:219 (E1، الاستثناء الوحيد المعلن)، وانظر `:308` و`:621` (R4)
- التاريخ: 2026-08-04
- المتطلب: عمود `WeddingPlan.estimatedBudget` يكتبه `finance/infrastructure/` وحده، ولا يكتبه planning (استثناء E1 هو الاستثناء الوحيد من «كل جدول له مالك واحد»). فُصل من REQ-1169 في جولة التصحيح 1.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم ولا اعتماد من رشاد (ARCH-02). وثيقة المواصفة اللاحقة sources/2026-09-01-remaining-target-design.txt:63 («دين كتابة الميزانية من Finance إلى Planning» سُدّ)، وsources/2026-09-13-requirement-traceability-matrix.txt (R4: `PLANNING_BUDGET_WRITE_PORT`) جعلت الكتابة عند planning؛ فالكود مطابق للنص اللاحق ومعكوس للنص الأصلي، ولا يُعرف أيهما السارية بقرار
- الملفات: `backend/src/modules/planning/infrastructure/wedding-plan.repository.ts:13-16` (`tx.weddingPlan.update` يكتب `estimatedBudget`)، `backend/src/modules/planning/public/planning-budget-write.port.ts:3` (`PLANNING_BUDGET_WRITE_PORT`)، `backend/src/money/money-budget.service.ts:94` و`:244` (خدمة المال تنادي الكاتب)
- الاختبار: `backend/test/architecture-r4-planning-finance-boundary.test.ts`
- الدليل: نص E1 الأصلي معكوس حرفيًا: الكاتب `planning/infrastructure/` لا `finance/infrastructure/`. لا استثناء E1 في الماسح (`grep -nw "E1" scripts/architecture/*.cjs test/architecture-ownership.test.ts architecture/*.json` فارغ). القانون الأصلي (مالك واحد للكتابة) محقق بوسيلة أخرى، لكن هذا لا يحل ما حكم عليه البند وهو نص E1، فالتبرير معيب لا التسمية الحالية. حكم «بمنطق خاطئ» بنص المواصفة الأصلي، بتعريف هذا الملف («يفعل عكسها أو غيرها»)، وهو ما رآه المراجع المستقل.
- الحكم: بمنطق خاطئ
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-02، ARCH-09

## المواصفة: عقود الوحدات (وحدة لكل بند)

أسماء المنافذ في المواصفة «ملزمة» (السطر 237). اليوم أسماء الأصناف ثلاثة أنواع: موجودة بنصها، وموجودة باسم آخر، وغائبة. بحث الأسماء من `git grep -l <الاسم> -- src` (في `command.txt`). الموجودة بنصها: `UserReadPort` و`ActivePlanPort` و`PlanReadPort` و`FinancePort` و`ProviderReadPort` و`QuoteReadPort` و`ConversationLifecyclePort` و`CatalogReadPort` و`CatalogAdminPort`. الغائبة بنصها (صفر ملف): `SessionAssertPort` و`InviteOtpPort` و`SessionRevocationPort` و`AccountErasurePort` و`PlanAccessPort` و`PermissionReadPort` و`PermissionLockPort` و`ContributionRecorderPort` و`ContributorScopePort` و`TaskReadPort` و`GuestReadPort` و`ModerationPort` و`NotificationWriterPort` و`MediaVerifyPort`. وهذا أصل ARCH-09. الحكم هنا على الوظيفة لا على الاسم.

### REQ-1170: عقد platform
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:242-252 (platform)
- التاريخ: 2026-08-04
- المتطلب: `platform/` بلا قواعد عمل: `database/` (`PrismaService` و`PrismaModule` و`Tx` و`runRetryableTransaction`) و`outbox/` و`otp-transport/` و`idempotency/` و`observability/` و`redis/` و`http/` و`config/` و`health/` يدمج `/health` و`/live` و`/ready`.
- حالة المتطلب: قائم
- الملفات: `backend/src/platform/` (53 ملفًا في 10 مجلدات)، `backend/src/platform/health/health.controller.ts`
- الاختبار: `backend/test/architecture-r1-layout.test.ts`، `backend/test/architecture-dependencies.test.ts`
- الدليل: A ← صفر مخالفة، والمجلدات التسعة موجودة (و`account-credentials` عاشرها وغير مذكور). لكن `Tx` غير مصدّر من `database/` (REQ-1153).
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1171: عقد shared-kernel
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:254-264 (shared-kernel)
- التاريخ: 2026-08-04
- المتطلب: `money/` و`phone/` و`privacy/` و`time/`، وبلا اعتماد على شيء خارجه ولا لمس قاعدة البيانات.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: أُضيفت مجلدات `copy` و`routes` و`text` و`versioning` و`voice`. القرارات التي تسند ثلاثة منها: D129 (`copy`: فهارس `shared-kernel/copy/`)، وD93 (`versioning`: رقم العقد)، وD70 (`voice`: الصيغة المحايدة للمزود). و`routes` و`text` لم أجد لهما قرارًا برقم
- الملفات: `backend/src/shared-kernel/` (27 ملفًا في 9 مجلدات)، `backend/.dependency-cruiser.cjs:144`
- الاختبار: `backend/test/architecture-dependencies.test.ts`
- الدليل: A ← صفر مخالفة (القاعدة `shared-kernel-is-foundational`). والمجلدات الأربعة المسماة موجودة (2 و2 و3 و3 ملفات).
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1172: عقد identity
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:266-290 (identity)
- التاريخ: 2026-08-04
- المتطلب: المصادقة والجلسات والاختناق ودورة OTP والملف الشخصي والسياقات وحذف الحساب؛ منافذ `SessionAssertPort` و`UserReadPort` و`InviteOtpPort` و`ActivePlanPort` و`SessionRevocationPort`؛ وتصدير الحراس من `public/`؛ وحذف الحساب بمعاملة واحدة تنادي `AccountErasurePort` عند كل مالك بالترتيب القديم.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/public/identity-auth.port.ts`، `identity-realtime-session.port.ts`، `user-read.port.ts`، `active-plan.port.ts`، `jwt-auth.guard.ts`؛ `backend/src/modules/identity/infrastructure/account-erasure.repository.ts`؛ `backend/src/modules/identity/internal/profile/users.service.ts` (833 سطرًا)
- الاختبار: `backend/test/account-deletion.test.ts`، `backend/test/architecture-r3-identity-port.test.ts`
- الدليل: الوظائف موجودة بأسماء أخرى: دخول الدعوة بـ`identity-auth.port.ts` وجلسة المقبس بـ`identity-realtime-session.port.ts` والحراس في `public/`. لا يوجد `SessionRevocationPort` ولا `AccountErasurePort` بالاسم، لكن منافذ المحو عند المالكين موجودة (`plan-erasure` و`collaboration-erasure` و`marketplace-erasure` و`messaging-erasure` و`notifications-erasure`). وخدمة المستخدم ما زالت 833 سطرًا ولا `application/` (REQ-1198). نجح `account-deletion.test.ts` في تشغيل 2026-11-30 (من تحقق ARCH).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-09

### REQ-1173: عقد planning
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:292-304 (planning)
- التاريخ: 2026-08-04
- المتطلب: دورة حياة الخطة وإنهاء الإعداد واستيراد الخطة المحلية وقواعد الموقع؛ منفذا `PlanAccessPort` و`PlanReadPort`؛ حذف الخطة حالة استخدام تنادي منافذ التنظيف؛ وأرشفة الخطة تلغي الدعوات الحية عبر `revokeLivePlanInvites(planId, tx)`.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/planning/public/plan-read.port.ts`، `plan-erasure.port.ts`، `planning-budget-write.port.ts`؛ `backend/src/wedding-plans/wedding-plans.service.ts`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: `PlanReadPort` موجود (`git grep -l PlanReadPort -- src` = 22 ملفًا)، و`revokeLivePlanInvites` موجود في 5 ملفات، ومنفذ محو الخطة موجود. و`PlanAccessPort` غائب. والخدمة ما زالت في الجذر القديم `src/wedding-plans` (8 ملفات) ولا `planning/application/` (REQ-1198).
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1174: عقد finance
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:306-328 (finance)
- التاريخ: 2026-08-04
- المتطلب: المال كله في `modules/finance/` (يمتص `money` و`budget-categories` و`wedding-costs` و`quote-cost-category`)؛ `domain/` نقي (`WeddingCostAggregate` و`PaymentSchedulePolicy` و`BudgetAllocationPolicy` و`CostCategoryMatching`)؛ ومنفذ `FinancePort` بثلاث دوال: `createCostFromAcceptedOffer(input, tx)` و`getPlanMoneySummary(planId)` و`listSchedulesDueBefore(instant)`.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/` (13 ملفًا)، `backend/src/modules/finance/public/finance.port.ts`، `backend/src/wedding-costs/wedding-costs.service.ts` (2655 سطرًا)
- الاختبار: `backend/test/architecture-r4-planning-finance-boundary.test.ts`، `backend/test/b5-review-money.test.ts`
- الدليل: الطبقة النقية موجودة بالأسماء الأربعة (`wedding-cost-aggregate.ts` و`payment-schedule-policy.ts` و`budget-allocation-policy.ts` و`cost-category-matching.ts`)، و`FinancePort` موجود و`createCostFromAcceptedOffer` في 4 ملفات. الناقص: `getPlanMoneySummary` و`listSchedulesDueBefore` (صفر ملف)، وحل الجذور الثلاثة `money` (8) و`budget-categories` (5) و`wedding-costs` (14) لم يحدث، وخدمة التكاليف 2655 سطرًا لم تُقسم. `b5-review-money` نجح في تشغيل ARCH.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-01

### REQ-1175: عقد collaboration
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:330-353 (collaboration)
- التاريخ: 2026-08-04
- المتطلب: المشاركة والدعوات والصلاحيات والفترات والتاريخ؛ منافذ `PermissionReadPort` و`PermissionLockPort` و`ContributionRecorderPort` و`ContributorScopePort` و`revokeLivePlanInvites` و`revokeInvitesForRemovedUser`؛ ويستهلك identity وmessaging وnotifications.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/collaboration/public/collaboration-permission.port.ts`، `collaboration-scope.port.ts`، `collaboration-history.port.ts`، `collaboration-erasure.port.ts`؛ `backend/src/modules/collaboration/internal/sharing.service.ts`، `permission.service.ts`
- الاختبار: `backend/test/architecture-r3-collaboration-ports.test.ts`، `backend/test/architecture-r7-collaboration-relocation.test.ts`
- الدليل: A ← R7 `source=0, target=18, dependency=0`. الوظائف موجودة في ثلاثة منافذ بأسماء مختلفة، والأسماء الأربعة غائبة. و`collaboration-permission.port.ts:94` يعرّف `livePlanAuthorizationWhere` بلا مستعمل (ARCH-09). وتقسيم `sharing.service.ts` إلى حالات استخدام لم يحدث (REQ-1198).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-09

### REQ-1176: عقد tasks
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:355-366 (tasks)
- التاريخ: 2026-08-04
- المتطلب: المهام وقائمة التحقق؛ منافذ `listTasksDueBefore(instant)` و`TaskReadPort.getPlanTaskCounters` و`AccountErasurePort`؛ وعقد الرفض الثابت `403` و`TASK_PERMISSION_REVOKED` مملوك هنا ولا يتغير.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/tasks/public/tasks.port.ts`، `backend/src/tasks/` (11 ملفًا)، `backend/src/modules/collaboration/internal/permission.service.ts:710`
- الاختبار: `backend/test/task-links.test.ts`
- الدليل: `tasks.port.ts` موجود، و`listDueTasks` يستعمله مجدول التذكير (`notifications.service.ts:950`)، لكن `listTasksDueBefore` غائب بالاسم. وثابت رفض المهام معرّف عند collaboration (`permission.service.ts:710`) لا هنا. والجذر `src/tasks` باقٍ.
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1177: عقد guests
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:368-372 (guests)
- التاريخ: 2026-08-04
- المتطلب: الضيوف ومجموعاتهم بنمط tasks؛ منفذ `GuestReadPort.getPlanGuestCounters(planId, scope)` و`AccountErasurePort`.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/guests/public/guests.port.ts:60`، `backend/src/modules/guests/infrastructure/guests-port.service.ts:24`، `backend/src/guests/` (13 ملفًا)
- الاختبار: `backend/test/guest-events-d83.test.ts`
- الدليل: `getPlanGuestCounters` موجود في المنفذ (يستعمله `dashboard.service.ts:230`)، باسم المنفذ `guests.port.ts` لا `GuestReadPort`. والجذر `src/guests` باقٍ.
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1178: عقد marketplace
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:374-395 (marketplace)
- التاريخ: 2026-08-04
- المتطلب: المزودون والمفضلة والتقييمات (مع إعادة حساب التقييم تحت قفل المزود) وطلبات العروض والعروض وروابط الخطة، ويمتص `provider-dashboard/`؛ والنصوص السبعة `quote-*.ts` تنتقل إلى `application/quotes/`؛ ومنافذ `ProviderReadPort` و`QuoteReadPort` و`AccountErasurePort`.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/marketplace/public/provider-read.port.ts`، `quote-read.port.ts`، `marketplace-erasure.port.ts`؛ `backend/src/marketplace/quote-offer-acceptance.ts`؛ `backend/src/provider-dashboard/`
- الاختبار: `backend/test/quote-offer-review-fixes.test.ts`، `backend/test/provider-lifecycle-review-fixes.test.ts`
- الدليل: المنافذ الثلاثة موجودة (`ProviderReadPort` في 16 ملفًا، و`QuoteReadPort` في 7). الناقص: `git ls-files src/modules/marketplace/application` صفر، والنصوص `quote-*.ts` في الجذر القديم، و`provider-dashboard` (20 ملفًا) لم يندمج، و`marketplace.service.ts` 1023 سطرًا.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-01

### REQ-1179: عقد messaging
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:397-409 (messaging)
- التاريخ: 2026-08-04
- المتطلب: المحادثات والمشاركون والأحداث والرسائل والبلاغات والمقبس؛ ينشر `conversation-realtime` عبر `public` بلا `@Global()`؛ منافذ `ConversationLifecyclePort` و`ModerationPort` و`revokeParticipation`؛ ويستعمل المقبس منفذ الجلسة من identity.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/messaging/public/conversation-lifecycle.port.ts`، `messaging-admin.port.ts`، `messaging-participation.port.ts`، `messaging-realtime.port.ts`؛ `backend/src/conversations/conversations.gateway.ts:69`
- الاختبار: `backend/test/architecture-r8-global-module-removal.test.ts`، `backend/test/conversation-helper-threads.test.ts`
- الدليل: A ← R8 `globals=0, Realtime=2`. المقبس يحقن `IDENTITY_REALTIME_SESSION_PORT` (`conversations.gateway.ts:69`) ولا يقرأ `refreshToken` مباشرة (`git grep -n "prisma.refreshToken" -- src/conversations` فارغ). و`ModerationPort` اسمه `messaging-admin.port.ts`. والجذر `src/conversations` (12 ملفًا) باقٍ.
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1180: عقد notifications
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:411-425 (notifications)
- التاريخ: 2026-08-04
- المتطلب: الإشعارات والتفضيلات وتسجيلات الدفع، ويمتص `push/` في `infrastructure/push/`؛ منافذ `NotificationWriterPort.create(input, tx)` و`purgePlanMoneyNotifications(userId, planId, tx)`؛ ومجدول التذكير يستعمل `listTasksDueBefore` و`listSchedulesDueBefore` و`PermissionReadPort` (C2).
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/notifications/public/notifications.port.ts`، `push-capability.port.ts`، `push-delivery.port.ts`؛ `backend/src/notifications/notifications.service.ts:949-953`؛ `backend/src/push/` (4 ملفات)
- الاختبار: `backend/test/b4-notifications.test.ts`، `backend/test/architecture-r3-notifications-port.test.ts`
- الدليل: المنافذ موجودة باسم `notifications.port.ts` وأخواتها، والتذكير يبقى قائمًا على الاستعلام (C2 محترمة) ويقرأ المهام من `this.tasks.listDueTasks` (السطر 950). `NotificationWriterPort` و`purgePlanMoneyNotifications` غائبان بالاسم، و`push` لم يُدمج بعد (`git ls-files src/push` = 4).
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1181: عقد catalog
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:427-433 (catalog)
- التاريخ: 2026-08-04
- المتطلب: المراجع الإدارية اليمنية وفئات المزودين، وواجهة قراءة عامة، وعقد التخزين المشفر؛ منفذا `CatalogReadPort` و`CatalogAdminPort`.
- حالة المتطلب: عدّله قرار لاحق
- عدّله: D57 (مصدر واحد للفئات)، وD73
- الملفات: `backend/src/modules/catalog/public/catalog-read.port.ts:42`، `catalog-admin.port.ts`؛ `backend/src/catalogs/` (6 ملفات)
- الاختبار: `backend/test/budget-item-search-categories.test.ts`
- الدليل: المنفذان موجودان بالاسمين. والمتحكم والخدمات في الجذر القديم `src/catalogs` (6) لا في `catalog/api`. وARCH-06: المنفذ يطلب `client: Prisma.TransactionClient` حتى للقراءة بلا معاملة (السطر 42).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1182: عقد media
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:435-441 (media)
- التاريخ: 2026-08-04
- المتطلب: تذاكر الرفع وخط التحقق والتعقيم والروابط الموقعة والتنظيف؛ منفذ `MediaVerifyPort.assertOwnedVerifiedImage(...)` و`issueSignedDownload` و`AccountErasurePort`.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/media/public/media-storage.port.ts`، `backend/src/media/` (7 ملفات)
- الاختبار: `backend/test/provider-portfolio.test.ts`
- الدليل: `git grep -n assertOwnedVerifiedImage -- src` فارغ. المنفذ الموجود `media-storage.port.ts` (يستهلكه `app.module.ts:20-21`). والجذر `src/media` باقٍ.
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1183: عقد insights
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:443-450 (insights)
- التاريخ: 2026-08-04
- المتطلب: لا جداول، ويمتص `dashboard/` و`timeline/`؛ كل استعلام على الجداول الأجنبية الاثني عشر منفذ عند المالك؛ شكل الرد ومنطق الأولوية بلا تغيير.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/insights/insights.module.ts`، `backend/src/dashboard/dashboard.service.ts:230`، `backend/src/dashboard/` (21)، `backend/src/timeline/` (2)
- الاختبار: `backend/test/dashboard-summary-presenter.test.ts`، `backend/test/dashboard-next-step-policy.test.ts`
- الدليل: الفحص التقريبي لا يجد وصولًا مباشرًا لـPrisma في `dashboard` (صفر أجنبي)، والخدمة تستعمل `this.owners.guests.getPlanGuestCounters` (`dashboard.service.ts:230`). لكن المجلدين `dashboard` و`timeline` لم يُحلّا، ولا `application/` في insights.
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1184: عقد backoffice
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:452-461 (backoffice)
- التاريخ: 2026-08-04
- المتطلب: يملك `AdminAuditLog` والحارس والمزخرفات وبوابة التغيير ومنفذه وعارضي الإدارة؛ وكل تغيير على مجال آخر نداء منفذ عند المالك؛ و`admin-permissions` في `backoffice/domain/`.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/backoffice/domain/admin-permissions.ts`، `backend/src/modules/backoffice/public/admin-permission.port.ts`، `admin-audit-log.port.ts`؛ `backend/src/modules/{marketplace,messaging,notifications,catalog}/public/*-admin.port.ts`؛ `backend/src/admin/` (38 ملفًا)
- الاختبار: `backend/test/admin-presenter.test.ts`، `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`
- الدليل: A ← R12A `dependency=0, ownership=0/0`. منافذ الإدارة عند المالكين موجودة بأسماء `*-admin.port.ts`، و`admin-permissions.ts` في `domain/`. لكن جذر `src/admin` (38 ملفًا) لم يُحلّ، ولا `api/` ولا `application/` في backoffice.
- الحكم: جزئي
- المرحلة: P-ARCH

## المواصفة: أدوات الفرض (أداة لكل بند)

### REQ-1185: أداة dependency-cruiser تحمل القوانين الأربعة
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:582-587 (Enforcement Tooling)
- التاريخ: 2026-08-04
- المتطلب: ملف `/.dependency-cruiser.cjs` يحمل قاعدة الحدود، واتجاه platform وshared-kernel، ونقاء النطاق، وكشف الدورات؛ والمخالفات القديمة في أساس مسمى يحذفه R3 للاستيراد وR8 كله.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم. وثيقة المواصفة اللاحقة (2026-09-01) sources/2026-09-01-remaining-target-design.txt:189-190 (R12A إلى R12C حذفت أساس الاعتماديات عند صفر) لم يعتمدها رشاد (ARCH-02)؛ فلا يُعرف أن الأساس المحذوف قرار سارٍ
- الملفات: `backend/.dependency-cruiser.cjs:37,84,97,104,113,120,129,138,144` (المكان الفعلي تحت `backend/` لا الجذر)
- الاختبار: `backend/test/architecture-dependencies.test.ts`
- الدليل: A ← `no dependency violations found (714 modules, 3229 dependencies cruised)`، ولا ملف أساس في `backend/architecture/` (14 ملفًا ليس فيها أساس). والقواعد التسع موجودة. ضعفان مسجلان: ARCH-05 (القاعدة تفحص المسار لا نوع العقد) وNEW-07 (مجلد علوي جديد في `src` يفلت).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05، NEW-07

### REQ-1186: اختبار الملكية
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:588-591 (Enforcement Tooling)
- التاريخ: 2026-08-04
- المتطلب: `backend/test/architecture/ownership.test.ts` يحلل وصول Prisma خارج `infrastructure/` ويؤكد سجل الملكية، مع صرامة مرحلية واستثناء E1 وحده.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم. وثيقة المواصفة اللاحقة (2026-09-01) sources/2026-09-01-remaining-target-design.txt:50-51 (البند 10 من الهدف: الأسس تنكمش ولا تتضخم) لم يعتمدها رشاد (ARCH-02)
- الملفات: `backend/test/architecture-ownership.test.ts` (الاسم والمكان غير ما في المواصفة)، `backend/scripts/architecture/ownership-scan.cjs:346-390`
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: P يشمله ← ناجح؛ وA ← `ownership check passed (0 records)`. وARCH-04: عميل من نوع `any` أو نوع مكتوب باليد يمر دون كشف (خطأ مزروع أثبته). ولا استثناء E1 فيه (REQ-1169).
- الحكم: جزئي
- المرحلة: P-TEST
- مرتبط بالسجل: ARCH-04

### REQ-1187: اختبار المنافذ
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:592-593 (Enforcement Tooling)
- التاريخ: 2026-08-04
- المتطلب: `backend/test/architecture/ports.test.ts` يؤكد أن كل رمز حقن بين الوحدات يمر عبر مسار `public/` وأن `forwardRef` صفر.
- حالة المتطلب: قائم
- الملفات: `backend/test/architecture-ports.test.ts` (الاسم والمكان غير ما في المواصفة؛ السطر 344 اختبار «future modules import another context through public only»)، `backend/scripts/architecture/ports-scan.cjs:438-446` (القاعدة `non-public-cross-module-import`: استيراد وحدة لأخرى لا يمر عبر `public` يُرفض) و`:738-741` (كشف `forwardRef`). والسطور 32-39 في الملف نفسه مجموعة الدين الانتقالي من platform إلى جذور أعمال (ست أزواج) وليست منطق هذا البند
- الاختبار: `backend/test/architecture-ports.test.ts`
- الدليل: P يشمله ← ناجح؛ وA ← `architecture ports: forwardRef=0, globals=0, illegal future imports=0, Nest module cycles=0`. وARCH-09: الفحص لا يكشف الأعضاء الميتة في المنافذ.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1188: سكربت حدود الجوال
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:558-562 (Mobile boundary enforcement)، :594
- التاريخ: 2026-08-04
- المتطلب: `scripts/check-mobile-boundaries.mjs` يفحص: (أ) الاستيراد بين الميزات عبر `<f>_api.dart`، (ب) `core/` لا يستورد `features/`، (ج) قائمة اعتماديات معلنة لكل ميزة في `ARCHITECTURE.md`.
- حالة المتطلب: قائم
- الملفات: `scripts/check-mobile-boundaries.mjs:646` (القاعدة ب)، `:917` (قائمة الحواف المسموحة)، `ARCHITECTURE.md:70-76`
- الاختبار: `scripts/check-mobile-boundaries.test.mjs`
- الدليل: `node scripts/check-mobile-boundaries.mjs --strict` ← `strict R9 mobile boundary check passed (legal=278)` (شُغّل اليوم). (أ) و(ب) موجودتان. (ج) غائبة: لا قائمة `allowedFeatureEdges` في السكربت (وهي في سكربت اللوحة)، والقائمة المسموحة 278 حافة مثبتة في الملف لا اعتماديات معلنة لكل ميزة (ARCH-07).
- الحكم: جزئي
- المرحلة: P-MOB
- مرتبط بالسجل: ARCH-07، ARCH-08

### REQ-1189: وثيقة `ARCHITECTURE.md` وقسم `AGENTS.md`
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:595-598 (Enforcement Tooling)
- التاريخ: 2026-08-04
- المتطلب: وثيقة بالقوانين وسجل الملكية وخريطة الوحدات وقائمة اعتماديات ميزات الجوال؛ ويشير `AGENTS.md` إليها ويمنع مخالفة الحدود.
- حالة المتطلب: قائم
- الملفات: `ARCHITECTURE.md:1-80`، `AGENTS.md:58`
- الاختبار: `node scripts/docs-verify.mjs`
- الدليل: الوثيقة موجودة بأقسامها (خريطة الوحدات والاتجاه والربط والملكية وحدود الجوال والفحوص)، و`AGENTS.md:58` يأمر بقراءتها قبل عمل معماري. لكن قائمة اعتماديات الجوال غائبة (REQ-1188)، وأرقام قديمة في الوثائق: ARCH-11 («52 نموذجًا» و«76 ترحيلًا» والقوانين). وشغّلت `node scripts/docs-verify.mjs` اليوم ← `DRIFT — errors=4 warnings=10`، والأربعة في ملفات `docs/closure/` التي كتبتها المرحلة صفر (حالة مؤقتة لملفات غير محفوظة)، لا في `ARCHITECTURE.md`.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-11

### REQ-1190: ربط CI
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:599-601 (Enforcement Tooling)
- التاريخ: 2026-08-04
- المتطلب: وظيفة الخادم تضيف dependency-cruiser واختبارات المعمارية، ووظيفة الجوال تضيف سكربت الحدود، ووظيفة الوثائق كما هي.
- حالة المتطلب: قائم
- الملفات: `.github/workflows/ci.yml:42,132-133,170-172,226-227`
- الاختبار: لا اختبار؛ التشغيل في المستودع البعيد
- الدليل: `grep -n "architecture\|check-mobile-boundaries\|docs-sync\|docs-verify" .github/workflows/ci.yml` يعيد `npm run architecture` (السطران 42 و133) و`npm run test:architecture` (132) و`check-mobile-boundaries.test.mjs` و`--strict` (170 و172) و`docs-sync --check` و`docs-verify` (226-227). لم يُشغَّل CI نفسه هنا.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

## المواصفة: سجل المخاطر (خطر لكل بند)

### REQ-1191: خطر: اقتران سلوك خفي عند تقسيم `sharing.service` و`auth.service`
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:639 (Risk Register)
- التاريخ: 2026-08-04
- المتطلب: تُقسم الخدمتان باستخراج ميكانيكي لأساليب كاملة، وأي تغيير توقيع يوقف المرحلة، وسكربتا الأمان والتزامن للمشاركة هما الحكم.
- حالة المتطلب: غير واضح
- الملفات: `backend/src/modules/collaboration/internal/sharing.service.ts`، `backend/src/modules/identity/internal/auth/auth.service.ts`
- الاختبار: `backend/scripts/smoke/` (يحتاج قاعدة بيانات)
- الدليل: التقسيم لم يحدث: الخدمتان نُقلتا كاملتين إلى `internal/` (REQ-1198 الصفوف 491 و505)، فلا اقتران ينشأ من التقسيم، لكن الضمان لم يُمتحن. لم أشغّل الدخان.
- الحكم: لم يُتحقق منه
- المرحلة: P-ARCH

### REQ-1192: خطر: انحراف ترتيب المعاملات والأقفال عند نقل قبول العرض وتغييرات المال
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:640 (Risk Register)
- التاريخ: 2026-08-04
- المتطلب: كود الأقفال يُنقل حرفيًا، وسكربتات التزامن `phase2-*` إلزامية في بوابات R4 وR6 وR7.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-offer-acceptance.ts`، `backend/src/platform/database/serializable-transaction.ts:19`
- الاختبار: `backend/scripts/smoke/phase2-*` (تحتاج قاعدة بيانات)
- الدليل: لا دليل مشغّل. ولا اختبار يقارن ترتيب الأقفال، وNEW-06 يبين أن اختبار القفل المجدول لا يغطي قفلين من ثمانية.
- الحكم: لم يُتحقق منه
- المرحلة: P-TEST
- مرتبط بالسجل: NEW-06

### REQ-1193: خطر: إعادة ترتيب حذف الحساب تكسر القيود
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:641 (Risk Register)
- التاريخ: 2026-08-04
- المتطلب: ترتيب `deleteMany` الحالي يُنسخ في السلسلة عقدًا مرقمًا، ودخان حذف الحساب يغطي دورات الحياة الأربع.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/internal/profile/users.service.ts`، `backend/src/modules/identity/infrastructure/account-erasure.repository.ts`
- الاختبار: `backend/test/account-deletion.test.ts`، `backend/scripts/smoke/` (حذف الحساب)
- الدليل: نجح `account-deletion.test.ts` في تشغيل `evidence/REQ-1xxx/` (2026-11-30). ولم أقارن الترتيب بالأصل، ولا دخان حذف الحساب (قاعدة بيانات). وهل الترتيب «عقد مرقم» غير مفحوص.
- الحكم: لم يُتحقق منه
- المرحلة: P-TEST

### REQ-1194: خطر: دورات حقن Nest عند تفعيل المنافذ
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:642 (Risk Register)
- التاريخ: 2026-08-04
- المتطلب: نمط Public/Full، وتأكيد `forwardRef` صفر في اختبارات المعمارية.
- حالة المتطلب: قائم
- الملفات: `backend/scripts/architecture/ports-scan.cjs:32-39`، `backend/test/architecture-ports.test.ts`
- الاختبار: `backend/test/architecture-ports.test.ts`
- الدليل: A ← `forwardRef=0, Nest module cycles=0`، وR8 `forwardRef=0, cycles=0`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1195: خطر: أدوات الوثائق تنكسر بالنقل
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:643 (Risk Register)
- التاريخ: 2026-08-04
- المتطلب: الأدوات تمشي الجذور تكرارًا، والمسار الحرفي `mobile/lib/core/routing` محفوظ، والوثائق المولدة المتطابقة بوابة لكل مرحلة.
- حالة المتطلب: قائم
- الملفات: `scripts/docs-sync.mjs`، `scripts/docs-verify.mjs`
- الاختبار: `node scripts/docs-sync.mjs --check`، `node scripts/docs-verify.mjs`
- الدليل: S ← drift=0. لكن `docs-verify` اليوم يعيد `DRIFT` بسبب ملفات المرحلة صفر غير المحفوظة (حالة مؤقتة)، وNEW-09: لا يتحقق من مسارات الكود المذكورة في الوثائق (4 مسارات ميتة من 228).
- الحكم: جزئي
- المرحلة: P-REG
- مرتبط بالسجل: NEW-09

### REQ-1196: خطر: انحراف المهمة الطويلة عبر وكلاء كثيرين
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:644 (Risk Register)
- التاريخ: 2026-08-04
- المتطلب: كل مرحلة تعيد قراءة المواصفة، وأي انحراف يُعدّل المواصفة أولًا في التغيير نفسه مع سبب مسجل.
- حالة المتطلب: قائم
- الملفات: `docs/superpowers/specs/2026-08-04-modular-monolith-architecture-design.md` (محذوف)، `docs/project/DECISIONS.md`
- الاختبار: لا فحص
- الدليل: المواصفة حُذفت في `93d662ad8` ولا فحص أُفشل (ARCH-02 وNEW-10)، والانحرافات صنّفها الوكلاء بأنفسهم ولا سطر قرار لها، والنص الأصلي استُعيد في `docs/closure/sources/` لا في `docs/superpowers/specs/`.
- الحكم: لا يعمل
- المرحلة: P-DEC
- مرتبط بالسجل: ARCH-02، NEW-10

## المواصفة: خرائط المصير الأربع

الجداول في `docs/closure/evidence/spec-fate-maps/` (`backend.md` و`prisma.md` و`mobile.md` و`admin.md`)، والأوامر في `command.txt` هناك. حكم كل بند مشتق من عدد الصفوف.

### REQ-1197: خريطة مصير Prisma
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:529-541 (Prisma Fate Map)
- التاريخ: 2026-08-04
- المتطلب: المخطط الأحادي يتحول إلى مجلد `prisma/schema/` بملف لكل مالك و`_base`، و`prisma.config.ts` يشير إليه، وبلا فرق ولا ترحيل جديد، والبذرة مقسمة.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم يعدّل هذا المتطلب. 78 نموذجًا و156 ترحيلًا نتجت من أعمال متتالية (بنود B وRA وقرارات متفرقة)، لا من قرار واحد يغيّر «بلا فرق ولا ترحيل جديد»؛ وقاعدة «الترحيلات المنشورة لا تُعدَّل» في AGENTS.md قائمة
- الملفات: `backend/prisma/schema/` (14)، `backend/prisma.config.ts:9,12`، `docs/closure/evidence/spec-fate-maps/prisma.md`
- الاختبار: `backend/test/prisma-dmmf-fingerprint.test.ts`، `prisma-schema-files.test.ts`، `prisma-r2-manifest.test.ts`
- الدليل: الجدول 6 صفوف: نُقل كما قيل 3 (حل الملف الواحد، وملف لكل مالك، وإعداد المسار)، وبغير ما قيل 3 (الترحيلات 156 لا 75، والنماذج 78 لا 48، والبذرة `demo-seed.ts` لا `seed.ts` مقسم). P ← 117 ناجحًا.
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1198: خريطة مصير ملفات الخادم
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:463-527 (Backend File Fate Map)
- التاريخ: 2026-08-04
- المتطلب: كل مسار قديم يؤول إلى مصيره (نقل أو دمج أو تقسيم أو إعادة كتابة أو منفذ أو حل)، وتُحل الجذور القديمة وتُقسم الملفات الكبرى.
- حالة المتطلب: غير واضح
- الملفات: `docs/closure/evidence/spec-fate-maps/backend.md`، `backend/src/` (جذور باقية: admin وbudget-categories وcatalogs وconversations وdashboard وguests وmarketplace وmedia وmoney وnotifications وonboarding وprovider-dashboard وpush وtasks وtimeline وwedding-costs وwedding-plans)
- الاختبار: لا فحص يرفض ملفًا جديدًا في جذر قديم (ARCH-01)
- الدليل: الجدول 52 صفًا: نُقل كما قيل 21، وباقٍ 18، وغائب 0، وبغير ما قيل 13. 229 ملفًا في 18 جذرًا قديمًا مقابل 361 في `src/modules`. أُنجز نقل المنصة والنواة المشتركة والهوية والتعاون وحل عشرة جذور (common وprisma وoutbox وauth وusers وme وcontexts وsharing وcontribution-history وhealth)، وبقيت ثمانية عشر، وتقسيم الخدمات الكبرى إلى `application/` لم يحدث في أي وحدة.
- الحكم: جزئي
- المرحلة: P-DEC
- مرتبط بالسجل: ARCH-01، ARCH-02

### REQ-1199: خريطة مصير الجوال
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:543-562 (Mobile File Fate Map)
- التاريخ: 2026-08-04
- المتطلب: `core/` يبقى، وتحل المغلفات الصغيرة للهاتف، وجامع `<f>_api.dart` لكل ميزة، وتنفصل `provider_portal`، وتُقسم الملفات الكبرى إلى 700 سطر أو أقل، وسكربت الحدود بقواعده الثلاث.
- حالة المتطلب: غير واضح
- الملفات: `docs/closure/evidence/spec-fate-maps/mobile.md`، `scripts/check-mobile-boundaries.mjs`
- الاختبار: `scripts/check-mobile-boundaries.test.mjs`
- الدليل: الجدول 22 صفًا: نُقل كما قيل 13، وغائب 3 (`quote_finance_context.dart` لا مكان له، و`contributor_workspace_view.dart` لا وجود له، وقائمة اعتماديات الميزات)، وبغير ما قيل 6 (أكبر ثلاثة ملفات بعد التقسيم ما زالت فوق 700، و55 ملفًا فوقها، وتعديلات الاختبارات، وتبعيات `pubspec`). بالقراءة وحدها، بلا `flutter`.
- الحكم: جزئي
- المرحلة: P-MOB
- مرتبط بالسجل: ARCH-07

### REQ-1200: خريطة مصير لوحة الإدارة
- الجزء: المواصفة
- المصدر: sources/2026-08-04-modular-monolith-architecture-design.txt:564-578 (Admin Web File Fate Map)
- التاريخ: 2026-08-04
- المتطلب: `api/` و`auth/` و`components/` و`pages/` تتحول إلى `platform/` و`design_system/` و`features/<area>/`، وتبقى `layout/` والمسارات.
- حالة المتطلب: غير واضح
- الملفات: `docs/closure/evidence/spec-fate-maps/admin.md`، `admin-web/src/` (109 ملفات)
- الاختبار: `admin-web/scripts/admin-boundaries.mjs`
- الدليل: الجدول 13 صفًا: نُقل كما قيل 10، وغائب 1 (ميزة `notifications` لا صفحة لها، أزالها D56 بنص `API_CONTRACT.md:4081`)، وبغير ما قيل 2 (لا اختبار `api.test` للمصادقة، و`design_system` بسبعة ملفات مقابل 24 في `components`). `--strict` ← api=0 auth=0 components=0 pages=0، و`npm test` ← 304 ناجحًا.
- الحكم: جزئي
- المرحلة: P-ADMIN

## التصميم المتبقي (2026-09-01): مصفوفة المراحل من R0 إلى R10

المصدر `sources/2026-09-01-remaining-target-design.txt`، المصفوفة في السطور 55-67. «ما تحقق عند 2026-09-01» ما تقوله الوثيقة، والدليل اليوم من أمر شغّلته الآن. مخرجات المواصفة الأصلية لكل مرحلة في سطور 617-627 منها.

### REQ-1201: المرحلة R0، الحوكمة
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:57 (R0)، وsources/2026-08-04-modular-monolith-architecture-design.txt:617
- التاريخ: 2026-09-01
- المتطلب: `ARCHITECTURE.md` وسجل الملكية وdependency-cruiser وفحوص المعمارية وربط CI وقسم `AGENTS.md`، بلا نقل ملفات.
- حالة المتطلب: قائم
- الملفات: `ARCHITECTURE.md`، `backend/.dependency-cruiser.cjs`، `backend/architecture/ownership-registry.json`، `.github/workflows/ci.yml:42,133`، `AGENTS.md:58`
- الاختبار: `backend/test/architecture-dependencies.test.ts`
- الدليل: A ← exit 0 بخطواته الاثنتي عشرة. القطع الستة موجودة (REQ-1185 إلى REQ-1190).
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1202: المرحلة R1، المنصة والنواة المشتركة
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:58 (R1)، وsources/2026-08-04-modular-monolith-architecture-design.txt:618
- التاريخ: 2026-09-01
- المتطلب: تنفيذ صفوف `common/` و`prisma/` (العميل) و`outbox/` و`health` وotp-transport، و`common/` يختفي، ووثائق docs-sync مطابقة.
- حالة المتطلب: قائم
- الملفات: `backend/src/platform/` (53)، `backend/src/shared-kernel/` (27)
- الاختبار: `backend/test/architecture-r1-layout.test.ts`، `backend/test/architecture-r1-baseline-relocation.test.ts`
- الدليل: الصفوف 477 إلى 490 و496 في `backend.md` كلها «نُقل كما قيل»، و`git ls-files src/common` فارغ، وS ← drift=0.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1203: المرحلة R2، تقسيم المخطط
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:59 (R2)، وsources/2026-08-04-modular-monolith-architecture-design.txt:619
- التاريخ: 2026-09-01
- المتطلب: مجلد `prisma/schema/` الأصلي مع بوابات التكافؤ، وفرق الترحيل فارغ.
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/`، `backend/prisma.config.ts:9`
- الاختبار: `backend/test/prisma-dmmf-fingerprint.test.ts`، `backend/test/architecture-r2-schema-layout.test.ts`
- الدليل: P ← tests 117، pass 117، fail 0. وREQ-1197.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1204: المرحلة R3، الخنق بالمنافذ أولًا
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:60 (R3)، وsources/2026-08-04-modular-monolith-architecture-design.txt:620
- التاريخ: 2026-09-01
- المتطلب: 13 شريحة `public/` واجهات تفوّض للخدمات القائمة، وكل استيراد وحقن بين الوحدات يمر بمنافذ، ونمط Public/Full، وأساس dependency-cruiser محذوف، وforwardRef صفر، و`smoke:all` كاملًا.
- حالة المتطلب: قائم
- الملفات: `backend/scripts/architecture/r3-context-scan.cjs`، `backend/src/modules/*/public/`
- الاختبار: `backend/test/architecture-r3-closure.test.ts`، `architecture-r3-contexts.test.ts`
- الدليل: A ← `R3 contexts: contexts=13, duplicates=0/3, platform debts=0/6, retired edges=0/163, forwardRef=0, globals=0, cycles=0, illegal=0`. لكن ARCH-05 (الشرائح فيها منطق منقول) والشرائح اثنتا عشرة لا ثلاث عشرة (`insights` بلا `public/`). ولم يُشغَّل `smoke:all`.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1205: المرحلة R4، الداخل المالي
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:61 (R4)، وsources/2026-08-04-modular-monolith-architecture-design.txt:621
- التاريخ: 2026-09-01
- المتطلب: حل `money` و`budget-categories` و`wedding-costs` في `modules/finance/` بطبقة نطاق ومستودع وتقسيم الملف الكبير، وملكية صارمة لجداول finance الأربعة وE1.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/domain/` (13)، `backend/src/modules/finance/infrastructure/` (11)، `backend/src/wedding-costs/wedding-costs.service.ts` (2655 سطرًا)
- الاختبار: `backend/test/architecture-r4-planning-finance-boundary.test.ts`
- الدليل: A ← R4 13/13، وملكية صفر. الطبقتان موجودتان، لكن الجذور الثلاثة (27 ملفًا) لم تُحل وخدمة التكاليف لم تُقسم (REQ-1174).
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1206: المرحلة R5، الداخل في الهوية
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:62 (R5)، وsources/2026-08-04-modular-monolith-architecture-design.txt:622
- التاريخ: 2026-09-01
- المتطلب: تقسيم `auth.service` وحذف الجذور القديمة، وسلسلة حذف الحساب عبر منافذ المحو بالترتيب القديم، وملكية صارمة لجداول الهوية.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/` (api 31، public 35، infrastructure 20، internal)، `backend/scripts/architecture/r5-identity-scan.cjs`
- الاختبار: `backend/test/architecture-r5-identity-relocation.test.ts`
- الدليل: A ← `R5 Identity relocation: stage=strict (closed), moves=44` وملكية صفر، والجذور الأربعة القديمة (auth وusers وme وcontexts) غائبة. لكن `auth.service.ts` لم يُقسم ولا `application/` (REQ-1172).
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1207: المرحلة R6، الداخل في التعاون
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:63 (R6)، وsources/2026-08-04-modular-monolith-architecture-design.txt:623
- التاريخ: 2026-09-01
- المتطلب: تقسيم `sharing`، ونطاق الصلاحيات، ونقل `contribution-history`، وتسليم الدعوة عبر منفذ الهوية؛ وملكية صارمة لجداول التعاون الخمسة.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/collaboration/`، `backend/src/platform/otp-transport/`
- الاختبار: `backend/test/architecture-r6-sharing-otp-transport.test.ts`
- الدليل: A ← `R6 ... concrete-imports=0, transport-consumers=15` وملكية صفر. فصل OTP تم (REQ-1198 صف 496). لكن `sharing.service.ts` لم يُقسم ولا `collaboration/domain` أو `application` (الصفوف 505 و506).
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1208: المرحلة R7، بقية الوحدات
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:64 (R7)، وsources/2026-08-04-modular-monolith-architecture-design.txt:624
- التاريخ: 2026-09-01
- المتطلب: الداخل في tasks وguests وmarketplace (مع دمج provider-dashboard) وmessaging وnotifications (مع push) وmedia وcatalog، وملكية صارمة لجداولها.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم. وثيقة المواصفة اللاحقة (2026-09-01) sources/2026-09-01-remaining-target-design.txt:64 (R7 المنفذ نقل التعاون لا الباقي) لم يعتمدها رشاد (ARCH-02)
- الملفات: `backend/src/tasks`، `guests`، `marketplace`، `provider-dashboard`، `conversations`، `notifications`، `push`، `media`، `catalogs` (جذور قديمة، 126 ملفًا)
- الاختبار: `backend/test/architecture-r7-collaboration-relocation.test.ts` (للتعاون وحده)
- الدليل: A ← ملكية صفر لهذه الجداول (الفحص التقريبي: صفر وصول أجنبي)، وطبقة `infrastructure/` موجودة في الوحدات السبع. لكن صفوف الخريطة 510 إلى 520 كلها «باقٍ».
- الحكم: جزئي
- المرحلة: P-ARCH

### REQ-1209: المرحلة R8، المستهلكون والتشديد
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:65 (R8)، وsources/2026-08-04-modular-monolith-architecture-design.txt:625
- التاريخ: 2026-09-01
- المتطلب: insights وbackoffice فوق المنافذ، وإزالة `@Global()`، وملكية صارمة على المستودع كله، وحذف كل الأسس، وصفر وصول Prisma مباشر خارج المالكين، و`smoke:all` كاملًا.
- حالة المتطلب: قائم
- الملفات: `backend/scripts/architecture/r8-global-module-removal-scan.cjs`، `backend/src/platform/database/prisma.module.ts`
- الاختبار: `backend/test/architecture-r8-global-module-removal.test.ts`
- الدليل: A ← `R8 global removal: stage=strict (closed), globals=0, Prisma=27, ... ownership=0/0`، ولا أساس ملكية في `backend/architecture/`. لكن 58 ملفًا خارج `infrastructure/` تحقن `PrismaService` (ARCH-06)، والماسح لا يرى عميلًا من نوع `any` (ARCH-04). ولم يُشغَّل `smoke:all`.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-04، ARCH-06

### REQ-1210: المرحلة R9، الجوال
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:66 (R9)، وsources/2026-08-04-modular-monolith-architecture-design.txt:626
- التاريخ: 2026-09-01
- المتطلب: جامعات وسكربت حدود صارم وفصل `provider_portal` وتقسيم الملفات الكبرى ودمج الهاتف وإعادة توزيع `shared/`.
- حالة المتطلب: قائم
- الملفات: `scripts/check-mobile-boundaries.mjs`، `mobile/lib/features/provider_portal/`
- الاختبار: `scripts/check-mobile-boundaries.test.mjs`
- الدليل: `--strict` ← `passed (legal=278)`. وREQ-1199: 13 نُقل و3 غائب و6 بغير ما قيل. اختبارات الجوال لم تُشغَّل بحكم القيد.
- الحكم: جزئي
- المرحلة: P-MOB
- مرتبط بالسجل: ARCH-07

### REQ-1211: المرحلة R10، لوحة الإدارة والإغلاق
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:67 (R10)، وsources/2026-08-04-modular-monolith-architecture-design.txt:627
- التاريخ: 2026-09-01
- المتطلب: إعادة هيكلة اللوحة وتجديد الوثائق وتحقق نهائي كامل وتقرير ختامي، وإثبات كل ثابت ملزم في تشغيل واحد.
- حالة المتطلب: قائم
- الملفات: `admin-web/src/features/`، `admin-web/scripts/admin-boundaries.mjs`، `docs/superpowers/reports/`
- الاختبار: `cd admin-web && npm test`
- الدليل: `npm test` ← 38 ملفًا و304 اختبارًا ناجحًا، و`--strict` ناجح (REQ-1200). التحقق النهائي بتشغيل واحد لكل الثوابت لم يحدث: REQ-1142 وREQ-1145 لم يُحققا.
- الحكم: جزئي
- المرحلة: P-ADMIN

## التصميم المتبقي (2026-09-01): دفتر ديون الاعتماديات (22 سجلًا)

المصدر: `sources/2026-09-01-remaining-target-design.txt:78-101`، والسجل `n` في السطر `79+n`. المتطلب لكل بند: أن يسقط الاعتماد العميق من المستهلك إلى المعتمَد عليه. الأمر الذي شُغّل اليوم لكل بنود هذا القسم: `cd backend && npm run architecture` ← exit 0، و`depcruise` ← `no dependency violations found (714 modules, 3229 dependencies cruised)`، و`R12A/R12B/R12C ... dependency=0` (A). وملف الأساس غير موجود. الاختبار: `architecture-r12a-backoffice-catalog-public-contracts.test.ts` للسجلات 1-6، و`architecture-r12b-planning-public-contracts.test.ts` للسجلات 7-9 و11 و18 و21-22، و`architecture-r12c-zero-cross-context-dependencies.test.ts` للسجلات 10 و12-17 و19-20. وسقط الاعتماد بنقل المعتمَد عليه إلى `public/` بتطابق كامل في ثلاثة ملفات (ARCH-05: `wedding-location.ts` و`wedding-cost.presenter.ts` و`provider-access-policy.ts`) و`provider-review-rating.ts`، فحكم هذه جزئي؛ وما سقط بمنفذ حقيقي أو نسخة محلية حكمه يعمل ومثبت. كل حالة المتطلب هنا «قائم».

### REQ-1212: دين الاعتماد 1: `admin-mutation-executor` إلى `provider-review-rating`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:80 (السجل 1)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/admin/admin-mutation-executor.ts` إلى `src/marketplace/provider-review-rating.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/admin/admin-mutation-executor.ts:21`
- الاختبار: `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`
- الدليل: السطر 21 يستورد من `../modules/marketplace/public/provider-review-rating`، والملف في `public/` منطق منقول لا منفذ (ARCH-05، السطر 8 من الملف).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1213: دين الاعتماد 2: `administrative-catalog.service` إلى `admin-mutation-gate`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:81 (السجل 2)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/catalogs/administrative-catalog.service.ts` إلى `src/admin/admin-mutation-gate.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/catalogs/administrative-catalog.service.ts:15`
- الاختبار: `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`
- الدليل: السطر 15 يستورد `runAuthorizedAdminMutation` من `../modules/backoffice/public/admin-mutation-gate`. وبوابة التغيير مما تملكه backoffice بنص المواصفة (السطر 454).
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1214: دين الاعتماد 3: `catalogs.controller` إلى `admin-permission.decorator`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:82 (السجل 3)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/catalogs/catalogs.controller.ts` إلى `src/admin/admin-permission.decorator.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/catalogs/catalogs.controller.ts:17`
- الاختبار: `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`
- الدليل: السطر 17 يستورد `RequireAdminPermission` من `../modules/backoffice/public/admin-permission.decorator`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1215: دين الاعتماد 4: `catalogs.controller` إلى `admin-permission.guard`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:83 (السجل 4)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/catalogs/catalogs.controller.ts` إلى `src/admin/admin-permission.guard.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/catalogs/catalogs.controller.ts:16`
- الاختبار: `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`
- الدليل: السطر 16 يستورد `AdminPermissionGuard` من `../modules/backoffice/public/admin-permission.guard`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1216: دين الاعتماد 5: `catalogs.controller` إلى `admin.guard`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:84 (السجل 5)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/catalogs/catalogs.controller.ts` إلى `src/admin/admin.guard.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/catalogs/catalogs.controller.ts:15`
- الاختبار: `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`
- الدليل: السطر 15 يستورد `AdminGuard` من `../modules/backoffice/public/admin.guard`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1217: دين الاعتماد 6: `reference-catalog.service` إلى `admin-mutation-gate`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:85 (السجل 6)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/catalogs/reference-catalog.service.ts` إلى `src/admin/admin-mutation-gate.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/catalogs/reference-catalog.service.ts:15`
- الاختبار: `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`
- الدليل: السطر 15 يستورد `runAuthorizedAdminMutation` من `../modules/backoffice/public/admin-mutation-gate`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1218: دين الاعتماد 7: `dashboard.contracts` إلى `wedding-location`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:86 (السجل 7)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/dashboard/dashboard.contracts.ts` إلى `src/wedding-plans/wedding-location.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/dashboard/dashboard.contracts.ts:11`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: السطر 11 يستورد `WeddingLocationResponse` من `../modules/planning/public/wedding-location`، وهو ملف نُقل إلى `public/` بتطابق كامل (ARCH-05، الحفظ `04d37391c`).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1219: دين الاعتماد 8: `dashboard.service` إلى `wedding-location`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:87 (السجل 8)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/dashboard/dashboard.service.ts` إلى `src/wedding-plans/wedding-location.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/dashboard/dashboard.service.ts:36`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: السطر 36 يستورد `weddingLocationResponse` من `../modules/planning/public/wedding-location` (ملف منقول كما هو، ARCH-05).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1220: دين الاعتماد 9: `marketplace.presenter` إلى `wedding-location`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:88 (السجل 9)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/marketplace.presenter.ts` إلى `src/wedding-plans/wedding-location.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/marketplace.presenter.ts:27`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: السطر 27 يستورد `weddingLocationResponse` من `../modules/planning/public/wedding-location` (ملف منقول كما هو، ARCH-05).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1221: دين الاعتماد 10: `marketplace.service` إلى `wedding-cost.presenter`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:89 (السجل 10)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/marketplace.service.ts` إلى `src/wedding-costs/wedding-cost.presenter.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/marketplace.service.ts:44`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 44 يستورد `toWeddingCostResponse` من `../modules/finance/public/wedding-cost.presenter` (ملف منقول كما هو، ARCH-05).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1222: دين الاعتماد 11: `marketplace.service` إلى `wedding-location`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:90 (السجل 11)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/marketplace.service.ts` إلى `src/wedding-plans/wedding-location.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/marketplace.service.ts:43`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: السطر 43 يستورد `normalizeWeddingLocationInput` من `../modules/planning/public/wedding-location` (ملف منقول كما هو، ARCH-05).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1223: دين الاعتماد 12: `quote-offer-acceptance` إلى `conversation-lifecycle`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:91 (السجل 12)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/quote-offer-acceptance.ts` إلى `src/conversations/conversation-lifecycle.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-offer-acceptance.ts:23`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 23 `import type { ConversationLifecyclePort }` من `../modules/messaging/public/conversation-lifecycle.port`: منفذ حقيقي بمعامل `tx`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1224: دين الاعتماد 13: `quote-offer-acceptance` إلى `wedding-cost.presenter`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:92 (السجل 13)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/quote-offer-acceptance.ts` إلى `src/wedding-costs/wedding-cost.presenter.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-offer-acceptance.ts:39`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 39 `import type { FinancePort }` من `../modules/finance/public/finance.port`، ولم يعد يستورد الـpresenter.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1225: دين الاعتماد 14: `quote-offer-rejection` إلى `conversation-lifecycle`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:93 (السجل 14)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/quote-offer-rejection.ts` إلى `src/conversations/conversation-lifecycle.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-offer-rejection.ts:16`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 16 `import type { ConversationLifecyclePort }` من `../modules/messaging/public/conversation-lifecycle.port`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1226: دين الاعتماد 15: `quote-request-cancellation` إلى `conversation-lifecycle`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:94 (السجل 15)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/quote-request-cancellation.ts` إلى `src/conversations/conversation-lifecycle.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-request-cancellation.ts:19`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 19 `import type { ConversationLifecyclePort }` من `../modules/messaging/public/conversation-lifecycle.port`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1227: دين الاعتماد 16: `quote-request-creation` إلى `conversation-lifecycle`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:95 (السجل 16)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/marketplace/quote-request-creation.ts` إلى `src/conversations/conversation-lifecycle.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/quote-request-creation.ts:19`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 19 `import type { ConversationLifecyclePort }` من `../modules/messaging/public/conversation-lifecycle.port`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1228: دين الاعتماد 17: `provider-dashboard.service` إلى `conversation-lifecycle`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:96 (السجل 17)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/provider-dashboard/provider-dashboard.service.ts` إلى `src/conversations/conversation-lifecycle.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/provider-dashboard/provider-dashboard.service.ts:51`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 51 يحقن `CONVERSATION_LIFECYCLE_PORT` ونوعه من `../modules/messaging/public/conversation-lifecycle.port`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1229: دين الاعتماد 18: `provider-dashboard.service` إلى `wedding-location`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:97 (السجل 18)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/provider-dashboard/provider-dashboard.service.ts` إلى `src/wedding-plans/wedding-location.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/provider-dashboard/provider-dashboard.service.ts:105`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: السطر 105 يستورد `weddingLocationResponse` من `../modules/planning/public/wedding-location` (ملف منقول كما هو، ARCH-05).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1230: دين الاعتماد 19: `conversations.service` إلى `provider-access-policy`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:98 (السجل 19)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/conversations/conversations.service.ts` إلى `src/provider-dashboard/provider-access-policy.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/conversations/conversations.service.ts:36`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 36 يستورد من `../modules/marketplace/public/provider-access-policy` (ملف منقول كما هو، ARCH-05).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1231: دين الاعتماد 20: `notifications.service` إلى `provider-access-policy`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:99 (السجل 20)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/notifications/notifications.service.ts` إلى `src/provider-dashboard/provider-access-policy.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/notifications/notifications.service.ts:36`
- الاختبار: `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- الدليل: السطر 36 يستورد من `../modules/marketplace/public/provider-access-policy` (ملف منقول كما هو، ARCH-05).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-05

### REQ-1232: دين الاعتماد 21: `import-local-plan.dto` إلى `create-guest.dto`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:100 (السجل 21)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/onboarding/dto/import-local-plan.dto.ts` إلى `src/guests/dto/create-guest.dto.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/onboarding/dto/import-local-plan.dto.ts:26`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: السطر 26 يستورد `ImportLocalGuestDto` من `./import-local-guest.dto` (نسخة محلية في planning)، ولا يستورد `create-guest.dto`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1233: دين الاعتماد 22: `import-local-plan.dto` إلى `create-task.dto`
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:101 (السجل 22)
- التاريخ: 2026-09-01
- المتطلب: لا استيراد عميق من `src/onboarding/dto/import-local-plan.dto.ts` إلى `src/tasks/dto/create-task.dto.ts`.
- حالة المتطلب: قائم
- الملفات: `backend/src/onboarding/dto/import-local-plan.dto.ts:27`
- الاختبار: `backend/test/architecture-r12b-planning-public-contracts.test.ts`
- الدليل: السطر 27 يستورد `ImportLocalTaskDto` من `./import-local-task.dto`، ولا يستورد `create-task.dto`.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

## التصميم المتبقي (2026-09-01): دفتر ديون الملكية (13 سياقًا) والقواعد

المصدر: `sources/2026-09-01-remaining-target-design.txt:116-145` (السياق في السطر `121+ترتيبه`). المتطلب لكل سياق: أن يصل ما يُسجل من دين ملكية إلى صفر سجل وصفر حدوث. الأمر: `cd backend && npm run architecture` ← `ownership check passed (0 records)` وR8 `ownership=0/0` وR12C `ownership=0/0` (A)، ولا ملف `ownership-baseline.json` في `backend/architecture/`. والفحص التقريبي المستقل `evidence/spec-fate-maps/own-scan.cjs` (يقرأ ولا يكتب) يعدّ وصول مفوّضات Prisma المباشر خارج `infrastructure/` المالك فلا يجد أجنبيًا في أي سياق. ومع ذلك عدد الملفات الحاقنة لـ`PrismaService` خارج `infrastructure/` ومنصة الخدمة لكل سياق في الجدول التالي (`git grep -l PrismaService -- src`، بلا ملفات `*.module.ts`)، وهو أصل ARCH-06، فحكم السياق الذي له حاقن «جزئي»: backoffice 8، finance 6، catalog 2، messaging 1، insights 3، guests 2، marketplace 13، collaboration 4، identity 14، notifications 1، tasks 1، planning 3، media 0. وARCH-04: الماسح لا يرى عميلًا من نوع `any`.

### REQ-1234: دين الملكية: backoffice (67 سجلًا و152 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:122 (backoffice)، والمرحلة R17 (السطر 196)
- التاريخ: 2026-09-01
- المتطلب: 67/152 يصير 0/0 بنقل وصول Prisma إلى مستودعات backoffice ومنافذ المالكين.
- حالة المتطلب: قائم
- الملفات: `backend/src/admin/` (38)، `backend/src/modules/backoffice/infrastructure/` (2)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل. ثمانية ملفات حاقنة `PrismaService` خارج `infrastructure/`.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-04، ARCH-06

### REQ-1235: دين الملكية: catalog (3 سجلات و8 حدوث)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:123 (catalog)، والمرحلة R16 (السطر 195)
- التاريخ: 2026-09-01
- المتطلب: 3/8 يصير 0/0.
- حالة المتطلب: قائم
- الملفات: `backend/src/catalogs/` (6)، `backend/src/modules/catalog/infrastructure/` (5)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 62 وصولًا كلها داخل `catalog/infrastructure/`. ملفان حاقنان.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1236: دين الملكية: collaboration (28 سجلًا و80 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:124 (collaboration)، والمرحلة R14B (السطر 193)
- التاريخ: 2026-09-01
- المتطلب: 28/80 يصير 0/0 بعد R14A.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/collaboration/infrastructure/` (7)
- الاختبار: `backend/test/architecture-r7-collaboration-relocation.test.ts`
- الدليل: A ← R7 `ownership=0/0`، والفحص التقريبي 71 وصولًا كلها في `infrastructure/`. أربعة حاقنة.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1237: دين الملكية: finance (20 سجلًا و48 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:125 (finance)، والمرحلة R13 (السطر 191)
- التاريخ: 2026-09-01
- المتطلب: 20/48 يصير 0/0 مع نطاق نقي ومستودع للمالك.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/infrastructure/` (11)، `backend/src/modules/finance/domain/` (13)
- الاختبار: `backend/test/architecture-r4-planning-finance-boundary.test.ts`
- الدليل: A ← R4 13/13 وملكية صفر، والفحص التقريبي 121 وصولًا كلها في `infrastructure/`. ستة ملفات حاقنة.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1238: دين الملكية: guests (4 سجلات و7 حدوث)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:126 (guests)، والمرحلة R15 (السطر 194)
- التاريخ: 2026-09-01
- المتطلب: 4/7 يصير 0/0.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/guests/infrastructure/` (3)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 46 وصولًا كلها في `infrastructure/`. ملفان حاقنان.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1239: دين الملكية: identity (60 سجلًا و78 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:127 (identity)، والمرحلة R14A (السطر 192)
- التاريخ: 2026-09-01
- المتطلب: 60/78 يصير 0/0 قبل بدء collaboration.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/identity/infrastructure/` (20)
- الاختبار: `backend/test/architecture-r5-identity-relocation.test.ts`
- الدليل: A ← R5 strict وملكية صفر، والفحص التقريبي 172 وصولًا كلها في `infrastructure/`. أربعة عشر ملفًا حاقنًا، وهو أكبر عدد بعد marketplace.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1240: دين الملكية: insights (36 سجلًا و79 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:128 (insights)، والمرحلة R17 (السطر 196)
- التاريخ: 2026-09-01
- المتطلب: 36/79 يصير 0/0 بجعل insights مستهلكًا لمنافذ المالكين.
- حالة المتطلب: قائم
- الملفات: `backend/src/dashboard/` (21)، `backend/src/timeline/` (2)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي لا يجد وصولًا مباشرًا في الجذرين. ثلاثة ملفات حاقنة `PrismaService` (REQ-1168).
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06، ARCH-12

### REQ-1241: دين الملكية: marketplace (78 سجلًا و161 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:129 (marketplace)، والمرحلة R16 (السطر 195)
- التاريخ: 2026-09-01
- المتطلب: 78/161 يصير 0/0.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/marketplace/infrastructure/` (20)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 331 وصولًا كلها في `infrastructure/`. ثلاثة عشر ملفًا حاقنًا، وهو الأكبر.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1242: دين الملكية: media (سجل واحد وحدوث واحد)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:130 (media)، والمرحلة R16 (السطر 195)
- التاريخ: 2026-09-01
- المتطلب: 1/1 يصير 0/0.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/media/infrastructure/` (1)، `backend/src/media/` (7)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 20 وصولًا كلها في `media/infrastructure/`، وصفر ملف حاقن `PrismaService` خارجها.
- الحكم: يعمل ومثبت
- المرحلة: P-ARCH

### REQ-1243: دين الملكية: messaging (28 سجلًا و39 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:131 (messaging)، والمرحلة R16 (السطر 195)
- التاريخ: 2026-09-01
- المتطلب: 28/39 يصير 0/0، ومنه قراءة المقبس للجلسة عبر منفذ الهوية.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/messaging/infrastructure/` (7)، `backend/src/conversations/conversations.gateway.ts:69`
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 48 وصولًا كلها في `infrastructure/`. والمقبس يحقن منفذ الجلسة (REQ-1179). ملف واحد حاقن.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1244: دين الملكية: notifications (30 سجلًا و79 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:132 (notifications)، والمرحلة R16 (السطر 195)
- التاريخ: 2026-09-01
- المتطلب: 30/79 يصير 0/0، ومنه مسح التذكيرات عبر منافذ tasks وfinance.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/notifications/infrastructure/` (6)، `backend/src/notifications/notifications.service.ts:949-953`
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 60 وصولًا كلها في `infrastructure/`. والمسح يقرأ المهام عبر `this.tasks.listDueTasks` (السطر 950) لا عبر `weddingTask` مباشرة. ملف واحد حاقن.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1245: دين الملكية: planning (24 سجلًا و37 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:133 (planning)، والمرحلة R13 (السطر 191)
- التاريخ: 2026-09-01
- المتطلب: 24/37 يصير 0/0.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/planning/infrastructure/` (4)، `backend/src/wedding-plans/` (8)
- الاختبار: `backend/test/architecture-r4-planning-finance-boundary.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 34 وصولًا كلها في `infrastructure/`. ثلاثة ملفات حاقنة.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1246: دين الملكية: tasks (6 سجلات و12 حدوثًا)
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:134 (tasks)، والمرحلة R15 (السطر 194)
- التاريخ: 2026-09-01
- المتطلب: 6/12 يصير 0/0.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/tasks/infrastructure/` (2)، `backend/src/tasks/` (11)
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← 0 سجل، والفحص التقريبي 39 وصولًا كلها في `tasks/infrastructure/`. ملف واحد حاقن.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-06

### REQ-1247: قواعد التقاعد الثماني
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:166-177 (Retirement Rules)
- التاريخ: 2026-09-01
- المتطلب: كل خطة ملكية: (1) تسمي السجلات والحدوث قبل التعديل، (2) تضيف تغطية RED، (3) تمرر الوصول الأجنبي بعقد المالك العام، (4) تنقل Prisma إلى `infrastructure/` المالك، (5) تحذف مدخلات الأساس المعتمدة فقط ولا تعيد توليده، (6) تتوقف عند إضافة غريبة أو زيادة عدد أو غموض ماسح، (7) تحفظ المعاملة والقفل والأخطاء والمسارات والعربية، (8) تعيد حساب الإسقاطين بعد الطرح الدقيق.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم؛ والأساس حُذف كله (ملكية 0/0)، فالقاعدتان (5) و(8) انتهى محلهما، لكن لا قرار يقول ذلك
- الملفات: `backend/architecture/` (14 ملفًا، ولا أساس)، `backend/scripts/architecture/ownership-scan.cjs`
- الاختبار: `backend/test/architecture-ownership.test.ts`
- الدليل: A ← ملكية 0/0 بلا أساس. القواعد (1) و(2) و(6) سلوك تخطيط لا كود، وخطط R13 إلى R17 لم تُوجد في المستودع (`git ls-files docs/superpowers/plans` يعيد أربع خطط فقط: R5 وبوابة R5 الأمنية وR8 وخطة 2026-11-11)، ولم أتحقق منها.
- الحكم: لم يُتحقق منه
- المرحلة: P-ARCH

### REQ-1248: قواعد التوقف الدائم الثماني
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:216-229 (Permanent Stop Rules)
- التاريخ: 2026-09-01
- المتطلب: التوقف فورًا عند: انحراف هوية المستودع أو حفظ الأساس أو تجزئة المواصفة، ومسار خارج سياج المرحلة، وأساس يزيد أو يُعاد توليده، وتغيير في المسارات أو المخطط أو الأخطاء أو الصلاحيات أو المعاملات أو العربية بلا اعتماد، واختبار يُضعَف أو يُتجاوز أو يُحذف، وتنفيذ مرحلة قبل اعتماد تصميمها، وفشل بوابة تشغيل، وتقرير يخلط الإثبات المحلي بالرفع والدمج والنشر.
- حالة المتطلب: غير واضح
- عدّله: لا قرار برقم. AGENTS.md (قسم Git وقسم Done means) قواعد عمل لا قرار، وسطر الـworktree فيه مؤرخ بقول رشاد 2026-11-30 وحده؛ وقرارات الإغلاق في `docs/closure/` لم أجد فيها رقمًا يعدّل هذه القواعد
- الملفات: `AGENTS.md:21-27,48-54`، `backend/scripts/architecture/repository-identity.cjs`
- الاختبار: `backend/test/architecture-governance-portability.test.ts`
- الدليل: التوقف على انحراف هوية المستودع مفروض بـ`repository-identity.cjs`. لكن المواصفة حُذفت ولم يفشل شيء (NEW-10)، وتعديل التوقعات في الاختبارات حصل (ARCH-03)، وARCH-08: ملفات الفحص تثبت أرقامها وتجزئاتها عن نفسها.
- الحكم: جزئي
- المرحلة: P-ARCH
- مرتبط بالسجل: ARCH-03، ARCH-08، NEW-10

### REQ-1249: تعريف الإنجاز النهائي في R20
- الجزء: التصميم المتبقي
- المصدر: sources/2026-09-01-remaining-target-design.txt:231-254 (Final R20 Definition Of Done)
- التاريخ: 2026-09-01
- المتطلب: لا تُستعمل عبارة «الهدف المعماري مكتمل» إلا بعد تشغيل واحد جديد يثبت: dependency-cruiser صارمًا بلا ملف مخالفات، وملكية 0/0 بلا أساس، واستيراد كل السياقات الثلاثة عشر من العقود العامة، ووصول Prisma للمالك وحده، ونطاق مالي نقي، ورسمًا بلا دورات وforwardRef وGlobal صفرًا، ومخططًا وترحيلات بلا تغيير مع إثبات تكافؤ، وفحص الخادم والبناء والاختبارات الكاملة والدخان، وتحليل الجوال والاختبارات والحدود والرحلات الحقيقية، وفحوص اللوحة، وثبات عقود المسارات، وdocs-sync وdocs-verify وgit diff --check، ومراجعات مستقلة، وتقريرًا يميز الإنجاز المحلي.
- حالة المتطلب: قائم
- الملفات: `backend/package.json:98-106` (سكريبتات `architecture:*`)، `scripts/gates.mjs`
- الاختبار: `node scripts/gates.mjs --full --strict`
- الدليل: شغّلت بنود الفحص المعمارية (A: خرج 0) وdocs-sync (OK) وحدود الجوال واللوحة (ناجحتان) واختبارات اللوحة (304). لم تُشغَّل: اختبارات الخادم الكاملة والدخان، واختبارات الجوال و`flutter analyze` والرحلات الحقيقية، وفحص `git diff --check`. و`docs-verify` يعيد DRIFT بسبب ملفات المرحلة صفر غير المحفوظة (حالة مؤقتة)، والنطاق المالي ليس خدمة ملتزمة بالبنية الكاملة (REQ-1174)، فالتعريف غير محقق.
- الحكم: جزئي
- المرحلة: P-RELEASE
- مرتبط بالسجل: ARCH-01

## أسئلة Q التي لها بند في السجل

القسمة في `docs/closure/evidence/spec-fate-maps/q-split.txt`: كل ذكر لـ`Q-n` في `docs/project/DECISIONS.md` داخل صفوف D100 فما بعد (D112 فيه Q-1 إلى Q-27 عدا Q-15، وD124 وD126 وD127 وD128 وD129 وD134 وD135 فيها الباقي)، فلا سؤال خارجها لتغطيه هذه المهمة بالقاعدة المكتوبة. ومع ذلك للأسئلة السبعة التي لها بنود في السجل بمعرّفها بندٌ قصير يشير إلى بند السجل، بحكم السجل لا بفحص جديد. وQ-53 إلى Q-74 داخل D127 وتأخذها المهمة 12ب، وكذلك بقية Q-1 إلى Q-27 داخل D112.

### REQ-1250: Q-7، سعر العرض لمن يقرأ المال فقط
- الجزء: الأسئلة
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-7)، وdocs/archive/DESIGN_STATUS.md:180
- التاريخ: 2026-11-12
- المتطلب: طلب العرض التابع لخطة يحمل ماله (الميزانية ومبالغ العرض) لمن يقرأ مال الخطة وحده.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/marketplace-contributor-quote-scope.ts:82-89`
- الاختبار: `backend/test/marketplace-my-quote-authorization.test.ts`
- الدليل: بند السجل Q-7 (`أُصلحت ولم يكتمل التحقق`، مع خطأ مزروع أُفشل به الاختبار). لم يُعَد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-TEST
- مرتبط بالسجل: Q-7

### REQ-1251: Q-10، إفصاح ظاهر قبل إذن جهات الاتصال
- الجزء: الأسئلة
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-10)، وdocs/archive/DESIGN_STATUS.md:182
- التاريخ: 2026-11-12
- المتطلب: تظهر للمستخدم رسالة إفصاح قبل طلب إذن جهات الاتصال.
- حالة المتطلب: قائم
- الملفات: `mobile/test/core/contacts/contacts_disclosure_test.dart`، `docs/project/PLAY_DATA_SAFETY.md`
- الاختبار: `mobile/test/core/contacts/contacts_disclosure_test.dart`
- الدليل: بند السجل Q-10 (`أُصلحت ولم يكتمل التحقق`). لم يُعَد فحصه هنا، ولم يُشغَّل الجوال.
- الحكم: جزئي
- المرحلة: P-MOB
- مرتبط بالسجل: Q-10

### REQ-1252: Q-11، فك ربط التنبيهات مع إلغاء الجلسات
- الجزء: الأسئلة
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-11)، وdocs/archive/DESIGN_STATUS.md:178
- التاريخ: 2026-11-12
- المتطلب: الخادم يفك ربط تنبيهات الجهاز عند إلغاء جلسته.
- حالة المتطلب: قائم
- الملفات: `backend/src/platform/outbox/outbox.dispatcher.ts:102-112`
- الاختبار: `backend/test/outbox-logic.test.ts`، `backend/test/push-notifications.test.ts`
- الدليل: بند السجل Q-11 (`أُصلحت ولم يكتمل التحقق`). لم يُعَد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-TEST
- مرتبط بالسجل: Q-11

### REQ-1253: Q-21، الخطة المؤرشفة يقرؤها صاحبها
- الجزء: الأسئلة
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-21)، وdocs/archive/DESIGN_STATUS.md:170
- التاريخ: 2026-11-12
- المتطلب: صاحب الخطة المؤرشفة يقرؤها، والكتابة محجوبة.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/collaboration/public/collaboration-permission.port.ts:159-167` (`planWriteRights`)، `mobile/lib/features/finance/providers/finance_provider.dart:120`
- الاختبار: ما في بند السجل Q-21
- الدليل: بند السجل Q-21 (`أُصلحت جزئيًا`). لم يُعَد فحصه هنا.
- الحكم: جزئي
- المرحلة: P-DEC
- مرتبط بالسجل: Q-21

### REQ-1254: Q-27، المهر وبند «المهر» وما له اتفاقات
- الجزء: الأسئلة
- المصدر: docs/project/DECISIONS.md:116 (D112، Q-27)، وdocs/archive/DESIGN_STATUS.md:159
- التاريخ: 2026-11-12
- المتطلب: المهر بند معروف؛ وبند «المهر» الذي له اتفاقات يُرفض حذفه أو تعديله بسببها.
- حالة المتطلب: قائم
- الملفات: `backend/src/modules/finance/infrastructure/mahr.repository.ts:192-202` (`mahrKeptItemAgreements`)، `backend/scripts/smoke/mahr-smoke.js`
- الاختبار: `backend/scripts/smoke/mahr-smoke.js`
- الدليل: بند السجل Q-27 (`أُصلحت وتحقق إصلاحها`). لم يُعَد فحصه هنا، فلا أكتب «يعمل ومثبت» بلا أمر شغّلته اليوم.
- الحكم: لم يُتحقق منه
- المرحلة: P-MONEY
- مرتبط بالسجل: Q-27

### REQ-1255: Q-57، رقم العروسة يروح للمزود افتراضيًا مع طلب العرض
- الجزء: الأسئلة
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-57)، وdocs/archive/DESIGN_STATUS.md:134
- التاريخ: 2026-11-25
- المتطلب: رقم العروسة يُرسل للمزود افتراضيًا مع طلب العرض، مع خيار.
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/marketplace/screens/quote_request_screen.dart:76-82`
- الاختبار: `mobile/test/features/marketplace/quote_request_screen_test.dart:132-170`
- الدليل: بند السجل Q-57 (`أُصلحت وتحقق إصلاحها`). لم يُعَد فحصه هنا، فلا أكتب «يعمل ومثبت» بلا أمر شغّلته اليوم.
- الحكم: لم يُتحقق منه
- المرحلة: P-MOB
- مرتبط بالسجل: Q-57

### REQ-1256: Q-65، المساعد بلا صلاحية مال لا يطلب حجزًا من مزود
- الجزء: الأسئلة
- المصدر: docs/project/DECISIONS.md:100 (D127، Q-65)، وdocs/archive/DESIGN_STATUS.md:142
- التاريخ: 2026-11-25
- المتطلب: مساعد الخطة بلا صلاحية مال لا يطلب حجزًا من مزود، وبطاقة دعوته لا تعد بغير طلب العروض.
- حالة المتطلب: قائم
- الملفات: `backend/src/marketplace/bookings.service.ts:190-198`
- الاختبار: `backend/test/bookings-service.test.ts:349`
- الدليل: بند السجل Q-65 (`أُصلحت وتحقق إصلاحها`). لم يُعَد فحصه هنا، فلا أكتب «يعمل ومثبت» بلا أمر شغّلته اليوم.
- الحكم: لم يُتحقق منه
- المرحلة: P-MONEY
- مرتبط بالسجل: Q-65

## دراسة الفكرة: اقتراحات ناقصة أُضيفت بعد فحص الشمول

أضافها فحص `evidence/spec-fate-maps/study-coverage.md`: اقتراحات لم يذكر مصدرها أي بند سابق.

### REQ-1257: المنافسة: التمايز بالمال والمهام لا بدليل الأعراس
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:29-40، :310 (القسمان 4 و15)
- التاريخ: 2026-10-22
- المتطلب: المنافسون أربعة أنماط (أدلة الأعراس وصفحات فيسبوك وواتساب ومنسقو الحفلات والجداول)، فالتمايز بالعمق المالي والشفافية لا بدليل آخر.
- التصنيف: معتمد
- حالة المتطلب: قائم
- الملفات: `mobile/lib/features/finance/`، `backend/src/modules/finance/`
- الاختبار: لا اختبار؛ التمركز ليس سلوكًا
- الدليل: التمركز المالي أولًا مقرر في REQ-1101، وقرار تفصيله في السجل. لا يوجد ما يشغَّل هنا.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC

### REQ-1258: المخاطر الثلاثة: ثقة الدفع والتنظيم المالي واكتساب المستخدمين
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:311، :316، :317 (القسم 15)
- التاريخ: 2026-10-22
- المتطلب: لا دفع في البداية بل طلب عروض وتأكيد من المزود (ثقة الدفع)، ولا إمساك أموال ولا تقسيط إلا عبر شريك مرخص (التنظيم)، ويكون الموردون قناة التوزيع (الاكتساب).
- التصنيف: معتمد
- حالة المتطلب: قائم
- ملاحظة: صف «قانوني» في `docs/project/DECISIONS.md:15` (لا دفع ولا محفظة ولا تمويل، وشريك مرخص) يؤكد الشطرين الأولين ولا يعدّلهما، وهو صف بلا رقم قرار ولا تاريخ؛ ولا قرار في السجل لقناة التوزيع
- الملفات: `backend/src/marketplace/bookings.service.ts`، `backend/src/modules/marketplace/public/quote-read.port.ts`
- الاختبار: `backend/test/bookings-service.test.ts`
- الدليل: الشطر الأول والثاني مغطيان في REQ-1119 وREQ-1120 (يعمل ومثبت). الشطر الثالث (الموردون قناة توزيع) لا قرار له في `DECISIONS.md` ولا سلوك في الكود وجدته (بحث «قناة» و«توزيع» في الصفوف)، فلم يتحقق.
- الحكم: جزئي
- المرحلة: P-DEC

### REQ-1259: حجم السوق: منهجية TAM وSAM وSOM من بيانات قابلة للقياس
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:216-230 (القسم 11)
- التاريخ: 2026-10-22
- المتطلب: لا يبنى التقدير على رقم زيجات غير موثق، بل على عدد الموردين وطلبات العروض ومتوسط إنفاق الفئات والمستخدمين النشطين.
- التصنيف: مستقبلي
- حالة المتطلب: غير واضح
- الملفات: `backend/src/admin/admin-success-report.ts`
- الاختبار: `backend/test/admin-success-report.test.ts`
- الدليل: لا قرار ولا كود لحساب TAM وSAM وSOM. وتقرير النجاح في الإدارة (REQ-1138) يعدّ بعض المقاييس الموصوفة (طلبات العروض والمستخدمون النشطون) دون ربطها بالمنهجية.
- الحكم: لم يُتحقق منه
- المرحلة: P-DEC

### REQ-1260: خريطة الطريق، الشهران الخامس والسادس: السوق
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:384-391 (القسم 18)
- التاريخ: 2026-10-22
- المتطلب: في الشهرين 5 و6: باقات موردين وعروض وتقييمات ولوحة للمورد.
- التصنيف: معتمد
- حالة المتطلب: قائم
- الملفات: `backend/prisma/schema/marketplace.prisma` (`ProviderPackage` و`QuoteOffer` و`ProviderReview`)، `backend/src/provider-dashboard/`، `mobile/lib/features/provider_portal/`
- الاختبار: `backend/test/quote-offer-review-fixes.test.ts`، `backend/test/provider-lifecycle-review-fixes.test.ts`، `backend/test/provider-portfolio.test.ts`، `backend/test/bookings-service.test.ts`
- الدليل: `cd backend && node --test --test-concurrency=1 -r ts-node/register test/quote-offer-review-fixes.test.ts test/provider-lifecycle-review-fixes.test.ts test/provider-portfolio.test.ts test/bookings-service.test.ts` ← tests 56، pass 56، fail 0، exit 0 (2026-11-30).
- الحكم: يعمل ومثبت
- المرحلة: P-UX

### REQ-1261: لا يبدأ المنتج إقراضًا أو تقسيطًا: تتبع مصاريف أولًا
- الجزء: الدراسة
- المصدر: sources/wedding-study.txt:13-19 (القسم 2)
- التاريخ: 2026-10-22
- المتطلب: الاقتصاد نقدي والشمول المالي ضعيف، فتكون البداية تتبع مصاريف وخطة ميزانية وتذكير دفعات وسوق خدمات موثوقًا، ثم تُدرس الشراكة المرخصة بعد إثبات الطلب.
- التصنيف: ساقط بقرار
- حالة المتطلب: قائم
- ملاحظة: صف «قانوني» في `docs/project/DECISIONS.md:15` (لا تمويل) يؤكد المتطلب ولا يعدّله، وهو صف بلا رقم قرار ولا تاريخ
- الملفات: `backend/src/modules/finance/domain/payment-schedule-policy.ts`، `mobile/lib/features/finance/`
- الاختبار: `backend/test/b5-review-money.test.ts`
- الدليل: الجزء المحظور (إقراض وتقسيط) مغطى في REQ-1119 (لا مكتبة دفع ولا نموذج محفظة). والمطلوب إثباته: أن الأربعة المقترحة موجودة (تتبع المصاريف وخطة الميزانية وتذكير الدفعات وسوق الخدمات) مثبت بوجود الوحدات (`finance` و`notifications` و`marketplace`) لا بتشغيل رحلة.
- الحكم: جزئي
- المرحلة: P-DEC
