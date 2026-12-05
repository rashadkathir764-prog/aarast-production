# Oracle challenges — TARGET_RULES.md and MONEY_TERMS.md

Written by the independent oracle author. Every number below is from `ledger.py`
(`expected.json`) or is a stated hypothetical variant of a scenario. Ordered by weight.
"Suggested wording" is a proposal for the review lead / Rashad, not a decision.

## A. TARGET_RULES.md — conflicts with locked decisions or the owner's constraints

**T1. `owed_total` adds loan repayments to agreements — D102 says these are never summed.**
D102: «التزامات العرس كلها، ونصيب العريس، وديون السلف ثلاثة أرقام لا تُجمع».
S9: owed_total = hall 2,500,000 + bank repayments 400,000 = **2,900,000**, a number D102 forbids.
Suggested wording: «كل ما عليك = ما بقي من اتفاقاتك (مع المهر كله). ديون السلف سطر منفصل
لا يُجمع معه (D102). الحكم وحده يطرح الاثنين بمواعيدهما.» — or Rashad writes a decision that overrides D102.

**T2. «كل ما عليك» includes the undated deferred mahr; D150 says it is NOT in «عليك».**
D150: «ما ليس له موعد قبل العرس يظهر سطرًا وحده … ولا يدخل في «عليك» ولا في حكم الكفاية».
Constraint 2: «the deferred mahr is part of total obligations». S3: owed_total **2,890,000**
(incl. 1,000,000 undated deferred); by D150 «عليك» would be **1,890,000**.
D150 is itself ambiguous: «ما ليس له موعد قبل العرس» covers a deferred mahr dated AFTER the
wedding (S4b, 2028-06-01), but its next clause «وإن حُدّد له موعد دخل كأي دفعة» puts any dated one in.
Suggested wording: label owed_total «كل التزاماتك» (not «عليك»); «عليك حتى العرس» = owed_by_wedding;
D150 amended: «المؤخّر بلا موعد، أو بموعد بعد العرس، لا يدخل في «عليك حتى العرس» ولا في حكم العرس؛
المؤرَّخ بعد العرس يدخل في سطر ما بعد العرس».

**T3. The meaning of «ينقصك» changes; D103's clarification and MONEY_TERMS #7 define it WITH pledges.**
Current: `funding.shortfall` = −`withPledges.deepest`. Target: −deepest_A, present money only.
S7 Omar: current **2,520,000**, target **3,120,000** (+ conditional 2,520,000 if the uncle's
600,000 arrives on 2027-01-16). Target matches constraint 3, but D103's text («ينقصك هو أعمق
ما تنزل إليه الفلوس») and MONEY_TERMS #7 must be rewritten in the same change, or two documents disagree.
Also: target shows the shortfall under COVERED_IF_PLEDGES (S9: «يكفي إن وصل الموعود» and
shortfall 200,000), while D103's clarification says the number is said «مع حكم «ينقصك» وحده».
Suggested wording: «ينقصك X = ما ينقص مما معك الآن لتدفع كل ما عليك حتى العرس بمواعيده. يُقال مع
SHORT ومع COVERED_IF_PLEDGES ("ينقصك X الآن، ويكفي إن وصل الموعود")».

**T4. Undated remainders move from "last" (D103) to "the wedding date", and get a false date.**
D103: «ما لا موعد له يُحسب في الآخر». Target: «after the last dated item but ≤ wedding».
S6: same 400,000 shortfall, but current has no date while target says first short date
**2027-01-21** — a date the user never entered. In horizon B the undated item now sits BEFORE
post-wedding loan repayments (D103 put it after them). The phrase is also ambiguous when the
last dated item is after the wedding.
Suggested wording: «الباقي بلا موعد من اتفاق عادي (ومقدّم المهر) يُطرح في آخر يوم العرس بعد ما
استحق فيه. وإن كان هو أول نقص قيل «قبل العرس» لا تاريخ.»

**T5. Pledged-loan repayments: the target is silent.**
Only RECEIVED loans' repayments are named. If the pledge walk adds a pledged loan but not its
repayments, a loan becomes free money. S9 (friend 1,000,000 pledged 2027-01-05, repaid
2027-06-01): pledge-walk B is **−600,000** with the repayment, **+400,000** without. RA-BE-115
case (repayment before arrival) would turn into a false «يكفي إن وصل الموعود».
I implemented: repayments enter only the walk that adds pledges, and only when the inflow is counted.
Suggested wording: «السلفة الموعودة: في المشي الشرطي يُضاف مبلغها يوم موعدها ويُطرح كل سداد
مخطط يوم موعده؛ ولا تدخل في «معك» ولا «كل ما عليك» ولا المشي بلا موعود.»

**T6. NOTHING_DUE when owed_by_wedding = 0 hides after-wedding debt (vs constraint 1).**
Variant of S4b: advance 2,000,000 fully paid, savings 2,500,000 (cash 500,000), deferred 1,000,000
due 2028-06-01 → owed_by_wedding 0 → «لا شيء عليك», though deepest_B = −500,000.
Suggested wording: «NOTHING_DUE only when owed_total = 0 (no undated deferred mahr either). When only
owed_by_wedding = 0: «لا شيء عليك حتى العرس» + the after-wedding line.»

**T7. Duplicate flag "never block" vs constraint 6 "prevent double counting technically".**
S8b: father's 500,000 recorded as a received FAMILY_SUPPORT AND as his payment on the gold
(FAMILY payer). Flag fires (`source:dad~payment:gold@2026-11-10`), but cash stays **1,500,000**;
if it is one transfer the true cash is **1,000,000**. A flag that changes nothing prevents nothing.
Also: person matching is by name string («الوالد» vs «أبي» never matches); "within 3 days" (I used
|Δ| ≤ 3, inclusive); rule 3's "another entry" has no date in the model except payments.
Suggested wording: «the flag asks once: same money / different money. Until answered, the verdict
line says «قد يكون مكررًا: 500 ألف». Match by the person chosen from the contact list, not free text.»

## B. TARGET_RULES.md — ambiguous or under-specified (my reading in brackets)

- **T8 after_wedding_shortfall amount.** S9: deepest_A −200,000, deepest_B −600,000. Line = 600,000
  (total) or 400,000 (extra after the wedding)? [600,000]. Which walk feeds it, present or pledge?
  [present]. first_short_date_B equals first_short_date_A (2027-01-10) — useless as the line's date.
- **T9 "first short date always shown"** — of which walk? [present-money walk A]. Under
  COVERED_IF_PLEDGES the pledge walk has none.
- **T10 marriage_budget "mahr unknown"**: a groom with no mahr item and budget without mahr
  (S10, S10b, S11, S12) gets marriage_budget = unknown. Bride: undefined [= entered]. "mahr total"
  source undefined: agreement only, or the MAHR item's estimate too? [agreement only].
- **T11 Q5 owner-only prep_expected**: does a FAMILY agreement still settle its item's estimate?
  [yes]. Variant of S3 if gold had estimate 2,200,000: dropping the father's WHOLE agreement
  entirely would re-add 2,200,000 → owner variant 7,680,000 instead of **5,480,000**.
- **T12 CANCELLED and cash.** "Count nothing" also drops payments already made. Variant of S14:
  photo cancelled after a lost 100,000 deposit → cash overstated by 100,000. Suggest: cash subtracts
  net payments on every OWNER agreement, cancelled included; totals/remainders exclude cancelled.
- **T13 Cash floor (D104) as walk start.** S5: recorded payments exceed recorded money by 200,000
  (raw −200,000, floored 0). The walk starts at 0, the 200,000 gap is silent. Suggest a line
  «دفعت أكثر مما سجّلت أنه وصلك بـ200 ألف — سجّل من أين».
- **T14 overdue**: owner agreements only, or all payers? [owner]. Overdue loan repayments? [walked
  on today, not in `overdue`]. Undated remainders are never overdue.
- **T15 Mahr split**: how payments divide between advance and deferred [advance first]; which
  schedules belong to which [all to the advance]. Variant of S4a with 2,300,000 paid: advance
  done, deferred remainder 700,000 — not stated by the rules.
- **T16 Same-day order** of pledge and obligation [end-of-day balance]. Hypothetical: cash 0,
  pledge 500,000 and payment 500,000 on one day → COVERED_IF_PLEDGES (end of day) or SHORT 500,000
  (payment first). No scenario is sensitive.
- **T17 "No source recorded"**: does a pledge-only plan get a verdict? [yes: any source].
- **T18 WHOLE default (D105, locked)**: S11b, a third kiswa agreement 150,000 left at WHOLE wipes
  the remaining estimate: expected **650,000** vs **1,000,000** if PART; prep_left 4,350,000 vs
  4,000,000. Suggest: a new agreement on an item that already has PART agreements defaults to PART,
  or WHOLE beside PARTs raises the consistency warning of constraint 6.
- **T19 Allocation standing in for estimate (D109) vs constraint 5.** S3 food 1,100,000 and S7
  photo 800,000 enter prep_expected from allocations only; such items can never be "over
  allocation". Not a conflict with a locked rule; say «تقدير من المخصص» where it is shown.
- **T20 Constraint 7.** owed_after_wedding, horizon B, the after-wedding line and the undated
  deferred-mahr line are four renderings of one fact; plus two prep_expected variants. Keep
  owed_by_wedding, one after-wedding line (dated + undated), and one prep_expected after Q5.

## C. MONEY_TERMS.md — contradictions with itself or with the decisions

- **M1. Not updated for D149 (2026-12-05).** One `budget.total` whose meaning flips with
  `includesMahr`; D149: no displayed number changes meaning, «ميزانية الزواج» and «ميزانية
  التجهيزات» always. S7: `budget.total` 12,300,000 = marriage; S3: 8,000,000 = preparations.
- **M2. Not updated for D150.** The whole mahr remainder is one undated remainder counted last
  (D103), so the undated deferred mahr drives the verdict: S3 current **SHORT 380,000** (target
  COVERED); S4b current SHORT 1,000,000 for a deferred mahr due 2028.
- **M3. #7 + D103: a shortfall with no date.** D103 says the result states the date; undated-last
  items give a shortfall with no date (S3, S4a, S6: first short = UNDATED).
- **M4. NOTHING_DUE looks only at agreements** («لا شيء باقٍ … من المتفق عليه») while the walk
  includes loan repayments (D103). Variant of S9 without the hall: NOTHING_DUE with 400,000 of
  repayments still planned.
- **M5. «المهر المتوقع» undefined when no mahr agreement.** S2 (includes mahr, mahr unset):
  formula treats it as 0 → `expected.budgetLeft` 7,000,000, `budget.unallocated` 10,000,000;
  D149: «المهر غير المحدد ليس صفرًا».
- **M6. `costs.total` «لكل الاتفاقات»**: silent on CANCELLED [excluded], includes FAMILY-payer
  and EXPENSE entries.
- **M7. #6 `funding.pledged`** sums pledged loans with gifts; D102 keeps loans apart.
- **M8. D102's third number (loan debt) and «المتأخرة» have no field** in MONEY_TERMS though D102
  requires them on the Money tab.
- **M9. D103 clarification self-tension**: «ما يلزم ليندفع كل شي بموعده» reads as present-money
  need, but the number is computed after adding pledges (S7: 2,520,000 «يلزم» assumes the uncle pays).

## E. Resolutions applied (target v2, 2026-12-05)

`ledger.py` now emits three rule sets per scenario: `current`, `target` (= v2) and `target_v1`
(the draft as first implemented). A scenario variant `S8b@SAME` was added (T7).

| # | Resolution as implemented | Effect on the 24 scenarios |
|---|---|---|
| T1 | `owed_total` = OWNER agreements only (whole mahr). `loan_debt` = PLANNED repayments of received loans + unplanned remainder (amount − PAID − PLANNED). Walks still subtract repayments | S9 owed_total 2,900,000 → **2,500,000**; loan_debt **1,800,000** (400,000 planned + 1,400,000 unplanned) |
| T2 | owed_after_wedding = owed_total − owed_by_wedding, with a parts breakdown | S3 1,000,000 (undated deferred); S4b 1,000,000 (deferred 2028); S9 400,000 → **0** (loans left it) |
| T3 | shortfall = −deepest_A, said with SHORT and COVERED_IF_PLEDGES; `shortfall_if_pledges` only with SHORT | S4a..S18 unchanged; S9 still 200,000 |
| T4 | undated ordinary + mahr-advance remainders at the end of the wedding day → first short = `BEFORE_WEDDING`; unplanned loan remainder only in horizon B, after the last dated item → `UNDATED` | S6 first short 2027-01-21 → **BEFORE_WEDDING**; S9 deepest_B −600,000 → **−2,000,000 @ UNDATED** |
| T5 | as v1 | – |
| T6 | NOTHING_DUE only if owed_total = 0 and loan_debt = 0; NOTHING_DUE_BY_WEDDING if owed_by_wedding = 0 | none of the 24 changes; the S4b variant (advance paid) → NOTHING_DUE_BY_WEDDING + after-wedding 500,000 @ 2028-06-01 |
| T7 | `same_money_answer` on the received source (SAME/OTHER/null). SAME moves that payment to the owner | S8b (null): flag shown, cash 1,500,000. **S8b@SAME: cash 1,000,000, paid_by_owner 500,000, paid_by_others 0**, on_others stays 1,500,000 |
| T8 | after_wedding_shortfall = −deepest_B if deepest_B < deepest_A, dated at deepest_B | S4b 1,000,000 @ 2028-06-01; S9 **2,000,000 @ UNDATED** (was 600,000) |
| T10 | marriage_budget unknown when the groom has no mahr agreement; bride = entered | S2 marriage_budget 10,000,000 → **unknown** (see V2-2) |
| T12 | cash also subtracts payments on CANCELLED OWNER agreements (`paid_on_cancelled`) | none (S14 photo had nothing paid) |
| T13 | `unrecorded_spend` = max(0, −raw cash) | **S5 200,000; S17 500,000** |
| T14 | `overdue` owner only; `overdue_all` + rows with payer | equal in all 24 (no non-owner overdue) |
| T15 | advance first; schedules to the advance unless `deferred: true` | none |
| T16 | same day: outflows before inflows (v2 only; `current` keeps end-of-day, docs are silent) | none of the 24 (see V2-3) |
| T18 | `whole_beside_part` list | **S11b: ['kiswa']** |
| T20 | one `prep_expected` (all payers) + `prep_expected_owner` (Q5 variant); `prep_left` / `prep_left_owner` | renaming only |

### New issues raised by the resolutions

- **V2-1. NOTHING_DUE_BY_WEDDING can hide a loan repayment due before the wedding.** loan_debt is
  out of owed_by_wedding (T1), so a plan with no open agreement but a repayment before the wedding
  says «لا شيء عليك حتى العرس» while walk A is short. Hypothetical: cash 100,000, bank repayment
  300,000 due 2027-01-01, no open agreement → NOTHING_DUE_BY_WEDDING, deepest_A −200,000.
  Suggest: «NOTHING_DUE_BY_WEDDING only if owed_by_wedding = 0 AND no loan repayment falls on or
  before the wedding; otherwise walk as usual».
- **V2-2. S2 now shows no budget figure at all.** Includes-mahr, mahr unset: marriage_budget unknown
  (T10) and prep_budget unknown (D149). The 10,000,000 the user typed IS the marriage total in an
  includes-mahr plan. Suggest: «marriage_budget unknown only when the budget EXCLUDES the mahr and
  there is no mahr agreement; with includes_mahr it is the entered amount».
- **V2-3. Outflows-before-inflows (T16) makes a same-day pledge useless.** S10b variant: a 2,000,000
  gift pledged for 2027-01-10, the hall's 3,000,000 due 2027-01-10 → v1 COVERED_IF_PLEDGES, v2
  **SHORT 2,000,000 even with the pledge**. Conservative is defensible, but then the copy must say
  «الموعود يصل يوم الدفع نفسه — لا نحسبه في الوقت». Alternatively count a same-day pledge only in
  the conditional walk (inflow first there, outflow first in the present-money walk).
- **V2-4. S9: two after-wedding figures disagree in kind.** owed_after_wedding = 0 (agreements only)
  while after_wedding_shortfall = 2,000,000 @ UNDATED (driven by the bank loan's 1,400,000
  unplanned remainder). The line must say it includes the loans («بعد العرس، مع سداد السلف»).
  Also a data question for the scenario author: is the bank loan really 2,000,000 with only
  600,000 of repayments planned?
- **V2-5. T12 makes cash ≠ received − paid_by_owner − loans repaid** when a cancelled agreement had
  payments (paid_by_owner counts LIVE only). Output `paid_on_cancelled` keeps the identity checkable;
  decide whether «دفعت» includes it.
