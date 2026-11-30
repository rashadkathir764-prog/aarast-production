# المعمارية

بنود تقرير وكيل ARCH، وبند TEST الخاص بتثبيتات المعمارية.

### ARCH-01: Backend file fate map not executed and made permanent
- الجزء: المعمارية
- الخطورة: عالية
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 21)، evidence/ARCH-01/
- الملفات: `backend/src/{admin,budget-categories,catalogs,conversations,dashboard,guests,marketplace,media,money,notifications,onboarding,provider-dashboard,push,tasks,timeline,wedding-costs,wedding-plans}`، `ARCHITECTURE.md:25`، `backend/.dependency-cruiser.cjs:3-17`
- السبب الجذري: خريطة مصير الملفات في المواصفة (حل المجلدات القديمة وتقسيم الملفات الكبرى وإعادة كتابتها) صنّفها وكيل في خطة 09-16 «الفئة C، سُجّلت ولم تُنفذ» دون اعتماد من المالك. ثم حوّل `c1f67bd88` جملة «During migration, a context is the union of its legacy roots…» المؤقتة إلى قانون دائم «A context is the union of its root folder and `src/modules/<context>`». والفحوص تعرّف كل سياق باتحاد جذره القديم مع وحدته، فلا شيء يمنع جذرًا قديمًا من النمو.
- الحل الجذري: يقرر المالك (ق-1): إكمال خريطة المصير جذرًا جذرًا، أو اعتماد الجذور القديمة بسطر في `DECISIONS.md`. وفي الحالتين يُضاف فحص يرفض أي ملف جديد في جذر قديم.
- الدليل: أُعيد القياس في 2026-11-30 على 05b3ca83c (`evidence/ARCH-01/measure.txt`): 17 جذرًا قديمًا فيها 228 ملفًا و46,582 سطرًا (كانت 141 ملفًا عند الإغلاق a9815a1f2)، مقابل 361 ملفًا و44,532 سطرًا في `backend/src/modules`. و24 من 33 متحكمًا تجاريًا في الجذور القديمة (35 متحكمًا، منها 2 في platform). ولا مجلد `application/` واحد. والملفات الكبرى كبرت منذ الإغلاق: `auth.service.ts` من 2491 إلى 3625، و`wedding-costs.service.ts` من 1967 إلى 2655، و`provider-dashboard.service.ts` من 1661 إلى 2466، و`notifications.service.ts` من 1981 إلى 2324. أما `sharing.service.ts` فصغر من 3100 إلى 2865 ولم يُقسم. و`ARCHITECTURE.md:25` يحمل جملة الاتحاد الدائمة، و`git show c1f67bd88 -- ARCHITECTURE.md` يُظهر حذف «During migration». خطأ مزروع (`evidence/ARCH-01/planted-legacy-root-file/`): ملف جديد `backend/src/tasks/planted-legacy-root-file.ts` ← الخطوات الاثنتا عشرة كلها exit 0. ومع الأخطاء المزروعة الأخرى التي نجحت، في تشغيل مجمّع (`evidence/NEW-07/combined-passing-plants/`): `npm run -s check` exit 0، و`npm run -s architecture` exit 0، و`node --test` على 25 ملف `test/architecture-*.test.ts` مع `legacy-finance-removal.test.ts` و`prisma-r2-manifest.test.ts` (دفعة واحدة) ← tests 765، pass 737، fail 1، skipped 27. وفي هذا التشغيل فشل اختبار واحد من اختبارات R12B، وفشله غير مصنَّف ويتتبعه NEW-402 (تفصيله هناك)، فلا يُحسب «المجمّع نجح» دليلًا نظيفًا هنا (`evidence/ARCH-01/NOTE-combined-run.txt`).
- إثبات الإغلاق: الملف المزروع `backend/src/tasks/x.ts` يُفشل `npm run architecture`، وعدد ملفات كل جذر قديم (`git ls-files backend/src/<root>`) لا يزيد بين حفظين.
- المرحلة: P-DEC P-ARCH
- معيار القبول: سطر قرار في `DECISIONS.md` يحسم ق-1، وفحص يرفض أي ملف جديد في أي من الجذور السبعة عشر، ويثبته الخطأ المزروع نفسه.
- القرار: ق-1: هل تُكمل خريطة مصير ملفات الخادم (حل الجذور السبعة عشر وتقسيم الملفات الكبرى) أم تُعتمد الجذور القديمة جزءًا دائمًا من السياقات؟
- حالة الوكيل: broken
- خطورة الوكيل: high

### ARCH-02: Authority trail destroyed; no owner approval for departures
- الجزء: المعمارية
- الخطورة: عالية
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 22)، evidence/ARCH-02/
- الملفات: `93d662ad8`، `a2e3a8514`، `c1f67bd88`، `docs/project/DECISIONS.md`، `docs/superpowers/specs/2026-08-04-modular-monolith-architecture-design.md` (محذوف)
- السبب الجذري: الوكلاء صنّفوا الانحرافات عن المواصفة بأنفسهم («الفئة C»، و«R3…all owner-approved» بلا اقتباس من المالك)، ثم حُذفت المواصفة وسجل الانحرافات في حفظين لم تذكر رسالتاهما الحذف.
- الحل الجذري: تُعاد المواصفة بنصها إلى المستودع مرجعًا معتمدًا، ومعها ملحق مؤرخ بالانحرافات، ولكل انحراف سطر في `DECISIONS.md` باعتماد صريح من رشاد أو برجوع عنه (ق-2).
- الدليل: أُعيد التحقق في 2026-11-30 من git على 05b3ca83c (`evidence/ARCH-02/measure.txt`). الحفظ 93d662ad8 (2026-11-01) رسالته عن منتقي شهر العرس، وقد حذف 871 ملفًا وعدّل 5، ومن المحذوف المواصفة. والرسالة لا تذكر أي حذف (بحث عن spec وsuperpowers وdelete وremov فيها: 0). وسجل الملف في git إضافة (d9e2191d0، 2026-09-13) ثم حذف (93d662ad8) فقط، فلم تُعدَّل قط، مع أنها تشترط «deviations require updating this spec first, in the same change» (`sources/2026-08-04-modular-monolith-architecture-design.txt:644`). والحفظ a2e3a8514 أضاف إلى `DECISIONS.md` جدولًا من 15 صفًا، 14 منها «Accepted» وواحد «Recorded». ثم أزال c1f67bd88 (2026-11-01، «keep only the present») كل «Accepted» من `DECISIONS.md` (من 240 إلى 0). وعلى 05b3ca83c المواصفة غائبة، و`DECISIONS.md` بلا أي سطر انحراف معماري (بحث عن accepted وmodular وmonolith وfate map وdeviation: 0). نسخة حرفية من المواصفة محفوظة الآن في `docs/closure/sources/` على فرع المرحلة وحده، مصدرًا للتحقق لا مرجعًا معتمدًا. ونجاح `npm run architecture` على 05b3ca83c دونها يثبت أن لا فحص يعتمد عليها (انظر NEW-10).
- إثبات الإغلاق: `git show HEAD:<مسار المواصفة المستعادة>` ينجح، وبحث في `DECISIONS.md` يجد سطرًا باعتماد رشاد أو برجوع لكل انحراف في الملحق.
- المرحلة: P-DEC P-ARCH
- معيار القبول: المواصفة مستعادة بنصها ومعها ملحق الانحرافات، ولكل انحراف سطر قرار باعتماد صريح أو رجوع موثق.
- القرار: ق-2: اعتماد التعديلات A1 إلى A8 على المواصفة أو الرجوع عنها، واحدًا واحدًا، بسطر لكل منها.
- حالة الوكيل: broken
- خطورة الوكيل: high

### ARCH-03: Test-change policy breached
- الجزء: المعمارية
- الخطورة: عالية
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 23)، evidence/ARCH-03/
- الملفات: القائمة الكاملة `docs/closure/evidence/ARCH-03/rederived-behavior.txt`، وقائمة التدقيق الأصلية `docs/closure/evidence/ARCH-03/audit-list-2026-11-29.txt`
- السبب الجذري: البند 9 في R11 خفّف القاعدة إلى «لا تُضعَف»، ثم قال تقرير الإغلاق إن تثبيتات شكل الاستعلام «أُعيد توجيهها بسبب». فأُعيدت كتابة توقعات الاختبارات مع الكود نفسه، ومثال F4 (ثغرة TOCTOU من تحويل الربط إلى قراءات منافذ) يبين أن المرجع تحرك مع الكود.
- الحل الجذري: تصنيف كل تعديل إلى تابع لقرار أو تحويل مسار أو غير مبرر (ق-3)، وإعادة غير المبرر إلى توقعه الأصلي، وحارس K2: تعديل سطر توكيد في اختبار قائم يحتاج رقم قرار في الحفظ.
- الدليل: أُعيد الاشتقاق في 2026-11-30 من git على 05b3ca83c، بسكربت مستقل كُتب لهذا التحقق (`evidence/ARCH-03/testchanges.mjs`؛ سكربت التدقيق الأصلي لم يُحفظ): `node testchanges.mjs D:/projects/aarast 05b3ca83c 2026-08-11 2026-09-24` ← 293 زوجًا (حفظ × ملف). وبعد استبعاد تثبيتات المعمارية وprisma-r2، كما فعل التدقيق: 100 زوج في 68 ملفًا عبر 47 حفظًا، فيها 538 سطر توكيد متغيرًا. وقائمة التدقيق الأصلية (86 زوجًا، 42 حفظًا، 58 ملفًا، 401 سطر؛ نسختها مطابقة بالبايت) موجودة كلها في الاشتقاق الجديد: المشترك 86، والناقص 0، والزائد 14 (سبعة اختبارات جوال في 25362b32554e، وملفات المساعدة `backend/test/support/*.ts`، وأربعة أخرى)، و80 من الـ86 بالعدد نفسه للسطور. فالعدد 86 يُعاد إنتاجه حدًا أدنى، والعدد الدقيق يتبع قائمة الكلمات (100 بهذه القائمة). ومثال مقروء بالكامل: fd0b28611 (2026-09-17) يعيد كتابة الاستعلام المتوقع في `marketplace-my-quote-authorization.test.ts` من `weddingPlan: { is: … }` إلى `weddingPlanId: { in: ownedPlanIds }` مع تجهيزات جديدة. والمواصفة تقول: «Any change to an assertion, fixture, setup, or expected value is a stop signal» (`sources/2026-08-04-modular-monolith-architecture-design.txt:101-102`). التصنيف نفسه (مبرر أو لا) عمل مرحلة لاحقة ولم يُجرَ هنا.
- إثبات الإغلاق: سكربت فوق `git diff <base>...HEAD -- backend/test backend/scripts/smoke mobile/test admin-web/src` يفشل على تعديل سطر توكيد بلا رقم قرار، ولكل زوج في `rederived-behavior.txt` تصنيف مكتوب.
- المرحلة: P-TEST
- معيار القبول: لكل تعديل من الـ100 تصنيف مكتوب، وغير المبرر أُعيد إلى توقعه أو عُرض على المالك، وحارس K2 يعمل في `--quick` ويفشل على تعديل مزروع.
- القرار: ق-3: اعتماد طريقة تصنيف التعديلات، وأن يُعاد غير المبرر إلى توقعه الأصلي ويُعرض الفشل الناتج على المالك.
- حالة الوكيل: broken
- خطورة الوكيل: high

### ARCH-04: Ownership gate can report green while a foreign read happens: a client typed `any`, or with a hand-written structural type, is not detected
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 24)، evidence/ARCH-04/
- الملفات: `backend/scripts/architecture/ownership-scan.cjs:346-390` (`typeIsGeneratedPrismaRoot` في 346، و`delegateModelForExpression` في 377)، `backend/test/architecture-ownership.test.ts`
- السبب الجذري: الكشف يعتمد على أصل النوع وحده: `typeIsGeneratedPrismaRoot` يعيد false لنوع any أو unknown، و`delegateModelForExpression` يحتاج رموز Prisma المولّدة. وكل مستهلك يحقن `PrismaService` (ARCH-06)، ولا ESLint في الخادم يمنع `any`.
- الحل الجذري: يفشل الفحص مغلقًا حين يُستدعى عضو باسم مفوّض (`delegateModels`) على مستقبِل any أو unknown أو غير مولّد، مع قاعدتي lint `no-explicit-any` و`no-unsafe-member-access` للخادم، واختبار سالب لكل حالة.
- الدليل: خطأ مزروع في 2026-11-30 على 05b3ca83c (`evidence/ARCH-04/`): ملف في `src/dashboard` (سياق insights) يقرأ `weddingPlan` الذي تملكه planning عبر `const db: any = prisma` ← `architecture:ownership` يقول «ownership check passed (0 records)»، والخطوات الاثنتا عشرة كلها exit 0. ومثله بنوع مكتوب باليد (`prisma as unknown as PlanReader`) ← 0 records وكل الخطوات exit 0. والملفان يُترجمان: `npm run -s check` exit 0 في التشغيل المجمّع. أما الضابط، أي القراءة نفسها بالعميل المكتوب النوع، فيعطي «ownership violation [foreign-model]: backend/src/dashboard/planted-typed-client.ts count=1» ويخرج بـ1. ولا اختبار سالب لهذه الحالة في `architecture-ownership.test.ts` (47 اختبارًا، لا شيء فيها عن عميل any أو نوع مكتوب باليد). ولا ESLint في الخادم (لا ملف إعداد ولا حزمة eslint في `backend/package.json`). ولا حالة حية اليوم: الاستعمال الوحيد `prisma as any` في `src/platform/idempotency/idempotency-reconcile.cli.ts:257` داخل platform المالك.
- إثبات الإغلاق: الملفان المزروعان (any والنوع المكتوب باليد) يُنتجان سجلًا لكل منهما، و`npm run architecture` يفشل.
- المرحلة: P-TEST
- معيار القبول: اختباران سالبان في `architecture-ownership.test.ts` (عميل any، ونوع مكتوب باليد) يفشلان على الكود الحالي وينجحان بعد الإصلاح.
- حالة الوكيل: broken (latent, proven by reading the code)
- خطورة الوكيل: medium

### ARCH-05: Import law met only in form: `public/` holds business logic and relocated internals
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 25)، evidence/ARCH-05/
- الملفات: `backend/src/modules/*/public` (119 ملفًا، 8,112 سطرًا)، `backend/src/modules/identity/public/user-lifecycle-lock.ts:7`، `backend/src/modules/marketplace/public/provider-review-rating.ts:8`، `backend/src/modules/marketplace/public/featured-placement.ts`، `ARCHITECTURE.md:58`
- السبب الجذري: الفحص يتحقق من المسار لا من نوع العقد، فنُقلت ملفات داخلية إلى `public/` كما هي، فسقطت ديون الاستيراد دون أن يتغير شيء.
- الحل الجذري: يُعرض السلوك عبر رموز المنافذ، مع قاعدة depcruise: لا يستورد `public/` (عدا `*.public-module.ts`) من `../infrastructure` أو `../internal` (P0.4)، ثم نقل المنطق المتبقي (C4).
- الدليل: أُعيد القياس في 2026-11-30 على 05b3ca83c (`evidence/ARCH-05/measure.txt`): في `public/` 119 ملفًا و8,112 سطرًا و114 دالة تشغيلية مصدّرة (المصدر قال 8,075 و112). والحفظ `04d37391c` نقل `wedding-location.ts` و`wedding-cost.presenter.ts` و`provider-access-policy.ts` إلى `public/` بتطابق كامل (R100). وملفان في `public/`، ليسا ملفي وحدة، يستوردان من infrastructure: `user-lifecycle-lock.ts:7` و`provider-review-rating.ts:8`، والبوابة تنجح عليهما اليوم. و`featured-placement.ts` فيه 17 دالة مصدّرة، يستوردها admin (backoffice) وmarketplace وprovider-dashboard. و`ARCHITECTURE.md:58` نفسه يقول «`PublicModule` exports Symbol tokens and public types only». خطأ مزروع (`evidence/ARCH-05/planted-public-imports-infrastructure/`): ملف جديد في `modules/guests/public` يعيد تصدير دالة من `../infrastructure/guest-rsvp.repository`، ويستهلكه ملف في `src/dashboard` ← الخطوات الاثنتا عشرة كلها exit 0.
- إثبات الإغلاق: القاعدة الجديدة تفشل اليوم على `provider-review-rating.ts` و`user-lifecycle-lock.ts` وعلى الخطأ المزروع، وتنجح بعد نقلهما خلف منفذ.
- المرحلة: P-ARCH
- معيار القبول: صفر استيراد من `../infrastructure` أو `../internal` في `modules/*/public` خارج ملفات الوحدات، وقاعدة depcruise تفشل على الخطأ المزروع.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### ARCH-06: Every consumer holds the raw database client
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 26)، evidence/ARCH-06/
- الملفات: `backend/src/marketplace/marketplace.service.ts:128`، `backend/src/modules/catalog/public/catalog-read.port.ts:42`، و58 ملفًا خارج `infrastructure/` وplatform تحقن `PrismaService`
- السبب الجذري: قرار الإغلاق M2 «العميل أو المعاملة أولًا» في كل منفذ، فالمنفذ يأخذ عميل المستدعي حتى للقراءة التي لا معاملة فيها.
- الحل الجذري: المنافذ التي لا معاملة فيها لا تأخذ عميلًا، ويبقى العميل في دوال `*InTransaction` وحدها. ووضع معامل المعاملة نفسه (أولًا أو أخيرًا) هو التعديل A3 في ق-2.
- الدليل: أُعيد القياس في 2026-11-30 على 05b3ca83c (`evidence/ARCH-06/measure.txt`): `marketplace.service.ts:128` فيه `this.catalog.listActiveCities(this.prisma)`، والمنفذ يعلن `listActiveCities(client: Prisma.TransactionClient)` (`catalog-read.port.ts:42`). والرقم 431 الذي عُدّ أول مرة (`raw-client-calls.txt`) حد أعلى: يعدّ كل موضع يمرر `this.prisma` معاملًا لأي دالة، فيدخل فيه التفاف المعاملات (`runSerializableTransaction` و`runRetryableTransaction`) والدوال المحلية وأدوات الإدارة. وأُعيد العد في 2026-11-30 على 05b3ca83c بسكربت يقرأ كل ملف ويصعد من الموضع إلى أقرب قوس فتح غير مغلق ليسمّي الدالة المستدعاة (`evidence/ARCH-06/classify-calls.mjs`، ومخرجه `classify-calls.txt`، أمره `node docs/closure/evidence/ARCH-06/classify-calls.mjs` من `D:\`): 447 موضعًا بعدّ يتجاوز حدود السطر، منها 196 التفاف معاملة (147 `runSerializableTransaction` و49 `runRetryableTransaction`)، و24 دالة من الصنف نفسه (`this.x(this.prisma)`)، و114 دالة محلية أو أداة (أكثرها `runAuthorizedAdminMutation` 20)، و113 استدعاء دالة على عضو محقون (`this.repository` 33، و`this.relations` 17، و`this.users` 13، و`this.catalog` 6، و`this.plans` 6، وغيرها). فالرقم الذي يقابل «استدعاء منفذ يمرر عميل المستدعي» هو 113 حدًا أعلى أيضًا، لأن الأعضاء المحقونة فيها مستودعات ومنافذ معًا ولا يميّز الأمر بينها، فعدد استدعاءات المنافذ وحدها أقل منه أو يساويه وهو غير مقيس (لم يُفرز كل عضو إلى منفذ أو غير منفذ). وحد المعيار نفسه (صفر استدعاء منفذ بعميل المستدعي خارج دوال المعاملة) لا يتأثر بهذا العد. ومرجع المراجع بسطر واحد 273. أما 58 ملفًا خارجهما تحقن `PrismaService`. والمواصفة تقول: «Every port method that must participate in a caller's transaction takes an explicit trailing `tx: Tx` parameter. Port methods without `tx` open their own transaction internally when needed» (`sources/2026-08-04-modular-monolith-architecture-design.txt:188-190`).
- إثبات الإغلاق: بحث لا يجد استدعاء منفذ يمرر `this.prisma` إلا لدوال `*InTransaction`.
- المرحلة: P-ARCH
- معيار القبول: صفر استدعاء منفذ بعميل المستدعي خارج دوال المعاملة، وصفر حقن `PrismaService` خارج infrastructure وplatform، إلا ما يستثنيه قرار.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### ARCH-07: Mobile R9 partly regressed; spec rule (c) never built
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 27)، evidence/ARCH-07/
- الملفات: `mobile/lib` (55 ملفًا فوق 700 سطر)، `scripts/check-mobile-boundaries.mjs:1150-1287`، `mobile/lib/features/guests/screens/guest_list_screen.dart` (موضع الخطأ المزروع)
- السبب الجذري: هدف الحجم في المواصفة لا يفحصه شيء، والقاعدة (c) «قائمة اعتماديات معلنة لكل ميزة» سقطت في R9 دون أثر: سكربت الجوال يقبل استيراد واجهة أي ميزة من أي ميزة ما دام فيه `show`.
- الحل الجذري: قرار من المالك على حد الحجم مع فحص له، وقائمة `allowedFeatureEdges` في سكربت الجوال كما في سكربت لوحة الإدارة.
- الدليل: أُعيد القياس في 2026-11-30 على 05b3ca83c (`evidence/ARCH-07/measure.txt`): 55 ملف Dart فوق 700 سطر، مقابل 28 عند الإغلاق a9815a1f2. والخمسة المذكورة في المصدر: `provider_dashboard_provider.dart` من 615 إلى 1781، و`invite_decision_screen.dart` من 495 إلى 936، و`auth_controller.sign_in.dart` من 330 إلى 851، و`app_router.dart` من 482 إلى 722، و`main.dart` من 721 إلى 964. ولا فحص حجم في سكربت الجوال، ولا `allowedFeatureEdges` فيه (0 موضع)، بينما سكربت الإدارة فيه (6 مواضع)، ولا قائمة اعتماديات للميزات في `ARCHITECTURE.md`. خطأ مزروع (`evidence/ARCH-07/planted-undeclared-feature-edge/`): `import '../../chat/chat_api.dart' show ChatApi;` في شاشة قائمة الضيوف، والضيوف لم تعتمد على المحادثة قط ← `node scripts/check-mobile-boundaries.mjs --strict` يقول «strict R9 mobile boundary check passed» ويخرج بـ0. والضابط، أي الاستيراد نفسه بلا `show`، يفشل بـ1. والأساس دون تغيير يخرج بـ0 (legal=278).
- إثبات الإغلاق: الاستيراد المزروع غير المعلن يُفشل `--strict`، وفحص الحجم يفشل على ملف فوق الحد المعتمد.
- المرحلة: P-MOB
- معيار القبول: قائمة اعتماديات معلنة لكل ميزة يفحصها `--strict` ويثبتها الخطأ المزروع، وحد حجم معتمد يفحصه السكربت.
- القرار: حد حجم ملفات الجوال: المواصفة تقول 700 سطر، و55 ملفًا تتجاوزه اليوم. هل يبقى الحد ويُفحص، أم يُعدَّل؟
- حالة الوكيل: partial
- خطورة الوكيل: medium

### ARCH-08: Gate machinery mostly checks itself and still carries baselines and allowlists
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 28)، evidence/ARCH-08/
- الملفات: `backend/scripts/architecture` (18,289 سطرًا)، `backend/architecture/*.json` (17,118 سطرًا)، `backend/test/architecture-*.test.ts` (24,629 سطرًا)، `admin-web/scripts/admin-boundaries.mjs:11,164-166`، `backend/scripts/architecture/modular-monolith-closure.cjs:106-112`، `backend/scripts/architecture/ports-scan.cjs:32-39`، `scripts/check-mobile-boundaries.mjs:1526`
- السبب الجذري: نظام سلالة البايت للمراحل المغلقة بقي بعد الإغلاق (الدستور L19)، فالفحوص تثبت أرقامًا وتجزئات عن نفسها بدل أن تقرأ الشجرة الحية.
- الحل الجذري: قرار المالك (ق-5) بتقاعد فحوص المراحل المغلقة، مع إبقاء depcruise وownership وports وmobile strict وadmin strict، وحذف حقول تجزئة الذات وقائمة السماح وأنماط الأساس. ويكون ذلك بعد أن يثبت كل خطأ مزروع أنه يُفشل البديل، ويُنقل إليه حارس الجذور المتقاعدة (NEW-401).
- الدليل: أُعيد التحقق في 2026-11-30 على 05b3ca83c (`evidence/ARCH-08/`). الأحجام: 18,289 و17,118 و24,629 سطرًا. سكربت الإدارة يثبت `ADMIN_ROUTES.md` بالتجزئة a1e3ee77… (`admin-boundaries.mjs:11` و166)، والملف الحي تجزئته 6bbbe183…، والسكربت لا يقرأ الملف قط (0 قراءة له)، و`npm run architecture` في admin-web يقول «Admin boundary scan passed» ويخرج بـ0. وبيانات R10 تثبت تجزئة ملفين غائبين عن الشجرة، وبيانات R9 تثبت خمسة غائبة. و`strictOwnershipCounts()` (`modular-monolith-closure.cjs:106-112`) تعيد {0,0} ثابتة، وتستهلكها خمسة فحوص (r7 وr8 وr12a وr12b وr12c). وقائمة السماح `TRANSITIONAL_PLATFORM_BUSINESS_DEBT` (`ports-scan.cjs:32-39`) فيها ست حواف كلها ميتة: أربع بلا استيراد حي، واثنتان مصدرهما محذوف (المصدر قال نصفها). ومع ذلك ما زالت تكتم: خطأ مزروع يضيف الحافة المسموح بها `readiness.service.ts` ← `media/media-storage.service.ts` (`evidence/ARCH-08/planted-allowlisted-platform-edge/`) فيبقى `architecture:ports` على PASS وexit 0، بينما يرفضها depcruise («platform-no-business-contexts») وR3 («inventory-drift»). وسكربت الجوال ما زال يقبل `--write-baseline` و`--check-baseline` (`check-mobile-boundaries.mjs:1526`)، ونقل ملف الأساس (2158 سطرًا) يجعل `--strict` يفشل بـ«mobile boundary configuration error» ويخرج بـ2 (`evidence/ARCH-08/mobile-baseline-missing/`).
- إثبات الإغلاق: `npm run architecture` أقصر زمنًا وأقل أسطرًا، والأخطاء المزروعة الحية في evidence ما زالت تفشل.
- المرحلة: P-ARCH
- معيار القبول: لا قائمة سماح ولا ملف أساس ولا تجزئة لوثيقة لا تُقرأ، وكل خطأ مزروع في `evidence/ARCH-0*` و`evidence/NEW-0*` يُفشل الفحوص الباقية.
- القرار: ق-5: تقاعد فحوص المراحل القديمة (r1، وr3 إلى r8، وr12a إلى r12c، وclosure) في الحفظ الذي تنجح فيه بدائلها.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### ARCH-09: Ports renamed, regrouped, too wide, and keep dead members
- الجزء: المعمارية
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 29)، evidence/ARCH-09/
- الملفات: `backend/src/modules/*/public/*.port.ts` (41 ملفًا)، `backend/src/modules/collaboration/public/collaboration-permission.port.ts:94,178,283`
- السبب الجذري: تصنيف «إعادة تسمية فقط» من الفئة C، صنّفه الوكيل بنفسه.
- الحل الجذري: تسجيل خريطة الأسماء في `DECISIONS.md` (A8 في ق-2)، وحذف الأعضاء الميتة، ونقل قواعد كتابة الخطة إلى planning.
- الدليل: أُعيد القياس في 2026-11-30 على 05b3ca83c (`evidence/ARCH-09/measure.txt`): 41 ملف منفذ. والأسماء الأربعة من المواصفة غائبة (0 ملف لكل منها): `SessionAssertPort` و`PermissionLockPort` و`NotificationWriterPort` و`AccountErasurePort`. و`livePlanAuthorizationWhere` معرّف في `collaboration-permission.port.ts:94` وعضو في المنفذ في 283، ولا يستدعيه كود إنتاج خارج collaboration نفسها: كل مواضعه في `permission.service.ts` الذي ينفذ المنفذ، والباقي في الاختبارات. وواجهة `CollaborationPermissionPort` فيها 38 عضوًا بعدّ السطور (المصدر قال نحو 45). و`assertWeddingPlanWritable`، وهي قاعدة كتابة الخطة، في collaboration public (السطر 178) لا في planning.
- إثبات الإغلاق: `architecture:ports` مع فحص للأعضاء غير المستعملة يفشل اليوم على `livePlanAuthorizationWhere`.
- المرحلة: P-ARCH
- معيار القبول: صفر عضو منفذ بلا مستهلك إنتاجي، وخريطة أسماء المنافذ مقابل أسماء المواصفة في سطر قرار.
- حالة الوكيل: partial
- خطورة الوكيل: low

### ARCH-10: Admin text search builds an unbounded `IN` list
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/arch.txt (السطر 30)، evidence/ARCH-10/
- الملفات: `backend/src/modules/identity/infrastructure/identity-admin.service.ts:165-180,264-275`، `backend/src/admin/admin.service.ts:1132`، `backend/src/modules/marketplace/infrastructure/marketplace-admin.repository.ts:296,814`
- السبب الجذري: استُبدل الربط بين الجداول بقوائم معرّفات تنقل بين السياقات، دون سقف لطولها.
- الحل الجذري: سقف للنتيجة، أو يأخذ منفذ المالك المرشِّح ويصفّح بنفسه.
- الدليل: أُعيد التحقق في 2026-11-30 على 05b3ca83c (`evidence/ARCH-10/measure.txt`). `searchAccountIds` (الأسطر 165-180) يعيد كل معرّفات الحسابات المطابقة بلا حد. و`namedAccountIds` (264-275) استعلام خام بلا LIMIT. والنتيجة تدخل `id: { in: named }`، ثم `userId: { in: [...filter.search.userIds] }` في `marketplace-admin.repository.ts:296` و814. والإصدار Prisma 6.19.3. والملفات الثلاثة متطابقة بين a3e6fe82d و05b3ca83c (`git diff --stat` فارغ)، فالعيب قائم في الإنتاج. وقد يكون الأثر عند الحجم الكبير بطئًا لا فشلًا: محرك Prisma قد يقسّم قوائم `in` الكبيرة تلقائيًا إلى استعلامات أصغر. وفي `backend/node_modules/@prisma/client/runtime/client.js` (الإصدار 6.19.3) منطق تقسيم صريح: القالب `templateSql` ذو العلامة `chunkable` يُقسَّم، ويُرمى «The query parameter limit supported by your database is exceeded» (P2029) إن بقي جزء فوق الحد. لكن هذا ملف محرك الاستعلام المترجَم (`engineType = "client"`)، والمخطط هنا (`backend/prisma/schema/_base.prisma:1-3`) يستعمل `prisma-client-js` بلا إعداد محرك، أي المحرك الافتراضي الثنائي، ولم أجد نص تقسيمه في الحزمة. فكون المحرك المستعمل يقسّم، وأن الأثر بطء لا فشل، احتمال غير متحقق منه. والخطورة تبقى متوسطة دون تغيير: لا أساس مكتوب لخفضها. لم يُشغَّل اختبار الحمل الذي يثبت تجاوز حد معاملات الربط في PostgreSQL (يحتاج قاعدة معزولة بأكثر من 32 ألف حساب يطابقها البحث)، فالأثر عند الحجم الكبير ادعاء لم يُتحقق منه. أما القائمة غير المحدودة نفسها فمؤكدة من الكود.
- إثبات الإغلاق: اختبار حمل بأكثر من 40 ألف مستخدم يطابقهم البحث، والبحث الإداري يعيد 200.
- المرحلة: P-ADMIN
- معيار القبول: بحث إداري يطابق 40 ألف حساب يعيد 200 في زمن محدد، ويثبته smoke على قاعدة معزولة.
- حالة الوكيل: unverified
- خطورة الوكيل: medium

### ARCH-11: Stale law text
- الجزء: المعمارية
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 31)، evidence/ARCH-11/
- الملفات: `ARCHITECTURE_CONSTITUTION.md:15,30`، `docs/backend/README.md:48-49,71,95`، `docs/backend/DATABASE.md:12`، `ARCHITECTURE.md:73`، `scripts/check-mobile-boundaries.mjs:888`
- السبب الجذري: حُذفت أجزاء من الوثائق دون إعادة التحقق من الأرقام الباقية فيها.
- الحل الجذري: تصحيح الأرقام، أو حذفها والإحالة إلى السجل والبوابة.
- الدليل: أُعيد التحقق في 2026-11-30 على 05b3ca83c (`evidence/ARCH-11/measure.txt`). L01 في السطر 15 يقول «the current 52 models»، والسجل فيه 78 نموذجًا، والمخطط 78. وL16 في السطر 30 يقول «The 76 migrations»، والمثبت 156 (`architecture:migrations`: pinned=156)، ومجلدات الترحيل 156. و`docs/backend/README.md:48-49` يقول «dependency baseline is exactly 31 records… 385 records / 781»، والسطر 71 «R1 keeps 52 models and 76 migrations»، ومثله السطر 95. و`docs/backend/DATABASE.md:12` يقول «exactly 52 models». و`ARCHITECTURE.md:73` يسمح بـ`core/routing/**`، بينما السكربت لا يقبل مصدرًا للتركيب إلا `mobile/lib/core/routing/app_router.dart` (السطر 888).
- إثبات الإغلاق: docs-verify ومراجعة يدوية لا يجدان رقمًا في نصوص القانون يخالف السجل أو البوابة.
- المرحلة: P-HANDOVER
- معيار القبول: لا رقم ثابت في الدستور وREADME وDATABASE يخالف السجل أو الفحص؛ يُصحح أو يُستبدل بإحالة.
- حالة الوكيل: broken (docs)
- خطورة الوكيل: low

### ARCH-12: Registry places insights' tables under identity
- الجزء: المعمارية
- الخطورة: منخفضة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/arch.txt (السطر 32)، evidence/ARCH-12/
- الملفات: `backend/architecture/ownership-registry.json` (identity: `AssistantUsageDay` و`AssistantAnswerReport`)، `backend/src/dashboard/assistant/`، `docs/project/DECISIONS.md:126` (D95)
- السبب الجذري: المواصفة تقول إن insights لا يملك جداول، والمساعد يعيش في جذر insights، فوُضعت جداوله تحت identity لتبقى insights بلا جداول.
- الحل الجذري: يقرر المالك من يملك بيانات المساعد: تبقى للهوية بسطر قرار يذكر الجدولين، أو يُعدَّل ملحق المواصفة ليملك insights جداوله.
- الدليل: أُعيد التحقق في 2026-11-30 على 05b3ca83c (`evidence/ARCH-12/measure.txt`). السجل يضع الجدولين تحت identity، وinsights لا يملك شيئًا ([]). وكود المساعد في `src/dashboard/assistant/` (جذر insights). والمواصفة تقول: «insights | (none — read composition over ports only)» (`sources/…design.txt:215`). وAssistantUsageDay أضيف في ddfd58920 (2026-10-16)، ورسالة الحفظ تشرح الاختيار، ولا سطر قرار له (بحث في `DECISIONS.md`: 0). وAssistantAnswerReport أضيف في 44e6e345f (2026-11-07). وهنا تصحيح للمصدر: D95 (`DECISIONS.md:126`) يذكر صراحة أن البلاغ يُحفظ «في جدول للهوية بجانب حصة المساعد (`AssistantAnswerReport`، لأن سياق المساعد لا يملك جداول)»، بتوصية Claude. فملكية جدول واحد مكتوبة ضمن قرار منتج، ولا قرار في ملكية بيانات المساعد عمومًا.
- إثبات الإغلاق: سطر في `DECISIONS.md` يسمي مالك الجدولين، والسجل يطابقه.
- المرحلة: P-DEC
- معيار القبول: سطر قرار واحد يغطي `AssistantUsageDay` و`AssistantAnswerReport`، والسجل والمواصفة (أو ملحقها) متفقان.
- القرار: من يملك بيانات مساعد الخطة (حصة الاستعمال وبلاغات الإجابات): الهوية كما هي اليوم، أم insights بتعديل ملحق المواصفة؟
- حالة الوكيل: partial
- خطورة الوكيل: low

### TEST-12: Change-detector pins and 27 tests that are now permanently skipped.
- الجزء: الفحوص
- الخطورة: منخفضة
- الحالة: مكررة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 42)، evidence/TEST-12/
- الملفات: `backend/test/prisma-r2-manifest.test.ts:104,105,113,135`، `backend/test/architecture-governance-portability.test.ts`، `backend/test/architecture-r12a-backoffice-catalog-public-contracts.test.ts`، `backend/test/architecture-r12b-planning-public-contracts.test.ts`، `backend/test/architecture-r12c-zero-cross-context-dependencies.test.ts`
- السبب الجذري: التثبيتات تقوم مقام السلوك، واختبارات السلالة لم تعد تعمل بعد الإغلاق. وهو السبب الجذري نفسه في ARCH-08: نظام سلالة المراحل المغلقة باقٍ بعد الإغلاق.
- الحل الجذري: يُغلق مع ARCH-08 (ق-5): تقاعد اختبارات المراحل المغلقة وتثبيتات العدد مع بدائلها، ولا يُعدّ منها شيء ثقةً في السلوك.
- الدليل: تشغيل في 2026-11-30 على worktree نظيفة عند 05b3ca83c، دفعة واحدة من 26 ملفًا (25 ملف `test/architecture-*.test.ts` و`test/prisma-r2-manifest.test.ts`): `node --test -r ts-node/register $(ls test/architecture-*.test.ts) test/prisma-r2-manifest.test.ts` من backend ← tests 762، pass 735، fail 0، skipped 27، exit 0 في 676 ثانية. والـ27 المتجاوزة كلها برسالة «R12C is closed… lineage». و`git grep -c 'skip: lineageOnly'`: 2 و2 و13 و10 في الملفات الأربعة. وتثبيتات عدد النماذج في `prisma-r2-manifest.test.ts` عُدّلت باليد من 77 إلى 78 في a7e43372d (المصدر قال إلى 80، والصحيح 78، ويطابق 78 نموذجًا في المخطط).
- إثبات الإغلاق: يُغلق بإثبات إغلاق ARCH-08.
- المرحلة: P-ARCH
- معيار القبول: يُغلق بمعيار ARCH-08: لا اختبار متجاوز دائمًا، ولا تثبيت عدد يتغير يدويًا مع كل نموذج.
- مكرر من: ARCH-08
- حالة الوكيل: low
- خطورة الوكيل: low
