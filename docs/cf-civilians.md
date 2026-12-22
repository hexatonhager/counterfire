# Civilians (Counterfire)

Civilians appear on the map in chosen missions. They belong to no side. Any fire
can kill them.

## Missions that carry civilians

| Mission | Civilians | Deaths allowed |
| --- | --- | --- |
| FIRST CONTACT | 6 | 2 |
| HOLD THE LINE | 8 | 3 |
| TWIN VALLEY PUSH | 4 | 1 |
| VALLEY AMBUSH | 5 | 2 |

Custom games have no civilians. Missions set `"civilians"` and
`"civilian_limit"` in `data/missions.gd`.

## Rules

* Civilians walk slowly near their home point and never fight.
* A bullet from either side that passes close kills a civilian.
* Any heavy blast kills every civilian inside its radius: rockets, shells,
  grenades, mortars, artillery, air and bombers.
* Indiscriminate fire, heavy weapons and bombers near civilians push the count.
* The mission tracks `civilian_dead`, `civilian_total` and `civilian_limit`.
* When the dead count goes past the limit, the mission fails at once. The
  player loses. The after-action card headline says `CIVILIANS LOST` and the
  card shows the dead count and the limit.
* A win with zero civilian deaths is a normal report.

## Where the code lives

* `data/civilians.gd` — `CFCivilians`: mission counts, spawn points, bullet
  path test, fail text.
* `data/missions.gd` — civilian count and limit per mission.
* `sim/sim_world.gd` — spawn, wander, bullet and blast kills, the count, the
  fail check, report lines.
* `main.gd` — civilian fields in the live battle state.
* `ui/game_ui.gd` — `CIVILIANS dead/limit` in the HUD, red fail banner on the
  report card.
* `tests/run_cf_civilians_tests.gd` — 28 checks.
