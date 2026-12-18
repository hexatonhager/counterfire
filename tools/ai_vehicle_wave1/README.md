# Counterfire vehicle AI asset wave 1 (preview pack)

This folder is the input pack for the first free AI asset wave: Counterfire
vehicles. It is read-only for the game: no game code, art or manifest is changed.
Branch: `freebuff/ai-vehicles-wave1`.

## What is here

- `refs/` 12 input images, each 1024x1024 on flat `#00A0E0`: the old cell scaled
  up, ready to paste into Google AI Studio.
- `prompts.md` the numbered list: ref file, source cell (sheet, column, row,
  state, direction), output file name and the exact prompt text.
- `manifest.json` the same data for the script.
- `build_pack.py` rebuilds `refs/`, `prompts.md` and `manifest.json` from
  `art/vehicles/` (Pillow only).
- `process.py` turns the AI answers into alpha-cut cells, pasted into a copy of
  the old sheet, plus a compare image per frame.
- `out/` put the AI answers here, named `<id>.png` (jpg and webp also accepted).
- `work/` the script writes cells, compare images and `*_v2.png` sheets here.

## The 12 frames

| # | id | sheet | cell | col | row | state | facing |
|---|---|---|---|---|---|---|---|
| 01 | 01_mbt_hull_intact_N | mbt_vanguard_hull.png | 352 | 0 | 0 | intact | N |
| 02 | 02_mbt_hull_intact_E | mbt_vanguard_hull.png | 352 | 4 | 0 | intact | E |
| 03 | 03_mbt_hull_intact_S | mbt_vanguard_hull.png | 352 | 8 | 0 | intact | S |
| 04 | 04_mbt_hull_intact_W | mbt_vanguard_hull.png | 352 | 12 | 0 | intact | W |
| 05 | 05_mbt_hull_wreck_N | mbt_vanguard_hull.png | 352 | 0 | 3 | wreck | N |
| 06 | 06_mbt_hull_wreck_E | mbt_vanguard_hull.png | 352 | 4 | 3 | wreck | E |
| 07 | 07_mbt_hull_wreck_S | mbt_vanguard_hull.png | 352 | 8 | 3 | wreck | S |
| 08 | 08_mbt_hull_wreck_W | mbt_vanguard_hull.png | 352 | 12 | 3 | wreck | W |
| 09 | 09_mrap_intact_N | mrap_cougar.png | 238 | 0 | 0 | intact | N |
| 10 | 10_mrap_intact_E | mrap_cougar.png | 238 | 2 | 0 | intact | E |
| 11 | 11_mrap_intact_S | mrap_cougar.png | 238 | 4 | 0 | intact | S |
| 12 | 12_mrap_intact_W | mrap_cougar.png | 238 | 6 | 0 | intact | W |

The MBT hull sheet has 16 rotation columns (22.5 degrees each), rows:
0 intact, 1 scarred, 2 disabled track, 3 wreck. The MRAP sheet has 8 columns
(45 degrees each), rows: 0 intact, 1 damaged, 2 wreck. The MBT turret is a
separate sheet and is not part of this wave; the prompt tells the model to
leave the bare hull with its round turret ring and no turret.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_mbt_hull_intact_N.png`).
3. If a result looks wrong (not top-down, wrong direction, turret added, extra
   colours, busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, orientation, hull outline and colours as
   the reference image, and use the flat #00A0E0 background only." Then save the
   better one. You can also send some frames and keep the rest for later: the
   script processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_vehicle_wave1/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native cell size and
   at the in-game 0.5 scale, on dark and light backgrounds. Check silhouette,
   direction, top-down view, colours and the watermark (it must be gone).
6. Once happy, `python3 tools/ai_vehicle_wave1/process.py --write-variant`
   also writes `_v2.png` sheets next to the originals in `art/vehicles/...`.
   Nothing else changes until someone wires the v2 ids into the manifest.

## What process.py does per answer

- reads the image (any square size; 1024x1024 expected),
- estimates the flat background from the image border and keys it to alpha with
  a soft rim and colour despill, so no blue fringe stays on the sprite,
- keeps only the largest object, which removes the corner watermark and specks,
- crops to the object, scales it to fit the old cell's object box and pastes it
  centred on the old object's centre, so the vehicle pivot stays put,
- pastes the new cell into a copy of the old sheet at the same column and row,
- writes `work/<id>_cell.png`, `work/compare/<id>_compare.png` and
  `work/<sheet>_v2.png`.

The script never edits `art/` without `--write-variant`, and even then it only
adds `_v2.png` sheets. It needs Pillow and numpy. No game code or tests changed.

## Known limits to check on the results

- Keying works best on a clean flat background. If the model puts a ground shadow
  or a gradient in the answer, the shadow becomes a grey halo; regenerate instead.
- The key colour `#00A0E0` is close to nothing on these tan vehicles; still look
  for holes in glass, lights or shadows.
- Vehicles are aligned by their object box, not by hand. Check the turret mount
  on the MBT hull (the ring should sit in the same place as the old hull) before
  a variant is wired into the game.
- The old hull has a painted soft shadow in its cell; AI answers should have
  none. Compare images will show the difference.
