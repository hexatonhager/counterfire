# Counterfire actor AI asset wave 5 (preview pack)

Input pack for the fifth free AI asset wave: more Counterfire soldier frames.
Read-only for the game: no game code, art or manifest is changed.
Branch: `freebuff/ai-actors-wave5`.

## What is here

- `refs/` 32 input images, each 1024x1024 on flat `#00A0E0`: the old 96x96 cell
  scaled up, ready to paste into Google AI Studio.
- `prompts.md` the numbered list: ref file, source sheet and cell, output file
  name and the exact prompt text.
- `manifest.json` the same data for the script.
- `build_pack.py` rebuilds `refs/`, `prompts.md` and `manifest.json` from
  `art/sprites/actors/` (Pillow only).
- `process.py` turns the AI answers into alpha-cut cells, pasted into a copy of
  the old stand sheet, plus a compare image per frame.
- `out/` put the AI answers here, named `<id>.png` (jpg and webp also accepted).
- `work/` the script writes cells, compare images and `*_v2.png` sheets here.

## The 32 frames

Actor sheets are 96x96 cells, 8 rows (row 0 = N, clockwise: N, NE, E, SE, S,
SW, W, NW). The stand sheet has 22 columns: idle 0, walk 1-8, aim 9, fire 10-11,
reload 12-17, hit 18, surrender 19-20, dead 21. Wave 3 took the stand aim frame
(column 9). This wave takes the stand idle frame (column 0) and the first stand
fire frame (column 10) for the 8 facings of two actors, 32 frames total.
Column 11 (second fire frame) is not taken.

One actor block = idle 8 facings, then fire 8 facings:

| # | id | col | state |
|---|---|---|---|
| 01 | 01_usa_rifleman_idle_N | 0 | stand idle |
| 02 | 02_usa_rifleman_idle_NE | 0 | stand idle |
| 03 | 03_usa_rifleman_idle_E | 0 | stand idle |
| 04 | 04_usa_rifleman_idle_SE | 0 | stand idle |
| 05 | 05_usa_rifleman_idle_S | 0 | stand idle |
| 06 | 06_usa_rifleman_idle_SW | 0 | stand idle |
| 07 | 07_usa_rifleman_idle_W | 0 | stand idle |
| 08 | 08_usa_rifleman_idle_NW | 0 | stand idle |
| 09 | 09_usa_rifleman_fire_N | 10 | stand fire |
| 10 | 10_usa_rifleman_fire_NE | 10 | stand fire |
| 11 | 11_usa_rifleman_fire_E | 10 | stand fire |
| 12 | 12_usa_rifleman_fire_SE | 10 | stand fire |
| 13 | 13_usa_rifleman_fire_S | 10 | stand fire |
| 14 | 14_usa_rifleman_fire_SW | 10 | stand fire |
| 15 | 15_usa_rifleman_fire_W | 10 | stand fire |
| 16 | 16_usa_rifleman_fire_NW | 10 | stand fire |
| 17 | 17_ins_rifleman_idle_N | 0 | stand idle |
| 18 | 18_ins_rifleman_idle_NE | 0 | stand idle |
| 19 | 19_ins_rifleman_idle_E | 0 | stand idle |
| 20 | 20_ins_rifleman_idle_SE | 0 | stand idle |
| 21 | 21_ins_rifleman_idle_S | 0 | stand idle |
| 22 | 22_ins_rifleman_idle_SW | 0 | stand idle |
| 23 | 23_ins_rifleman_idle_W | 0 | stand idle |
| 24 | 24_ins_rifleman_idle_NW | 0 | stand idle |
| 25 | 25_ins_rifleman_fire_N | 10 | stand fire |
| 26 | 26_ins_rifleman_fire_NE | 10 | stand fire |
| 27 | 27_ins_rifleman_fire_E | 10 | stand fire |
| 28 | 28_ins_rifleman_fire_SE | 10 | stand fire |
| 29 | 29_ins_rifleman_fire_S | 10 | stand fire |
| 30 | 30_ins_rifleman_fire_SW | 10 | stand fire |
| 31 | 31_ins_rifleman_fire_W | 10 | stand fire |
| 32 | 32_ins_rifleman_fire_NW | 10 | stand fire |

Rows are the 8 facings in the same order as wave 3: row 0 N, row 1 NE, row 2 E,
row 3 SE, row 4 S, row 5 SW, row 6 W, row 7 NW. Sources:
`art/sprites/actors/us_army/usa_rifleman/usa_rifleman_stand.png` and
`art/sprites/actors/insurgent/ins_rifleman/ins_rifleman_stand.png`.

Keep the new fire frames consistent with the wave 3 aim frames and the idle
frames: same uniform, same helmet, same rifle length, same body proportions.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_usa_rifleman_idle_N.png`).
3. If a result looks wrong (not top-down, 3/4 view, wrong facing, extra gear,
   busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, facing direction, pose, uniform and
   colours as the reference image, and use the flat #00A0E0 background only."
   Then save the better one. You can send some frames and keep the rest for
   later: the script processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_actor_wave5/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native 96 px and at
   the in-game 48 px, on dark and light backgrounds. Check facing, pose,
   silhouette, colours and that the watermark is gone.
6. Once happy, `python3 tools/ai_actor_wave5/process.py --write-variant`
   also writes `usa_rifleman_stand_v2.png` and `ins_rifleman_stand_v2.png` next
   to the originals in `art/sprites/actors/...`. Nothing else changes until
   someone wires the v2 sheets into the manifest. Note both waves 3 and 5 write
   the same `_v2.png` names, so run one of them at the end to keep both sets of
   cells in the sheet.

## What process.py does per answer

- reads the image (any square size; 1024x1024 expected),
- estimates the flat background from the image border and keys it to alpha with
  a soft rim and colour despill, so no blue fringe stays on the sprite,
- keeps only the largest object, which removes the corner watermark and specks,
- crops to the object, scales it to fit the old cell's object box and pastes it
  centred on the old object's centre, so the soldier stays in the same place in
  the cell,
- pastes the new cell into a copy of the old sheet at the same column and row,
- writes `work/<id>_cell.png`, `work/compare/<id>_compare.png` and
  `work/<sheet>_v2.png`.

The script never edits `art/` without `--write-variant`, and even then it only
adds `_v2.png` sheets. It needs Pillow and numpy. No game code or tests changed.

## Known limits to check on the results

- Actor cells are 96x96 and drawn at 48 px in game, so fine detail is mostly
  lost. Check the compare image at the small size, not only at 1024.
- Fire frames include a muzzle flash in the old sprites; check the new flash
  sits at the rifle muzzle and stays inside its cell.
- The muzzle offset table (`muzzle_offsets_px` in the manifest, read by
  `CFArt.actor_muzzle`) is measured from the old sprites. If the new rifle
  muzzle sits in a different place, the muzzle flash will be off; either shift
  the cell or update the offsets for that actor before wiring it in.
- The old sprites have a painted soft shadow in their cells; AI answers should
  have none. Compare images will show the difference.
- The 8 facings must stay consistent with each other and with wave 3: same
  uniform, same helmet, same rifle length. Check all 8 side by side before using
  them.
