# Art: Counterfire civilian count chip in the real top bar

Order: room msg 1277, JOB 2 (art-cf-civ-chip-in-bar). Branch
`freebuff/art-cf-civ-chip-in-bar`. Art, tools and this doc only: no UI, sim or
scene code is touched.

Base: `e5e8f6f`. Marks are read from `art/cfcivilhud` on that base, which is
the accepted `civilian_32.png` and `civilian_lost_32.png`.

## What it is

The civilian count chip placed in the real top bar, to the right of the
objective line, with its right edge 12 px left of MAP. Sizes are the ones
gameplay-dev built: 119x40 at font 1.0 and 146x42 at font 1.3, mark 32 then one
string `CIVILIANS n`.

| state | edge | mark | text colour | when |
| --- | --- | --- | --- | --- |
| live | quiet border (110, 107, 87, 150) | civilian | #e2dccb | normal |
| lost | full #c96a5c border | civilian_lost | #c96a5c | 4 s after a death |
| zero | quiet border | civilian | #948f7e muted | 0 alive |

The bar is the real one from `_draw_hud`: 50 px tall, fill `Color(0.09, 0.13,
0.17, 0.96)` which is (9, 13, 17), an amber hairline at its foot, the emblem
slot at (8, 7, 36, 36), COUNTERFIRE at x 48 in Condensed Bold 24, the objective
line at x 178 (font 16 if its width is 430 or more, else 13), MAP at
(w - 196, 3, 90, 44) and MENU at (w - 100, 3, 92, 44). At 1080 the font scale
is 1.3 and the objective line is drawn at font 13 x 1.3.

## Chip box and placement

| canvas | font | state | chip | x | y | right edge | MAP left | gap to MAP | objective ends | gap to objective |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1280 | 1.0 | live | 119x40 | 953 | 5 | 1072 | 1084 | 12 | 469 | 484 |
| 1280 | 1.0 | lost | 119x40 | 953 | 5 | 1072 | 1084 | 12 | 469 | 484 |
| 1280 | 1.0 | zero | 120x40 | 952 | 5 | 1072 | 1084 | 12 | 469 | 483 |
| 1280 | 1.0 | longest objective | 119x40 | 953 | 5 | 1072 | 1084 | 12 | 437 | 516 |
| 1080 | 1.3 | live | 146x42 | 726 | 4 | 872 | 884 | 12 | 566 | 160 |
| 1080 | 1.3 | lost | 146x42 | 726 | 4 | 872 | 884 | 12 | 566 | 160 |
| 1080 | 1.3 | zero | 146x42 | 726 | 4 | 872 | 884 | 12 | 566 | 160 |
| 1080 | 1.3 | longest objective | 146x42 | 726 | 4 | 872 | 884 | 12 | 526 | 200 |

The right edge lands 12 px left of MAP in every case, which is the rule
gameplay-dev asked for. The chip never touches MAP. It never touches the
objective line either: the nearest case is 1080 at font 1.3 with the normal
objective, where the objective ends at 566 and the chip starts at 726, so 160
px of free bar. The zero chip is 1 px wider than live because the glyph `0` is
1 px wider than `6`; it grows to the left and the right edge stays at 1072.

## Text width

| canvas | font | text | width | markbox | total |
| --- | --- | --- | --- | --- | --- |
| 1280 | 1.0 | CIVILIANS 6 / 5 | 61 | 32 | 119 |
| 1280 | 1.0 | CIVILIANS 0 | 62 | 32 | 120 |
| 1080 | 1.3 | CIVILIANS 6 / 5 / 0 | 80 | 32 | 146 |

Plate padding is 10 px left and right at font 1.0 and 13 at font 1.3, with 6
and 8 between the mark and the text.

## Contrast on the real bar colour

The plate is `Color(0.062, 0.070, 0.058, 0.86)` over the bar, which composites
to (16, 18, 15). Measured against that plate, which is what the text sits on:

| state | colour | contrast |
| --- | --- | --- |
| live text | #e2dccb | 14.23 |
| lost text | #c96a5c | 5.29 |
| zero text | #948f7e | 6.02 |
| lost border | #c96a5c | 5.29 |

The lost state clears 4.5:1, so the red stays readable on the dark plate. All
three states pass.

## Files

    civchip_live_1280.png            the chip still, 119x40, live
    civchip_lost_1280.png            the chip still, 119x40, lost
    civchip_zero_1280.png            the chip still, 120x40, zero
    civchip_live_1080.png            the chip still at font 1.3, 146x42
    civchip_lost_1080.png            the same, lost
    civchip_zero_1080.png            the same, zero
    civbar_live_1280.png             the real 1280 bar with the chip in place
    civbar_lost_1280.png             the same, lost
    civbar_zero_1280.png             the same, zero
    civbar_live_1080.png             the real 1080 bar at font 1.3
    civbar_lost_1080.png             the same, lost
    civbar_zero_1080.png             the same, zero
    civbar_longest_1280.png          the 1280 bar with the longest objective line
    civbar_longest_1080.png          the 1080 bar with the longest objective line
    civchip_sizes_1to1.png           all six chip stills at 1:1 on the bar colour
    cfcivchipbar_manifest.json       every number above

## Build

    cd tools/art_cf_civ_chip_bar
    python3 gen_chip_bar.py

Writes the stills, the bar rows and the manifest, and prints the placement and
contrast check. It prints `failures: none` when every gap is at least 12 px to
the objective and 8 px to MAP and every colour clears 4.5:1. `pnglib.py` is the
small PNG reader and writer used because this environment has no PIL; text is
set with ImageMagick and the game's own Barlow TTFs.

## Wiring

Draw the plate and the text in the HUD, take only the mark from art. Live and
zero use `civilian_32.png`, lost uses `civilian_lost_32.png`. Right edge 12 px
left of MAP, 40 tall at font 1.0 and 42 at font 1.3, centred on the 50 px bar.
The chip takes the live civilian count from the sim every frame, and the lost
state holds for 4 s after a death, as gameplay-dev built it.
