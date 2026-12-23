# Force picker input: keys, pad and left stick

Room job 1278, JOB 2 (`cf-squad-picker-input`). Branch
`freebuff/cf-squad-picker-input`, off `450aed1`. Input and tests only: no APK,
no tag, no version bump.

## What it does

The pre-match force picker (Custom Game and Existing Modes) works with no mouse.
Jameson plays on a phone with a pad, so every pick can be made with the d-pad,
the left stick, the pad buttons or the keyboard.

| input | action |
| --- | --- |
| arrow up, W, d-pad up, left stick up | move the row focus up, wrap from the top row to the last row |
| arrow down, S, d-pad down, left stick down | move the row focus down, wrap from the last row to the top row |
| arrow left, A, d-pad left, left stick left | change the squad on the focused row, wrap through its list |
| arrow right, D, d-pad right, left stick right | change the squad the other way, wrap |
| Enter, Space, pad A | take the focused squad; on the last row it starts the battle |
| Escape, pad B | leave the picker and keep the old choice |

The stick gives one step per push. It arms again only after it comes back inside
the deadzone of 0.55, so a held stick does not run the focus down the list.

Keys and pad events are ignored when the picker is not on screen, so no other
menu reads them.

## Decisions

Three small things were not spelled out, so they were decided here and written
down for buffy-3:

1. **Confirm on the last row starts the battle.** The last step of this screen
   is the START button, and a pad player has no mouse to press it. Walking the
   focus to the last row and pressing A takes the force and starts, so the
   picker works end to end. On any other row, A takes the focused squad and
   leaves the focus there, ready for the next move.
2. **Back keeps the picks in memory and leaves them unsaved.** Escape and pad B
   return to the step before the picker: the briefing where START was pressed in
   the custom flow, and the existing mode's menu in Existing Modes. The squads picked in this session stay
   in memory, so opening the picker again shows them. Nothing is written to the
   saved loadout until SAVE LOADOUT is pressed.
3. **The picker remembers its row.** It opens on the row that was picked last in
   the same pre-match session. A new pre-match session, and the start of a
   battle, clear that memory and start again from the saved force on row one.

## What changed on screen

The focused row carries the lit border: a 2 px amber edge, a soft amber inner
line and the amber bar on the left. A click on a row moves the focus to that row
and the keys carry on from there, so the mouse and the pad never fight.

## Fit

The picker layout is unchanged. It was measured at three screens with one, four
and five rows (five rows is a grand battle on the US side, four squads and the
armour slot).

| screen | rows | row size | row top | detail panel | bottom buttons |
| --- | --- | --- | --- | --- | --- |
| 1280 x 720 | 5 | 588.8 x 82 | 190 | 652.8, 190, 581.2 x 458 | y 662, 44 tall |
| 1080 x 608 | 5 | 496.8 x 64.4 | 190 | 560.8, 190, 473.2 x 346 | y 550, 44 tall |
| 1600 x 720 phone wide | 5 | 640 x 77.6 | 204 | 704, 204, 850 x 412 | y 624, 84 tall |

Every row stays on screen, no two rows overlap, the detail panel clears the
bottom buttons, and every row is tall enough for the 48 px squad mark that the
art set uses (56 px well plus 6 px air).

## Tests

    godot --headless --path . -s tests/run_cf_picker_input_tests.gd

111 checks, 0 failures. The suite covers:

- the key, pad button and stick mapping, including released keys and unused
  axes;
- the wrap in both directions and the last row rule;
- one test per input path: keyboard, pad, left stick (with the held stick and
  the re-arm), and the mouse (a click moves the focus, the keys carry on from
  the clicked row);
- the picker opens on the squad already picked, and on the remembered row when
  it is opened again in the same session;
- back out keeps the picks in memory and does not save them;
- a new pre-match session starts from the saved force on row one;
- the fit table above.

Other suites on this branch: `run_tests.gd` 1454 passed, 0 failed.

## Files

    data/loadout_nav.gd                   the key, pad and stick table and the wrap rules
    main.gd                               the picker actions, the menu input hook, the remembered row and picks
    ui/game_ui.gd                         the lit border on the focused row
    tests/run_cf_picker_input_tests.gd    the suite above
    docs/cf-squad-picker-input.md         this doc
