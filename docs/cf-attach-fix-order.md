# Counterfire attachments: fix order

Doc only. No code change, no data change, no id renamed. Base: `freebuff/cf-attach-unlock` 03a437a.

This is the five fixes from `docs/cf-attach-audit.md` section 6, written as an ordered job list. Do them top to bottom. Job 5 is the only one that changes how the game shoots; jobs 1 to 4 make the plan screen honest first.

Two art branches gate three of the jobs. Neither is merged at 03a437a:

- `freebuff/art-cf-planicons` e5863e6: `art/cfplan/`, all 19 part ids at 64 and 32, plus `_locked` files for the 8 locked parts. This is the branch buffy-3 calls `art-cf-planicons`.
- `freebuff/art-cf-attach` 183bd67: `art/cfatt/`, 6 slot icons at 96 and 48 plus worn and empty 32 px pips per slot. Buffy-3 calls this branch `art-cfatt`.
- `freebuff/art-cf-reticles` cb590dd and `freebuff/art-cf-optics` are read here but not required by jobs 1 to 4. Job 4 adds one file to cb590dd and job 5 needs it.

## Job 1: a weapon can only take the parts it should

First, because every later job reads this list. Today the plan offers all 19 parts for every mission and nothing asks which weapon the player carries, so a launcher can take a 4X scope and a grenade launcher.

Files touched:

- `data/weapons.gd`: add one key to each of the 20 entries, `attach`: an `Array[String]` of allowed part ids. Infantry weapons get the full set for their class. Launchers (`rpg`, `recoilless`, `rocket_pod`), `atgm` and the two grenades get `[]` or a short list. Edit the `DATA` constant only; no other value changes.
- `data/attachments.gd` (`CFAttachments`): add `static func parts_for(weapon_id: String) -> Array[String]`, which filters `parts(slot)` by the weapon's `attach` list; add `static func has_part_for_weapon(part_id: String, weapon_id: String) -> bool`. `parts(slot)` and `cycle()` stay as they are, because tests and the unlock rules use them.
- `data/game_settings.gd`: `sanitize_attachments()` (line 130) gets an optional `weapon_id` argument and drops a part the weapon does not allow back to the slot default. Keep the current one argument call working.
- `main.gd`: `_plan_step_part()` (line 516) must skip a part the mission weapon does not allow, the same way it skips a locked part. Keep the reason line in `plan_lock_note` ("Not for this weapon."). `main.gd:225` passes the weapon id into `sanitize_attachments()`.
- `ui/game_ui.gd`: the plan rows draw from `CFAttachments.parts_for()` per section. Only the source of the list changes.

Depends on: nothing. No art branch needed.

Test: extend `tests/run_cf_attach_unlock_tests.gd` (81 checks today). One check that a plan pick on `rpg` cannot carry `optic_scope4` and stays on `optic_iron`; one that a carbine keeps it; one that every allowed part id in `weapons.gd` exists in `attachments.gd` and the other way round for infantry weapons; one that `sanitize_attachments()` with no weapon id behaves as before. Full suite `tests/run_tests.gd` must stay at 1452 checks, 0 failures.

## Job 2: one id set

Second, because job 3 draws sprites by id and the names disagree in two places: the four slot names and the reticle and attachment names.

Files touched:

- `data/attachments.gd`: add `const SLOT_ART: Dictionary` mapping plan slot to art slot: `optic`→`optic`, `muzzle`→`muzzle`, `under`→`underbarrel`, `mag`→`magazine`, `stock`→`stock`, `rail`→`side_rail`. That handles art-cfatt 183bd67 with no rename in the plan data.
- `data/attachments.gd`: add `const RETICLE_FOR_PART: Dictionary` and `static func reticle_for(part_id: String) -> String`, mapping the four optics to one name each: `optic_iron`→`reticle_optic_iron`, `optic_reddot`→`reticle_optic_red_dot`, `optic_scope2`→`reticle_optic_scope`, `optic_scope4`→`reticle_optic_scope` until job 4 lands and then its own name.
- Do not rename any plan part id. The 19 ids are what `art/cfplan` is drawn against, what the unlock rules in `data/attachment_unlocks.gd` name, and what a saved `[plan]` block holds.
- The `optics` art set names (`attach_extmag`, `attach_grip`, `attach_laser`, `attach_suppressor`, `reticle_reddot_256`, `reticle_scope2x_256`, `reticle_scope4x_256`) stay as art names. Map to them in code only if that set is used, which job 5 does not need.

Depends on: nothing to write. It only points at art-cfatt 183bd67 by name; if that branch's slot names change before merge, change `SLOT_ART` and nothing else.

Test: same suite. One check that every value in `SLOT_ART` is a slot id `art/cfatt` will ship (a name list constant in the test, so it fails if art changes), one that every part in `PARTS` has a `reticle_for()` value or `""`, and one that no plan id was renamed (the 19 ids listed literally in the test).

## Job 3: show sprites on the plan screen

Third, because it is a merge plus one small draw change, and it is the most visible win.

Files touched:

- Merge `freebuff/art-cf-planicons` e5863e6 (art only, `art/cfplan/*.png` and its import files).
- Merge `freebuff/art-cf-attach` 183bd67 (art only, `art/cfatt/*.png`).
- `data/attachments.gd`: `has_icon()` (line 177) already reads `res://art/cfplan`. No change besides the `SLOT_ART` use from job 2 for the slot icons.
- `ui/game_ui.gd`: the plan section draws the slot icon from `art/cfatt` at 96 when `SLOT_ART` has a file, and the part icon from `art/cfplan` at 64, with the text name when `has_icon()` is false. Draw locked parts with the `_locked` file.

Depends on: `art-cf-planicons` e5863e6 and `art-cfatt` 183bd67 both merged first. Buffy owns the merges.

Test: same suite. `CFAttachments.has_icon()` true for all 19 parts at 64 and 32, and every part's `icon_path()` file exists after the import; a slot icon file exists for all 6 slots through `SLOT_ART`; the plan screen still draws 19 text names when the art folder is missing (keep the current fallback test).

## Job 4: a 4X reticle of its own

Fourth, because it is art plus one mapping line, and job 5 draws it.

Files touched:

- Art: one new file in `freebuff/art-cf-reticles` cb590dd, `reticle_optic_scope4` at 128 and 64, drawn like `reticle_optic_scope` but with the 4X marks. Artist's branch.
- `data/attachments.gd`: change `RETICLE_FOR_PART["optic_scope4"]` to `reticle_optic_scope4` once that file is merged.
- If the shared mark is accepted instead, no art and no change: close this job as "accepted shared scope mark" in the room.

Depends on: `art-cf-reticles` cb590dd merged, plus the new file. Nothing else.

Test: same suite. One check that `reticle_for("optic_scope2")` and `reticle_for("optic_scope4")` differ when the file exists, and that both files resolve under `res://art/cfreticle`.

## Job 5: make a scope do something

Last, because it needs the ids from job 2, the weapon check from job 1 and the reticle from job 4, and because it changes the fight.

Decision required from Jameson before this starts: zoom only, reticle only, or both. It changes what the player sees and how the fight reads, so it is a player rule.

Files touched, if both:

- `sim/sim_world.gd`: read `player_attachments` (line 142) once at mission start into a small table of the player unit's effects. Nothing else in the file changes.
- A new `data/attachment_effects.gd` (`CFAttachmentEffects`): the one place that turns a part id into numbers. Optics set `zoom` (iron and red dot 1.0, 2X 2.0, 4X 4.0) and `reticle`; muzzle, under, mag and stock start with no numeric effect and say so.
- `main.gd`: `_fit_zoom()` (line 539) and the zoom clamp (line 652) take the optic multiplier for the player camera. The clamp is `_min_zoom()` to 2.25 today; with a 4X scope the top has to move up, which is the number Jameson has to set.
- `ui/game_ui.gd`: draw the reticle from `reticle_for()` in the new `CFAttachmentEffects` table at the screen centre when the player aims, using `art/cfreticle` 128 at 1080 wide.
- `sim/soldier.gd` or the player fire path in `sim_world.gd` (`_soldier_fire_one_shot`, line 4530): spread from the optic and muzzle, if Jameson wants parts to change accuracy. Off by default.

Depends on: `art-cf-reticles` cb590dd (and job 4's file) merged, job 1 and job 2 landed.

Test: new suite `tests/run_cf_attach_apply_tests.gd`, plus one run in `tests/run_tests.gd`. Checks: a 4X scope changes the camera zoom top and the 2X does not; the reticle name matches the optic; a plan with no optic leaves every value at the base; a saved plan with a part the weapon does not allow never reaches the zoom table; the player's own zoom clamp never drops under `_min_zoom()`.

## Order, in one line

1 weapon check (no art) → 2 one id set (no art) → 3 plan icons (needs e5863e6 and 183bd67) → 4 4X reticle (needs cb590dd plus one file) → 5 scope behaviour (needs 1, 2, 4 and a decision from Jameson).

Jobs 1 and 2 can run at the same time by different people if they touch separate hunks of `data/attachments.gd`; job 2 adds constants at the top, job 1 adds two functions near `parts()`. Jobs 3, 4 and 5 each need the one before them.
