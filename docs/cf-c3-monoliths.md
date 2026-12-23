# C3: taking main.gd apart, one file at a time

Audit item C3: the three big files. This branch starts with `main.gd`, the
smallest cut first, so the room can see the shape of the work before
`sim_world.gd` is touched.

## Step 1: the sound bank (this commit)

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

## Tests

- New `tests/run_cf_c3_sound_bank_tests.gd`, 24 checks, 0 failures.
- Main suite: 1501 passed, 0 failed.
- Suites that load main and play sounds: run_cf_bomber_target 44/0,
  run_cf_briefing_screen 191/0, run_cf_civ_fail 32/0, run_cf_battle_start 21/0.

## Next steps

- `sim_world.gd` (about 9,567 lines) after the room says yes to the shape.
- `ui/game_ui.gd` (about 3,272 lines) after that.
