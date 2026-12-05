# Independent logic critique (2026-12-05)

The reviewer was a fresh agent (general-purpose, opus, high). It was given MODEL.md, ACCEPTANCE.md, scenarios.json and the owner's 7 constraints, and nothing else. It computed by hand before opening the oracle. Its report is kept here in full as it arrived; the decisions taken on it are in `docs/project/money/REVIEW.md` §6.1.

**Verdict:** the hand computation matches ACCEPTANCE in every field for S3, S7, S9, S8b and S8b@SAME. The rule text has 9 major gaps: wording that tells the user something false, double-count paths, and labels with two meanings.

## Findings

| # | Sev | Where | Finding | Counter-example | Fix |
|---|---|---|---|---|---|
| 1 | major | R3 `COVERED_IF_PLEDGES`; §6 S9 | «ينقصك X الآن» is false. X is the deepest point up to the wedding, not now. | S9: he has 2,300,000 today and nothing is due before 01-10, yet he is told «ينقصك 200,000 الآن». | Say «ينقصك X حتى العرس (أول نقص D)». |
| 2 | major | §4 `owed_after_wedding` vs R3 Y | «بعد العرس» means two things: `owed_after_wedding` leaves loans out, Y counts them, and Y has no §4 row. | S9 shows «بعد العرس 0» next to «بعد العرس يصير النقص 2,000,000». | Add a §4 row for Y, and rename the owed row. |
| 3 | major | R3 horizon B, R6, R7 | Undated debts after the wedding are treated two ways: the undated deferred mahr is in no walk, while the undated unplanned loan remainder is in walk B. | S3: a 1,000,000 deferred mahr and no shortfall shown; S9: the same kind of debt gives 2,000,000. | One rule for both. |
| 4 | major | R3 `NOTHING_DUE` | The verdict says «لا شيء عليك» while the estimates are short. | S10: he has 800,000, food is estimated at 2,500,000 and not yet agreed, and the verdict is «لا شيء عليك». | Say «لا اتفاق عليك بعد» and put the Z line in the verdict block. |
| 5 | major | R2 «Σ ما موعده», R3 walk | Pending schedules are not reconciled with the remainder (double count). | An agreement of 1,000,000 has two 500,000 schedules and an unlinked 300,000 payment: the walk subtracts 1,000,000 instead of 700,000. | Apply payments to the earliest schedules: min(remaining, schedules). |
| 6 | major | R6 | The deferred mahr date has two sources. | The deferred part is dated 2028-06-01 and also has a marked schedule: walk B subtracts 2,000,000. | Keep one source. |
| 7 | major | R1 vs R8 | R1 has no term for the «نفس المال» answer. | Read literally, S8b@SAME still shows 1,500,000. | Add the term. |
| 8 | major | ACCEPTANCE §1 | The «باقٍ من التجهيزات» cells assume Q5(a), which is still open. | S7: −170,000 under (a), 1,280,000 under (b). | Mark them as depending on Q5. |
| 9 | major | R3 horizon B list | The horizon B list omits ordinary schedules dated after the wedding. | A 240,000 schedule on 2027-02-15. | Use «كل ما هو مؤرخ بعد العرس + سداد السلف». |
| 10 | major | §4 `overdue`, `agreed` | One label has two scopes. | S3 with the father's gold overdue: the summary shows 150,000 and the payments tab 1,400,000. | Use «متأخر عليك» and a status per payer; drop the العرس scope from `agreed`. |
| 11 | major | §5 bar | The bar's segments can exceed the denominator, and the case with no budget is undefined. | A cancelled agreement with payments on it; S2, S8b and S9 have no budget. | Paid segment = Σ min(paid, amount) over live agreements; hide the bar when the budget is unknown. |
| 12 | minor | R3 verdict table | «لا مصدر» is ambiguous and the order of the checks is not stated. | The case with a pledge only; a plan the family pays in full. | State the order. |
| 13 | minor | R3 Y | «مع يومه» is ambiguous. | S9. | Define it. |
| 14 | minor | §4 | Five lines shown on screen have no dictionary row, and some rows have no single horizon or formula. | — | Add the rows. |
| 15 | minor | R8 | Matching by person needs a person entity, and the check is narrow. | A 1,000,000 source matched by two 500,000 payments. | State the data dependency and the limit. |
| 16 | minor | R5/D109 | Using the allocation when there is no estimate brings back the merge. | A fully allocated budget with no estimates. | Count the items that have no estimate. |
| 17 | minor | ACCEPTANCE notes | The key mislabels the uncle in S3, and «أعمق نقطة» is not defined. | — | Fix both. |

## Hand computation (summary)
- **S3:** cash 6,100,000 − 3,990,000 = 2,110,000. Walk A goes 2,110,000 → 1,960,000 → 1,720,000 → 620,000 → 220,000: COVERED, with 220,000 left. Prep left = 8,000,000 − 7,630,000 = 370,000.
- **S7:** cash 1,350,000, owed by the wedding 4,470,000. Walk A reaches −1,120,000 on 01-14 and ends at −3,120,000. The pledge walk ends at −2,520,000. Prep left −170,000 under (a), 1,280,000 under (b).
- **S9:** cash 2,300,000, loans 1,800,000. Walk A: −200,000 on 01-10. The pledge walk stays covered. Walk B reaches −2,000,000 (rule v2).
- **S8b:** cash 1,500,000, on others 1,500,000, and the question is shown. **S8b@SAME:** cash 1,000,000.

## Owner constraints
1. PASS.
2. PARTIAL (finding 3).
3. PASS (wording issue: finding 1).
4. PASS (Q5 still open).
5. PASS on logic (finding 16).
6. PARTIAL (findings 5, 6, 7, 15).
7. PARTIAL (findings 10, 14).
