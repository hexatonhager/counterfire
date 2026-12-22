# Deploy picker row width

Order: room msg 1302, JOB 3 (cf-picker-row-width). Branch
`freebuff/cf-picker-row-width`, base `8cc7250` (art hooks with the 48 squad marks
in the row) with `032d818` (the pad and keyboard input) merged in, so the row
keeps both the mark well and the input work.

## What changed

The pre-match deploy picker row now shows three lines whole: the squad name, the
men count on the right of that line, the picked option name, and the one-line
effect under it. Every line is measured with the real font before it is drawn.
No line is cut at font 1.0 or 1.3 on any canvas.

The row is never narrower than the fitted width the artist sheets measured:
247 px of text at font 1.0 and 301 px at font 1.3, plus the 14 px padding at each
side and the 76 px mark well. `loadout_row_min_width` enforces it, and the width
still stops left of the detail panel.

## Row widths and text room

| canvas | font | row | row text room | title px | name px | effect px |
| --- | --- | --- | --- | --- | --- | --- |
| 1280x720 | 1.0 | 588.8 x 82 | 484.8 | 14 | 20 | 11 |
| 1280x720 | 1.3 | 588.8 x 82 | 484.8 | 18 | 26 | 14 |
| 1080x608 | 1.0 | 496.8 x 64.4 | 392.8 | 14 | 20 | 10 |
| 1080x608 | 1.3 | 496.8 x 64.4 | 392.8 | 18 | 17 | 8 |
| 1558x720 phone | 1.0 | 640 x 77.6 | 536.0 | 14 | 20 | 11 |
| 1558x720 phone | 1.3 | 640 x 77.6 | 536.0 | 18 | 26 | 10 |

The 1080x608 row at font 1.3 is not a case the game hits (that canvas is font
1.0); the row still fits it whole by closing its gaps and stepping the type down
to its floors.

## Text widths, worst case

Worst case is the US heavy weapons squad, the longest name and effect in the set.

| canvas | font | title w | name w | effect w | men count w | tightest room |
| --- | --- | --- | --- | --- | --- | --- |
| 1280x720 | 1.0 | 107 | 171 | 191 | 44 | 285.8 |
| 1280x720 | 1.3 | 137 | 223 | 243 | 56 | 231.8 |
| 1080x608 | 1.0 | 107 | 171 | 174 | 44 | 212.8 |
| 1080x608 | 1.3 | 137 | 146 | 139 | 56 | 174.8 |
| 1558x720 phone | 1.0 | 107 | 171 | 191 | 44 | 337.0 |
| 1558x720 phone | 1.3 | 137 | 223 | 174 | 56 | 313.0 |

Tightest line across every squad and option: 174.8 px of spare room. Cut lines:
0 in all six cases.

## Kept from before

- the lit border on the picked row: 2 px amber edge and the soft inner line
- the amber bar on the left of the picked row
- the 48 mark in its well for the special squads, with the row text moved right by
  the 76 px mark inset; rows without a mark keep the plain 14 px padding

## One-line effects

`CFLoadouts.EFFECT_TEXT` holds one short line per option id, and
`CFLoadouts.effect_for` returns it, or the first sentence of the option text when
an id is not in the table. Longest line is 50 characters, so it fits at both
fonts on every canvas.

## Overlap

The rows stay inside their column, clear of the detail panel, clear of the
back, defaults, save and start buttons, and clear of each other, at all three
canvases. The pre-match screen has no MAP button and no objective line, so there
is nothing there to overlap; the battle HUD picker is untouched by this branch.

## Phone

At 844x390 the picker uses the compact chip row, which still fits the screen
with no sideways scroll, and so do the bottom buttons and the detail panel. The
phone-wide logical canvas is 1558x720, and its rows are 640 wide.

## Code

- `ui/game_ui.gd`: `ROW_TEXT_MIN_100`, `ROW_TEXT_MIN_130`, `ROW_PAD`,
  `ROW_COUNT_GAP`, the row floors, `loadout_row_min_width`,
  `loadout_row_measure`, and the three-line draw in the wide row branch
- `data/loadouts.gd`: `EFFECT_TEXT` and `effect_for`
- `loadout_layout` grows a row only up to the fitted width and never past the
  detail panel

## Tests

`tests/run_cf_picker_row_tests.gd`: 94 checks, 0 failures.

- every option has a one-line effect, one line, 70 characters or fewer
- no line is cut at any of the three canvases at font 1.0 and 1.3
- every line clears its room and sits inside its card
- the row is at least the fitted width, and its text room reaches 247 or 301
- the mark well inset and the plain padding
- no overlap with the detail panel, the bottom buttons or another row
- 844x390 and 1558x720 keep everything on screen
- the UI uses the measured row, the effect data, the mark well, the lit border and
  the amber bar

Other suites on this branch: run_tests 1454 passed, 0 failed;
run_cf_picker_input_tests 111, 0; run_cf_art_hooks_tests 74, 0 on this branch
(the safe banner suite comes with the other job). No APK.
