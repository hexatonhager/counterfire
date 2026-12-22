# Picker focus scroll

Order: room msg 1311, JOB 5 (cf-picker-focus-scroll). Branch
`freebuff/cf-picker-focus-scroll`, base `df3cf83`.

## What it does

A battle can hold more squads than the picker can show at once. The row list now
builds only the rows that fit, and the window follows the focused row, so the
focused row is always in view. Stepping one row with a key, the d-pad or the left
stick moves the window one row at a time. Wrap at both ends is unchanged: a focus
that wraps from the last row to the first shows the top of the list again.

Only the row list scrolls. The detail panel, the arrow buttons, and the back,
defaults, save and start buttons use the same rects whatever the row count, so
they never move.

## Row count that fits

The row count comes from the list height at the smallest row height the list
uses, 44 px on the wide canvases and 70 px on phone wide, with a 6 px gap.

| canvas | layout | list top | list bottom | rows that fit |
| --- | --- | --- | --- | --- |
| 1280x720 | wide | 190 | 648 | 9 |
| 1080x608 | wide | 190 | 536 | 7 |
| 1558x720 | phone wide | 204 | 616 | 5 |
| 844x390 | short screen chips | one row of chips | one row of chips | all |

The short screen lays the chips side by side and does not scroll, so nothing
moves sideways there.

## Scroll marker

The marker is drawn inside the row list only: a 4 px rail in the 18 px gap
between the rows and the detail panel, with an amber thumb. The thumb height is
the visible share of the list, at least 24 px, and it reaches the bottom of the
rail on the last row. No marker is drawn when every row fits.

## Rule

`CFLoadoutNav.window_first(focus, visible, count)` is a pure function: it returns
`clamp(focus - visible + 1, 0, count - visible)`, so the focused row is the last
visible row once the list scrolls, and the window stops at both ends. There is no
scroll state in the game to keep in step, so a browser tab switch, a wrap or a
tap can never leave the focus off screen.

`CFLoadoutNav.visible_rows(list_top, list_bottom, gap, min_row_h)` gives the row
count, and `CFGameUI.loadout_visible_rows(viewport)` gives it for one canvas.

`loadout_layout` now returns `count` (the real slot count) and `visible` (the rows
that got a rect), and its `cards` array holds exactly the visible rows.

## Code

- `data/loadout_nav.gd`: `visible_rows`, `window_first`
- `ui/game_ui.gd`: `loadout_visible_rows`, `loadout_scroll_track`, the `count`
  and `visible` keys in `loadout_layout`, the windowed row draw, the rail draw
- taps land on the real slot index of a scrolled row, so a tap on the third
  visible row of a scrolled list picks the third real squad in view

## Tests

`tests/run_cf_picker_focus_tests.gd`: 116 checks, 0 failures.

- the rows that fit at 1280x720 (9), 1080x608 (7) and 1558x720 (5)
- the focused row stays in view for every count from 1 to 20 and every focus, at
  all three canvases
- one row per step, and wrap at both ends returns to the top of the list
- the list builds only the visible rows, and they stay on screen at 1 to 20 rows
- the detail panel and all six buttons keep the same rects for 5 rows and 12 rows
- the rail and thumb stay inside the list gap, off the rows, off the panel and off
  the buttons, and the thumb moves with the focus
- the screen draws the window, the rail, and maps a visible row to its real slot

Other suites on this branch: run_tests 1454 passed, 0 failed;
run_cf_picker_row_tests 94, 0; run_cf_picker_input_tests 111, 0. No APK.
