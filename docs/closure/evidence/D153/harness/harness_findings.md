# What the app's own engine says on the review scenarios (harness_test.dart)
Engine = localMoneyPlan (server-parity). Phone = localPlanMoneySummary (local plans only, C2).
- S2: budget includes mahr, mahr not set → expected.budgetLeft 7,000,000 and unallocated 10,000,000: the unknown mahr is read as 0 (D149 wants «تُعرف بعد تحديد المهر»).
- S3: SHORT 380,000; deepest is the undated mahr line (1,000,000 deferred counted as due).
- S4a ≡ S4b: identical (SHORT 1,000,000 undated mahr). The app cannot tell a deferred mahr due before the wedding from one due in 2028.
- S7: withPledges.deepest 2,520,000, withoutPledges 3,120,000, both on 2027-01-18; shown shortfall 2,520,000 counts the 16 Jan pledge. S7b/S7c (pledge undated / past) → 3,120,000.
- S8b: the father's 500,000 recorded as a received source AND as a payment on his gold agreement → cash 1,500,000 includes it while it was spent on the gold: double count, no warning.
- S9: LOAN_UNPLANNED 1,400,000 (bank loan 2,000,000 − 200,000 paid − 400,000 planned) is an undated obligation counted last → SHORT 2,000,000; with pledges the first short date is 2027-06-01 (after the wedding, the friend's loan repayment). The verdict mixes after-wedding obligations into "is it enough".
- S11: engine budgetLeft 3,400,000 vs phone 2,900,000: the phone's local path hardcodes notNeeded=false (finance_local_money_summary.dart, _localPlanInput 'notNeeded': false) so a «ما أحتاجها» item's estimate (500,000) still counts on local plans.
- S11b: a third agreement left on the default WHOLE drops the kiswa's remaining estimate 350,000 (expected 650,000 instead of 1,000,000).
- S18: amounts to 10 digits compute fine (render to be checked).
