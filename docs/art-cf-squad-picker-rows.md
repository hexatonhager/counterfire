# Art: Counterfire squad rows in the in-battle picker

Order: room msg 1277, JOB 1 (art-cf-squad-picker-rows). Branch
`freebuff/art-cf-squad-picker-rows`. Art, tools and this doc only: no UI, sim
or scene code is touched.

Base: `e5e8f6f` (same base as the last two jobs). Marks: the accepted `49fa617`
set in `art/cfsquadsheet/marks/`, mark 48.

## The finding first

The real in-battle picker row is too narrow for the full set.

`slim_left_width` gives the picker column 192 px at 1280 and 162 px at 1080 on
desktop (the phone picker is 220). The row is 64 tall. With the mark 48 in a
54 px well at 6 px inset and an 8 px gap, the label room left is 118 px at 1280
and 88 at 1080. The full set at the real card sizes (name 23, men count 13 on
the same line, effect 11 underneath) needs:

| font | name 23 | count 13 | line 1 need | effect 11 | row width needed | real row 1280 | real row 1080 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1.0 | 137 | 30 | 173 | 150 | 247 | 192 (55 short) | 162 (85 short) |
| 1.3 | 176 | 37 | 219 | 177 | 301 | 192 (109 short) | 162 (139 short) |

At the real row width the name must shrink to 13 px at 1280 font 1.0 and 16 px
at font 1.3, and the effect line is still cut on three of the four cases. At
1080 with font 1.3 the row cannot hold the name and the count together at any
size above 11.

So the files come in two sets:

- `picker_<canvas>_font<scale>.png` is the row at the smallest width that holds
  the full set at the real card sizes: 247 at font 1.0, 301 at font 1.3. Same
  real row colours, the real 64 height, the real 6 px inset, the real amber
  left bar on the selected row, the real header line `YOUR FORCE · TAP TO PICK`.
- `picker_<canvas>_font<scale>_real.png` is the same content forced into the
  real 192 (1280) and 162 (1080) row, for comparison. It shows the squeeze.

The phone picker at 220 clears the 1.0 case and not the 1.3 case. If the row
stays 192, the effect line has to go, or the name has to drop to 13 px at 1280
and the count moves to the effect line.

## The rows

| row | mark | name | count | effect |
| --- | --- | --- | --- | --- |
| special_forces | 48, two chevrons | SPECIAL FORCES | 4 MEN | Elite troops, strong vs buildings. |
| suicide_bomber | 48, pack and fuse | SUICIDE BOMBER | 1 MAN | One-shot charge, armour blast. |

Layout: mark in a 54 px well at 6 px inset, text 8 px later, name in
BarlowCondensed-Bold on line 1, men count right aligned on line 1 in amber
SemiBold, effect in BarlowCondensed-Regular on line 2. Row fill is the real
`Color(0.045, 0.065, 0.085, 0.92)` and selected `Color(0.08, 0.11, 0.14, 0.95)`,
border the real `COL_BORDER`.

## Numbers at the fitted width

| canvas | font | row w | room | name px | name w | count w | room left on line 1 | effect px | effect w | room left on line 2 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1280 | 1.0 | 247 | 173 | 23 | 137 / 136 | 30 / 28 | 6 / 9 | 12 | 129 / 126 | 44 / 47 |
| 1280 | 1.3 | 301 | 221 | 30 | 176 / 174 | 37 / 35 | 8 / 12 | 16 | 177 / 173 | 44 / 48 |
| 1080 | 1.0 | 247 | 173 | 23 | 137 / 136 | 30 / 28 | 6 / 9 | 12 | 129 / 126 | 44 / 47 |
| 1080 | 1.3 | 301 | 221 | 30 | 176 / 174 | 37 / 35 | 8 / 12 | 16 | 177 / 173 | 44 / 48 |

Pairs are special forces / suicide bomber. The tightest line is line 1 at
1280 font 1.0: 173 of 173 used, 6 left after the count. The effect uses 129 of
173, the most of the effects.

## Contrast on the real row colour

| text | colour | on the selected row (0.08, 0.11, 0.14) | on a plain row (0.045, 0.065, 0.085) |
| --- | --- | --- | --- |
| name | #f2ebd6 | 14.44 | 15.43 |
| men count | #c9a25a amber | 7.20 | 7.69 |
| effect | #948f7e muted | 5.31 | 5.67 |

All three clear 4.5:1 on both row colours. The muted effect line is the
weakest at 5.31 on the selected row.

## Files

    picker_1280_font100.png        fitted row 247x64, 1280 canvas, font 1.0
    picker_1280_font130.png        fitted row 301x64, 1280 canvas, font 1.3
    picker_1080_font100.png        fitted row 247x64, 1080 canvas, font 1.0
    picker_1080_font130.png        fitted row 301x64, 1080 canvas, font 1.3
    picker_1280_font100_real.png   the same in the real 192 row
    picker_1280_font130_real.png   the same in the real 192 row
    picker_1080_font100_real.png   the same in the real 162 row
    picker_1080_font130_real.png   the same in the real 162 row
    cfsquadpicker_manifest.json    every number above

## Build

    cd tools/art_cf_squad_picker
    python3 gen_picker.py

Writes the eight PNG and the manifest and prints the table. `pnglib.py` is the
small PNG reader and writer used because this environment has no PIL; text is
set with ImageMagick and the game's own Barlow TTFs.

## Wiring

If the picker row is widened to 247 at 1280 (about 13 percent of the screen,
still well under the 286 right panel), draw the mark at 48, then the name 23,
count 13 amber, effect 11 muted as in the fitted files. Mark 48 on tablets,
32 on phones. If the row stays at 192, use the `_real` files as the record of
what fits there.
