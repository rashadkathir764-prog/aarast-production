# خطة بناء منظومة المال المستهدفة

> **لا تبدأ إلا بأمر صريح مستقل من رشاد (D175).** اعتماد الصور ليس إذنًا بالبناء.
>
> **عند البدء:**
> - **التنفيذ:** المهمة الواحدة جلسة واحدة (AGENTS.md)، بمهارة superpowers:subagent-driven-development أو superpowers:executing-plans.
> - **التتبع:** الخطوات مربعات (`- [ ]`).

- **الهدف:** يصير التطبيق يحسب ويعرض المال كما في [MODEL.md](MODEL.md)، ويبدو كما في الصور المعتمدة.
- **البنية:**
  - **الحساب:** المعادلات كلها في الخادم (`backend/src/modules/finance/domain/`)، وتصل إلى الجوال في «صورة المال».
  - **النسخة المحلية:** للخطط التي على الجوال وحده، وتتبع الخادم باختبار التطابق الواحد (`money_plan_fixtures.json`).
  - **الجوال:** لا يحسب رقمًا ماليًا (C2).
- **الأدوات:** NestJS وPrisma وPostgreSQL، وFlutter.
- **المواصفة:** [MODEL.md](MODEL.md)، و[EXPERIENCE.md](EXPERIENCE.md)، و[ACCEPTANCE.md](ACCEPTANCE.md).

## قيود عامة
- المبلغ كامل في كل مكان: `1,250,000,000 ر.ي`، بلا «مليون» ولا «ألف» (D173).
- كلمة «أقساط» ممنوعة. والنص بالفصحى وبجنس القارئ (LANGUAGE.md).
- لا يُعدَّل ترحيل منشور. كل ترحيل جديد يأتي بعد `20261129150000`، ويُضيف فقط: أعمدة nullable.
- الكود الذي يعبر سياقًا لا يستعمل إلا عقده العام (ARCHITECTURE_CONSTITUTION).
- لا تُضعف بوابة ولا اختبار ولا فحص لتمر. والأرقام المتوقعة في الاختبارات من الأوراكل (`docs/closure/evidence/D174/oracle/expected.json`)، لا من الكود.
- `MIN_CLIENT_CONTRACT` يُرفع حين يتغير معنى حقل يقرؤه جوال قديم (`funding.shortfall`).

## مواضع الخطر (يثبتها اختبار في مهمتها)
1. **تقادم الجوال:** حقل `funding.shortfall` يتغير معناه، والجوال القديم يقرؤه. الاختبار في B3: عقد يرفع `MIN_CLIENT_CONTRACT`، والجوال القديم يُطلب منه التحديث.
2. **وصول الموعود في يوم الدفعة نفسه:** الخارج قبل الداخل، فيبقى `SHORT`. الاختبار في B2.
3. **مؤخّر المهر:** مؤخّر بلا موعد، ثم يُحدَّد له موعد قبل العرس؛ يدخل الحكم فورًا. الاختبار في B2.
4. **الدفعات تسبق المصادر:** `unrecorded_spend` يظهر بدل «معك 0» الصامت. الاختبار في B3.
5. **الخطط القائمة:** خطة سابقة بلا حقول مؤخّر. كل أرقامها كما كانت، إلا ما يغيّره D174 عمدًا. الاختبار في B1، على كل fixture قديم.

---

### B0: الأرقام المتوقعة أولًا (اختبارات حمراء)
**الملفات:**
- تعديل: `mobile/test/fixtures/money_plan_fixtures.json`، ويُضاف إليه S2 وS3 وS4a وS4b وS6 وS7 وS7b وS8b وS9 وS11 وS11b بنتائج `target` من الأوراكل.
- اختبار: `backend/test/money-plan-fixtures.test.ts` و`mobile/test/features/finance/money_plan_parity_test.dart`، كما هما.

**الخطوات:**
- [ ] حوّل كل سيناريو من `scenarios.json` إلى شكل fixtures القائم. الحقول الجديدة بأسماء B1 وB2.
- [ ] شغّل `cd backend && node --test -r ts-node/register test/money-plan-fixtures.test.ts`. **المتوقع:** يفشل في الحقول الجديدة وفي `shortfall` لعمر (2,520,000 بدل 3,120,000).
- [ ] احفظ.

### B1: المؤخّر، و«نفس المال؟»، في قاعدة البيانات
**الملفات:**
- تعديل: `backend/prisma/schema/finance.prisma`:
  - `WeddingCost.mahrDeferredAmount Decimal? @db.Decimal(14,2)`
  - `WeddingCost.mahrDeferredDueDate DateTime?`
  - `CostPayment.viaOwnerSourceId String?` (علاقة بـ`FundingSource`، و`onDelete: SetNull`)
  - `CostPayment.duplicateCheckedAt DateTime?`
- إنشاء: ترحيل `2026xxxx_mahr_deferred_and_same_money`.
- تعديل:
  - `backend/src/modules/finance/infrastructure/mahr.repository.ts`
  - `backend/src/modules/finance/public/mahr-agreement.ts`
  - DTO المهر
  - `docs/backend/API_CONTRACT.md` و`DATABASE.md` عبر `node scripts/docs-sync.mjs`

**الواجهات:**
- **تنتج:**
  - `MahrAgreementInput.deferred?: { amount: string; dueDate: string | null }`
  - مسار تعديل جديد تحت المتحكم `api/v1/cost-payments` (`wedding-costs.controller.ts:134`) يحفظ جواب «نفس المال؟». الجسم `{ answer: 'SAME' | 'OTHER', sourceId?: string }`. اسمه يُكتب في `API_CONTRACT.md` حين يُبنى، لا قبله (بوابة docs-verify).

**الاختبارات:**
- `mahr records its deferred part`: المهر 2,500,000، والمؤخّر 1,000,000، والموعد `null`. الاستجابة تعيدهما كما هما.
- `deferred cannot exceed the unpaid mahr`: مؤخّر 2,000,000 بعد دفع 1,100,000 من 2,500,000 ⇒ 400 مع رسالة بالعربي.
- `same money answer SAME links the source`: الحقلان يُحفظان، وتكرار الطلب لا يغيّر شيئًا (idempotent).

**الخطوات:**
- [ ] اكتب الاختبارات.
- [ ] نفّذ.
- [ ] شغّل `npx prisma migrate dev` ثم `node scripts/gates.mjs --quick --only backend`.
- [ ] احفظ.

### B2: المشي بالأفقين، والعجز من الحاضر (الخادم)
**الملفات:**
- تعديل:
  - `backend/src/modules/finance/domain/money-timeline-policy.ts`، ومنه `coverageOf` و`run` و`sortByDay`.
  - `mahr-policy.ts`
  - `money-plan-policy.ts`
- تعديل: مدخل `money-plan-policy` يأخذ `weddingDate: string | null` من الخطة.
- اختبار: `backend/src/modules/finance/domain/money-timeline-policy.spec.ts` (أو مكانه القائم).

**الواجهات:**
- **تنتج** على `Coverage`:
  - `horizonA: Run`
  - `horizonB: Run`
  - `pledgeA: Run`
  - `firstShort: { date: string | 'BEFORE_WEDDING'; title: string } | null`
  - `verdict` يضيف إلى قيمه `'NOTHING_DUE_BY_WEDDING'`
  - `shortfall` = −deepest(horizonA)
  - `shortfallIfPledges` = −deepest(pledgeA)
  - `afterWeddingShortfall` (ويومه يوم أعمق نقطة في B)
  - `endBeforeWedding`
  - `estimatesLeft` و`shortfallIfEstimates` (Z: مشي A مع ما بقي من التقديرات آخر يوم العرس)
- **التصنيف:** `ObligationLine.horizon: 'BY_WEDDING' | 'AFTER_WEDDING' | 'UNDATED_AFTER_WEDDING'` (الأخير للمؤخّر بلا موعد ولما لم يُخطَّط من السلف، ولا يدخل أي مشي)

**القواعد:** R2 وR3 وR6 وR7 في MODEL، حرفيًا. ومنها:
- الباقي بلا موعد يُطرح آخر يوم العرس.
- دَين بعد العرس بلا موعد (مؤخّر، وسلفة بلا مواعيد) لا يدخل أي مشي.
- ما يُطرح من اتفاق لا يتجاوز باقيه: المواعيد الزائدة تنزل من أقدمها.
- ترتيب الحكم كما في جدول R3، وأول شرط يصدق يحسم.
- الخارج قبل الداخل.

**الاختبارات (الأرقام من الأوراكل):**
| الاختبار | المتوقع |
|---|---|
| `S7 shortfall counts present money only` | `shortfall` 3,120,000؛ `shortfallIfPledges` 2,520,000؛ `firstShort` 2027-01-14 |
| `S3 undated deferred mahr is not in the verdict` | `COVERED`؛ `endBeforeWedding` 220,000 |
| `S4b deferred after the wedding` | `COVERED`؛ `owedAfterWedding` 1,000,000 |
| `S4a deferred before the wedding` | `SHORT` 1,000,000 في 2027-01-10 |
| `S9 unplanned loan is after the wedding` | `COVERED_IF_PLEDGES`؛ `shortfall` 200,000؛ `afterWeddingShortfall` 600,000 |
| `S6 undated rest is short before the wedding` | `firstShort.date` = `BEFORE_WEDDING` |
| `same-day pledge does not cover the payment` | `SHORT` |
| `S3 estimates would make it short` | `COVERED`؛ `estimatesLeft` 1,100,000؛ `shortfallIfEstimates` 880,000 |
| `S10 nothing agreed but estimates left` | `NOTHING_DUE`؛ `estimatesLeft` 2,500,000؛ `shortfallIfEstimates` 1,700,000 |
| `schedules above the remainder are capped` | حالة F14 في ACCEPTANCE: المشي يطرح 700,000 |
| `verdict precedence` | حالات F15 الثلاث في ACCEPTANCE |

**الخطوات:**
- [ ] اختبارات حمراء.
- [ ] نفّذ.
- [ ] شغّل `node --test -r ts-node/register test/money-plan-fixtures.test.ts`، فيصير ما يخص الخادم من B0 أخضر.
- [ ] شغّل البوابة.
- [ ] احفظ.

### B3: صورة المال تحمل الحقول الجديدة
**الملفات:**
- تعديل:
  - `backend/src/modules/finance/infrastructure/money-picture.ts`
  - `money-plan.presenter.ts`
  - `backend/src/modules/finance/public/money-picture.ts`
  - `backend/src/money/money-summary.service.ts`
  - `docs/backend/API_CONTRACT.md`
- تعديل: `MIN_CLIENT_CONTRACT` (عقد التطبيق).

**الواجهات:**
- **تنتج:**
  - `outstanding.ownerByWedding`
  - `outstanding.ownerAfterWedding`
  - `mahr.deferred: { amount, dueDate } | null`
  - `funding.loanDebt`
  - `funding.unrecordedSpend`
  - `budget.prepBudget`
  - `budget.marriageBudget | null`
  - `expected.prepLeft` (بلا مهر دائمًا)
  - `duplicateSuspects: { sourceId, paymentId, amount }[]` (بالنوع والمبلغ والتاريخ، R8)
  - `funding.loanUnplanned: { sourceId, amount }[]` (سطر «بلا مواعيد سداد»)
  - `costs.paidOnCancelled`
- يبقى `budget.remaining` في العقد للجوال القديم، ويُعلَّم متروكًا.

**الاختبارات:**
| الاختبار | المتوقع |
|---|---|
| `S2 prep budget is unknown until the mahr is set` | `prepBudget` = `null`، و`marriageBudget` 10,000,000 |
| `S8b suspects the father's 500,000` | قبل الجواب: `availableCash` 1,500,000. وبعد `SAME`: 1,000,000 |
| `S5 unrecorded spend` | `unrecordedSpend` = 200,000 (المصادر 1,000,000 والمدفوع 1,200,000، فالخام −200,000)، و`cashNow` = 0 |
| `contract floor rises` | جوال بعقد أقدم يُرد بطلب التحديث |

**الخطوات:**
- [ ] اختبارات.
- [ ] نفّذ.
- [ ] شغّل `node scripts/gates.mjs --quick --only backend` و`node scripts/docs-verify.mjs`.
- [ ] احفظ.

### B4: نسخة الجوال المحلية تطابق الخادم
**الملفات:**
- تعديل:
  - `mobile/lib/features/finance/data/finance_local_money_plan.dart`
  - `finance_local_money_plan.timeline.dart`
  - `finance_local_money_summary.dart`
- تعديل: `mobile/lib/features/finance/models/money_summary.dart`، للحقول الجديدة.

**يُصلح في النسخة المحلية:**
- `'notNeeded': false` المكتوب ثابتًا: يُقرأ من `suggestion == 'NOT_NEEDED'` (S11).
- `costs.outstanding` يُحدّ بالصفر لكل اتفاق، كالخادم.

**الاختبارات:**
- `money_plan_parity_test.dart` أخضر على كل fixtures B0.
- `S11 not-needed item expects nothing on a phone plan`: `budgetLeft` = 3,400,000.

**الخطوات:**
- [ ] نفّذ.
- [ ] شغّل `cd mobile && flutter test test/features/finance/money_plan_parity_test.dart`.
- [ ] شغّل `node scripts/gates.mjs --quick --only mobile`.
- [ ] احفظ.

### B5: نموذج المهر بمقدّمه ومؤخّره، وبلا اتصال
**الملفات:**
- تعديل: شاشة «هل اتفقتم على المهر؟» (`mobile/lib/features/wedding_plans/…/mahr_*`).
- تعديل: `finance_api.budget.dart` (المهر في طابور المزامنة).

**الحقول:**
- المهر، ثم «سلّمت منه».
- **منه مؤخّر** (مبلغ، وموعد اختياري).
- موعد باقي المقدّم.

**الاختبارات:**
| الاختبار | المتوقع |
|---|---|
| `mahr form saves the deferred part` | الطلب يحمل `deferred.amount` 1,000,000، و`dueDate` = `null` |
| `mahr saves offline` | يدخل الطابور مع «حُفظ على الجوال» |
| `mahr form at 320 / 1.3` | بلا قص |

**الخطوات:** اختبار ← نفّذ ← بوابة mobile ← صورة قبل|بعد ← احفظ.

### B6: الملخص كما في الصورة المعتمدة
**الملفات:**
- تعديل:
  - `mobile/lib/features/finance/screens/money_overview_screen.summary.dart`
  - `.answer.dart`
  - `.budget_figures.dart`
  - `money_overview_screen.dart` (الرأس والأقسام)
- إنشاء: الهيرو المشترك (D176) مكوّنًا واحدًا من كرت الرئيسية `aarast_dashboard_money_card.dart` (D163)، يأخذ العنوان والرقم والحكم والأجزاء والأعمدة، ويُستعمل في الرئيسية والملخص والدفعات والبنود (EXPERIENCE §3.0). ومكونات الملخص الأخرى تحت `mobile/lib/core/experience_v3/` بنفس التوكنز.

**يُحذف:**
- الكرت المتدرج.
- شريط «دفعت X من Y».
- «الصورة كاملة».
- «المتبقي على الاتفاقات كلها».
- كرت المتأخر الأحمر (`_LateDueCard`).

**الاختبارات:** `money_summary_answer_test.dart`، بأرقام الأوراكل.
| الاختبار | المتوقع |
|---|---|
| `Omar shows short 3,120,000 and the uncle condition` | نصّان: `ينقصك حتى العرس`، و`3,120,000 ر.ي`، و`إن وصل موعود العم` |
| `Mohammed shows covered and the deferred mahr line` | `يكفي حتى العرس`، و`220,000 ر.ي`، و`مؤخّر المهر` |
| `overdue is a row state` | لا `_LateDueCard`، والصف فيه `متأخرة 3 أيام` |
| `hidden hides every amount` | لا رقم مرئي، و`يكفي حتى العرس` يبقى |
| `320 at 1.3 has no overflow` | `money_product_journey_320_test.dart` |
| `money heroes share one size` | الهيرو في الرئيسية والملخص والدفعات والبنود بالارتفاع نفسه على 400/1.15 (D176، ACCEPTANCE V2) |

**الخطوات:** اختبارات ← نفّذ ← بوابة mobile ← رحلة `groom` على ويندوز (`walks.ps1`) ← صورة قبل|بعد من التطبيق الحقيقي ← احفظ.

### B7: الدفعات، وإزالة الطريق المسدود
**الملفات:**
- تعديل: `money_overview_screen.payments.dart`.
- حذف المدخل: `payer_payments_screen.dart`؛ يصير مرشّحًا في القسم. يُفحص مستعملوه قبل الحذف.

**الاختبارات:**
- `money_payments_tab_test.dart`:
  - المجموعات: متأخرة، الأشهر، بلا موعد، بعد العرس، السلف.
  - `سجّل` على كل صف قادم.
  - صف المدفوع يفتح الدفعة.

**الخطوات:** اختبار ← نفّذ ← بوابة ← صورة ← احفظ.

### B8: البنود وصفحة البند ونموذج الاتفاق
**الملفات:**
- تعديل:
  - `money_overview_screen.items.dart` و`.items_view.dart`
  - `budget_category_details_screen*.dart`
  - `cost_form_screen*.dart`

**التغييرات:**
- **الأسماء الثابتة:** «المخصص» و«تقديرك» و«تقدير من المخصص». لا تبادل بينها.
- **الافتراضي:** PART بجانب PART، وتنبيه WHOLE (R5).
- **من يدفعه:** سطر ظاهر.
- **«سجّل دفعة» في البند:** معبأة بأقرب موعد.

**الاختبارات:**
| الاختبار | المتوقع |
|---|---|
| `third kiswa agreement defaults to PART` (S11b) | الكسوة متوقعها 1,000,000 بعد الحفظ |
| `WHOLE beside PART warns` | يظهر نص التنبيه بمبلغ الباقي 350,000 |
| `item pay is prefilled` | حقل المبلغ = أقرب موعد |

### B9: من أين، والأهل، و«نفس المال؟»
**الملفات:**
- تعديل:
  - `money_overview_screen.funding.dart`
  - `funding_sources_screen.dart`
  - `money_summary.dart` (حذف حساب `headOn` المحلي، السطر 319)

**الاختبارات:**
| الاختبار | المتوقع |
|---|---|
| `cash comes from the server only` | يُقرأ `availableCash`، ولا يُجمع من القائمة |
| `same money question once` | S8b يسأل، ثم `SAME` يجعل «معك» 1,000,000 ولا يسأل ثانية |
| `same amount same day warns on payments and sources` | يظهر التنبيه |

### B10: زر «+» بمصروف ومصدر
**الملفات:** تعديل `mobile/lib/features/shell/widgets/plan_shell_chrome.dart`، وورقة «+» حيث تُبنى.

**الاختبارات:**
- `quick add has expense and source`: يظهر العنصران.
- `expense from plus in 4 taps`: مصروف ← شريحة البند ← المبلغ ← حفظ. ويُحفظ `entryKind: EXPENSE`.

### B11: كرت المال في الرئيسية
**الملفات:** تعديل `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_money_card.dart`، و`wedding_plan_dashboard_screen.dart` (`_homeFunding`).

**التغييرات:**
- مصدر واحد: money-summary، لا الخلط مع dashboard `moneySummary`.
- الكرت هو الهيرو المشترك (B6، D176)، والشريط بأجزاء تُجمع إلى ميزانية التجهيزات (MODEL §5).

**الاختبارات:**
- `home and tab say the same numbers`: لعمر ومحمد، «عليك حتى العرس» و«معك الآن» و«ينقصك» متساوية في الرئيسية والملخص.
- `bar segments sum to the prep budget`: لمحمد 3,790,000 + 3,840,000 + 370,000 = 8,000,000، ولعمر الشريط أحمر كله و«فوق الميزانية 170,000».

### B12: الإخفاء والمبلغ الكامل في كل مكان
**الملفات:**
- حذف: `compactMoneyFigure` و`compactMoneyParts` ومستعملوهما (D173).
- تعديل: كل ما يتجاهل الإخفاء (قائمة في EXPERIENCE §4)، و`shownMoney` بـ`listen: true` حيث يلزم.

**الاختبارات:**
- `money_privacy_test.dart`:
  - كل شاشة ونموذج وتنبيه بلا رقم حين الإخفاء.
  - الأشرطة متوقفة.
- `no compact money anywhere`: بحث في `lib/` عن `مليون|ألف` في النصوص المولّدة = 0.

### B13: الوثائق تتبع الكود
**الملفات:**
- استبدال: `docs/project/MONEY_TERMS.md` بقاموس MODEL §4. يبقى الاسم، ولا تبقى نسختان.
- تعديل: `money_terms_test.dart`.
- تعديل: نص D103 في DECISIONS، سطرًا يشير إلى D174.
- تعديل: STATUS.

**الخطوات:**
- [ ] شغّل `node scripts/docs-verify.mjs`.
- [ ] شغّل `node scripts/gates.mjs --full --strict` على ويندوز.
- [ ] شغّل الرحلات السبع عشرة.

## التبعيات
```
B0 → B1 → B2 → B3 → B4 → (B5 … B12 بأي ترتيب، كل واحدة جلسة) → B13
```
- **B6–B11:** كل واحدة تحتاج صورتها المعتمدة.
- **B9:** يحتاج B1 (`viaOwnerSourceId`).
- **B5:** يحتاج B1.

## خارج الخطة حتى يقرر رشاد
- نوع «استرداد» (Q7، D172-3).
- مطابقة الأشخاص بجهات الاتصال: نبدأ بمطابقة الاسم المطبّع، وشرائح الأسماء المستعملة.
