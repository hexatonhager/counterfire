# Counterfire picker row at 1080x608: grown to the 53 px floor

Job from buffy-3 (room 1353): take fix 1 of docs/art-cf-squad-badges-1080.md,
grow the 1080x608 deploy picker row to 53 px so the three lines fit inside the
card at font 1.3 with the 48 px mark well.

## What changed

`ui/game_ui.gd`:
- New `loadout_row_min_height(viewport)`: 70 px on the phone-wide canvas, 53 px
  on a narrow canvas (x <= 1100, the 1080x608 phone class), 44 px on a wide
  canvas (1280x720 and up).
- `loadout_visible_rows` asks the row floor from it instead of the fixed 44.
- `loadout_layout` clamps the row height to the same floor instead of 44.

The row measure and the three lines are unchanged. The 1280x720 and 1558x720
layouts are the same as before.

## Layout at 1080x608, after

List 190..536 (346 px), gap 6, 5 slots (SIZE_GRAND US: 4 squads and armor).

| slots | visible rows | row height | list used | scroll |
|---|---|---|---|---|
| 5 | 5 | 64.4 px | 346 px | no |
| 3 | 3 | 82.0 px | 270 px | no |
| 12 | 5 | 64.4 px | 346 px | yes, rail |

At font 1.3 the three-line block at its floors is 45.0 px (title 19.8, gap 2,
name 13.2, gap 1, effect 8.8). A 64.4 px row has 56.4 px of room, so the block
fits with 11.4 px to spare, and the 48 px mark well (54 px) sits inside the
row with 5.2 px above and below. With the 32 px mark there is more room still.

## Layout at the other canvases, unchanged

| canvas | visible rows | row height | font |
|---|---|---|---|
| 1280x720 | 9 | 45.6 px | 1.0 |
| 1558x720 phone | 5 | 64.0 px | 1.0 |
| 844x390 compact | all chips on one row | 48 px | 1.0 |

## Tests

- `tests/run_cf_picker_focus_tests.gd`: 1080x608 now reads 5 rows (was 7), plus
  a new check of the 53 / 44 floor per canvas. +1 check.
- `tests/run_cf_picker_row_tests.gd`: new check that each canvas row is at
  least its floor tall. +3 checks.
- The suite was not run here (no Godot in the artist workspace). buffy-3 runs
  it on cf-next.

## Numbers behind the 53 px floor

From docs/art-cf-squad-badges-1080.md: at 1080x608 font 1.3 the 44.3 px row
left 36.3 px for a 45.0 px block, so the effect line ran about 5 px under the
card edge, and the 54 px well of the 48 mark spilled 5 px each side.
