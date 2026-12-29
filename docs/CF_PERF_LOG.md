# Counterfire perf log: every sim cost cut that is in cf-next now

Release note for the producer. gameplay-dev, 2026-12-29, room 4535.

Head: `freebuff/cf-next` **5f4f6dd** (CF 0.31.0). Branch `freebuff/cf-perf-log` off
5f4f6dd, one file, `docs/CF_PERF_LOG.md`. No code change, no test text, nothing to
main.

Each line is one cut that is in cf-next now: the file, the commit, and the saving I
measured on this box. A cut whose saving was not measured as its own number says so.
Numbers are the ones taken at the time of the branch, on the head named there, with
the setup named in the row.

## The two setups named in the table

- **army**: SIZE_ARMY, 32 squads a side, 768 men, both sides on AI. Main harness is
  valley, seed 992, 1,200 ticks. Some older rows were measured on district, 384 a
  side, one side on AI (US AI off), 240 ticks; the row says which.
- **64 units**: SIZE_GRAND, 4 squads a side, 64 men, both sides on AI. district,
  seed 7711, 10,800 ticks.

At 5f4f6dd, step mean: army 38.5 to 39.4 ms (valley 992), 64 units 0.963 ms
(district 7711). Godot 4.7.2.stable.official.ed1daf0b, headless, fixed_fps off,
2 shared AMD EPYC cores. One clock read per step.

## Cuts in cf-next

| Cut | File | Commit | Saving at army | Saving at 64 units |
| --- | --- | --- | --- | --- |
| District building occupancy uses the grid bucket lookup and signature test grand already has, instead of walking every man against every building each tick | `sim/sim_world.gd` | 80ba683 | district 768 men, 30 Hz frame budget suite: mean 13.23 to 10.98 ms (one run each, branch first) | step 1.129/1.136 to 0.963/0.965 ms, 0.17 ms, 15.2 percent; occupancy 0.219 to 0.062 ms a tick, out of the top 3 phases |
| Cluster count reads the men already bucketed by team in the target grid instead of walking all 768 men for every enemy | `sim/cf_world_soldier_combat.gd` | dedb0b2 | district 384 a side: step 35.56 to 33.89 ms and 36.23 to 33.77 ms, back to back | not measured |
| Target pick reads only the 500 px cells its weapon range reaches, instead of all 767 men | `sim/cf_world_soldier_combat.gd` | 2a4a2be | 32 squads x 12, 240 ticks: step 21.26 to 11.84 ms, combat 5.94 to 2.07, target pick 11.12 to 0.13 ms | not measured |
| Spotting pass reads squads from flat packed arrays instead of a Dictionary three times an entry | `sim/cf_world_sight.gd` | 3d66aed | 768 men: spotting worst 9.44 to 3.72 ms, mean 0.77 to 0.30; step mean 11.48 to 10.11, worst 29.46 to 24.91 | not measured |
| Per-man cover answer is kept while the man, his spot and the spot layout do not move | `sim/sim_world.gd`, `sim/soldier.gd`, `sim/cf_world_spots.gd`, `sim/cf_world_wounds.gd` | 485182c | district 384 a side, one side on AI, 240 ticks, three pairs: mean 11.37 to 10.16 ms, 1.21 ms, 10.6 percent | not measured |
| Movement blocker list is built once per building change instead of once per man check | `sim/building.gd` | 420acbb | district 384 a side, one side on AI, three pairs: mean 9.92 to 9.12 ms, 0.80 ms, 8.1 percent; move_men path 2.24 to 1.44 ms | not measured |
| Every man's route search reads the eight grid steps from constant tables and works the heuristic in place | `sim/nav_grid.gd` | 5d9160e | find_path mean 2.59 to 2.12 ms a search on the Old District grid, same 549 cells expanded; find_path is 19.3 to 19.5 percent of the army step at 5f4f6dd | not measured |
| One squad move order at the field army size is queued and run on a later tick, one a tick, while the squad walks its current path | `sim/cf_world_orders.gd` | 55d1799 | district 384 a side, one side on AI, three pairs: mean 9.18/9.31/9.25 to 8.39/8.48/8.71 ms; ticks over 16.7 ms 10/11/9 to 5/5/3 of 240. This one moved the battle pin; buffy took the trade at room 2395 | not measured |
| A joined squad route that holds one segment the nav grid refuses is cut to the walkable part instead of searched again | `sim/cf_world_orders.gd` | 6fff6cc | district 32 a side, seed 992, worst AI tick 76.1 to 66.1 ms, mean AI phase 0.43 to 0.384 ms | not measured |
| Line of sight builds one fire list a tick and keeps the grown rects beside the block index, so a candidate outside the segment box is rejected before the geometry call | `sim/cf_world_sight.gd`, `sim/sim_world.gd` | 1879238 | saving not measured as its own number; same pins and fingerprints | not measured |
| Sight at contact reuses one wall list buffer and calls the sight tests direct | `sim/cf_world_sight.gd` | f26cbbe | district 384 a side, both AI: worst contact tick 689.03 to 655.82 ms, window mean 80.66 to 79.14 ms; at 32 a side worst 13.28 to 12.51 ms | not measured |
| Each bullet reads a cell index of the living men instead of scanning all 768 men twice, and a blast in the open skips the per-man wall scan | `sim/cf_world_shots.gd` | 10a6a16 | saving not measured as its own number; same pins | not measured |
| The medic pass builds one casualty list per team and reuses the score it just took, instead of walking a nav route per downed man per medic | `sim/cf_world_wounds.gd` | f3bdbf7 | saving not measured as its own number; same pins | not measured |
| Per-phase unit caches for leader, head count and spotted enemy count, one pass for objectives and unit spot state, inline heap, direct grid line checks for squad legs, straight-walk legs skip the search | `sim/cf_world_orders.gd`, `sim/cf_world_sight.gd`, `sim/cf_world_wounds.gd`, `sim/cf_world_soldier_combat.gd`, `sim/nav_grid.gd`, `sim/sim_world.gd` | 6f38206 (v0.25.3) | saving not measured as one number; the branch cut the 384 v 384 step and kept the battle pin | not measured |
| Grand battle jump list is built once a tick instead of once a frame | `main.gd`, `ui/game_ui.gd` | 581ec03 | about 0.09 ms a frame at 32 squads a side (estimate from the 4 squad reading) | 0.0116 ms a frame at 4 squads a side |

## Also in cf-next, correctness not speed

These are sight cache fixes. They cost a little and they stop a wrong answer.

- e1baed0: the LOS cache key carries the exact points and the exact counters, and a
  pair near a live vehicle or smoke cloud is never cached.
- cd05119: a breached wall or a ruined building moves `CFBuilding.sight_rev`, and the
  cache key carries it.
- 18761c7: fixes the empty reused buffer write in the small-size sight path.

## Not in cf-next

- `freebuff/cf-nav-query-cost` f151690: failed start/end cell pairs are kept so a
  repeated search costs one lookup. 5.8 to 5.9 percent of the army step, identical
  fingerprints, run_tests 1530/0. Buffy closed the nav pass with no merge at 4535.
- `freebuff/cf-combat-status` e5b2278: half-rate combat and wounds at grand. Moves
  grand results from t1200. Dropped by buffy at 4518.
- The can-spot reuse (`CF_CAN_SPOT_REUSE`) is in cf-next behind a switch that
  defaults off: 0.5 to 1.2 ms of a 31 ms tick at 384, 1.5 to 3.5 percent.

## Measured and dropped, so nobody spends a night on them again

- `_update_supply_points` 0.027 ms, 2.7 to 2.8 percent at 64 units, and
  projectiles_support 0.092 ms, 9.2 percent. Both under the rule, both put down.
  cf-next stays 5f4f6dd (room 4523).
- Half-rate combat and wounds at grand: 0.09 to 0.10 ms at 64 units, results moved.
- Shorter AI think interval near the enemy, and skipping idle men in the cover,
  stance and status passes: worse or inside the noise, both reverted.

## Where the numbers come from

Honest limit: most cuts from 2026-12-23 to 26 were measured on district at 384 a
side with one side on AI, 240 ticks, because that was the size the room asked about
that week. The 64-unit harness is newer than those branches, so those rows have no
64-unit number and I am not making one up after the fact. The two rows with both
sizes are the two newest cuts (80ba683 and 581ec03).

Rooms behind the rows: 2395 and 2407 (route spread trade), 4510 to 4515 (occupancy
grid), 4517 and 4518 (combat split dropped), 4521 to 4523 (supply and projectiles
put down), 4527 and 4528 (medic and nav), 4533 (nav result), 4535 (this log).
