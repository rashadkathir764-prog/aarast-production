# جوانب complexity

- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30

### NEW-801: لا بوابة تقيس التعقيد أو التكرار أو دورات Dart، ولا حد معتمدًا لأي منها
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: متوسطة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: لا تنطبق
- المصدر: evidence/aspect-complexity/metrics-tables.md
- الملفات: `scripts/gates.mjs`، `.github/workflows/ci.yml`، `backend/package.json`، `admin-web/package.json`، `mobile/analysis_options.yaml`، `scripts/check-mobile-boundaries.mjs`
- السبب الجذري: البوابات الحالية تفحص الحدود بين السياقات (dependency-cruiser في الخادم، وسكربت الحدود في الجوال واللوحة) لا جودة الدالة. لا ESLint في الخادم ولا في اللوحة، ولا `dart_code_metrics` أو ما يماثله في الجوال، ولا فحص تكرار، ولا فحص دورات استيراد في Dart. فنما التعقيد بلا حارس: 20 دالة في الخادم و5 في اللوحة و57 في الجوال فوق 25 بالتعقيد الإدراكي (كانت 60 قبل إصلاح الأداة).
- الحل الجذري: يعتمد رشاد حدًا لكل مقياس (الاقتراحات في `evidence/aspect-complexity/metrics-tables.md`، القسم 1)، وتُضاف بوابة تقرأ الشجرة الحية بلا ملف أساس يخفي القديم: كل دالة جديدة تحت الحد، وما فوقه اليوم يظهر قائمةً بأسمائه في قرار مؤرخ لا في ملف أساس مسكّت. ثم تدخل البوابة في `gates.mjs --quick`.
- الدليل: 2026-11-30 على 05b3ca83c: `grep -n -i "complexity\|jscpd\|duplicat\|madge\|eslint\|cyclomatic" scripts/gates.mjs backend/package.json admin-web/package.json` لا يعيد سطرًا واحدًا، وكذلك البحث في `.github`. `grep -n -i "cycle\|circular" scripts/check-mobile-boundaries.mjs` لا يجد شيئًا. أمر `dart analyze lib` يقول «No issues found!» وقواعد التحليل فيه من flutter_lints وحدها، بلا قاعدة تعقيد. والقياس الجديد (`evidence/aspect-complexity/result.txt`): تعقيد إدراكي فوق 15 في 72 دالة بالخادم و20 باللوحة و159 بالجوال (كانت 178 قبل إصلاح الأداة). قيم الجوال تقدير بمطابقة الأقواس لا بمحلل.
- إثبات الإغلاق: دالة مزروعة تعقيدها الإدراكي فوق الحد المعتمد تُفشل `node scripts/gates.mjs --quick`، وتكرار مزروع فوق حد النسخة الواحدة يفشل، وحافة استيراد تغلق دورة في Dart تفشل، وكلها على الشجرة الحية بلا ملف أساس.
- المرحلة: P-DEC
- معيار القبول: سطر قرار في `DECISIONS.md` بالحدود الستة (التعقيد الدوري والإدراكي، وطول الدالة، والتكرار، ودورات الاستيراد، واقتران المُنشئ)، وبوابة تفرضها وتثبتها الأخطاء المزروعة.
- القرار: ما الحد الذي يعتمده رشاد لكل مقياس؟ المقترح: دوري 10، وإدراكي 15، وطول 100 سطر، وعمق 4، وتكرار 3% وصفر نسخة فوق 25 سطرًا، وصفر دورة ملفات، وصفر دورة سياقات إلا قائمة أزواج مقبولة، ومُنشئ بـ8 معاملات.

### NEW-802: عشرون دالة في الخادم فوق 25 بالتعقيد الإدراكي، أعلاها 95 ودالة من 522 سطرًا
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-complexity/result.txt (قسم backend الأول)
- الملفات: `backend/src/notifications/notifications.service.ts:846` (رد المعاملة داخل `generateDueNotifications` من السطر 836)، `backend/src/platform/config/runtime-environment.ts:40`، `backend/src/dashboard/dashboard.service.ts:140`، `backend/src/conversations/conversations.service.ts:751`، `backend/src/marketplace/quote-offer-acceptance.ts:75`، `backend/src/modules/finance/infrastructure/money-picture.ts:44`، `backend/src/wedding-plans/wedding-plans.service.ts:615` (`importLocalPlan`)
- السبب الجذري: كل ميزة أُضيفت داخل دالة المعاملة الموجودة، فصارت الدالة تقرر وتقرأ وتكتب وترد معًا. وأكثر الدوال تعقيدًا ردود معاملات `runSerializableTransaction` و`$transaction` (9 من أعلى 20)، وهي أكثر ما يحتاج اختبار فرع لفرع لأنها تكتب المال والإشعارات والمحادثات.
- الحل الجذري: تقسم كل دالة فوق الحد المعتمد في NEW-801 على خطوات مسماة: قراءة، وقرار بدالة نقية، وكتابة، دون تغيير سلوك، وبتغطية اختبار قبل التقسيم. يبدأ بالأعلى خطرًا: `generateDueNotifications` ثم `quote-offer-acceptance` ثم `dashboard.service`.
- الدليل: 2026-11-30 على 05b3ca83c بـ`scripts/ts-metrics.cjs` (TypeScript 5.9.3) على 5208 دالة: تعقيد إدراكي فوق 25 في 20 دالة، وفوق 15 في 72، وتعقيد دوري فوق 15 في 62 ودالة بـ62، وطول فوق 100 سطر في 83 دالة، وأعلاها `getWeddingPlanDashboardSummaryInTransaction` بـ522 سطرًا. وطابقتُ دالة منها يدويًا: `validateRuntimeEnvironment` دوريها 54 بالأداة و56 بعدّ `grep` (الفرق من نصوص السلاسل). والدوال كلها موجودة في الإنتاج: `git show a3e6fe82d:backend/src/notifications/notifications.service.ts` فيه `generateDueNotifications` في السطر 835. يضيف دليلًا على CODE-06 (خدمات ضخمة، لم يُتحقق منه) بأرقام الدوال لا الأحجام.
- إثبات الإغلاق: `node docs/closure/evidence/aspect-complexity/scripts/ts-metrics.cjs` ثم `summarize.cjs` يعيد صفر دوال فوق الحد المعتمد في NEW-801 إلا ما في قائمة استثناء مؤرخة بقرار.
- المرحلة: P-ARCH
- معيار القبول: صفر دالة في `backend/src` فوق 25 بالتعقيد الإدراكي، ولا دالة فوق 100 سطر بلا سطر استثناء، دون تغيير في نتيجة اختبار موجود.

### NEW-803: صفحة الدخول في لوحة الإدارة دالة واحدة بتعقيد إدراكي 144 وعمق 7 و546 سطرًا
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-complexity/result.txt (قسم admin-web الأول)
- الملفات: `admin-web/src/features/auth/LoginPage.tsx:53`، `admin-web/src/features/catalog/ReferenceCatalogsPage.tsx:141`، `admin-web/src/features/catalog/AdministrativeAreasPage.tsx:98`
- السبب الجذري: خطوات دخول المشرف (كلمة المرور، والتحقق الثاني، والحساب الاتحادي، والرجوع) كلها في مكوّن واحد، فكل خطوة جديدة تضيف فروعًا داخل الدالة نفسها. وصفحتا الكتالوج تفعلان مثله (تعقيد 51 و47 وطول 362 و442).
- الحل الجذري: يُقسم `LoginPage` على مكوّن لكل خطوة وخطاف للحالة، ثم يُقسم نموذج الكتالوج على نموذج ومخزن، دون تغيير في ما يراه المشرف.
- الدليل: 2026-11-30 على 05b3ca83c: `LoginPage` تعقيده الدوري 65 والإدراكي 144 والعمق 7 والطول 546 (الملف 599 سطرًا)، وهو الأعلى في اللوحة بفارق ثلاثة أضعاف عن التالي (51). وللصفحة اختبار في `admin-web/src/features/auth/LoginPage.test.tsx`، فلم يُدَّع غيابه، والمقاس هو صعوبة تغطية 65 مسارًا. والملف في الإنتاج: `git show a3e6fe82d:admin-web/src/features/auth/LoginPage.tsx` من 598 سطرًا. لم يُقس عدد المسارات المغطاة بالاختبار الحالي.
- إثبات الإغلاق: `ts-metrics.cjs` على `admin-web/src` لا يجد دالة فوق الحد المعتمد في `features/auth`، واختبارات `admin-web` تنجح كما كانت.
- المرحلة: P-ADMIN
- معيار القبول: لا مكوّن ولا دالة في `admin-web/src` فوق 25 بالتعقيد الإدراكي ولا فوق 5 عمق تداخل، وخطوات الدخول مفصولة كل واحدة بمكوّنها.

### NEW-804: دالة المزامنة غير المتصلة `syncPendingChanges` تعقيدها الإدراكي 85 في 248 سطرًا، وهي قلب الطابور الذي فيه ثغرات MOB-01 وMOB-04 وMOB-08
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-complexity/result.txt (قسم mobile الأول)
- الملفات: `mobile/lib/core/offline/offline_sync_service.dart:569`، `mobile/lib/features/chat/providers/chat_provider.dart:499` (`flushOutbox`، إدراكي 31 بعد إصلاح الأداة وكان 43)، `mobile/lib/features/account_contexts/providers/account_context_controller.dart:198` (`refresh`، 35 وكان 45)، `mobile/lib/core/offline/offline_contract.dart:342`
- السبب الجذري: قرارات الإرسال والحجب والإعادة والمسح كلها في حلقة واحدة، فكل حالة جديدة (MOB-01 حالة `sent`، وMOB-04 الأطفال المعتمدون، وMOB-08 الترتيب) تُضاف فرعًا إلى الدالة نفسها بدل أن تكون خطوة مسماة تُختبر وحدها.
- الحل الجذري: تفصل الدالة إلى: اختيار التالي، وإرساله، وتصنيف النتيجة (4xx تحجب، 5xx تعاد، ونجاح)، وتطبيق الأثر على الطابور، كل منها دالة نقية أو صغيرة بجدول انتقالات مختبر. ويكون بعد إصلاح MOB-01 وMOB-04 وMOB-08 لا قبلها، حتى لا يختلط إصلاح السلوك بإعادة الهيكلة.
- الدليل: 2026-11-30 على 05b3ca83c بـ`scripts/dart-metrics.cjs` (مطابقة أقواس بلا محلل، فالرقم تقدير): `syncPendingChanges` دوري 52 وإدراكي 85 وطول 248، وهي ثاني أعلى دالة إدراكيًا في الجوال بعد `build` في `participant_home_screen.dart:216` (105)، وأعلى دالة غير عرض. والرقم 85 لم يتغير بإصلاح الأداة (عدّه المراجع يدويًا بقاعدة Sonar فجاء 83 إلى 85). والملف 1424 سطرًا في الشجرة و1386 في الإنتاج (`git show a3e6fe82d:mobile/lib/core/offline/offline_sync_service.dart`). تقدير الأداة لم يُعاير على محلل Dart، فيُعاد القياس بمحلل قبل الإغلاق.
- إثبات الإغلاق: أداة قياس بمحلل (أو `dart_code_metrics`) تعيد لـ`syncPendingChanges` وأخواتها تعقيدًا إدراكيًا تحت الحد، واختبارات المزامنة الحالية (`mobile/test/core/offline`) تنجح بلا تعديل توكيد.
- المرحلة: P-MOB
- معيار القبول: لا دالة في `mobile/lib/core/offline` وطوابير الدردشة والعروض فوق 25 بالتعقيد الإدراكي، وكل خطوة انتقال لها اختبار باسمها.

### NEW-805: دوال build في شاشات المال والرئيسية من 250 إلى 487 سطرًا بتعقيد دوري حتى 77، و204 دوال جوال فوق 100 سطر
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لم يُتحقق منها
- المصدر: evidence/aspect-complexity/result.txt (قسم mobile الأول)
- الملفات: `mobile/lib/features/finance/screens/money_overview_screen.items.dart:28`، `mobile/lib/features/wedding_plans/screens/participant_home_screen.dart:216`، `mobile/lib/features/finance/screens/budget_category_details_screen.dart:72`، `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:100`، `mobile/lib/features/guests/screens/guest_send_screen.dart:95`
- السبب الجذري: منطق العرض (فروع الحالات، وصيغ الأرقام، وأذونات الشريك) يُكتب داخل `build` مباشرة، وتقسيم الشاشة إلى `part` (77 ملف part) نقل الطول بين الملفات دون أن يخفض تعقيد أي دالة.
- الحل الجذري: يُستخرج من كل `build` فوق الحد قرارُ العرض في نموذج عرض نقي يُختبر وحده، ويبقى `build` تركيبًا بسيطًا، بلا تغيير في شكل الشاشة (قيد فيروز في AGENTS.md).
- الدليل: 2026-11-30 على 05b3ca83c بـ`scripts/dart-metrics.cjs` (تقدير بمطابقة الأقواس): 204 دوال فوق 100 سطر، و436 فوق 10 بالتعقيد الدوري، و57 فوق 25 بالتعقيد الإدراكي (كانت 60، وفوق 15: 159 وكانت 178، قبل إصلاح عيب في الأداة)، وأعلاها `build` في `money_overview_screen.items.dart` بـ487 سطرًا ودوري 73 وإدراكي 71، و`participant_home_screen.dart` دوري 77 وإدراكي 105. لم يُشغَّل محلل Dart ولم يُقارن بالإنتاج، فحالة الإنتاج غير متحقق منها.
- إثبات الإغلاق: قياس بمحلل يعيد صفر `build` فوق الحد المعتمد في شاشات المال والرئيسية، ولقطات المسار الحقيقي (walk) لتلك الشاشات تطابق ما قبل.
- المرحلة: P-MOB
- معيار القبول: صفر `build` فوق 25 بالتعقيد الإدراكي في `features/finance` و`features/wedding_plans`، ولا تغيير مرئي في الشاشات.

### NEW-806: دورة استيراد في الجوال تضم 198 مكتبة، وثلاث عشرة ميزة في دورة واحدة، ولا فحص يكشفها
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-complexity/result.txt (قسم mobile (lib) من الاعتماديات)
- الملفات: `mobile/lib/core/routing/app_router.dart` (100 ملف يستورده، ويستورد 24)، `mobile/lib/features/finance/finance_api.dart:6-12`، `mobile/lib/features/finance/screens/funding_sources_screen.dart:9`
- السبب الجذري: `app_router.dart` يستورد واجهة كل ميزة (`*_api.dart`)، وواجهة الميزة تصدّر شاشاتها (`export 'screens/funding_sources_screen.dart'`)، والشاشة تستورد `app_router.dart` لتنتقل. فالدورة: واجهة الميزة ← شاشتها ← الموجّه ← واجهة الميزة، وتتكرر لكل ميزة، فتتصل 198 مكتبة في مجموعة واحدة.
- الحل الجذري: تنتقل الشاشات بأسماء مسارات من ملف ثوابت صغير بلا اعتماد على الموجّه، أو يُحقن الموجّه، وتخرج الشاشات من تصدير واجهة الميزة. ثم يُضاف فحص دورات لـDart (جزء من NEW-801).
- الدليل: 2026-11-30 على 05b3ca83c بـ`scripts/dart-graph.cjs` (يدمج ملفات part في مكتبتها): 494 مكتبة و3014 حافة، 4 مجموعات دورات تضم 209 مكتبة، أكبرها 198. وأقصر دورة تمر بميزة المال: `finance_api.dart` ← `screens/funding_sources_screen.dart` ← `core/routing/app_router.dart` ← `finance_api.dart` (`node scripts/dart-cycle-example.cjs`، ومثلها للدردشة والضيوف). وعلى مستوى الميزات: دورة من 13 ميزة و12 زوجًا متبادلًا (مثل finance مع sharing وwedding_plans وmarketplace). والبنية نفسها في الإنتاج: `git show a3e6fe82d:mobile/lib/features/finance/finance_api.dart` يصدّر `screens/funding_sources_screen.dart` (السطر 6)، والشاشة تستورد الموجّه (السطر 9). والخادم بلا دورات ملفات (0)، واللوحة 0. لا يخالف هذا قاعدة معلنة: لغة Dart تسمح بدورات الاستيراد، لكن `ARCHITECTURE.md:35` يشترط في الخادم رسمًا بلا دورات ولا شرط مماثلًا للجوال. أساس الخطورة (وهو نفسه لـNEW-807 وNEW-809): بنية لا تخالف قاعدة معلنة ولا تسبب خللًا وقت التشغيل، فهي منخفضة؛ وكانت متوسطة في المسودة الأولى ثم وُحّدت في جولة التصحيح 1، وترتفع إن ثبت أنها تمنع اختبار ميزة وحدها أو تسبب فشل بناء.
- إثبات الإغلاق: `node docs/closure/evidence/aspect-complexity/scripts/dart-graph.cjs D:/projects/aarast/mobile` يعيد «library-level cycles (SCC>1): 0» أو عددًا مثبتًا بقرار، وفحص الدورات في `--quick` يفشل على حافة مزروعة تغلق دورة.
- المرحلة: P-MOB
- معيار القبول: صفر مجموعة دورات بين مكتبات الجوال (أو حجمها وأفرادها في قرار مؤرخ)، وفحص دائم يثبتها بخطأ مزروع.

### NEW-807: اثنا عشر من ثمانية عشر سياقًا في الخادم في دورة واحدة، وست وعشرون علاقة متبادلة، وidentity طرف في أكثرها
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: منخفضة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-complexity/result.txt (قسم backend من الاعتماديات)
- الملفات: `backend/.dependency-cruiser.cjs` (قواعد السياقات)، `ARCHITECTURE.md:35`، `backend/src/modules/identity` (Ca=199 وCe=154)
- السبب الجذري: القاعدة تمنع الاستيراد العميق والدورة بين الملفات، لا الدورة بين السياقات. فصار كل سياق يعتمد على `public/` لغيره في اتجاهين: identity يعتمد على marketplace وmedia وmessaging وnotifications وplanning وtasks (من `account-deletion.service.ts` و`data-export.service.ts` و`contexts.service.ts`)، وهذه كلها تعتمد على identity للجلسة والمستخدم.
- الحل الجذري: يقرر رشاد: هل يُشترط ترتيب بلا دورات بين السياقات (identity في القاع وغيره فوقه، مع أحداث لما يُحذف)، أم تُقبل الدورة بين السياقات ما دامت عبر `public/` وملفاتها بلا دورة؟ وفي الحالة الأولى تُضاف قاعدة dependency-cruiser على مستوى السياق.
- الدليل: 2026-11-30 على 05b3ca83c، `npx depcruise --config .dependency-cruiser.cjs src --metrics -T json` ثم `scripts/analyze-graph.cjs`: 0 مخالفة للقواعد القائمة و0 دورة ملفات، لكن على مستوى السياق مجموعة واحدة بـ12 سياقًا (messaging وmarketplace وtasks وcatalog وfinance وnotifications وmedia وguests وplanning وcollaboration وidentity وbackoffice)، و26 زوجًا متبادلًا. وحواف السياق الأكثر: identity إلى platform 63، وbackoffice إلى identity 29، وcollaboration إلى identity 27، وmarketplace إلى collaboration 26. والتبعية نفسها قديمة: `git show a3e6fe82d:backend/.dependency-cruiser.cjs` يحمل قواعد السياقات نفسها.
- إثبات الإغلاق: قرار في `DECISIONS.md`، وإن اعتُمد الترتيب فتفشل قاعدة السياق على حافة مزروعة تعيد الدورة.
- المرحلة: P-DEC
- معيار القبول: سطر قرار يحسم هل الدورة بين السياقات مقبولة، وإن لم تُقبل فقاعدة تفحصها وعدد أزواج متبادلة يساوي صفرًا أو قائمة أزواج معتمدة.
- القرار: هل يُشترط خلو الاعتماديات بين سياقات الخادم من الدورات (ترتيب طبقي للسياقات)؟ اليوم 12 سياقًا في دورة، و26 علاقة متبادلة.

### NEW-808: كتل التحقق في كائنات الإدخال منسوخة بين الإنشاء والتعديل: عشر نسخ في الخادم بين 25 و58 سطرًا، ونسخ مماثلة في اللوحة والجوال
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-complexity/result.txt (قسم 4: التكرار)
- الملفات: `backend/src/marketplace/dto/create-plan-quote-request.dto.ts:17`، `backend/src/marketplace/dto/create-quote-request.dto.ts:16`، `backend/src/guests/dto/create-guest.dto.ts:18`، `backend/src/onboarding/dto/import-local-guest.dto.ts:18`، `backend/src/tasks/dto/create-task.dto.ts:4`، `backend/src/onboarding/dto/import-local-task.dto.ts:4`، `admin-web/src/features/catalog/CategoriesPage.tsx:244`، `admin-web/src/features/catalog/CitiesPage.tsx:168`، `mobile/lib/features/finance/data/finance_api.budget.dart:187`
- السبب الجذري: كل كائن إدخال يعيد كتابة أعمدة التحقق نفسها (`@Max(100_000)` وطول النص وما شابه) بدل أن يرث أو يركّب، فتغيير حد في واحد يترك الباقي بالقيمة القديمة. وهو مثال على ما تسجله CODE-04 وCODE-06 (نسخ ثانية للتحقق)، لكن هنا في طبقة الإدخال.
- الحل الجذري: كائنات التعديل تُشتق من كائنات الإنشاء بـ`PartialType`، وحقول الاستيراد المحلي تشارك الكائن نفسه حيث القواعد واحدة، وفي اللوحة يُستخرج نموذج الإنشاء والتعديل المشترك للمدن والفئات. بلا تغيير في حدود التحقق الحالية.
- الدليل: 2026-11-30 على 05b3ca83c بـ`jscpd` 4.0.5 (`--min-lines 10 --min-tokens 80`): الخادم 0.76% (21 نسخة، 533 سطرًا)، وعشر نسخ منها من 25 سطرًا فأكثر وكلها في ملفات `*.dto.ts` (أطولها 58 سطرًا بين طلب العرض العادي وطلب الخطة)، واللوحة 0.84% (نسختان من 25 فأكثر بين `CategoriesPage` و`CitiesPage`)، والجوال 0.45% (أربع نسخ من 25 فأكثر، أطولها 45 سطرًا داخل `finance_api.budget.dart` نفسه). والفرق بين نسختي 58 سطرًا سطر واحد فقط (حقل الخطة)، فهو تكرار معرفة لا تشابه صدفة. وبحساسية أعلى (`--min-lines 6 --min-tokens 50`): 1.84% و1.83% و1.94%. ويبقى المجموع تحت حد 3% المقترح، فالبند عن النسخ الكبيرة لا عن النسبة. الملفات موجودة في الإنتاج بالمسارات نفسها (`git show a3e6fe82d:backend/src/marketplace/dto/create-plan-quote-request.dto.ts`).
- إثبات الإغلاق: `jscpd` بالحساسية نفسها لا يجد نسخة فوق 25 سطرًا في `*.dto.ts`، وتغيير حد في كائن الإنشاء يظهر في كائن التعديل بلا لمسه.
- المرحلة: P-ARCH
- معيار القبول: صفر نسخة فوق 25 سطرًا في كائنات الإدخال بالخادم، وتحقق إنشاء وتعديل المدن والفئات في اللوحة من مصدر واحد.

### NEW-809: لا قاعدة طبقات معلنة للجوال، وخمسة ملفات بنية تحتية في الخادم تستورد من الداخلي، ومتحكم يستورد بنية تحتية
- الجزء: تعقيد الكود وقابلية صيانته
- الخطورة: منخفضة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-complexity/result.txt (قسم الاعتماديات، مصفوفة الطبقات)
- الملفات: `backend/src/push/push.controller.ts:18`، `backend/src/modules/finance/infrastructure/mahr.repository.ts`، `backend/src/modules/identity/infrastructure/identity-realtime-session.service.ts`، `backend/src/modules/identity/infrastructure/identity-user-port.service.ts`، `backend/src/modules/collaboration/infrastructure/sharing.repository.ts`، `backend/src/modules/identity/infrastructure/admin-trusted-device.repository.ts`، `docs/frontend/MOBILE_ARCHITECTURE.md`
- السبب الجذري: فحوص الخادم تفحص الاتجاه بين السياقات لا داخل السياق: لا شيء يمنع ملف `infrastructure/` من استيراد `internal/` ولا متحكمًا من استيراد `infrastructure/`. وللجوال بوابة حدود بين الميزات لكن لا نص في `ARCHITECTURE.md` ولا في `MOBILE_ARCHITECTURE.md` يقول هل تستورد الشاشة طبقة البيانات مباشرة أم عبر مزود، فصارت 209 حافة شاشة إلى بيانات.
- الحل الجذري: يقرر رشاد قاعدة الطبقات داخل السياق في الخادم (متحكم ← خدمة ← بنية تحتية، ولا اتجاه عكسي)، وفي الجوال (شاشة ← مزود ← بيانات)، فتُكتب في الدستور وتُفحص، وتُنقل الحالات الستة في الخادم إلى اتجاهها الصحيح.
- الدليل: 2026-11-30 على 05b3ca83c بـ`scripts/analyze-graph.cjs` و`scripts/dart-graph.cjs`: في الخادم، صفر استيراد من `domain/` إلى طبقة أعلى، وصفر من خدمة إلى متحكم، وصفر متحكم يصل إلى `PrismaService` (ملفان يستوردان تعدادات `@prisma/client` فقط)، لكن 5 ملفات في `infrastructure/` تستورد من `internal/` (أمثلتها في الملفات أعلاه) و`push.controller.ts:18` يستورد `push-installations.service` من `infrastructure/`. وفي الجوال، صفر من البيانات أو النماذج إلى الشاشات، لكن 209 حافة من شاشة إلى طبقة البيانات (مثل `login_screen.dart` إلى `onboarding_api.dart`)، و18 حافة من `core/routing` إلى الميزات (جذر التركيب، مقبول عادةً). الحالات الست في الإنتاج: `git show a3e6fe82d:backend/src/push/push.controller.ts` فيه الاستيراد نفسه.
- إثبات الإغلاق: قرار في `DECISIONS.md` بالقاعدتين، وقاعدة dependency-cruiser في الخادم تفشل على الحالات الست قبل نقلها وتنجح بعد، وقاعدة للجوال تفشل على استيراد مزروع.
- المرحلة: P-DEC
- معيار القبول: سطر قرار بقاعدة الطبقات داخل السياق، وصفر مخالفة لها في الخادم أو قائمة مؤرخة، وفحص للجوال يثبتها.
- القرار: ما قاعدة الطبقات داخل السياق؟ الخادم: متحكم ← خدمة ← بنية تحتية بلا استيراد عكسي. الجوال: شاشة ← مزود ← بيانات، أم يجوز للشاشة أن تستورد البيانات مباشرة؟
