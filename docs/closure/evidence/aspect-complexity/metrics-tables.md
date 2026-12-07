# جداول مقاييس تعقيد الكود وصيانته (الجانب 6)

القاعدة: 05b3ca83c، والتاريخ 2026-11-30. كل رقم هنا في `result.txt` بالأمر في `command.txt` (`run-all.sh`). الحدود المقترحة اقتراح لرشاد، لا قاعدة مفروضة.

## 1. المقاييس والأدوات والقيم اليوم والحدود المقترحة

| المقياس | الأداة والأمر | الخادم (backend/src) | اللوحة (admin-web/src) | الجوال (mobile/lib) | حد مقترح (مصدره) |
|---|---|---|---|---|---|
| عدد الدوال المقاسة | `scripts/ts-metrics.cjs` و`scripts/dart-metrics.cjs` | 5208 | 948 | 5376 (ذات جسم بأقواس فقط) | |
| التعقيد الدوري: p90 / أعلى قيمة | الأداة نفسها | 5 / 62 | 5 / 65 | 9 / 77 | |
| دوال تعقيدها الدوري فوق 10 | الأداة نفسها | 143 | 31 | 436 | لا دالة جديدة فوق 10، وقديمة فوق 15 بسطر استثناء (حد ماكيب الكلاسيكي) |
| التعقيد الإدراكي: p90 / أعلى قيمة | الأداة نفسها | 4 / 95 | 4 / 144 | 8 / 105 (كان 85 قبل إصلاح الأداة) | |
| دوال تعقيدها الإدراكي فوق 15 | الأداة نفسها | 72 | 20 | 159 (كان 178) | 15، وهو الحد الافتراضي في SonarQube |
| دوال تعقيدها الإدراكي فوق 25 | الأداة نفسها | 20 | 5 | 57 (كان 60) | صفر دوال فوق 25 بلا استثناء مكتوب |
| دوال أطول من 100 سطر | الأداة نفسها | 83 | 33 | 204 | 100 سطرًا. اقتراح يقرّه رشاد، لا معيار خارجي أعتمد عليه؛ سنده توزيع المشروع: p99 للطول 126 في الخادم و175 في الجوال، فـ100 دون p99 في الجزأين (لم يُحسب p98 نفسه) |
| أقصى عمق تداخل | الأداة نفسها | 5 (دالتان) | 7 (دالتان فوق 4) | 4 | 4، وهو الافتراضي في قاعدة ESLint `max-depth` |
| الصنف الواحد: عدد الدوال | `ts-metrics.cjs` (للتي TypeScript فقط) | 28 صنفًا فوق 20 دالة، و12 فوق 40، وأعلاها AuthService بـ109 | لا أصناف تذكر | غير مقيس (محلل Dart غير متاح) | 40 دالة للصنف: اقتراح يقرّه رشاد، لا معيار خارجي؛ سنده التوزيع: 12 صنفًا من 498 (2.4%) فوق 40 |
| الصنف الواحد: معاملات المُنشئ (اقتران) | الأداة نفسها | 12 صنفًا بـ8 أو أكثر، وأعلاها AdminOwners بـ15 وUsersService بـ14 | لا ينطبق | غير مقيس | 8: اقتراح يقرّه رشاد، لا معيار خارجي؛ سنده التوزيع: 12 صنفًا من 498 (2.4%) بـ8 فأكثر |
| التكرار (jscpd 4.0.5، 10 أسطر و80 رمزًا) | `jscpd` في `run-all.sh` | 0.76% (21 نسخة، 533 سطرًا) | 0.84% (8 نسخ، 144 سطرًا) | 0.45% (33 نسخة، 645 سطرًا) | 3% (حد SonarQube على الكود الجديد) |
| التكرار بحساسية أعلى (6 أسطر و50 رمزًا) | الأداة نفسها | 1.84% (88) | 1.83% (22) | 1.94% (215) | |
| نسخ من 25 سطرًا فأكثر | نتيجة jscpd الأولى | 10 | 2 | 4 | صفر نسخ فوق 25 سطرًا: اقتراح يقرّه رشاد، لا معيار خارجي؛ سنده التوزيع: 10 من 21 نسخة في الخادم فوق 25 كلها في كائنات الإدخال |
| دورات الاستيراد على مستوى الملف | dependency-cruiser 18.1.0 وscripts/analyze-graph.cjs، وscripts/dart-graph.cjs للجوال | 0 | 0 | 4 مجموعات تضم 209 مكتبة، أكبرها 198 | صفر |
| دورات على مستوى السياق أو الميزة | الأدوات نفسها | مجموعة واحدة فيها 12 من 18 سياقًا، و26 زوجًا متبادلًا | 0 | ميزات: مجموعة من 13 ميزة، و12 زوجًا متبادلًا | قرار لرشاد: صفر، أو قائمة أزواج مقبولة (لا معيار خارجي، والقانون L08 في الدستور يحدّ دورات الملفات فقط) |
| كثافة الاعتماديات (متوسط الصادر لكل ملف) | الأدوات نفسها | 3.49 (2347 حافة بين 672 ملفًا) | 3.46 (370 بين 107) | 6.10 (3014 بين 494 مكتبة) | لا حد، للمتابعة |
| ملفات صادرها 30 فأكثر | الأدوات نفسها | 8 | 1 (App.tsx) | 3 | 30: اقتراح يقرّه رشاد؛ سنده التوزيع: p90 للصادر 9 في الخادم و15 في الجوال |
| صحة الطبقات | scripts/analyze-graph.cjs وscripts/dart-graph.cjs | انظر القسم 3 | انظر القسم 3 | انظر القسم 3 | صفر انتهاك مفحوص بقاعدة |
| تحذيرات المحلل | `dart analyze --no-fatal-warnings lib` | لا ينطبق | لا ينطبق | No issues found | صفر |
| حجم الملف (مقياس ثانوي) | `ts-metrics.cjs` | 37 ملفًا فوق 500 سطر، و15 فوق 1000، و5 فوق 2000 | 2 فوق 500 | 114 فوق 500، و18 فوق 1000، و2 فوق 2000 | يتبع ARCH-07 |

مصدر الحدود: الدوري 10 (ماكيب)، والإدراكي 15 والتكرار 3% (افتراضيات SonarQube)، والعمق 4 (افتراضي ESLint)؛ وما كُتب «اقتراح يقرّه رشاد» لا مصدر خارجي له وسنده توزيع المشروع نفسه.

حدود الأداة: تعقيد Dart مقدّر ببحث عن الكلمات وتطابق الأقواس لا بمحلل (انظر القسم 5 في التقرير)، والدوال ذات السهم بلا أقواس غير محسوبة، والتعقيد الإدراكي تقريبي في Dart. أُصلح عيب في الإدراكي (جملة `if (...) return;` بلا أقواس كانت تنفخ التداخل لما بعدها، و`??` كان يُحسب، و`else` لم يكن يُحسب): الاختبار `scripts/dart-metrics.test.cjs` فشل قبل الإصلاح (3 من 4 حالات) ونجح بعده. أثره: الدوال فوق 15 من 178 إلى 159، وفوق 25 من 60 إلى 57، وأعلى قيمة من 85 إلى 105 (`participant_home_screen.dart:216` صعدت من 83 إلى 105 لأن السكربت القديم لم يكن يحسب `else` ولا يعدّ جسمها تداخلًا، وأغلب جسم هذه الدالة داخل `else`؛ وعدّتها المراجعة يدويًا بقاعدة Sonar نحو 80 للجمل وحدها ونحو 105 مع عناصر القوائم الشرطية التي تحسبها الأداة، فالرقم صحيح بمنهج الأداة: عنصر القائمة الشرطي داخل `build` يُحسب كفرع)، و`flushOutbox` من 43 إلى 31، و`refresh` من 45 إلى 35، و`syncPendingChanges` بقيت 85. الطول في Dart يبدأ من سطر `{` لا من سطر الرأس، فيقل قليلًا عند التواقيع متعددة الأسطر. والدوال المتداخلة والردود في TypeScript وDart تُقاس كل واحدة على حدة ولا تُضاف إلى الدالة الأم (خلاف Sonar)، فالأرقام حد أدنى. أما TypeScript فمن شجرة المترجم نفسها، وطابقت يدويًا دالة واحدة: `validateRuntimeEnvironment` تعقيدها الدوري 54 بالأداة و56 بعدّ الكلمات بـgrep (الفرق من نصوص في سلاسل).

## 2. أعلى 20 دالة (بالتعقيد الإدراكي)

### الخادم

| # | إدراكي | دوري | طول | ملف:سطر | الدالة |
|---|---|---|---|---|---|
| 1 | 95 | 62 | 392 | notifications/notifications.service.ts:846 | رد معاملة داخل generateDueNotifications |
| 2 | 58 | 54 | 177 | platform/config/runtime-environment.ts:40 | validateRuntimeEnvironment |
| 3 | 54 | 54 | 522 | dashboard/dashboard.service.ts:140 | getWeddingPlanDashboardSummaryInTransaction |
| 4 | 53 | 47 | 178 | conversations/conversations.service.ts:751 | assertActiveAccessInTransaction |
| 5 | 51 | 51 | 310 | marketplace/quote-offer-acceptance.ts:75 | رد معاملة قبول العرض |
| 6 | 48 | 26 | 89 | dashboard/assistant/assistant.prompt.ts:150 | renderPlanData |
| 7 | 41 | 20 | 110 | media/media-storage.service.ts:434 | verifyStoredUpload |
| 8 | 40 | 38 | 130 | provider-dashboard/provider-dashboard.service.ts:690 | رد معاملة |
| 9 | 38 | 36 | 338 | modules/finance/infrastructure/money-picture.ts:44 | readMoneyPicture |
| 10 | 34 | 34 | 196 | wedding-costs/wedding-costs.service.ts:540 | رد معاملة |
| 11 | 33 | 27 | 150 | guests/guests.service.ts:455 | رد معاملة |
| 12 | 31 | 26 | 175 | marketplace/quote-request-creation.ts:95 | رد معاملة |
| 13 | 30 | 28 | 124 | wedding-plans/wedding-plans.service.ts:318 | رد معاملة |
| 14 | 28 | 27 | 210 | modules/identity/internal/auth/auth.service.ts:2690 | verifyInviteOtp |
| 15 | 28 | 24 | 95 | provider-dashboard/provider-dashboard.service.ts:1313 | رد معاملة |
| 16 | 28 | 20 | 169 | modules/notifications/infrastructure/push-delivery.service.ts:152 | dispatchNotification |
| 17 | 27 | 14 | 80 | modules/finance/infrastructure/money-picture.ts:506 | summarizeFunding |
| 18 | 26 | 25 | 105 | conversations/conversations.service.ts:1116 | toConversationResponse |
| 19 | 26 | 25 | 105 | modules/identity/internal/auth/auth.service.ts:2753 | رد معاملة |
| 20 | 26 | 22 | 113 | dashboard/assistant/assistant.service.ts:249 | ask |

أعلى دالة طولًا: `getWeddingPlanDashboardSummaryInTransaction` بـ522 سطرًا، ثم `importLocalPlan` بـ473 (CODE-06)، ثم `generateDueNotifications` بـ405.

### اللوحة

| # | إدراكي | دوري | طول | عمق | ملف:سطر | الدالة |
|---|---|---|---|---|---|---|
| 1 | 144 | 65 | 546 | 7 | features/auth/LoginPage.tsx:53 | LoginPage |
| 2 | 51 | 36 | 362 | 3 | features/catalog/AdministrativeAreasPage.tsx:98 | AdministrativeAreasPage |
| 3 | 47 | 37 | 442 | 3 | features/catalog/ReferenceCatalogsPage.tsx:141 | ReferenceCatalogsPage |
| 4 | 30 | 18 | 197 | 5 | features/moderation/ConversationReportsPage.tsx:73 | ChatReports |
| 5 | 27 | 22 | 50 | 2 | features/catalog/ReferenceCatalogsPage.tsx:243 | save |
| 6 | 23 | 13 | 40 | 4 | features/providers/providerCsv.ts:57 | parseCsv |
| 7 | 22 | 21 | 203 | 2 | features/moderation/BookingsPage.tsx:82 | BookingsPage |
| 8 | 22 | 15 | 33 | 2 | features/catalog/AdministrativeAreasPage.tsx:147 | submit |
| 9 | 21 | 20 | 170 | 2 | features/providers/ProviderApplicationDetailsPage.tsx:223 | ProviderApplicationDetailsPage |
| 10 | 21 | 17 | 117 | 2 | features/dashboard/ReportsPage.tsx:94 | ReportsPage |
| 11 | 20 | 20 | 146 | 2 | features/users/UserDetailsPage.tsx:63 | UserDetailsPage |
| 12 | 20 | 15 | 150 | 2 | features/providers/FeaturedPlacementsPage.tsx:291 | GrantDialog |
| 13 | 18 | 20 | 239 | 2 | features/catalog/CategoriesPage.tsx:105 | CategoriesPage |
| 14 | 18 | 17 | 77 | 2 | features/moderation/ReviewsPage.tsx:177 | دالة مجهولة |
| 15 | 17 | 13 | 228 | 2 | design_system/ConfirmDialog.tsx:52 | ConfirmDialog |
| 16 | 16 | 20 | 137 | 1 | features/auth/AdminMethodsPage.tsx:17 | AdminMethodsPage |
| 17 | 16 | 17 | 200 | 2 | features/catalog/CitiesPage.tsx:41 | CitiesPage |
| 18 | 16 | 14 | 15 | 3 | platform/api/client.ts:231 | cleanMessage |
| 19 | 16 | 13 | 53 | 2 | features/providers/FeaturedPlacementsPage.tsx:209 | دالة مجهولة |
| 20 | 16 | 12 | 44 | 2 | features/providers/providerCsv.ts:150 | رد على table.slice(1).map |

### الجوال (تقدير بالمطابقة، لا بمحلل؛ بعد إصلاح الأداة في جولة التصحيح 1)

| # | إدراكي | دوري | طول | ملف:سطر | الدالة |
|---|---|---|---|---|---|
| 1 | 105 | 77 | 374 | features/wedding_plans/screens/participant_home_screen.dart:216 | build |
| 2 | 85 | 52 | 248 | core/offline/offline_sync_service.dart:569 | syncPendingChanges |
| 3 | 82 | 67 | 339 | features/finance/screens/budget_category_details_screen.dart:72 | build |
| 4 | 71 | 73 | 487 | features/finance/screens/money_overview_screen.items.dart:28 | build |
| 5 | 60 | 60 | 274 | features/finance/screens/money_overview_screen.payments.dart:92 | _upcoming |
| 6 | 47 | 47 | 313 | features/guests/screens/guest_send_screen.dart:95 | build |
| 7 | 45 | 60 | 96 | core/experience_v3/aarast_v3_adaptive.dart:351 | resolve |
| 8 | 45 | 32 | 91 | features/wedding_plans/screens/plan_management_screen.plan_edit.dart:13 | _saveDetails |
| 9 | 44 | 56 | 366 | features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:100 | build |
| 10 | 44 | 27 | 112 | features/finance/models/money_share_text.dart:22 | moneyShareText |
| 11 | 42 | 43 | 295 | features/tasks/screens/task_timeline_screen.dart:109 | build |
| 12 | 39 | 52 | 282 | features/auth/screens/otp_screen.dart:374 | _page |
| 13 | 39 | 47 | 249 | features/finance/screens/budget_category_details_screen.item.dart:37 | build |
| 14 | 39 | 35 | 99 | features/wedding_plans/screens/participant_home_screen.cards.dart:448 | build |
| 15 | 39 | 34 | 75 | core/routing/aarast_back_button_dispatcher.dart:200 | fallbackLocationFor |
| 16 | 38 | 47 | 290 | features/finance/screens/cost_form_screen.dart:307 | build |
| 17 | 37 | 48 | 243 | features/marketplace/widgets/provider_details_view.dart:116 | build |
| 18 | 37 | 24 | 204 | features/finance/screens/money_overview_screen.dart:120 | build |
| 19 | 37 | 20 | 81 | features/finance/data/finance_local_money_summary.dart:321 | _localMahr |
| 20 | 35 | 29 | 143 | core/offline/offline_contract.dart:342 | queued |

## 3. اتجاه الاعتماديات وصحة الطبقات

| الفحص | الخادم | اللوحة | الجوال |
|---|---|---|---|
| مخالفات قواعد dependency-cruiser القائمة | 0 من 714 وحدة و3229 اعتمادًا | لا قواعد في المستودع (قاعدة no-circular مؤقتة من هنا): 0 | لا أداة مماثلة: السكربت `scripts/check-mobile-boundaries.mjs` لا يفحص الدورات (بحث cycle وcircular فيه: 0) |
| الحواف بين المناطق من كل الحواف | 45.8% (1075) | 63.5% (235) | 63.4% (1912) |
| دورة بين السياقات أو الميزات | مجموعة واحدة بـ12 سياقًا (messaging وmarketplace وtasks وcatalog وfinance وnotifications وmedia وguests وplanning وcollaboration وidentity وbackoffice) | لا | 13 ميزة في مجموعة واحدة |
| أزواج متبادلة بين المناطق | 26، منها identity مع marketplace وmedia وmessaging وnotifications وplanning وtasks | 0 | 12 زوج ميزات (مثل finance مع sharing وwedding_plans وmarketplace) |
| أكثر ما يُستورد | prisma.service.ts بـ97 ملفًا، وidentity-session.types.ts بـ95، وtext-length.ts بـ58 | features/auth/api.ts بـ38، وDesk.tsx بـ31 | aarast_v3.dart بـ196، وaarast_ui.dart بـ118، وapp_router.dart بـ100 |
| أكثر ما يستورد | provider-dashboard.service.ts بـ60 ملفًا، وauth.service.ts بـ55، وmarketplace.service.ts بـ48، وadmin.service.ts بـ45 | App.tsx بـ32 | main.dart بـ48، وmoney_overview_screen.dart بـ37 |
| طبقة البيانات تستورد الواجهة (أو المعامل يستورد خدمة) | domain إلى طبقة أعلى: 0؛ service إلى controller: 0؛ dto إلى service: 0 | لا ينطبق | data إلى شاشات أو أدوات أو مزودات: 0؛ models إلى أعلى: 0؛ providers إلى شاشات: 0 |
| طبقة التهيئة تتجاوز الخدمة | متحكم واحد يستورد من infrastructure: `push/push.controller.ts:18`؛ و5 ملفات في infrastructure تستورد من internal (مثل `finance/infrastructure/mahr.repository.ts` من `internal/finance-violation.http.ts`) | لا ينطبق | core يستورد features: 18 حافة كلها من `core/routing/app_router.dart` (جذر التركيب) |
| الشاشات تستورد طبقة البيانات مباشرة دون مزود | لا ينطبق | لا ينطبق | 209 حافة (لا قاعدة معلنة تمنعها في ARCHITECTURE.md) |
| متحكمات تصل إلى قاعدة البيانات | 0 (ملفان يستوردان تعدادات من @prisma/client فقط) | لا ينطبق | لا ينطبق |
