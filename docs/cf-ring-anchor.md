# Selection ring anchor

Branch `freebuff/cf-ring-anchor`, off cf-next 05158b1. One line plus the rule it
needs, no bump.

## What was short

`CFArt.ui_runtime` returns a piece with `texture`, `region`, `cell`, `sheet` and
`key`, and no `anchor`. Two places read `p["anchor"]` straight off that piece:

- `view/dynamic_layer.gd:254`, `_draw_ring`, which draws the ring under the
  selected soldier.
- `ui/game_ui.gd:97`, the HUD `_ring`, which no caller uses.

So every frame that drew a selected soldier threw "Invalid access to property or
key 'anchor' on a base object of type 'Dictionary'" and the art ring was lost.
The vector fallback arcs still drew, so a player saw a ring, just not the drawn
one, and the log filled with errors.

## What changed

`CFArt.ui_anchor(piece)` is the one rule: a piece that names an anchor keeps it,
and a piece with no anchor is drawn around its cell centre. Both ring paths use
it and both check the piece has a texture before they draw.

The selected ring piece is 128 by 128, so its draw point is (64, 64).

## Numbers, before and after

| | Before | After |
| --- | --- | --- |
| Script errors per headless battle draw, 844x390 | 2 | 0 |
| Script errors per headless battle draw, 1280x720 | 2 | 0 |
| Drawn selection ring | never | cell centre |

## Gate on the head

- `run_cf_ring_anchor_tests.gd` 15 checks, 0 failures
- `run_cf_art_hooks_tests.gd` 936 checks, 0 failures
- `run_tests.gd` 1501 checks, 0 failures
- `run_cf_battle_pin_tests.gd` 12 checks, 0 failures, same three fingerprints
  1438840883, 51919902, 287192861 and contact 28.80 s

## Not fixed here

The same screen fit probe found a mission row on the missions screen ending 6 px
below a 844x390 screen, and two debrief tap boxes 2 px off. Both are their own
small item.
