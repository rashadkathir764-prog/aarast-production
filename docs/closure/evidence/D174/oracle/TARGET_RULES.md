# Target money model — draft rules for the independent oracle

Status: DRAFT by the review lead. You (the oracle author) must implement it, and
challenge any rule that is ambiguous, self-contradictory, or contradicts the
owner's constraints (section 0). Write each challenge down; do not silently fix.

## 0. Owner's constraints (Rashad, 2026-12-05) — these outrank everything below
1. Separate TOTAL obligations from obligations that must be covered BY THE WEDDING DATE.
2. The deferred mahr (مؤخّر) is part of total obligations; it affects "is the money enough"
   according to its own due date.
3. Promised (pledged) money is NOT part of the actual balance; its effect is shown
   conditionally, respecting when it is due to arrive.
4. One budget model: total marriage budget, preparations budget, mahr.
5. Keep the logical difference between allocation (المخصص) and estimate (التقدير).
6. Prevent double counting technically; warn when a duplicate entry is suspected.
7. No indicator invented for design; no complexity the user does not need.
Locked older decisions: the verdict is computed by walking dates (D103/D172-1);
full amounts everywhere (D173); the mahr-in-budget choice stays and does not change
the meaning of any number (D170).

## 1. Scope words
- OWNER money: agreements whose payer is the plan owner (payer OWNER), incl. the mahr
  for a groom, plus loan repayments. FAMILY/OTHER-payer agreements are "on others".
- PRESENT money: received sources minus what the owner paid minus loan repaid.
- EXPECTED money: pledged sources (not received yet).

## 2. Indicators (each has ONE meaning everywhere)
| key | Arabic label | definition |
|---|---|---|
| cash | معك الآن | Σ received sources (all kinds incl. LOAN received, FAMILY_SUPPORT, GIFT, MAHR for a bride) − Σ net payments on OWNER agreements − Σ PAID loan repayments. Floor 0 (D104). A payment on a FAMILY/OTHER agreement does not touch it. |
| pledged | موعود | Σ PLEDGED sources, listed with their dates (or "بلا موعد"). |
| owed_total | كل ما عليك | Σ open remainder (total − net paid) of OWNER agreements incl. the whole mahr (advance + deferred) + Σ PLANNED loan repayments of RECEIVED loans. |
| owed_by_wedding | عليك حتى العرس | the part of owed_total due on or before the wedding date: open schedules due ≤ wedding (overdue included) + undated remainders of ordinary agreements (assumed due by the wedding) + mahr advance remainder (undated → by the wedding) + deferred mahr ONLY if its due ≤ wedding + loan repayments due ≤ wedding. |
| owed_after_wedding | بعد العرس | owed_total − owed_by_wedding (deferred mahr with a later or no date, later loan repayments). |
| overdue | متأخر | open schedules with due < today. |
| verdict | هل يكفي | Walk days from today: start = cash; subtract each OWNER obligation on its due date (overdue = today; undated ordinary remainders after the last dated item but ≤ wedding); add NOTHING pledged. Horizon A = through the wedding date. Horizon B = through all dated obligations (deferred mahr with a date, loan repayments). Undated deferred mahr: never in the walk; shown as its own line. Results: deepest_A, first_short_date_A, deepest_B, first_short_date_B. |
| verdict_if_pledges | (شرطي) | Same walk but adding each pledge that has a date ≥ today on its date. Pledges with no date or a passed date are never added (listed as "not counted"). |
| verdict word | يكفي / يكفي إن وصل الموعود / ينقصك | COVERED if deepest_A ≥ 0; COVERED_IF_PLEDGES if deepest_A < 0 and the pledge walk's deepest_A ≥ 0; SHORT otherwise. NOTHING_DUE if owed_by_wedding = 0. No verdict at all when no source is recorded. Shortfall shown = −deepest_A (present money only); conditional line = −(pledge walk deepest_A) if > 0, with the pledge names/dates; first short date always shown. After-wedding line (horizon B) only if deepest_B < deepest_A. |
| marriage_budget | ميزانية الزواج | groom: if includes_mahr → entered budget; else entered budget + mahr total (mahr unknown → unknown). |
| prep_budget | ميزانية التجهيزات | groom: if includes_mahr → entered − mahr total (mahr unknown → unknown, say "تُعرف بعد تحديد المهر"); else entered. Bride: entered (her mahr is money in, never a cost). |
| item estimate | تقديرك للبند | owner's estimatedAmount; if none, the allocation stands in (as today, D109). |
| item expected | المتوقع للبند | agreed + estimate_left, where estimate_left follows D105: any WHOLE agreement → 0; else estimate − min(Σ PART parts (part or total), estimate); NOT NEEDED → 0. |
| prep_expected | تكلفة التجهيزات المتوقعة | Σ item expected of WEDDING items. Question Q5 open: count FAMILY-payer items or not — compute BOTH variants (all payers / owner only). |
| prep_left | باقٍ من ميزانية التجهيزات | prep_budget − prep_expected (negative = over budget by that much). |
| allocation | المخصص | the owner's top-down cap per item (kept, constraint 5). unallocated = prep_budget − Σ allocations. item over its allocation = expected > allocation (only when an allocation exists). |
| paid_by_owner / paid_by_others | دفعت / دفع عنك غيرك | net payments on OWNER / non-OWNER agreements. |
| on_others | على غيرك | open remainder of FAMILY/OTHER-payer agreements (never in the owner's verdict). |
| duplicate_suspect | تنبيه تكرار | flag when a received FAMILY_SUPPORT/GIFT source from person X and a payment on an agreement whose payer_name is X have the same amount within 3 days; also two payments of the same amount on the same agreement on the same day; also an EXPENSE with the same amount in the same item on the same day as another entry. Flag only, never block. |

Bride: no mahr cost. MAHR sources are money in (received → cash; pledged → pledged).

## 3. Output you must produce per scenario and per rule set
Integers (YER). current = the documented rules today (MONEY_TERMS.md + decisions),
target = this file. Keys: cash, pledged, owed_total, owed_by_wedding,
owed_after_wedding, undated_deferred_mahr, overdue, verdict, shortfall,
first_short_date, shortfall_if_pledges, after_wedding_shortfall, budget figures
(marriage_budget, prep_budget, prep_expected_all, prep_expected_owner, prep_left,
unallocated, items over allocation), paid_by_owner, paid_by_others, on_others,
duplicate_suspects. For the current rule set use the field names of MONEY_TERMS.md
(availableCash, outstanding.owner, outstanding.others, coverage.verdict,
withPledges.deepest, withoutPledges.deepest, budget.remaining, expected.budgetLeft,
budget.unallocated, costs.paid, costs.total).
