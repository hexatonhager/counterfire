# C3: taking main.gd apart, one file at a time

Audit item C3: the three big files. This branch starts with `main.gd`, the
smallest cut first, so the room can see the shape of the work before
`sim_world.gd` is touched.

## Step 1: the sound bank (9e62f33)

`main.gd` 3,864 lines -> 3,712 lines.

- New `audio/cf_sound_bank.gd`, `class CFSoundBank`: the two player pools (10
  flat for UI and radio, 16 positional), the engine hum, the per-sound gap
  table, the pitch jitter and the radio and sound toggles.
- `main.gd` keeps one `sound` bank and five wrappers with the old names
  (`play_world_sound`, `play_ui_sound`, `play_radio_sound`, `_setup_audio`,
  `_update_engine_audio`), so all call sites and tests are unchanged.
- No behaviour change: same 10 and 16 pools, same 950 px reach, same gap table,
  same radio rule, same gating on `settings.sound_enabled`,
  `settings.radio_enabled` and volume.
- One test line in `tests/run_tests.gd` read `main.gd` for
  `AudioStreamPlayer2D`; it now reads the bank file for the pool and `main.gd`
  for the wrapper.

## Step 2: the picker input (this commit)

`main.gd` 3,712 lines -> 3,651 lines.

- New `ui/cf_picker_input.gd`, `class CFPickerInput`: the pre-match force
  picker's keys, pad buttons and left stick (`input`), and `picker_action`
  (`action`). Both take the main node and write the same main fields the code
  wrote before: `loadout_slot_index`, `loadout_last_index`, `loadout_dirty`,
  `loadout_attach_open`, `menu_page` and `_stick_armed`.
- `main.gd` keeps thin wrappers with the old names, so the menu still calls
  `_picker_input(event)` and every test still calls `m._picker_input`. The stick
  arming, the key echo guard and the one step per stick push are unchanged.
- One test line in `tests/run_cf_picker_input_tests.gd` read `main.gd` for
  `CFLoadoutNav.action_for(event)`; it now reads the picker file for it and
  `main.gd` for the wrapper.

Why this block and not the shot block: the picker has three suites on it
(input, row, focus), so a mistake shows as a red check. The 560 line shot and
benchmark block has no suite at all, so it stays where it is until it gets one.

## Tests

Step 1:

- New `tests/run_cf_c3_sound_bank_tests.gd`, 24 checks, 0 failures.
- Main suite: 1501 passed, 0 failed.
- Suites that load main and play sounds: run_cf_bomber_target 44/0,
  run_cf_briefing_screen 191/0, run_cf_civ_fail 32/0, run_cf_battle_start 21/0.

Step 2:

- run_cf_picker_input 110 checks, 1 failure, and that failure is the known
  Escape one (`Escape returns to the step before the picker`) that
  level-design fixes on `freebuff/ld-cf-picker-esc` (b02db77). It was 110/1
  before this cut too. run_cf_picker_row 97/0, run_cf_picker_focus 117/0,
  run_cf_briefing_screen 191/0, run_cf_battle_start 21/0.

## sim_world.gd

The split plan went to the room and the room said go. One area per branch push,
stop and report after step 1 and after step 5, ask before the AI cut. Save and
load state stay in `sim_world.gd` untouched and are not part of the split.

Step 1, effects and decals: `freebuff/cf-c3-world-step1` off 4b2f72f, new
`sim/cf_world_fx.gd`, `class_name CFWorldFx`, four functions. `sim_world.gd`
9,573 -> 9,511 lines. Main suite 1,501/0. `docs/cf-c3-sim-world.md` has the
detail.

## Next steps

- Steps 2 to 4 of the sim_world split: cover spots, projectiles, special squads.
- `ui/game_ui.gd` (about 3,272 lines) after that.
