# Art: Counterfire civilian marker

Order: room msg 1244, job 2 (art-cf-civil-marker). Branch
freebuff/art-cf-civil-marker off Counterfire main 70e240a. Art and tools only.

## Why a person

The tactical map already uses a filled circle for a friendly, a diamond for the
enemy, a ring for an objective or an extraction, a cross in a circle for a
casualty and a dashed ring for a waypoint. None of them is a person. A single
person reads as civilian at a glance, takes nothing from the markers in play,
and keeps its meaning at 16 px.

`hostage_vip` already draws two figures in a blue ring, so it stays its own
marker: two figures plus a ring against one figure with none.

## Two inks, and why

The map is drawn over sand (#c4ad85) and over asphalt (#3c403e). No single tone
clears 4.5:1 on both: a dark tone holds sand and vanishes on asphalt, a light
tone does the reverse. So each file carries two inks, a body and a keyline, and
the keyline is the one that sits against the ground.

| state | body | keyline | body on sand | body on asphalt | keyline on sand | keyline on asphalt |
| --- | --- | --- | --- | --- | --- | --- |
| live | #f4f7f9 | #14181a | 2.02 | **9.78** | **8.22** | 1.70 |
| lost | #7a1a13 | #f4f7f9 | **4.87** | 1.01 | 2.02 | **9.78** |

Bold is 4.5:1 or more. So the live mark is carried on sand by its dark keyline
and on asphalt by its light body, and the lost mark turns the pair round: a dark
red body carried by sand, a light keyline carried by asphalt. The two states
never read the same, on either ground.

The check in the tool confirms that no body pixel ever touches the ground: the
keyline always sits between the body and the terrain, so the body edge is never
the edge of the mark.

## Files

Six PNG, two inks each plus clear, alpha 0 or 255 only, no dither, no soft
pixels. Each size is drawn on its own grid, so 16 is a chunky master and not a
downscale.

| state | 48 | 32 | 16 |
| --- | --- | --- | --- |
| live | civilian_48.png | civilian_32.png | civilian_16.png |
| lost | civilian_lost_48.png | civilian_lost_32.png | civilian_lost_16.png |

| state | size | ink box | keyline | margin |
| --- | --- | --- | --- | --- |
| live | 48 | 30x40 | 2 px | 1 px |
| live | 32 | 20x27 | 2 px | 2 px |
| live | 16 | 12x13 | 1 px | 1 px |
| lost | 48 | 30x40 | 2 px | 1 px |
| lost | 32 | 20x27 | 2 px | 2 px |
| lost | 16 | 12x13 | 1 px | 1 px |

The lost mark cuts the head clear of the body: two clear pixels at 48 and 32,
one at 16, so the same shape says "gone" and not only "red".

## Previews

    previews/contact-sheet_1to1_sand.png      all six at 1:1 on sand, plus a 6x zoom
    previews/contact-sheet_1to1_asphalt.png   the same on asphalt
    previews/map-row_1to1.png                 the marks placed over the real sand and asphalt tiles, plus a 3x zoom

## Build

    cd tools/art_cf_civil_marker
    python3 gen_civil.py

The run checks every file: no soft pixels, exactly two inks, no body pixel on
the ground, a clear margin, and it prints `failures: none` when the set is
clean. art/cfcivilmarker/cfcivilmarker_manifest.json holds the numbers per file.
