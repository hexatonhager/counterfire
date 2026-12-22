# One battle start

Branch `freebuff/cf-picker-start-guard` off `f5d835e`.

## Problem

The pre-match picker starts the battle from two places: a confirm on the last
row, and the START button. Both can land in the same frame, and a held key
repeats. Before this branch each one called the start path on its own.

## Guard

`data/battle_start_guard.gd`, class `CFBattleStartGuard`:

- `take()` returns true once and counts the start (`starts`), then returns
  false for every later request.
- `arm()` clears the guard.
- `is_taken()` reads the state.

The main node owns one guard, `battle_start_guard`. The `custom_start` action
in `main.gd` runs only when `take()` is true, so the confirm on the last row
and the START button share one gate.

## Key repeat

`_picker_input()` drops an `InputEventKey` with `echo` set, so a held key
cannot confirm twice or start twice.

## Set and clear

- Set when the first start is taken.
- Cleared on a new picker open (`_open_loadout()`), so a player who comes back
  to the picker can start again.
- Cleared on a new menu visit (`_to_menu()`), because a battle start is once
  per menu visit and the menu is how every other mode starts.

## Tests

`tests/run_cf_battle_start_tests.gd`, 21 checks, 0 failures:

- guard alone: one take, second dropped, count 1, arm then count 2.
- START button then key confirm in the same frame: 1 start, screen battle.
- two START presses in the same frame: 1 start.
- repeated key press: picker drops it, 0 starts.
- new menu visit and new picker open clear the guard, next start counts 2.
- late START press after the battle: 1 start, the same world, no second one.

Other suites on the branch: main 1454/0, picker input 111/0, picker row 94/0,
picker focus 116/0, art hooks 74/0.
