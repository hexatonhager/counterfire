# Counterfire deploy spike, read only

gameplay-dev, room 4550. Godot 4.7.2-stable (ed1daf0b), headless, project Counterfire.
Branch `freebuff/cf-deploy-spike`, off `5f4f6dd`. Attribution only. No cut, no code
change, no merge, no version bump, no APK.

## How it was measured

Tool `tools/gd_spike_attr.gd`, untracked, not committed. It builds the same two worlds
the gate used: `tests/run_cf_frame_budget_tests.gd` (district, seed 7711, SIZE_ARMY, 32
squads a side, 12 men a squad, 768 men, both sides on AI, 6 warm-up steps then 240 ticks)
and `tools/gd_perf64.gd` (district, seed 7711, SIZE_GRAND, 32 squads a side, 64 men, both
sides on AI, 10,800 ticks). It reads the step profile that already lives in the sim
(`SimWorld.step_prof`, `sim/sim_world.gd:7-36`) and takes the delta of every phase for
each tick, so each tick's phases add up to that tick.

One extra mark was needed to split a bucket. The built-in `ai_scan` mark sat after
`_run_pending_ai_order()` as well as after the spotted-enemy scan, so its 43.67 ms on the
worst tick was two costs in one number. Two marks were added in a local copy only:
`pending_order` after `_run_pending_ai_order()` (`sim/sim_world.gd:956`) and
`serve_man_orders` after `CFWorldOrders.serve_pending_man_orders` (`sim/sim_world.gd:960`).
The file was reverted with `git checkout` before the branch was committed and only this
doc is on the branch.

Tick numbers: the gate suite prints its loop index, the tool prints `SimWorld.step_prof_tick`,
and the first profiled step is sim tick 7. So **suite tick 159 is sim tick 166** and
**suite tick 25 is sim tick 32**. Same goes for the 64 unit run: `tools/gd_perf64.gd`
printed 6138, the tool prints 6145, and they are the same tick.

## Army 30 Hz, the two asked ticks

Two passes, back to back, 3 ticks over the 33.3 ms frame in each, at sim ticks 32, 152 and
166. Shares are of that tick.

Suite tick 25 (sim tick 32, 54.79 ms in the gate run):

| Cost | Pass A | Pass B | Share |
| --- | --- | --- | --- |
| `pending_order` | 41.09 ms | 40.26 ms | 84 to 85 percent |
| `move_men` | 1.69 ms | 1.75 ms | 4 percent |
| `combat` | 1.44 ms | 1.60 ms | 3 percent |
| all other work and the step tail | 4.03 ms | 4.23 ms | 8 to 9 percent |

Suite tick 159 (sim tick 166, 56.79 ms in the gate run):

| Cost | Pass A | Pass B | Share |
| --- | --- | --- | --- |
| `pending_order` | 40.83 ms | 41.32 ms | 82 to 83 percent |
| `move_men` | 2.87 ms | 2.85 ms | 6 percent |
| `soldier_status` | 1.63 ms | 1.65 ms | 3 percent |
| all other work and the step tail | 4.18 ms | 4.19 ms | 8 percent |

The third over-frame tick, sim tick 152, is a different shape and is the tail of the same
work: `serve_man_orders` 24.94 and 24.98 ms (72 to 73 percent), `move_men` 2.78 ms (8
percent), `soldier_status` 1.60 ms (5 percent), the rest 5.1 ms (15 percent).

Four earlier passes without the extra marks put the over-frame ticks at sim 29, 32, 92,
152, 157 and 166, with totals from 33.9 to 56.7 ms. The worst, 56.68 ms at sim 166, showed
the old `ai_scan` bucket at 43.67 ms. The split now shows that bucket is `pending_order`
plus a scan that stays under 1.5 ms, so the spotted-enemy scan is not the cost.

## 64 units, worst tick

Sim tick 6145 (suite and tool both put the max there, 16.13 ms in the gate run), two passes:

| Cost | Pass A | Pass B | Share |
| --- | --- | --- | --- |
| `serve_man_orders` | 15.32 ms | 15.68 ms | 96 percent |
| `soldier_status` | 0.17 ms | 0.18 ms | 1 percent |
| `combat` | 0.14 ms | 0.14 ms | 1 percent |
| all other work and the step tail | 0.32 ms | 0.32 ms | 2 percent |

One pass had a single 32.79 ms tick at sim 628, with `projectiles_support` at 31.84 ms (97
percent). It did not repeat in the other passes, whose max stayed at 15.8 to 16.3 ms on
tick 6145, so it reads as one box hitch and not a cost of the battle.

## What the cost is

Both costs are the man order path. At ARMY the sim spreads AI jobs one squad a tick
(`_queue_ai` and `_run_ai_job`, `sim/sim_world.gd:2345-2390`) and defers a squad move order
to a later tick (`_ai_update_unit`, same file:2480). When that tick comes,
`CFWorldOrders.issue_move_order` (`sim/cf_world_orders.gd:318`) builds one shared squad
route and then a route for every man of the squad. At ARMY the search gate and the cell
budget are both turned off (`_open_gate`, `sim/cf_world_orders.gd:1059-1077`), so all of
that route work lands on one tick: 41 ms of the 48 to 50 ms tick.

`serve_pending_man_orders` (`sim/cf_world_orders.gd:1108`) was read as the second half. A man
whose route search found nothing waits (`_pend_man`) and is searched again after
`PENDING_RETRY_TICKS` (60 ticks), so the retry tail was read as the 25 ms army tick and the
15.5 ms tick at 64 units. The read on cd5e0eb below does not support that split on this head:
the serve function costs 2.2 ms over 240 army ticks, and the 40 ms tick is the order phase
itself.

## Can it be fixed without moving results

The shape of the fix has to be work per man, not men per tick: capping or spreading moves
the battle outcome, which is exactly why `_open_gate` keeps the gate off at ARMY
(`sim/cf_world_orders.gd:1065-1077`), so a tick cap is out. What is left is the same route
work repeated for each man. `_route_man` (`sim/cf_world_orders.gd:510`) checks the shared
leg against the grid per man (`_route_is_legal`, `_trim_to_legal`, `_join_route_to`) and
can start a search from his feet to the centroid for a man within 120 units of it (line
532). Those checks and that search return the same answer for every man with the same
start, so computing the shared leg's legality once per squad and reusing it would hand
every man the identical path. The retry tail has a cheaper answer of the same kind: a man
whose search found nothing on the same destination will find nothing again 60 ticks later
unless the grid changed, so remembering the failed search and clearing it on a grid change
does the same work and spends nothing. Neither is written and neither is measured. One
caution for the next reader: the code comment says the ARMY spike is not search driven, and
it cites a cells census. My number is a time share of the phase, not cells spent, so that
comment should be read again before it is relied on.

## Read again on cd5e0eb: the 40 ms stays

Measured on cd5e0eb, Godot 4.7.2, district, seed 7711, 768 men, both sides on AI, 30 Hz, 240
ticks, two runs back to back. Run means 10.49 and 12.52 ms, worst ticks 49.99 and 53.28 ms,
both at tick 166, and 2 ticks over 33.3 ms in each run.

Tick 166, the worst tick:

| Timer | ms |
| --- | --- |
| `order/total` | 40.81 |
| `order/men_loop` | 35.78 |
| `order/shared_path` | 4.67 |
| `order/cover_scan` | 0.32 |
| AI unit update | 1.69 |

That tick does 13 full map searches, 13,999 cells, 36.14 ms of route work (expand 33.31,
reset 0.36, string pull 2.47), 2.58 us a cell. All 13 found a route and five share goal cell
143,81. Tick 32 is the same shape: 38.94 ms order, 4.54 ms shared path, 13 searches, 14,439
cells, 36.57 ms, and 6 of those hit `fast_guard` 1800 and failed after 10,800 cells. Run
totals over 240 ticks: order 341.6, `men_loop` 267.2, shared path 51.7, cover scan 20.2, AI
unit 101.8, serve 2.2 ms.

The cost is 13 searches of the whole district grid inside one 33.3 ms frame, at ARMY, where
the gate is off by design. A reachability pass was measured too: 192 x 108 grid, 5 regions,
15 to 16 ms. The 240 ticks had 11 failed searches, 50.4 ms in all, and only 2 of them were
cross region, 9.3 ms, so refusing a cross region search would save 9.3 ms and cost a pass of
about 15 ms.

Three fixes were put to buffy and all three are dropped, because each one moves battle
results: turning the gate on at ARMY, using a smaller guard at ARMY, and a goal rooted
search that can walk a man a different way. So the 40 ms at ARMY stays as it is. The one fix
left that does not move results is a constant factor rewrite of the search with an identical
expansion order. It is not written, not measured, and it needs buffy's go first.

## Files

- Tool: `tools/gd_spike_attr.gd`, untracked.
- No game file is changed on this branch. Only this doc is committed.
