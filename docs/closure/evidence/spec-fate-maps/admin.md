# خريطة مصير لوحة الإدارة (المواصفة 2026-08-04، السطور 564 إلى 578)

الحالة عند `05b3ca83c`. الأوامر من `cd /d/ && cd /d/projects/aarast/admin-web`.

| سطر المصدر | المسار القديم | المصير المقصود | الحالة | الأمر الذي أثبتها |
|---|---|---|---|---|
| 568 | `api/client.ts` (+اختباره) | نقل إلى `platform/api/` | نُقل كما قيل | `git ls-files src/platform/api` يعيد `client.ts` و`client.test.ts` (و`query.ts`)، و`git ls-files src/api` فارغ |
| 569 | `api/admin.ts` | تقسيم إلى `features/<area>/api.ts` | نُقل كما قيل | `git ls-files src/features \| grep "/api.ts"` يعيد audit وauth وcatalog وdashboard وmoderation وproviders وusers |
| 570 | `api/auth.ts` (+اختباره) | نقل إلى `features/auth/api.ts` | بغير ما قيل | `features/auth/api.ts` موجود، لكن `git ls-files src \| grep "api.test"` فارغ: لا اختبار له بهذا الاسم |
| 571 | `auth/*` (9) + `LoginPage` | نقل إلى `features/auth/` | نُقل كما قيل | `git ls-files src/features/auth` يعيد `LoginPage.tsx` و`AuthProvider.tsx` و`RequireAdmin.tsx` وغيرها، و`git ls-files src/auth` فارغ |
| 572 | `components/*` (24) | نقل إلى `design_system/` | بغير ما قيل | `git ls-files src/components` فارغ، لكن `git ls-files src/design_system` ع=7 فقط؛ والباقي وزع على الميزات (`strict components=0` يثبت أنه لا استيراد من المجلد القديم) |
| 572 | `ErrorBoundary` | إلى `platform/` | نُقل كما قيل | `git ls-files src/platform/errors` يعيد `ErrorBoundary.tsx` واختباره |
| 573 | `layout/*` (3) | يبقى | نُقل كما قيل | `git ls-files src/layout` ع=11 |
| 574 | `pages/*` | حل إلى `features/{dashboard,users,providers,catalog,moderation,notifications,audit}` | نُقل كما قيل | `git ls-files src/pages` فارغ، والمجلدات الست موجودة تحت `src/features/` |
| 574 | ميزة `notifications` في اللوحة | `features/notifications/` | غائب | `ls src/features` لا يعيد `notifications`؛ و`git ls-files src \| grep -i notif` فارغ: لا صفحة إشعارات في اللوحة؛ وتقول `docs/backend/API_CONTRACT.md:4081-4083` إن المسارات الخمسة والصفحة أُزيلت بقرار D56 (B4) |
| 575 | `App.tsx`, `main.tsx`, `styles/`, `test/setup.ts` | مسارات ثابتة | نُقل كما قيل | `git ls-files src/App.tsx src/main.tsx src/styles src/test/setup.ts` يعيد الأربعة |
| 577 | كل الملفات تحت `admin-web/src/` | تحتها | نُقل كما قيل | `git ls-files src \| wc -l` = 109، كلها تحت `src/` |
| 577-578 | مسارات اللوحة بلا تغيير، و`ADMIN_ROUTES.md` يتجدد مطابقًا | مطابق | نُقل كما قيل | `node scripts/docs-sync.mjs --check` من جذر المستودع يعيد `OK — drift=0 errors=0 (check mode)` |
| 578 | حدود اللوحة | `--strict` | نُقل كما قيل | `cd admin-web && node scripts/admin-boundaries.mjs --strict` يعيد `Admin boundary scan passed (strict: api=0, auth=0, components=0, pages=0)` |
