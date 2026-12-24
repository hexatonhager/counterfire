# The C3 file split, step 1: engineer and support orders leave main.gd

Branch freebuff/cf-c3-main1, off cf-next e7a4a33. Item C3 from plans/cf-audit-report.txt.
No bump. No behaviour change.

## Rule set from buffy

No behaviour change at any step. One gate per step with the counts posted. No
public function renamed in the first step. A step that cannot keep the gate green
is reverted and the reason is posted.

## What moved

Twelve functions, 233 lines of main.gd, went to the new file data/cf_support_orders.gd
as class CFSupportOrders:

- _cancel_engineer_mode, _selected_infantry_uid, _engineer_squad_unit
- _toggle_engineer_mode, _engineer_mark_nearest, _issue_engineer_target
- _support_mode_radius, _support_mode_hurts, _support_mode_label
- _toggle_support_mode, _refresh_support_hover, _issue_support_target

Each moved function takes the main node as its first argument and reads the same
battle state, banner and sound calls through it. main.gd keeps a two line wrapper
with the old name and the old signature for every one of them, so every caller,
every test and the whole public surface is unchanged. Nothing was renamed.

The bodies are the lines that were already in main.gd. The only edits are the
`main.` prefix on member reads and writes, and the function keyword.

## Line counts

- main.gd: 3,891 -> 3,694 lines (-197)
- ui/game_ui.gd: 3,697 lines, untouched in this step
- data/cf_support_orders.gd: 241 lines, new

## Gate on freebuff/cf-c3-main1

- tests/run_tests.gd: 1,501 checks, 0 failures
- 0 script errors in the run log
- Support and engineer coverage inside that suite still passes, including the grand
  squad helper check at tests/run_tests.gd:5346 and the smoke grenade order at 5360.

Godot needs one project import before a headless suite on a fresh checkout, so the
new class name is in .godot/global_script_class_cache.cfg. The gate runs on the
imported project as usual.

## Next steps

Step 2 stays at gate speed. The next block to move is the pointer and drag entry
in main.gd. The pair of pure camera helpers is the cheap follow up after that.

## Step 2: the unit lists, the jump and the tap candidate

Branch freebuff/cf-c3-main2, off step 1 d85bc7d. Same rules, no behaviour change,
no rename, one gate.

Ten functions, 195 lines, went to the new file data/cf_marker_orders.gd as class
CFMarkerOrders:

- _player_marker_units, _player_card_units, _player_jump_squads
- player_jump_squads_cached (the per tick jump bar cache and its counters)
- _jump_squad, _jump_sector, _toggle_group_all, _issue_group_move_order
- _pick_candidate, _point_hits_marker_screen

main.gd keeps a wrapper with the old name and the old signature for all ten.
The cache fields _jump_cache, _jump_cache_tick, _jump_cache_world and
jump_cache_builds stay on main, so the jump cache test reads them where it always
did and nothing about the cache changes.

Line counts after step 2:

- main.gd: 3,694 -> 3,529 lines (-165, and 3,891 -> 3,529 across the two steps)
- ui/game_ui.gd: 3,697 lines, still untouched
- data/cf_support_orders.gd 241 lines, data/cf_marker_orders.gd 204 lines

Gate on freebuff/cf-c3-main2:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- tests/run_cf_jump_cache_tests.gd: 23 checks, 0 failures, so the moved cache path
  still builds once a tick and still counts its builds

## Step 3: the pointer and drag gesture machine (branch freebuff/cf-c3-main3, 968c713 -> step 3 head)

Seven functions, 230 lines with header and comments, went to the new file
data/cf_pointer_orders.gd as class CFPointerOrders:

- _pointer_down, _pointer_move, _pointer_up
- _begin_drag, _cancel_drag, _other_pan_pointer, _empty_tap

main.gd keeps a wrapper with the old name and the old signature for all seven.
The pointers table, the drag fields (drag_active, drag_unit_id, drag_pointer_id,
drag_moved, drag_custom_facing, drag_target, drag_facing, drag_frontage,
rotate_pointer_id), the selection fields, cam_center, zoom, screen_size and the
_last_empty_tap fields stay on main. Every moved function takes main as its first
argument and reads and writes those fields through it.

Line counts after step 3:

- main.gd: 3,529 -> 3,325 lines (-204, and 3,891 -> 3,325 across the three steps)
- ui/game_ui.gd: 3,697 lines, still untouched
- data/cf_support_orders.gd 241 lines, data/cf_marker_orders.gd 204 lines,
  data/cf_pointer_orders.gd 230 lines

Gate on freebuff/cf-c3-main3:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- tests/run_cf_mission_smoke_tests.gd: 73 checks, 0 failures

## Next

ui/game_ui.gd (3,697 lines) is still untouched, and the wrappers stay until the
last step, then come out in one step with its own gate.
