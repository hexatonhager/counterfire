# Counterfire actor AI asset wave 15 (preview pack)

Input pack for the fifteenth free AI asset wave: dead column 21, 8 facings
each, for the 5 us_army actors from waves 7 and 9, 40 frames. Read-only for
the game: no game code, art or manifest is changed. Branch:
`freebuff/ai-actors-wave15`.

## What is here

- `refs/` 40 input images, each 1024x1024 on flat `#00A0E0`: the old 96x96 cell
  scaled up, ready to paste into Google AI Studio.
- `prompts.md` the numbered list: ref file, source sheet and cell, output file
  name and the exact prompt text for every frame.
- `manifest.json` the same data for the script.
- `build_pack.py` rebuilds `refs/`, `prompts.md` and `manifest.json` from
  `art/sprites/actors/` (Pillow only).
- `process.py` turns the AI answers into alpha-cut cells, pasted into a copy of
  the old stand sheet, plus a compare image per frame.
- `out/` put the AI answers here, named `<id>.png` (jpg and webp also accepted).
- `work/` the script writes cells, compare images and `*_v2.png` sheets here.

## The 40 frames

Rows are the 8 facings: row 0 N, row 1 NE, row 2 E, row 3 SE, row 4 S, row 5 SW,
row 6 W, row 7 NW. All stand sheets are 2112x768 = 22 columns of 96x96 cells by
8 rows. This wave uses the dead cell, column 21 (idle 0, walk 1-8, aim 9,
fire 10-11, reload 12-17, hit 18, surrender 19-20, dead 21).

| # | actor | sheet | soldier |
|---|---|---|---|
| 01-08 | usa_auto_rifleman | us_army/usa_auto_rifleman/usa_auto_rifleman_stand.png | olive drab and khaki uniform, round olive helmet, load-bearing vest, light machine gun with bipod |
| 09-16 | usa_combat_medic | us_army/usa_combat_medic/usa_combat_medic_stand.png | olive drab and khaki uniform, round helmet with red cross marking, specialist vest, red cross arm patch, medical bag |
| 17-24 | usa_grenadier | us_army/usa_grenadier/usa_grenadier_stand.png | olive drab and khaki uniform, round olive helmet, vest with pouches, rifle with thick underbarrel grenade launcher, grenade pouches |
| 25-32 | usa_squad_leader | us_army/usa_squad_leader/usa_squad_leader_stand.png | olive drab and khaki uniform, round olive helmet, vest with pouches, radio antenna, backpack, sidearm |
| 33-40 | usa_team_leader | us_army/usa_team_leader/usa_team_leader_stand.png | olive drab and khaki uniform, round olive helmet, vest with pouches, radio antenna, backpack, extra gear |

Ids are `NN_<actor>_dead_<facing>`, facings in the order N, NE, E, SE, S, SW,
W, NW.

Pose: lying flat on the back, dead, the arms and legs sprawled out, with the
weapon lying on the ground beside the body and a red blood stain on the torso.
usa_auto_rifleman says "the long machine gun and its bipod lying on the ground
beside the body". Same soldier wording as waves 7 and 9. This pose wording is
written to match the old column 21 frames; the dead body and the weapon take
more room than a standing sprite, so check the cell fit.

## What is left after this wave

Walk (1-8), reload (12-17), surrender (19-20) for any actor, and the dead
column for the 6 insurgents and the 3 gunners (mil_at_gunner, psf_at_gunner).
Edit `FRAMES` and the column constants in `build_pack.py` to add more.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_usa_auto_rifleman_dead_N.png`).
3. If a result looks wrong (not top-down, 3/4 view, wrong facing, extra gear,
   busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, facing direction, pose, uniform and
   colours as the reference image, and use the flat #00A0E0 background only."
   Then save the better one. You can send some frames and keep the rest for
   later: the script processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_actor_wave15/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native 96 px and at
   the in-game 48 px, on dark and light backgrounds. Check facing, pose,
   silhouette, colours and that the watermark is gone.
6. Once happy, `python3 tools/ai_actor_wave15/process.py --write-variant`
   also writes `<actor>_stand_v2.png` for all 5 actors next to the originals.
   Nothing else changes until someone wires the v2 sheets into the manifest.

## What process.py does per answer

- reads the image (any square size; 1024x1024 expected),
- estimates the flat background from the image border and keys it to alpha with
  a soft rim and colour despill, so no blue fringe stays on the sprite,
- keeps only the largest object, which removes the corner watermark and specks,
- crops to the object, scales it to fit the old cell's object box and pastes it
  centred on the old object's centre, so the soldier stays in the same place in
  the cell, at the same column and row in the copied sheet,
- writes `work/<id>_cell.png`, `work/compare/<id>_compare.png` and
  `work/<sheet>_v2.png`.

The script never edits `art/` without `--write-variant`, and even then it only
adds `_v2.png` sheets. It needs Pillow and numpy. No game code or tests changed.
Tested with three synthetic answers (usa_auto_rifleman, usa_combat_medic and
usa_team_leader dead N); the compare images looked right.

## Known limits to check on the results

- The dead frame is wide: the sprawled body and the weapon lying beside it fill
  most of the 96x96 cell. Check the weapon, the feet and the head stay inside
  the cell in all 8 facings, and that the soldier is not shrunk below the old
  size to make it fit.
- The old frame shows the soldier on the back with the head on the facing side
  and the weapon along the side of the body. Check the facing row matches the
  old sprite and the weapon lies on the same side as the old frame.
- Actor cells are 96x96 and drawn at 48 px in game, so fine detail is mostly
  lost. Check the compare image at the small size, not only at 1024.
- A red blood stain is close to the red cross and arm patch of the medic, and
  to the red markings on the grenadier's gear. Check the medic still reads as a
  medic: helmet patch and bag intact, blood away from the cross.
- The US actors differ mostly in head and back gear (antenna, backpack, bipod,
  underbarrel launcher, bag). Check that gear stays distinct at 48 px.
- The 8 facings of one actor must stay consistent. Check all 8 side by side
  before use.
