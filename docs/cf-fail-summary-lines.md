# cf-fail-summary-lines

The civilian loss fail plate now carries the reason line and the count, reads
the same on the map and on the end panel, ends once and gives no reward.

## What it does

- One line for the plate, `CFCivFail.summary_line(dead, limit)`, which is also
  the fail banner text: `CIVILIAN LOSS LIMIT PASSED  ·  3 CIVILIANS LOST, LIMIT 2`.
  The live count and limit replace the numbers baked into the plate art.
- `CFCivFail.summary_lines(dead, limit)` gives the reason first and the count
  second, for the end panel summary under the plate.
- The plate over the map and the plate on the end panel draw the same art, in
  the same place, with the same line, so the fail does not change under the
  player when the battle ends.
- `CFArtHooks.draw_fail_plate` takes an optional `line`, and reports the line it
  drew, so a test can read it back. With no line handed it uses the plain
  reason line as before.
- The fail ends once per battle: `civ_fail_ended` and `civ_fail_end_count` on
  the game. A second or third `_finish_battle` keeps the plate up and runs
  nothing again. A new battle or the menu arms it again.
- No reward screen: the fail never reaches the report, draws no stars, and
  marks no mission done.

## Files

- `data/civ_fail.gd`: `summary_line`, `summary_lines`.
- `data/cf_art_hooks.gd`: `draw_fail_plate(ci, vp, dead, limit, line)`.
- `main.gd`: `civ_fail_ended`, `civ_fail_end_count`, the guard in
  `_finish_civ_fail`, the resets in the battle setup and `_to_menu`.
- `ui/game_ui.gd`: both plate draws pass the summary line, and the end panel
  reads the summary out under the plate.
- `tests/run_cf_fail_summary_lines_tests.gd`: 37 checks.

## Suites run

- `run_cf_fail_summary_lines_tests`: 37 checks, 0 failures.
- `run_cf_civ_fail_tests`: 32 checks, 0 failures.
- `run_cf_civ_hud_tests`: 92 checks, 0 failures.
- `run_cf_art_hooks_tests`: 133 checks, 0 failures.
- `run_cf_civ_detail_keys_tests`: 28 checks, 0 failures.
- `run_tests` (main suite): 1454 passed, 0 failed.

Keys: Enter, Space and Escape leave the plate for the menu. A tap leaves it
too. Every way out starts from the same plate.
