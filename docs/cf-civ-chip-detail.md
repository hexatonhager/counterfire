# Civilian chip detail panel

Order: room msg 1311, JOB 6 (cf-civ-chip-detail). Branch
`freebuff/cf-civ-chip-detail`, base `80cebe0`.

## What it does

A tap on the civilian chip in the top bar opens a small panel under it. The
panel shows the mission numbers, each with its number:

| row | value |
| --- | --- |
| SAVED | civilians the mission started with minus the lost |
| LOST | the mission lost count |
| ALLOWED | civilians the mission started with |
| MISSION LIMIT | the mission limit, or `NONE` when the mission has no limit |

The counts come from the sim through the chip tracker, and the limit from
`world.civilian_limit`, so the panel and the chip can never disagree.

It closes on a tap outside the panel, on Escape and on pad B. While it is open no
key reaches the battle: the key guard runs before the battle key match and
returns straight away. Pad B is consumed too. A tap outside the panel closes it
and does not become a move order. A tap on the panel does nothing and never
reaches the battle behind it. The panel closes by itself when the battle screen
ends.

The panel is drawn with plain boxes and text only. No art, no icons, so it is
the drawn fallback by design.

## Size and place

| canvas | panel | title px | row px |
| --- | --- | --- | --- |
| 1280x720 | 300 wide, 150 tall | 15 | 14 |
| 1080x608 | 300 wide, 150 tall | 15 | 14 |
| 1558x720 phone | 360 wide, 182 tall | 20 | 18 |

The panel sits 8 px under the chip, its right edge lines up with the right of the
chip, and it is kept 8 px inside every screen edge. It never covers the chip, the
MAP button or the MENU button.

It shows only in a battle that has civilians, because the chip itself only shows
there.

## Code

- `data/civ_detail.gd` (`CFCivDetail`): `rows`, `panel_rect`, `title_rect`,
  `row_rects`, `touch_rect`, `panel_h`, `key_closes`, `pad_closes`
- `ui/game_ui.gd`: the chip now registers a `civ_detail_toggle` hit and
  `_draw_civ_detail` draws the panel and takes its own taps
- `main.gd`: `civ_detail_open`, the toggle and body actions, the outside tap, the
  key guard, pad B, and the reset when the battle screen ends

## Tests

`tests/run_cf_civ_detail_tests.gd`: 82 checks, 0 failures.

- saved, lost, allowed and the limit for a kept mission, a hurt mission, a mission
  with no limit, and a lost count over the total
- the panel sits under the chip, lines up with it, stays on screen and off the chip,
  MAP and MENU at all three canvases
- the title and the four number rows stack inside the panel with no overlap
- Escape and pad B close, Space, M and pad A do not
- the wiring: the chip hit, the panel draw, the panel body tap, the outside tap, the
  key guard before the battle keys, pad B, and the reset when the battle ends

Other suites on this branch: run_tests 1454 passed, 0 failed;
run_cf_art_hooks_tests 126, 0. No APK.
