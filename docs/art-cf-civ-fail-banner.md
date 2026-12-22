# Art: Counterfire mission-fail banner for too many civilians lost

Order: room msg 1264, JOB 2 (art-cf-civ-fail-banner). Branch
`freebuff/art-cf-civ-fail-banner`. Art, tools and this doc only: no UI, sim or
scene code is touched.

Base: `e5e8f6f` (the newest accepted branch). `68adeb7` and `096a1cd` are not
on Counterfire main; `096a1cd` is a Close Quarters branch. The civilian lost
mark is copied from `68adeb7` into `art/cfcivfailbanner/marks/`.

## What it is

The end-of-mission panel when the mission fails because too many civilians
died. It is one wide banner: a title in plain words, then the count lost and
the limit. A civilian lost mark sits at the left. It is drawn over the real
sand and the real asphalt tiles, at 1280 canvas font 1.0 and at 1080 canvas
font 1.3, with the mark at 48 and at 32.

| line | text | font | colour |
| --- | --- | --- | --- |
| title | MISSION FAILED | BarlowCondensed-Bold 26 at 1.0, 34 at 1.3 | bone #f2ebd6 |
| count | TOO MANY CIVILIANS DIED  ·  12 LOST, LIMIT 10 | BarlowCondensed-Regular 15 at 1.0, 20 at 1.3 | #c96a5c |

12 and 10 are sample numbers: the live count and the mission limit go in the
same line.

Red stays in the `#c96a5c` family used by the HUD lost chip: `#c96a5c` for the
count line and the 2 px border on all four sides. Plate fill is
`Color(0.05, 0.062, 0.08, 0.965)` over the tiles, the same dark family as the
pause panel. The mark is `civilian_lost` from `68adeb7` at 48 or 32, in a
square well of its size plus 4 px padding. Mark and text sit centred as a
group on the 880-wide plate.

## Sizes

| canvas | font | mark | banner | mark box | inner height | title px | count px |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1280 | 1.0 | 48 | 880x98 | 56 | 56 | 26 | 15 |
| 1280 | 1.0 | 32 | 880x98 | 40 | 56 | 26 | 15 |
| 1080 | 1.3 | 48 | 880x127 | 58 | 73 | 34 | 20 |
| 1080 | 1.3 | 32 | 880x127 | 40 | 73 | 34 | 20 |

## Fit

| canvas | title w | count w | widest line w | banner | room left |
| --- | --- | --- | --- | --- | --- |
| 1280 font 1.0 | 145 | 227 | 227 | 880 | 880 - 2 x 20 pad - 56 well - 14 gap - 227 = 543 |
| 1080 font 1.3 | 189 | 300 | 300 | 880 | 880 - 2 x 26 pad - 58 well - 18 gap - 300 = 452 |

Both lines sit well inside the plate on both canvases, at 48 and at 32.

## Contrast of every text line and the mark

Plate colour is the plate over the average tile, so the numbers are the
composite the player sees.

| element | colour | on sand | on asphalt |
| --- | --- | --- | --- |
| title MISSION FAILED | #f2ebd6 | 15.26 | 15.77 |
| count line | #c96a5c | 4.93 | 5.10 |
| mark body | #7a1a13 | 1.72 | 1.78 |
| mark keyline | #f4f7f9 | 16.89 | 17.46 |
| plate against the tile | dark plate | 8.27 | 1.79 |

The count line clears 4.5:1 on both grounds. The mark's dark red body sits on
a dark plate, so its light keyline is what carries it (16.89 on sand, 17.46 on
asphalt), the same pair swap as on the ground tiles in `68adeb7`. The plate
itself separates from the asphalt at 1.79:1 and from sand at 8.27:1, and the
red border adds the outline.

## Unique against the existing end screens

Checked against every end screen in `ui/game_ui.gd` on base `e5e8f6f`:

| screen | where | size and parts | how the fail banner differs |
| --- | --- | --- | --- |
| after-action report | `_draw_report`, line 2463 | 920x580 panel centred on a full-screen dim; VICTORY/DEFEAT chip top right, 3 stars, headline 34, dispatch line, two stat columns, building line | 880 wide and 98 or 127 tall in the upper third; no chip, no stars, no stats, no buttons; the only red-edged plate |
| transient banner | `_draw_banner`, line 2323 | auto width x 42 strip at y 56, one line of text 25, two 4 px side bars, fades in 0.45 s | about 100 tall, full border, a mark and two text lines, stays on screen until the player leaves |
| pause panel | `_draw_pause`, line 2335 | 470x468 panel centred; PAUSED 48, four buttons | no big centred word, no buttons, sits above the middle and spans 880 over the map |

No other result or fail screen exists in the base. The `VICTORY` and `DEFEAT`
chip exists only inside the after-action report.

## Files

    failbanner_1280_font100_m48.png    banner still, 880x98, mark 48
    failbanner_1280_font100_m32.png    banner still, 880x98, mark 32
    failbanner_1080_font130_m48.png    banner still, 880x127, mark 48
    failbanner_1080_font130_m32.png    banner still, 880x127, mark 32
    previews/preview_sand_1280_font100_m48.png      centred over tile_sand at 1280x720
    previews/preview_asphalt_1280_font100_m48.png   the same over tile_asphalt
    previews/preview_sand_1080_font130_m48.png      centred over tile_sand at 1080x608
    previews/preview_asphalt_1080_font130_m48.png   the same over tile_asphalt
    previews/*_m32.png                              the same with mark 32
    marks/                                          civilian lost and live marks copied from 68adeb7
    cfcivfailbanner_manifest.json                   every number in the tables above

The previews place the banner at 30 percent of the screen height, centred.

## Build

    cd tools/art_cf_civ_fail_banner
    python3 gen_banner.py

It writes the four banners, the previews, the manifest, and prints the fit and
contrast table and the end screen comparison. It prints `failures: none` when
both lines fit, both text colours clear 4.5:1, a mark ink clears 4.5:1 and the
plate separates from the tile. `pnglib.py` is the small PNG reader and writer
used because this environment has no PIL; text is set with ImageMagick and the
game's own Barlow TTFs.

## Wiring

Show the banner on mission fail when the reason is the civilian loss limit.
Title 26 at 1280 and 34 at 1080, count line 15 and 20, plate 880 wide, mark 32
on phones and 48 on tablets, nearest filtering. Put the live lost count and
the limit in the count line.

When `68adeb7` lands on main, delete `art/cfcivfailbanner/marks/` and read the
marks from `art/cfcivilmarker/` instead. Delete `art/cfcivilhud/civilian_32.png`
and `civilian_lost_32.png` there at the same time.
