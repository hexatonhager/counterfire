# Settings sheet tabs

Branch `freebuff/cf-settings-tabs`, off cf-next 91b59b9. No bump, and no change
to what any option does.

## What was short

The settings sheet was one tall column with no pages. Its content was 706 px
tall from the panel top, inside a panel that is 366 px on a 844x390 phone and
696 px at 1280x720. On a phone that put the CONTROLLER row, RESET DEFAULTS and
CLOSE 328 px off the bottom of the screen, where no tap can reach them, and four
of the six mission rows with them. At 720 px the last row cleared the screen by
2 px.

## What changed

The sheet is four tabs across the top: AUDIO, MISSION, CONTROLS and KEYS. The
footer always holds RESET and CLOSE, inside the panel. Each tab draws only the
rows it owns.

- AUDIO: sound effects, radio, master volume and the bar. The one line under
  each row is dropped when the panel is short, so the three controls stay on
  screen on a phone.
- MISSION: the five mission options and the save note. Each row keeps its
  description when the panel and the column are wide enough, and reads its short
  label when they are not.
- CONTROLS: the seven pad actions. The rows go to two columns on a phone, which
  keeps every row 40 px tall there.
- KEYS: the twelve desktop keys. Three columns on a phone, every row 34 px.

`CFGameUI.settings_frame(viewport)` returns the panel, the tab row and the
content box from the viewport alone, and `CFGameUI.settings_grid(count, area,
ideal_h, min_h, gap)` says how many columns and how tall each row is. Both are
plain functions, so the new suite measures them without a screen.

`main.settings_page()` is the one place that says which tab is up. The tab row
sends `settings_tab` with the tab id. The old row actions, `settings_pad_open`,
`settings_pad_back`, `settings_keys_open` and `settings_keys_back`, still work
for anything that names them.

## Numbers, before and after, at 844x390

| | Before | After |
| --- | --- | --- |
| Lowest tappable row on the screen | 718 (328 off screen) | 374 |
| Rows and buttons off the screen | 7 | 0 |
| Tabs a player can reach | 0 | 4 |
| Panel from the viewport | no function, inline | `settings_frame` |

The off screen count comes from a headless draw of every tab: 0 hit boxes end
below 390 or to the right of 844 on any of the four tabs, and none ends past
374.

## Gate on the head

- `run_cf_settings_tabs_tests.gd` 61 checks, 0 failures
- `run_cf_settings_pad_tests.gd` 20 checks, 0 failures
- `run_cf_key_remap_tests.gd` 55 checks, 0 failures
- `run_cf_picker_input_tests.gd` 111 checks, 0 failures
- `run_tests.gd` 1501 checks, 0 failures
- `run_cf_battle_pin_tests.gd` 12 checks, 0 failures, same three fingerprints
  1438840883, 51919902, 287192861 and contact 28.80 s

## Not touched

The options themselves, their saved keys, the pad and key layouts, and the
battle. Nothing here changes a rule, a number in the sim or a save format.
