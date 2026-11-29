# المال والأمان وجودة الكود

بنود تقارير وكلاء MONEY وSEC وCODE، وبنود TEST التي لا تخص الجوال ولا المعمارية.

### MONEY-01: Rejecting an offer returns its price to a member who may not see money
- الجزء: المال
- الخطورة: حرجة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 27)
- الملفات: `backend/src/marketplace/marketplace.service.ts:698`; `marketplace.presenter.ts:554`; `quote-offer-rejection.ts:76`
- السبب الجذري: The presenter defaults to showing everything, and the reject path passes no visibility
- الحل الجذري: Make `showFinancials` a required argument with no default. Pass `permissions.canViewMoney(planContext)` from the rejection transaction. Audit the other callers (`marketplace.service.ts:638`, `provider-dashboard.service.ts:1524`).
- الدليل: من المصدر، لم يُعد التحقق منه: `return MarketplacePresenter.toQuoteOfferResponse(rejected);` and `static toQuoteOfferResponse(offer: QuoteOffer, showFinancials = true)`. Rejecting only needs `assertProviderManageableInTransaction`; there is no money check. The default roles HELPER, CONTRIBUTOR and MANAGER manage providers but cannot view money (`plan-permissions.ts`). The response carries `amount`, `currency`, line prices and price changes (`quote-offer-versions.ts:209-224`). The phone throws the body away and reads again (`marketplace_api.dart:742-749`), so the leak is at the API, not on screen. المخالَف: D112 Q-7 «سعر العرض لمن يقرأ المال فقط»; `marketplace-contributor-quote-scope.ts:53-60` hides it on every read
- إثبات الإغلاق: A test in `backend/test/contributor-money-marketplace-scope.test.ts`: a HELPER without money rejects an offer on their own request; the response has `amount === null`, `currency === null`, no line prices and no money changes
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: critical (privacy)

### MONEY-02: Booking again after the agreement was cancelled leaves a confirmed booking with no live agreement
- الجزء: المال
- الخطورة: حرجة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 28)
- الملفات: `backend/src/marketplace/quote-offer-acceptance.ts` (`writeAcceptedOfferAgreementInTransaction`: `if (existing) return { cost: existing, created: false …}`); `finance-port.service.ts:513-521`; `bookings.service.ts:241`; `booking-policy.ts:112-116`
- السبب الجذري: "One agreement per offer" was implemented as "any row with this offer id", whatever its status
- الحل الجذري: When the existing row is CANCELLED and unpaid, reopen it to OPEN inside the booking transaction (with its history), or free its `quoteOfferId` and write a new one. Owner decides which (business rule).
- الدليل: من المصدر، لم يُعد التحقق منه: The lookup `findCostForAcceptedOffer` ignores status, so a CANCELLED row counts as "already there". `canRequestBooking` allows a new request after DECLINED or CANCELLED. The home attention item on a fallen-through booking leads to "cancel" (`money_overview_screen.dart:537-545`, `cost_details_screen.dart:533`). The new request then clears `bookingFellThroughAt` on the cancelled row. Linking a new agreement by hand is blocked: `quoteOfferId @unique` plus "already linked to a cost" (`wedding-costs.service.ts:1860-1869`). The booking screen's «سجّل العربون» points at the cancelled cost (`booking_moment_screen.dart:131-177`), and the server answers "Cancelled costs cannot receive payments". المخالَف: Q-55 / D127 (the booking request puts the offer's agreement in the money); D103 (the coverage verdict must not say «يكفي» on less than the truth)
- إثبات الإغلاق: A case in `bookings-service.test.ts` and `booking-smoke.ts`: decline, cancel the agreement, request again, confirm. Expected: one live agreement, and `costs.total` includes it.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: critical (money understated)

### MONEY-03: Home «منها المهر» under the lead figure can be larger than the figure itself
- الجزء: المال
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 29)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart:198-202`
- السبب الجذري: The home card does not use the shared `moneyHeadline`, although MONEY_TERMS says it does (`moneyHeadline(` has one production caller, `money_overview_screen.answer.dart:195`)
- الحل الجذري: Build the home lead from `moneyHeadline` (`mahrPart`)
- الدليل: من المصدر، لم يُعد التحقق منه: `final mahrLeft = withMahr ? mahr.total - mahr.settled : 0.0;` printed under `ownerLeft = outstanding.owner`. The money tab uses `outstanding.ownerMahr` (`money_headline.dart`: `mahrPart = … outstanding?.ownerMahr`), which the server counts only for owner-money costs (`money-plan-policy.ts:234-235`). The payer can be changed on the mahr agreement: the payer picker has no `isMahr` guard (`cost_form_screen.dart:546-553`) and the server accepts it (`wedding-costs.service.ts:687`). Example: mahr 2,000,000 paid by family, 500,000 owed by the owner. Home shows «المتبقي عليك 500 ألف · منها المهر 2 مليون»; the money tab shows 500 ألف with no mahr line. المخالَف: MONEY_TERMS row 4 (`outstanding.ownerMahr`), C2, D135/Q-53
- إثبات الإغلاق: Extend `money_terms_test.dart` and the home test with a mahr agreement whose payer is FAMILY; both screens show no mahr part
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: high

### MONEY-04: «متاح منها» means two different numbers inside the app
- الجزء: المال
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 30)
- الملفات: `mobile/lib/features/finance/widgets/money_budget_words.dart:65-74`; `money_overview_screen.budget_figures.dart:47-49`; home `aarast_dashboard_money_card.dart:142` → `dashboard.service.ts:615` (`remainingBudget = budget.remaining`); `money_overview_screen.items_view.dart:305-319`
- السبب الجذري: One label is fed from two fields, and the items tab works out its own figure
- الحل الجذري: Choose one field per label (MONEY_TERMS says `expected.budgetLeft`) and read it from the server everywhere
- الدليل: من المصدر، لم يُعد التحقق منه: The summary tab and the home print «متاح منها» from `budget.remaining` (budget − agreements). The items tab prints «متاح منها» from budget − expected cost, computed in Dart. With a budget of 10M, 4M agreed and 3M still estimated, the first two say 6M and the items tab says 3M. المخالَف: MONEY_TERMS «الشريط»: the home line is `expected.budgetLeft`, «باقٍ منها Z بالتقديرات الحالية»; D105
- إثبات الإغلاق: `money_terms_test.dart`: the same fixture gives the same «متاح منها» figure on summary, items and home
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: high

### MONEY-05: The server has two rules for what a pending payment date asks for
- الجزء: المال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 31)
- الملفات: `payment-schedule-policy.ts:33-41` (`scheduleAmountDue`, each date capped on its own) used by `wedding-costs.service.ts:2461-2468` and `money-picture.ts:309-312`; `money-timeline-policy.ts:106-127` (`openScheduleAmounts`, dates share what is left); a third copy at `finance-port.service.ts:589-605`
- السبب الجذري: The display amount and the pay-time cap were never separated into one function
- الحل الجذري: Keep `scheduleAmountDue` as the cap used when paying. Send the shared open amount (`openScheduleAmounts`) as `amountDue` on schedule responses and use it for the counts. Delete the copy in finance-port.
- الدليل: من المصدر، لم يُعد التحقق منه: A cost of 1000 has two dates of 500 and 600 was paid directly. The cost screen rows (`cost_details_screen.dart:269`, `dueAmount`) show 400 and 400. The payments tab and the home (obligations) show 400 once. Overdue and due-soon counts differ between `money-picture.ts:187-195` and `dashboard.service.ts:384-389`. المخالَف: MONEY_TERMS (one source); AGENTS «One implementation of each thing»; spec: finance `PaymentSchedulePolicy`
- إثبات الإغلاق: A server test: two dates on one cost after a direct payment give equal figures in schedules, obligations and dashboard
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MONEY-06: The phone computes money figures itself
- الجزء: المال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 32)
- الملفات: `wedding_plan_dashboard_screen.dart:45-74` (`afterWeddingFrom`: after the wedding, `left = ownerOutstanding + loansLeft`, `paid = spent + loanRepaid`, `total`); `money_overview_screen.payments.dart:124-163` (totals per payer and overdue); `items_view.dart:305-307`; `cost_details_screen.dart:204-213` (`_scheduledOver`, doubles); `money_overview_screen.funding.dart:156`; `money_cover_words.dart:153-165` ("the total covers it" decided in Dart); `money_headline.dart` (`lead - mahrPart`)
- السبب الجذري: The server picture lacks these fields (C12 debt, totals per payer, "over" per item)
- الحل الجذري: Add these fields to `MoneyPicture` and delete the Dart arithmetic
- الدليل: من المصدر، لم يُعد التحقق منه: `grep fold<num>|fold<double>` lists more than 15 places that sum money for display المخالَف: C2 «أرقام المال من الخادم فقط، والجوال لا يحسب الناقص»; MONEY_TERMS «لا يحسب الجوال رقمًا ماليًا بنفسه»
- إثبات الإغلاق: Grep for Dart money arithmetic in `features/finance` and `wedding_plans/widgets/dashboard` finds nothing, and the parity test covers the new fields
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MONEY-07: Q-24 (owner's share of a shared agreement) is recorded as decided but is not built
- الجزء: المال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 33)
- الملفات: `docs/project/DECISIONS.md` D112 (Q-24); `payer-policy.ts:16` (`SHARED` → all on the owner); `finance.prisma` has no share column
- السبب الجذري: The decision text was never corrected after the work was reverted
- الحل الجذري: Correct D112's Q-24 line to what the code does, or put it under «ينتظر رشاد» in STATUS. Rashad decides.
- الدليل: من المصدر، لم يُعد التحقق منه: `docs/archive/DESIGN_STATUS.md:165`: «لم يُنفَّذ، وأتراجع عن اختياري» المخالَف: AGENTS «Do not invent a business rule… write the question under ينتظر رشاد»
- إثبات الإغلاق: Read DECISIONS D112 against `payer-policy.ts`
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MONEY-08: A payment can be recorded twice when the phone replays after the replay window
- الجزء: المال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 34)
- الملفات: `idempotency.interceptor.ts` (`RESPONSE_TTL_HOURS` default 168); `backend/test/idempotency-interceptor.test.ts` "an expired completed key can be safely reused"; the phone queue has no age limit (grep in `core/offline`)
- السبب الجذري: Server replay window and phone queue lifetime are not tied together
- الحل الجذري: Keep money keys at least as long as the oldest item the phone may still hold, or make the phone ask the person about money items older than the window
- الدليل: من المصدر، لم يُعد التحقق منه: Path: the server commits, the response is lost, and the phone only replays more than 7 days later. The payment is then written a second time. المخالَف: Interceptor contract: "never duplicating a financial record"
- إثبات الإغلاق: A smoke test: replay a payment request after its key expired
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial / unverified
- خطورة الوكيل: medium

### MONEY-09: The server accepts a payment dated in the future
- الجزء: المال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 35)
- الملفات: `wedding-costs.service.ts:896` (`optionalDate(dto.paidAt)`); `paySchedule` `paidAt`; the phone limits the picker (`payment_entry_form.dart:184` `lastDate: today`)
- السبب الجذري: No check on the server
- الحل الجذري: Refuse a `paidAt` after today in Sana'a, if Rashad confirms the rule
- الدليل: من المصدر، لم يُعد التحقق منه: The rule exists only in the phone المخالَف: Business rule (owner to confirm)
- إثبات الإغلاق: An API test posts a future `paidAt`
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-10: Payments skip the "plan pending deletion" check
- الجزء: المال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 36)
- الملفات: `permission.service.ts` `assertMoneyManageableInTransaction` (`if (!options?.settlement) assertWeddingPlanWritable`)
- السبب الجذري: One flag skips two different states
- الحل الجذري: Keep the deletion-pending check when `settlement` is set
- الدليل: من المصدر، لم يُعد التحقق منه: The `settlement` option skips both the archived check and the deletion-pending check المخالَف: `assertWeddingPlanWritable` message «الخطة ستُحذف، ولا تُعدَّل»; Q-21 only frees archived plans
- إثبات الإغلاق: Test: pay on a plan pending deletion → 409 `PLAN_DELETION_PENDING`
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-11: Deleting an item reveals that someone else has a private cost on it
- الجزء: المال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 37)
- الملفات: `budget-categories.service.ts:389-394`; `budget-category.repository.ts:104-106`
- السبب الجذري: The count does not apply the privacy filter
- الحل الجذري: Count visible costs only, or answer with a neutral refusal
- الدليل: من المصدر، لم يُعد التحقق منه: `weddingCost.count({ where: { budgetCategoryId: id } })` counts the other person's private costs, so an item the owner sees as empty refuses deletion المخالَف: V1 4.10 private cost «لا يراه غيرك»
- إثبات الإغلاق: Test: the partner's private cost on an item, the owner deletes the item
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-12: The assistant's answer is not checked for «أقساط»
- الجزء: المال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 38)
- الملفات: `assistant.prompt.ts:93` (prompt instruction only); `assistant.service.ts:339-341` returns `reply.text` unchanged
- السبب الجذري: Relies on the model obeying the prompt
- الحل الجذري: Replace or refuse the word before returning the answer
- الدليل: من المصدر، لم يُعد التحقق منه: — المخالَف: «أقساط» banned in the UI
- إثبات الإغلاق: Unit test on the assistant answer path
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### MONEY-13: Code and docs claim things that are not true
- الجزء: المال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/money.txt (السطر 39)
- الملفات: `money_headline.dart:1-4` and MONEY_TERMS «ما يُختبر» say the home uses `moneyHeadline`; `wedding_cost.dart:389` `dueSchedulesTotal` has no production caller but has its own test (`due_schedules_total_test.dart`)
- السبب الجذري: Left over from refactors
- الحل الجذري: Fix the docs, delete the dead function and its test
- الدليل: من المصدر، لم يُعد التحقق منه: grep results above المخالَف: AGENTS «one implementation»
- إثبات الإغلاق: grep
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic (docs)
- خطورة الوكيل: low

### SEC-01: Three networks can use up the whole app's WhatsApp codes for the day: phone sign-in and admin MFA stop for everyone
- الجزء: الأمان والخصوصية
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 28)
- الملفات: `otp-dispatch-quota.service.ts` (GLOBAL_DAY policy), `runtime-environment.ts:26`, `deploy/aws/compose.yml:227`
- السبب الجذري: one shared global counter that unauthenticated callers can spend, set at 3 × the per-address ceiling.
- الحل الجذري: give admin purposes (and holders of a live session) their own allowance outside the public global counter. Make the global counter count only requests for numbers that have an account or a live invite, or raise it far above `n × address ceiling`.
- الدليل: من المصدر، لم يُعد التحقق منه: `OTP_GLOBAL_DAILY_LIMIT: ${OTP_GLOBAL_DAILY_LIMIT:-150}` in `deploy/aws/compose.yml:227`. Each address gets `addressDailyCeiling = 50`. `policies()` always adds `{ scope: GLOBAL_SCOPE ... limit: this.globalDailyLimit() }`, and there is no exemption by purpose. `startAdminLoginChallenge` calls `this.issueOtp(user.phone!, OtpPurpose.ADMIN_LOGIN, context)`, which consumes the same quota. Public `POST /api/v1/auth/otp/request` takes any well-formed number for `LOGIN`. المخالَف: sign-in and admin MFA must stay available, and admins must not be lockable by strangers.
- إثبات الإغلاق: from 3 addresses send 50 × `POST /api/v1/auth/otp/request {"phone":<random valid>,"purpose":"LOGIN"}` each. Then `POST /api/v1/auth/admin/login` with valid credentials must still reach `mfaRequired:true` with a code sent. Today it should answer `OTP_LIMIT_SERVICE_DAY`.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high

### SEC-02: Account or plan erasure keeps cost titles, amounts and task titles in contribution history forever
- الجزء: الأمان والخصوصية
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 29)
- الملفات: `erasure-graph.ts:107-116`, `collaboration-erasure.service.ts:7-30`, `contribution-snapshot.builder.ts:134-147`
- السبب الجذري: the history was designed as an append-only audit with no erasure path.
- الحل الجذري: in `purgeErasedGraphInTransaction`, delete the events and tenures of the erased plans' scopes, and delete or blank the snapshots of the erased actor's events. Add an erasure test that counts `ContributionEvent` rows per erased plan.
- الدليل: من المصدر، لم يُعد التحقق منه: The comment at `erasure-graph.ts:108` says "Contribution history is retained independently from the live plan". `markPlansDeletedInTransaction` only sets `status: DELETED` and `endedAt`. The snapshot keeps `title`, `totalAmount`, `paidAmount`, `amount` for money items, and `title`, `dueDate` for tasks. A grep finds no `contributionEvent.deleteMany` or `contributorHistoryScope.deleteMany` anywhere in `backend/src`. `ContributionEvent` has `onDelete: Restrict` to the scope, and the scope's `weddingPlanId` is `SetNull`. المخالَف: D63 (deletion goes with privacy) and the rule that financial data is private.
- إثبات الإغلاق: erase a plan or account that has costs, then `SELECT count(*) FROM "ContributionEvent" e JOIN "ContributorHistoryScope" s ON s.id=e."historyScopeId" WHERE s."weddingPlanId" IS NULL AND s.status='DELETED'` must be 0.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: high

### SEC-03: After a member's erasure, the plan owner's phone is shown to providers without his consent
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 30)
- الملفات: `marketplace-erasure.service.ts:275-282`, `provider-dashboard.service.ts:2381,2398`
- السبب الجذري: the hand-over copies the member's consent onto the owner.
- الحل الجذري: set `shareContact: false` (and `shareBudget` as its owner decides) in the hand-over `updateMany`.
- الدليل: من المصدر، لم يُعد التحقق منه: `handOverQuoteRequestsInTransaction` sets `contactPhone: heir.contactPhone` (the owner's phone) and does not touch `shareContact`. The provider view returns `contactPhone: quote.shareContact ? quote.contactPhone : null` and `phone: quote.shareContact ? contact.phone : null`. المخالَف: B-08, under which the phone reaches a provider only when its holder chose to share it.
- إثبات الإغلاق: a member sends a request with `shareContact:true`, then erases his account. The provider's `GET /api/v1/provider/me/quote-requests/:id` must return `contactPhone:null`.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: medium

### SEC-04: A cost's counterparty phone goes to members who may only view money
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 31)
- الملفات: `wedding-cost.presenter.ts:80`
- السبب الجذري: the presenter has no permission input.
- الحل الجذري: pass `canManageMoney` into the cost presenter and null the phone without it.
- الدليل: من المصدر، لم يُعد التحقق منه: `partyPhone: cost.partyPhone` is returned to every money reader. The port policy says "phones stay with the members who manage that section" (`collaboration-permission.port.ts:41-42`). Guests follow it (`phone: editable ? guest.phone : null`).
- إثبات الإغلاق: a member with `canViewMoney:true, canManageMoney:false` calls `GET /api/v1/wedding-plans/:weddingPlanId/costs`. Each `items[].partyPhone` must be null.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### SEC-05: A partner demoted to a non-partner role keeps live chat rooms
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 32)
- الملفات: `sharing.service.ts:1287-1329`, `conversations.gateway.ts:168-170`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: compute "reads conversation X" before and after for every role or flag change, and call `revokeConversationAccess` for the difference.
- الدليل: من المصدر، لم يُعد التحقق منه: Revocation happens only on `hadProviderConversationAccess && !keepsProviderConversationAccess`, so a change of role alone revokes nothing. The gateway returns at once for a held room (`if (socket.rooms.has(room)) return ... joined: true`). HTTP refuses the same member correctly (`memberReadsConversation`). الأثر: the demoted member keeps receiving message bodies and 120-second attachment URLs until the socket drops. That happens at token expiry (15 minutes) or on refresh.
- إثبات الإغلاق: with the partner's socket joined to helper H's thread, PATCH the partner to `{role:"FAMILY"}`. H's next message must not arrive on that socket.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: medium

### SEC-06: A helper with the tasks right moves every open task in the plan, private ones included
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 33)
- الملفات: `tasks.service.ts:271-283`, `task-work.repository.ts:313-320`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: limit this route to the owner and partners, or filter by `privateToUserId IS NULL OR = actor` plus the contributor scope.
- الدليل: من المصدر، لم يُعد التحقق منه: the only gate is `assertTaskManageableInTransaction`. The SQL is `WHERE "weddingPlanId" = ${weddingPlanId} AND "dueDate" >= ... AND "status" IN ('TODO','IN_PROGRESS')`, with no contributor or private filter. المخالَف: D52 (non-partners act on their own work) and V1 4.10 (another account's private task does not exist for them).
- إثبات الإغلاق: a FAMILY member with `canManageTasks` sends `POST /api/v1/wedding-plans/:weddingPlanId/tasks/shift-due-dates {"days":730}`. It must get 403, or move only his own tasks.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### SEC-07: The guests right rewrites the wedding's address and map link, which the events route keeps for the edit-plan right
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 34)
- الملفات: `guest-rsvp.service.ts:816-837`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: require `canManagePlan` when the place changes, or keep the card's place apart from the event row.
- الدليل: من المصدر، لم يُعد التحقق منه: after `assertGuestManageableInTransaction`, the service calls `this.plans.setWeddingEventPlace(tx, weddingPlanId, {...mapUrl...address})`. That changes the wedding event row, which `PATCH /api/v1/wedding-plans/:weddingPlanId/events/:eventId` gates with the edit-plan right [sub].
- إثبات الإغلاق: a member with `canManageGuests:true, canEditPlan:false` sends `PUT /api/v1/wedding-plans/:weddingPlanId/guests/invitation-card {"mapUrl":"https://evil.example"}`. It must get 403.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### SEC-08: An admin account falls to whoever holds the admin's WhatsApp
- الجزء: الأمان والخصوصية
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 35)
- الملفات: `auth.service.ts:3114-3140` (reset), `:1423-1500` (login)
- السبب الجذري: recovery and the second factor are the same factor, so one WhatsApp or SIM takeover gives the whole admin.
- الحل الجذري: a business decision for Rashad. Options: a second channel for reset (the linked admin email or Google), or a reset approved by another admin.
- الدليل: من المصدر، لم يُعد التحقق منه: `requestAdminPasswordReset` proves the admin by a WhatsApp code to the phone alone. Every admin login then needs password plus that same WhatsApp channel. A reset revokes admin sessions, and trusted devices are bound to the password hash. Both are correct.
- إثبات الإغلاق: a reset must require something other than the phone code.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### SEC-09: Allocation errors let a non-partner money manager work out the owner's budget
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 36)
- الملفات: `budget-categories.service.ts:232-238,431-454`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: for contributors, skip the plan-wide fit check, or answer one neutral refusal.
- الدليل: من المصدر، لم يُعد التحقق منه: allocation is checked against `plan.estimatedBudget` and the mahr's expected cost. The two 400 texts ("Set the general budget…", "cannot exceed the general budget") are answered to contributors, while `money-summary` hides `totalBudget` from them on purpose.
- إثبات الإغلاق: a FINANCE_MANAGER makes repeated `PATCH /api/v1/budget-categories/:id {"allocatedAmount":N}` calls. He must not be able to bracket the budget.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: low

### SEC-10: Another account's private cost shows itself through a 409
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 37)
- الملفات: `budget-category.repository.ts:103-105`, `budget-categories.service.ts:389-393`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: count only costs the caller may see, and let the private costs move to "uncategorised", or keep the item for their owner.
- الدليل: من المصدر، لم يُعد التحقق منه: `tx.weddingCost.count({ where: { budgetCategoryId: id } })` has no privacy filter, and the list endpoint shows `costsCount:0` for the same item. The same pattern is in `money-budget` [sub].
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: low

### SEC-11: A helper keeps edit and delete rights on a task once assigned to it or after completing it
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 38)
- الملفات: `tasks.service.ts:995-1001`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: من المصدر، لم يُعد التحقق منه: `if (task.assigneeUserId === actorUserId) return;` and the `[CREATED, COMPLETED]` scope, with no tenure or time bound. Whether an assigned task is "own work" that its assignee may delete or reassign is a business rule for Rashad.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: unverified (rule)
- خطورة الوكيل: low

### SEC-12: Anyone can cancel a victim's pending code by asking for a new one
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 39)
- الملفات: `auth-otp.repository.ts:50-56`, `request-otp.dto.ts:10-15`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: keep the code the victim already holds valid alongside a new one, or bind `VERIFY_PHONE` codes to the requesting account.
- الدليل: من المصدر، لم يُعد التحقق منه: `replaceActive` consumes every active code for (phone, purpose) before creating a new one. Public `requestOtp` accepts `LOGIN` and `VERIFY_PHONE` for any number. The per-number cooldown (60 s) and ceiling (30 a day) bound it but do not stop a targeted lockout.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken
- خطورة الوكيل: low

### SEC-13: Settling a payment skips the deletion-pending read-only rule
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 40)
- الملفات: `permission.service.ts` `assertMoneyManageableInTransaction` (`if (!options?.settlement) assertWeddingPlanWritable`)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: with `settlement`, still refuse `isPlanDeletionPending`.
- الدليل: من المصدر، لم يُعد التحقق منه: `settlement` bypasses `assertWeddingPlanWritable`, which includes `PLAN_DELETION_PENDING`. G15 allows settlement only for archived plans; Q-45 says a plan waiting out its deletion is read-only.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic
- خطورة الوكيل: low

### SEC-14: Two different 404 texts reveal whether a child id exists in another plan
- الجزء: الأمان والخصوصية
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/sec.txt (السطر 41)
- الملفات: `tasks.service.ts:343-347`, `guests.service.ts:1334-1340`, `wedding-costs.service.ts:2267-2273`
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: one 404 text, decided after the plan check.
- الدليل: من المصدر، لم يُعد التحقق منه: an unknown id answers "Task/Guest/Wedding cost not found", while a real id from another plan answers "Wedding plan not found". Ids are cuid, so the impact is low.
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### CODE-01: The reminder scan locks the whole system in one transaction, every 5 minutes and every hour
- الجزء: جودة الكود
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 13)
- الملفات: notifications.service.ts:835-1231; notification-reminders.scheduler.ts:12-13,40; user-lifecycle-lock.repository.ts:17-24
- السبب الجذري: The scan is seeded from "every live plan", then everything is locked and re-read, instead of starting from the rows that are actually due.
- الحل الجذري: Seed from the due rows: tasks whose dueDate/reminderAt is in the window, and pending schedules. Add indexes on `WeddingTask(reminderAt)` and `(dueDate)`, since none exist (tasks.prisma:56-60). Process one plan per short transaction that locks only that plan. Batch the address-form reads. The unique `dedupeKey` (notifications.prisma:152) already makes per-plan commits safe.
- الدليل: من المصدر، لم يُعد التحقق منه: Inside one `$transaction` with a 120 s timeout (l.1229) it: lists every PLANNING/ARCHIVED plan (861-867); takes FOR SHARE locks on every owner's and member's User row, every plan row and every membership row (879-892); runs 3 sequential queries per (plan, recipient) in `recipientAddressForm` (1197-1207, 450-467); does 2 sequential outbox inserts per notice (1220-1226, 1248-1263); filters members per plan in memory, O(plans × members) (1647-1661). The 5-minute task-time scan runs the same full lock pass (842-892) just to find `reminderAt` hits. The user lock builds `IN (${Prisma.join(ids)})`, one bind parameter per user, so it hits the PostgreSQL parameter ceiling at tens of thousands of users.
- إثبات الإغلاق: Seed about 5k plans and 10k members in a test database, time one scan, and run plan PATCHes in parallel; also check the EXPLAIN plans of the seed queries.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial (fine at today's volume, fails at scale)
- خطورة الوكيل: high

### CODE-02: Each context is split across two folders with different names and two layouts
- الجزء: جودة الكود
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 14)
- الملفات: ARCHITECTURE.md:9-25; backend/src/* vs backend/src/modules/*
- السبب الجذري: A migration that stopped halfway.
- الحل الجذري: An owner decision to finish it: one folder per context (`modules/<ctx>/{api,internal,domain,infrastructure,public}`), moved one context at a time, with the gate manifests updated under his authority.
- الدليل: من المصدر، لم يُعد التحقق منه: "A context is the union of its root folder and src/modules/<context>." The names do not match: `wedding-costs/`, `money/` and `budget-categories/` belong to `finance`; `conversations/` to `messaging`; `dashboard/` and `timeline/` to `insights`; `admin/` to `backoffice`; `push/` to `notifications`. identity and collaboration keep their controllers in `modules/<x>/api/`; the others keep them in root folders. Domain rules sit in `modules/finance/domain` for finance but in root `marketplace/*-policy.ts` for marketplace. Catalog administration is split too: cities and categories are in admin.controller.ts (through AdminMutationExecutor), while governorates, districts, localities and reference catalogs are in catalogs.controller.ts:55-210. Root services also reach into module infrastructure (tasks.service.ts:87 imports `modules/tasks/infrastructure/task-work.repository`).
- إثبات الإغلاق: Every context lives under one folder; no root business folders remain.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven (as a trip hazard)
- خطورة الوكيل: high (handover)

### CODE-03: Source files pinned by SHA-256 push validation out of the DTOs
- الجزء: جودة الكود
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 15)
- الملفات: backend/architecture/r12b-planning-public-contracts.json:1047-1051, 1160-1164; r12b scan .cjs:92-95; create-plan-task.dto.ts:12-18; wedding-plans.service.ts:1206-1214
- السبب الجذري: The gates pin file bytes instead of behaviour.
- الحل الجذري: The owner decides to replace the byte pins with behavioural contract tests; `test/import-local-plan-dto-contract.test.ts` already exists. Then move the rules back into the DTOs.
- الدليل: من المصدر، لم يُعد التحقق منه: The manifest's `sourceSha256` for `create-task.dto.ts` (9960bc6d…) equals the hash of the file today, so any edit fails the gate. The two manifests carry 182 + 116 hashes. The code works around the pins: `CreatePlanTaskDto` subclasses the pinned DTO and has to restate every rule (the class-validator parent-rule pitfall). Length checks moved into service code (`withinLength`) because the import DTOs are "byte-pinned by the R12B parity proof".
- إثبات الإغلاق: Change a DTO rule: the gates stay green and the behaviour tests catch a real regression.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven
- خطورة الوكيل: high (handover)

### CODE-04: The same figure is computed twice per context, and one pair already disagrees
- الجزء: جودة الكود
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 16)
- الملفات: dashboard.service.ts:155,378-386 vs money-picture.ts:183-195; tasks-port.service.ts:87-157 vs tasks.service.ts:725-834; guests-port.service.ts:24-47 vs guests.service.ts:800-895,1183-1188
- السبب الجذري: No single owner function per figure.
- الحل الجذري: One function per figure in the owning context, used by both the dashboard port and the summary. Put the due-soon window in shared-kernel/time.
- الدليل: من المصدر، لم يُعد التحقق منه: "Due soon" on the home ends at `endOfToday + 7d`; in the money picture it ends at `today 00:00 + 7d`. The app sends due dates as `YYYY-MM-DD` (finance_api.dart:531-535), which are stored at 00:00Z, i.e. 03:00 Sana'a. So a payment due exactly 7 days ahead is "due soon" on the home but not in the money tab. Task and guest counters exist twice, once as SQL counts in the home's port and once as a JS loop in the list summary. The comments record earlier drift ("the home's «2 من 4» counted it and the tasks list did not", tasks-port:131-132; guests-port:33-36). The two "incomplete guest" rules differ (port: `name ''`; service: `!name.trim()`). The summaries also return 2-3 names for one figure (`confirmed`/`confirmedGuests`; `declined`/`declinedGuests`/`notAttending`).
- إثبات الإغلاق: A unit test with a payment at day+7 that checks both outputs; one guest/task fixture asserted against both endpoints.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic (due-soon, from reading; not run); partial (the others)
- خطورة الوكيل: medium-high

### CODE-05: About 10 hand-written implementations of the UTC+3 business day
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 17)
- الملفات: business-day.ts:1-26; money-picture.ts:597-607; wedding-costs.service.ts:2591-2601; booking-policy.ts:33-35; money-timeline-policy.ts:5-14; guest-invitations.ts:211-212; featured-placement.ts:19-20; plan-event-rules.ts:149-153; quiet-hours.ts:7; day-words.ts:14
- السبب الجذري: No enforced single time module.
- الحل الجذري: Keep business-day.ts (plus a day-as-stored helper for `@db.Date`) and import it everywhere.
- الدليل: من المصدر، لم يُعد التحقق منه: `3 * 60 * 60 * 1000` is written in 10 files. `startOfTodayInRiyadh` exists twice, byte-identical. Some use `Intl` with Asia/Riyadh, others Asia/Aden, others raw arithmetic.
- إثبات الإغلاق: A grep for the offset constant matches one file.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven (duplication)
- خطورة الوكيل: medium

### CODE-06: God services, plus a second copy of finance validation in the plan import
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 18)
- الملفات: auth.service.ts (3618 lines, 109 methods); sharing.service.ts 2852; wedding-costs.service.ts 2641; provider-dashboard.service.ts 2466; notifications.service.ts 2298; wedding-plans.service.ts:615-1086 (`importLocalPlan`, 483 lines)
- السبب الجذري: Features were added where the code already was.
- الحل الجذري: Split along the seams above, one class per seam. Have the import call finance's validator through the finance port. One shared text/date parser in shared-kernel.
- الدليل: من المصدر، لم يُعد التحقق منه: auth.service mixes OTP issue/verify, sessions and refresh, admin login with trusted devices, admin password reset, account methods (Google/Apple/email), phone change, invite OTP and web account deletion. provider-dashboard mixes application/profile, services/packages/images, quotes/offers and listing claims. notifications.service mixes CRUD, preferences, visibility, the reminder scan and push decisions. `importLocalPlan` re-validates payments ≤ total, caps schedules, applies the remindAt window and the expense/agreement split (647-790) beside the finance domain's own rules (wedding-cost-aggregate.ts). `requiredText`/`optionalText`/`optionalDate` are re-implemented in 15 services with differing behaviour: wedding-costs checks the calendar (2563-2583), while provider-dashboard, admin and tasks use plain `new Date`/`Date.parse` (Feb 30 is accepted: unverified).
- إثبات الإغلاق: File sizes drop; one validator is used by both the import and wedding-costs.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven
- خطورة الوكيل: medium (handover)

### CODE-07: Dead endpoints and dead code, some kept alive by tests
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 19)
- الملفات: me.controller.ts:7-15 (copy of `GET /api/v1/auth/me`); marketplace.controller.ts:196-210; marketplace.controller.ts:175; guests.controller.ts:71-78; tasks.controller.ts:50; auth.controller.ts:406; provider-dashboard.controller.ts:146-185; admin.controller.ts:75-79 + admin-web dashboard/api.ts:61-65; admin.controller.ts:274-281 + catalog/api.ts:253
- السبب الجذري: Nothing checks for callers.
- الحل الجذري: Confirm with the owner, then delete each endpoint with its service methods and tests (or wire it).
- الدليل: من المصدر، لم يُعد التحقق منه: No caller in the app, admin-web or the public site for: `GET /api/v1/me`; `GET /api/v1/me/quote-requests/:id` and `PATCH /api/v1/me/quote-requests/:id/cancel` (REQUESTER_ONLY, whereas the app uses `/quote-requests/:id/cancel` with PLAN_OR_REQUESTER, so one operation has two permission rules); `GET /api/v1/services/:id`; `POST /api/v1/wedding-plans/:weddingPlanId/guests/bulk`; `POST /api/v1/wedding-plans/:weddingPlanId/tasks/shift-due-dates`; `POST /api/v1/auth/logout-all`; the three provider service-image routes; `GET /admin/reports/overview`, whose whole chain is dead (NotificationsAdminPort and its 2 modules, marketplace `getReport`, identity `getAccountCounts`, 4 presenters); `DELETE /admin/services/:id`. Unused exports kept alive only by tests: `listProvidersUnavailableOn` (marketplace-booking.repository.ts:112), `requireOwnedMediaUrl` (media-upload-policy.ts:216), `providerAdminActionAllowed` (provider-admin-lifecycle.ts:58). Fully unused: `hasCardContent`, `deleteGuestInvitationCards`, `UserLookupDto`, `NotificationsServiceInternalModule`.
- إثبات الإغلاق: The same grep shows no route without a caller.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven
- خطورة الوكيل: medium

### CODE-08: One global OTP quota row under SERIALIZABLE turns concurrent sign-ins into "delivery unavailable"
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 20)
- الملفات: otp-dispatch-quota.repository.ts:48-103; otp-dispatch-quota.service.ts:30-31,221-243,341-342
- السبب الجذري: Serializable isolation used for an atomic upsert.
- الحل الجذري: Use READ COMMITTED: `ON CONFLICT DO UPDATE` already serializes on the row lock. Or add backoff, and answer a 503 "busy" rather than "unavailable".
- الدليل: من المصدر، لم يُعد التحقق منه: Every OTP send upserts the same `GLOBAL_DAY` row in a SERIALIZABLE transaction. On conflict (P2034) it retries 3 times with no delay, then throws `otpDeliveryUnavailableError`.
- إثبات الإغلاق: 50 parallel OTP requests for different phones: zero OTP_DELIVERY_UNAVAILABLE.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### CODE-09: No index on `SharedMember.userId`, which is on the hot path
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 21)
- الملفات: collaboration.prisma:105-127; migration 20260603212938…:22; permission.repository.ts:37-46; sharing.repository.ts:24-27; notifications.service.ts:1373-1419
- السبب الجذري: The index was never added.
- الحل الجذري: A new migration with `@@index([userId])`.
- الدليل: من المصدر، لم يُعد التحقق منه: The only index is UNIQUE(weddingPlanId, userId). `where: {userId}` runs on every notification list and badge count, on contexts and on conversations.
- إثبات الإغلاق: EXPLAIN shows an index scan.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### CODE-10: Three quote presenters with different privacy rules
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 22)
- الملفات: marketplace.presenter.ts:491-545; conversations.service.ts:1222-1284; provider-dashboard.service.ts:2446-2465
- السبب الجذري: One concept, three presenters.
- الحل الجذري: One quote/offer presenter with explicit fields and a single visibility object; ask the owner about the contactName rule.
- الدليل: من المصدر، لم يُعد التحقق منه: `MarketplacePresenter.toQuoteResponse` returns `contactName` without a check and gates only the phone; the conversation presenter gates `contactName` by `canViewContact` (1279-1281). The conversation presenter spreads `...safe`, a deny-list, so any new QuoteRequest column goes out by default. `acceptedPlanProvider` returns a raw PlanProviderLink row. The provider-dashboard `toQuoteOfferResponse` is a verbatim copy of `MarketplacePresenter.toQuoteOfferResponse(…, true)`.
- إثبات الإغلاق: A snapshot test of each audience's fields.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: wrong-logic (inconsistency proven; which rule is right is the owner's)
- خطورة الوكيل: medium

### CODE-11: The error contract is a guess by Arabic letters, and bad query enums give a 500
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 23)
- الملفات: admin-web client.ts:247-271; mobile api_client.dart:979-983; notifications.controller.ts:31 → notifications.repository.ts:50; global-exception.filter.ts:135-181
- السبب الجذري: No error catalog; query params are not in DTOs.
- الحل الجذري: Query DTOs (the ValidationPipe is already strict); coded errors with a copy catalog; map validation errors to 400.
- الدليل: من المصدر، لم يُعد التحقق منه: 521 throws carry plain English strings and 157 carry coded objects. Both clients show the server's message only if it contains Arabic letters. `?type=FOO` reaches Prisma unvalidated → `PrismaClientValidationError` → 500 plus a Sentry report. Raw `@Query('x') string` params are parsed by hand in services (conversations, notifications, bookings). Arabic copy lives in about 60 files besides shared-kernel/copy.
- إثبات الإغلاق: `?type=FOO` returns 400; a lint finds no throw with a raw string.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### CODE-12: The outbox stale lock counts from the batch claim, which will double-send once scaled
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 24)
- الملفات: outbox.worker.ts:15-17,57-93,95-160; firebase-push.client.ts:50-54
- السبب الجذري: The lock age is per batch, not per event.
- الحل الجذري: Smaller batches, or refresh `lockedAt` per event; put a timeout on FCM.
- الدليل: من المصدر، لم يُعد التحقق منه: Up to 100 events are claimed with one `lockedAt` and processed one by one. Once a batch runs past 2 minutes, a second replica reclaims its tail and pushes it again. The FCM call has no explicit timeout.
- إثبات الإغلاق: Two workers on a slow fake sink: each push sent once.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial (latent: one backend today, deploy/aws/compose.yml:157)
- خطورة الوكيل: low-med

### CODE-13: Two ways to skip storing a bearer in the idempotency table
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 25)
- الملفات: idempotency.interceptor.ts:143-158,413-425; guest-rsvp.controller.ts:88,103
- السبب الجذري: Two mechanisms; a new bearer route is easy to miss.
- الحل الجذري: Use the decorator on every bearer-returning route and delete the regexes.
- الدليل: من المصدر، لم يُعد التحقق منه: A path regex list sits beside `@SkipIdempotencyStore()`. The RSVP link responses (the URL carries the token) are stored for up to 168 h.
- إثبات الإغلاق: A test asserts no stored response has a `/rsvp/` token.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: low

### CODE-14: Raw provider-row lock SQL copied 7 times
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 26)
- الملفات: marketplace-write-lock.repository.ts:3-11; provider-mutation-lock.repository.ts:3-27; provider-dashboard.repository.ts:115; marketplace-quote-mutation.repository.ts:46,189; provider-profile-change.repository.ts:126
- السبب الجذري: No single lock primitive.
- الحل الجذري: One lock function in marketplace infrastructure.
- الدليل: من المصدر، لم يُعد التحقق منه: Identical `SELECT … FOR UPDATE/SHARE` statements.
- إثبات الإغلاق: Grep finds one definition.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven
- خطورة الوكيل: low

### CODE-15: Admin audit page makes N+1 heavy requests
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 27)
- الملفات: AuditLogsPage.tsx:153-177; App.tsx:44-46
- السبب الجذري: The list endpoint does not return names.
- الحل الجذري: The audit list returns actor and target names, read in one batch through the owners' ports.
- الدليل: من المصدر، لم يُعد التحقق منه: For each distinct actor or target it calls `getUser(id)` or `getProvider(id)` (full detail) just to read a name: up to about 80 requests per 40-row page.
- إثبات الإغلاق: One request per page.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven
- خطورة الوكيل: low

### CODE-16: Tests that assert source text, not behaviour
- الجزء: جودة الكود
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 28)
- الملفات: admin-web/src/test/contracts/*.test.ts (3 files, 52 `toContain` on `?raw` source); 33 backend/test files regex-match source
- السبب الجذري: Habit.
- الحل الجذري: Replace them with rendered-behaviour tests (several admin pages already have real interaction tests).
- الدليل: من المصدر، لم يُعد التحقق منه: e.g. `expect(userDetailsSource).toContain("currentAdmin?.adminRole === 'SUPER_ADMIN'")`. They pass on broken behaviour and fail on harmless refactors.
- إثبات الإغلاق: Mutating the guarded logic fails a behaviour test.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven
- خطورة الوكيل: medium (handover)

### CODE-17: Config is read from `process.env` all over the code
- الجزء: جودة الكود
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/code.txt (السطر 29)
- الملفات: 36 files (media-storage.service.ts 11 reads; auth.service.ts 5)
- السبب الجذري: No typed config.
- الحل الجذري: One typed config provider.
- الدليل: من المصدر، لم يُعد التحقق منه: No typed config module; values are re-read per call (e.g. a new S3 client per presign). Production values are validated at boot (runtime-environment.ts).
- إثبات الإغلاق: Grep shows `process.env` in the config module only.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: works-proven
- خطورة الوكيل: low

### TEST-02: Q-7 (offer price shown only to members who may read the money) is not tested on the «طلباتي» response.
- الجزء: الفحوص
- الخطورة: حرجة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 32)
- الملفات: `backend/src/marketplace/marketplace.presenter.ts:516-539`; `backend/test/marketplace-my-quote-authorization.test.ts:549-595`
- السبب الجذري: Tests stop at the policy object; the presenter wiring is unproven.
- الحل الجذري: Add a presenter test plus a smoke: a helper without money rights calls GET my quote requests and must get `amount=null`, `currency=null`, `budgetMin` and `budgetMax` null.
- الدليل: من المصدر، لم يُعد التحقق منه: The test named «a helper … sees no budget or price» asserts only the `{budget:false, contact:true}` visibility object. No test or smoke checks `offers[].amount`, `budgetMin` or `budgetMax` being null in `toQuoteResponse` (no `budgetMin === null` in any smoke). The chat path does test this (`stored-permission-boundary.test.ts:43-93`). المخالَف: D112 Q-7; «Financial data is private»
- إثبات الإغلاق: Plant mutant 10.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: critical (privacy)

### TEST-03: The OTP wrong-guess count is proven only for the LOGIN code. 10 other code checks could lose the count unseen.
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 33)
- الملفات: `auth.service.ts:680-682, 823, 948, 1305, 1463, 2156, 2587, 2783, 2969, 3041, 3228`; `auth-otp.repository.ts:97-112`
- السبب الجذري: The safety relies on a calling convention, and the tests cover one caller.
- الحل الجذري: Move the throw-after-commit into one helper, or have claim record the attempt in its own transaction. Add one parameterised smoke per OTP purpose: 5 wrong codes → code consumed.
- الدليل: من المصدر، لم يُعد التحقق منه: `claim()` increments `attempts` inside the caller's transaction. Each caller must `return false` and throw only after the commit (it does, e.g. `:682`, `:952`). Real-Postgres proof exists only for `verifyOtp` LOGIN (`phase1-identity-smoke.ts:293-380`). No test makes a wrong guess on VERIFY_PHONE (link), REGISTER, phone change or admin methods and then reads `attempts`. If any site throws inside the transaction, the increment rolls back and guesses become unlimited. المخالَف: Security: the OTP brute-force ceiling
- إثبات الإغلاق: Plant mutant 13.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: high (security)

### TEST-05: Seven suites run in no gate and no CI, including the migration-vs-schema check.
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 35)
- الملفات: `backend/package.json` (`smoke:schema-equivalence`, `smoke:reference-catalog`, `smoke:contributor-history-migration`, `smoke:guest-phone-migration`, `smoke:openwa-otp`, `load:test`); `backend/scripts/smoke/contributor-history-smoke.js`
- السبب الجذري: There is no rule that every suite must belong to a gate.
- الحل الجذري: Put them in `smoke:all` or `smoke:phases` (schema-equivalence as its own database-only step in the full gate and CI). Delete or wire `contributor-history-smoke.js`. Add a guard test: every `*-smoke.*` file is listed by some aggregator.
- الدليل: من المصدر، لم يُعد التحقق منه: None of them appears in `all-smoke.js`, `phases-smoke.js`, `gates.mjs`, `ci.yml` or `release-images.yml`. `contributor-history-smoke.js` (29 checks, including money in history, RA-BE-39) has no npm script at all. Schema-equivalence (`prisma migrate diff --from-migrations`) is the only thing that proves constraints relied on at runtime, such as `WeddingCost.quoteOfferId @unique` (`finance.prisma:113`), exist in the migrations. This is the same failure class as the 14 rotted phase suites (`phases-smoke.js:4-7`). المخالَف: AGENTS «Never weaken, skip…»; Done means
- إثبات الإغلاق: Grep the aggregators; a red run after planting a schema-only `@@unique` with no migration.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: broken (unrun)
- خطورة الوكيل: high

### TEST-07: Nothing tests a date that falls exactly today (should be neither overdue nor late).
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 37)
- الملفات: `money-timeline-policy.ts:172, 479`
- السبب الجذري: Gap at the edge case.
- الحل الجذري: Add a unit case and a fixture scenario with a date equal to today, asserting `isOverdue=false`, `late=false` and the month bucket.
- الدليل: من المصدر، لم يُعد التحقق منه: All dates in `money-tab-rules.test.ts` and the fixture scenarios differ from `today`. `backend-completion-smoke.js:235` creates a date due today but never checks `isOverdue`. المخالَف: D102, D103 (overdue and late), «متأخر» label
- إثبات الإغلاق: Plant mutants 3 and 4.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium (money)

### TEST-08: When D127 moved agreement creation to the booking request, the duplicate-agreement race test was rewritten and not replaced.
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 38)
- الملفات: `a7e43372d` diff of `phase2-quote-concurrency-smoke.ts`; `booking-smoke.ts:152-452`
- السبب الجذري: The proof did not move with the behaviour.
- الحل الجذري: Add a race smoke: two parallel `requestBooking` calls on one offer → 1 WeddingCost, no 500.
- الدليل: من المصدر، لم يُعد التحقق منه: The old proof (`weddingCost.count … 1, 'accept replay must return the original cost without duplication'`) was removed. Every `requestBooking` call in the smokes is awaited one at a time; none races two requests on the same offer. المخالَف: One agreement per offer (money not doubled)
- إثبات الإغلاق: Run the new race.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### TEST-11: CI and the local gate have drifted, and the QA README claims they match. `smoke:all` stops at the first failure.
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 41)
- الملفات: `ci.yml` backend job; `gates.mjs:76-104`; `docs/qa/README.md` «carries every check CI runs»; `all-smoke.js` `if (!passed) break;`
- السبب الجذري: Two lists maintained by hand.
- الحل الجذري: Build the CI job list from `gates.mjs` (or the reverse). Make `all-smoke` run to the end.
- الدليل: من المصدر، لم يُعد التحقق منه: CI lacks `security:prisma-config-merge --check` and `git diff --check`; the gate lacks CI's staging compose config. Golden tests, walks and the 4 non-journey integration tests run only locally or by hand. `smoke:all` hides every suite after the first red one (the phase runner runs all). المخالَف: AGENTS Checks; Done means
- إثبات الإغلاق: Diff the two lists.
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: partial
- خطورة الوكيل: medium

### TEST-13: Weak assertions.
- الجزء: الفحوص
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/agent-reports/test.txt (السطر 43)
- الملفات: `onboarding-active-plan-smoke.js:431` `typeof …verdict === 'string'`; `money-apis-smoke.js:1006` accepts 403 or 404
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: Assert the exact verdict.
- الدليل: من المصدر، لم يُعد التحقق منه: —
- إثبات الإغلاق: غير مذكور في المصدر
- المرحلة: P-REG
- معيار القبول: يُعاد التحقق منه على 05b3ca83c بدليل جديد
- حالة الوكيل: low
- خطورة الوكيل: low
