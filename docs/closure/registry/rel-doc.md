# الإصدار والوثائق

بنود تقارير وكيلي REL وDOC.

### REL-01: WhatsApp OTP has a single point of failure: one person's server, an unofficial channel, no fallback
- الجزء: الإصدار والنشر
- الخطورة: حرجة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/rel.txt (السطر 22)
- الملفات: `deploy/aws/compose.yml:208` (`AUTH_OTP_MODE: openwa` hardcoded, no `WHATSAPP_*` passed); `deploy/aws/release.ps1:15` (`rk@[ip]`); `go-live.ps1:65`; `docs/deployment/OPENWA_OTP_MVP.md:11-21`; STATUS «البيئة»
- السبب الجذري: The interim transport became permanent. The channel is fixed in compose, not in configuration.
- الحل الجذري: Move OTP to an owner-held official channel (Meta Cloud API or an SMS provider). Until then, configure email sign-in as a second channel. Make `AUTH_OTP_MODE` and `WHATSAPP_*` host variables in compose. Move OpenWA off the personal host, with the key held in escrow.
- الدليل: ما زالت قائمة على 05b3ca83c: deploy/aws/compose.yml:208 فيه `AUTH_OTP_MODE: openwa` مكتوبًا بلا متغير، ولا `WHATSAPP_*` في compose كله (grep بلا نتيجة). deploy/aws/release.ps1:15 يضع هدف SSH إلى rk-server افتراضيًا، و deploy/aws/go-live.ps1:65 يعيد تشغيل OpenWA عبر SSH على rk-server. OPERATIONS.md وSTATUS.md (قسم البيئة) يقولان إن قرص OpenWA يبقى مقفلًا بعد إعادة التشغيل ومفتاحه على جهاز المالك. الإنتاج على a3e6fe82d فيه الحالة نفسها (compose.yml:208 لم يتغير بين a3e6fe82d و05b3ca83c). انظر NEW-939 (التحول إلى القناة الرسمية ليس تبديل إعداد) وNEW-938 (توقف OpenWA يصرف الحصة بلا قاطع) وNEW-940 (المراقبة وتعارض الإنذار مع STATUS)، من `studies/openwa.md` (2026-12-05)
- إثبات الإغلاق: يوقَف OpenWA ثم يُسجَّل حساب جديد ويُدخَل عبر القناة الثانية؛ و `/ready` يقول `openwa: down` ويصل تنبيه
- المرحلة: P-OPS
- معيار القبول: AUTH_OTP_MODE ومتغيرات WHATSAPP_* تُقرأ من بيئة المضيف في compose، وقناة ثانية (بريد أو قناة رسمية) تعمل والخادم القديم متوقف
- المتطلب الخارجي: قرار المالك وإجراؤه: اختيار قناة رموز رسمية (Meta Cloud API أو مزوّد رسائل نصية) على رقم وحساب يملكهما، وضبط مزوّد بريد SMTP؛ ثم نقل OpenWA من الخادم الشخصي وحفظ مفتاح القرص عند طرف ثانٍ
- حالة الوكيل: partial
- خطورة الوكيل: critical

### REL-02: No owned domain: installed apps would be pinned to an IP, and defaults point at the old personal domain
- الجزء: الإصدار والنشر
- الخطورة: حرجة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/rel.txt (السطر 23)
- الملفات: `deploy/aws/Caddyfile:14-20` (IP cert, `profile shortlived`); `docs/handover/README.md` (API `https://[ip]`); `guest-rsvp.service.ts:121`, `invitation-delivery.service.ts:20`, `app_router.dart:214`, `admin-web/src/platform/api/client.ts:5`, `admin-web/Dockerfile:5,28`, `build.gradle.kts:385`, `Runner.entitlements` (`aarast.shadowgardn.com`); `privacy.html:8` canonical; `STORE_RELEASE.md:119` and `STORE_LISTING.md:91` say that host "reaches the old rk-server"
- السبب الجذري: Domain never bought. Developer defaults were left in the code.
- الحل الجذري: Buy an owner-held domain. Set `AARAST_PUBLIC_ORIGIN`/`AARAST_SITE_HOST`/`AARAST_API_HOST` to it and build the store app against it. Remove the `shadowgardn` defaults so code fails closed instead.
- الدليل: ما زالت قائمة على 05b3ca83c: shadowgardn في الكود الذي يصل الناس: backend/src/guests/guest-rsvp.service.ts:123، backend/src/modules/collaboration/internal/invitation-delivery.service.ts:20، admin-web/Dockerfile:5 و28، admin-web/src/platform/api/client.ts:5، mobile/android/app/build.gradle.kts:109-114 و385، mobile/ios/Runner/Runner.entitlements:11، mobile/lib/core/routing/app_router.dart:214، deploy/public-site/privacy.html:8. وتبقى deploy/aws/Caddyfile:14-20 على شهادة عنوان رقمي قصيرة العمر (profile shortlived). docs/deployment/STORE_RELEASE.md:119 يقول إن النطاق القديم ما زال يصل خادم rk-server. عدد الملفات التي فيها النطاق القديم 53 ملفًا خارج الأرشيف والإغلاق والخطط (git grep -l shadowgardn على 05b3ca83c)
- إثبات الإغلاق: git grep shadowgardn لا يجد شيئًا خارج بيئة الاختبار والاختبارات؛ و assetlinks يتحقق على جهاز حقيقي بنطاق يملكه المشروع
- المرحلة: P-RELEASE
- معيار القبول: نطاق يملكه المشروع تُضبط به AARAST_PUBLIC_ORIGIN وAARAST_SITE_HOST وAARAST_API_HOST، ويُبنى تطبيق المتجر عليه، ولا افتراضي shadowgardn في الكود (الافتراضي يفشل مغلقًا)
- المتطلب الخارجي: المالك يشتري النطاق ويثبّته (سجلات DNS للخادم والموقع واللوحة) قبل نشر Google Play
- حالة الوكيل: partial
- خطورة الوكيل: critical (launch)

### REL-03: The documented "force update" switch (`MIN_CLIENT_CONTRACT`) never reaches the server
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/rel.txt (السطر 24)
- الملفات: `deploy/aws/compose.yml:168-231` (backend `environment:` lacks it, and there is no `env_file`); `client-contract.ts:17-26`; `docs/handover/OPERATIONS.md:74-82`; DECISIONS D93
- السبب الجذري: The variable was added in code and docs, but never wired into the deploy. No test ties the documented knobs to compose.
- الحل الجذري: Add `MIN_CLIENT_CONTRACT: ${MIN_CLIENT_CONTRACT:-0}`. Add a check in `release-contract.test.mjs` that every operator variable named in OPERATIONS/ENVIRONMENT appears in compose.
- الدليل: أُصلحت في 4fca1c205 (2026-11-29): deploy/aws/compose.yml:230 فيه الآن `MIN_CLIENT_CONTRACT: ${MIN_CLIENT_CONTRACT:-0}` داخل خدمة backend. أُعيد الفحص: node --test deploy/aws/release-contract.test.mjs (من D:\projects\aarast): 19 من 19 نجحت على 05b3ca83c، 2026-11-30، ومنها اختبار «every backend setting the runbook names reaches the backend container». وزُرع العطل فعليًا في نسخة معزولة (git archive لـ05b3ca83c إلى مجلد مؤقت، لأن worktree رفضه نظام الأذونات): حذف سطر MIN_CLIENT_CONTRACT من نسخة compose.yml ثم تشغيل الاختبار الحقيقي نفسه فسقط «every backend setting the runbook names reaches the backend container» (نجح 18 وفشل 1)، وبعد الاسترجاع نجح 19 من 19. محفوظ في docs/closure/evidence/REL-03/ (command.txt وbase.txt وresult.txt وchange.patch). الإنتاج على a3e6fe82d لا يحمل هذا السطر (4fca1c205 ليس سلفًا له)، فالمفتاح لا يعمل هناك حتى النشر القادم. أساس بقاء «عالية» (حكم المنسّق 2026-11-30، القاعدة E): كان `LIVE_RISKS.md` يخفضها لأن رقم العقد في التطبيق 1 فلا أثر لإجبار التحديث حتى بعد النشر؛ وتلك واقعة عيب مستقل هو `NEW-505`، لا تحد أثر هذا العيب: إن أُصلح `NEW-505` وحده بقي المفتاح لا يصل الخادم، فالإجبار يحتاج الإصلاحين، ولا يخفض أحدهما درجة الآخر. وهذا خلاف `MOB-05`، حيث الواقعة (جوال مكسور الحماية أو مسروق مفتوح) تحد الوصول إلى العيب نفسه
- إثبات الإغلاق: بعد النشر القادم: `docker compose config` على الخادم يُظهر القيمة، ومع ضبطها على 2 يردّ الخادم 426 على طلب برأس X-Aarast-Contract: 1
- المرحلة: P-OPS
- معيار القبول: كل متغير يذكره دليل التشغيل ويقرؤه الخادم يمر عبر compose إلى الحاوية، واختبار العقد يفشل إن سقط واحد (متحقق على 05b3ca83c)
- حالة الوكيل: wrong-logic
- خطورة الوكيل: high

### REL-04: Deploy, rollback, restore and settings scripts run only on the owner's Windows PC
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 25)
- الملفات: `C:\Program Files\Amazon\AWSCLIV2\aws.exe` hardcoded in `go-live.ps1:32`, `release.ps1:30`, `restore.ps1:25`, `rollback.ps1:24`, `sign-in-settings.ps1:19`; `openwa-host-sync.ps1:24` (Git Bash path), `:20` (`rk-server`); `go-live.ps1:12,65` (needs the `rk-server` SSH alias); `release.ps1:14-15` defaults (sslip host, `rk@[ip]`)
- السبب الجذري: Scripts were written for one workstation.
- الحل الجذري: Resolve `aws` with `Get-Command`. Make the hosts required parameters. Document the SSH config. Better: run the release as a GitHub Actions job with an OIDC role.
- الدليل: ما زالت قائمة على 05b3ca83c: مسار aws.exe مكتوب في deploy/aws/go-live.ps1:32 وrelease.ps1:30 وrestore.ps1:25 وrollback.ps1:24 وsign-in-settings.ps1:19. deploy/aws/release.ps1:15 يضع هدف SSH إلى rk-server افتراضيًا (`rk@[ip]`)، و go-live.ps1:12 و65 يشترطان اسم rk-server في إعداد SSH. لا أثر لها على التشغيل (أدوات المشغّل) فحالة الإنتاج لا تنطبق
- إثبات الإغلاق: تشغيل release.ps1 من pwsh على لينكس وليس فيه إلا aws وgh وssh مضبوطة
- المرحلة: P-RELEASE
- معيار القبول: aws يُحلّ بـGet-Command، والمضيفات معاملات مطلوبة بلا افتراض شخصي، وإعداد SSH موثّق، أو يعمل الإصدار كمهمة في GitHub Actions بدور OIDC
- حالة الوكيل: broken (for anyone else)
- خطورة الوكيل: high (handover)

### REL-05: Environment variables are undocumented, and `.env.example` is wrong about itself
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 26)
- الملفات: `backend/.env.example`؛ `backend/test/env-example-coverage.test.ts`؛ `docs/handover/ENVIRONMENT.md` (جدول الجوال ومتغيرات GitHub)؛ `.github/workflows/release-images.yml:42-46`
- السبب الجذري: D139 added variables without updating the docs. Nothing derives the docs from the code.
- الحل الجذري: One generated list that feeds the example and the docs. Add a test comparing env reads in `src` against `.env.example`.
- الدليل: أُصلح جزء الخادم في 4fca1c205: backend/.env.example فيه الآن متغيرات D139 ومتغيرات Firebase للإدارة. من backend: node --test -r ts-node/register test/env-example-coverage.test.ts: 2 من 2 نجحا على 05b3ca83c، 2026-11-30 (اختبار في الاتجاهين: كل متغير يقرؤه الخادم مذكور في المثال، وكل متغير في المثال يقرؤه الخادم أو سكربتاته). ENVIRONMENT.md يذكر الآن AUTH_GOOGLE_CLIENT_IDS وAUTH_EMAIL_* وAUTH_APPLE_* وOTP_GLOBAL_DAILY_LIMIT وFIREBASE_EXPECTED_PROJECT_ID وMIN_CLIENT_CONTRACT وAARAST_GOOGLE_SERVER_CLIENT_ID وSENTRY_*. الباقي: جدول الجوال في docs/handover/ENVIRONMENT.md لا يذكر AARAST_INVITE_SCHEME (يقرؤه mobile/android/app/build.gradle.kts:106 وapp_router.dart:217) ولا AARAST_GOOGLE_IOS_CLIENT (mobile/ios/Flutter/GoogleSignIn.xcconfig:8)، ولا متغيرات GitHub التي يقرؤها release-images.yml:42-46 (AARAST_AWS_API_BASE_URL وAARAST_LEGAL_ENTITY وAARAST_SUPPORT_EMAIL وAARAST_GOVERNING_LAW) (عدّ ظهورها في ENVIRONMENT.md: صفر لكل واحد). لا اختبار يربط جداول الجوال والـCI بالكود أساس خفض الخطورة من عالية إلى متوسطة: الأثر على تهيئة فريق جديد لا على المستخدمين، ومثال الخادم صار محروسًا باختبار.
- إثبات الإغلاق: اختبار يفشل عند حذف متغير من المثال (متحقق للخادم)، وجدول الجوال والـCI في ENVIRONMENT.md يطابق ما تقرؤه build.gradle.kts وrelease-images.yml
- المرحلة: P-HANDOVER
- معيار القبول: كل متغير يقرؤه الخادم والبناء والـCI مذكور باسمه في مثال البيئة أو في ENVIRONMENT.md، واختبار يمنع الانحراف للخادم
- حالة الوكيل: broken
- خطورة الوكيل: high (handover)

### REL-06: No from-zero local setup, and the example breaks admin login locally
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 27)
- الملفات: `backend/.env.example:57` `CORS_ORIGINS=http://localhost:5173`, while `admin-web/vite.config.ts:18-21` serves `[ip]:5174`; `cors-origins.ts:6-8` (an explicit list replaces the dev pattern). `docs/backend/README.md` (2026-08-31) and `docs/frontend/MOBILE.md` (2026-08-11) have no `docker compose up`, copy `.env`, MinIO values for `AARAST_MEDIA_*`, `migrate deploy`, `seed`, `flutter run`/`adb reverse` steps. No `admin-web/.env.example`.
- السبب الجذري: Docs were never written as onboarding.
- الحل الجذري: Add one SETUP section with the exact commands. Set `CORS_ORIGINS=` empty, or to the vite origin.
- الدليل: أُصلحت في 4fca1c205: backend/.env.example:63 `CORS_ORIGINS=` فارغ، و backend/src/platform/config/cors-origins.ts يسمح بكل منفذ على localhost وعلى عنوان الحلقة المحلية حين يكون فارغًا خارج الإنتاج (قرأت الدالة: الأسطر 1-17)، فلوحة الإدارة على منفذها المحلي 5174 تُقبل. docs/SETUP.md (106 سطرًا) فيه docker compose up لخدمات db وredis وmedia وmedia-init (وهي أسماء الخدمات الفعلية في docker-compose.yml:4-59)، ونسخ .env، وقيم AARAST_MEDIA_*، و prisma migrate deploy، و npm run seed و start:dev (موجودتان في backend/package.json:95،97)، وflutter run مع adb reverse. لم يُشغَّل الطريق كله من نسخة نظيفة (لا حاوية ولا هاتف في هذه المرحلة)، ولا يوجد admin-web/.env.example (SETUP.md يذكر VITE_API_BASE_URL نصًّا) (فُحص على 05b3ca83c، 2026-11-30) أساس خفض الخطورة من عالية إلى متوسطة: الأثر على التهيئة المحلية فقط، وقد وُثقت الخطوات في docs/SETUP.md وأُصلح مثال CORS.
- إثبات الإغلاق: نسخة نظيفة من المستودع تصل إلى دخول اللوحة ودخول التطبيق باتباع docs/SETUP.md وحده (يُجرى في مرحلة التسليم)
- المرحلة: P-HANDOVER
- معيار القبول: خطوات التشغيل المحلي من الصفر في ملف واحد وتعمل حرفيًا، ومثال CORS لا يحجب اللوحة
- حالة الوكيل: broken
- خطورة الوكيل: high (handover)

### REL-07: The Android store build exists only on one Windows workstation
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 28)
- الملفات: No Gradle or Flutter build job in `.github/workflows/ci.yml`; STATUS «مفتوح عمدًا» (no AAB CI job); `scripts/build-android-release.ps1:51-89` (Windows PowerShell, omits `AARAST_GOOGLE_SERVER_CLIENT_ID`, so `native_account_provider.dart:69-86` hides Google sign-in); `gradle.properties` `-Xmx8G`
- السبب الجذري: Release tooling was built around one machine.
- الحل الجذري: Add a CI job that builds a signed AAB from secrets on Ubuntu. Add the Google define, failing when the server has Google on.
- الدليل: أُصلح جزء الإشارة إلى Google في 4fca1c205: scripts/build-android-release.ps1:80-83 يمرر AARAST_GOOGLE_SERVER_CLIENT_ID حين يُضبط، ويطبع تنبيهًا أن النسخة بلا Google إن لم يُضبط (لا يفشل البناء حين يكون Google مفعّلًا على الخادم). والباقي قائم: لا مهمة بناء أندرويد ولا Gradle ولا AAB في .github/workflows/ci.yml (grep لـbundle وaab وflutter build لا يجد غير تنزيل Gradle للفحص في السطور 206-209)، والبناء يتم على جهاز ويندوز واحد (build-android-release.ps1 بـPowerShell) (فُحص على 05b3ca83c، 2026-11-30)
- إثبات الإغلاق: ملف AAB موقّع من مهمة CI على Ubuntu، وبصمة keytool منه تطابق assetlinks.json
- المرحلة: P-RELEASE
- معيار القبول: مهمة CI تبني AAB موقّعًا من أسرار GitHub، والبناء يفشل إن كان Google مفعّلًا على الخادم وغاب تعريفه
- المتطلب الخارجي: أسرار التوقيع وSentry في GitHub بيد المالك (ملف التوقيع وكلمات مروره وحساب Sentry)
- حالة الوكيل: partial
- خطورة الوكيل: high (handover)

### REL-08: Critical accounts and keys are not owned or escrowed
- الجزء: الإصدار والنشر
- الخطورة: حرجة
- الحالة: متطلب خارجي
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 29)
- الملفات: `docs/handover/ACCOUNTS.md:9-20`: Play, domain, Meta, Sentry and Anthropic not created; AWS, Firebase and GitHub "to be transferred". Upload keystore at `mobile/android/aarast-upload.jks` (git-ignored, location of its backup undocumented). Host secrets only in `/opt/aarast/app/.env` and same-account EBS snapshots (`prepare-env.sh`).
- السبب الجذري: Interim setup was never formalised.
- الحل الجذري: Owner-held accounts. Keystore in two encrypted locations plus Play App Signing. Host `.env` mirrored to SSM SecureString.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/handover/ACCOUNTS.md (بعد تحديثه في 4c402c0a6) يقول إن حساب Google Play لم يُنشأ، وSentry لم يُضبط، وAnthropic لم يُنشأ، وMeta لم يُفعَّل، والدومين مؤقت، وAWS وFirebase وGitHub «تُنقل». مفتاح التوقيع mobile/android/aarast-upload.jks خارج git (.gitignore) ولا موضع لنسخته في الوثائق. أسرار المضيف في /opt/aarast/app/.env ولقطات القرص في الحساب نفسه فقط (deploy/aws/host/prepare-env.sh). لا فحص محلي يغلقها: هي حسابات ومفاتيح بيد المالك. أساس «حرجة» (المهمة 17، 2026-11-30): مكرره RA-OP-03 (مفتاح التوقيع على جهاز واحد) درجته في الأرشيف «مانع» بحكم المالك نفسه (`registry/archive.md`، سطر «درجة الأرشيف»)، ولا أساس مكتوبًا هنا لدرجة أدنى، فتُرفع إلى درجة مكرره (القاعدة E)
- إثبات الإغلاق: يُبنى مضيف جديد من SSM ونسخة احتياطية في حساب المالك، ومفتاح التوقيع في موضعين مشفّرين مع Play App Signing
- المرحلة: P-HANDOVER
- معيار القبول: قائمة الحسابات في ACCOUNTS.md كلها باسم المالك مع مواضع النسخ، ونسخ الأسرار في SSM SecureString
- المتطلب الخارجي: المالك ينقل حسابات AWS وFirebase وGitHub ويفتح Google Play وSentry وMeta، ويحفظ مفتاح التوقيع في موضعين مشفّرين، ويفعّل Play App Signing، ويعكس .env المضيف إلى SSM SecureString
- حالة الوكيل: partial
- خطورة الوكيل: high (handover)

### REL-09: Error tracking and logs are not production-grade
- الجزء: الإصدار والنشر
- الخطورة: حرجة
- الحالة: متطلب خارجي
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/rel.txt (السطر 30)
- الملفات: Server `SENTRY_DSN: ${SENTRY_DSN:-}` (compose:185), and ACCOUNTS says Sentry "لم يُضبط". `bundleRelease` requires a Sentry DSN and token (`build.gradle.kts:224-247`), so there is no AAB without a Sentry account. Logs are json-file 10m×3 per container (compose:9-13), with no off-host shipping.
- السبب الجذري: Sentry and log shipping were never set up.
- الحل الجذري: Sentry org with server and app DSNs. CloudWatch (awslogs) or another off-host sink with defined retention.
- الدليل: ما زالت قائمة على 05b3ca83c: deploy/aws/compose.yml:185 `SENTRY_DSN: ${SENTRY_DSN:-}` فارغ افتراضيًا، والسجلات json-file بحجم 10m×3 لكل حاوية (compose.yml:8-13) بلا شحن خارج المضيف. mobile/android/app/build.gradle.kts:226-234 يشترط AARAST_SENTRY_DSN وSENTRY_AUTH_TOKEN لبناء bundleRelease، فلا AAB بلا حساب Sentry (scripts/test-android-release-config.mjs يثبته: 17 من 17 نجحت مع Java من Android Studio على 05b3ca83c). ACCOUNTS.md يقول إن Sentry لم يُضبط. أساس «حرجة» (المهمة 17، 2026-11-30): مكرره RA-ST-03 درجته في الأرشيف «مانع» بحكم المالك نفسه (`registry/archive.md`، سطر «درجة الأرشيف»)، ولا أساس مكتوبًا هنا لدرجة أدنى، فتُرفع إلى درجة مكرره (القاعدة E)
- إثبات الإغلاق: استثناء تجريبي يظهر في Sentry، والسجلات تُستعلم بعد إعادة تشغيل الحاوية
- المرحلة: P-OPS
- معيار القبول: مؤسسة Sentry بمفتاحين للخادم والتطبيق، وسجلات الحاويات تُشحن إلى وجهة خارج المضيف بمدة احتفاظ محددة
- المتطلب الخارجي: المالك ينشئ مؤسسة Sentry ويعطي DSN الخادم والتطبيق وتوكن البناء، ويوافق على وجهة السجلات (CloudWatch) وتكلفتها
- حالة الوكيل: unverified / partial
- خطورة الوكيل: high (launch)

### REL-10: Alerts are unproven and contradict the status file
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: متطلب خارجي
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 31)
- الملفات: `deploy/aws/uptime.yaml:157-260` defines the api, whatsapp and disk alarms to one email after a manual SNS confirmation (`go-live.ps1:86-96`). STATUS «البيئة»: when the OpenWA disk is locked "الرموز تتوقف ولا يُنبَّه أحد".
- السبب الجذري: No test alarm. One recipient.
- الحل الجذري: Confirm the subscription, add a second recipient, fire `aws cloudwatch set-alarm-state` for each alarm.
- الدليل: deploy/aws/uptime.yaml يعرّف التنبيهات (AWS::CloudWatch::Alarm بدءًا من السطر 155: aarast-api-down وaarast-whatsapp-codes-down وغيرهما) إلى موضوع SNS واحد، وتأكيد الاشتراك يدوي بعد go-live.ps1. لا أستطيع قراءة حالة الاشتراك ولا التنبيهات من هنا: أداة aws ردّت أن الجلسة انتهت وخادم aws-mcp لم يتصل (docs/closure/evidence/production-status/02-aws-cloudwatch-alarms/). deploy/aws/uptime-probe.test.mjs: 6 من 6 نجحت على 05b3ca83c، 2026-11-30 (الفحص يعمل، لا إثبات أنه يوصل البريد). STATUS.md (قسم البيئة) يقول إن الرموز تتوقف ولا يُنبَّه أحد حين يُقفل قرص OpenWA
- إثبات الإغلاق: يصل بريد كل تنبيه بعد `aws cloudwatch set-alarm-state` لكل واحد
- المرحلة: P-OPS
- معيار القبول: اشتراكان مؤكدان على الأقل، وكل تنبيه جُرّب بإطلاقه ووصل، وتنبيه لحالة قرص OpenWA المقفل
- المتطلب الخارجي: المالك يسجّل دخول AWS (aws login) ويؤكد اشتراك SNS ويضيف مستلمًا ثانيًا، ثم تُطلق كل التنبيهات اختبارًا
- حالة الوكيل: unverified
- خطورة الوكيل: high (launch)

### REL-11: Play paperwork is stale against the app
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 32)
- الملفات: `PLAY_DATA_SAFETY.md`: last updated 2026-11-24, before D139. It does not declare "User IDs", though `privacy.html` says Google and Apple account IDs are stored. Chat goes under "App activity" instead of "Messages". URLs (`:23-24`) point to the old host. `STORE_LISTING.md:85-89`: support email "not set (RA-ST-01)"; icon, feature graphic and screenshots missing. No reviewer "App access" plan (sign-in needs WhatsApp, and dev OTP is forbidden in production). No Advertising-ID or financial-features answers.
- السبب الجذري: The docs did not follow the D139 sign-in change.
- الحل الجذري: Update Data Safety (User IDs, Messages, deletion URL `/delete-account` on the final domain). Prepare a reviewer account with password or email sign-in. Produce the assets.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/deployment/PLAY_DATA_SAFETY.md:23-24 روابط الخصوصية والدعم على النطاق القديم، والملف لا يذكر «User IDs» ولا «Messages» (grep لا يجد واحدًا منهما)، وSnapshot date 2026-08-11 مع تحديثات حتى 2026-11-24 قبل D139. docs/deployment/STORE_LISTING.md:85 «Support email: not set yet (release blocker RA-ST-01)» ولا خطة وصول للمراجع
- إثبات الإغلاق: تقرير ما قبل الإطلاق في وحدة تحكم Play ينجح، ومراجع يدخل بلا واتساب
- المرحلة: P-RELEASE
- معيار القبول: Data Safety يعلن User IDs وMessages ورابط الحذف على النطاق النهائي، وحساب مراجع بكلمة مرور أو بريد، وأصول المتجر (أيقونة وصور) جاهزة
- المتطلب الخارجي: نطاق المشروع وبريد دعم يقرؤه المالك وحساب Google Play (يفتحهما المالك) قبل الاستكمال النهائي
- حالة الوكيل: wrong-logic / partial
- خطورة الوكيل: high (launch)

### REL-12: Recovery mostly unexercised on the server
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: متطلب خارجي
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 33)
- الملفات: `restore-drill.sh` (into a scratch DB) is said to have run in go-live step 4 on 2026-11-29; the only evidence is that STATUS line. OPERATIONS states that PITR on the server, a new host from snapshot, and `rollback.sh` after its change have not been tried, and says the first two "must happen before launch". Single account and region.
- السبب الجذري: Drills were deferred.
- الحل الجذري: Run `pitr-restore.sh`, a full `restore.ps1` on a staging copy, and a snapshot-to-new-host drill. Record times.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/handover/OPERATIONS.md:231 يقول عن طريق مضيف جديد من لقطة «هذا الطريق لم يُجرَّب بعد (يحتاج حساب AWS)»، وOPERATIONS.md:51 يقول إن سلسلة release.ps1 ثم الخادم كاملة لم تُجرَّ. deploy/aws/backup-contract.test.mjs: 5 من 5 نجحت و deploy/aws/rollback-contract.test.mjs: 13 من 13 نجحت (2026-11-30) وهي فحوص بلا Docker ولا خادم، لا تحل محل التجربة. docs/closure/evidence/production-status/19-recovery-paths/ يوثّق ما جُرّب
- إثبات الإغلاق: أزمنة التجارب مسجلة والبيانات متساوية بين الأصل والمستعاد
- المرحلة: P-LIVE
- معيار القبول: pitr-restore.sh وrestore.ps1 على نسخة تجريبية ولقطة إلى مضيف جديد، وكلها بأزمنة مسجلة في docs
- المتطلب الخارجي: المالك يشغّل التجارب على AWS (ينفّذها بيده لأن الكتابة على الخوادم مقفلة على المنفّذ) أو يأذن بها لمنفّذ
- حالة الوكيل: partial
- خطورة الوكيل: high (launch)

### REL-13: Capacity is the small instance; the template's own note says not for launch
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/rel.txt (السطر 34)
- الملفات: `server.yaml:18-21` ("use t3.medium or larger for a real launch"). `SCALING.md`: about 100 rps upper bound measured locally, about 17 rps once CPU credits are spent; Prisma pool 3 (no `connection_limit`); memory limits total about 1.5 of 2 GB. `OTP_GLOBAL_DAILY_LIMIT` 150 (compose:227) caps new sign-ups app-wide per day.
- السبب الجذري: Interim sizing.
- الحل الجذري: Use t3.medium or c7g.large and load-test the real host. The owner sets the OTP cap.
- الدليل: ما زالت قائمة على 05b3ca83c: deploy/aws/server.yaml:20-21 الافتراضي t3.small والوصف «use t3.medium or larger for a real launch»، ورقم OTP_GLOBAL_DAILY_LIMIT الافتراضي 150 في deploy/aws/compose.yml:227. docs/deployment/SCALING.md:47 يقرر مجمّع Prisma بثلاثة اتصالات على نواة واحدة. لم يُقَس حمل جديد في هذه المرحلة
- إثبات الإغلاق: اختبار حمل على المضيف الحقيقي بعد رفع الحجم، وسقف OTP يقرره المالك
- المرحلة: P-OPS
- معيار القبول: حجم المضيف للإطلاق محدد بقياس حمل، وسقف OTP اليومي معتمد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-14: The `prod:` script plants an active test provider
- الجزء: الإصدار والنشر
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 35)
- الملفات: `backend/scripts/prod/bootstrap-marketplace.cjs:18-19,60-115` (default phone `[phone]`, ACTIVE, phone verified, no `NODE_ENV`/host guard); `backend/package.json:92`. It is not in the image (`Dockerfile:14-16,73-75`).
- السبب الجذري: A leftover bootstrap tool.
- الحل الجذري: Delete it, or guard it like demo-seed.
- الدليل: ما زالت قائمة على 05b3ca83c: backend/scripts/prod/bootstrap-marketplace.cjs:18 رقم هاتف افتراضي مكتوب في الملف (غير مكرر هنا)، والأسطر 130-141 و169 تنشئ مستخدمًا ومزوّدًا بحالة ACTIVE وهاتف موثّق، ولا حارس NODE_ENV أو مضيف (grep لـNODE_ENV وguard لا يجد). backend/package.json:93 يعرّفه باسم prod:bootstrap-marketplace. لكن backend/Dockerfile:14-16 ينسخ ثلاثة سكربتات prod أخرى فقط (provision-admin وassert-database-identity وassert-firebase-credentials)، فهو ليس في الصورة، ويحتاج AARAST_PROVIDER_TEST_PASSWORD (السطر 69). الخطورة منخفضة لأن تشغيله يحتاج مفاتيح الإنتاج من جهاز المشغّل
- إثبات الإغلاق: حذف السكربت أو إضافة حارس يرفض المضيف غير المحلي كما في demo-seed
- المرحلة: P-RELEASE
- معيار القبول: لا طريق ينشئ مزوّدًا تجريبيًا نشطًا في قاعدة الإنتاج
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-15: License and asset attribution gaps
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/rel.txt (السطر 36)
- الملفات: OFL fonts in `mobile/assets/fonts/*`, `admin-web/src/assets/fonts/*` without OFL text. No `showLicensePage`/`LicenseRegistry` in `mobile/lib`. SQLCipher (BSD-style, `net.zetetic:sqlcipher-android:4.10.0`) notice not shown. Sources and consent for `bride.jpg`, `groom.jpg`, `celebration_sky.jpg` undocumented (`pubspec.yaml:100`). No copyleft in shipped code (dbus MPL-2.0 is Linux desktop only; libvips LGPL is server-side only).
- السبب الجذري: Not tracked.
- الحل الجذري: Ship the OFL texts and register them, add a licenses screen, record photo releases.
- الدليل: ما زالت قائمة على 05b3ca83c: لا showLicensePage ولا LicenseRegistry في mobile/lib (git grep بلا نتيجة)، ومجلد mobile/assets/fonts فيه ملفات IBMPlexSansArabic بلا نص رخصة OFL، ولا وثيقة لمصدر الصور bride.jpg وgroom.jpg وcelebration_sky.jpg وموافقاتها. التطبيق المثبت على الجوالات يحمل الخطأ نفسه
- إثبات الإغلاق: شاشة تراخيص تعرض نصوص OFL وإشعار SQLCipher، وسجل موافقات الصور في المستودع
- المرحلة: P-RELEASE
- معيار القبول: نصوص الخطوط وSQLCipher معروضة داخل التطبيق، وحقوق الصور الثلاث موثقة
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-16: No real-device proof; acceptance tooling is Windows-desktop only
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: متطلب خارجي
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 37)
- الملفات: STATUS: "لم يثبت: أي شيء على جوال حقيقي، ووصول الإشعارات عبر Firebase، ولوحة الإدارة بالعين". `walks.ps1:18-56` strips `flutter_secure_storage_windows` and runs `-d windows`. Goldens run only on Windows (`ci.yml:171-173`).
- السبب الجذري: Devices disconnected since 2026-11-25.
- الحل الجذري: Closed-testing track on two real phones covering the D132 push conditions.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/project/STATUS.md (قسم «ما ثبت وما لم يثبت») يقول «لم يثبت: أي شيء على جوال حقيقي، ووصول الإشعارات عبر Firebase»، وقسم البيئة يقول الجوالين غير موصولين منذ 2026-11-25. scripts/walks/walks.ps1:18-19 يشغّل على ويندوز ويسقط ملحق flutter_secure_storage_windows. لا رحلات ولا محاكي في هذه المرحلة، فالمتبقي لا يُغلق إلا بجهاز
- إثبات الإغلاق: مسار الاختبار المغلق على جوالين حقيقيين يغطي شروط D132 للإشعارات وOTP وApp Links والمخزن الآمن
- المرحلة: P-RELEASE
- معيار القبول: جولة على جوالين حقيقيين تثبت الفتح والدخول والإشعارات في الحالات الأربع (مغلق، ليلًا، قناة مقفلة، مزوّد ومشارك)
- المتطلب الخارجي: المالك يوصل الجوالين Samsung SM-S938B وSM-G975U ويجري جولة D132
- حالة الوكيل: partial
- خطورة الوكيل: high (launch) / medium (handover)

### REL-17: Handover docs have drifted
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 38)
- الملفات: OPERATIONS (27 Oct): "the CI → release.ps1 → server chain has not been tried", but STATUS says it was deployed via go-live. `docs/backend/README.md` says 76 migrations (there are 153). STORE_RELEASE is dated Aug 11.
- السبب الجذري: Docs carry snapshot dates.
- الحل الجذري: Refresh or trim to current facts.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/handover/OPERATIONS.md:3 «آخر تحديث: 27 أكتوبر 2026» و:51 يقول إن سلسلة release.ps1 ثم الخادم لم تُجرَّ (والواقع أنها شُغّلت). docs/backend/README.md:71 و:93 يذكران 76 ترحيلًا، والموجود في backend/prisma/migrations الآن 156 مجلدًا. docs/deployment/STORE_RELEASE.md:3 «Snapshot date: 2026-08-11». كذلك docs-verify يحذّر من 9 وثائق قديمة التاريخ (2026-11-30)
- إثبات الإغلاق: كل وثيقة تسليم بتاريخ حالي وأرقام تطابق الكود (عدد الترحيلات من published-migrations.json)
- المرحلة: P-HANDOVER
- معيار القبول: لا وثيقة تسليم تحمل تاريخًا أقدم من 45 يومًا أو رقمًا يخالف الكود
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-18: Privacy-policy details
- الجزء: الإصدار والنشر
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/rel.txt (السطر 39)
- الملفات: `privacy.html` says backups hold deleted data "up to 90 days", but compose `BACKUP_KEEP_MONTHS: 3` plus 7 daily disk snapshots can exceed that. OTP traffic passes a non-AWS server (rk-server) that "أين تُحفظ بياناتك" does not name.
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Align the retention figure; name the OTP processor and location.
- الدليل: ما زالت قائمة على 05b3ca83c: deploy/public-site/privacy.html:154-155 يقول إن النسخ الاحتياطية تحفظ المحذوف «حتى 90 يومًا»، بينما deploy/aws/compose.yml:126-128 يحتفظ يوميًا 7 وأسبوعيًا 4 وشهريًا 3 (BACKUP_KEEP_MONTHS: 3)، مع لقطات القرص اليومية (deploy/aws/backups.yaml). والصفحة لا تسمّي مزوّد رسائل واتساب الذي يمر عليه الرمز (privacy.html:64 يقول «نعتمد على» دون تسمية الخادم). الصفحة منشورة وقائمة في الإنتاج (LIVE_RISKS)
- إثبات الإغلاق: الصفحة تذكر مدة احتفاظ تطابق الإعداد، وتسمّي معالج الرموز وموقعه
- المرحلة: P-RELEASE
- معيار القبول: رقم مدة الاحتفاظ في privacy.html يساوي ما يحدده compose واللقطات، ومعالج الرموز مسمّى
- حالة الوكيل: partial
- خطورة الوكيل: low

### REL-19: Version pins are implicit
- الجزء: الإصدار والنشر
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 40)
- الملفات: No `.nvmrc` or `engines`. Flutter 3.41.7 is pinned only in `ci.yml:160`. targetSdk is inherited (Flutter 3.41.7 gives 36, `FlutterExtension.kt`).
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Add `.nvmrc`, `.fvmrc` and an explicit `targetSdk`.
- الدليل: أُضيف جدول الأدوات في docs/SETUP.md (Node 22 وFlutter 3.41.7 وJava 21 وغيرها) في 4fca1c205. لم يُضَف بعد: .nvmrc ولا .fvmrc في جذر المستودع (ls)، ولا حقل engines في backend/package.json ولا admin-web/package.json، ولا targetSdk صريح (يُورَّث من Flutter 3.41.7) (فُحص على 05b3ca83c، 2026-11-30)
- إثبات الإغلاق: وجود .nvmrc و.fvmrc وengines وtargetSdk صريح، وعدم اختلافها عن ci.yml:18,160
- المرحلة: P-RELEASE
- معيار القبول: إصدارات Node وFlutter وtargetSdk مثبتة في ملفات الأدوات نفسها وتطابق CI
- حالة الوكيل: partial
- خطورة الوكيل: low

### REL-20: iOS blockers (not needed for Play)
- الجزء: الإصدار والنشر
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/rel.txt (السطر 41)
- الملفات: No `DEVELOPMENT_TEAM`. No `PrivacyInfo.xcprivacy`. Sign in with Apple entitlement removed. `applinks:` points at the old host.
- السبب الجذري: Apple membership pending.
- الحل الجذري: Later.
- الدليل: ما زالت قائمة على 05b3ca83c: mobile/ios/Runner.xcodeproj/project.pbxproj بلا DEVELOPMENT_TEAM (عدّ صفر)، ولا mobile/ios/Runner/PrivacyInfo.xcprivacy، و mobile/ios/Runner/Runner.entitlements:11 `applinks:` على النطاق القديم. ACCOUNTS.md يقول إن Apple غير مطلوب للنسخة الأولى (لا اعتماد صريح بالتأجيل). انظر NEW-943: Apple غير موجود على أندرويد وصلاحيته غير مضافة على iOS، فـD159 غير مُلبّى.
- إثبات الإغلاق: بناء iOS يوقَّع ويُرفع إلى TestFlight
- المرحلة: P-RELEASE
- معيار القبول: فريق التطوير مضبوط وملف الخصوصية موجود وروابط التطبيق على النطاق النهائي
- المتطلب الخارجي: عضوية Apple Developer (99 دولارًا سنويًا وجهاز Mac) بيد المالك
- حالة الوكيل: broken
- خطورة الوكيل: low

### DOC-01: No end-to-end local setup
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 99)
- الملفات: README.md; docs/README.md:24 («البدء» → MOBILE.md)
- السبب الجذري: Docs grew as logs, not guides.
- الحل الجذري: Write docs/SETUP.md: prerequisites and versions, then compose, `.env`, migrate, seed, `start:dev`, `flutter run` defines, admin dev server.
- الدليل: أُصلحت في 4fca1c205: docs/SETUP.md موجود (106 سطرًا) ومربوط من docs/README.md:12. فحصت أن كل أمر فيه يشير إلى هدف موجود (docker-compose.yml:4-59 خدمات db وredis وmedia وmedia-init، وbackend/package.json:95،97 للسكربتين seed وstart:dev، وadmin-web/package.json:8 لـdev). node scripts/docs-verify.mjs: errors=0 warnings=9، و node scripts/docs-sync.mjs --check: drift=0 (05b3ca83c، 2026-11-30). لم يُجرَّ تشغيل كامل من نسخة نظيفة أساس خفض الخطورة من عالية إلى متوسطة: الملف المطلوب موجود الآن، والمتبقي تجربة التشغيل من نسخة نظيفة.
- إثبات الإغلاق: تشغيل SETUP.md من نسخة نظيفة حتى دخول اللوحة والتطبيق
- المرحلة: P-HANDOVER
- معيار القبول: ملف واحد يأخذ مشغّلًا جديدًا من الاستنساخ إلى تشغيل الخادم واللوحة والتطبيق والفحوص
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-02: Env reference incomplete
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 100)
- الملفات: `docs/handover/ENVIRONMENT.md`؛ `backend/.env.example`؛ `.github/workflows/release-images.yml:42-46`
- السبب الجذري: Variables were added with features; docs were not updated.
- الحل الجذري: One table per environment: name, required?, default, source (`.env`, SSM, GitHub, dart-define).
- الدليل: أُصلح الجزء الأكبر في 4fca1c205: docs/handover/ENVIRONMENT.md يذكر الآن AUTH_GOOGLE_CLIENT_IDS وAUTH_EMAIL_SMTP_URL وAUTH_EMAIL_FROM وAUTH_APPLE_* ومتغيرات Firebase للإدارة وMIN_CLIENT_CONTRACT وAARAST_GOOGLE_SERVER_CLIENT_ID ومسار SSM /aarast/sign-in وSENTRY_*. من backend: node --test -r ts-node/register test/env-example-coverage.test.ts: 2 من 2 نجحا على 05b3ca83c، 2026-11-30. الباقي: صفر ظهور في ENVIRONMENT.md لمتغيرات GitHub الأربعة التي يقرؤها .github/workflows/release-images.yml:42-46 (AARAST_AWS_API_BASE_URL وAARAST_LEGAL_ENTITY وAARAST_SUPPORT_EMAIL وAARAST_GOVERNING_LAW)، ولـAARAST_INVITE_SCHEME وAARAST_GOOGLE_IOS_CLIENT أساس خفض الخطورة من عالية إلى متوسطة: معظم المتغيرات موثقة الآن والمتبقي متغيرات GitHub وبناء الجوال.
- إثبات الإغلاق: كل اسم في release-images.yml وbuild.gradle.kts مذكور في ENVIRONMENT.md
- المرحلة: P-HANDOVER
- معيار القبول: جدول لكل بيئة: الاسم، مطلوب أم لا، الافتراضي، المصدر (.env أو SSM أو GitHub أو dart-define)
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-03: Operations depend on the manager personally
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 101)
- الملفات: STATUS.md:53-54; OPENWA_HOST_RECOVERY.md:109-123; deploy/aws/release.ps1:15; ~40 files with his personal domain (incl. mobile/android/app/build.gradle.kts, mobile/lib/core/routing/app_router.dart, mobile/ios/Runner/Runner.entitlements, admin-web/Dockerfile, backend/src/platform/config/runtime-environment.ts:187)
- السبب الجذري: Interim hosting on personal infrastructure.
- الحل الجذري: Owner decision: transfer key custody, the rk-server, the domain and the accounts. Document the transfer. Move the domain into configuration.
- الدليل: ما زالت على 05b3ca83c: OPENWA_HOST_RECOVERY.md (في deploy/staging) وSTATUS.md (قسم البيئة) يربطان مفتاح قرص OpenWA بجهاز المالك، و deploy/aws/release.ps1:15 يحمل هدف SSH شخصيًا، و docs/handover/ACCOUNTS.md يقول إن الحسابات لم تُنقل. 53 ملفًا خارج الأرشيف والإغلاق والخطط فيها النطاق الشخصي (git grep -l shadowgardn)
- إثبات الإغلاق: وثيقة تسليم موقّعة بنقل حفظ المفتاح والخادم والنطاق والحسابات، ونطاق في الإعدادات لا في الكود
- المرحلة: P-HANDOVER
- معيار القبول: لا تشغيل يعتمد على جهاز أو حساب شخصي واحد، ومواضع النقل موثقة
- القرار: يقرر المالك هل تُنقل حراسة المفتاح وخادم rk-server والنطاق والحسابات إلى المشروع وكيف ومتى؛ وإلى حين قراره يبقى التشغيل معتمدًا عليه
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-04: Contract-bump procedure is a no-op
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: مكررة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/doc.txt (السطر 102)
- الملفات: handover/OPERATIONS.md:77
- السبب الجذري: Doc written without the compose path.
- الحل الجذري: Add the variable to compose (code change), or correct the doc.
- الدليل: البند هو REL-03 نفسه (OPERATIONS.md يطلب ضبط MIN_CLIENT_CONTRACT وcompose لا يمرره). أُصلح في 4fca1c205: deploy/aws/compose.yml:230 يمرره الآن. node --test deploy/aws/release-contract.test.mjs (من D:\projects\aarast): 19 من 19 نجحت على 05b3ca83c، 2026-11-30. تفاصيل الإثبات في REL-03
- إثبات الإغلاق: يُغلق بإغلاق REL-03
- المرحلة: P-OPS
- معيار القبول: يطابق معيار REL-03
- مكرر من: REL-03
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-05: Store build recipe drifted
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 103)
- الملفات: STORE_RELEASE.md:80-111, 226
- السبب الجذري: The recipe was copied into prose.
- الحل الجذري: The doc points to the script only; fix the script.
- الدليل: أُصلح في 4fca1c205 جزء السكربت: scripts/build-android-release.ps1:80-83 يمرر AARAST_GOOGLE_SERVER_CLIENT_ID حين يُضبط. والباقي قائم على 05b3ca83c: docs/deployment/STORE_RELEASE.md:80-103 ما زال ينسخ وصفة البناء نصًّا (أوامر flutter build كاملة) ويكتب فيها النطاق القديم صراحة (السطور 99-101 و292-295) بينما السكربت يقرأ mobile/android/.env.release، ويقول السطر 119 إن النطاق القديم يصل خادم rk-server (فُحص على 05b3ca83c، 2026-11-30) أساس خفض الخطورة من عالية إلى متوسطة: سكربت البناء أُصلح، والمتبقي نص وثيقة لا يغيّر ما يُبنى.
- إثبات الإغلاق: STORE_RELEASE.md يحيل إلى السكربت فقط ولا ينسخ أمر البناء ولا نطاقًا
- المرحلة: P-HANDOVER
- معيار القبول: وصفة البناء في مكان واحد (السكربت) والوثيقة تحيل إليه
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-06: Code IDs resolve only in "never read" archive
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 104)
- الملفات: docs/archive/*; DECISIONS.md:7
- السبب الجذري: Decisions were pruned; IDs live on in code.
- الحل الجذري: Keep the archive. Add docs/ID_GLOSSARY.md (prefix → defining file). Restore the cited D-rows.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/ID_GLOSSARY.md غير موجود (ls)، وعدّ صفوف D04 وD12 وD14 وD15 وD19 وD23 إلى D28 وD35 وD39 وD54 في docs/project/DECISIONS.md صفر (grep). لم أُعد عدّ المعرفات في الكود (الأعداد 1,670 و691 و2,089 و45 من مصدر التدقيق) أساس خفض الخطورة من عالية إلى متوسطة: الأمر وثائقي وسجلات القرارات القديمة قابلة للبحث في الأرشيف وgit.
- إثبات الإغلاق: ID_GLOSSARY.md موجود، وكل معرف قرار يُستشهد به في الكود له صف أو إحالة
- المرحلة: P-HANDOVER
- معيار القبول: ملف يربط كل بادئة (RA وQ وD وJ1) بوثيقتها، والقرارات المستشهد بها مستعادة
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-07: Handover cites a deleted checklist
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 105)
- الملفات: handover/README.md:37,39; ACCOUNTS.md:11-20; OPERATIONS.md:243,251; ADMIN_GUIDE.md:74
- السبب الجذري: File removed, references kept.
- الحل الجذري: Replace with concrete text.
- الدليل: أُزيلت معظم الإحالات في 4c402c0a6: docs/handover/README.md وACCOUNTS.md وADMIN_GUIDE.md لم تعد تذكر أرقام البنود (6.1 و6.9 و4.20)، و git grep لا يجد V1_DELIVERY_CHECKLIST في docs/handover ولا docs/deployment. بقي docs/handover/OPERATIONS.md:243 «Sentry ... (البند 6.2)» (فُحص على 05b3ca83c، 2026-11-30) أساس خفض الخطورة من عالية إلى منخفضة: بقيت إحالة واحدة من ست.
- إثبات الإغلاق: grep لأرقام البنود في docs/handover لا يجد شيئًا
- المرحلة: P-HANDOVER
- معيار القبول: لا إحالة إلى قائمة محذوفة في وثائق التسليم
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-08: STATUS is a personal queue but is the "single source"
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 106)
- الملفات: STATUS.md:8,13-21,25,53-54
- السبب الجذري: Agent workflow document.
- الحل الجذري: Rewrite at the same path as neutral "Status and open decisions".
- الدليل: ما زالت قائمة على 05b3ca83c: docs/project/STATUS.md فيه «ينتظر رشاد» (قسم بعنوانه)، و«فوّض رشاد المنفّذ» في قسم «أين الكود»، وأوامر pwsh بمسار D:\projects\aarast، وأرقام الجوالين. AGENTS.md يفرض قراءته أولًا وسكربتات الفحص تثبته أساس خفض الخطورة من عالية إلى متوسطة: ملف توثيق بلا أثر تشغيلي.
- إثبات الإغلاق: STATUS.md بعنوان حيادي ولا أسماء ولا مسارات جهاز، مع بقاء اختبارات الفحص خضراء
- المرحلة: P-HANDOVER
- معيار القبول: ملف الحالة يُقرأ من فريق جديد بلا معرفة بالمالك
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-09: Constitution counts stale
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 107)
- الملفات: ARCHITECTURE_CONSTITUTION.md:15,16,5-6
- السبب الجذري: Snapshot frozen at commit `6a6ce5c4`.
- الحل الجذري: State that the counts come from the registry and the manifest, not from the text.
- الدليل: ما زالت قائمة على 05b3ca83c: ARCHITECTURE_CONSTITUTION.md:15 «current 52 models» والموجود 78 نموذجًا (grep -h "^model " backend/prisma/schema/*.prisma يعد 78)، و:30 «The 76 migrations» والموجود 156 في backend/prisma/migrations، و:5 يحيل إلى «original design» ليس في الشجرة
- إثبات الإغلاق: الدستور يقول إن الأعداد تُقرأ من السجل والبيان لا من النص
- المرحلة: P-ARCH
- معيار القبول: لا رقم نماذج أو ترحيلات مكتوب في الدستور بلا مصدر حي
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-10: Worktree rule contradiction
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 108)
- الملفات: Constitution:53-54 vs AGENTS.md (Git) and DECISIONS.md:153
- السبب الجذري: Two rule generations.
- الحل الجذري: Keep one rule, in CONTRIBUTING.
- الدليل: أُصلح التناقض بقرار المالك D141 في c99356198 وd1fd9c187 (2026-11-30): AGENTS.md:50 صار «A git worktree is allowed for isolated work (owner, 2026-11-30)» والقرار D141 في docs/project/DECISIONS.md:163 يحل محل عبارة «ولا worktree». ARCHITECTURE_CONSTITUTION.md:53-54 «use an isolated worktree» يتفق معه الآن. أُعيد الفحص: node scripts/docs-verify.mjs: errors=0 warnings=9، و node scripts/docs-sync.mjs --check: drift=0 (05b3ca83c، 2026-11-30) على الفرع الحالي (قبل هذين الحفظين كان التناقض قائمًا على 05b3ca83c، وما زال «Do not create a branch or a worktree» في AGENTS.md على 05b3ca83c نفسه: الإصلاح على الفرع فقط ولم يصل main بعد). البقية من قرار 2026-11-27 (سطر DECISIONS.md:153) يحيل D141 صراحة إلى ما يستبدله
- إثبات الإغلاق: grep لعبارة «Do not create a branch or a worktree» لا يجد غير سطر القرار نفسه
- المرحلة: P-HANDOVER
- معيار القبول: قاعدة worktree واحدة فقط (AGENTS.md + D141)، والدستور لا يخالفها
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-11: "superpowers files are pinned fixtures" overstated
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 109)
- الملفات: AGENTS.md (Architecture section)
- السبب الجذري: Blanket rule.
- الحل الجذري: List the exact pinned files.
- الدليل: ما زالت قائمة على 05b3ca83c: AGENTS.md:62 «The 2026-08 and 2026-09 files under docs/superpowers/ are fixtures pinned by the architecture gates. Do not read them for direction and do not delete them.» عبارة عامة، بينما المثبّت بالبايت ملفان فقط (البند حسب مصدر التدقيق)
- إثبات الإغلاق: AGENTS.md يسمّي الملفين المثبتين بأسمائهما
- المرحلة: P-HANDOVER
- معيار القبول: القاعدة تسرد الملفات المثبتة بالاسم
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-12: Module roots stale
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 110)
- الملفات: ARCHITECTURE.md:11,14
- السبب الجذري: Registry `currentRoots` was copied.
- الحل الجذري: Regenerate the table from the registry plus `ls`.
- الدليل: ما زالت قائمة على 05b3ca83c: ARCHITECTURE.md:11 و14 يذكران جذور auth وusers وme وcontexts وsharing وcontribution-history، وls backend/src لا يجد أيًّا منها (الموجود admin وapplication-composition وbudget-categories وcatalogs وconversations وdashboard وguests وmarketplace وmedia وmodules ...)، و application-composition/ غير مذكور
- إثبات الإغلاق: الجدول مولَّد من السجل ومن ls، وقارن بينهما
- المرحلة: P-ARCH
- معيار القبول: جذور الوحدات في ARCHITECTURE.md تطابق backend/src
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-13: False "MVP exclusions"
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 111)
- الملفات: backend/README.md:112-113; API_CONTRACT.md:4244-4256; MOBILE.md:322-349; ADMIN_WEB.md:116
- السبب الجذري: Copied product limits.
- الحل الجذري: Keep limits only in PRODUCT.md.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/backend/README.md:112-113 «must not create payments, deposits, confirmed bookings, loans, credit, financing, AI», و docs/backend/API_CONTRACT.md:495 و:1121 بنفس الصيغة، بينما الكود فيه booking (smoke:booking في backend/package.json:47) والمساعد (API_CONTRACT.md:2007 «Planning Assistant»)
- إثبات الإغلاق: grep لعبارة «confirmed bookings» و«AI» في عبارات الاستثناء لا يجد تناقضًا مع الأقسام اللاحقة
- المرحلة: P-HANDOVER
- معيار القبول: حدود المنتج مذكورة في PRODUCT.md فقط وباقي الوثائق تحيل إليه
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-14: Language-rule contradictions
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 112)
- الملفات: PRODUCT.md:18 «عربي يمني»; DECISIONS.md:43; MOBILE.md:118
- السبب الجذري: Docs not swept after the decisions.
- الحل الجذري: Fix the lines.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/project/PRODUCT.md:18 «عربي يمني» (مقابل ترحيل الفصحى D129/D138). لم أجد السطرين الآخرين على أرقامهما: DECISIONS.md:43 وMOBILE.md:118 لا يحملان العبارة المقصودة (تغيرت الأرقام)
- إثبات الإغلاق: grep لـ«عربي يمني» في docs/project لا يجد شيئًا
- المرحلة: P-HANDOVER
- معيار القبول: قاعدة اللغة واحدة (فصحى مبسطة) في كل الوثائق
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-15: Stale code facts
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 113)
- الملفات: MOBILE.md:21,175,246; OFFLINE_SQLITE.md:49-100; ADMIN_WEB.md:77,89-97,119; DATABASE.md:11
- السبب الجذري: No owner per doc.
- الحل الجذري: Fix, and shorten to stable facts.
- الدليل: ما زالت قائمة على 05b3ca83c: mobile/lib/core/offline/local_database_mobile.dart:43 `_databaseVersion = 10` بينما docs/frontend/OFFLINE_SQLITE.md:99 «Database schema version 9»، و docs/frontend/MOBILE.md:247 يذكر account_deletion_flow.dart وهو غير موجود (git grep في mobile/lib بلا نتيجة)، و docs/frontend/ADMIN_WEB.md:77 يذكر check-r10-scope وهو غير موجود في scripts، و MOBILE.md:21 «dedicated five-tab portal: Home, Requests, Services...»
- إثبات الإغلاق: الوثائق تذكر رقم الإصدار والملفات الموجودة فعلًا
- المرحلة: P-HANDOVER
- معيار القبول: لا اسم ملف ولا رقم إصدار في المراجع يخالف الكود
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-16: Walk list incomplete
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 114)
- الملفات: JOURNEY_WALKS.md:9-20; STATUS.md:7,34
- السبب الجذري: Walk added without the doc.
- الحل الجذري: Add the row; state the order.
- الدليل: ما زالت قائمة على 05b3ca83c: find mobile -name "*_walk_test.dart" يعد 17 ملفًا، و docs/qa/JOURNEY_WALKS.md لا يذكر new_provider_account_walk_test.dart (grep بلا نتيجة)، و STATUS.md يعد «الرحلات السبع عشرة»
- إثبات الإغلاق: كل ملف *_walk_test.dart مذكور في JOURNEY_WALKS.md مع ترتيبه
- المرحلة: P-HANDOVER
- معيار القبول: جدول الرحلات يطابق ملفات الرحلات
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-17: Tab count wrong
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 115)
- الملفات: STATUS.md:35 «التبويبات الأربعة»
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Fix.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/project/STATUS.md (قسم «ما ثبت وما لم يثبت») يكتب «التبويبات الأربعة»، و mobile/lib/core/experience_v3/aarast_journey.dart:77-82 يعرّف JourneySection بخمسة أقسام (الرئيسية والمال والمهام والضيوف والمزوّدون)
- إثبات الإغلاق: STATUS.md يذكر خمسة تبويبات
- المرحلة: P-HANDOVER
- معيار القبول: العدد المذكور يطابق JourneySection
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-18: Map claims completeness
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 116)
- الملفات: docs/README.md:3
- السبب الجذري: Manual map.
- الحل الجذري: Link or archive.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/README.md:3 «هذه هي الوثائق الحالية كلها»، وعدّ ذكر COUPLE_JOURNEY وPARTICIPANT_JOURNEY وSTORE_LISTING وPLAY_DATA_SAFETY وREFINEMENT_SPEC في docs/README.md صفر لكل واحد. (أُضيف في الفرع الحالي رابط برنامج الإغلاق وSETUP فقط)
- إثبات الإغلاق: كل ملف md تحت docs (عدا الأرشيف) مربوط في docs/README.md، وفحص يثبت ذلك
- المرحلة: P-HANDOVER
- معيار القبول: خريطة الوثائق كاملة أو تُصحَّح عبارة الاكتمال
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-19: OpenWA docs contradict each other
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 117)
- الملفات: deployment/README.md:13-14; deploy/staging/README.md:61 vs OPENWA_OTP_MVP.md:104
- السبب الجذري: Several install generations.
- الحل الجذري: One OpenWA runbook.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/deployment/README.md:14 يقول إن deploy/staging «not deployed» مع أن aarast-openwa.service الحي يعمل منه (حسب مصدر التدقيق)، و deploy/staging/README.md:61 و docs/deployment/OPENWA_OTP_MVP.md:104 يقولان «the only approved manifest» بينما وثيقة أخرى تمنعه
- إثبات الإغلاق: دليل OpenWA واحد
- المرحلة: P-HANDOVER
- معيار القبول: وثيقة تشغيل واحدة لـOpenWA ولا تناقض بين الوثائق الثلاث
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-20: Store copy drift
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 118)
- الملفات: STORE_LISTING.md:75,88-94; PLAY_DATA_SAFETY.md:23-24,121
- السبب الجذري: Copy migration skipped docs.
- الحل الجذري: Re-extract the copy from the code.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/deployment/PLAY_DATA_SAFETY.md:23-24 و docs/deployment/STORE_LISTING.md:91 روابط على النطاق القديم، ونصوص المتجر لم تُستخرج من الكود بعد (مصدر التدقيق: تختلف عن providers.arb:338 وcontact_picker_service.dart)
- إثبات الإغلاق: نصوص المتجر تطابق نصوص الكود، وروابطها على النطاق النهائي
- المرحلة: P-RELEASE
- معيار القبول: نصوص قائمة المتجر مأخوذة من الكود بلا تعديل يدوي
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-21: Admin guide stale
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 119)
- الملفات: ADMIN_GUIDE.md:5 and menus
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Rewrite from the navigation file.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/handover/ADMIN_GUIDE.md:30 «الحسابات والرقابة ← بلاغات المحادثات» والقوائم الفعلية في admin-web/src/layout/adminNavigation.ts مجموعات «الناس» و«الرقابة» و«النظام» و«المزوّدون» و«السوق»، فالتسميات تخالف الواجهة. لم يتغير الدليل إلا بسطر واحد (البند 4.20) منذ a3e6fe82d
- إثبات الإغلاق: الدليل يُعاد من ملف التنقل ويطابقه
- المرحلة: P-HANDOVER
- معيار القبول: أسماء القوائم في الدليل تطابق adminNavigation.ts
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-22: Gate commands duplicated and diverged
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 120)
- الملفات: AGENTS.md; qa/README.md:17-55; handover/README.md:61-64; frontend/README.md:21-45; backend/README.md:57-64; ADMIN_WEB.md:16-27
- السبب الجذري: Copy-paste.
- الحل الجذري: qa/README.md + gates.mjs only; everything else links there.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/qa/README.md:31 يجمع process-ownership.test.mjs في أمر node --test واحد مع اختبارات deploy، وscripts/gates.mjs:110 يشغّله منفصلًا (بوابة walk API ownership). أوامر البوابات مكررة في AGENTS.md وqa/README.md وhandover/README.md وfrontend/README.md وbackend/README.md وADMIN_WEB.md
- إثبات الإغلاق: qa/README.md وgates.mjs وحدهما، وغيرهما يحيل إليهما
- المرحلة: P-TEST
- معيار القبول: قائمة أوامر الفحص في مكان واحد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-23: No toolchain versions
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 121)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Put the versions in SETUP.
- الدليل: أُضيف جدول إصدارات الأدوات (Node 22 وFlutter 3.41.7 وغيرها) إلى docs/SETUP.md في 4fca1c205. بقي: لا .nvmrc ولا حقل engines، و docs/qa/README.md:85 يستعمل node:24-alpine بينما CI على Node 22 (فُحص على 05b3ca83c، 2026-11-30)
- إثبات الإغلاق: الإصدار واحد في SETUP وqa/README وci.yml
- المرحلة: P-HANDOVER
- معيار القبول: إصدار Node واحد مذكور في كل مكان
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-24: Verification logs inside reference docs
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 122)
- الملفات: MOBILE.md:266-308; ADMIN_WEB.md:179-208; MOBILE_QA.md §13; STORE_RELEASE.md:11-29; DIRECT_IP_API.md:45-61; backend/README.md:115-121
- السبب الجذري: Agents logged evidence in docs.
- الحل الجذري: Delete; git history keeps it.
- الدليل: ما زالت قائمة على 05b3ca83c: سجلات تحقق داخل وثائق المرجع: docs/frontend/MOBILE.md:266-270 (أعداد اختبارات 1150 وSHA)، و docs/frontend/ADMIN_WEB.md:179-183 («Latest Local Verification — 2026-08-31» بأعداد)، و docs/deployment/STORE_RELEASE.md:11-14 (revision وبصمة artifact من 2026-08-11)
- إثبات الإغلاق: حذف السجلات من وثائق المرجع
- المرحلة: P-HANDOVER
- معيار القبول: وثائق المرجع بلا أعداد نجاح ولا SHA
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-25: docs-verify blind spots
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 123)
- الملفات: scripts/docs-verify.mjs:219-366
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Note it in qa/README.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/backend/API_CONTRACT.md:5 «Current documentation snapshot: 2026-08-11» و DATABASE.md:5 «2026-08-14» بصيغة snapshot الصغيرة، وتشغيل docs-verify اليوم لا يحذّر منهما (حذّر من 9 وثائق أخرى فقط، errors=0 warnings=9) فالفحص أعمى عن هذه الصيغة. scripts/docs-verify.mjs يتجاهل docs/superpowers
- إثبات الإغلاق: docs-verify يحذّر من الصيغتين
- المرحلة: P-TEST
- معيار القبول: فحص التاريخ يلتقط snapshot بالحرفين الكبير والصغير
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-26: Generator header wrong
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 124)
- الملفات: scripts/docs-sync.mjs:14-18
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Fix the comment.
- الدليل: ما زالت قائمة على 05b3ca83c: scripts/docs-sync.mjs:14-18 يسمي docs/backend/SCRIPTS.md وdocs/MOBILE_ROUTES.md وdocs/ADMIN_ROUTES.md، والمخرجات الفعلية في السطور 439-451: docs/SCRIPTS.md وdocs/frontend/MOBILE_ROUTES.md وdocs/frontend/ADMIN_ROUTES.md. (تعديل scripts/ ممنوع في هذه المرحلة)
- إثبات الإغلاق: رأس docs-sync.mjs يطابق المخرجات
- المرحلة: P-HANDOVER
- معيار القبول: التعليق في رأس الملف يطابق المسارات الفعلية
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-27: Machine paths in docs and scripts
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 125)
- الملفات: AGENTS.md; qa/README.md:74-85; JOURNEY_WALKS.md:37; OPERATIONS.md:251; OPENWA_HOST_RECOVERY.md:92,112,120; deploy/staging/README.md:68-74; scripts/dev/*.ps1 headers; build-android-release.ps1:3; go-live.ps1:21,31; superpowers plans (~30 hits)
- السبب الجذري: Single-machine workflow.
- الحل الجذري: Use relative paths. Keep the drive-letter-case quirk as neutral guidance.
- الدليل: ما زالت قائمة على 05b3ca83c: مسار D:\projects\aarast في AGENTS.md وdocs/qa/README.md وdocs/qa/JOURNEY_WALKS.md وdocs/handover/OPERATIONS.md:268 وscripts/dev/start-backend.ps1 وstart-flutter-web.ps1 وstop-port-3000.ps1 وscripts/build-android-release.ps1 (grep لـD:\projects)
- إثبات الإغلاق: grep لمسار الجهاز لا يجد شيئًا في docs وscripts
- المرحلة: P-HANDOVER
- معيار القبول: المسارات نسبية، وقاعدة حرف القرص مذكورة بصيغة محايدة
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-28: Approval evidence outside git
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 126)
- الملفات: STATUS.md:17,34
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Commit the approved pictures or drop the claim.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/project/STATUS.md يستشهد بـ scripts/walks/out/ (سطران) و mobile/test/prototype/now_providers/out/ كصور موافقة، و scripts/walks/out/ مستثنى في .gitignore:63
- إثبات الإغلاق: الصور المعتمدة في git أو يُحذف الادعاء
- المرحلة: P-HANDOVER
- معيار القبول: كل دليل موافقة مذكور في STATUS.md موجود في المستودع
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-29: Engineering know-how only in the manager's private agent memory
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 127)
- الملفات: (outside repo)
- السبب الجذري: Knowledge kept in agent memory.
- الحل الجذري: Add it to CONTRIBUTING / MOBILE_ARCHITECTURE.
- الدليل: ما زالت قائمة على 05b3ca83c: لا CONTRIBUTING.md (ls)، وgrep لـroot-builder وcompileDebugKotlin في docs خارج الأرشيف والإغلاق والخطط لا يجد شيئًا، فقواعد «لا بوابة تبني أندرويد» و«select في بناء الجذر يعلّق المسار» وطريقة إضافة اعتماد أو جدول أو متحكم دون كسر البوابات لا تعيش إلا في ذاكرة المنفّذ
- إثبات الإغلاق: CONTRIBUTING.md أو MOBILE_ARCHITECTURE يحمل القواعد الثلاث
- المرحلة: P-HANDOVER
- معيار القبول: القواعد الهندسية الثلاث مكتوبة في المستودع
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-30: Empty baseline file
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 128)
- الملفات: docs/qa/mobile-test-baseline-linux.txt (0 bytes)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Delete and update D-line.
- الدليل: أُصلحت في 4c402c0a6: ملف docs/qa/mobile-test-baseline-linux.txt محذوف (ls يؤكد، و git diff a3e6fe82d 05b3ca83c --summary يظهر «delete mode»)، و عند أبي الإصلاح 4c402c0a6^ الملف موجود بحجم صفر (docs/closure/evidence/DOC-30/). git grep baseline-linux على 05b3ca83c لا يجد غير الأرشيف وخطة في docs/superpowers (مثبتة). node scripts/docs-verify.mjs: errors=0 warnings=9، و node scripts/docs-sync.mjs --check: drift=0 (05b3ca83c، 2026-11-30)
- إثبات الإغلاق: git grep baseline-linux خارج الأرشيف لا يجد شيئًا
- المرحلة: P-HANDOVER
- معيار القبول: لا مرجع حي إلى الملف المحذوف
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-31: Stale rule reference in a test comment
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 129)
- الملفات: backend/test/money-plan-fixtures.test.ts:557
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Reword.
- الدليل: ما زالت قائمة على 05b3ca83c: backend/test/money-plan-fixtures.test.ts:557 «(AGENTS.md rule 11, one implementation of each thing)» ولا قواعد مرقمة في AGENTS.md. (تعديل backend/test ممنوع في هذه المرحلة)
- إثبات الإغلاق: التعليق يشير إلى قاعدة موجودة بلا رقم
- المرحلة: P-TEST
- معيار القبول: لا تعليق يحيل إلى «rule 11»
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-32: Design doc depends on an agent skill
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 130)
- الملفات: DESIGN_SYSTEM.md:6,43; COUPLE_JOURNEY.md:3; PARTICIPANT_JOURNEY.md:3; REFINEMENT_SPEC.md:256-257 («Claude Design»)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Merge the checklist. Keep the asserted phrases.
- الدليل: ما زالت قائمة على 05b3ca83c: docs/frontend/DESIGN_SYSTEM.md:43 يحيل إلى .claude/skills/aarast-screen/SKILL.md، و docs/project/REFINEMENT_SPEC.md:257 «لوحة Claude Design». ملف COUPLE_JOURNEY.md السطر 3 لم أجد فيه الإحالة
- إثبات الإغلاق: قائمة الفحص مدمجة في وثيقة التصميم مع بقاء العبارات المفحوصة
- المرحلة: P-HANDOVER
- معيار القبول: وثائق التصميم لا تعتمد على مهارة وكيل
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-33: Literal local dev credentials
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 131)
- الملفات: docker-compose.yml:11,100; scripts/dev/start-backend.ps1:43-44
- السبب الجذري: Dev convenience.
- الحل الجذري: Read them from `.env`.
- الدليل: ما زالت قائمة على 05b3ca83c: docker-compose.yml:11 كلمة قاعدة محلية مكتوبة، وdocker-compose.yml:100 رابط قاعدة بها، وscripts/dev/start-backend.ps1:43-44 رابط قاعدة وسر JWT محليان (قيم تطوير فقط، لا تُكرَّر هنا)
- إثبات الإغلاق: القيم تُقرأ من .env في docker-compose وسكربت التطوير
- المرحلة: P-HANDOVER
- معيار القبول: لا كلمة مرور ولا سر مكتوبان حرفيًا في ملفات التطوير
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-34: Mixed document language
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/doc.txt (السطر 132)
- الملفات: Arabic: STATUS, DECISIONS, handover, JOURNEY_WALKS, DEMO_DATA. English: architecture, backend, frontend.
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Owner decision on the handover language.
- الدليل: تأكدت أن الوثائق مختلطة اللغة على 05b3ca83c: STATUS وDECISIONS وhandover وJOURNEY_WALKS وDEMO_DATA بالعربية، والعمارة والخلفية والواجهة (docs/frontend وdocs/backend وARCHITECTURE.md) بالإنجليزية. اللغة قرار المالك لا قاعدة تقنية
- إثبات الإغلاق: قرار اللغة مسجَّل في DECISIONS.md ووثائق التسليم كلها بلغة واحدة
- المرحلة: P-HANDOVER
- معيار القبول: لغة وثائق التسليم محددة بقرار ومطبّقة
- القرار: يحدد المالك لغة وثائق التسليم: عربية بالكامل أم عربية للمالك وإنجليزية للفريق التقني
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low
