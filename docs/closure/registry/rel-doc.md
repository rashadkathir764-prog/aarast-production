# الإصدار والوثائق

بنود تقارير وكيلي REL وDOC.

### REL-01: WhatsApp OTP has a single point of failure: one person's server, an unofficial channel, no fallback
- الجزء: الإصدار والنشر
- الخطورة: حرجة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 22)
- الملفات: `deploy/aws/compose.yml:208` (`AUTH_OTP_MODE: openwa` hardcoded, no `WHATSAPP_*` passed); `deploy/aws/release.ps1:15` (`rk@[ip]`); `go-live.ps1:65`; `docs/deployment/OPENWA_OTP_MVP.md:11-21`; STATUS «البيئة»
- السبب الجذري: The interim transport became permanent. The channel is fixed in compose, not in configuration.
- الحل الجذري: Move OTP to an owner-held official channel (Meta Cloud API or an SMS provider). Until then, configure email sign-in as a second channel. Make `AUTH_OTP_MODE` and `WHATSAPP_*` host variables in compose. Move OpenWA off the personal host, with the key held in escrow.
- الدليل: من المصدر، لم يُعد التحقق منه: The repo's own doc calls the production OpenWA use an "unaccepted operational exception". After a reboot the OpenWA disk stays locked, because its key is on the owner's PC. Meta verification was rejected. Email and Google sign-in are not configured in production (STATUS «ينتظر رشاد» 1).
- إثبات الإغلاق: Stop OpenWA, then sign up and sign in through the second channel. `/ready` reports `openwa: down` and the alarm fires.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: critical

### REL-02: No owned domain: installed apps would be pinned to an IP, and defaults point at the old personal domain
- الجزء: الإصدار والنشر
- الخطورة: حرجة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 23)
- الملفات: `deploy/aws/Caddyfile:14-20` (IP cert, `profile shortlived`); `docs/handover/README.md` (API `https://[ip]`); `guest-rsvp.service.ts:121`, `invitation-delivery.service.ts:20`, `app_router.dart:214`, `admin-web/src/platform/api/client.ts:5`, `admin-web/Dockerfile:5,28`, `build.gradle.kts:385`, `Runner.entitlements` (`aarast.shadowgardn.com`); `privacy.html:8` canonical; `STORE_RELEASE.md:119` and `STORE_LISTING.md:91` say that host "reaches the old rk-server"
- السبب الجذري: Domain never bought. Developer defaults were left in the code.
- الحل الجذري: Buy an owner-held domain. Set `AARAST_PUBLIC_ORIGIN`/`AARAST_SITE_HOST`/`AARAST_API_HOST` to it and build the store app against it. Remove the `shadowgardn` defaults so code fails closed instead.
- الدليل: من المصدر، لم يُعد التحقق منه: Play builds would compile in a raw Elastic IP on a short-lived (about 6-day) IP certificate. App Links cannot verify on an IP. Moving accounts or the IP later means every installed user has to update.
- إثبات الإغلاق: `grep -r shadowgardn` finds nothing outside staging and tests. assetlinks verifies on a device.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: critical (launch)

### REL-03: The documented "force update" switch (`MIN_CLIENT_CONTRACT`) never reaches the server
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 24)
- الملفات: `deploy/aws/compose.yml:168-231` (backend `environment:` lacks it, and there is no `env_file`); `client-contract.ts:17-26`; `docs/handover/OPERATIONS.md:74-82`; DECISIONS D93
- السبب الجذري: The variable was added in code and docs, but never wired into the deploy. No test ties the documented knobs to compose.
- الحل الجذري: Add `MIN_CLIENT_CONTRACT: ${MIN_CLIENT_CONTRACT:-0}`. Add a check in `release-contract.test.mjs` that every operator variable named in OPERATIONS/ENVIRONMENT appears in compose.
- الدليل: من المصدر، لم يُعد التحقق منه: The docs tell operators to set it in `/opt/aarast/app/.env`. That file only feeds compose interpolation, so the backend always sees 0. Old apps then keep dropping queued writes that the server rejects with 4xx (D93): silent data loss for users.
- إثبات الإغلاق: `docker compose config` shows the value. With 2 set, a request carrying `X-Aarast-Contract: 1` gets 426.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: high

### REL-04: Deploy, rollback, restore and settings scripts run only on the owner's Windows PC
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 25)
- الملفات: `C:\Program Files\Amazon\AWSCLIV2\aws.exe` hardcoded in `go-live.ps1:32`, `release.ps1:30`, `restore.ps1:25`, `rollback.ps1:24`, `sign-in-settings.ps1:19`; `openwa-host-sync.ps1:24` (Git Bash path), `:20` (`rk-server`); `go-live.ps1:12,65` (needs the `rk-server` SSH alias); `release.ps1:14-15` defaults (sslip host, `rk@[ip]`)
- السبب الجذري: Scripts were written for one workstation.
- الحل الجذري: Resolve `aws` with `Get-Command`. Make the hosts required parameters. Document the SSH config. Better: run the release as a GitHub Actions job with an OIDC role.
- الدليل: من المصدر، لم يُعد التحقق منه: They fail on macOS or Linux pwsh, or with a different install path. They also need personal SSH aliases and sudo on the personal server.
- إثبات الإغلاق: Run `release.ps1` from a Linux pwsh with only aws, gh and ssh configured.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken (for anyone else)
- خطورة الوكيل: high (handover)

### REL-05: Environment variables are undocumented, and `.env.example` is wrong about itself
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 26)
- الملفات: `backend/.env.example:51` claims "Every variable the backend reads is listed (RA-BE-06)", but no test enforces it. Missing from both it and `ENVIRONMENT.md`: `AUTH_GOOGLE_CLIENT_IDS`, `AUTH_EMAIL_SMTP_URL`, `AUTH_EMAIL_FROM`, the five `AUTH_APPLE_*`, the four `AUTH_ADMIN_FIREBASE_*`, `ADMIN_FIREBASE_PROJECT_ID`. Missing from `ENVIRONMENT.md` only: `OTP_GLOBAL_DAILY_LIMIT`, `FIREBASE_EXPECTED_PROJECT_ID`, `MIN_CLIENT_CONTRACT`. Missing from the mobile table: `AARAST_GOOGLE_SERVER_CLIENT_ID`, `AARAST_ENVIRONMENT`, `AARAST_INVITE_SCHEME`, `SENTRY_RELEASE`, `SENTRY_AUTH_TOKEN/ORG/PROJECT`, `AARAST_GOOGLE_IOS_CLIENT`. No dead variables in `.env.example`.
- السبب الجذري: D139 added variables without updating the docs. Nothing derives the docs from the code.
- الحل الجذري: One generated list that feeds the example and the docs. Add a test comparing env reads in `src` against `.env.example`.
- الدليل: من المصدر، لم يُعد التحقق منه: A new team cannot configure sign-in or the release from the docs.
- إثبات الإغلاق: The test fails when a variable is removed from the example.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high (handover)

### REL-06: No from-zero local setup, and the example breaks admin login locally
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 27)
- الملفات: `backend/.env.example:57` `CORS_ORIGINS=http://localhost:5173`, while `admin-web/vite.config.ts:18-21` serves `[ip]:5174`; `cors-origins.ts:6-8` (an explicit list replaces the dev pattern). `docs/backend/README.md` (2026-08-31) and `docs/frontend/MOBILE.md` (2026-08-11) have no `docker compose up`, copy `.env`, MinIO values for `AARAST_MEDIA_*`, `migrate deploy`, `seed`, `flutter run`/`adb reverse` steps. No `admin-web/.env.example`.
- السبب الجذري: Docs were never written as onboarding.
- الحل الجذري: Add one SETUP section with the exact commands. Set `CORS_ORIGINS=` empty, or to the vite origin.
- الدليل: من المصدر، لم يُعد التحقق منه: The steps are scattered across the walks and demo-data docs.
- إثبات الإغلاق: A clean clone reaches admin login and app login by following it.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high (handover)

### REL-07: The Android store build exists only on one Windows workstation
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 28)
- الملفات: No Gradle or Flutter build job in `.github/workflows/ci.yml`; STATUS «مفتوح عمدًا» (no AAB CI job); `scripts/build-android-release.ps1:51-89` (Windows PowerShell, omits `AARAST_GOOGLE_SERVER_CLIENT_ID`, so `native_account_provider.dart:69-86` hides Google sign-in); `gradle.properties` `-Xmx8G`
- السبب الجذري: Release tooling was built around one machine.
- الحل الجذري: Add a CI job that builds a signed AAB from secrets on Ubuntu. Add the Google define, failing when the server has Google on.
- الدليل: من المصدر، لم يُعد التحقق منه: Kotlin or Gradle breakage goes undetected, and store builds silently ship without Google sign-in.
- إثبات الإغلاق: A CI artifact's `keytool` SHA-256 matches `assetlinks.json`.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: high (handover)

### REL-08: Critical accounts and keys are not owned or escrowed
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 29)
- الملفات: `docs/handover/ACCOUNTS.md:9-20`: Play, domain, Meta, Sentry and Anthropic not created; AWS, Firebase and GitHub "to be transferred". Upload keystore at `mobile/android/aarast-upload.jks` (git-ignored, location of its backup undocumented). Host secrets only in `/opt/aarast/app/.env` and same-account EBS snapshots (`prepare-env.sh`).
- السبب الجذري: Interim setup was never formalised.
- الحل الجذري: Owner-held accounts. Keystore in two encrypted locations plus Play App Signing. Host `.env` mirrored to SSM SecureString.
- الدليل: من المصدر، لم يُعد التحقق منه: Losing the PC or the account loses the ability to update the app or recover the server.
- إثبات الإغلاق: A new host is rebuilt from SSM plus a backup.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: high (handover)

### REL-09: Error tracking and logs are not production-grade
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 30)
- الملفات: Server `SENTRY_DSN: ${SENTRY_DSN:-}` (compose:185), and ACCOUNTS says Sentry "لم يُضبط". `bundleRelease` requires a Sentry DSN and token (`build.gradle.kts:224-247`), so there is no AAB without a Sentry account. Logs are json-file 10m×3 per container (compose:9-13), with no off-host shipping.
- السبب الجذري: Sentry and log shipping were never set up.
- الحل الجذري: Sentry org with server and app DSNs. CloudWatch (awslogs) or another off-host sink with defined retention.
- الدليل: من المصدر، لم يُعد التحقق منه: Crashes go unseen. Logs are lost with the host, and incident forensics last minutes to days.
- إثبات الإغلاق: A test exception appears in Sentry. Logs are queryable after a container restart.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: unverified / partial
- خطورة الوكيل: high (launch)

### REL-10: Alerts are unproven and contradict the status file
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 31)
- الملفات: `deploy/aws/uptime.yaml:157-260` defines the api, whatsapp and disk alarms to one email after a manual SNS confirmation (`go-live.ps1:86-96`). STATUS «البيئة»: when the OpenWA disk is locked "الرموز تتوقف ولا يُنبَّه أحد".
- السبب الجذري: No test alarm. One recipient.
- الحل الجذري: Confirm the subscription, add a second recipient, fire `aws cloudwatch set-alarm-state` for each alarm.
- الدليل: من المصدر، لم يُعد التحقق منه: Nobody may learn about an OTP outage.
- إثبات الإغلاق: Each alarm email arrives.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: unverified
- خطورة الوكيل: high (launch)

### REL-11: Play paperwork is stale against the app
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 32)
- الملفات: `PLAY_DATA_SAFETY.md`: last updated 2026-11-24, before D139. It does not declare "User IDs", though `privacy.html` says Google and Apple account IDs are stored. Chat goes under "App activity" instead of "Messages". URLs (`:23-24`) point to the old host. `STORE_LISTING.md:85-89`: support email "not set (RA-ST-01)"; icon, feature graphic and screenshots missing. No reviewer "App access" plan (sign-in needs WhatsApp, and dev OTP is forbidden in production). No Advertising-ID or financial-features answers.
- السبب الجذري: The docs did not follow the D139 sign-in change.
- الحل الجذري: Update Data Safety (User IDs, Messages, deletion URL `/delete-account` on the final domain). Prepare a reviewer account with password or email sign-in. Produce the assets.
- الدليل: من المصدر، لم يُعد التحقق منه: Rejection risk, or a false declaration.
- إثبات الإغلاق: Console pre-launch report passes. A reviewer signs in without WhatsApp.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic / partial
- خطورة الوكيل: high (launch)

### REL-12: Recovery mostly unexercised on the server
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 33)
- الملفات: `restore-drill.sh` (into a scratch DB) is said to have run in go-live step 4 on 2026-11-29; the only evidence is that STATUS line. OPERATIONS states that PITR on the server, a new host from snapshot, and `rollback.sh` after its change have not been tried, and says the first two "must happen before launch". Single account and region.
- السبب الجذري: Drills were deferred.
- الحل الجذري: Run `pitr-restore.sh`, a full `restore.ps1` on a staging copy, and a snapshot-to-new-host drill. Record times.
- الدليل: من المصدر، لم يُعد التحقق منه: RPO and RTO claims are unproven for the real failure modes.
- إثبات الإغلاق: Times are recorded and the data compares equal.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: high (launch)

### REL-13: Capacity is the small instance; the template's own note says not for launch
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 34)
- الملفات: `server.yaml:18-21` ("use t3.medium or larger for a real launch"). `SCALING.md`: about 100 rps upper bound measured locally, about 17 rps once CPU credits are spent; Prisma pool 3 (no `connection_limit`); memory limits total about 1.5 of 2 GB. `OTP_GLOBAL_DAILY_LIMIT` 150 (compose:227) caps new sign-ups app-wide per day.
- السبب الجذري: Interim sizing.
- الحل الجذري: Use t3.medium or c7g.large and load-test the real host. The owner sets the OTP cap.
- الدليل: من المصدر، لم يُعد التحقق منه: A launch spike stalls the API or blocks sign-ups.
- إثبات الإغلاق: k6/autocannon run against production-like setup.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-14: The `prod:` script plants an active test provider
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 35)
- الملفات: `backend/scripts/prod/bootstrap-marketplace.cjs:18-19,60-115` (default phone `[phone]`, ACTIVE, phone verified, no `NODE_ENV`/host guard); `backend/package.json:92`. It is not in the image (`Dockerfile:14-16,73-75`).
- السبب الجذري: A leftover bootstrap tool.
- الحل الجذري: Delete it, or guard it like demo-seed.
- الدليل: من المصدر، لم يُعد التحقق منه: Test data reaches production if run with production credentials.
- إثبات الإغلاق: It refuses to run on a non-local DB URL.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-15: License and asset attribution gaps
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 36)
- الملفات: OFL fonts in `mobile/assets/fonts/*`, `admin-web/src/assets/fonts/*` without OFL text. No `showLicensePage`/`LicenseRegistry` in `mobile/lib`. SQLCipher (BSD-style, `net.zetetic:sqlcipher-android:4.10.0`) notice not shown. Sources and consent for `bride.jpg`, `groom.jpg`, `celebration_sky.jpg` undocumented (`pubspec.yaml:100`). No copyleft in shipped code (dbus MPL-2.0 is Linux desktop only; libvips LGPL is server-side only).
- السبب الجذري: Not tracked.
- الحل الجذري: Ship the OFL texts and register them, add a licenses screen, record photo releases.
- الدليل: من المصدر، لم يُعد التحقق منه: Attribution non-compliance; image rights unproven.
- إثبات الإغلاق: Licenses screen lists the fonts and SQLCipher.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-16: No real-device proof; acceptance tooling is Windows-desktop only
- الجزء: الإصدار والنشر
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 37)
- الملفات: STATUS: "لم يثبت: أي شيء على جوال حقيقي، ووصول الإشعارات عبر Firebase، ولوحة الإدارة بالعين". `walks.ps1:18-56` strips `flutter_secure_storage_windows` and runs `-d windows`. Goldens run only on Windows (`ci.yml:171-173`).
- السبب الجذري: Devices disconnected since 2026-11-25.
- الحل الجذري: Closed-testing track on two real phones covering the D132 push conditions.
- الدليل: من المصدر، لم يُعد التحقق منه: Push, OTP, App Links and the secure store on Android are unproven.
- إثبات الإغلاق: Recorded device walk.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: high (launch) / medium (handover)

### REL-17: Handover docs have drifted
- الجزء: الإصدار والنشر
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 38)
- الملفات: OPERATIONS (27 Oct): "the CI → release.ps1 → server chain has not been tried", but STATUS says it was deployed via go-live. `docs/backend/README.md` says 76 migrations (there are 153). STORE_RELEASE is dated Aug 11.
- السبب الجذري: Docs carry snapshot dates.
- الحل الجذري: Refresh or trim to current facts.
- الدليل: من المصدر، لم يُعد التحقق منه: Wrong guidance for a new team.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### REL-18: Privacy-policy details
- الجزء: الإصدار والنشر
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 39)
- الملفات: `privacy.html` says backups hold deleted data "up to 90 days", but compose `BACKUP_KEEP_MONTHS: 3` plus 7 daily disk snapshots can exceed that. OTP traffic passes a non-AWS server (rk-server) that "أين تُحفظ بياناتك" does not name.
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Align the retention figure; name the OTP processor and location.
- الدليل: من المصدر، لم يُعد التحقق منه: Minor mismatch.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### REL-19: Version pins are implicit
- الجزء: الإصدار والنشر
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 40)
- الملفات: No `.nvmrc` or `engines`. Flutter 3.41.7 is pinned only in `ci.yml:160`. targetSdk is inherited (Flutter 3.41.7 gives 36, `FlutterExtension.kt`).
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Add `.nvmrc`, `.fvmrc` and an explicit `targetSdk`.
- الدليل: من المصدر، لم يُعد التحقق منه: Toolchain drift.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### REL-20: iOS blockers (not needed for Play)
- الجزء: الإصدار والنشر
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/rel.txt (السطر 41)
- الملفات: No `DEVELOPMENT_TEAM`. No `PrivacyInfo.xcprivacy`. Sign in with Apple entitlement removed. `applinks:` points at the old host.
- السبب الجذري: Apple membership pending.
- الحل الجذري: Later.
- الدليل: من المصدر، لم يُعد التحقق منه: —
- إثبات الإغلاق: Archive builds.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: low

### DOC-01: No end-to-end local setup
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 99)
- الملفات: README.md; docs/README.md:24 («البدء» → MOBILE.md)
- السبب الجذري: Docs grew as logs, not guides.
- الحل الجذري: Write docs/SETUP.md: prerequisites and versions, then compose, `.env`, migrate, seed, `start:dev`, `flutter run` defines, admin dev server.
- الدليل: من المصدر، لم يُعد التحقق منه: MOBILE.md and backend/README have no start sequence. The steps exist only in script headers (`scripts/dev/*.ps1`) and JOURNEY_WALKS.md:47-71.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-02: Env reference incomplete
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 100)
- الملفات: handover/ENVIRONMENT.md:14-51; backend/.env.example
- السبب الجذري: Variables were added with features; docs were not updated.
- الحل الجذري: One table per environment: name, required?, default, source (`.env`, SSM, GitHub, dart-define).
- الدليل: من المصدر، لم يُعد التحقق منه: 0 hits in ENVIRONMENT.md or `.env.example` for: `AUTH_GOOGLE_CLIENT_IDS`, `AUTH_EMAIL_SMTP_URL`, `AUTH_EMAIL_FROM`, `AUTH_APPLE_*` (yet compose.yml has them), `AARAST_GOOGLE_SERVER_CLIENT_ID`. `MIN_CLIENT_CONTRACT` is absent from ENVIRONMENT.md. Also missing: admin Firebase variables, SSM `/aarast/sign-in/*`, GitHub repo variables (release-images.yml:42-46), Sentry build variables (build-android-release.ps1:52-55).
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-03: Operations depend on the manager personally
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 101)
- الملفات: STATUS.md:53-54; OPENWA_HOST_RECOVERY.md:109-123; deploy/aws/release.ps1:15; ~40 files with his personal domain (incl. mobile/android/app/build.gradle.kts, mobile/lib/core/routing/app_router.dart, mobile/ios/Runner/Runner.entitlements, admin-web/Dockerfile, backend/src/platform/config/runtime-environment.ts:187)
- السبب الجذري: Interim hosting on personal infrastructure.
- الحل الجذري: Owner decision: transfer key custody, the rk-server, the domain and the accounts. Document the transfer. Move the domain into configuration.
- الدليل: من المصدر، لم يُعد التحقق منه: The OpenWA disk key is tied to his Windows account. `aws login` happens from his device. The rk-server SSH user and IP are hard-coded.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-04: Contract-bump procedure is a no-op
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 102)
- الملفات: handover/OPERATIONS.md:77
- السبب الجذري: Doc written without the compose path.
- الحل الجذري: Add the variable to compose (code change), or correct the doc.
- الدليل: من المصدر، لم يُعد التحقق منه: `client-contract.ts:20` reads `MIN_CLIENT_CONTRACT`, but `deploy/aws/compose.yml` never passes it (0 hits).
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-05: Store build recipe drifted
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 103)
- الملفات: STORE_RELEASE.md:80-111, 226
- السبب الجذري: The recipe was copied into prose.
- الحل الجذري: The doc points to the script only; fix the script.
- الدليل: من المصدر، لم يُعد التحقق منه: `scripts/build-android-release.ps1:77-89` passes no `AARAST_GOOGLE_SERVER_CLIENT_ID`; the doc says to pass it. The doc hard-codes the old domain, while the script reads `.env.release`.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-06: Code IDs resolve only in "never read" archive
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 104)
- الملفات: docs/archive/*; DECISIONS.md:7
- السبب الجذري: Decisions were pruned; IDs live on in code.
- الحل الجذري: Keep the archive. Add docs/ID_GLOSSARY.md (prefix → defining file). Restore the cited D-rows.
- الدليل: من المصدر، لم يُعد التحقق منه: Code comments carry 1,670 RA-ids, 691 Q-ids, 2,089 D-ids and 45 J1-ids. About 13 D-ids in code (D04, D12, D14, D15, D19, D23–D28, D35, D39, D54) are missing from DECISIONS.md and exist only at commit `2492d244`.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-07: Handover cites a deleted checklist
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 105)
- الملفات: handover/README.md:37,39; ACCOUNTS.md:11-20; OPERATIONS.md:243,251; ADMIN_GUIDE.md:74
- السبب الجذري: File removed, references kept.
- الحل الجذري: Replace with concrete text.
- الدليل: من المصدر، لم يُعد التحقق منه: Items "6.1/6.9/4.20" refer to `V1_DELIVERY_CHECKLIST.md`, which was deleted.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-08: STATUS is a personal queue but is the "single source"
- الجزء: الوثائق
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 106)
- الملفات: STATUS.md:8,13-21,25,53-54
- السبب الجذري: Agent workflow document.
- الحل الجذري: Rewrite at the same path as neutral "Status and open decisions".
- الدليل: من المصدر، لم يُعد التحقق منه: «ينتظر رشاد», «فوّض رشاد المنفّذ», `D:\…` commands, owner phones. Also pinned by the portability test.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: high

### DOC-09: Constitution counts stale
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 107)
- الملفات: ARCHITECTURE_CONSTITUTION.md:15,16,5-6
- السبب الجذري: Snapshot frozen at commit `6a6ce5c4`.
- الحل الجذري: State that the counts come from the registry and the manifest, not from the text.
- الدليل: من المصدر، لم يُعد التحقق منه: Says "current 52 models" vs 78 (ownership-registry total). Says 76 migrations vs 153 pinned in `backend/architecture/published-migrations.json`. Refers to an "original design" no longer in the tree.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-10: Worktree rule contradiction
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 108)
- الملفات: Constitution:53-54 vs AGENTS.md (Git) and DECISIONS.md:153
- السبب الجذري: Two rule generations.
- الحل الجذري: Keep one rule, in CONTRIBUTING.
- الدليل: من المصدر، لم يُعد التحقق منه: "use an isolated worktree" vs "Do not create a branch or a worktree".
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-11: "superpowers files are pinned fixtures" overstated
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 109)
- الملفات: AGENTS.md (Architecture section)
- السبب الجذري: Blanket rule.
- الحل الجذري: List the exact pinned files.
- الدليل: من المصدر، لم يُعد التحقق منه: Only the two R8 files are byte-pinned (section 3). The 2026-11-11 plan and mockups are not pinned.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-12: Module roots stale
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 110)
- الملفات: ARCHITECTURE.md:11,14
- السبب الجذري: Registry `currentRoots` was copied.
- الحل الجذري: Regenerate the table from the registry plus `ls`.
- الدليل: من المصدر، لم يُعد التحقق منه: `backend/src` has no `auth`, `users`, `me`, `contexts`, `sharing` or `contribution-history` (moved under `src/modules`). `application-composition/` is not mentioned.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-13: False "MVP exclusions"
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 111)
- الملفات: backend/README.md:112-113; API_CONTRACT.md:4244-4256; MOBILE.md:322-349; ADMIN_WEB.md:116
- السبب الجذري: Copied product limits.
- الحل الجذري: Keep limits only in PRODUCT.md.
- الدليل: من المصدر، لم يُعد التحقق منه: They say "no confirmed bookings, no AI, no Docker". The code has `model Booking` (marketplace.prisma:390), `smoke:booking`, the assistant and `@anthropic-ai/sdk`.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-14: Language-rule contradictions
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 112)
- الملفات: PRODUCT.md:18 «عربي يمني»; DECISIONS.md:43; MOBILE.md:118
- السبب الجذري: Docs not swept after the decisions.
- الحل الجذري: Fix the lines.
- الدليل: من المصدر، لم يُعد التحقق منه: Against D129/D138 (the MSA migration is complete), and against DESIGN_SYSTEM.md:14-15.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-15: Stale code facts
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 113)
- الملفات: MOBILE.md:21,175,246; OFFLINE_SQLITE.md:49-100; ADMIN_WEB.md:77,89-97,119; DATABASE.md:11
- السبب الجذري: No owner per doc.
- الحل الجذري: Fix, and shorten to stable facts.
- الدليل: من المصدر، لم يُعد التحقق منه: Provider tabs (Calendar, not Services); DB version 10 (`local_database_mobile.dart:40`); `account_deletion_flow.dart` absent; `check-r10-scope` absent.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-16: Walk list incomplete
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 114)
- الملفات: JOURNEY_WALKS.md:9-20; STATUS.md:7,34
- السبب الجذري: Walk added without the doc.
- الحل الجذري: Add the row; state the order.
- الدليل: من المصدر، لم يُعد التحقق منه: 17 `*_walk_test.dart` files exist, including `new_provider_account_walk_test.dart` (D139). The doc lists 16.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-17: Tab count wrong
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 115)
- الملفات: STATUS.md:35 «التبويبات الأربعة»
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Fix.
- الدليل: من المصدر، لم يُعد التحقق منه: Five sections (`aarast_journey.dart:77-82`).
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-18: Map claims completeness
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 116)
- الملفات: docs/README.md:3
- السبب الجذري: Manual map.
- الحل الجذري: Link or archive.
- الدليل: من المصدر، لم يُعد التحقق منه: COUPLE_JOURNEY, PARTICIPANT_JOURNEY, STORE_LISTING, PLAY_DATA_SAFETY, REFINEMENT_SPEC, frontend/README and refinement/* are not linked. No `deploy//*.md` is linked.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-19: OpenWA docs contradict each other
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 117)
- الملفات: deployment/README.md:13-14; deploy/staging/README.md:61 vs OPENWA_OTP_MVP.md:104
- السبب الجذري: Several install generations.
- الحل الجذري: One OpenWA runbook.
- الدليل: من المصدر، لم يُعد التحقق منه: deploy/staging is "not deployed", yet the live `aarast-openwa.service` runs from it. One doc says "must never be used", another "the only approved manifest".
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-20: Store copy drift
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 118)
- الملفات: STORE_LISTING.md:75,88-94; PLAY_DATA_SAFETY.md:23-24,121
- السبب الجذري: Copy migration skipped docs.
- الحل الجذري: Re-extract the copy from the code.
- الدليل: من المصدر، لم يُعد التحقق منه: The strings differ from `providers.arb:338` and `contact_picker_service.dart:63,72`. Old-domain URLs.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-21: Admin guide stale
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 119)
- الملفات: ADMIN_GUIDE.md:5 and menus
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Rewrite from the navigation file.
- الدليل: من المصدر، لم يُعد التحقق منه: Differs from `admin-web/src/layout/adminNavigation.ts:94-248`.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-22: Gate commands duplicated and diverged
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 120)
- الملفات: AGENTS.md; qa/README.md:17-55; handover/README.md:61-64; frontend/README.md:21-45; backend/README.md:57-64; ADMIN_WEB.md:16-27
- السبب الجذري: Copy-paste.
- الحل الجذري: qa/README.md + gates.mjs only; everything else links there.
- الدليل: من المصدر، لم يُعد التحقق منه: handover uses `flutter test --exclude-tags golden`. Admin lists have 6, 9 and 10 commands. qa/README.md:31 bundles `process-ownership.test.mjs`, which gates.mjs:105 runs separately.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-23: No toolchain versions
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 121)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Put the versions in SETUP.
- الدليل: من المصدر، لم يُعد التحقق منه: Node 22 and Flutter 3.41.7 appear only in ci.yml:18,160. There is no `engines` field and no `.nvmrc`. qa/README.md:85 uses node:24.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-24: Verification logs inside reference docs
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 122)
- الملفات: MOBILE.md:266-308; ADMIN_WEB.md:179-208; MOBILE_QA.md §13; STORE_RELEASE.md:11-29; DIRECT_IP_API.md:45-61; backend/README.md:115-121
- السبب الجذري: Agents logged evidence in docs.
- الحل الجذري: Delete; git history keeps it.
- الدليل: من المصدر، لم يُعد التحقق منه: Pass counts, SHAs, an APK hash, "review approved".
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-25: docs-verify blind spots
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 123)
- الملفات: scripts/docs-verify.mjs:219-366
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Note it in qa/README.
- الدليل: من المصدر، لم يُعد التحقق منه: Scans only `docs/`. Skips `docs/superpowers/`. The `snapshot:` (lowercase) form escapes the stale-date check (API_CONTRACT.md:5, DATABASE.md:5). Moving the superpowers files elsewhere under `docs/` would expose them to the endpoint checks.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-26: Generator header wrong
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 124)
- الملفات: scripts/docs-sync.mjs:14-18
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Fix the comment.
- الدليل: من المصدر، لم يُعد التحقق منه: Header names `docs/backend/SCRIPTS.md` and `docs/MOBILE_ROUTES.md`; the real outputs are written at :439-451.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-27: Machine paths in docs and scripts
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 125)
- الملفات: AGENTS.md; qa/README.md:74-85; JOURNEY_WALKS.md:37; OPERATIONS.md:251; OPENWA_HOST_RECOVERY.md:92,112,120; deploy/staging/README.md:68-74; scripts/dev/*.ps1 headers; build-android-release.ps1:3; go-live.ps1:21,31; superpowers plans (~30 hits)
- السبب الجذري: Single-machine workflow.
- الحل الجذري: Use relative paths. Keep the drive-letter-case quirk as neutral guidance.
- الدليل: من المصدر، لم يُعد التحقق منه: `D:\projects\aarast`, `%LOCALAPPDATA%`, the owner's window.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-28: Approval evidence outside git
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 126)
- الملفات: STATUS.md:17,34
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Commit the approved pictures or drop the claim.
- الدليل: من المصدر، لم يُعد التحقق منه: Cites `scripts/walks/out/`, which is gitignored.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-29: Engineering know-how only in the manager's private agent memory
- الجزء: الوثائق
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 127)
- الملفات: (outside repo)
- السبب الجذري: Knowledge kept in agent memory.
- الحل الجذري: Add it to CONTRIBUTING / MOBILE_ARCHITECTURE.
- الدليل: من المصدر، لم يُعد التحقق منه: Not in repo docs, or only in the archive: how to add a dependency, table or controller without tripping the frozen gates; "no gate compiles Android Kotlin" (archive only); the root-builder `select` hang rule.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: med

### DOC-30: Empty baseline file
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 128)
- الملفات: docs/qa/mobile-test-baseline-linux.txt (0 bytes)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Delete and update D-line.
- الدليل: من المصدر، لم يُعد التحقق منه: Referenced only by DECISIONS.md:158 and the agent plan.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-31: Stale rule reference in a test comment
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 129)
- الملفات: backend/test/money-plan-fixtures.test.ts:557
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Reword.
- الدليل: من المصدر، لم يُعد التحقق منه: Cites "AGENTS.md rule 11"; there are no numbered rules any more.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-32: Design doc depends on an agent skill
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 130)
- الملفات: DESIGN_SYSTEM.md:6,43; COUPLE_JOURNEY.md:3; PARTICIPANT_JOURNEY.md:3; REFINEMENT_SPEC.md:256-257 («Claude Design»)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Merge the checklist. Keep the asserted phrases.
- الدليل: من المصدر، لم يُعد التحقق منه: —
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-33: Literal local dev credentials
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 131)
- الملفات: docker-compose.yml:11,100; scripts/dev/start-backend.ps1:43-44
- السبب الجذري: Dev convenience.
- الحل الجذري: Read them from `.env`.
- الدليل: من المصدر، لم يُعد التحقق منه: A local DB password and a JWT secret.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low

### DOC-34: Mixed document language
- الجزء: الوثائق
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/doc.txt (السطر 132)
- الملفات: Arabic: STATUS, DECISIONS, handover, JOURNEY_WALKS, DEMO_DATA. English: architecture, backend, frontend.
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Owner decision on the handover language.
- الدليل: من المصدر، لم يُعد التحقق منه: —
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: غير مذكور في المصدر
- خطورة الوكيل: low
