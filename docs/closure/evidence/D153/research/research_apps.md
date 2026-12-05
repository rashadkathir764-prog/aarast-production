# Money-screen patterns: external research

Legend: [V] verified from a fetched/searched source (page text or search snippet; no screenshots seen). [I] inferred by me. Not a recommendation to copy any look.
Limits: no screenshots were viewed; Cleo, Emma, Wise, Joy and a named Arabic finance app returned no usable official source (said so below, nothing invented). Local study (docs/project/research/competitive/) covers only wedding apps, and says none of the 10 has funding sources, pledged money or mahr; none shows more than 3 money figures on home (MATRIX.md).

## (a) Enough / not enough / enough if promised arrives / dated shortfall
| Practice | Source | Fits Aarast? |
|---|---|---|
| [V] Monzo "left to spend" = balance minus money due to leave; dial warns if you may run out before month end. No projected end balance or date. | https://monzo.com/blog/2018/08/21/budget-with-monzo | Partly: one number "after what I owe" answers "how much do I have". Month-based, Aarast horizon is the wedding date. |
| [V] Quicken Simplifi projected cash flow: balances by date over weeks/months, "find low points", upcoming bills+income as list by date or graph. Colour/marking of shortfall not described. | https://www.quicken.com/features/projected-cashflow | Yes in idea: the shortfall has a date (the payment that breaks it). A graph is probably too heavy; [I] one line "short by X on date Y" is enough. |
| [V] Tool that flags shortfall when month-end balance goes negative and lists the bills causing it (open-source Monarch tool, search snippet; not a product UI). | https://docs.rs/crate/monarch-mcp/0.1.1/source/src/cashflow_forecast.rs | Yes: naming the cause (which payment) is more useful than a bare negative. |
| [V] YNAB: Ready to Assign negative = assigned more than you have; $0 = every dollar has a job. Overspend shows red (cash) / yellow (credit); underfunded target yellow. | https://support.ynab.com/en_us/getting-started-ynab-basics-and-key-terms-BJCaIHaTZe.md | Partly: two-level severity (red now / yellow soon) maps to "short" vs "short unless pledged arrives". Envelope model itself does not fit. |
| [V] Guide warning that timing beats totals (bills due 5th, deposit on 25th). | https://pocketguard.com/blog/cash-flow-forecasting/ | Yes: supports date-aware verdict, not only total vs total. |
| Cleo / Emma "you'll be short" | no official source found | [I] unknown; not claimed. |
Aarast note [I]: "enough if promised arrives" has no precedent found in any source; it is Aarast-specific and needs an owner-defined rule (what counts as pledged, by when).

## (b) Money in hand vs expected
| Practice | Source | Fits? |
|---|---|---|
| [V] Monzo: left to spend deducts only committed items it knows; unknown direct debits not counted until seen (community report). | https://monzo.com/blog/2018/08/21/budget-with-monzo ; https://community.monzo.com/t/left-to-spend/109983 | Lesson: unknown ≠ zero; say "not entered". Matches local F5 "no invented number". |
| [V] Copilot: expected recurrings kept out of the spend graph and shown in a separate "Upcoming" section. | https://help.copilot.money/en/articles/6045480-dashboard-tab-overview | Yes: expected is shown apart, not mixed into the real figure. |
| [V] Copilot: pausing a recurring removes it from "expected spend". | https://help.copilot.money/en/articles/9778259-recurrings-tab-overview (snippet) | Partly: expected items need a way to drop out (pledge cancelled). |
| [V] Revolut: an account can be hidden so it leaves total balance. | https://www.revolut.com/blog/post/new-revolut-security-features/ | [I] suggests "count this source or not" toggle; Aarast would need a rule, not a user toggle, for pledged money. |
| [V] Monzo pots: money set aside separate from the main balance. | https://monzo.com/features/pots | Partly: sources as separate containers fit; wallet-like behaviour must not imply holding money (product limit). |

## (c) Upcoming / overdue payments
| Practice | Source | Fits? |
|---|---|---|
| [V] Copilot Upcoming: horizontally scrollable list on dashboard, "Recurrings >" opens all; Recurring view groups This Month / In the Future / Paused / Archived. | https://help.copilot.money/en/articles/6045480-dashboard-tab-overview ; https://help.copilot.money/en/articles/9778259-recurrings-tab-overview | Grouping by horizon fits; horizontal scroller [I] poor in RTL and hides the "next one". |
| [V] Monzo scheduled payments view in Payments tab: amount + next date; also scheduled pot transfers. | https://monzo.com/blog/monzo-us-blog/scheduled-payments | Yes: amount+date+payee row. No overdue state described. |
| [V] Quicken: bills and income in one list by date. | https://www.quicken.com/features/projected-cashflow | Yes: one dated list. Mixing income in is a possible idea for pledged money arrivals. |
| [V] Zola: "clear schedule of what costs are due and when" plus due-date reminders; how marked paid not stated. | https://www.zola.com/wedding-budget | Yes in concept. Primary action unknown. |
| [V] Revolut Scheduled Payments page exists (content not read). | https://revolut.com/subscriptions | Not assessed. |
| Overdue treatment, primary action density | not found in any source | [I] gap; decide locally. Aarast does not pay, so the primary action is "mark paid", not "pay". |

## (d) Budget vs estimate vs actual per category
| Practice | Source | Fits? |
|---|---|---|
| [V] Copilot Dashboard graph: month-to-date spend vs monthly budget, dotted ideal pace vs solid actual; Budgets section shows amount left per category. | https://help.copilot.money/en/articles/6045480-dashboard-tab-overview | "Amount left" per category fits. Pace line is for monthly flow, not a one-off event [I]. |
| [V] YNAB: category "Available" = left this month; negative = overspent; target underfunded flagged yellow. | https://support.ynab.com/en_us/underfunded-a-guide-BJwPhQO09 | Underfunded = "agreed/estimated but not yet covered" is a close analogue [I]. |
| [V] The Knot: goal is a rough cap, adjusts as vendors chosen; estimates from real couples' averages. | https://www.theknot.com/content/the-knot-budget-advisor | Two stages (estimate then real) match local F19 (already done). Western averages do not apply (local OPPORTUNITIES F13). |
| [V, conflicting] Zola: sources disagree whether it tracks actual vs estimate; own page mentions category breakdown and reminders only. | https://www.zola.com/wedding-budget ; https://www.bestmoney.com/financial-advisor/learn-more/best-wedding-budget-apps | Not usable as evidence. |
| [V local] Marrigo expense holds estimate, actual, paid, who pays; Bridewell cap/estimated/paid. | local MATRIX.md | Closest to Aarast, but video-only evidence. |

## (e) Who pays / contributions
| Practice | Source | Fits? |
|---|---|---|
| [V] Zola page advises "determine who's contributing" but lists no tracking feature. | https://www.zola.com/wedding-budget | Gap in market; Aarast already models sources. |
| [V] The Knot "who pays" is advice article, not a tracker. | https://www.theknot.com/content/paying-power-vs-decision-making-power (snippet) | Same. |
| [V local] Marrigo "paid by" per expense (V6 1:04.9). | MATRIX.md | Fits per payment; local OPPORTUNITIES lists it as pending. |
| [V] Third-party Splitwise suggested for split and due notices. | https://au.finance.yahoo.com/news/5-wedding-budgeting-tools-help-112804528.html (snippet) | Shows demand for splitting; Aarast tracks, not settles. |
| Joy | no source found | not claimed |

## (f) Summary first viewport
| Practice | Source | Fits? |
|---|---|---|
| [V] Monzo Summary: "left to spend" top, dial, then committed spending, budgets. | https://monzo.com/blog/2018/08/21/budget-with-monzo | One hero number first fits; dial [I] adds little. |
| [V] Copilot: hero "Free to Spend" + graph, then To Review, Budgets, Upcoming, Net, Referral (6 sections, stacked). | https://help.copilot.money/en/articles/6045480-dashboard-tab-overview | Order (answer, then next items, then categories) fits; 6 sections is more than Aarast needs [I]. |
| [V] YNAB: Ready to Assign banner as the one headline state (zero/positive/negative). | https://support.ynab.com/en_us/getting-started-ynab-basics-and-key-terms-BJCaIHaTZe.md | Single status line fits. |
| [V local] No wedding app shows >3 money figures on home; Aarast card up to 10. | MATRIX.md | Strong local evidence for fewer figures. |
| Card vs flat list | not stated by sources | [I] unknown from text; needs screenshots. |

## (g) Quick add expense, taps
No source stated tap counts. [V local] Harmony "Save & add another", Bridewell multi-row entry (V2 0:06.4, V3 0:55.0); local says Aarast's state "لم يُتحقق". Copilot recurrings can only be created from an existing transaction (https://help.copilot.money/en/articles/3760068-create-recurrings) - [I] opposite of Aarast need (future payments entered up front). Tap counts: not verified.

## (h) Privacy / hide balances
| Practice | Source | Fits? |
|---|---|---|
| [V] Revolut: "Hide balances with a flip gesture" (Profile > Account > Privacy), balance blurred. | https://help.revolut.com/en-AU/help/profile-and-plan/security-and-personal-data/why-is-my-balance-blurry | Yes: family often sees the phone; blur toggle is cheap. |
| [V] Revolut hidden accounts removed from total. | https://www.revolut.com/blog/post/new-revolut-security-features/ | Partly; ties to permission of shared members (AGENTS rule). |
| [V] Monzo: no balance-hide option found; "Left to spend" can be turned off in Labs (community). | https://community.monzo.com/t/payments-tab-custom-layout/150908 | Low-confidence source. |

## Arabic RTL money display
No Arabic finance app case study found. General guidance only: [V] currency values should be LTR runs inside RTL (SAP https://ui5.sap.com/1.38.63/docs/guide/7e7cd0aed8bd469cbdd9b46035046dd8.html); [V] Apple HIG: never flip numerals; Western vs Eastern digits is an audience choice, stay consistent (https://developer-rno.apple.com/design/human-interface-guidelines/foundations/right-to-left). Vendor blog on amount-then-currency order is opinion. Fits: check against docs/project/LANGUAGE.md and MONEY_TERMS.md.
