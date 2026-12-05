# M32: «لا أحتاجه» على خطة الجوال وحدها

التاريخ 2026-12-05. الأساس `a8de4a5f6`، والحفظ `2d31c8c52`، في شجرة العمل المنفصلة `D:/projects/aarast-wt-money`. كتبه الوكيل المنفّذ، وحفظه المنسّق لأن أداة الوكيل لا تكتب ملفات التقارير.

## السيناريو
- **من:** عريس خطته على الجوال وحده، لم يسجّل بعد.
- **يفعل:** ميزانيته 5,000,000. الكسوة تقديرها 1,000,000، اتفق على جزأين منها (300,000 و200,000) ودفعهما. الزينة تقديرها 800,000، اتفق عليها كاملة بـ600,000. الفرقة تقديرها 500,000، وجوابه عنها «لا أحتاجه».
- **يرى:** «باقٍ من التجهيزات» = 3,400,000، كما يقول الخادم للحساب. هذا F11 في `docs/project/money/ACCEPTANCE.md`، وسجّله فحص D174 في `docs/closure/evidence/D174/harness/diff.txt:3`: `oracle=3400000 app=2900000`.

## السبب الجذري (عند `a8de4a5f6`)
1. `mobile/lib/features/finance/data/finance_api.budget.dart:301`: `if (FinanceLocalDataSource.isLocalGuestPlanId(weddingPlanId)) return;`. الجواب يُرمى بصمت. هذا أبكر موضع للخطأ.
2. `mobile/lib/features/finance/data/finance_local_money_summary.dart:447`: `'notNeeded': false` ثابتة في `_localPlanInput`، فيُحسب تقدير البند دائمًا. والخادم يقرؤها من البند في `backend/src/modules/finance/infrastructure/money-picture.ts:139`.
3. `finance_local_money_summary.dart:110-132`: البند يُعرض بلا `suggestion` ولا `suggestionHidden`، والخادم يعرضهما في `money-picture.ts:229-231`.
4. `mobile/lib/features/finance/data/finance_local_data_source.dart:71-82`: حفظ الميزانية يعيد كتابة صفوف البنود ولا يُبقي منها إلا `estimatedAmount`.

## الإصلاح
- ملف جديد `mobile/lib/features/finance/data/finance_local_answers.dart`، جزء من مكتبة `finance_local_data_source.dart`. فيه `answerBudgetItem`، ويحفظ الجواب كما يحفظه الخادم في `backend/src/modules/finance/domain/budget-item-suggestion-policy.ts:12-31`: `NOT_NEEDED` حتى يُسحب، و`LATER` سبعة أيام في `suggestionUntil`، و`null` يسحبه. البند الذي ليس في الخطة يُرمى له `StateError`، ويقابله 404 عند الخادم. وفي الملف نفسه قارئا الجواب `_answerOf` و`_answerHides`، ويقابلان `isBudgetItemSuggestionHidden`.
- `finance_api.budget.dart:302-308`: خطة الجوال تحفظ الجواب عبر `_local.answerBudgetItem`. طريق الحساب لم يتغير (`serverOnly`).
- `finance_local_money_summary.dart:452`: `'notNeeded': _answerOf(category) == 'NOT_NEEDED'`. والسطران `:133-134` يعرضان `suggestion` و`suggestionHidden`.
- `finance_local_data_source.dart:72-87`: حفظ الميزانية يُبقي `suggestion` و`suggestionUntil`.
- تُرك عمدًا `'notNeeded': false` لمهر المسودة في `finance_local_money_summary.dart:284`: بند يُصنع بلا صف ولا يُجاب عنه، والشاشة تشترط `!category.isMahr`، وG23 لا يعدّ المهر.
- لماذا ملف جديد: صار `finance_local_data_source.dart` 721 سطرًا فسقط `mobile/test/features/finance/finance_data_boundaries_test.dart:78` (حده 700). نُقل الكود إلى جزء من المكتبة نفسها كما فعلت مع `finance_local_schedules.dart`، فصار 690. لم يُرفع الحد.
- لا كلمة عربية جديدة للمستخدم، ولا استيراد جديد بين المزايا، ولا نداء خادم جديد (D85).

## الاختبارات: تسقط بلا الإصلاح وتمر به
`mobile/test/features/finance/phone_plan_not_needed_test.dart` (جديد):

| الاختبار | بلا الإصلاح | بالإصلاح |
|---|---|---|
| `S11 not-needed item expects nothing on a phone plan` | `:198` `Expected: <3400000>` `Actual: <2900000>` | يمر، وكل أرقام الملخص تساوي جواب الخادم في الملف المرجعي |
| `«لا أحتاجه» is kept through a budget save; taken back, the item counts again` | `:264` `Expected: <3000000>` `Actual: <2500000>` | يمر |
| `«لاحقًا» keeps the estimate and is answered for a week` | `:305` `Expected: 'LATER'` `Actual: <null>` | يمر |
| `an item not on the plan is not answered, and none is made` | `:320` `Expected: throws <Instance of 'StateError'>`، `emitted <null>` | يمر |

- **الزرع الأول (العيب الأصلي):** إعادة `return` في `finance_api.budget.dart` و`'notNeeded': false` في `:452`: `00:00 +0 -4: Some tests failed.`
- **الزرع الثاني:** `'suggestion': null` مكان `before?['suggestion']` في `finance_local_data_source.dart:80`: `00:00 +3 -1`، عند `:281` `Expected: 'NOT_NEEDED'` `Actual: <null>`.
- بعد إزالة الزرعين: `git diff` فارغ، والاختبارات تمر.

الخادم، `backend/test/money-plan-fixtures.test.ts`: أُضيف S11 إلى الخطط، واختبار `D174 S11: an item not needed expects nothing` (المتوقع 1600000، والباقي 3400000، وباقي التقدير 500000، و`NOTHING_DUE`، والفرقة `expectedCost` 0 و`costKnown` true). قبل التوليد `pass 5 fail 1` (الملف المرجعي قديم)، وبعد التوليد بـ`WRITE_MONEY_PLAN_FIXTURES=1` `pass 6 fail 0`. و`money_plan_parity_test.dart` 16 من 16 ومنها S11.

## الأوامر ونتائجها (في نسخة العمل)
1. `flutter test test/features/finance/ test/core/offline/offline_contract_test.dart test/core/l10n/aarast_text_sources_test.dart`: `+400: All tests passed!`
2. `dart format --output=none --set-exit-if-changed` على الملفات الخمسة: `0 changed`.
3. `flutter analyze` على الملفات الخمسة: `No issues found!`
4. `node --test scripts/check-mobile-boundaries.test.mjs`: 217 من 217.
5. `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/money-plan-fixtures.test.ts`: 6 من 6.

## ما لم يُشغَّل في نسخة العمل
- البوابات كاملة وكامل `flutter test`: يشغّلها المنسّق على الفرع.
- المشي على الجهاز: الشاشة لا تعرض الجواب على خطة الجوال (السؤال 1). الإثبات على طبقة البيانات وعلى الملخص الذي تقرؤه شاشات المال.

## شاشة البند (اختبار استكشافي مؤقت حُذف بعد تشغيله)
مصدره ونتيجته في `item_screen_probe_test.dart.txt` بجانب هذا الملف.
- في `mobile/lib/features/finance/screens/budget_category_details_screen.dart:93-99` يظهر الزرّان لبند أساسي يأتي من ملخص الرئيسية، أي من G23 على الخادم. رئيسية خطة الجوال بلا أساسيات، فلا يظهر الزرّان.
- `onSaved` في `:235` يطلب `loadDashboard` من الخادم لخطة الجوال، بخلاف `mobile/lib/features/shell/screens/wedding_plan_shell.dart:82` الذي يتخطاه. لا يُوصل إليه اليوم.

## أسئلة لرشاد
1. هل يُعرض «لا أحتاجه» و«لاحقًا» على خطة الجوال وحدها؟ يحتاج قاعدة لبنود الجوال الأساسية (G23 اليوم على الخادم وحده) وتغيير شاشة بصورتها، وقبله يتخطى `onSaved` طلب `loadDashboard` لخطة الجوال.
2. الجواب لا ينتقل عند التسجيل: `mobile/lib/features/onboarding/data/local_plan_migration.dart:423-429` يرسل الاسم والمخصص والتقدير فقط، و`ImportLocalItemAmountDto` (`backend/src/onboarding/dto/import-local-plan.dto.ts:156-166`) بلا حقل له، و`forbidNonWhitelisted` يرفض الزائد. نقله يحتاج حقلًا في الاستيراد أو نداءً بعده.
