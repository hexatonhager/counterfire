# Beta save and CONTINUE

Beta ships one save record, written when a mission ends. Nothing is saved during
a fight, and no save format change was made: the record is the same dictionary
`SimWorld.save_state()` has always written, at `user://cf_continue.save`.

## What the player sees

- A mission end writes the record, and the main menu then shows **CONTINUE** as
  its first row, with the mission name and result under the label.
- CONTINUE reads the record back, builds the same mission, applies the record,
  and opens the same end card. The end card CONTINUE still goes to the next
  mission.
- With no record the menu keeps its four rows and nothing new is shown.

## The version guard

`CFSave.read()` refuses a record whole when `save_version` is not
`SimWorld.SAVE_VERSION` or `game_version` is not `SimWorld.SAVE_GAME_VERSION`.
The refusal keeps its plain line on the CONTINUE row:
"THAT SAVE IS FROM ANOTHER VERSION. START A NEW MISSION."
A damaged record (junk text, an object tag, a non plain value, over the 2 MB cap)
reads the same way with "THAT SAVE IS DAMAGED. START A NEW MISSION."
A record that names a mission this build does not have is refused the same way.

## Files

- `sim/cf_save.gd`: the record path, the write, the read and the guard.
- `main.gd`: the write at mission end (`_finish_battle`), `_refresh_continue`
  and `_continue_save`.
- `ui/game_ui.gd`: the CONTINUE row, and `main_menu_layout`, which gives a
  phone five rows in two columns because five full width rows do not fit above
  the footer at 844 x 390.
- `tests/run_cf_save_continue_tests.gd`: 56 checks. A record round trip, the
  version guard on both version fields and on an older record, four damaged
  records, a mission end writing the record, CONTINUE opening the end card and
  going on to the next mission, a refused record staying on the menu, and the
  phone menu layout.

## What is not saved

Soldier positions, vehicles and the mid fight state. The record holds the
mission end state: mission, result, objectives, mines, engineers and stats.
