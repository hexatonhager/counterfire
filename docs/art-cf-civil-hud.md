# Art: Counterfire civilian chip in the mission HUD

Order: room msg 1254, JOB 2 (art-cf-civil-hud). Branch
`freebuff/art-cf-civil-hud`. Art, tools and this doc only: no gameplay or UI
code is touched by this branch.

The civilian rule needs to be visible while you play. This is a small chip in
the top bar of the mission HUD: the civilian mark at 32 in front, the count in
words behind it, `CIVILIANS 6`.

## Where it goes

The top bar from `_draw_hud` in `ui/game_ui.gd` holds the emblem, the title
`COUNTERFIRE` at x 48, the objective line at x 178, then the MAP button
(`Rect2(w - 196, 3, 90, 44)`) and the MENU button (`Rect2(w - 100, 3, 92, 44)`).

The chip is right aligned in that row, 12 px left of the MAP button, and
centred in the 50 px bar. Nothing else moves, and nothing is pushed.

| row | chip | chip size | chip x | objective ends | MAP x | free before chip | free before MAP |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1280, font 1.0, `MISSION · CLEAR THE BLOCK · HOSTILES 12 · 03:45` | live | 119x40 | 953 | 469 | 1084 | 484 | 12 |
| 1280, font 1.0, worst case `ATTACK · CAPTURE · 02:30 · OBJECTIVES 1/3` | live | 119x40 | 953 | 437 | 1084 | 516 | 12 |
| 1080, font 1.3, `MISSION · CLEAR THE BLOCK · HOSTILES 12 · 03:45` | live | 146x42 | 726 | 566 | 884 | 160 | 12 |
| 1080, font 1.3, worst case `ATTACK · CAPTURE · 02:30 · OBJECTIVES 1/3` | live | 146x42 | 726 | 526 | 884 | 200 | 12 |

At 1080 the bar is 50 px tall and the chip is 42, so it sits at y 4 with 4 px
above and below. The tightest free gap to the objective text is 160 px, and the
gap to MAP stays 12 px at both widths.

The objective text in these rows is set in BarlowCondensed-SemiBold from
`assets/fonts/`, the same file `CFTheme` loads, so the widths above are the
game widths and not a guess.

## The chip

- Plate: `COL_PANEL_SOFT` fill over the bar, 1 px `COL_BORDER` edge, no text
  outline. Height 40 at font 1.0, 42 at font 1.3.
- Mark: `civilian_32.png` at 32 px, 10 px from the left edge at 1.0 and 13 px
  at 1.3, centred vertically. The plain mark, no ring.
- Text: `BarlowCondensed-SemiBold`, 15 px at font 1.0 and 20 px at 1.3, 6 px
  right of the mark at 1.0 and 8 px at 1.3, 10 px to the right edge at 1.0 and
  13 px at 1.3. One string: `CIVILIANS 6`.
- Width comes from the string: 119 px at 1.0, 146 px at 1.3. A two digit count
  adds about 7 px at 1.0 and 9 px at 1.3, so leave 12 px of slack before MAP.

## Three states

| state | mark | text | text colour | edge | contrast on the bar |
| --- | --- | --- | --- | --- | --- |
| live | civilian_32.png | CIVILIANS 6 | #e2dccb (`COL_TEXT`) | #6e6b57 at 150 | 14.23 |
| lost | civilian_lost_32.png | CIVILIANS 5 | #c96a5c | #c96a5c, full | 5.29 |
| zero | civilian_32.png | CIVILIANS 0 | #948f7e (`COL_MUTED`) | #6e6b57 at 150 | 6.02 |

- A civilian death drops the count by one and turns the chip to the lost pair
  for 4 s: the lost mark (red body, light key), red text and a red edge. The
  mark changes shape at the same time as the colour, the same way the map lost
  mark does, so the state is never colour alone.
- At 0 the chip stays in place with the muted count, so the player can see the
  rule fail without a new element appearing.
- All three colours clear 4.5:1 on the bar at 245 alpha over the field. The
  bar colour used for the check is #090d11.

## Files

    art/cfcivilhud/chip_live_100.png     119x40   font 1.0, CIVILIANS 6
    art/cfcivilhud/chip_live_130.png     146x42   font 1.3, CIVILIANS 6
    art/cfcivilhud/chip_lost_100.png     119x40   font 1.0, CIVILIANS 5
    art/cfcivilhud/chip_lost_130.png     146x42   font 1.3, CIVILIANS 5
    art/cfcivilhud/chip_zero_100.png     120x40   font 1.0, CIVILIANS 0
    art/cfcivilhud/chip_zero_130.png     146x42   font 1.3, CIVILIANS 0
    art/cfcivilhud/civilian_32.png               copy, see below
    art/cfcivilhud/civilian_lost_32.png          copy, see below
    art/cfcivilhud/cfcivilhud_manifest.json      sizes, colours and contrast

`civilian_32.png` and `civilian_lost_32.png` are copies of the accepted files
from `art/cfcivilmarker` (commit 68adeb7, in the merge queue behind the part 10
head). They are here so the sheets and the chip stills rebuild on this branch
alone. Delete the two copies when 68adeb7 has landed, and point the tool at
`art/cfcivilmarker` instead.

## Previews

    tools/art_cf_civil_hud/previews/hud_row_1280_font100_live.png
    tools/art_cf_civil_hud/previews/hud_row_1280_font100_lost.png
    tools/art_cf_civil_hud/previews/hud_row_1280_font100_zero.png
    tools/art_cf_civil_hud/previews/hud_row_1280_font100_longest.png
    tools/art_cf_civil_hud/previews/hud_row_1080_font130_live.png
    tools/art_cf_civil_hud/previews/hud_row_1080_font130_lost.png
    tools/art_cf_civil_hud/previews/hud_row_1080_font130_zero.png
    tools/art_cf_civil_hud/previews/hud_row_1080_font130_longest.png
    tools/art_cf_civil_hud/previews/chip_sizes_1to1.png

The row previews are the real top bar: the bar, its amber line, the emblem slot,
`COUNTERFIRE`, the objective line at the size `_draw_hud` picks for that width,
the MAP and MENU buttons on their real rects, and the chip in place. The
`longest` rows use the longest objective string the game can build
(`ATTACK · CAPTURE · … · OBJECTIVES 1/3`).

## Build

    cd tools/art_cf_civil_hud
    python3 gen_hud.py

Needs ImageMagick `convert` for the text, set from the game's own Barlow TTFs.
The run writes the six chip stills, the eight row previews and the size sheet,
and prints the layout table with the free gaps plus `failures: none`.

## Wiring

Draw the chip in `_draw_hud` right before the MAP button:

    var chip_w: float = 10.0 + 32.0 + 6.0 + CFTheme.text_w(CFTheme.F_COND_SEMI, "CIVILIANS %d" % n, 15) + 10.0
    var chip_r: Rect2 = Rect2(w - 196.0 - 12.0 - chip_w, (50.0 - 40.0) * 0.5, chip_w, 40.0)

then the plate, the 32 mark at `chip_r.position + Vector2(10, 4)` and the text.
Multiply the pads and the text size by the same 1.3 factor the rest of the HUD
uses on a 1080 canvas. Take the count from the living civilians in the world
counts; the lost state lasts the 4 s after the count drops.
