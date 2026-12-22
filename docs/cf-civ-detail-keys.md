# Civilian panel input

Branch `freebuff/cf-civ-detail-keys` off `39e2296`.

## What changed

With the chip panel open the battle is frozen for input, the chip shows as
pressed, and every close path puts the battle focus back where it was.

### One close, one open

`main.gd` has one open helper and one close helper:

- `_civ_detail_open_panel()` sets the open state and remembers the battle focus
  unit (`civ_detail_focus_unit`).
- `_civ_detail_close()` clears the state and puts the focus unit and its first
  man back on the selection, so the tap or key that closed the panel never
  moves the player's selection.

The chip action, Escape, pad B, a tap outside and the end of the battle all use
the same close helper.

### Keys

`_unhandled_key_input()` keeps its guard before the battle key match. It asks
`CFCivDetail.key_result(key)`: `close` for Escape, `swallow` for every other
key, and returns either way, so no key reaches the battle.

### Pad

`_unhandled_input()` now takes every pad button while the panel is open. It
asks `CFCivDetail.pad_result(button)`: `close` for B, `swallow` for the rest,
and marks the event handled, so A, X, Y, START and the d-pad do nothing.

### Taps

`_pointer_down()` sees the panel before the HUD hit test. It asks
`CFCivDetail.tap_result(pos, panel)`: a tap inside the panel body is kept by the
panel, a tap outside closes it, and neither becomes an order. The panel rect
comes from `_civ_detail_panel_rect()`, which uses the same numbers as the draw.

### Pressed chip

`ui/game_ui.gd` reads `game.civ_detail_open` in `_draw_civ_chip()`. The pressed
chip uses `CFCivHud.chip_fill(true)` (deeper fill), `chip_edge(state, true)`
(amber edge, `COL_PRESSED_EDGE`) and `chip_edge_w(true)` (1.4 px instead of
1.0). The resting chip keeps its old colours.

## Tests

`tests/run_cf_civ_detail_keys_tests.gd`, 28 checks, 0 failures. The battle node
is put in the tree and waits one frame, so the HUD and the viewport are real.

- chip: pressed fill, amber edge, thicker edge, open and close by the action.
- keys: space does not pause, a squad key does not select, M does not open
  support, another key leaves the panel open; Escape closes and the next key
  reaches the battle.
- pad: A, X, Y, START and d-pad down leave the panel open; B closes it.
- taps: a tap on the panel body keeps it open with no order and no selection
  change; a tap outside closes it and gives no drag order.
- wiring: the chip carries the toggle hit, the chip reads the open state, and
  the close and open paths are the helpers.
- focus: the open records the unit, the close puts it back and clears it.

Other suites on the branch: main 1454/0, civ detail 82/0, civ HUD 89/0,
civilians 28/0, art hooks 126/0.

The civ HUD suite had one stale check on the base (`_draw_civ_chip(vp)` against
the current call `_draw_civ_chip(vp, interactive)`). This branch updates that
check to the call that is there.
