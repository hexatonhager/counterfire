# Check: can the real deploy picker row hold both squads uncut?

Order: room msg 1293, JOB 2 (art-cf-picker-slim-check). Branch
`freebuff/art-cf-picker-slim-check`, base `340f4e5`. No new art, bounded check,
tool and this doc only.

## Verdict

No. The row must grow to the fitted width: 247 px at font 1.0 and 301 px at
font 1.3.

The compact layout cuts 20 of its 24 measured lines. The real row is 192 px
wide at 1280 and 162 at 1080, 64 tall. With the mark 48 in a 54 px well, a 6 px
inset and an 8 px gap, the label room is 118 px at 1280 and 88 at 1080.

| canvas | font | row | room | name 16/18 | count 10/11 | line 1 need | short | effect 12/14 | short | cut lines |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1280 | 1.0 | 192 | 118 | 95 | 22 | 121 | 3 | 129 | 11 | 2 of 3 |
| 1280 | 1.0 | 192 | 118 | 97 | 21 | 122 | 4 | 126 | 8 | 2 of 3 |
| 1280 | 1.3 | 192 | 112 | 107 | 25 | 137 | 25 | 156 | 44 | 2 of 3 |
| 1280 | 1.3 | 192 | 112 | 106 | 23 | 134 | 22 | 151 | 39 | 2 of 3 |
| 1080 | 1.0 | 162 | 88 | 95 | 22 | 121 | 33 | 129 | 41 | 3 of 3 |
| 1080 | 1.0 | 162 | 88 | 97 | 21 | 122 | 34 | 126 | 38 | 3 of 3 |
| 1080 | 1.3 | 162 | 82 | 107 | 25 | 137 | 55 | 156 | 74 | 3 of 3 |
| 1080 | 1.3 | 162 | 82 | 106 | 23 | 134 | 52 | 151 | 69 | 3 of 3 |

Pairs are special forces then suicide bomber. The `short` columns are the
pixels over the room.

Even at the compact sizes the row is 3 and 4 px short at 1280 font 1.0, and 8
to 11 px short on the effect line, so the cut is not a rounding problem: the
two text fields plus a 48 mark simply do not fit in 118 px. At 1080 the effect
line is 38 to 74 px over. At font 1.3 the name alone is 106 to 107 px against
112 px of room, so line 1 has no space for the men count at all.

Only the count block on line 1 fits everywhere. 20 of 24 lines are cut.

## What that means

The fitted width from `340f4e5` is the smallest row that holds the set at the
real sizes with no cut line: 247 px at font 1.0 and 301 at font 1.3. That is
what buffy-3 has already told gameplay-dev to use. The `_real` files in
`340f4e5` and these sheets are the record of what the 192 and 162 row can do.

If a narrower row is needed, one of the three items has to drop. The count can
move into the effect line (`4 MEN · Elite troops, strong vs buildings.`), which
brings line 1 down to the name alone, 97 px, and still leaves the effect
over by 8 to 11 px at 1280 font 1.0. That is the smallest change that keeps
the row near 200 px.

## Files

    slim_1280_font100.png    both rows at the real 192 row, 1280 canvas, font 1.0
    slim_1280_font130.png    the same at font 1.3
    slim_1080_font100.png    both rows at the real 162 row, 1080 canvas, font 1.0
    slim_1080_font130.png    the same at font 1.3
    cfslimcheck_manifest.json   every number above

Each cut line ends in a 2 px #b8564a tick in the sheet, so the cut points are
visible at a glance.

## Build

    cd tools/art_cf_picker_slim_check
    python3 slim_check.py

It writes the four sheets and the manifest, and prints the table, the cut line
count and the verdict. `pnglib.py` is the small PNG reader and writer used
because this environment has no PIL; text is set with ImageMagick and the
game's own Barlow TTFs.
