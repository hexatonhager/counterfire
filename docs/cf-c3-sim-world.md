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

## Step 2: cover spots

Branch `freebuff/cf-c3-world-step2`, off the step 1 head a3cd28d. New file
`sim/cf_world_spots.gd`, `class_name CFWorldSpots`, 213 lines: the spot layout
a map builds (`generate`, `generate_interior_spots`, `add_spots_for_rect`,
`try_add_spot`, `append_interior_spot`), the two grids that keep spot checks
cheap (`build_spot_valid_grid`, `rebuild_spot_grid`, `spot_cell`) and the
validity tests (`spot_valid`, `interior_spot_clear`, `near_outer_door`).

The ten old names stay on `SimWorld` as one line wrappers, so no call site
changes. `_spot_grid`, `_sv_covers` and `_sv_blds` stay on the world; the two
cell sizes live in `CFWorldSpots` as `SPOT_GRID_CELL` and `SPOT_VALID_CELL`,
and the one place in the nav code that used the cell size reads
`CFWorldSpots.SPOT_GRID_CELL`. The window loop variable inside
`generate_interior_spots` is named `win`, so it cannot be mistaken for the
world argument.

`sim/sim_world.gd`: 9,511 lines before, 9,345 after. No public name moved, no
save or load code touched, no spot, cover or count changed.

Tests: main suite 1,501 passed, 0 failed. Only the main suite names these
functions, so it is the check.

## Step 3: projectiles

Branch `freebuff/cf-c3-world-step3`, off the step 2 head 7757f46. New file
`sim/cf_world_shots.gd`, `class_name CFWorldShots`, 441 lines: the whole
shooting path a fired round takes, `_make_projectile`, `_update_projectiles`,
`_update_bullet`, `_update_explosive`, `_on_local_damage`, `_dud`,
`_detonate`, `_damage_building` and `_spawn_explosion_effects`.

The nine old names stay on `SimWorld` as one line wrappers, so no call site
changes. Round order, damage order, the world's own random number generator and
every damage number do not move. Save and load state are not touched.

`sim/sim_world.gd`: 9,345 lines before, 8,949 after.

Tests: main suite 1,501 passed, 0 failed. The three suites that name these
functions: run_cf_ct_launcher_speed 25/0, run_cf_special_squads 74/0,
run_cf_squad_deploy 39/0.

## Step 4: special squads

Branch `freebuff/cf-c3-world-step4`, off the step 3 head a5faf15. New file
`sim/cf_world_special.gd`, `class_name CFWorldSpecial`, 204 lines: the suicide
bomber's walk to his target and the heavy blast at his feet.
`_update_bombers`, `_bomber_in_contact`, `_bomber_target`, `_ai_bomber_target`,
`_bomber_cell_reachable`, `_bomber_candidates`, `_nearest_bomber_target`,
`_detonate_bomber`, and the three the player's pick goes through,
`unit_bomber_ready`, `unit_bomber_waiting` and `order_bomber_target`.

Eleven old names stay on `SimWorld` as one line wrappers, main.gd's calls
included, so no call site changes. The bomber's own fields stay on the soldier.
`_update_soldier_movement` is every soldier's movement, not the bomber's, so it
stays where it is. The reach constant moves with the bomber code as
`CFWorldSpecial.BOMBER_SPOT_REACH_M`.

`sim/sim_world.gd`: 8,950 lines before, 8,794 after. Save and load state are not
touched.

Tests: main suite 1,501 passed, 0 failed. run_cf_special_squads 72/0,
run_cf_squad_deploy 39/0, run_cf_bomber_ai_pick 26/0, run_cf_bomber_target 44/0.

## Step 5: spotting and line of sight

Branch `freebuff/cf-c3-world-step5`, off the step 4 head b657dd3. New file
`sim/cf_world_sight.gd`, `class_name CFWorldSight`, 631 lines, sixteen
functions: `has_los`, `_has_los_uncached`, the block index under it
(`_invalidate_los`, `_current_tank_code`, `_ensure_block_index`,
`_add_block_rect`, `_collect_block_cell`, `_block_candidates`), the spotting
pass (`_refresh_spotting`, `_refresh_spotting_grand`, `_note_contact`,
`_refresh_unit_spot_state`, `_update_spot_timers`) and the per-soldier and tank
sight tests (`_can_soldier_spot_target`, `_can_soldier_spot_tank`,
`_tank_can_spot_soldier`).

The sixteen old names stay on `SimWorld` as one line wrappers, so no call site
changes. The block index and its ten declarations (`BLOCK_CELL`, `_block_cells`,
`_block_rects`, `_block_blds`, `_block_parts`, `_block_sig`,
`_block_covers_serial`, `_block_epoch`, `_block_seen`, `_block_stamp`) stay on
the world, so a cache warmed before the cut is the same after it. Spotting order
and the world's own random number generator use do not move.

`sim/sim_world.gd`: 8,794 lines before, 8,230 after. Save and load state are not
touched.

Tests: main suite 1,501 passed, 0 failed. run_cf_body_alarm 25/0,
run_cf_special_squads 72/0, run_cf_bomber_target 44/0.

## Where the split stands

Steps 1 to 5 are done. `sim/sim_world.gd` went from 9,573 lines to 8,230. Stop
here and report, as the plan says. Step 6 would be orders.

## Step 6: orders

Branch `freebuff/cf-c3-world-step6`, off the step 5 head 886d870. New file
`sim/cf_world_orders.gd`, `class_name CFWorldOrders`, 401 lines, thirteen
functions: `set_unit_hold_fire`, `set_unit_prone`, `release_cover_for_unit`,
`issue_move_order`, `_clear_area_fire`, `issue_hold_order`, `order_suppress`,
`order_rally`, `supply_point_for_team`, `order_resupply`, `_update_unit_timers`,
`issue_fire_order` and `_nearest_spotted_enemy_pos`.

The thirteen old names stay on `SimWorld` as one line wrappers, so no call site
changes. `issue_move_order` is the large one at 196 lines and keeps every path,
cover and stance call on the world in the same order, so a unit walks the same
route as before. No declarations moved: the step has no fields or constants of
its own.

`sim/sim_world.gd`: 8,230 lines before, 7,887 after. Save and load state are not
touched.

Tests: main suite 1,501 passed, 0 failed. run_cf_ct_launcher_speed 25/0,
run_cf_squad_deploy 39/0, run_cf_special_squads 72/0, run_cf_body_alarm 25/0.

## Step 7: soldier combat

Branch `freebuff/cf-c3-world-step7`, off the step 6 head 7112952. New file
`sim/cf_world_soldier_combat.gd`, `class_name CFWorldSoldierCombat`, 585 lines,
ten functions: `_start_reload`, `_try_close_throw`, `_update_soldier_combat`,
`_pick_soldier_target`, `_soldier_target_still_valid`, `_soldier_target_pos`,
`_soldier_fire_one_shot`, `apply_damage_to_soldier`, `_down_soldier` and
`_kill_soldier`.

The ten old names stay on `SimWorld` as one line wrappers, so no call site
changes, `apply_damage_to_soldier` included, which is the busiest of them.

Two rules learned here and used from now on. The world argument is called `wd`
where a function already uses `w`, because five of the ten name a local weapon
dictionary `w` and a parameter of the same name is a parse error. And a moved
function keeps its trailing colon on the wrapper signature.

`sim/sim_world.gd`: 7,887 lines before and 7,348 after. Save and load state are not
touched.

One test change: `tests/run_cf_damage_table_tests.gd` used to read
`res://sim/sim_world.gd` as text and look for the table calls in it. It now reads
every script under `res://sim/` and looks in all of them, so it keeps holding as
the sim splits.

## Step 8: tank combat

Branch `freebuff/cf-c3-world-step8`, off the step 7 head e734dde. New file
`sim/cf_world_tank_combat.gd`, `class_name CFWorldTankCombat`, 611 lines,
twenty one functions: the vehicle combat updates and target picking
(`_update_vehicle_combat`, `_update_tank_combat`, `_pick_tank_target`,
`_pick_coax_target`, `_tank_cluster_aim`, `_tank_fire_shell`,
`_tank_fire_coax_shot`, `_pick_vehicle_main_target`, `_update_light_vehicle_combat`,
`_fire_light_main`), the module and brew up hits, the rocket and throwable hits,
and the calls the rest of the game makes for damage and death
(`_damage_tank`, `_destroy_tank`, `damage_vehicle_module`, `brew_up_vehicle`,
`_destroy_vehicle`, `_hit_tank_with_rocket`, `_hit_vehicle_with_throwable`,
`_vehicle_hold_fire`, `vehicle_shot_spread_deg`, `_friendly_near`,
`_apply_vehicle_module_hit`).

The twenty one old names stay on `SimWorld` as one line wrappers, so no call
site changes. No declarations moved.

`sim/sim_world.gd`: 7,348 lines before, 6,812 after. Save and load state are not
touched.

Tests: main suite 1,501 passed, 0 failed. run_cf_vehicle_fleet 8/0,
run_cf_damage_table 658/0, run_cf_ct_launcher_speed 25/0, run_cf_squad_deploy 39/0.

## Step 9: wounds, medics, morale and resupply

Branch `freebuff/cf-c3-world-step9`, off the step 8 head 841c010. New file
`sim/cf_world_wounds.gd`, `class_name CFWorldWounds`, 1,126 lines, thirty five
functions: wounds and bleeding, the medic's aid and revive, downed and carried
men, morale and suppression recovery, and resupply at a supply point. It is the
largest single cut so far.

The thirty five old names stay on `SimWorld` as one line wrappers, so no call
site changes. No declarations moved.

`sim/sim_world.gd`: 6,812 lines before, 5,807 after. Save and load state are not
touched.

Tests: main suite 1,501 passed, 0 failed. run_cf_art_hooks 936/0,
run_cf_damage_table 658/0, run_cf_roster_text 291/0, run_cf_squad_card_readout
166/0, run_cf_civilians 28/0.

## Step 10: scenario construction

Branch `freebuff/cf-c3-world-step10`, off the step 9 head. New file
`sim/cf_world_scenario.gd`, `class_name CFWorldScenario`, 639 lines, thirty five
functions: the map and unit build at mission start, the maps' buildings, cover
rows, objectives and civilians, the budget choices for the AI side, the duel and
grand forces, and the AI defender deploy entry.

The thirty five old names stay on `SimWorld` as one line wrappers, so no call
site changes. No declarations moved.

`sim/sim_world.gd`: 5,803 lines before, 5,281 after.

Proof, because this step runs once per mission and a mistake here is a wrong
map: a fingerprint of four missions with the fixed seed, each in defense, attack
and firefight, taken on the head before the cut and on the step 10 head. It
prints building count, soldier count, objective count, defender deploy count and
a hash of every building rect, every soldier position, team, unit and weapon.
All twelve lines are identical.

## The bug the fingerprint caught, on three branches

The cut made it, not the game, and it is fixed on each branch that made it.

String keys got renamed. The cut prefixes field names with the world argument,
and it did that inside string literals too. So the key `building` became
`w.building` in the shot events (step 3) and in the ramming breach event (step
9), and the keys `buildings`, `covers` and `objectives` became `w.buildings` and
so on in the map data read (step 10). The step 10 one was the serious one: the
objectives list came back empty, so defense missions deployed no defenders. The
suites did not see it because nothing asserted the event keys and no suite built
a defense mission with objectives.

Fixed in 47cac7b on step 3, ba0f7f5 on step 9, and in the step 10 branch. The cut
tool now edits code only and leaves string literals alone.

The lesson for the next cut: a green suite is not enough when code only moves.
Read the numbers on the old head and on the new head and compare them.
