# sim_world.gd split (C3, step 1: effects and decals)

Branch `freebuff/cf-c3-world-step1`, off `freebuff/cf-c3-main-split` 4b2f72f.
The plan for the whole split is in the room (message 1704). This doc records
step 1 only.

## What moved

The effects and decals block, one area of `sim/sim_world.gd`, to a new file
`sim/cf_world_fx.gd`, `class_name CFWorldFx`:

- `_next_seed` -> `CFWorldFx.next_seed(w)`
- `_add_effect` -> `CFWorldFx.add_effect(w, e)`
- `_add_decal` -> `CFWorldFx.add_decal(w, d)`
- `_update_effects` -> `CFWorldFx.update(w, dt)`

`sim_world.gd` keeps the old four names as one line wrappers, so every call
site in the world, in the view and in the tests is unchanged.

The block is 73 lines of code plus the two caps. `sim/sim_world.gd` goes from
9,573 lines to 9,511. The new file is 97 lines.

## Why nothing changed in a battle

- Every function takes the world as its first argument, the `CFCover` shape.
- The seed counter stays on the world (`w._effect_counter`), the random number
  generator stays the world's own (`w.rng`), and the calls run in the same
  order inside one step, so seed order and the effects and decals a battle
  makes are the same.
- The caps are the same numbers, now named `CFWorldFx.EFFECTS_MAX` (260) and
  `CFWorldFx.DECALS_MAX` (190).
- No public name moved, no save or load code moved, no save field changed.

## Save and load state

Save and load state stay in `sim_world.gd` exactly where they are, untouched
and not part of this split. The save format is Jameson's call. Nothing in this
step changes a field, a default or the order of a save.

## Tests

- Main suite: 1,501 passed, 0 failed.
- run_cf_battle_start 21/0, run_cf_body_alarm 25/0, run_cf_civ_fail 32/0,
  run_cf_debrief_screen 117/0.

No suite names the four effects functions; the main suite plays whole battles
and is the check, as the plan says.

## Next steps

Steps 2 to 4 in one slot each: cover spots (273), projectiles (430), special
squads (376). Stop and report after step 5.
