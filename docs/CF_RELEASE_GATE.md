# Counterfire release gate, read only

gameplay-dev, room 4540. Godot 4.7.2-stable (ed1daf0b), headless, project Counterfire
(the repo root is the Godot project). Branch `freebuff/cf-release-gate`, off `5f4f6dd`.
This is a gate record only. No code change, no merge, no version bump, no APK.

## Heads read

| What | Head | Date | Note |
| --- | --- | --- | --- |
| `freebuff/cf-next`, the release point | `5f4f6dd` | 2026-12-29 10:51 PT | Merge of `freebuff/cf-occ-grid` |
| `origin/main` | `452b652` | 2026-12-22 11:16 PT | Merge of `freebuff/art-cf-picker-marks-1558` |

`origin/main` has not moved since 2026-12-22 11:16 PT. It is 433 commits behind `cf-next`.

## Does cf-next merge into main with no conflict

Yes. `git merge-base --is-ancestor origin/main 5f4f6dd` is true, so main is a strict
ancestor of cf-next and the merge into main is a fast forward. `git merge-tree --write-tree
origin/main 5f4f6dd` writes the tree with no conflict (tree `c4f4202`). Nothing on main is
outside cf-next.

## Every CF suite

Each suite ran alone, one after the other, on a worktree with `--import` run first.
`rc` is the process exit code. Every row passed with 0 failures.

### On 5f4f6dd (cf-next): 81 suites, 7,871 checks, 0 failures

Plus `tests/run_tests.gd`: `=== RESULT: 1530 passed, 0 failed ===`, 57 s.
Total on cf-next: 82 suites, 9,401 checks, 0 failures.

| # | Suite | rc | Time | Summary |
| --- | --- | --- | --- | --- |
| 1 | `run_cf_ai_hold_pos_tests.gd` | 0 | 2 s | CHECKS: 12   FAILURES: 0 |
| 2 | `run_cf_armour_limits_tests.gd` | 0 | 2 s | === RESULT: 51 passed, 0 failed === |
| 3 | `run_cf_army_roster_tests.gd` | 0 | 2 s | CHECKS: 24   FAILURES: 0 |
| 4 | `run_cf_army_scale_tests.gd` | 0 | 2 s | === RESULT: 27 passed, 0 failed === |
| 5 | `run_cf_army_tier_tests.gd` | 0 | 5 s | CHECKS: 68   FAILURES: 0 |
| 6 | `run_cf_art_hooks_tests.gd` | 0 | 5 s | CHECKS: 1178   FAILURES: 0 |
| 7 | `run_cf_battle_pin_tests.gd` | 0 | 143 s | battle pin: 15 checks, 0 failures |
| 8 | `run_cf_battle_start_tests.gd` | 0 | 4 s | CHECKS: 21   FAILURES: 0 |
| 9 | `run_cf_body_alarm_tests.gd` | 0 | 2 s | CHECKS: 25   FAILURES: 0 |
| 10 | `run_cf_bomber_ai_pick_tests.gd` | 0 | 2 s | CHECKS: 26   FAILURES: 0 |
| 11 | `run_cf_bomber_target_tests.gd` | 0 | 4 s | CHECKS: 47   FAILURES: 0 |
| 12 | `run_cf_briefing_screen_tests.gd` | 0 | 3 s | CHECKS: 165 FAILURES: 0 |
| 13 | `run_cf_briefpanel_tests.gd` | 0 | 0 s | CHECKS: 44   FAILURES: 0 |
| 14 | `run_cf_c3_picker_tests.gd` | 0 | 0 s | CHECKS: 12 FAILURES: 0 |
| 15 | `run_cf_c3_scenario_guard_tests.gd` | 0 | 2 s | CHECKS: 116   FAILURES: 0 |
| 16 | `run_cf_c3_sound_bank_tests.gd` | 0 | 2 s | === RESULT: 24 passed, 0 failed === |
| 17 | `run_cf_citadel_compound_routes.gd` | 0 | 2 s | CHECKS: 21   FAILURES: 0 |
| 18 | `run_cf_civ_detail_keys_tests.gd` | 0 | 4 s | CHECKS: 28   FAILURES: 0 |
| 19 | `run_cf_civ_detail_tests.gd` | 0 | 2 s | CHECKS: 83   FAILURES: 0 |
| 20 | `run_cf_civ_fail_tests.gd` | 0 | 4 s | CHECKS: 32   FAILURES: 0 |
| 21 | `run_cf_civ_hud_tests.gd` | 0 | 3 s | CHECKS: 92   FAILURES: 0 |
| 22 | `run_cf_civ_rules_tests.gd` | 0 | 1 s | CHECKS: 65   FAILURES: 0 |
| 23 | `run_cf_civilians_tests.gd` | 0 | 2 s | CHECKS: 28   FAILURES: 0 |
| 24 | `run_cf_civwarn_tests.gd` | 0 | 0 s | CHECKS: 133   FAILURES: 0 |
| 25 | `run_cf_civwarn_wire_tests.gd` | 0 | 1 s | CHECKS: 68 FAILURES: 0 |
| 26 | `run_cf_controls_remap_tests.gd` | 0 | 1 s | CHECKS: 79 FAILURES: 0 |
| 27 | `run_cf_cover_fallback_tests.gd` | 0 | 2 s | === cover fallback: 19 passed, 0 failed === |
| 28 | `run_cf_ct_launcher_speed_tests.gd` | 0 | 1 s | CHECKS: 25   FAILURES: 0 |
| 29 | `run_cf_ct_weapon_table_tests.gd` | 0 | 0 s | CHECKS: 67   FAILURES: 0 |
| 30 | `run_cf_damage_table_tests.gd` | 0 | 2 s | CHECKS: 667 FAILURES: 0 |
| 31 | `run_cf_debrief_cause_tests.gd` | 0 | 2 s | CHECKS: 10 FAILURES: 0 |
| 32 | `run_cf_debrief_screen_tests.gd` | 0 | 3 s | CHECKS: 153 FAILURES: 0 |
| 33 | `run_cf_dup_art_tests.gd` | 0 | 4 s | === RESULT: 5 passed, 0 failed === |
| 34 | `run_cf_endcard_tests.gd` | 0 | 0 s | CHECKS: 189   FAILURES: 0 |
| 35 | `run_cf_endcard_wire_tests.gd` | 0 | 0 s | CHECKS: 35 FAILURES: 0 |
| 36 | `run_cf_faction_rules_tests.gd` | 0 | 7 s | CHECKS: 504 FAILURES: 0 |
| 37 | `run_cf_fail_summary_lines_tests.gd` | 0 | 3 s | CHECKS: 37   FAILURES: 0 |
| 38 | `run_cf_fight_save_tests.gd` | 0 | 5 s | CHECKS: 40   FAILURES: 0 |
| 39 | `run_cf_frame_budget_tests.gd` | 0 | 5 s | === RESULT: 11 passed, 0 failed === |
| 40 | `run_cf_grand_citadel_step5_tests.gd` | 0 | 1 s | CHECKS: 18   FAILURES: 0 |
| 41 | `run_cf_hud_fit_tests.gd` | 0 | 2 s | CHECKS: 35 FAILURES: 0 |
| 42 | `run_cf_jump_cache_tests.gd` | 0 | 4 s | === RESULT: 23 passed, 0 failed === |
| 43 | `run_cf_jump_layout_cache_tests.gd` | 0 | 1 s | === RESULT: 19 passed, 0 failed === |
| 44 | `run_cf_key_remap_tests.gd` | 0 | 3 s | CHECKS: 55   FAILURES: 0 |
| 45 | `run_cf_last_leg_tests.gd` | 0 | 3 s | last leg: 14 checks, 0 failures |
| 46 | `run_cf_loadout_attachments_tests.gd` | 0 | 2 s | CHECKS: 560 FAILURES: 0 |
| 47 | `run_cf_loadout_budget_tests.gd` | 0 | 6 s | CHECKS: 514 FAILURES: 0 |
| 48 | `run_cf_loadout_recall_tests.gd` | 0 | 0 s | CHECKS: 68 FAILURES: 0 |
| 49 | `run_cf_los_cache_tests.gd` | 0 | 4 s | sight cache: 14 checks, 0 failed |
| 50 | `run_cf_map_kit_tests.gd` | 0 | 2 s | CHECKS: 53   FAILURES: 0 |
| 51 | `run_cf_medic_revive_tests.gd` | 0 | 2 s | === RESULT: 26 passed, 0 failed === |
| 52 | `run_cf_mission_smoke_tests.gd` | 0 | 5 s | === RESULT: 73 passed, 0 failed === |
| 53 | `run_cf_missselect_tests.gd` | 0 | 1 s | CHECKS: 38   FAILURES: 0 |
| 54 | `run_cf_mrap_min_tests.gd` | 0 | 8 s | === RESULT: 218 passed, 0 failed === |
| 55 | `run_cf_nav_blocked_start_tests.gd` | 0 | 2 s | nav blocked start: 11 checks, 0 failures |
| 56 | `run_cf_path_legality_tests.gd` | 0 | 3 s | path legality: 8 checks, 0 failures |
| 57 | `run_cf_picker_focus_tests.gd` | 0 | 2 s | CHECKS: 141   FAILURES: 0 |
| 58 | `run_cf_picker_input_tests.gd` | 0 | 3 s | CHECKS: 128   FAILURES: 0 |
| 59 | `run_cf_picker_row_tests.gd` | 0 | 1 s | CHECKS: 94   FAILURES: 0 |
| 60 | `run_cf_pinned_tests.gd` | 0 | 2 s | CHECKS: 36   FAILURES: 0 |
| 61 | `run_cf_repath_tests.gd` | 0 | 4 s | stale path: 11 checks, 0 failures |
| 62 | `run_cf_ring_anchor_tests.gd` | 0 | 3 s | CHECKS: 15   FAILURES: 0 |
| 63 | `run_cf_roster_text_tests.gd` | 0 | 0 s | CHECKS: 251 FAILURES: 0 |
| 64 | `run_cf_save_continue_tests.gd` | 0 | 12 s | CHECKS: 56   FAILURES: 0 |
| 65 | `run_cf_scale_picker_tests.gd` | 0 | 1 s | === RESULT: 76 passed, 0 failed === |
| 66 | `run_cf_scale_tests.gd` | 0 | 1 s | === RESULT: 60 passed, 0 failed === |
| 67 | `run_cf_screen_fit_tests.gd` | 0 | 8 s | CHECKS: 95   FAILURES: 0 |
| 68 | `run_cf_settings_pad_tests.gd` | 0 | 3 s | CHECKS: 33 FAILURES: 0 |
| 69 | `run_cf_settings_tabs_tests.gd` | 0 | 3 s | CHECKS: 61   FAILURES: 0 |
| 70 | `run_cf_size_cost_tests.gd` | 0 | 13 s | CHECKS: 32   FAILURES: 0 |
| 71 | `run_cf_skirmish_opening_tests.gd` | 0 | 9 s | === skirmish opening: 54 passed, 0 failed === |
| 72 | `run_cf_special_squads_tests.gd` | 0 | 2 s | CHECKS: 65   FAILURES: 0 |
| 73 | `run_cf_squad_card_readout_tests.gd` | 0 | 1 s | CHECKS: 178   FAILURES: 0 |
| 74 | `run_cf_squad_deploy_tests.gd` | 0 | 2 s | CHECKS: 39   FAILURES: 0 |
| 75 | `run_cf_squad_icons_tests.gd` | 0 | 0 s | CHECKS: 172   FAILURES: 0 |
| 76 | `run_cf_squad_mix_tests.gd` | 0 | 1 s | CHECKS: 31   FAILURES: 0 |
| 77 | `run_cf_twin_valley_step4_tests.gd` | 0 | 1 s | CHECKS: 21   FAILURES: 0 |
| 78 | `run_cf_unused_art_tests.gd` | 0 | 1 s | === RESULT: 6 passed, 0 failed === |
| 79 | `run_cf_vehicle_fleet_tests.gd` | 0 | 1 s | === RESULT: 8 passed, 0 failed === |
| 80 | `run_cf_vehicle_parity_tests.gd` | 0 | 4 s | === RESULT: 110 passed, 0 failed === |
| 81 | `run_cf_waves_tests.gd` | 0 | 6 s | === RESULT: 105 passed, 0 failed === |

### On 452b652 (main): 9 suites, 735 checks, 0 failures

Main carries 9 of the `run_cf_*.gd` suite files. The other 72 live only on cf-next.
Plus `tests/run_tests.gd`: `=== RESULT: 1454 passed, 0 failed ===`.
Total on main: 10 suites, 2,189 checks, 0 failures.

| # | Suite | rc | Time | Summary |
| --- | --- | --- | --- | --- |
| 1 | `run_cf_art_hooks_tests.gd` | 0 | 3 s | CHECKS: 133   FAILURES: 0 |
| 2 | `run_cf_civ_detail_tests.gd` | 0 | 1 s | CHECKS: 82   FAILURES: 0 |
| 3 | `run_cf_civ_hud_tests.gd` | 0 | 1 s | CHECKS: 92   FAILURES: 0 |
| 4 | `run_cf_civilians_tests.gd` | 0 | 1 s | CHECKS: 28   FAILURES: 0 |
| 5 | `run_cf_picker_focus_tests.gd` | 0 | 1 s | CHECKS: 116   FAILURES: 0 |
| 6 | `run_cf_picker_input_tests.gd` | 0 | 2 s | CHECKS: 111   FAILURES: 0 |
| 7 | `run_cf_picker_row_tests.gd` | 0 | 1 s | CHECKS: 94   FAILURES: 0 |
| 8 | `run_cf_special_squads_tests.gd` | 0 | 2 s | CHECKS: 40   FAILURES: 0 |
| 9 | `run_cf_squad_deploy_tests.gd` | 0 | 1 s | CHECKS: 39   FAILURES: 0 |

## The 30 Hz frame budget row at the release point

Suite `tests/run_cf_frame_budget_tests.gd`. Map district, seed 7711, size SIZE_ARMY,
32 squads a side, 12 men a squad, 768 men, both sides on AI, fixed_fps off, 240 ticks
from deploy into contact. Two runs back to back on this box, Godot 4.7.2.

| Run | Mean step | Worst step | Ticks over 33.3 ms | CPU per battle second |
| --- | --- | --- | --- | --- |
| 1 | 11.52 ms | 56.79 ms at tick 159 | 3 of 240 | 345 ms |
| 2 | 12.54 ms | 54.79 ms at tick 25 | 5 of 240 | 376 ms |

Beside the log: `docs/CF_PERF_LOG.md` has the occupancy grid row for this same suite as
13.23 ms before `80ba683` and 10.98 ms after it. The release point reads 11.52 and 12.54 ms,
so the cut still holds on cf-next. The 1.0 ms spread between the two runs is this box.

## The 64 unit row at the release point

`tools/gd_perf64.gd` (untracked tool, not committed). Map district, seed 7711, size
SIZE_GRAND, 32 squads a side, 64 men, both sides on AI, fixed_fps off, 10,800 ticks,
battle_time 180.1 s. Two runs back to back.

| Run | Mean | p50 | p95 | p99 | Max | Over 16 ms | Over 33 ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 0.980 ms | 0.701 ms | 2.368 ms | 4.544 ms | 16.13 ms at tick 6138 | 0 of 10,800 | 0 |
| 2 | 0.958 ms | 0.689 ms | 2.310 ms | 4.424 ms | 15.05 ms at tick 6138 | 0 of 10,800 | 0 |

Beside the log: `docs/CF_PERF_LOG.md` records this row as step mean 1.129 and 1.136 ms
before `80ba683` and 0.963 and 0.965 ms after it. The release point reads 0.980 and 0.958 ms,
inside that band, with the same worst tick 6138.

## What this says for 0.32.0

The release point is green on every suite it has, main is green on every suite main has,
and cf-next goes into main as a fast forward with no conflict. Both perf rows hold the
numbers in the log. The gate is clear from my side.
