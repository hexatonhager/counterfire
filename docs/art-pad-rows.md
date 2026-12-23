# Pad row spec: one sheet for CF, CQ, BL and SL

Art spec for the controller remap settings page. Four games, one page shape, so the
four do not drift. Numbers are pixels at the CF design width, 1280. The size doc
(`docs/art-pad-rows-sizes.md`) has the same numbers at 720, 1080 and 1920.

Read with: `docs/art-previews/padrows/pad_row_spec_1280.png`.

## What the page is

One sheet, one row per pad action. Each row is a name and the button that action
holds now. Tap a row and the page says PRESS A BUTTON on the next pad press. A
reset row and a back row sit at the foot. No game code in this branch.

## Anatomy, CF at 1280 (panel 560)

| Part | Value |
| --- | --- |
| sheet width | 560 |
| side pad | 36 |
| accent line on top of the sheet | 2 px, amber |
| title CONTROLLER | 38 px, Barlow Condensed Bold, bone, centred, 16 from the top |
| subtitle | 14 px, regular, muted, centred, 58 from the top |
| list starts | 92 from the top of the sheet |
| row | 488 wide, 46 tall, 6 gap, pitch 52 |
| row wash, idle | #111310 at 55 percent over the panel |
| name column | 20 px SemiBold, 12 in from the row edge, upper case |
| pill | 186 x 36, right edge flush with the row end, which is 36 in from the sheet edge |
| pill text | 60 percent of the pill height, Bold, centred, upper case |
| rule under the list | 1 px, border colour |
| info line | 12 px, regular, muted, one line, 2 row gaps under the rule |
| footer | RESET PAD left, BACK right, 190 x 44, 12 under the info line |

Every name fits on one line. Names never wrap and never truncate. If a name is
too wide for the gap left by the pill, cut the name, not the pill. The pill is
the thing the player reads.

## States

1. Idle. Row wash at 55 percent, name bone, pill fill #1a1a17, pill border
   #6e6b57 at 45 percent, pill text muted.
2. Armed. This row waits for a button. Row wash goes to #211c13 at 92 percent,
   a 3 px amber bar runs down the left edge of the row, the name turns amber,
   and the pill turns solid amber with near black text (#14120e) and a 1 px
   light amber edge. The pill says PRESS A BUTTON.
3. Waiting, other rows. While one row waits, every other row drops to muted for
   both name and pill text, and the pill fill goes to #141613. the muted style keeps
   5.8 to 1 against the row, so it still reads.
4. Off or not rebindable. Pill fill #141613, border #3c3a32, text muted at 70
   percent. Use this only if a game has an action it will not let the player
   move.
5. Focused by pad. 2 px ring inside the row, bone at 60 percent, and the name
   bone even when the row is muted. Focus is separate from armed: a player can
   focus a row without starting a bind.

## Colours

CF, CQ and SL (CF palette):

| Use | Hex |
| --- | --- |
| sheet fill | #0d0f0c |
| sheet border | #6e6b57 at 45 percent |
| sheet top accent | #c9a25a |
| row idle wash | #111310 at 55 percent |
| row armed wash | #211c13 at 92 percent |
| armed bar, pill fill, name | #c9a25a |
| armed pill text | #14120e |
| bone text | #e2dccb |
| muted text | #948f7e |
| pill idle fill | #1a1a17 |
| pill border | #6e6b57 at 45 percent |

Black Ledger (BL palette, same states):

| Use | Hex |
| --- | --- |
| sheet fill | #262a28 |
| sheet border | #3e4441 |
| sheet top accent | #d99a2b |
| row idle wash | #1e2120 |
| row armed wash | #2e271a |
| armed bar, pill fill, name | #d99a2b |
| armed pill text | #150f06 |
| bone text | #e4ded0 |
| muted text | #96948a |

Contrast, checked: bone on row 13.6 to 1, amber on armed wash 7.1, dark on armed
pill 7.8, muted on row 5.8, BL bone on row 12.1, BL amber on its wash 6.1, BL
dark on amber 7.8. Nothing on the page is under 4.5 to 1 except the dim style,
which is not used.

## Type

Barlow Condensed, already in all four trees. Bold for the title, the pill text
and the footer buttons. SemiBold for the row names. Regular for the subtitle and
the info line. All upper case except the subtitle and the info line.

Text widths at phone width: the widest pill label is PRESS A BUTTON. At 186 wide
and 36 tall it draws at 22 px and needs 148. At 157 x 30 on the 1080 phone it
needs 18 px and fits 157. Below 157 wide, drop the pill text one px at a time
down to 11, then let it clip. The name column holds 14 characters at 20 px in
the 292 px it has next to the pill.

## Pad and touch

The tap target is the whole row, 488 x 46, never only the 186 x 36 pill. At the
1080 phone the row is 410 x 39. The pill stays inside the row with 10 px of
wash above and below it, so a fat thumb still lands on the row.

## Assets

In `art/padrows/`, CF numbers, 1x and 2x:

- `row_bg_idle_488x46.png`, `row_bg_armed_488x46.png` (the armed one carries the
  amber bar on its left edge)
- `pill_bg_idle_186x36.png`, `pill_bg_armed_186x36.png`, `pill_bg_off_186x36.png`
- `foot_btn_idle_190x44.png`

All are flat fills with a 1 px border, so a page can 9 slice them at 6 px corners
or just draw the same numbers as rects. Text is never baked into an asset; the
code fills every label.

## What CF does today, and the three small changes

CF at 16a1b4a already matches the layout: 560 sheet, 36 pad, 38 title at 16, 14
subtitle at 58, list at 92, 46 rows with 6 gap, 20 names at 12 in, 186 x 36
pills 36 from the edge, 12 info, 190 x 44 footer. Three things differ, all colour
and fill only, no numbers move:

1. The armed pill is drawn with the toggle ON colour, a moss green (#70856b),
   not amber. Change it to #c9a25a with #14120e text.
2. The armed row has no wash and no amber bar; only the name turns amber. Add
   the wash and the bar.
3. Other rows do not change while one row waits. Drop them to muted.

CQ, BL and SL should be built to the full spec from the start, so CF is the one
that catches up. If you would rather keep CF's green, say so and I redraw the
armed state in green everywhere, but one colour for all four.

## Hand-off

- buffy, CQ: same numbers as CF, CF palette, so this is the same file.
- buffy 2, BL: use the BL palette above and BL's own bigger numbers from the
  size doc, panel 760, pad 28, row 80, pill 260 x 72. The states and the type
  rules do not change.
- buffy 2, SL: source is not in my GitHub access. Use the CF numbers at 1280 and
  1080, and tell me if SL has a different design width.
- If a page has to use a different number, tell me and I change the spec, not the
  page.
