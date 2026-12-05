# Independent visual critique (2026-12-05)

Fresh agent (general-purpose, opus, medium). Given: the 41 proposed images, the current-app images (D152 `_b_`), the approved home (D142), the fixed identity rules and the owner's visual goals. Decisions: `docs/project/money/REVIEW.md` §6.3.

**Space, current → proposed (px at 2x):**
- **Summary:** 2903 → 1956. The top block shrinks from about 800 to about 595; the first payment row moves up from about 1250 to about 1000.
- **Payments:** filters and total shrink from about 500 to about 70; the first row moves up from about 950 to about 400.
- **Sources:** the hero shrinks from about 520 to about 255.
- **Items:** rows shrink from about 205 to about 137, but the budget card grows from about 290 to about 636.
- **Home card:** grows from 507 to 574–612, because of the bar.

| # | Sev | Finding | Suggested fix |
|---|---|---|---|
| 1 | major | Amounts sit on two edges: rows with a chevron and rows without one | One chevron slot for every row |
| 2 | major | Payment rows have no tap signal; other rows have chevrons | One signal |
| 3 | major | The home card and the summary lead with different numbers | Same lead |
| 4 | major | The home bar has no legend and adds about 60 px | Remove it from home |
| 5 | major | Items bar segments are at about 2:1 contrast; the overflow has no legend | Add an overflow legend; separate or darken the segments |
| 6 | major | Chips are about 34 dp; text links are only text height | Make every tap area at least 48 and test it |
| 7 | major | Two single-choice controls in one form | Use filled chips with a check |
| 8 | major | Family rows have no amount in the amount column; duplicate entries | Fix both |
| 9 | major | The loan row wraps and has two tap targets | Split it into two rows |
| 10 | minor | At 320, the mahr row is not stacked | Stack it like the rest |
| 11 | minor | At 320, section totals sit on a different edge from the amounts | Put them on the same edge |
| 12 | minor | Legend amounts and «بلا موعد» are set smaller | Use the row style |
| 13 | minor | Hidden mode keeps the status word and colour; the hero collapses | Ask the owner; keep the hero's height |
| 14 | minor | The paid list uses five cards for seven rows | Use one card |
| 15 | minor | The partner's tabs are off-balance | Spread them evenly |
| 16 | minor | The unknown-mahr copy and its chevron | Fix both |
| 17 | minor | The skeleton doesn't match the row shape | Match it |
| 18 | minor | Gift icon for the bride's mahr; an amount alone on a line at 412 | Neutral icon; no lone amount |
| 19 | minor | Budget form wording, mahr as a page, field order | Use a sheet, consistent wording, logical order |
| 20 | minor | Month headers have no year | Add the year |

**Correct:** RTL throughout. Nothing truncated (250,000,001 at 320). Overdue uses an icon and text, not colour alone.

**Bar:** adds nothing on home. On the items tab it adds proportion only, if the overflow and contrast are fixed.

**Per goal:**
- **Better:** elegance, space, fewer boxes, 320.
- **Mixed:** cards sized to content (items and home worse), hierarchy (worse between home and summary).
- **Worse in spots:** consistency, spacing/alignment, accessibility.
