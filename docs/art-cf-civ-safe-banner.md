# Art: Counterfire mission-safe banner for civilians kept

Order: room msg 1293, JOB 1 (art-cf-civ-safe-banner). Branch
`freebuff/art-cf-civ-safe-banner`, base `bddd7a0` (so the fail plate and its
marks are in the tree; same base e5e8f6f through 70e240a). Art, tool and this
doc only: no UI, sim or scene code.

## What it is

The win-side partner of the fail plate `bddd7a0`: the end panel that shows when
a mission ends and the civilians were kept. One plate in the same family and
size rules, a quiet green-amber edge, and no red anywhere.

| line | text, all kept | text, some kept | font | colour |
| --- | --- | --- | --- | --- |
| title | NO CIVILIANS LOST | CIVILIANS KEPT | BarlowCondensed-Bold 26 at 1.0, 34 at 1.3 | bone #f2ebd6 |
| live line | 10 SAVED OF 10 ALLOWED | 7 SAVED OF 10 ALLOWED | BarlowCondensed-Regular 15 at 1.0, 20 at 1.3 | #8aa37a good green |

The 10 and 7 are sample numbers: the code draws the live saved count and the
limit in the same row.

Edge: `(150, 161, 115)` quiet green-amber, 2 px on all four sides, no red
anywhere in the file. Plate fill `Color(0.05, 0.062, 0.08, 0.965)` over the
tiles, the same as the fail plate. The mark is the live `civilian` mark from
`68adeb7`, 48 or 32, in a well of its size plus 4 px padding, on a
slightly green-dark well `(14, 16, 12)`.

## Same geometry as the fail plate

The plate is built from the fail plate's numbers, so it is the same size and
the live line lands in the same band. That is what lets the code repaint the
live line in the measured place.

| canvas | font | mark | plate | title px | line px | repaint band x, y, w, h |
| --- | --- | --- | --- | --- | --- | --- |
| 1280 | 1.0 | 48 | 880x98 | 26 | 15 | 20, 59, 840, 19 |
| 1280 | 1.0 | 32 | 880x98 | 26 | 15 | 20, 59, 840, 19 |
| 1080 | 1.3 | 48 | 880x127 | 34 | 20 | 26, 76, 828, 25 |
| 1080 | 1.3 | 32 | 880x127 | 34 | 20 | 26, 76, 828, 25 |

The band is the full inner width at the live line, not just the text, so a
repaint can cover the sample numbers whatever their length.

## States

1. All kept, 0 lost: title `NO CIVILIANS LOST`, live line `10 SAVED OF 10
   ALLOWED`. The default file.
2. Some kept under the limit: title `CIVILIANS KEPT`, live line `7 SAVED OF 10
   ALLOWED`. The `_somekept` files.
3. A short mission with no civilians in it: no plate. This state has no file
   on purpose. The escape / fail plate logic should not draw anything when the
   mission has no civilians, the same way the civilian chip draws nothing in a
   battle with no civilians.

## Numbers

| canvas | font | state | title w | line w | room (widest line) | plate |
| --- | --- | --- | --- | --- | --- | --- |
| 1280 | 1.0 | all kept | 175 | 127 | 175 | 880x98 |
| 1280 | 1.0 | some kept | 146 | 121 | 146 | 880x98 |
| 1080 | 1.3 | all kept | 228 | 168 | 228 | 880x127 |
| 1080 | 1.3 | some kept | 191 | 161 | 161 | 880x127 |

Both rows sit well inside the 880 plate on both canvases.

## Contrast

The plate colour over the average tile, so the composite the player sees:

| element | colour | on sand | on asphalt |
| --- | --- | --- | --- |
| title | #f2ebd6 | 15.26 | 15.77 |
| live line | #8aa37a | 6.58 | 6.80 |
| edge | (150, 161, 115) | 6.10 | 6.30 |
| plate against the tile | dark plate | 8.27 | 1.79 |

The live line clears 4.5:1 on both grounds, and so does the green-amber edge
against the plate.

## Read apart at 18 px

Rendered at 18 px text height, the three titles are distinct in word and shape:

| state | text | width at 18 px |
| --- | --- | --- |
| fail plate | MISSION FAILED | 103 |
| all kept | NO CIVILIANS LOST | 123 |
| some kept | CIVILIANS KEPT | 101 |

The two states differ in width by 22 px at 18 px, so they read apart on the
smallest phone screen. The fail plate also carries the red edge and red line,
which the safe plate has nowhere.

## Files

    safebanner_1280_font100.png            all kept, 880x98, mark 48
    safebanner_1280_font100_somekept_m48.png   some kept, 880x98, mark 48
    safebanner_1280_font100_allkept_m32.png    all kept, mark 32
    safebanner_1280_font100_somekept_m32.png   some kept, mark 32
    safebanner_1080_font130.png            all kept, 880x127, mark 48
    safebanner_1080_font130_somekept_m48.png   some kept, 880x127, mark 48
    safebanner_1080_font130_allkept_m32.png    all kept, mark 32
    safebanner_1080_font130_somekept_m32.png   some kept, mark 32
    tools/art_cf_civ_safe_banner/previews/preview_sand_1280_font100.png and _somekept.png   over the real sand at 1280x720
    tools/art_cf_civ_safe_banner/previews/preview_sand_1080_font130.png and _somekept.png   over the real sand at 1080x608
    read_apart_18px.png                     fail, all kept and some kept titles at 18 px
    marks/                                  the live civilian mark copied from 68adeb7
    cfcivsafebanner_manifest.json           every number above, with the repaint band

## Build

    cd tools/art_cf_civ_safe_banner
    python3 gen_safe.py

Writes the eight plates, the previews, the read-apart sheet and the manifest,
and prints the table and the contrast, with `failures: none` when every colour
clears its line. `pnglib.py` is the small PNG reader and writer used because
this environment has no PIL; text is set with ImageMagick and the game's own
Barlow TTFs.

## Wiring

Show the plate when a mission ends and the civilian loss limit was not
reached, and hide it when the mission has no civilians. Title 26 at 1280 and 34
at 1080, live line 15 and 20 in #8aa37a, plate 880 wide, mark 32 on phones and
48 on tablets, edge 2 px. Repaint the band above and draw the real saved count
and limit there.

When `68adeb7` lands on main, delete `art/cfcivsafebanner/marks/` and read the
mark from `art/cfcivilmarker/` instead.

## The name set

The hook that landed as `cf-civ-safe-banner-hook` (80cebe0) reads one name per
canvas and font, and falls back to the drawn plate. All ten names exist:

    safebanner_1280_font100.png                 all kept, mark 48 (default)
    safebanner_1280_font100_allkept_m48.png     same bytes as the default
    safebanner_1280_font100_somekept_m48.png
    safebanner_1280_font100_allkept_m32.png
    safebanner_1280_font100_somekept_m32.png
    safebanner_1080_font130.png                 all kept, mark 48 (default)
    safebanner_1080_font130_allkept_m48.png     same bytes as the default
    safebanner_1080_font130_somekept_m48.png
    safebanner_1080_font130_allkept_m32.png
    safebanner_1080_font130_somekept_m32.png

Geometry is unchanged: 880x98 at font 1.0 and 880x127 at 1.3, the live line box
at 362,63,224x11 and 329,82,297x16, the same repaint band. `gen_safe.py` writes
the `_allkept_m48` name as well as the default, so a rebuild keeps the whole set.
