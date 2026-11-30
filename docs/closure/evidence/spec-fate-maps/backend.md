# خريطة مصير ملفات الخادم (المواصفة 2026-08-04، السطور 463 إلى 527)

الحالة عند `05b3ca83c` (كود الفرع مطابق له). كل أمر يُشغَّل من `cd /d/ && cd /d/projects/aarast/backend`. «ع» يعني عدد الملفات المتتبعة بـ`git ls-files <مسار> | wc -l`.

| سطر المصدر | المسار القديم | المصير المقصود | الحالة | الأمر الذي أثبتها |
|---|---|---|---|---|
| 471 | `main.ts` | يبقى | نُقل كما قيل | `git ls-files src/main.ts` يعيد المسار نفسه |
| 472 | `app.module.ts` | إعادة كتابة: يستورد platform و13 وحدة | بغير ما قيل | `grep -n "from \"\./" src/app.module.ts`: 13 وحدة من `modules/`، ومعها استيراد من جذور قديمة (`./guests/rsvp-throttle` و`./admin/admin-audit.interceptor` و`./application-composition/...`) |
| 473 | `health.controller.ts` + `health/` | دمج في `platform/health/` | نُقل كما قيل | `git ls-files src/platform/health` ع=4، و`git ls-files src \| grep -E "^src/health"` فارغ |
| 477 | `common/config/*` | نقل إلى `platform/config/` | نُقل كما قيل | `git ls-files src/platform/config` ع=4 |
| 478 | `common/filters`, `common/http`, `common/pagination` | نقل إلى `platform/http/` | نُقل كما قيل | `git ls-files src/platform/http` ع=9 |
| 479 | `common/idempotency/*` | نقل إلى `platform/idempotency/` | نُقل كما قيل | `git ls-files src/platform/idempotency` ع=6 |
| 480 | `common/observability/*` | نقل إلى `platform/observability/` | نُقل كما قيل | `git ls-files src/platform/observability` ع=6 |
| 481 | `common/redis/*` | نقل إلى `platform/redis/` | نُقل كما قيل | `git ls-files src/platform/redis` ع=2 |
| 482 | `common/prisma/serializable-transaction.ts` | نقل إلى `platform/database/` | نُقل كما قيل | `git ls-files src/platform/database/serializable-transaction.ts` موجود |
| 483 | `common/validation/money.ts` | إعادة كتابة إلى `shared-kernel/money/` | نُقل كما قيل | `git ls-files src/shared-kernel/money` ع=2 (`money.ts` و`currency.ts`) |
| 484 | `common/phone/phone-normalizer.ts` | نقل إلى `shared-kernel/phone/` | نُقل كما قيل | `git ls-files src/shared-kernel/phone` ع=2 |
| 485 | `common/privacy/review-identity.ts` | نقل إلى `shared-kernel/privacy/` | نُقل كما قيل | `git ls-files src/shared-kernel/privacy` ع=3 |
| 486 | `common/time/business-day.ts` | نقل إلى `shared-kernel/time/` | نُقل كما قيل | `git ls-files src/shared-kernel/time` ع=3 |
| 487 | `common/admin/admin-permissions.ts` | نقل إلى `modules/backoffice/domain/` | نُقل كما قيل | `git ls-files src/modules/backoffice/domain` ع=1 |
| 488 | `common/` (المجلد) | حل | نُقل كما قيل | `git ls-files src/common` فارغ |
| 489 | `prisma/prisma.{module,service}.ts` | نقل إلى `platform/database/`، ويُحذف `@Global()` | نُقل كما قيل | `git ls-files src/platform/database` ع=4، و`git grep -n "@Global()" -- src` فارغ |
| 490 | `outbox/*` (7) | نقل إلى `platform/outbox/` | نُقل كما قيل | `git ls-files src/platform/outbox` ع=10، و`git ls-files src/outbox` فارغ |
| 491 | `auth/auth.service.ts` | تقسيم إلى حالات استخدام في `identity/application/` | بغير ما قيل | `git ls-files src/modules/identity/application` ع=0؛ الملف سليم في `src/modules/identity/internal/auth/auth.service.ts` |
| 492 | `auth/auth.controller.ts` + `auth/dto/*` | نقل إلى `identity/api/` | نُقل كما قيل | `git ls-files src/modules/identity/api` ع=31، و`git ls-files src/auth` فارغ |
| 493 | `auth/jwt-*.ts` والحراس و`current-user.decorator.ts` و`safe-user.ts` | نقل إلى `identity/public/` | نُقل كما قيل | `git ls-files src/modules/identity/public` ع=35 فيها `jwt-auth.guard.ts` و`jwt-session.guard.ts` و`current-user.decorator.ts` و`safe-user.ts` و`access-token-scope.ts` |
| 494 | `auth/login-throttle*`, `otp-dispatch-quota*`, `auth-challenge-cleanup.scheduler.ts` | إعادة كتابة إلى `identity/{domain,infrastructure}/` | بغير ما قيل | `git ls-files src/modules/identity/domain` ع=0؛ المستودعان في `identity/infrastructure/` والخدمات والمجدولات في `identity/internal/auth/` |
| 495 | `auth/auth-error.ts`, `refresh-token-policy.ts`, `jwt-secret.ts`, `otp-channel.ts` | نقل إلى `identity/domain/` | بغير ما قيل | `identity/domain` ع=0؛ `auth-error.ts` في `identity/public/`، والثلاثة الباقية في `identity/internal/auth/` |
| 496 | `auth/openwa-otp-config.ts`, `openwa-transient-text.ts`, `whatsapp-otp-config.ts` | نقل إلى `platform/otp-transport/` | نُقل كما قيل | `git ls-files src/platform/otp-transport` ع=6 |
| 497 | `users/users.service.ts` | إعادة كتابة إلى `identity/application/` ومنافذ المحو | بغير ما قيل | `identity/application` ع=0؛ الخدمة (833 سطرًا) في `identity/internal/profile/users.service.ts`، و`identity/infrastructure/account-erasure.repository.ts` موجود، والاسم `AccountErasurePort` غائب (`git grep -l AccountErasurePort -- src` فارغ) لكن منافذ المحو موجودة بأسماء أخرى: `git ls-files src/modules \| grep erasure.port` يعيد `plan-erasure` و`collaboration-erasure` و`marketplace-erasure` و`messaging-erasure` و`notifications-erasure` |
| 498 | `users/*` الباقي | نقل إلى `identity/api/` و`identity/domain/` | بغير ما قيل | `git ls-files src/users` فارغ؛ ما نُقل في `identity/internal/profile/` (9 ملفات) و`identity/api/`، و`identity/domain` ع=0 |
| 499 | `me/me.controller.ts` | دمج في `identity/api/me.controller.ts` وحل `me/` | نُقل كما قيل | `git ls-files src/modules/identity/api/me.controller.ts` موجود، و`git ls-files src/me` فارغ |
| 500 | `contexts/*` | منفذ إلى `identity/application/resolve-contexts.usecase.ts` | بغير ما قيل | `git ls-files src \| grep resolve-contexts` فارغ؛ `contexts.service.ts` في `identity/internal/profile/` و`contexts.controller.ts` في `identity/api/` |
| 501 | `wedding-plans/wedding-plans.service.ts` | تقسيم ومنفذ إلى `planning/application/` | باقٍ | `git ls-files src/wedding-plans` ع=8، و`git ls-files src/modules/planning/application` ع=0 |
| 502 | `wedding-plans/*` الباقي | نقل إلى `planning/{api,domain}/` | باقٍ | `git ls-files src/modules/planning/api` ع=0 |
| 503 | `onboarding/*` | دمج في `planning/application/complete-onboarding.usecase.ts` وحل `onboarding/` | باقٍ | `git ls-files src/onboarding` ع=6 |
| 504 | `money/*`, `budget-categories/*`, `wedding-costs/*` | حل إلى `modules/finance/`، وتقسيم `wedding-costs.service.ts` إلى ستة حالات استخدام على الأكثر | باقٍ | ع=8 و5 و14 في الجذور الثلاثة؛ `wc -l src/wedding-costs/wedding-costs.service.ts` = 2655 سطرًا؛ و`finance/domain` فيه 13 ملفًا |
| 505 | `sharing/sharing.service.ts` | تقسيم إلى `collaboration/application/invites` و`.../members` | بغير ما قيل | `git ls-files src/sharing` فارغ، و`collaboration/application` ع=0؛ الملف كله في `collaboration/internal/sharing.service.ts` |
| 506 | `sharing/permission.service.ts`, `plan-permissions.ts` | إعادة كتابة إلى `collaboration/domain/permissions/` | بغير ما قيل | `collaboration/domain` ع=0؛ الملفان في `collaboration/internal/` |
| 507 | `sharing/invitation-delivery.service.ts` | منفذ إلى `collaboration/infrastructure/` | بغير ما قيل | الملف في `collaboration/internal/invitation-delivery.service.ts` |
| 508 | `sharing/invite-access.service.ts` + dto (6) | نقل إلى `collaboration/{application,api}/` | بغير ما قيل | الخدمة في `collaboration/internal/`، والمستودع في `collaboration/infrastructure/invite-access.repository.ts` |
| 509 | `contribution-history/*` (7) | نقل إلى `collaboration/contributions/` | بغير ما قيل | `git ls-files src/contribution-history` فارغ؛ الملفات موزعة على `collaboration/api` و`internal` و`infrastructure`، ولا مجلد `contributions/` |
| 510 | `tasks/*` | إعادة كتابة إلى `modules/tasks/` بأربع طبقات وتقسيم الخدمة | باقٍ | `git ls-files src/tasks` ع=11؛ `modules/tasks` فيه `infrastructure` (2) و`public` فقط |
| 511 | `guests/*` | إعادة كتابة إلى `modules/guests/` بأربع طبقات | باقٍ | `git ls-files src/guests` ع=13؛ `modules/guests` فيه `domain` و`infrastructure` و`public` |
| 512 | `marketplace/quote-*.ts` (7) | نقل ومنفذ إلى `marketplace/application/quotes/` | باقٍ | `git ls-files src/marketplace \| grep quote-` تعيد الملفات في الجذر القديم، و`modules/marketplace/application` ع=0 |
| 513 | `marketplace/quote-cost-category.ts` | نقل إلى `finance/domain/cost-category-matching.ts` | نُقل كما قيل | `git ls-files src/modules/finance/domain/cost-category-matching.ts` موجود، والقديم غائب |
| 514 | `marketplace/yemen-administrative.presenter.ts` | نقل إلى `catalog/api/` | باقٍ | `git ls-files src/marketplace/yemen-administrative.presenter.ts` موجود، و`modules/catalog/api` ع=0 |
| 515 | `marketplace/marketplace.service.ts` وغيرها | تقسيم ومنفذ إلى الطبقات الأربع | باقٍ | `git ls-files src/marketplace` ع=48، والخدمة 1023 سطرًا |
| 516 | `provider-dashboard/*` (14) | دمج في `marketplace/` وحل المجلد | باقٍ | `git ls-files src/provider-dashboard` ع=20 |
| 517 | `conversations/*` (11) | إعادة كتابة إلى `modules/messaging/` | باقٍ | `git ls-files src/conversations` ع=12؛ `modules/messaging` فيه `infrastructure` و`internal` و`public` |
| 518 | `notifications/*` (4) | إعادة كتابة إلى `modules/notifications/` | باقٍ | `git ls-files src/notifications` ع=5 |
| 519 | `push/*` (7) | دمج في `notifications/infrastructure/push/` وحل المجلد | باقٍ | `git ls-files src/push` ع=4 |
| 520 | `media/*` (9) | نقل إلى `modules/media/` بأربع طبقات | باقٍ | `git ls-files src/media` ع=7 |
| 521 | `dashboard/*` (8) | منفذ إلى `modules/insights/` | باقٍ | `git ls-files src/dashboard` ع=21 |
| 522 | `timeline/*` (3) | دمج في `insights/application/timeline.query.ts` وحل المجلد | باقٍ | `git ls-files src/timeline` ع=2 |
| 523 | `admin/*` (25) | إعادة كتابة إلى `modules/backoffice/` | باقٍ | `git ls-files src/admin` ع=38 |
| 524 | `prisma/seed.ts` | تقسيم إلى مدخل رفيع ودوال لكل وحدة | بغير ما قيل | `git ls-files backend/prisma/seed.ts` فارغ؛ المدخل `prisma/demo-seed.ts` و`prisma/demo-seed/` (7 ملفات)، و`prisma.config.ts:12` يشير إليه |
| 526-527 | ملفات غير مذكورة | تتبع صف أبيها | باقٍ | `git ls-files src/catalogs` ع=6 و`src/application-composition` ع=1 جذران لا صف لهما في الجدول؛ لم يُنقلا |

الجذور القديمة الباقية في `backend/src` (من `git ls-files`): admin 38، application-composition 1، budget-categories 5، catalogs 6، conversations 12، dashboard 21، guests 13، marketplace 48، media 7، money 8، notifications 5، onboarding 6، provider-dashboard 20، push 4، tasks 11، timeline 2، wedding-costs 14، wedding-plans 8. المجموع 229 ملفًا، مقابل 361 ملفًا في `src/modules`.
