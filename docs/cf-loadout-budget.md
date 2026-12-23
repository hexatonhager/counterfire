# Squad budget on the picker

Every pre-match force has a point cost, and the map gives a point budget. The
picker shows the spend against the budget, greys out a squad the force cannot
pay for, and holds the START button off until the force fits.

## Cost of one squad or one armour pick

| Kind | Points |
| --- | --- |
| Rifle squad or cell | 4 |
| Assault squad or cell | 4 |
| Recon squad or cell | 4 |
| Anti-tank / RPG cell | 7 |
| Heavy weapons squad | 12 |
| Special forces | 11 |
| Suicide bomber team | 3 |
| Duel leader, any kind | 1 |
| Light armour (tank only) | 7 |
| MRAP pair (tank and MRAP) | 9 |
| Full armoured column | 14 |

The rifle squad is the yardstick. A kind with no price in the table still costs
a rifle squad, so nothing is free.

## Budget per map

The budget lives in `CFFactions.MAP_BUDGET`, one total per map.

| Map | Points |
| --- | --- |
| Test map | 24 |
| Old District | 30 |
| Twin Valley | 34 |
| Citadel Quarter | 40 |
| Grand Citadel | 48 |

The Test map starts at 24. A grand battle that picks the Test map is fought on
Old District, so it is paid for on Old District's budget too. A mission uses the
budget of the map it fights on. A map the table does not name gets 24 points.

Every default force of every side, size and map fits its map's budget, so a
player who never touches the picker can always deploy.

## The picker

- The head line shows `POINTS 23 OF 24`, in green inside the budget and red over.
- A slot holding a kind the budget cannot pay for is drawn grey with `OVER
  BUDGET` on the row. A saved force made under a smaller budget can be greyed
  out this way.
- The arrows skip a kind the force cannot pay for and land on the next that
  fits. When nothing in that direction fits, the pick stays where it was, so one
  tap never takes the spend over the budget.
- The START button is lit only when at least one squad is picked and the spend is
  inside the budget. While it is off, the reason stands under it: `PICK A SQUAD
  FIRST` or `OVER BUDGET · n POINTS TOO MANY`. A tap on a dark START makes no
  battle.
- The armour slot counts like a squad. Four heavy squads (48 points) with the
  full column (14) make 62, so Grand Citadel refuses the column and keeps the
  force to 48.

## The AI side

The AI works from the same budget as the player. `SimWorld.squad_budget` holds
the map's budget, and `SimWorld.ai_loadout` holds the AI side's picks, worked out
by `CFSquadBudget.ai_choices`. The AI keeps the map's default setup when the
budget pays for it, which it does on every map, and takes the dearest kind it can
still pay for when a budget is too small. Its spend never goes over the budget.

## Code map

- `data/squad_budget.gd`: `CFSquadBudget`. Cost table, spend, remaining, grey
  out, refused and skipped pick, start guard, the points line, and the AI picks.
- `data/factions.gd`: `CFFactions.MAP_BUDGET` and `CFFactions.squad_budget(map)`.
- `main.gd`: `_loadout_budget()` picks the map's budget, `loadout_step` refuses a
  pick over budget, `custom_start` refuses to deploy a force that does not fit.
- `ui/game_ui.gd`: the points line, the grey row, `OVER BUDGET`, and the dark
  START button with its reason.
- `sim/sim_world.gd`: `squad_budget`, `ai_side()`, `ai_loadout` and the AI picks
  on every side's roster.

Nothing in the simulation changes a man, a gun, a vehicle or a rule: the budget
is picker numbers only.

## Tests

`tests/run_cf_loadout_budget_tests.gd` checks the cost table, the budget per map,
the spend total, the default force on every map, the grey out, the refused and
skipped pick, the start guard, the AI never over budget, and the world's own
budget and AI picks. It runs 347 checks.
