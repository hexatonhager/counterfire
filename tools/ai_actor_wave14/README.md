# Counterfire actor AI asset wave 14 (preview pack, prepped in advance)

Input pack for the fourteenth free AI asset wave: the second fire frame,
column 11, 8 facings each, for the 6 insurgent actors, 48 frames. Prepped
while the slot was idle, for buffy-3 to assign or run when ready. Read-only
for the game: no game code, art or manifest is changed. Branch:
`freebuff/ai-actors-wave14`.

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
8 rows. This wave uses the second fire cell, column 11 (idle 0, walk 1-8,
aim 9, fire 10-11, reload 12-17, hit 18, surrender 19-20, dead 21). Wave 10
took column 10 for these actors; the old column 11 frames show the recoil after
the shot, no flash, a small ejected shell beside the weapon, and for the rpg
gunner fading smoke behind the launcher.

| # | actor | sheet | soldier |
|---|---|---|---|
| 01-08 | ins_rifleman_2 | insurgent/ins_rifleman_2/ins_rifleman_2_stand.png | dark grey and olive clothing, dark helmet, chest rig, tan knee pads, assault rifle |
| 09-16 | ins_lmg_gunner | insurgent/ins_lmg_gunner/ins_lmg_gunner_stand.png | dark clothing, light grey head wrap, chest rig, long light machine gun with bipod |
| 17-24 | ins_leader | insurgent/ins_leader/ins_leader_stand.png | black clothing, red armband, dark head wrap, chest rig, rifle |
| 25-32 | ins_rpg_gunner | insurgent/ins_rpg_gunner/ins_rpg_gunner_stand.png | dark clothing, red and white checkered head wrap, chest rig, rocket-propelled grenade launcher with round warhead |
| 33-40 | ins_rpg_leader | insurgent/ins_rpg_leader/ins_rpg_leader_stand.png | dark clothing, pale tan head wrap, orange-red armband, chest rig, assault rifle |
| 41-48 | ins_rpg_loader | insurgent/ins_rpg_loader/ins_rpg_loader_stand.png | dark clothing, dark helmet, pack and chest rig, assault rifle |

Ids are `NN_<actor>_fire2_<facing>`, facings in the order N, NE, E, SE, S, SW,
W, NW.

Poses (each in the prompt):
- riflemen, leader, rpg_leader, rpg_loader: weapon raised and aimed forward,
  the shot just left, the weapon kicked up in recoil and the muzzle flash
  gone, with a small brass shell casing in the air beside the weapon.
- ins_lmg_gunner: the same, with the long machine gun and its bipod legs
  spread.
- ins_rpg_gunner: shoulder-fired rocket launcher raised and aimed forward,
  just fired, the bright flash gone and the launcher kicked up in recoil, with
  a fading puff of light grey backblast smoke behind the rear of the launcher.

Same soldier wording as waves 8 and 10. This pose is new wording, written to
match the old column 11 frames; check it against the reference cell.

## What is left after this wave

Walk (1-8), reload (12-17), surrender (19-20) and dead (21) for any actor, and
second fire (11) for the us_army actors is in wave 13. Edit `FRAMES` and the
column constants in `build_pack.py` to add more.

## How to run it in Google AI Studio

1. For each entry in `prompts.md`: open a new chat, attach only the listed
   `refs/<id>_ref.png`, paste the prompt exactly as written, send.
2. Download the returned image (1024x1024 PNG) and save it as
   `out/<id>.png` (for example `out/01_ins_rifleman_2_fire2_N.png`).
3. If a result looks wrong (not top-down, 3/4 view, wrong facing, extra gear,
   busy background, text), ask again in the same chat with:
   "Keep the exact same top-down view, facing direction, pose, uniform and
   colours as the reference image, and use the flat #00A0E0 background only."
   Then save the better one. You can send some frames and keep the rest for
   later: the script processes whatever answers exist.
4. Run from the repo root:
   `python3 tools/ai_actor_wave14/process.py`
   It prints how many frames it processed and lists the missing ids.
5. Look at `work/compare/<id>_compare.png`: old and new at native 96 px and at
   the in-game 48 px, on dark and light backgrounds. Check facing, pose,
   silhouette, colours and that the watermark is gone.
6. Once happy, `python3 tools/ai_actor_wave14/process.py --write-variant`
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
Tested with three synthetic answers (ins_rifleman_2, ins_lmg_gunner and
ins_rpg_gunner fire2 N); the compare images looked right.

## Known limits to check on the results

- Actor cells are 96x96 and drawn at 48 px in game, so fine detail is mostly
  lost. A brass shell casing is a few pixels at 48 px and may vanish. Check it
  sits beside the weapon on the correct side for each facing, and ask again if
  the model puts it far from the soldier or drops it.
- The fire2 frame must read as the same moment as column 10, one frame later:
  same aim line, weapon a little higher in recoil. Compare with the old
  column 10 frame when checking.
- ins_rpg_gunner: the bright front-tube flash is gone now, the light grey
  backblast smoke behind the rear is fading and smaller than in column 10.
  Check the smoke stays behind the launcher in all 8 rows and inside the cell.
- ins_lmg_gunner: check the bipod legs stay spread and inside the cell.
- Insurgent actors are mostly dark clothing and differ mostly in head wear and
  armband. Check the red armband, the orange-red armband, the checkered head
  wrap and the grey head wrap stay visible and distinct at 48 px.
- The 8 facings of one actor must stay consistent. Check all 8 side by side
  before use.
