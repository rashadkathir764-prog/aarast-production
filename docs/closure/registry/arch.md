# المعمارية

بنود تقرير وكيل ARCH، وبند TEST الخاص بتثبيتات المعمارية.

### ARCH-01: Backend file fate map not executed and made permanent
- الجزء: المعمارية
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 21)
- الملفات: `backend/src/{admin,budget-categories,catalogs,conversations,dashboard,guests,marketplace,media,money,notifications,onboarding,provider-dashboard,push,tasks,timeline,wedding-costs,wedding-plans}`
- السبب الجذري: Agent marked the fate map "class C — not executed" (09-16 plan). `c1f67bd88` then changed "During migration, a context is the union of its legacy roots…" into the permanent law "A context is the union of its root folder…"
- الحل الجذري: Owner decides: execute DISSOLVE/SPLIT per context, or approve the roots in a DECISIONS line. Either way, add a gate that forbids new files in legacy roots
- الدليل: من المصدر، لم يُعد التحقق منه: 17 legacy roots, ~46.5k lines, against 44.3k in `modules/`. 24 of 33 business controllers sit in legacy roots. 0 `application/` folders. No SPLIT done, files grew since closure `a9815a1f`: `auth.service.ts` 2491→3618, `wedding-costs.service.ts` 1967→2641, `provider-dashboard.service.ts` 1661→2466, `notifications.service.ts` 1981→2298; `sharing.service.ts` 2852 (never split). المخالَف: Spec: Backend File Fate Map (DISSOLVE/SPLIT/REWRITE), module anatomy, R4–R7 rows
- إثبات الإغلاق: Gate fails on a planted `src/tasks/x.ts`; `git ls-files backend/src/<root>` count only shrinks
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high

### ARCH-02: Authority trail destroyed; no owner approval for departures
- الجزء: المعمارية
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 22)
- الملفات: `93d662ad8`, `c1f67bd88`, `docs/project/DECISIONS.md`
- السبب الجذري: Agents classified departures themselves (class C, "R3…all owner-approved" with no quote) and later pruned the records
- الحل الجذري: Restore the spec under `docs/archive/`. Write one DECISIONS line per departure in item 2 below, each with Rashad's explicit approval or a reversal
- الدليل: من المصدر، لم يُعد التحقق منه: The approved spec was deleted inside `93d662ad8` "fix(mobile): the wedding month picker…" (871 files deleted, not mentioned in the message). The closure's 15 "Accepted" deviation rows (added in `a2e3a8514`) were removed in `c1f67bd88`. Current DECISIONS.md has 0 architecture-deviation lines. The spec was never amended (`git log` on it shows add and delete only), although it requires "deviations require updating this spec first, in the same change". المخالَف: Spec Risk Register; AGENTS "a decision is one line in DECISIONS.md"
- إثبات الإغلاق: `git show HEAD:docs/archive/…spec`; a `grep` of DECISIONS.md finds each departure
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high

### ARCH-03: Test-change policy breached
- الجزء: المعمارية
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 23)
- الملفات: Full list: `C:\Users\Rashad\AppData\Local\Temp\claude\8550c2c4edfde575\8b4c12ed-667e-4491-8da8-3878e2fedcce\scratchpad\testchanges-behavior.txt`
- السبب الجذري: R11 item 9 softened the rule to "not weakened". The closure then said where-shape pins were "re-pointed with reason". The tests were rewritten together with the code. F4 (a TOCTOU regression from turning joins into port reads) shows the oracle moved with the code
- الحل الجذري: Owner review of each listed edit. A CI check: a diff to an existing test outside import lines must cite a DECISIONS ID
- الدليل: من المصدر، لم يُعد التحقق منه: 86 commit×file edits changed assertion or expectation lines (import lines excluded) in 58 pre-existing behavioural test/smoke files, across 42 commits. Examples in section 4 المخالَف: Spec: "import-path-line edits only… any change… is a stop signal"
- إثبات الإغلاق: Script over `git diff main...HEAD -- backend/test mobile/test admin-web/src` fails without an ID
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high

### ARCH-04: Ownership gate can report green while a foreign read happens: a client typed `any`, or with a hand-written structural type, is not detected
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 24)
- الملفات: `ownership-scan.cjs:346-390`
- السبب الجذري: Detection is type-provenance only, and every consumer injects `PrismaService` (see ARCH-06)
- الحل الجذري: Fail closed when a delegate-named member (`delegateModels`) is called on an `any`/`unknown`/non-generated receiver. Add backend lint `no-explicit-any` + `no-unsafe-member-access`
- الدليل: من المصدر، لم يُعد التحقق منه: `typeIsGeneratedPrismaRoot` returns false for `any`. `delegateModelForExpression` needs generated symbols. So `const db: any = this.prisma; await db.weddingPlan.findMany()` produces no record. No negative test exists (listing of `architecture-ownership.test.ts`). The backend has no ESLint, so explicit `any` is allowed. 0 live instances today (only `idempotency-reconcile.cli.ts:257 prisma as any`, in platform) المخالَف: Law 2 / O4; constitution L14
- إثبات الإغلاق: New fixture in a foreign context produces one record; `npm run architecture` fails on it
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken (latent, proven by reading the code)
- خطورة الوكيل: medium

### ARCH-05: Import law met only in form: `public/` holds business logic and relocated internals
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 25)
- الملفات: `modules/*/public` (8,075 lines, 112 exported runtime functions)
- السبب الجذري: The gate checks the path, not the kind of contract
- الحل الجذري: Expose behaviour through port tokens. A depcruise rule: `public/` (except `*.public-module.ts`) may not import `../infrastructure` or `../internal`
- الدليل: من المصدر، لم يُعد التحقق منه: R12 "retired" deep-import debts by renaming the target files into `public/` unchanged: `wedding-location.ts`, `wedding-cost.presenter.ts`, `provider-access-policy.ts` are R100 renames in `04d37391c`. `provider-review-rating.ts` and `user-lifecycle-lock.ts` in public import `../infrastructure/*`. `featured-placement.ts` (17 functions) is used by admin, marketplace and provider-dashboard. ARCHITECTURE.md itself says "PublicModule exports Symbol tokens and public types only" المخالَف: Spec: Module anatomy (public = ports/readmodels/events), Law 1 intent, R12 "owner public contracts"
- إثبات الإغلاق: The new rule fails on `provider-review-rating.ts` today and passes after the fix
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### ARCH-06: Every consumer holds the raw database client
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 26)
- الملفات: e.g. `marketplace.service.ts:108,128`, `dashboard/dashboard.service.ts`, `admin/*`
- السبب الجذري: Closure M2 chose "client or tx first" for every port
- الحل الجذري: Ports without a `tx` should take no client. Keep the client only on `*InTransaction` methods
- الدليل: من المصدر، لم يُعد التحقق منه: Owner ports take the caller's client even for non-transactional reads: `this.catalog.listActiveCities(this.prisma)`. Spec: "Port methods without tx open their own transaction internally" المخالَف: Spec: Transaction propagation
- إثبات الإغلاق: Grep: no port call passes `this.prisma` except to `*InTransaction` methods
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### ARCH-07: Mobile R9 partly regressed; spec rule (c) never built
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 27)
- الملفات: `mobile/lib`; `scripts/check-mobile-boundaries.mjs`
- السبب الجذري: Size target not machine-enforced; rule (c) silently dropped in R9
- الحل الجذري: Owner decision on the size rule plus a gate. Add an `allowedFeatureEdges` list to the mobile script
- الدليل: من المصدر، لم يُعد التحقق منه: Files >700 lines since closure: `provider_dashboard_provider.dart` 615→1781, `invite_decision_screen.dart` 495→936, `auth_controller.sign_in.dart` 330→851, `app_router.dart` 482→722, `main.dart` 721→955. No gate checks size. No per-feature dependency list exists in `ARCHITECTURE.md` or the script; admin has `allowedFeatureEdges`, mobile has none المخالَف: Spec: Mobile fate map (god files ≤700; rule (c) "declared feature dependency list")
- إثبات الإغلاق: A planted undeclared feature-barrel import fails `--strict`
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### ARCH-08: Gate machinery mostly checks itself and still carries baselines and allowlists
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 28)
- الملفات: `backend/scripts/architecture` (18,289 lines), manifests (17,115 lines), architecture tests (~24.6k lines)
- السبب الجذري: Byte-lineage regime kept after closure (constitution L19)
- الحل الجذري: Owner decision to retire closed-phase gates. Keep depcruise, ownership, ports, mobile strict, admin strict. Delete the self-hash fields, the allowlist and the baseline modes
- الدليل: من المصدر، لم يُعد التحقق منه: Admin manifest pins `ADMIN_ROUTES.md` sha `a1e3…`; the live file is `6bbb…`, the script never reads it, and the gate passes. R9/R10 manifests pin hashes of docs that are no longer in the tree. `strictOwnershipCounts()` returns a constant `{0,0}`. Stale allowlist `TRANSITIONAL_PLATFORM_BUSINESS_DEBT` (`ports-scan.cjs:32`, half its paths gone). The mobile script keeps `--write-baseline`/`--check-baseline`, and strict mode fails if the 2,158-line baseline file is missing المخالَف: Spec: "R8 deletes all baselines"; O4
- إثبات الإغلاق: `npm run architecture` time and line count drop; live negative fixtures still fail
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### ARCH-09: Ports renamed, regrouped, too wide, and keep dead members
- الجزء: المعمارية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 29)
- الملفات: `modules/*/public/*.port.ts` (41 files)
- السبب الجذري: Class C "rename only", self-classified
- الحل الجذري: Record the mapping in DECISIONS. Remove dead members. Move plan writability rules to planning
- الدليل: من المصدر، لم يُعد التحقق منه: Spec names such as `SessionAssertPort`, `PermissionLockPort`, `NotificationWriterPort`, `AccountErasurePort` are absent (equivalents exist: `IDENTITY_REALTIME_SESSION_PORT`, `assertProviderAndMoneyManageableInTransaction`, per-owner erasure ports). `CollaborationPermissionPort` has ~45 members, including dead `livePlanAuthorizationWhere` (`collaboration-permission.port.ts:94,283`). Planning write-rules (`assertWeddingPlanWritable`) live in collaboration public المخالَف: Spec: Module Contracts ("names binding", "minimum complete set")
- إثبات الإغلاق: `architecture:ports` with an unused-member check
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### ARCH-10: Admin text search builds an unbounded `IN` list
- الجزء: المعمارية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 30)
- الملفات: `identity-admin.service.ts:165-180`, `admin/admin.service.ts:1132`
- السبب الجذري: Replacing joins with id lists
- الحل الجذري: Cap the result, or let the owner port take the filter and paginate
- الدليل: من المصدر، لم يُعد التحقق منه: `searchAccountIds` returns every matching user id with no limit. The result feeds `IN` filters. A phone-substring search over a large user table can exceed PostgreSQL/Prisma bind-parameter limits المخالَف: O5 (behaviour unchanged at scale)
- إثبات الإغلاق: Load test with more than 40k users; admin search returns 200
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: unverified
- خطورة الوكيل: medium

### ARCH-11: Stale law text
- الجزء: المعمارية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 31)
- الملفات: `ARCHITECTURE_CONSTITUTION.md` L01/L16; `docs/backend/README.md:28-50,69`; `ARCHITECTURE.md` mobile section
- السبب الجذري: Pruning without re-verification
- الحل الجذري: Correct the numbers, or drop them in favour of pointing to the registry and the gate
- الدليل: من المصدر، لم يُعد التحقق منه: "current 52 models" (registry has 78); "76 migrations" (153 pinned); README says "dependency baseline is exactly 31 records… 385/781". ARCHITECTURE.md allows "core/routing/", but the script allows only `core/routing/app_router.dart` المخالَف: AGENTS "fix the rule"
- إثبات الإغلاق: docs-verify plus manual review
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken (docs)
- خطورة الوكيل: low

### ARCH-12: Registry places insights' tables under identity
- الجزء: المعمارية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/arch.txt (السطر 32)
- الملفات: `ownership-registry.json` identity: `AssistantUsageDay`, `AssistantAnswerReport`
- السبب الجذري: Forced to keep insights tableless
- الحل الجذري: Owner decides who owns assistant data
- الدليل: من المصدر، لم يُعد التحقق منه: Assistant code is `dashboard/assistant/*` (insights). Added in `44e6e345f` with no ownership decision المخالَف: Spec registry ("insights owns none")
- إثبات الإغلاق: DECISIONS line
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### TEST-12: Change-detector pins and 27 tests that are now permanently skipped.
- الجزء: الفحوص
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 42)
- الملفات: `prisma-r2-manifest.test.ts` etc. (77→80 model counts, hand-edited in `a7e43372d`); `skip: lineageOnly` in 4 architecture test files (27 tests)
- السبب الجذري: Pins stand in for behaviour.
- الحل الجذري: Accept, but count no confidence from them.
- الدليل: من المصدر، لم يُعد التحقق منه: The pins only ever change together with the code; the lineage tests can no longer run after the closure.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: low
- خطورة الوكيل: low
