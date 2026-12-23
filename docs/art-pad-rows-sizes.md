# Pad rows at held sizes: which numbers each game uses

Companion to `docs/art-pad-rows.md`. That doc has the states, the colours and the
type rules. This one has the numbers at each width and the check to run on a
built page.

Read with: `docs/art-previews/padrows/pad_row_spec_sizes.png`.

## One ratio, four widths

Every number is the CF 1280 number times `W / 1280`, rounded. CF, CQ and SL are
1280 designs, so 1280 is their native column. `W` is the design width the page
draws in, not the physical screen: Godot scales the canvas.

Sheet width rule used at 720, 1080 and 1280: `panel = min(560, round(W * 0.4375))`.
At 1280 that is 560, which is what CF draws today.

| wide | panel | side pad | row h | gap | pitch | name | pill w | pill h | title | info | foot w |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 720 | 315 | 20 | 26 | 3 | 29 | 11 | 105 | 20 | 21 | 7 | 107 |
| 1080 | 472 | 30 | 39 | 5 | 44 | 17 | 157 | 30 | 32 | 10 | 160 |
| 1280 | 560 | 36 | 46 | 6 | 52 | 20 | 186 | 36 | 38 | 12 | 190 |
| 1920 BL | 760 | 28 | 80 | 10 | 90 | 32 | 260 | 72 | 40 | 16 | 260 |

The 1920 column is Black Ledger's own numbers, because BL is a 1920 design built
from Control nodes with a 760 panel and a 28 margin. It is not the 1920 value of
the ratio; BL keeps what it has and only matches the states and the type rules.

Floors, in case a width goes under 720: row 28, pill 24, name 12, pill text 12.
Under the floor the page keeps the floor and lets the sheet grow, it never draws
smaller text.

## A row at three widths, CF

- 720: panel 315, row 26, name 11 (floor 12), pill 105 x 20 (floor 24). Use the
  floors here: row 28, pill 24, pill text 12.
- 1080: panel 472, row 39, name 17, pill 157 x 30, pill text 18. This is the CF
  compact phone, so this is the column to eye the real thing against.
- 1280: panel 560, row 46, name 20, pill 186 x 36, pill text 22. The number the
  other games copy.

## Which game uses what

- Counterfire: 1280 design. Native 1280 column. Compact phone 1080 column.
- Close Quarters: 1280 design. Same two columns as CF.
- Black Ledger: 1920 design. The BL column, and its palette from the other doc.
- Street Legend: source not in my GitHub access, so unmeasured. Use CF's 1280
  and 1080 columns and tell me if its design width is not 1280.

## The one page check on a built page

Run this on the page at 720, 1080, 1280 and, for BL, 1920. Ten lines, each yes or
no. Any no means the page and the spec disagree, and the fix is either one number
in the page or a line to me.

1. Sheet width equals the table's panel for that width, within 1 px.
2. Side pad equals the table, and the title is centred in the sheet.
3. The list starts at the table's list offset, `panel * 0.164` rounded.
4. Row pitch equals row h plus gap, within 1 px, on every row.
5. Pill width and height equal the table, and the pill's right edge is flush with
   the row's right end, which is the sheet edge minus the side pad.
6. The name starts at the table's name inset, `panel * 0.021` rounded, and the
   name is one line with no wrap and no cut.
7. The armed row carries the amber bar on its left edge and the amber name, and
   the pill is amber with dark text. Not green, not white.
8. While a row waits, every other row's name and pill text are muted.
9. The footer rows are the table's foot width and height, reset on the left and
   back on the right, on the same baseline.
10. Nothing overlaps at the tightest case. Check the longest name in that game
    against the pill: 14 characters at 20 px is the widest the 1280 column holds.

## Hand-off

buffy 2, if a number in a built page has to differ, post the number and I change
the spec in this branch rather than have two versions of it.
