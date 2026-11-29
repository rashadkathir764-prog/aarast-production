# الجوال

بنود تقارير وكيل MOB، وبنود UI من جولة الواجهة، وبنود TEST التي تخص كود الجوال.

### MOB-01: A queued change left in `sent` is never sent again, never refused and can't be dropped
- الجزء: الجوال
- الخطورة: حرجة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 13)
- الملفات: `core/offline/local_database_mobile.dart:504-511`, `offline_sync_service.dart:650-681`
- السبب الجذري: the in-flight state has no recovery.
- الحل الجذري: when the database opens, and when a pass starts, turn every `sent` row into `failed`. It still counts as "may be on server" and is resent under the same `X-Client-Request-Id`. Also mark the in-flight item `failed` before each `sessionChanged` break.
- الدليل: من المصدر، لم يُعد التحقق منه: `markSyncItemSending` moves a row to `sent` only from `queued` or `failed`. No code anywhere moves `sent` back (`SyncQueueItem.sent` appears only at `local_database_mobile.dart:508` and in the JSON store). `pendingSyncItems` counts `sent` rows. On the next pass the move returns false and the item is skipped (`:657 continue`). Two paths leave a row in `sent`: the process is killed while the request is in flight, or the session changes and the loop exits through `sessionChanged ... break` (`:672-681`). That second path fits session expiry with `keepUnsentChanges`, where the queue survives. Blocked-only actions don't help: "drop" (`discardBlockedChange`) and "retry" (`requeueBlockedSyncItems`) only touch blocked rows. A stuck create also holds back every later edit of that row: `rewriteUnsentSyncItem` excludes `sent`, so the edit is queued after it and waits behind it forever. No test covers a relaunch with a `sent` row. الأثر: a payment or cost stays "تغيير واحد ينتظر" forever. The partner never sees it. If the server did get it before the kill, the phone shows it twice (server row plus the phone-only waiting row, `offline_contract.dart:83-140`). The only way out is signing out, which deletes it.
- إثبات الإغلاق: record a payment offline. Turn the network on behind a proxy that delays responses by 10 s, and force-stop the app mid-request. Reopen: today the sheet shows it waiting forever. After the fix it is sent once.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: critical

### MOB-02: Lost SQLCipher key = app dead on that phone, no way out in the app
- الجزء: الجوال
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 14)
- الملفات: `offline_database_key_vault.dart:51-69`, `local_database_mobile.dart:47-56`, `main.dart:215-232`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: if no key existed but the file does, delete the file before creating the database. On a decrypt failure, offer «ابدأ من جديد على هذا الجوال» (count unsent changes first), delete the file and its key, then go to sign-in.
- الدليل: من المصدر، لم يُعد التحقق منه: if the keystore entry is missing but the database file exists, `readOrCreate` writes a new key, and `openDatabase` on the old file fails. With `resetOnError: false`, a keystore read error throws as well. `main.dart` then shows `_SecureOfflineStorageFailureApp` ("أغلق التطبيق وافتحه مجددًا") with no action. Because the new key is now stored, every relaunch fails the same way. STATUS lists RA-MO-345 as open. الأثر: the app stays unusable on that phone until the person clears app data, which most won't know to do.
- إثبات الإغلاق: delete only the keystore entry with adb, launch, and the app reaches sign-in.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high

### MOB-03: Custom build-error screen is switched off after the first sign-in or sign-out
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 15)
- الملفات: `app.dart:607-621`, `main.dart:579-857`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: set `ErrorWidget.builder` once in `main()`, outside the session subtree. Make `ReaderVoice` derive from the current profile instead of being reset in `dispose`.
- الدليل: من المصدر، لم يُعد التحقق منه: `AarastBuildErrorBoundary` sits inside `AarastApp`, which is inside `AarastSessionBoundary`, keyed by the account. When the account identity changes, the new state's `initState` saves the old lambda as "previous", then the old state's `dispose` (end of frame) sets `ErrorWidget.builder` back to Flutter's default. Same pattern: `_AarastPlanProfileScopeState.dispose` calls `ReaderVoice.speakTo(feminine:false)` after the new scope has already set it. Nothing in `test/` references `ErrorWidget.builder`. الأثر: for the rest of the session after a first sign-in or a sign-out, a build error shows a grey box in release with no «العودة». Words outside widgets speak in the masculine until the next rebuild.
- إثبات الإغلاق: a widget test that signs out, throws in a build, and expects `app-build-error-boundary`.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: medium

### MOB-04: Dropping a refused "create" leaves its dependent changes and ghost rows behind
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 16)
- الملفات: `local_database_mobile.dart:366-379`, `offline_sync_service.dart:348-364`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: cascade the drop to queue items whose endpoint or payload names the local id, and to their cached rows. When dropping an edit, mark the row clean (or re-read it from the server).
- الدليل: من المصدر، لم يُعد التحقق منه: `discardLocalEntity` deletes only that row and its own queue items. Payments or schedules referring to `queued-cost-…` stay queued. Once the parent is gone, `_waitsForAnotherChange` no longer holds them back, so they go out with the local id and get refused. Dropping a refused edit only deletes the queue item (`markSyncItemSynced`). The cached row keeps `dirty=1`, and `replaceCachedList(preserveDirty:true)` never deletes it. A row deleted elsewhere therefore stays in the offline copy for good. الأثر: after dropping one refusal, new refusals appear for things the person already dropped. Deleted guests or costs reappear whenever the app is offline.
- إثبات الإغلاق: offline, add a cost and a payment on it, make the cost get refused, drop it. Expect no new refusal and no payment row.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: medium

### MOB-05: Chat messages and provider offers written offline sit in plaintext SharedPreferences
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 17)
- الملفات: `features/chat/data/chat_outbox.dart:71-116`, `provider_portal/data/provider_offer_queue.dart:118-161`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: move both into SQLCipher (`local_meta` or their own tables) behind the same contract.
- الدليل: من المصدر، لم يُعد التحقق منه: both queues use `_preferences.setString(... jsonEncode(...))`. MOBILE_ARCHITECTURE says message sending stays online-only and that SQLCipher holds structured offline data. الأثر: message text, phone numbers and offer prices are readable on a rooted phone or through a file dump.
- إثبات الإغلاق: inspect `shared_prefs/*.xml` after an offline send: no `aarast_chat_outbox:` key.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven (privacy gap)
- خطورة الوكيل: medium

### MOB-06: Image upload has no send timeout or cancel
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 18)
- الملفات: `core/network/api_client.dart:49-55, 772-790`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: add a `sendTimeout` scaled to the byte count, and a cancel button.
- الدليل: من المصدر، لم يُعد التحقق منه: `_uploadDio` sets only connect and receive timeouts, and `putBytes` passes no `sendTimeout` or `CancelToken`. There is no outer `.timeout` around uploads. الأثر: a receipt or provider photo upload on a stalled 3G link spins until the operating system gives up, which can take minutes.
- إثبات الإغلاق: throttle the network to 0 during an upload. Expect an error within the bound.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: medium

### MOB-07: Provider opening the app from a push lands in the couple's inbox
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 19)
- الملفات: `core/push/push_lifecycle_bridge.dart:139-159`, `app.dart:78-88`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: keep the tap pending until the contexts have loaded, or decide from the push payload's audience.
- الدليل: من المصدر، لم يُعد التحقق منه: `_selectedContext` is null until `refresh()` finishes (`account_context_controller.dart:105`). The tap is claimed on the first frame after the cached user is known, so `isProviderAccount()` returns false, `go(«/notifications»)` runs, and that route has no provider handling.
- إثبات الإغلاق: on a provider account with the app killed, tap a push. Expect «/provider/notifications».
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: unverified
- خطورة الوكيل: medium

### MOB-08: A direct edit can be overwritten by an older queued edit of the same row
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 20)
- الملفات: `core/offline/offline_contract.dart:405-430, 533-554`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: while a change of that entity waits, fold the new edit into it (`replacePendingForEntity`) instead of sending directly.
- الدليل: من المصدر، لم يُعد التحقق منه: `queued()` sends directly whenever the server is reachable, even while an older change of the same row waits (5xx-failed, waiting for retry, or still in the sync pass). `lastRead` sends no `expected` while a change waits. Only costs, schedules, guests and tasks send `expected` (8 call sites); funding sources, plan events and settings don't. الأثر: on those three, the older value replays last and wins.
- إثبات الإغلاق: make a funding edit return 503, edit it again online. Expect the second value to stay.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MOB-09: The route tree is re-described in 5 places with hand-written strings
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 21)
- الملفات: `app_router.dart:580-640`, `aarast_v3_adaptive.dart:351-447`, `aarast_back_button_dispatcher.dart:200+`, `last_place_keeper.dart:33-42`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: one route table carrying access, contract and parent, read by all five.
- الدليل: من المصدر، لم يُعد التحقق منه: the same route tree is matched by hand in the GoRouter tree, the access map, the screen catalog's regexes, the back dispatcher's fallbacks and `_planTabs`, and `_celebratesOnce`. The catalog still matches «/guest-onboarding-preview», which is not a route (the real one is «/dev/guest-onboarding»). الأثر: a new route has to be added in five places, and a missed place fails silently (wrong back target, wrong permission).
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MOB-10: Composition root repeats every provider's constructor in create and update
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 22)
- الملفات: `main.dart:593-856`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: one factory per provider, passed to both.
- الدليل: من المصدر، لم يُعد التحقق منه: each of the 14 plan-scoped providers is constructed twice, once in `create:` and once in `update:`. It has already drifted: `ProviderMarketplaceProvider` gets `catalogAudience` only in `update` and is patched afterwards with `configureCatalogAudience`.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MOB-11: `ProviderDashboardProvider` holds the whole provider portal
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 23)
- الملفات: `provider_portal/providers/provider_dashboard_provider.dart` (1781 lines)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: split it by area, behind the same API.
- الدليل: من المصدر، لم يُعد التحقق منه: 37 async operations in one class: application, claim, profile, portfolio, services, packages, quotes and offers, reviews, bookings, capacity, ledger, calendar. One `notifyListeners` rebuilds every portal screen.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MOB-12: Money sums, parsing and loading done inside widgets
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 24)
- الملفات: `wedding_plan_dashboard_screen.dart:45-73, 400-490`; `home/data/dashboard_summary_sources.dart:880`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: the summary provider exposes the derived figures, and there is one parser.
- الدليل: من المصدر، لم يُعد التحقق منه: `afterWeddingFrom` adds up money in the screen file. `_homeFunding` schedules `loadMoney` from a build helper. There are 20 or more ad-hoc `num.tryParse`/`double.tryParse` calls in screens and widgets, some stripping commas and some not. `_moneyValue` duplicates `moneyValue`. الأثر: the home and the money tab can disagree.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MOB-13: "One source of words" (D129) is mostly not true
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 25)
- الملفات: `core/l10n/aarast_text.dart`; ~398 files
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: move the remaining copy by feature, and fail the gate on any new Arabic literal.
- الدليل: من المصدر، لم يُعد التحقق منه: about 8,700 lines with Arabic literals in 398 files outside `l10n/`, against roughly 212 `context.text`/`aarastText` uses in about 83 files. Gender is handled through 1,109 inline `say(m, f)` / `planWord` pairs. الأثر: copy fixes need code edits all over the app, and the l10n gate gives a false sense of coverage.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MOB-14: Switching plan during a sync marks an accepted write as failed
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 26)
- الملفات: `api_client.dart:99-115, 526-538`; `offline_sync_service.dart:694-702`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: exempt sync-queue requests from the context check (the queue is account-wide).
- الدليل: من المصدر، لم يُعد التحقق منه: responses tagged with an old context generation are rejected as `cancel` even when the server answered 201. The sync code then calls `markSyncItemFailed` (one attempt spent) and sets `syncError`. The idempotent replay heals it about 10 s later.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### MOB-15: Strings joined with « · » outside `factsLine`
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 27)
- الملفات: 37 files, e.g. `finance/widgets/funding_sheets.dart:96-106`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: at least 49 single-line interpolated `'$a · $b'` strings in 37 files, plus 2 `join(' · ')`. `factsLine` has 94 call sites, but its doc says it is "the one implementation". STATUS item 3 already knows about this. الأثر: lines can break inside a fact.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### MOB-16: Pending-changes titles: decimal point dropped, 9 of 16 change types unnamed
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 28)
- الملفات: `offline_sync_service.dart:1323-1370`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: use `fullMoneyFromText`, and cover every queued type. Separately, `loadBlockedIssues` and `SyncIssueSummary` are not used by any screen.
- الدليل: من المصدر، لم يُعد التحقق منه: `amount.replaceAll(RegExp(r'[^0-9]'), '')` turns "1500.50" into "150,050". `_syncEntityLabel` has no entry for guest, guest_group, funding_source, plan_event and 5 other types, so they read «التغيير المحلي».
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: low

### MOB-17: Extra reads: sheet re-queries the DB on every rebuild; every money screen re-downloads all money
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 29)
- الملفات: `offline_status_widgets.dart:345`; `finance_provider.dart:202-330`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: keep the future in state, and refresh money only when it is older than a short window.
- الدليل: من المصدر، لم يُعد التحقق منه: the pending-changes sheet calls `FutureBuilder(future: _load())` inside a `StatelessWidget.build`. Each money screen's open runs one permissions request, four money requests, then every page of costs.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### MOB-18: Dates and times read on three different clocks
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 30)
- الملفات: `core/utils/arabic_date_formatter.dart:29-60`, `finance/models/funding_source.dart:135-136`, `notifications_screen.dart:629`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: one reader per kind of value (a day vs. a moment).
- الدليل: من المصدر، لم يُعد التحقق منه: plan days go through `planDayFromJson` (+3 h). `paidAt` and `dueDate` use raw `DateTime.tryParse` fields. Notifications use `toLocal()`. الأثر: if the server stores a time instant there, a payment made between 00:00 and 03:00 Sana'a time shows the previous day.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: unverified
- خطورة الوكيل: low

### MOB-19: Architecture docs contradict the code
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/mob.txt (السطر 31)
- الملفات: `docs/frontend/MOBILE_ARCHITECTURE.md`, `OFFLINE_SQLITE.md:169-172`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: MOBILE_ARCHITECTURE (snapshot 2026-08-11) says chat sending is online-only; the outbox exists. OFFLINE_SQLITE says no discard for blocked work and promises a "recovery screen"; the code has discard (D86) and the screen has no action.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: low

### TEST-01: The on-screen money verdict for `COVERED_IF_PLEDGES` is asserted nowhere. The test that claims to cover it tests a model no screen uses for that.
- الجزء: الفحوص
- الخطورة: حرجة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 31)
- الملفات: `mobile/lib/features/finance/widgets/money_cover_words.dart:75-76`; `mobile/test/features/finance/money_terms_test.dart:5-7,108-128`; `docs/project/MONEY_TERMS.md` «ما يُختبر»
- السبب الجذري: The test was written against an intended shared model that the screens never adopted.
- الحل الجذري: Make `moneyHeadline` the only source of the verdict and the budget state on both screens, and delete the dead fields. Or test `moneyCoverTag` directly and assert the tag widget (not tag plus sheet) on the money tab and the home for all 4 verdicts. Fix the MONEY_TERMS test list.
- الدليل: من المصدر، لم يُعد التحقق منه: `moneyHeadline(` has one caller in lib (`money_overview_screen.answer.dart:195`), which reads only lead, mahrPart, agreementsPart, agreed, paid and paidShare. `verdict`, `shortBy`, `budget`, `budgetTotal`, `committedInBudget`, `overBy`, `mahrInsideBudget` and `leadIsOwners` have no reader in production. The home card (`aarast_dashboard_money_card.dart`) never calls `moneyHeadline`; the test header's claim that the two screens «cannot say two different things» is false. The real tag `moneyCoverTag` → `'يكفي إن وصل الموعود'`, `conditional: true` is never asserted: grep finds 0 tests with `conditional: true` or with that exact tag text. `_coverText` (`money_summary_answer_test.dart:257-273`) joins the tag with the sheet text, so `contains('يكفي إن وصل موعود أبوي')` passes from the sheet alone. MONEY_TERMS also cites `home_final_test.dart`, which does not exist. المخالَف: MONEY_TERMS «ممنوع: قول «يكفي» مجردًا حين يكون الحكم COVERED_IF_PLEDGES»; D103, D113
- إثبات الإغلاق: Plant mutant 28. A test must go red.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: critical

### TEST-04: Home money card tests inject the verdict and then find the string they injected.
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 34)
- الملفات: `mobile/test/features/wedding_plans/bride_home_test.dart:380-386, 448-456`; `dashboard_money_card_figures_test.dart:215`; prod `wedding_plan_dashboard_screen.dart:415-437`
- السبب الجذري: The tests sit below the screen's own composition.
- الحل الجذري: Feed a `MoneySummary` with `coverage` into the dashboard screen and assert the tag for each verdict, with hide on and off.
- الدليل: من المصدر، لم يُعد التحقق منه: The tests pass `verdict: (… words: 'تكفي')`. Production emits `'يكفي'`: the fixture is a string production never produces. The mapping from coverage and «أخفِ المبالغ» (hide amounts) to the tag at `:422-428` runs in no test. The home hide test (`dashboard_live_truth_test.dart:150-195`) has no coverage, so it has no tag. المخالَف: D113; D103 (the same verdict everywhere); hide amounts
- إثبات الإغلاق: Plant mutant 29.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high

### TEST-06: The phone's production offline store (SQLCipher) runs in no automated suite, including the money wipe on lost permission.
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 36)
- الملفات: `mobile/lib/core/offline/local_database_mobile.dart:432-451` (1041 lines); `integration_test/offline_queue_sqlite_android_test.dart`
- السبب الجذري: Two implementations share one contract, and only one is tested.
- الحل الجذري: Run the contract test suite against both implementations (SQLite FFI on desktop), or an emulator CI job. Cover `deletePlanMoney` for every table in `planMoneyCacheTables`.
- الدليل: من المصدر، لم يُعد التحقق منه: Unit tests and Windows walks use `JsonLocalDatabase` (`docs/qa/README.md`). The device test is run by hand, was last changed 2026-11-07, and never calls `deletePlanMoney` (RA-MO-336, added 2026-11-24) or the RA-MO-344 changes (`git show 5c05bf7ce 2e1f1c725`). المخالَف: Product limit «Financial data is private»; D85
- إثبات الإغلاق: Plant mutant 22.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: unverified
- خطورة الوكيل: high (privacy, offline money)

### TEST-09: Golden images are regenerated in the same commit as the behaviour change, and CI never runs them.
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 39)
- الملفات: `ci.yml` mobile job `--exclude-tags golden`; commits `f1eb17602` (182 PNGs), `a7e43372d` (63 PNGs)
- السبب الجذري: Goldens act as approval pictures, not regression tests.
- الحل الجذري: Regenerate goldens in a separate commit naming the decision. Add a Windows CI golden job (STATUS already lists it as open).
- الدليل: من المصدر، لم يُعد التحقق منه: Golden failure folders are dated 2026-11-28 21:29 and 2026-11-29 07:04 (e.g. `test/failures` auth_login and more_menu at 07:04), and those exact images were rewritten in `a7e43372d` at 08:24. المخالَف: QA rule «a changed image is viewed before it is regenerated» (cannot be proven from the repo)
- إثبات الإغلاق: Look at the git log of the PNG files.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### TEST-10: The D85 offline contract test only catches typed dio calls.
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 40)
- الملفات: `mobile/test/core/offline/offline_contract_test.dart:14-16`
- السبب الجذري: Pattern matching instead of type analysis.
- الحل الجذري: Match `\.dio\.\w+[<(]`, or forbid `dio` in «/data/» files outside the offline helpers.
- الدليل: من المصدر، لم يُعد التحقق منه: The regex matches `.dio.(get|post|patch|put|delete|request)<`. Untyped `dio.get(`, `dio.fetch`, `dio.head` and `dio.download` escape it. المخالَف: D85 contract
- إثبات الإغلاق: Plant mutant 27.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### UI-01: رأس المال يجمع «1 مليون» و«600,000» في سطر واحد
- الجزء: واجهة الجوال
- الخطورة: غير مذكور في المصدر
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: الخطوة التالية، فقرة جولة الواجهة (العيوب المعروفة))؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: رأس المال يجمع «1 مليون» و«600,000» في سطر واحد
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-02: نسبة الضيوف تُكتب «86/124» وغيرها «86 من 124»
- الجزء: واجهة الجوال
- الخطورة: غير مذكور في المصدر
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: الخطوة التالية، فقرة جولة الواجهة (العيوب المعروفة))؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: نسبة الضيوف تُكتب «86/124» وغيرها «86 من 124»
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-03: إجابة «ما أحتاجها/بعدين» في الرئيسية وإجابة «لا أحتاجه/لاحقًا» في شاشة البند: كلمتان لأمر واحد
- الجزء: واجهة الجوال
- الخطورة: غير مذكور في المصدر
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، «من مراجعة الكود ولم يُصلح»)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: إجابة «ما أحتاجها/بعدين» في الرئيسية وإجابة «لا أحتاجه/لاحقًا» في شاشة البند: كلمتان لأمر واحد
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-04: priceAgeLine في provider_trust_signals.dart بلا مستعمل
- الجزء: واجهة الجوال
- الخطورة: غير مذكور في المصدر
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، «من مراجعة الكود ولم يُصلح»)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: priceAgeLine في provider_trust_signals.dart بلا مستعمل
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-05: رقم هيرو تبويب المال يُقرَّب لعُشر المليون («2.2 مليون» لمبلغ 2,150,000) والرئيسية تكتبه كاملًا
- الجزء: واجهة الجوال
- الخطورة: غير مذكور في المصدر
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، «من مراجعة الكود ولم يُصلح»)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: رقم هيرو تبويب المال يُقرَّب لعُشر المليون («2.2 مليون» لمبلغ 2,150,000) والرئيسية تكتبه كاملًا
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-06: شريط فاتح فوق سماء شاشة الفتح تحت شريط الحالة (ملاحظة شكلية على محاكي أندرويد 16)
- الجزء: واجهة الجوال
- الخطورة: غير مذكور في المصدر
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، محاكي أندرويد 16)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: شريط فاتح فوق سماء شاشة الفتح تحت شريط الحالة (ملاحظة شكلية على محاكي أندرويد 16)
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة المصدر: مفتوحة لجولة الواجهة
