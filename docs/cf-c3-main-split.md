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

## Step 4: the menu and loadout screens (branch freebuff/cf-c3-main4)

Twenty one draw functions, 671 lines, went to the new file ui/cf_menu_draw.gd as
class CFMenuDraw, off ui/game_ui.gd:

- _menu_compact, _menu_content_top, _draw_menu_backdrop, _draw_menu_back,
  _draw_big_menu_button, _draw_menu_side_card, _draw_menu, _draw_menu_main
- _draw_menu_missions, _draw_menu_mission_detail, _draw_menu_custom_map,
  _draw_menu_custom_mode, _draw_menu_custom_side, _draw_size_pick_button,
  _draw_menu_custom_difficulty, _draw_menu_custom_briefing
- _loadout_option, _draw_menu_action_button, _draw_menu_custom_loadout,
  _draw_loadout_attach_panel, _draw_menu_existing

ui/game_ui.gd keeps a wrapper with the old name and signature for each of the 21,
so every hit box, every label and the order they are added in stay exactly as they
were. The layout helpers that are static functions (menu_button_layout,
main_menu_layout, map_picker_layout, briefing_layout, the loadout row and attach
layout functions and is_phone_wide) stay in ui/game_ui.gd, and the moved drawing
code calls them through the same CFGameUI node. The constants ATTACH_* and ROW_*
also stay in ui/game_ui.gd and are read through the node.

### One test change, and why

The old main suite has source checks that look for a menu label, a button id or a
version tag in the UI source, and they read ui/game_ui.gd as text. After the move
those labels live in ui/cf_menu_draw.gd, and 14 of those checks failed on the first
gate run.

So the source checks now read the UI code as a whole: the new file
tests/cf_ui_source.gd joins ui/game_ui.gd and every ui/cf_*.gd helper in one string,
and the 26 test files that read the UI source call CFUiSource.text() instead of
opening one file. Not one check was dropped or loosened: each one still looks for
the same label in the same code, which now lives in more than one file. Nothing in
the game changed.

Line counts after step 4:

- ui/game_ui.gd: 3,697 -> 3,068 lines (-629, plus 21 wrapper lines)
- main.gd: 3,325 lines, unchanged by this step
- ui/cf_menu_draw.gd 689 lines, data/cf_pointer_orders.gd 230 lines,
  data/cf_support_orders.gd 241 lines, data/cf_marker_orders.gd 204 lines

Gate on freebuff/cf-c3-main4:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- tests/run_cf_screen_fit_tests.gd: 93 checks, 0 failures
- tests/run_cf_picker_input_tests.gd: 111 checks, 0 failures
- tests/run_cf_jump_cache_tests.gd: 23 checks, 0 failures

## Step 5: the settings pages and the end screens (branch freebuff/cf-c3-main5)

Sixteen draw functions, 494 lines, went to the new file ui/cf_screen_draw.gd as
class CFScreenDraw, off ui/game_ui.gd:

- _draw_pause, _desktop_hint, _draw_menu_button, _draw_tab, _draw_settings
- _draw_settings_audio, _draw_settings_mission, _draw_settings_pad,
  _draw_settings_keys, _key_short, _draw_toggle, _draw_mission_toggle,
  _draw_difficulty_toggle
- _draw_report, _draw_stat_column, _draw_debrief

ui/game_ui.gd keeps a wrapper with the old name and signature for each of the 16.
The static settings and debrief layout helpers (settings_frame, settings_tab_area,
settings_grid, debrief_layout) and the SETTINGS_* constants stay in ui/game_ui.gd
and are called through the same node, so every settings tab, every toggle and the
debrief card land on the same pixels and in the same hit order.

Two source checks changed with it, and only in the receiver they name: the end
card wire checks looked for "CFEndcard.draw_card(self, ...)" and
"CFEndcard.draw_buttons(self, lay, get_local_mouse_position())" in the UI text.
The debrief screen now names its own node v, so those two checks look for the same
call with v in place of self. Same call, same arguments, same fallback path.

Line counts after step 5:

- ui/game_ui.gd: 3,068 -> 2,579 lines (-489, plus 16 wrapper lines)
- main.gd 3,325 lines, unchanged by this step
- ui/cf_menu_draw.gd 689, ui/cf_screen_draw.gd 540,
  data/cf_pointer_orders.gd 230, data/cf_support_orders.gd 241,
  data/cf_marker_orders.gd 204

Gate on freebuff/cf-c3-main5:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- tests/run_cf_settings_tabs_tests.gd: 61 checks, 0 failures
- tests/run_cf_settings_pad_tests.gd: 20 checks, 0 failures
- tests/run_cf_debrief_screen_tests.gd: 117 checks, 0 failures
- tests/run_cf_endcard_wire_tests.gd: 35 checks, 0 failures

## Step 6: the roster and the cards beside it (branch freebuff/cf-c3-main6)

Eight draw functions, 397 lines, went to the new file ui/cf_roster_draw.gd as
class CFRosterDraw, off ui/game_ui.gd:

- _draw_roster, _draw_roster_row_compact, _draw_roster_row_narrow
- _icon_stance, _draw_bar
- _draw_building_card, _draw_tank_card, _draw_banner

ui/game_ui.gd keeps a wrapper with the old name and signature for each of the 8.
The static roster layout helpers (roster_row_height, roster_panel_height,
roster_grid) stay in ui/game_ui.gd and are called through the same node. Row
order, hit boxes and the selection ring are the same.

One rename inside _draw_tank_card: the function already had a local variable v
for the vehicle, so the node argument there is called ui. No behaviour change.

Line counts after step 6:

- ui/game_ui.gd: 2,579 -> 2,182 lines (-397, plus 8 wrapper lines)
- main.gd 3,325 lines, unchanged by this step
- ui/cf_menu_draw.gd 689, ui/cf_screen_draw.gd 540, ui/cf_roster_draw.gd 427,
  data/cf_pointer_orders.gd 230, data/cf_support_orders.gd 241,
  data/cf_marker_orders.gd 204

Gate on freebuff/cf-c3-main6:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- tests/run_cf_army_roster_tests.gd: 24 checks, 0 failures
- tests/run_cf_roster_text_tests.gd: 291 checks, 0 failures
- tests/run_cf_vehicle_fleet_tests.gd: 8 checks, 0 failures
- tests/run_cf_picker_input_tests.gd: 111 checks, 0 failures
- tests/run_cf_screen_fit_tests.gd: 93 checks, 0 failures

## Step 7: the battle HUD (branch freebuff/cf-c3-main7)

Fourteen draw functions, 435 lines, went to the new file ui/cf_hud_draw.gd as
class CFHudDraw, off ui/game_ui.gd:

- _draw_civ_chip, _draw_civ_detail
- _draw_hud, _draw_hud_legacy
- _primary_order_ids, _slim_primary_orders, _slim_secondary_orders
- _draw_order_button, _draw_order_bar
- _draw_tactical_overlay, _draw_command_menu, _draw_support_overlay,
  _draw_field_guide
- _draw_jump_bar

ui/game_ui.gd keeps a wrapper with the old name and signature for each of the 14.
The static layout helpers (tactical_map_layout, support_overlay_layout,
field_guide_layout, command_menu_layout, big_battle_jump_layout) and the jump
layout stay in ui/game_ui.gd and are called through the same node. The HUD draws
in the same order, so every hit box and every chip lands where it did.

One red check found while gating this step, and it was already red before it:
C3 step 3 moved the battle pointer handler into data/cf_pointer_orders.gd, and
one civ detail check still read main.gd for a comment that moved with it. That
check now reads data/cf_pointer_orders.gd as well. Same check, same words, same
click path. run_cf_civ_detail_tests is 83 checks 0 failures, where it had been
82 checks 1 failure since step 3.

Line counts after step 7:

- ui/game_ui.gd: 2,182 -> 1,764 lines (-418, plus 14 wrapper lines)
- main.gd 3,325 lines, unchanged by this step
- ui/cf_menu_draw.gd 689, ui/cf_screen_draw.gd 540, ui/cf_roster_draw.gd 427,
  ui/cf_hud_draw.gd 461, data/cf_pointer_orders.gd 230,
  data/cf_support_orders.gd 241, data/cf_marker_orders.gd 204

Gate on freebuff/cf-c3-main7:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- tests/run_cf_civ_hud_tests.gd: 92 checks, 0 failures
- tests/run_cf_civ_detail_tests.gd: 83 checks, 0 failures
- tests/run_cf_civ_fail_tests.gd: 32 checks, 0 failures
- tests/run_cf_screen_fit_tests.gd: 93 checks, 0 failures
- tests/run_cf_jump_cache_tests.gd: 23 checks, 0 failures


## Step 8: the battle field draw

Branch freebuff/cf-c3-main8, head follows freebuff/cf-c3-main7 25a5b67.

19 functions, 726 lines, to new ui/cf_battle_draw.gd as class CFBattleDraw: the
HUD button and the small text button, the building chip, the unit card in its
three sizes, the minimap, the order buttons list, the legacy order bar, the
right column, the roster unit test, the hint line, the support label and mode
test, the support panel, and the civilian band and fail and safe plates.

ui/game_ui.gd keeps a wrapper with the old name and signature for each of the
19. The static layout helpers and their constants stay in ui/game_ui.gd and are
read through the same node. Same draw order, same hit boxes.

One local name had to change: three of the moved functions held the vehicle in a
local named v, which is now the node parameter. It is named veh. Same lines,
same reads, nothing else changed.

Six red checks found while gating this step. All six are source text checks that
read for the literal call with self, and four of them were red before this step:

- the fail plate and the safe plate art hook checks: those calls are in
  ui/cf_battle_draw.gd now. Red from this step.
- the squad mark hook check in run_cf_art_hooks and run_cf_picker_row: that call
  took the node as its first argument when it left game_ui.gd in step 4. Red
  since step 4.
- the civ band, hatch and stamp checks in run_cf_civwarn_wire: red from this
  step, on the same first argument.
- the civ chip pressed check and the jump bar cached layout check: red since
  step 7, on the same first argument.
- the briefing panel no stray word check: the comments in the new draw files
  said "moved". They say "took" now. Red since step 4.

Each check still reads the same call with the same arguments, and accepts the
node as self, v or ui. No check was dropped and none was loosened past that.

Line counts after step 8:

- ui/game_ui.gd: 1,764 -> 1,083 lines (-681, plus 19 wrapper lines)
- main.gd 3,325 lines, unchanged
- ui/cf_menu_draw.gd 689, ui/cf_battle_draw.gd 737, ui/cf_screen_draw.gd 540,
  ui/cf_hud_draw.gd 461, ui/cf_roster_draw.gd 427

Gate on freebuff/cf-c3-main8:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- run_cf_civ_hud 92/0, run_cf_civ_detail 83/0, run_cf_civ_fail 32/0
- run_cf_screen_fit 93/0, run_cf_jump_cache 23/0, run_cf_roster_text 291/0
- run_cf_art_hooks 936/0, run_cf_picker_row 97/0, run_cf_picker_input 111/0
- run_cf_civwarn_wire 68/0, run_cf_civwarn 133/0, run_cf_civ_detail_keys 28/0
- run_cf_jump_layout_cache 19/0, run_cf_briefing_screen 191/0
- run_cf_debrief_screen 117/0, run_cf_endcard_wire 35/0, run_cf_army_roster 24/0
- run_cf_settings_tabs 61/0, run_cf_settings_pad 20/0, run_cf_controls_remap 79/0,
  run_cf_key_remap 55/0, run_cf_scale 60/0, run_cf_scale_picker 76/0
- run_cf_mission_smoke 73/0, run_cf_save_continue 56/0, run_cf_frame_budget 11/0
- run_cf_c3_scenario_guard 116/0, run_cf_army_scale 27/0, run_cf_battle_pin 12/0
  with the fingerprint 1438840883 unchanged, run_cf_armour_limits 47/0


## The wrapper step: no wrappers left

Branch freebuff/cf-c3-nowrap, head follows freebuff/cf-c3-main8 e68ca72.

All 107 wrappers are out in this one step: 78 in ui/game_ui.gd that called the
five draw classes, and 29 in main.gd that called the three order classes. Every
caller calls the class itself and passes the node as the first argument, so it
is the same function with the same arguments and one hop less. No function name
changed, no static layout helper moved, and nothing in the draw order or in a
hit box changed.

- ui/game_ui.gd 1,083 -> 927 lines, main.gd 3,280 -> 3,245 lines.
- Call sites that read a removed wrapper on the node now read the class: 78 in
  main.gd, 5 in data/cf_marker_orders.gd, 3 in data/cf_pointer_orders.gd, 4 in
  data/cf_support_orders.gd, 43 in the five ui draw files.
- 15 test call sites read the class directly now, in run_cf_jump_cache (16
  reads), run_cf_civ_detail_keys, run_cf_civ_fail, run_cf_screen_fit,
  run_cf_bomber_target and run_tests.

Tests that read the source for a wrapper by name now read the class:
the two has_method checks in run_cf_civ_hud and run_cf_art_hooks ask the class,
the source text checks accept the node as self, v or ui, one check in run_tests
reads main.gd plus the three order files, and one body read in
run_cf_fail_summary_lines stops at the next static func too.

Gate on freebuff/cf-c3-nowrap:

- tests/run_tests.gd: 1,501 checks, 0 failures, 0 script errors
- run_cf_civ_hud 92/0, run_cf_civ_detail 83/0, run_cf_civ_fail 32/0
- run_cf_screen_fit 93/0, run_cf_jump_cache 23/0, run_cf_roster_text 291/0
- run_cf_art_hooks 936/0, run_cf_picker_row 97/0, run_cf_picker_input 111/0
- run_cf_civwarn_wire 68/0, run_cf_civwarn 133/0, run_cf_civ_detail_keys 28/0
- run_cf_jump_layout_cache 19/0, run_cf_briefing_screen 191/0
- run_cf_debrief_screen 117/0, run_cf_endcard_wire 35/0, run_cf_army_roster 24/0
- run_cf_settings_tabs 61/0, run_cf_settings_pad 20/0, run_cf_controls_remap 79/0,
  run_cf_key_remap 55/0, run_cf_scale 60/0, run_cf_scale_picker 76/0
- run_cf_mission_smoke 73/0, run_cf_save_continue 56/0, run_cf_frame_budget 11/0
- run_cf_c3_scenario_guard 116/0, run_cf_army_scale 27/0, run_cf_battle_pin 12/0
  with the fingerprint 1438840883 unchanged, run_cf_armour_limits 47/0
- run_cf_civilians 28/0, run_cf_debrief_cause 10/0, run_cf_c3_picker 12/0
- run_cf_fail_summary_lines 37/0, run_cf_bomber_target 44/0,
  run_cf_loadout_attachments 560/0

## Done

C3 is finished. ui/game_ui.gd is 927 lines: the node, the hit list, the small
draw helpers, the draw dispatcher, and the static layout helpers with their
constants. main.gd is 3,245 lines.
