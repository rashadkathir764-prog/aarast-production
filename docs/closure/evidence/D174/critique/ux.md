# Independent UX critique (2026-12-05)

Fresh agent (general-purpose, sonnet, medium). Given: the 41 proposed images, the current-app images (D173 `_b_`), EXPERIENCE.md and ACCEPTANCE §3–§4, and the personas. It opened about 30 of the 41 images. Decisions: `docs/project/money/REVIEW.md` §6.2.

| # | Sev | Image(s) | Finding | Suggested fix |
|---|---|---|---|---|
| 1 | major | f_summary_o, f_home_card_o | «أول نقص 14 يناير» beside 3,120,000, though the gap on 14 Jan is 1,120,000 | Show the first gap's own amount |
| 2 | major | f_home_card_o vs f_summary_o | The home card leads with «عليك»; the summary leads with «ينقصك» | One hierarchy on both |
| 3 | major | f_items_m, f_summary_m | Three different «remainders» and a shortfall on one screen | Rename the budget one; keep «الباقي» for what is left to pay |
| 4 | major | f_items_m, f_form_budget | The sheet asks what the wedding costs, then sets the preparations budget | Make the title match the field |
| 5 | major | items/sources/payments | Three «paid» figures with different scopes | Label each scope |
| 6 | major | summaries | Claimed that «+» is not drawn; «قد يكون مكررًا» is missing from the summary | Draw both |
| 7 | major | f_summary_o | Payment rows don't look tappable | Add a chevron or cue |
| 8 | major | f_viewonly, f_payments_m | Tapping a row the father pays may record the payment as the user's own | Use a variant form |
| 9 | major | f_summary_loans | The pledged loan has a gift icon; the loan form has no repayment fields | Add a label and repayment fields |
| 10 | major | all | No image for «no money permission» or for the bride's forms; the mahr copy is male-only | Add the images |
| 11 | major | partner view | «المتبقي للدفع 5,920,000» has no horizon and mixes payers | Rename; lead with the fiancé's share |
| 12 | minor | f_reverse, f_form_pay | Reverse reason pre-selected; no remainder shown after a partial payment | Fix both |
| 13 | minor | f_items_* | Row amounts have no label; rows over their allocation drop «الباقي» and the date | Label the amounts; keep both lines |
| 14 | minor | f_sources_m | The brother's money appears twice | De-duplicate |
| 15 | minor | f_sources_m | «وصل؟» is a question, not an action | Use «وصل» with a confirmation sheet |
| 16 | minor | f_mahr_unknown | Green soothing text next to a shortfall | Use a neutral colour |
| 17 | minor | f_hidden_m | Names and dates stay visible when amounts are hidden | Accept, or state it in the spec |
| 18 | minor | f_summary_m | «عليك بعد العرس» has no verdict | Add a line |

**Journeys (from images):**
- J1: 2, pass (cue missing).
- J2: 5 counting «+», spec said 4, fail.
- J3: 5, spec said 4, unproven.
- J4: 3, pass.
- J5: 6, spec said 5, partial.
- J6: 2, unproven.
- J7: 0 scroll, pass.
- J8: 3, pass.

**States:** loading, error, offline, view-only, hidden and empty are honest and actionable.
