# C2: the jump bar builds its layout once, not every frame

Audit item C2: `ui/game_ui.gd` built the 32 vs 32 jump bar layout on every drawn
frame, about 60 times a second, and threw it away again.

## What changed

- `CFGameUI.jump_layout(viewport, squad_count, sector_count)` holds the layout in
  `_jump_cache` and rebuilds it only when the viewport, the squad count or the
  sector count changes. `jump_layout_builds` counts the builds.
- `_draw_jump_bar` reads the bar through `jump_layout`, so a squad dying, a squad
  spawning or a rotation of the screen is drawn on the frame it happens.
- `big_battle_jump_layout` is unchanged, so the layout itself is identical.

## Cost

Measured on this head with `tests/run_cf_jump_layout_cache_tests.gd`, 20,000
frames on the same list, desktop 1280x720, 4 squads and 8 sectors:

| frame | layout cost |
| --- | --- |
| before, built each frame | 1 us |
| after, cache hit | under 1 us, 0 allocations, 1 build in 20,000 frames |

The bar still reads the live squad list every frame, through
`_player_jump_squads()`, and that costs about 10 us on a grand battle world. It
is sim state, so it cannot be cached without an event from the sim. Left as is
and noted here.

## Tests

- `tests/run_cf_jump_layout_cache_tests.gd`, 19 checks, 0 failures: one build per
  list, 601 frames on one list, the cached layout equals a fresh build rect for
  rect, a shorter and a longer squad list land on the same call, sector and
  viewport changes rebuild, the phone viewport gets its own button size, the
  measured cost, and the HUD draws through the cache.
- Main suite on this head: 1501 passed, 0 failed.
- Nearby suites: run_cf_squad_card_readout 166/0, run_cf_roster_text 291/0,
  run_cf_squad_icons 172/0, run_cf_vehicle_fleet 8/0.
