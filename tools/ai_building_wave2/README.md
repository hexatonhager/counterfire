# Counterfire building AI asset wave 2 (preview pack)

Input pack for the second free AI asset wave: Counterfire building roofs.
Read-only for the game: no game code, art or manifest is changed.
Branch: `freebuff/ai-buildings-wave2`.

## What is here

- `refs/` 20 input images, each 1024x1024 on flat `#00A0E0`: the old roof cell
  scaled up and centred, ready to paste into Google AI Studio.
- `prompts.md` the numbered list: ref file, source sheet and cell, output file
  name and the exact prompt text.
- `manifest.json` the same data for the script.
- `build_pack.py` rebuilds `refs/`, `prompts.md` and `manifest.json` from
  `art/buildings/` (Pillow only).
- `process.py` turns the AI answers into alpha-cut cells, pasted into a copy of
  the old roof-state sheet, plus a compare image per frame.
- `out/` put the AI answers here, named `<id>.png` (jpg and webp also accepted).
- `work/` the script writes cells, compare images and `*_v2.png` sheets here.

## The 20 frames

Each building has two frames: the intact roof (sheet column 0) and the ruined
roof (sheet column 4). Every roof-state sheet is 5 columns x 1 row; the cell
size is the sheet width / 5 by the sheet height.

| # | id | sheet | cell | col | state |
|---|---|---|---|---|---|
| 01 | 01_house_01_intact | house_01_roof_states.png | 448x400 | 0 | intact |
| 02 | 02_house_01_ruined | house_01_roof_states.png | 448x400 | 4 | ruined |
| 03 | 03_house_02_intact | house_02_roof_states.png | 544x448 | 0 | intact |
| 04 | 04_house_02_ruined | house_02_roof_states.png | 544x448 | 4 | ruined |
| 05 | 05_house_03_intact | house_03_roof_states.png | 640x416 | 0 | intact |
| 06 | 06_house_03_ruined | house_03_roof_states.png | 640x416 | 4 | ruined |
| 07 | 07_corner_shop_intact | corner_shop_roof_states.png | 544x480 | 0 | intact |
| 08 | 08_corner_shop_ruined | corner_shop_roof_states.png | 544x480 | 4 | ruined |
| 09 | 09_apartment_block_intact | apartment_block_roof_states.png | 736x544 | 0 | intact |
| 10 | 10_apartment_block_ruined | apartment_block_roof_states.png | 736x544 | 4 | ruined |
| 11 | 11_warehouse_intact | warehouse_roof_states.png | 800x544 | 0 | intact |
| 12 | 12_warehouse_ruined | warehouse_roof_states.png | 800x544 | 4 | ruined |
| 13 | 13_school_intact | school_roof_states.png | 736x480 | 0 | intact |
| 14 | 14_school_ruined | school_roof_states.png | 736x480 | 4 | ruined |
| 15 | 15_mosque_intact | mosque_roof_states.png | 672x608 | 0 | intact |
| 16 | 16_mosque_ruined | mosque_roof_states.png | 672x608 | 4 | ruined |
| 17 | 17_clinic_intact | clinic_roof_states.png | 608x480 | 0 | intact |
| 18 | 18_clinic_ruined | clinic_roof_states.png | 608x480 | 4 | ruined |
| 19 | 19_police_post_intact | police_post_roof_states.png | 480x416 | 0 | intact |
| 20 | 20_police_post_ruined | police_post_roof_states.png | 480x416 | 4 | ruined |

The full building list in `art/buildings/` is 10 roof-state sheets: house_01,
house_02, house_03, corner_shop, apartment_block, clinic, mosque, police_post,
school, warehouse. There is no garage, shed or church art. This wave covers all
10 building types, intact and ruined.
The game draws roofs top-down with no rotation, so the refs keep the sheet
orientation. The other roof states (scarred, damaged, partially collapsed) are
not in this wave.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_house_01_intact.png`).
3. If a result looks wrong (not top-down, rotated, wrong footprint, extra
   buildings, busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, orientation, roof outline and colours as
   the reference image, and use the flat #00A0E0 background only." Then save the
   better one. You can send some frames and keep the rest for later: the script
   processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_building_wave2/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native cell size and
   at the in-game 0.5 scale, on dark and light backgrounds. Check footprint,
   orientation, roof details, colours and that the watermark is gone.
6. Once happy, `python3 tools/ai_building_wave2/process.py --write-variant`
   also writes `_v2.png` sheets next to the originals in `art/buildings/...`.
   Nothing else changes until someone wires the v2 sheets into the manifest.

## What process.py does per answer

- reads the image (any square size; 1024x1024 expected),
- estimates the flat background from the image border and keys it to alpha with
  a soft rim and colour despill, so no blue fringe stays on the sprite,
- keeps only the largest object, which removes the corner watermark and specks,
- crops to the object, scales it to fit the old cell's object box and pastes it
  centred on the old object's centre, so the roof footprint stays in the same
  place in the cell,
- pastes the new cell into a copy of the old sheet at the same column and row,
- writes `work/<id>_cell.png`, `work/compare/<id>_compare.png` and
  `work/<sheet>_v2.png`.

The script never edits `art/` without `--write-variant`, and even then it only
adds `_v2.png` sheets. It needs Pillow and numpy. No game code or tests changed.

## Known limits to check on the results

- The game stretches each roof sheet to the building footprint (non-uniform,
  centred), so the roof outline in the new cell must stay a plain rectangle with
  the same edges. Check the compare image for a shifted or rotated roof.
- Keying works best on a clean flat background. If the model adds a ground
  shadow or gradient, it becomes a grey halo; regenerate instead.
- The ruined roof has debris outside the footprint in the old art; the script
  fits the whole new object to the old ruined object box, so check that the
  roof slab still lines up with the intact roof's edges.
- The old roofs have a painted soft shadow in their cells; AI answers should
  have none. Compare images will show the difference.
