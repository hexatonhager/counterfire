# The end of mission card, drawn in game

Artist's set is `art/cfendcard/` (`freebuff/art-cf-endcard` 9336977), merged
here into `freebuff/cf-endcard-wire` off `cf-next` 3e5a177. This is the game
side of it: the debrief screen now draws that card instead of the plain plate.

## What changed

- New `ui/cf_endcard.gd`, `class CFEndcard`: loads the 16 sheets once, cuts them
  at their own borders (panel 40, band 28, reason well 20, pay row 14, buttons
  16) and draws them on the rects `CFGameUI.debrief_layout()` already gives.
- `ui/game_ui.gd` `_draw_debrief`: the card, the band, the shield mark, the
  rule, the reason well and the two buttons come from the set. The words, the
  objective rows, the four stat lines and their marks are the same code as
  before, drawn on top.
- The reason line moves right by 24 px inside the well, so it clears the well's
  muted bar. Nothing else moves: the layout, the two button rects and their hit
  boxes are unchanged.
- Band and mark come from the state the card already had: amber win band and
  win mark for a win, red fail band and fail mark for a loss or a civilian
  fail.

## Two flags, so the old screen is one switch away

- `CFEndcard.use_art` (default true): false draws the old plate and the old
  frame and skips the card.
- `CFEndcard.art_buttons` (default true): false keeps the old vector BACK and
  CONTINUE buttons on top of the card.

Set either on the screen before a pad run to compare, no code change needed.

## Medal row

The end card had no medal row, while the after-action report that a custom game
gets draws the three marks of the `art/ui/icons/rank_medals` atlas. The card now
draws that same row, so a campaign mission and a custom game end on the same
reading:

- `CFEndcard.STAR_MARKS`: `bronze_star`, `silver_cross`, `valor_shield`, the
  report's order.
- `CFEndcard.draw_stars(ci, band, stars, tint, badge_w)`: three medals, right to
  left, from the right end of the band, clearing the win-fail badge by
  `badge_w + 8`. An earned medal draws solid, an unearned one at alpha 0.34,
  the report's rule. Returns how many drew, 0 when the atlas is missing.
- The tint is the result word's colour: dark `#1b1410` on the amber win band,
  the fail colour on the red band, so one medal file reads on both.
- Size 21.3 canvas px, the roster medal's size. On a 2400 x 1080 phone at the
  1.5 stretch that is 32 device px, and the 64 px atlas cell draws at 0.5x, so
  the phone never upscales it. A band shorter than a medal draws none.
- The count comes from `CFDebrief.stars(world)`, which reads
  `world.compute_stars()`: the same number the report shows, 0 on a loss, 0 to
  3 on a win. The debrief dictionary carries it as `stars`.

## Pay row

The set has a pay row, but this game's debrief has no pay number: `CFDebrief`
returns no pay field and `rating_line()` is empty by design. The pay row sheet
is loaded and tested, and it stays unused until a debrief value exists to put
in it. Nothing is invented on the screen.

## Previews

`docs/art-previews/cfendcard/wire_1280x720_win.png`, `..._fail.png`,
`wire_1080x608_win.png`, `wire_1080x608_fail.png`: the card, band, mark, rule,
well and buttons composed at both layouts from the real sheets and the real
`debrief_layout()` numbers, by `tools/cf_endcard_wire_preview.gd`. Headless, so
these show the card only: no text. A pad run is still the proof that the words
fit inside the band and the well.

## Tests

- New `tests/run_cf_endcard_wire_tests.gd`: every sheet loads, the band and mark
  rules, the borders, the flags, and the screen keeps its old plate and old
  buttons as the fallback.
- `run_cf_endcard_tests` 189/0 (artist's art suite), `run_cf_debrief_screen`
  117/0, `run_cf_briefing_screen` 191/0, `run_cf_battle_start` 21/0.
