# Keyboard remap

Branch `freebuff/cf-key-remap`, off cf-next b02b939. Test only plus the code it
needs, no bump.

## What was short

The settings sheet had a CONTROLLER page with one row per pad action, and the
page said in plain words that "keyboard keys keep their own layout and are not
remapped". A pad player could move every button. A desktop player could move
none. That was audit item 2, the last open item that needed no decision from
Jameson.

## What changed

`data/controls.gd` has a second table, `KEY_ACTIONS`, with the same shape as the
pad table: twelve battle actions, each with a label and a starting key.

| Action | Key |
| --- | --- |
| PAUSE | SPACE |
| SUPPRESS | S |
| RALLY | R |
| RESUPPLY | A |
| HOLD | O |
| PRONE | P |
| HOLD FIRE | H |
| FIRE MODE | F |
| FIRE SUPPORT | M |
| LAY MINE | V |
| LAY IED | I |
| CLEAR ORDNANCE | C |

The keys a row can take are `KEYS`: the letters A to Z and the space bar, 27
keys. Escape, Enter, the unit digits 1 to 3 and the zoom keys are left out on
purpose, so no rebind can lock a player out of the pause, the picker or the
debrief. A rebind swaps with the action that held the key, so no two actions
share a key and none is left without one.

`data/game_settings.gd` saves the layout as `controls/keys` beside
`controls/pad`. An old settings file has no entry and loads the defaults.

`ui/game_ui.gd` has a KEYBOARD page, opened from a row on the CONTROLLER page.
One row per action with the key it holds now, a row that says PRESS A KEY and
waits, RESET KEYS, and BACK. The rows fall into two columns when one column
cannot keep them 30 px tall. The pause sheet hint line now reads the layout, so
a moved key shows the key it moved to.

`main.gd` reads the layout before the fixed key match in the battle, so a key
the player moved acts on its own action and never on the one it used to hold.
Every action ends in one call, `_run_key_action`. The paused screen lifts on
whichever key the player put PAUSE on.

## Numbers

| | Before | After |
| --- | --- | --- |
| Battle actions a keyboard player can move | 0 of 12 | 12 of 12 |
| Keys a row can put an action on | 0 | 27 |
| Keyboard rows on a settings page | 0 | 12 |
| Checks in the new suite | 0 | 55 |

## Gate on the head

- `run_cf_key_remap_tests.gd` 55 checks, 0 failures
- `run_cf_settings_pad_tests.gd` 20 checks, 0 failures
- `run_cf_controls_remap_tests.gd` 79 checks, 0 failures
- `run_cf_picker_input_tests.gd` 111 checks, 0 failures
- `run_tests.gd` 1501 checks, 0 failures
- `run_cf_battle_pin_tests.gd` 12 checks, 0 failures, the same three
  fingerprints 1438840883, 51919902, 287192861 and contact 28.80 s

## Found on the way, not fixed here

`run_cf_civ_detail_keys_tests.gd` fails one check on cf-next b02b939 with and
without this branch: "pad B closes the panel". With the default layout B sits
on both BACK and CLOSE PANEL, and `CFControls.action_for_button` reads the
first in table order, which is BACK. So the pad guard in `main.gd` that looks
for the close action never sees it. The fix belongs in its own branch.
