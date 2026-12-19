# Counterfire actor AI asset wave 10 (preview pack)

Input pack for the tenth free AI asset wave: fire column 10, 8 facings each,
for the 6 insurgent actors from wave 8, 48 frames. Read-only for the game: no
game code, art or manifest is changed. Branch: `freebuff/ai-actors-wave10`.

## What is here

- `refs/` 48 input images, each 1024x1024 on flat `#00A0E0`: the old 96x96 cell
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

## The 48 frames

Rows are the 8 facings: row 0 N, row 1 NE, row 2 E, row 3 SE, row 4 S, row 5 SW,
row 6 W, row 7 NW. All stand sheets are 2112x768 = 22 columns of 96x96 cells by
8 rows. This wave uses the fire cell, column 10 (idle 0, walk 1-8, aim 9,
fire 10-11, reload 12-17, hit 18, surrender 19-20, dead 21).

| # | actor | sheet | soldier |
|---|---|---|---|
| 01-08 | ins_rifleman_2 | insurgent/ins_rifleman_2/ins_rifleman_2_stand.png | dark grey and olive clothing, dark helmet, chest rig, tan knee pads, assault rifle |
| 09-16 | ins_lmg_gunner | insurgent/ins_lmg_gunner/ins_lmg_gunner_stand.png | dark clothing, light grey head wrap, chest rig, long light machine gun with bipod |
| 17-24 | ins_leader | insurgent/ins_leader/ins_leader_stand.png | black clothing, red armband, dark head wrap, chest rig, rifle |
| 25-32 | ins_rpg_gunner | insurgent/ins_rpg_gunner/ins_rpg_gunner_stand.png | dark clothing, red and white checkered head wrap, chest rig, rocket-propelled grenade launcher with round warhead |
| 33-40 | ins_rpg_leader | insurgent/ins_rpg_leader/ins_rpg_leader_stand.png | dark clothing, pale tan head wrap, orange-red armband, chest rig, assault rifle |
| 41-48 | ins_rpg_loader | insurgent/ins_rpg_loader/ins_rpg_loader_stand.png | dark clothing, dark helmet, pack and chest rig, assault rifle |

Ids are `NN_<actor>_fire_<facing>`, facings in the order N, NE, E, SE, S, SW,
W, NW.

Poses per role (each in the prompt):
- riflemen, leader, rpg_leader, rpg_loader: weapon raised and aimed forward,
  just fired, small bright muzzle flash at the muzzle and the weapon snapped
  back in recoil.
- ins_lmg_gunner: the same, with the long machine gun raised and its bipod legs
  spread.
- ins_rpg_gunner: shoulder-fired rocket launcher raised and aimed forward,
  just fired, a bright flash at the front tube of the launcher and a puff of
  light grey backblast smoke behind the rear of the launcher.

Same soldier wording as wave 8.

## What is left after this wave

Second fire frame (column 11) for all actors, walk (1-8), reload (12-17), hit
(18), surrender (19-20) and dead (21) for any actor. Edit `FRAMES` and the
column constants in `build_pack.py` to add them.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_ins_rifleman_2_fire_N.png`).
3. If a result looks wrong (not top-down, 3/4 view, wrong facing, extra gear,
   busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, facing direction, pose, uniform and
   colours as the reference image, and use the flat #00A0E0 background only."
   Then save the better one. You can send some frames and keep the rest for
   later: the script processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_actor_wave10/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native 96 px and at
   the in-game 48 px, on dark and light backgrounds. Check facing, pose,
   silhouette, colours and that the watermark is gone.
6. Once happy, `python3 tools/ai_actor_wave10/process.py --write-variant`
   also writes `<actor>_stand_v2.png` for all 6 actors next to the originals.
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
Tested with three synthetic answers (ins_rifleman_2 fire N, ins_lmg_gunner
fire N, ins_rpg_gunner fire N); the compare images looked right.

## Known limits to check on the results

- Actor cells are 96x96 and drawn at 48 px in game, so fine detail is mostly
  lost. Check the compare image at the small size, not only at 1024.
- Fire frames: the muzzle flash is tiny and can vanish when the cell shrinks.
  Check the flash is at the muzzle in the facing direction and inside the cell.
  For ins_lmg_gunner the old frame shows the bipod legs spread; keep that.
- ins_rpg_gunner fire frame: the flash must be at the front tube, past the
  round warhead, and the backblast smoke behind the rear of the launcher.
  Check both stay inside the cell and that the smoke points away from the
  facing direction in all 8 rows. If an answer paints a dark ground smudge
  instead of light grey smoke, ask again.
- Insurgent actors are mostly dark clothing, and several differ only in head
  wear and armband (leader, rpg_leader, rpg_loader). Check the red armband, the
  orange-red armband, the checkered head wrap and the grey head wrap stay
  visible and distinct at 48 px.
- The muzzle offset table (`muzzle_offsets_px` in the manifest, read by
  `CFArt.actor_muzzle`) is measured from the old sprites. If the new muzzle or
  launcher front sits in a different place, the flash will be off; adjust the
  offsets for that actor before wiring it in.
- The old sprites have a painted soft shadow in their cells; AI answers should
  have none. Compare images will show the difference.
- The 8 facings of one actor must stay consistent. Check all 8 side by side
  before use.
