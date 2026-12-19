# Counterfire actor AI asset wave 12 (preview pack)

Input pack for the twelfth free AI asset wave: hit column 18, 8 facings each,
for the 6 insurgent actors from waves 8 and 10, 48 frames. Read-only for the
game: no game code, art or manifest is changed. Branch:
`freebuff/ai-actors-wave12`.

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
8 rows. This wave uses the hit cell, column 18 (idle 0, walk 1-8, aim 9,
fire 10-11, reload 12-17, hit 18, surrender 19-20, dead 21).

| # | actor | sheet | soldier |
|---|---|---|---|
| 01-08 | ins_rifleman_2 | insurgent/ins_rifleman_2/ins_rifleman_2_stand.png | dark grey and olive clothing, dark helmet, chest rig, tan knee pads, assault rifle |
| 09-16 | ins_lmg_gunner | insurgent/ins_lmg_gunner/ins_lmg_gunner_stand.png | dark clothing, light grey head wrap, chest rig, long light machine gun with bipod |
| 17-24 | ins_leader | insurgent/ins_leader/ins_leader_stand.png | black clothing, red armband, dark head wrap, chest rig, rifle |
| 25-32 | ins_rpg_gunner | insurgent/ins_rpg_gunner/ins_rpg_gunner_stand.png | dark clothing, red and white checkered head wrap, chest rig, rocket-propelled grenade launcher with round warhead |
| 33-40 | ins_rpg_leader | insurgent/ins_rpg_leader/ins_rpg_leader_stand.png | dark clothing, pale tan head wrap, orange-red armband, chest rig, assault rifle |
| 41-48 | ins_rpg_loader | insurgent/ins_rpg_loader/ins_rpg_loader_stand.png | dark clothing, dark helmet, pack and chest rig, assault rifle |

Ids are `NN_<actor>_hit_<facing>`, facings in the order N, NE, E, SE, S, SW,
W, NW.

Pose, same as wave 11 and wave 9 part B: jolted back by a hit, the body twisted
slightly, the weapon knocked off aim, with a red blood splash on the torso.
Only ins_rpg_gunner says "the launcher knocked off aim", because he carries the
rocket launcher. Same soldier wording as waves 8 and 10.

## What is left after this wave

Second fire frame (column 11), walk (1-8), reload (12-17), surrender (19-20)
and dead (21) for any actor. Edit `FRAMES` and the column constants in
`build_pack.py` to add them.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_ins_rifleman_2_hit_N.png`).
3. If a result looks wrong (not top-down, 3/4 view, wrong facing, extra gear,
   busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, facing direction, pose, uniform and
   colours as the reference image, and use the flat #00A0E0 background only."
   Then save the better one. You can send some frames and keep the rest for
   later: the script processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_actor_wave12/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native 96 px and at
   the in-game 48 px, on dark and light backgrounds. Check facing, pose,
   silhouette, colours and that the watermark is gone.
6. Once happy, `python3 tools/ai_actor_wave12/process.py --write-variant`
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
Tested with three synthetic answers (ins_rifleman_2 and ins_leader hit N, and
ins_rpg_gunner hit N); the compare images looked right.

## Known limits to check on the results

- Actor cells are 96x96 and drawn at 48 px in game, so fine detail is mostly
  lost. Check the compare image at the small size, not only at 1024.
- The hit frame in the old sheet shows the soldier jolted, the weapon swung off
  line and a red blood splash on the torso. Check the red stays clear at 48 px
  and stays in the same body area in all 8 facings.
- Insurgent actors are mostly dark clothing. A red blood splash can blend with
  the leader's red armband and the rpg_leader's orange-red armband. Check the
  armband and the blood stay separate.
- ins_rpg_gunner: the launcher is long. Check the swung launcher, the round
  warhead and the smoke stay inside the cell in all 8 facings.
- ins_lmg_gunner: check the bipod and the long gun stay inside the cell.
- The 8 facings of one actor must stay consistent. Check all 8 side by side
  before use.
