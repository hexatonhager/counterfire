# Counterfire map thumbnails

Art only. Nothing here is wired into a screen yet. Order: room msg 835, slot 2.

## What is here

`art/cfthumb/`

| file | size | use |
|---|---|---|
| `map_test_480x270.png` | 480x270 | Test Map, Mansour Street |
| `map_district_480x270.png` | 480x270 | Old District, Al-Noor Clinic |
| `map_valley_480x270.png` | 480x270 | Twin Valley, Ridge Road |
| `map_citadel_480x270.png` | 480x270 | Citadel Quarter, Old Souq |
| `map_grand_480x270.png` | 480x270 | Grand Citadel, Four Quarters |
| `map_locked_480x270.png` | 480x270 | locked overlay, one file for every map |
| `marks/mark_<id>_96.png` | 96x96 | one corner mark per map, 5 files |
| `cfthumb_manifest.json` | - | colours, mark shapes, per file alpha check, what each picture is built from |
| `preview_*.png` | - | thumbs on light and dark, locked thumbs, marks at 96 and at 48 |

Tools: `tools/art_cf_thumb/` (`read_maps.py`, `gen_thumb.py`, `preview.sh`, `make_manifest.py`, `hardpaint.py`).

## Where the shape comes from

Every line is read from `data/maps.gd`, the map table the game uses:

- the map size, which sets the field box and its aspect
- the road rects, in the road colour
- the building rects, in the building colour
- the cover rects, in the cover colour, one pixel wide at the smallest
- the objective points, drawn as an amber ring with a bone centre dot
- the spawn sides, bone marks on the US side and amber marks on the insurgent side

So a thumbnail changes when the map table changes. Re-run `python3 gen_thumb.py`.

Grand Citadel builds its 140 buildings at load from a fixed table plus a seeded jitter. The thumbnail keeps the exact block grid, the exact landmark centres and the exact building sizes, and drops the few pixels of jitter.

## The optics look

Dark field, thin amber and bone lines, corner ticks. No glowing edges, no soft shadow. The same palette as the Counterfire optics set:

| use | colour |
|---|---|
| canvas | #0c0e0d |
| map field | #14160f |
| road | #2c2c26 |
| building | #3d3e34 |
| cover | #24251d |
| frame and hairline | #2b2b28, #1e1f19 |
| objective and insurgent side | #e0a030 |
| tick, dot, US side | #e8ece6 |

No text is baked into any file.

## Corner marks

The mark names the map by shape alone, at 96 px and still at 48 px:

| map | shape |
|---|---|
| test | one small block with a street line through it |
| district | two bars with a road gap |
| valley | a V between two ridge lines |
| citadel | a walled square with a gate gap |
| grand | a 2x2 grid, four quarters |

## Locked overlay

480x270, one file for every map. A 45 degree hatch in the canvas colour, 6 px dark out of every 10 px, so the picture stays faintly visible. The bottom right 124x124 corner is clear with an amber rim: draw the locked overlay, then draw the map's own mark in that window. `preview_locked.png` shows all five.
