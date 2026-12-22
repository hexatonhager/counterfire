# Counterfire deploy phase

A placement step runs before the first tick in skirmish games and in custom
games, so units are put on the map before the fighting starts. Missions keep
their briefing and start as they did before. The mode, the units and the fight
itself do not change. No save key was added or changed: the placement lives in
the match setup in memory for as long as the game runs.

## What the player sees

`main.gd` builds the world, then opens the step (`deploy_active`). The HUD draws
the ground a unit may stand on in green, over the battlefield, and shows a bar
with the selected unit, UNDO and START. The sim does not step while the step is
open.

- Tap a unit to select it, then tap a spot in the green area to move it.
- UNDO puts the last move back, once per step.
- START closes the step and starts the battle.

A refused spot shows a short reason: ENEMY GROUND, BLOCKED, TOO CLOSE or
OUT OF AREA.

## Rules (`data/deploy_phase.gd`)

| Rule | Value |
| --- | --- |
| Area | the player's own half of the map, 24 px from the map edge |
| Enemy ground | within 40 m of the enemy deployment point |
| Ground | any cell the infantry nav grid marks free |
| Spacing | 2 m between two units |

The Test map is 8 px/m and the big maps are 16 px/m, so one rule set fits every
map.

## Match setup

`deploy_start_battle()` stores the finished plan in `deploy_saved_plan` with the
match key in `deploy_saved_key` (map, mode, side, size, mission). The next battle
with the same setup puts those units back on the same spots when the step opens.
The plan is a list of `[soldier id, x, y]` entries.

## Tests

`tests/run_cf_deploy_phase_tests.gd` covers the rules, one move back, the plan
round trip, the step in a custom game and in a skirmish, the missing step in a
mission, and that no tick runs before START.
