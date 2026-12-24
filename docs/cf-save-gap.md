# Counterfire save and load: what is there, and what is missing

Date: 2026-12-23.
Head checked: cf-next `9a7156e`.
Branch: `freebuff/cf-save-proof` (this note only, no code change).

## What exists

`sim/sim_world.gd`:

- line 5135 `save_state()` builds a Dictionary
- line 5168 `load_state(state)` applies one
- line 5291 `save_game(path)` writes `var_to_str` of it
- line 5302 `load_game(path)` reads it back, under a 2 MB cap
- `SAVE_VERSION` is 1, `SAVE_GAME_VERSION` is "0.11.0"

The main suite has guards for it: a save writes, a save loads back, junk text
is refused, an object in the file is refused, an over size file is refused, and
older saves without mines still load.

## What is missing

No part of the game calls it. `main.gd`, `ui/` and `scenes/` name neither
`save_state`, `load_state`, `save_game` nor `load_game`. The only caller in the
repo is `tests/run_tests.gd`. So the game as it ships has no save.

The record it holds is mission level: seed, tick, time, factions, map, mode,
battle size, loadout and attachments, mission and objectives, defender state,
result, placed mines, engineer kits, stats.

It holds no soldier. `save_state` writes no position, health, stance, ammo,
morale or spotting state for any man, and no unit, vehicle or AI state either.
`load_state` therefore cannot put a fight back; a load builds a fresh field from
the scenario and lays the mission record on top.

## Why this is a decision and not a test

A save taken mid fight cannot carry the fight on, because the numbers are not in
the file. Writing a test that says it can would fail, and writing a test that
says it cannot pins a gap as if it were a rule. Closing the gap is a save format
change, which needs Jameson's yes.

The question for him:

1. Does beta ship a save at all?
2. If yes, is it between missions? That works today and needs only a menu hook,
   a path and one call each way.
3. If mid fight, the format must take every man and vehicle, and that is a
   format change with its own proof.

## What I would do next, when he answers

Between missions: a small branch that saves after a mission result and offers
continue on the next launch, plus a suite that loads a real file into a fresh
world and checks the mission, objectives, mines, engineer kits and stats.
