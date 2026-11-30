# خريطة مصير الجوال (المواصفة 2026-08-04، السطور 543 إلى 562)

الحالة عند `05b3ca83c`. الأوامر من `cd /d/ && cd /d/projects/aarast/mobile`. بالقراءة وحدها: لا `flutter` ولا رحلات.

| سطر المصدر | المسار القديم | المصير المقصود | الحالة | الأمر الذي أثبتها |
|---|---|---|---|---|
| 549 | `core/**` | يبقى في مكانه | نُقل كما قيل | `git ls-files lib/core \| wc -l` يعيد ملفات، والمجلد باسمه |
| 549 | `core/utils/phone_normalizer.dart` | حل، والمستدعون يستوردون `core/phone/` | نُقل كما قيل | `git ls-files lib/core/utils/phone_normalizer.dart` فارغ، و`git ls-files lib/core/phone/yemeni_phone_normalizer.dart` موجود |
| 550 | `features/auth/utils/yemeni_phone_normalizer.dart` | حل | نُقل كما قيل | `git ls-files lib/features/auth/utils/yemeni_phone_normalizer.dart` فارغ |
| 551 | `shared/models/quote_finance_context.dart` | نقل إلى `features/finance/models/` | غائب | `git ls-files` للمسارين فارغ، و`git grep -l "class QuoteFinanceContext" lib` فارغ؛ الصنف لا وجود له في أي مكان |
| 551 | `shared/models/contact_phone_draft.dart` و`shared/widgets/contact_phone_field.dart` | يبقيان | نُقل كما قيل | `git ls-files` للملفين: موجودان |
| 552 | كل `features/<f>/` | ملف `<f>_api.dart` جامع لكل ميزة | نُقل كما قيل | حلقة `git ls-files lib/features/$f/${f}_api.dart` على الميزات التسع عشرة تعيد 1 لكل واحدة |
| 553 | `features/marketplace/` | تقسيم إلى `marketplace` و`provider_portal` الجديدة | نُقل كما قيل | `git ls-files lib/features/provider_portal \| wc -l` = 54، وفيها `provider_portal_api.dart` |
| 553 | `marketplace_provider.dart` (1,514) | تقسيم على الخط نفسه | نُقل كما قيل | `wc -l lib/features/marketplace/providers/marketplace_provider*.dart`: 492 و347 و430 و438 |
| 554 | `invite_decision_screen.dart` (1,835) | تقسيم، والهدف 700 سطر | بغير ما قيل | `wc -l lib/features/sharing/screens/invite_decision_screen.dart` = 936 |
| 554 | `finance_api.dart` (1,727) | تقسيم | نُقل كما قيل | `wc -l lib/features/finance/data/finance_api*.dart`: أكبرها 590 |
| 554 | `plan_management_screen.dart` (1,497) | تقسيم | نُقل كما قيل | `wc -l` = 313 وجزء منه 305 |
| 554 | `contributor_workspace_view.dart` (1,178) | تقسيم | غائب | `git ls-files lib \| grep contributor_workspace_view` فارغ، و`git grep -l "class ContributorWorkspaceView" lib` فارغ |
| 554 | `task_timeline_screen.dart` (1,114) | تقسيم | نُقل كما قيل | `wc -l lib/features/tasks/screens/task_timeline_screen.dart` = 650 |
| 554 | `auth_controller.dart` (1,068) | تقسيم | بغير ما قيل | الملف الرئيس 344، لكن `auth_controller.sign_in.dart` = 851 فوق الحد |
| 554 | `app_router.dart` (1,064) | تقسيم أشجار المسارات، وحد 700 | بغير ما قيل | `wc -l lib/core/routing/app_router.dart` = 722، وتسعة أجزاء `app_router.*.dart` |
| 554 | هدف الحجم: الملفات المعدلة 700 سطر على الأكثر | 700 | بغير ما قيل | `git ls-files 'lib/*.dart' \| xargs wc -l \| awk '$1>700 && $2!="total"' \| wc -l` = 55 ملفًا من 571 (53 بلا المولّد) |
| 555 | `mobile/test/**`, `integration_test/**` | تعديل مسارات الاستيراد وحدها | بغير ما قيل | البند ARCH-03 في السجل: 293 زوجًا (حفظ × ملف)، لم يُعَد فحصه هنا |
| 556 | `pubspec.yaml` والتبعيات | بلا تغيير | بغير ما قيل | `git log --oneline -- pubspec.yaml \| wc -l` = 28 حفظًا بعد المواصفة (قرارات المنتج) |
| 558-562 | `scripts/check-mobile-boundaries.mjs` (أ): الاستيراد بين الميزات عبر الجامع | يُفحص | نُقل كما قيل | `scripts/check-mobile-boundaries.mjs` موجود، و`ARCHITECTURE.md` السطر 70 «Cross-feature imports target `<feature>_api.dart`»؛ ويمر `--strict` في `npm run`-المكافئ للجوال (انظر REQ-1188) |
| 558-562 | (ب): `core/` لا يستورد `features/` | يُفحص | نُقل كما قيل | `grep -n "sourceArea === 'core'" scripts/check-mobile-boundaries.mjs` يعيد السطر 646 |
| 558-562 | (ج): قائمة اعتماديات معلنة لكل ميزة في `ARCHITECTURE.md` | تُفحص | غائب | `grep -n "allowedFeatureEdges" scripts/check-mobile-boundaries.mjs` فارغ (وهو موجود في لوحة الإدارة `admin-web/scripts/admin-boundaries.contract.mjs:37`)؛ البند ARCH-07 |
| 562 | تشغيله في وظيفة الجوال بـCI | يُشغَّل | نُقل كما قيل | `grep -n "check-mobile-boundaries" .github/workflows/ci.yml` يعيد السطرين 170 و172 |
