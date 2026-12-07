# Research: official guidance for the Aarast money section
Date: 2026-12-05. Official sources only. Rules are phrased as checks for our screens.

SOURCE LIMITS (read first):
- m3.material.io pages are JavaScript-rendered and could not be read by the fetcher (only titles came back). Material rules below come from the official Material repo docs (material-components-android) and Flutter API docs, which mirror the M3 spec. Material statements NOT verifiable from text I could read are marked [UNVERIFIED]. Do not cite them as Material rules without opening the spec in a browser.
- Apple HIG text was read from Apple's own JSON feed (developer.apple.com/tutorials/data/design/human-interface-guidelines/<page>.json), which backs the public pages.
- GOV.UK has no money-formatting or tabular-numeral page. Only the table rule below exists.

## 1. Material Design 3 (and Flutter's Material implementation)
1. Card = "content and actions about a single subject". Check: one card per subject. A card that mixes unrelated figures fails.
   https://github.com/material-components/material-components-android/blob/master/docs/components/Card.md ; spec https://m3.material.io/components/cards/overview
2. Three card variants only: elevated, filled, outlined (defaults: elevated 1dp, filled and outlined 0dp, outline stroke 1dp). Check: one variant per screen. No shadow plus border together.
   Same Card.md; https://api.flutter.dev/flutter/material/Card-class.html
3. Mobile card margin recommended 8dp (Card.md note). Check: gap between neighbouring cards is at least 8dp and is the same everywhere.
4. A whole card can be one large touch target that opens a detail (Flutter Card docs). Check: a tappable card is wholly tappable. Do not put several small tap spots inside it.
   https://api.flutter.dev/flutter/material/Card-class.html
5. [UNVERIFIED] "Do not nest cards" and "use lists, not cards, for homogeneous rows". The Lists spec says lists are "continuous, vertical indexes of text or images" for finding an item and acting on it. https://m3.material.io/components/lists/overview . This supports using a list for repeated rows (payments, overdue items). The no-nesting wording itself I could not read.
6. List items come in 1, 2 or 3 lines (max lines of text). Anatomy: leading element, headline, supporting text, trailing supporting text, trailing icon, optional divider. Check: a payment row is a 2-line item (headline + supporting text) with the amount as trailing text. No row with more than 3 lines.
   https://github.com/material-components/material-components-android/blob/master/docs/components/List.md
7. Type roles (baseline): Display 57/45/36, Headline 32/28/24, Title 22/16/14, Body 16/14/12, Label 14/12/11 sp. Title and Label are Medium weight. Emphasized scale uses heavier weights for the same sizes. Check: use the emphasized weight, not a new size, to raise hierarchy.
   https://github.com/material-components/material-components-android/blob/master/docs/theming/Typography.md
8. Interactive minimum 48x48dp (Android) per Flutter docs; list rows use a min touch target height (List.md sets minHeight = minTouchTargetSize).
   https://docs.flutter.dev/ui/accessibility/ui-design-and-styling
9. Flutter: text follows the OS font size; "make sure your layout has enough room to render all its contents when the font sizes are increased"; test on a small device at the largest font setting.
   https://docs.flutter.dev/ui/accessibility/ui-design-and-styling
10. Flutter figures: FontFeature.tabularFigures() = tnum; "Tabular figures are monospaced (all the same width), so that they align in tables of figures." Default varies by font. Check: every amount in a column or list uses tabular figures, and the font must actually have tnum (test with the Arabic font).
    https://api.flutter.dev/flutter/dart-ui/FontFeature/FontFeature.tabularFigures.html
11. Android: use cues other than color (shape, size, text, pattern) for categories. Check: overdue is marked by an icon or a word, not red alone.
    https://developer.android.com/guide/topics/ui/accessibility/principles
12. Android: a group of related elements goes in one parent container, and only the parent is interactive. Check: one tap target per row/card; one screen-reader utterance per row.
    https://developer.android.com/guide/topics/ui/accessibility/principles

## 2. Apple Human Interface Guidelines
Layout, https://developer.apple.com/design/human-interface-guidelines/layout
1. "Group related items" using negative space, container shapes, or separator lines. Check: related figures are grouped with space or a divider first; a box is only one of three options.
2. Align elements to make them scannable; aligned items read as related, indented items as subordinate. Check: all amounts share one edge; sub-items are indented, not boxed.
3. Use progressive disclosure so a layout is not crowded. Check: secondary detail (per-payment breakdown, history) is behind a tap, not shown up front.
4. Prepare for text-size changes: "horizontally adjacent views may need to stay..." i.e. stack at large sizes. Check: a label/amount pair stacks label above amount at 1.3x on 320dp.
5. Use consistent spacing; inconsistent spacing breaks the grid and hurts scanning.
Typography, https://developer.apple.com/design/human-interface-guidelines/typography
6. "Make sure your app's layout adapts to all font sizes"; aim to show as much useful text at the largest accessibility size as at the largest standard size. Avoid truncating in scrollable regions unless a detail view shows the rest. Check: no amount is ellipsised.
7. "Consider adjusting your layout at large font sizes... a stacked layout where text appears above secondary items." Keep the same hierarchy and keep primary elements at the top regardless of font size.
8. "Prioritize important content when responding to text-size changes": people do not always want every word larger. Check: hierarchy survives scaling through weight and position, not by giving every element a different size.
9. Use weight, size and colour to show hierarchy; avoid Ultralight/Thin/Light weights; minimise typefaces.
10. Increase interface icon size with font size.
Lists and tables, https://developer.apple.com/design/human-interface-guidelines/lists-and-tables
11. "Prefer displaying text in a list or table": the row format suits scanning. Check: repeated payments are rows, not cards.
12. Keep item text succinct to limit truncation and wrapping; limit the number of rows and show the most relevant with a way to see more. Check: summary shows the top N rows plus "show all".
13. Grouped list style uses headers, footers and space to separate groups (instead of nested boxes).
Accessibility, https://developer.apple.com/design/human-interface-guidelines/accessibility
14. Support enlarging text by at least 200 percent. Interactive targets 44x44 pt; about 12 pt padding around bezeled elements and about 24 pt around unbordered ones.
15. Contrast: meet the WCAG ratios, plus a higher-contrast scheme when Increase Contrast is on.
Color, https://developer.apple.com/design/human-interface-guidelines/color
16. Do not use one colour for different meanings; use colour consistently for status. Colours must work in light, dark and increased contrast. Colour-blind users may not tell some pairs apart. Colour meaning varies by culture (red is not "danger" everywhere).
Charts, https://developer.apple.com/design/human-interface-guidelines/charts
17. "Avoid relying solely on color" in a chart: add another way to convey the information. Add separators between adjacent coloured areas.
18. Give a chart a title and a summary sentence of the main message; every chart must be accessible (VoiceOver / Audio Graphs, an accessibility label per mark).
19. Data must be the most prominent element; axes and descriptions support it. In compact widths maximise plot width and shorten axis labels, putting units in the title.
20. Use familiar tick sequences (0, 5, 10); do not draw too many grid lines. Bars should start from zero.
Right-to-left, https://developer.apple.com/design/human-interface-guidelines/right-to-left
21. "Don't reverse the order of numerals in a specific number": digits of 541 keep their order in RTL.
22. Reverse the direction of progress controls (progress bar, slider) in RTL; do not flip the numerals themselves. A progress bar fills from the right.
23. Flip forward/back icons and chevrons; do not flip logos, checkmarks, clocks or other real-world objects.
24. Align by interface direction; one- and two-line blocks follow the interface, paragraphs of three or more lines follow their own language. Use one consistent alignment in a list.
25. Arabic text can use Western or Eastern Arabic numerals; this varies by region. Check: choose one numeral system and use it everywhere. [This is a product decision, not a rule to invent.]
26. Arabic can look small beside Latin capitals; raise the RTL size by about 2 pt to balance them. Check: "ر.ي" suffix and digits look the same weight and size.

## 3. WCAG 2.2 (W3C)
1. 1.4.3 Contrast (Minimum), AA: text 4.5:1; large text (18 pt, or 14 pt bold) 3:1. Not rounded: 4.499 fails. Check: grey secondary text on the card surface is measured, not eyeballed.
   https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html
2. 1.4.11 Non-text Contrast, AA: UI-component identifiers and states, and graphics needed to understand content (chart bars, progress bar fill/track), need 3:1 against adjacent colours; not needed if the same information is also text.
   https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html
3. 1.4.4 Resize Text, AA: text up to 200% "without loss of content or functionality"; every intermediate step must also work. Check: our 1.3 is inside this; test at 1.3 and 2.0.
   https://www.w3.org/WAI/WCAG22/Understanding/resize-text.html
4. 1.4.10 Reflow, AA: no two-dimensional scrolling at 320 CSS px wide (vertical content). Data tables are exempt only for the table, not nearby headings. Check: no horizontal scroll at 320dp; amounts wrap or stack instead.
   https://www.w3.org/WAI/WCAG22/Understanding/reflow.html
5. 1.4.12 Text Spacing, AA: no loss when line height 1.5x, paragraph spacing 2x, letter spacing 0.12x, word spacing 0.16x. Check: fixed-height cards and rows fail; heights must grow with content. (Web criterion; apply as a robustness test.)
   https://www.w3.org/WAI/WCAG22/Understanding/text-spacing.html
6. 2.5.8 Target Size (Minimum), AA: 24x24 CSS px, or a 24px circle on its centre that touches no other target. 2.5.5 (AAA) is 44px. We already follow 44-48 as the floor.
   https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html
7. 1.4.1 Use of Color, A: colour must not be the only visual means. Add text, shape or icon. A colour pair with at least 3:1 lightness difference counts as an extra distinction. Check: overdue / paid / due-soon each have a word or icon.
   https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html

## 4. Presenting financial figures
1. Tabular figures: Flutter documents tnum as the way for digits to "align in tables of figures" (see Material 10). Check that the chosen Arabic font supports it.
   https://api.flutter.dev/flutter/dart-ui/FontFeature/FontFeature.tabularFigures.html
2. GOV.UK Table: "When comparing columns of numbers, align the numbers to the right in table cells." Tables are for comparison, never for page layout. Its only small-screen advice is to split data across tables; there is no money or tabular-numeral page. In RTL, "the alignment edge" must be mirrored consciously: numbers align to a common edge, which Apple says follows interface direction.
   https://design-system.service.gov.uk/components/table/
3. GOV.UK Summary list: "a list of key facts" (label + value rows, optional actions). Not for tabular data. Summary cards only for several lists of the same kind of thing, not "a small amount of related information". This supports a key/value list for the summary, not a card per figure.
   https://design-system.service.gov.uk/components/summary-list/
4. GOV.UK Inset text: use sparingly; it loses effect when overused; not for very important or urgent content. Check: an overdue notice is not an inset or a heavy block repeated everywhere.
   https://design-system.service.gov.uk/components/inset-text/
5. Apple RTL: digits of one number never reverse; numeral system is a locale choice (see Apple 21, 25).
6. NOT FOUND in any official source: digit grouping for Arabic amounts, currency symbol placement, abbreviation rules (K/M). Our full "1,250,000,000 ر.ي" form is our own decision (LANGUAGE.md / MONEY_TERMS.md).

## 5. Implications for a money summary screen
1. Use cards sparingly: one card per subject, one variant (outlined or filled) per screen, one 8dp+ gap. Everything else is a plain section with a heading, space and dividers (Apple Layout 1, GOV.UK summary list).
2. Never nest a card in a card; put repeated payments and overdue items in a list of 2-line rows, not tiles (Apple Lists 11, M3 List anatomy). [No-nesting wording UNVERIFIED]
3. Make the summary a key/value list (label, amount) inside one container, not one box per figure. Size the container to its content, not to a fixed height.
4. Hierarchy comes from position, weight and one hero figure, not from shrinking text. Use the same type roles; raise emphasis with the emphasised weight (Material Typography, Apple Typography 8-9).
5. Overdue: a state on the row (icon + word + colour), not a large red card. Colour alone fails WCAG 1.4.1; text must meet 4.5:1 (1.4.3).
6. Full amounts at 320dp, 1.3x: give the amount its own line (stacked layout) rather than truncating or shrinking. Apple: stack at large sizes, no truncation of useful text; WCAG 1.4.10: no horizontal scroll.
7. Use tabular figures on every amount, aligned to one edge (the start edge in RTL, per interface direction); never reverse digits; keep the currency suffix in a stable place. Verify the font has tnum.
8. Heights must be content-driven (no fixed height) so 1.3x, 2.0x and WCAG text spacing do not clip.
9. Limit what is visible up front: top rows plus "show all", detail behind a tap (Apple progressive disclosure, row limits).
10. One tap target per row or card, at least 48dp tall, with spacing; group the row as one screen-reader item (Android grouping, WCAG 2.5.8).
11. Progress bars and any chart: fill from the right in RTL, 3:1 for the fill against the track (1.4.11), the value stated as text, a summary label for screen readers; start bars at zero.
12. Test matrix: 320dp width x text scale 1.0, 1.3, 2.0, Arabic, longest amount, overdue state, Increase Contrast / dark. A green test is not a verdict on looks (AGENTS.md).
