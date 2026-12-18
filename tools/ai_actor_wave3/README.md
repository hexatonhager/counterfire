# Counterfire actor AI asset wave 3 (preview pack)

Input pack for the third free AI asset wave: Counterfire soldiers. Read-only
for the game: no game code, art or manifest is changed.
Branch: `freebuff/ai-actors-wave3`.

## What is here

- `refs/` 16 input images, each 1024x1024 on flat `#00A0E0`: the old 96x96 cell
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

## The 16 frames

Actor sheets are 96x96 cells, 8 rows (row 0 = N, clockwise: N, NE, E, SE, S,
SW, W, NW). The stand sheet has 22 columns: idle 0, walk 1-8, aim 9, fire 10-11,
reload 12-17, hit 18, surrender 19-20, dead 21. This wave takes the stand aim
frame (column 9) for the 8 facings of two actors.

| # | id | sheet | col | row | facing |
|---|---|---|---|---|---|
| 01 | 01_usa_rifleman_aim_N | us_army/usa_rifleman/usa_rifleman_stand.png | 9 | 0 | N |
| 02 | 02_usa_rifleman_aim_NE | same | 9 | 1 | NE |
| 03 | 03_usa_rifleman_aim_E | same | 9 | 2 | E |
| 04 | 04_usa_rifleman_aim_SE | same | 9 | 3 | SE |
| 05 | 05_usa_rifleman_aim_S | same | 9 | 4 | S |
| 06 | 06_usa_rifleman_aim_SW | same | 9 | 5 | SW |
| 07 | 07_usa_rifleman_aim_W | same | 9 | 6 | W |
| 08 | 08_usa_rifleman_aim_NW | same | 9 | 7 | NW |
| 09 | 09_ins_rifleman_aim_N | insurgent/ins_rifleman/ins_rifleman_stand.png | 9 | 0 | N |
| 10 | 10_ins_rifleman_aim_NE | same | 9 | 1 | NE |
| 11 | 11_ins_rifleman_aim_E | same | 9 | 2 | E |
| 12 | 12_ins_rifleman_aim_SE | same | 9 | 3 | SE |
| 13 | 13_ins_rifleman_aim_S | same | 9 | 4 | S |
| 14 | 14_ins_rifleman_aim_SW | same | 9 | 5 | SW |
| 15 | 15_ins_rifleman_aim_W | same | 9 | 6 | W |
| 16 | 16_ins_rifleman_aim_NW | same | 9 | 7 | NW |

Actor list checked in `art/sprites/actors/`: 15 actors across 4 factions
(us_army 6, insurgent 7, militia 1, philippine_sf 1). Only two are plain
riflemen: `usa_rifleman` and `ins_rifleman`; `ins_rifleman_2` is a second
insurgent rifleman, and militia and philippine_sf only have an anti-tank gunner
actor. So this wave covers the two riflemen. The fire frames (columns 10-11) are
the same aim pose with a muzzle flash, and idle is column 0; they can be added
in a later wave with the same refs and prompts if wanted.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_usa_rifleman_aim_N.png`).
3. If a result looks wrong (not top-down, 3/4 view, wrong facing, extra gear,
   busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, facing direction, pose, uniform and
   colours as the reference image, and use the flat #00A0E0 background only."
   Then save the better one. You can send some frames and keep the rest for
   later: the script processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_actor_wave3/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native 96 px and at
   the in-game 48 px, on dark and light backgrounds. Check facing, pose,
   silhouette, colours and that the watermark is gone.
6. Once happy, `python3 tools/ai_actor_wave3/process.py --write-variant`
   also writes `usa_rifleman_stand_v2.png` and `ins_rifleman_stand_v2.png` next
   to the originals in `art/sprites/actors/...`. Nothing else changes until
   someone wires the v2 sheets into the manifest.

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
- The muzzle offset table (`muzzle_offsets_px` in the manifest, read by
  `CFArt.actor_muzzle`) is measured from the old sprites. If the new rifle
  muzzle sits in a different place, the muzzle flash will be off; either shift
  the cell or update the offsets for that actor before wiring it in.
- The old sprites have a painted soft shadow in their cells; AI answers should
  have none. Compare images will show the difference.
- The 8 facings must stay consistent with each other: same uniform, same
  helmet, same rifle length. Check all 8 side by side before using them.
