# Counterfire squad marks and picker rows at 1080x608

Job: re-check the special forces and suicide bomber marks and the picker row
sheets at 1080x608, plus a 1558x720 pass, with the same 4 px rule as the rail
art. Nothing is redrawn: the accepted 49fa617 marks and the accepted row look
are measured against the real row geometry at both canvases.

## Row geometry

| canvas | rows in list | card | font | pick bar | edge | card to detail |
|---|---|---|---|---|---|---|
| 1080x608 | 7 | 496.8 x 44.3 | 1.3 | 4 px | 1 px | 18 px |
| 1558x720 | 5 | 640.0 x 64.0 | 1.0 | 4 px | 1 px | 18 px |

Card width and height come from `loadout_layout` in `ui/game_ui.gd`. The 4 px
amber pick bar and the 1 px edge `#6e6b57` are the same rule as
`art/cfpickerrail1280`: 4 px, full height, inside the card edge.

## Measure rule

Every number is computed as `loadout_row_measure` does it: text starts at
14 + mark inset, room is card width minus 28 minus the inset, then title, name,
effect and count are fit down to their floors (10 / 12 / 8 / 8). Text widths are
label widths from the game's own Barlow TTFs. Heights use 1.1 x the point size,
as `font.get_height` does.

## 1080x608, font 1.3, slim mark 32 in a 38 well

Room 430.8 px. All three lines fit wide: worst margin is 286.8 px on the title.

| row | title | option | effect | count |
|---|---|---|---|---|
| special forces | 18 px, 103 px | 12 px, 73 px | 8 px, 84 px | 14 px, 31 px |
| suicide bomber | 18 px, 105 px | 12 px, 40 px | 8 px, 81 px | 14 px, 29 px |

Height is the problem. At the floors the block is title 19.8 + gap 2 + option
13.2 + gap 1 + effect 8.8 = 45.0 px, and a 44.3 px row has 36.3 px for the
block, so the block needs a 53 px row. Today the effect line runs about 5 px
below the card edge and the edge cuts it.

With the 48 mark in a 54 well it is worse: the well is taller than the row, so
the mark spills 5 px above and 5 px below it.

**Two fixes, either works:**

1. Grow the 1080 picker row from 44.3 to 53 px. Seven rows then need
   7 x 53 + 6 x 6 = 407 px against 346 px of list, so the list scrolls by one
   row. The rail already handles that.
2. Keep 44.3 px and draw two lines at 1080: name and count on line 1, option on
   line 2 at 12 px. That block is 19.8 + 2 + 13.2 = 35.0 px, inside 36.3.

`rows_1080x608_font130_row53_m32.png` shows fix 1 with both marks inside the
card and the effect line inside the edge.

## 1558x720, font 1.0

Room 558 px with the 48 mark, 574 px with the slim mark. Every line fits with
436 px or more to spare. Block 56.0 px of 56.0 px room, so it sits exact: the
effect line touches the 4 px bottom inset and nothing spills.

| row | title | option | effect | count |
|---|---|---|---|---|
| special forces | 14 px, 80 px | 20 px, 118 px | 11 px, 122 px | 11 px, 25 px |
| suicide bomber | 14 px, 81 px | 20 px, 66 px | 11 px, 118 px | 11 px, 23 px |

## Marks

Marks are the accepted 49fa617 set at 48 and the slim 32. In the 1080 row the
32 mark is the only one that fits (38 well in a 44.3 row). In the 1558 row both
work; the 48 mark reads better at 64 px tall.

Contrast on the selected row `#141c24`: name 14.44:1, count 7.20:1, effect
5.31:1.

## Files

    art/cfsquadbadges1080/rows_1080x608_font130_m48.png    the real 44.3 row, 48 mark
    art/cfsquadbadges1080/rows_1080x608_font130_m32.png    the real 44.3 row, slim mark
    art/cfsquadbadges1080/rows_1080x608_font130_row53_m32.png  the same row grown to 53
    art/cfsquadbadges1080/rows_1558x720_font100_m48.png    1558 pass, 48 mark
    art/cfsquadbadges1080/rows_1558x720_font100_m32.png    1558 pass, slim mark
    art/cfsquadbadges1080/contact_squad_badges_1080_1558.png  all five
    art/cfsquadbadges1080/cfsquadbadges1080_manifest.json  every size, width and margin

The mark copies `art/cfsquadsheet` (49fa617) and `art/cfsquadmarks` (5fd4bdd)
are here only so the branch builds alone. Delete them when those land.

## Build

    cd tools/art_cf_squad_badges_1080
    python3 gen_badgespy.py
