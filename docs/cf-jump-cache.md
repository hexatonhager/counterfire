# The jump bar builds its list once a tick

Branch freebuff/cf-jump-cache. Item C2 from plans/cf-audit-report.txt. No bump.

## What was wrong

ui/game_ui.gd `_draw_jump_bar` asked `game._player_jump_squads()` for the list
every time the battle screen drew. That function walks the player squads and
asks each one its total count and whether it is alive. On the Grand Citadel that
is up to 32 squads, and a frame can draw more than once between two sim ticks,
so the same list was rebuilt for nothing.

## What changed

- main.gd: `player_jump_squads_cached()` keeps the list, the tick it was built
  on and the world id it belongs to. A read on the same tick and the same world
  hands back the same array. A new tick, or a new world, builds it again.
  `jump_cache_builds` counts the builds, so a test can see the number.
- ui/game_ui.gd: `_draw_jump_bar` reads the cached list, and falls back to the
  plain call when a main node does not have it.
- tests/run_cf_jump_cache_tests.gd: 23 checks. Three reads in one tick build
  once. A new tick builds again. A second world does not reuse the first list.
  No world gives an empty list and builds nothing. Five drawn frames on a still
  tick build once. A squad with no men left leaves the bar. The group key still
  takes every squad on the bar.

## The numbers

A build on the District at grand size with the default force, 2000 builds:
23.193 ms, so 0.0116 ms a build with 4 squads. At the full 32 squads a build is
about eight times that, so about 0.09 ms. The honest reading: the saving is
small. The point is that the draw path no longer allocates a fresh array on
every frame it draws, which matters most on a phone.

## Gate

- main suite 1501/0
- jump cache 23/0
- screen fit 93/0
