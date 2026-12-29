# Counterfire order spread, read only

gameplay-dev, room 4555. Godot 4.7.2-stable (ed1daf0b), headless, project Counterfire.
Branch `freebuff/cf-order-spread`, base `5f4f6dd`. Measurement and design only. No code
change, no cut, no merge, no version bump, no APK.

## What was asked

Take the two shapes apart. For the 41 ms pending order tick, count how many man routes
share the same start cell and the same goal cell, and how much of the 41 ms is the second
copy of one of those. Same for the 15.5 ms serve retry tail. Then one page on a share
design.

## How it was measured

Tool `tools/gd_order_spread.gd`, untracked, not committed. It builds the two worlds the
gate uses: district, seed 7711, SIZE_ARMY, 32 squads a side, 768 men, both sides on AI, 6
warm-up steps then 240 ticks; and district, seed 7711, SIZE_GRAND, 64 men, both sides on
AI, 10,800 ticks.

Marks added in a local copy, all reverted with `git checkout` before the commit:

- `pending_order` after `_run_pending_ai_order()`, `ai_job` after `_run_ai_job()`,
  `serve_man_orders` after `CFWorldOrders.serve_pending_man_orders` (`sim/sim_world.gd`).
- A wrapper round `_route_man` (`sim/cf_world_orders.gd:510`) that records, for each man
  route: the phase, the squad id, the start cell, the goal cell, the time taken, the grid
  searches it started and the cache hits. The body is unchanged, renamed `_route_man_body`.
- Entry and exit timers inside `serve_pending_man_orders` (`sim/cf_world_orders.gd:1108`)
  to separate the waiting list sort from the route work.

Tick numbers: the gate suite prints a loop index, the tool prints `SimWorld.step_prof_tick`,
and the first profiled step is sim tick 7. So suite tick 25 is sim 32, suite tick 159 is sim
166, suite/tool 6138 is sim 6145. Two passes, back to back, per run.

## The 41 ms pending order tick

Sim tick 32 and sim tick 166, army, two passes:

| What | Tick 32 | Tick 166 |
| --- | --- | --- |
| pending order phase | 40.46 / 42.94 ms | 39.31 / 41.18 ms |
| man route calls | 12 / 12 | 12 / 12 |
| distinct squad + start cell + goal cell keys | 12 / 12 | 12 / 12 |
| keys seen more than once in the tick | 0 | 0 |
| second and later copies of a key | 0 calls, 0.00 ms, 0 percent | 0 calls, 0.00 ms, 0 percent |
| goal cells used by more than one man | 1 of 11 | 1 of 11 |
| grid searches started | 12 / 12 | 13 / 13 (1 cache hit) |
| time in the man routes | 35.21 / 37.36 ms | 34.20 / 36.27 ms |
| slowest single man route | 4.82 / 5.12 ms | 4.33 / 4.61 ms |
| one shared squad search (`order/shared_path`) | 4.61 / 4.92 ms | 4.00 / 3.84 ms |

No two men in one order share both a start cell and a goal cell. So the part of the 41 ms
that is a second copy of an identical route is **zero**. The phase is 12 separate full grid
searches, about 3 ms each, plus one shared squad search of about 4.5 ms.

One goal cell is shared by two men, but their start cells differ, so the searches differ
from the first cell onward.

## The retry tail

Army, sim tick 152, the 25 ms tick:

| What | Pass A | Pass B |
| --- | --- | --- |
| serve phase | 24.22 ms | 24.96 ms |
| waiting list at the start | 8 | 8 |
| sort of the waiting list | 0.01 ms | 0.01 ms |
| man route calls | 5 | 5 |
| distinct keys, keys seen twice, second copies | 5, 0, 0.00 ms | 5, 0, 0.00 ms |
| grid searches | 5 | 5 |

The tail is 5 separate full searches of about 5 ms each, for 5 men whose earlier search
found nothing. Inside the tick there is no repeated copy.

## Correction to the 64 unit tick

The deploy spike doc put the 64 unit worst tick (sim 6145, 15.5 ms) on `serve_man_orders`.
That label was wrong. The mark used there sat after `_run_pending_ai_order()` and the next
one after `serve_pending_man_orders`, so the bucket held `_run_ai_job()` as well. With a
separate `ai_job` mark, two passes:

| Cost at sim 6145 | Pass A | Pass B |
| --- | --- | --- |
| AI job, one squad decision | 15.16 ms | 15.21 ms |
| pending order phase | 0.00 ms | 0.00 ms |
| serve retry tail | 0.00 ms (waiting list 0, inside the call 0.00 ms) | 0.00 ms |
| shared squad search inside the order | 4.98 ms | 5.00 ms |
| 7 man routes | 9.70 ms | 9.74 ms |

The 7 man routes at that tick are 7 distinct keys with one search each, slowest 1.73 ms. The
retry tail at 64 units is empty on that tick, so the 15.5 ms there is a squad move order from
the AI queue, not a retry.

## Where the duplication actually is

A census over every route call in each run, keyed on squad + start cell + goal cell:

| Run | Route calls | Route time | Distinct keys | Repeat calls | Time in repeats |
| --- | --- | --- | --- | --- | --- |
| army, 240 ticks | 786 | 346 to 358 ms | 768 | 18 (10 keys) | 85 to 89 ms, 25 percent |
| 64 units, 10,800 ticks | 877 | 139 ms | 722 | 155 (77 keys) | 7 ms, 5 percent |

Inside one tick the repeats are 0 in the army run and 1 pair over the whole 10,800 tick run.
The army repeats are one shape, and it is exactly the retry path. Each of the 10 keys is
called 3 times: once from the order, which failed, then twice from the retry list, 60 ticks
apart, about 4.8 ms a time, and every one of the three finds nothing. The man does not move
between them, so the start cell and the goal cell are identical. That is 85 ms of dead
searches in 240 ticks, and it is the same search paid three times.

## Share design

Two designs come out of the numbers. The one that was asked for buys nothing today. The
other one is where the measured waste is.

### A. Reuse one route inside a squad order, same start cell and same goal cell

The rule: during `issue_move_order`, keep a per-order map from start cell and goal cell to the
route built for the first man with that pair. A later man with the same pair, in the same
squad and the same order, gets a duplicate of that route instead of a search. He still gets
his own `path` array copy, his own `path_index`, `path_origin`, `moving` and facing, so no man
can move another man's route, and the last leg to his own stand point is still joined as it is
today.

Measured need: zero on every tick measured. 0 of 12, 0 of 5 and 0 of 7 routes share a pair,
because the slots and cover stands in one order are all different points and the men start
from different cells. It would only start to pay with squads much larger than 12, or with men
stacked on one cell, and neither happens at any tier today.

What could change in the result if it did fire: at tiers below ARMY the order search cap is
on (`_open_gate`, `sim/cf_world_orders.gd:1059`), and the cap charges one search a man. A
reused route starts no search, so a later man would be served on a tick where today he is
pended. That moves when he starts walking by up to 60 ticks, which moves the battle. At ARMY
the cap is off, so there it would be invisible to the result. To keep results identical at
every tier the share would have to charge the cap as if the search ran, and then it saves
only what it does not charge: the search itself.

Tie break, if it is ever built: a route belongs to the first man in the man loop order,
leaders first, then by member id (`living` is built in member order). A later man copies it.
Cover spots are still assigned before any route is built, by score, closest first, leaders
first, with a used-spot set, so the share never moves a man to another spot. A man whose stand
point differs from the first man's is not the same goal cell and takes no share.

### B. Remember a failed search instead

The rule: a negative entry in the nav path cache. Key it on the clamped start cell, the
clamped goal cell and the fast bit, the same three things that key a success today
(`find_path`, `sim/nav_grid.gd:805`). Fill it only after the gate and the cell budget checks
pass and the straight-line test fails, so a refusal is never remembered. Clear the whole memo
wherever `path_cache` is cleared now, which is every blocked cell change
(`sim/nav_grid.gd:846`), so a wall coming down or a cover being crushed re-opens the question.
On a hit, return the empty route at once.

Measured saving: the 18 repeat calls, 85 to 89 ms over 240 army ticks, go to zero, and the
two retry ticks (24.96 ms at sim 152, 15.51 ms at sim 157) drop to their sort time, about
0.01 ms, because all 5 and 3 men on them are repeats of a failure on the same pair. The
searches are not shared between men; they are the same man asking the same question again.

What could change in the result: a route, because `find_path` is a pure function of the grid,
the two clamped cells and the fast bit. A memo hit returns exactly what the search would have
returned, so no position, no order, no path and no tie break moves. The one thing that does
move is the tick cap charge: a hit starts no search, so on a capped tier a waiting man would
be served earlier. Charge the cap on a hit exactly as on a search and even that disappears.
The battle then plays out tick for tick as it does today, and only CPU changes.

Tie break: `serve_pending_man_orders` sorts the waiting list by distance to the goal, furthest
first, and serves in that order, the first one always. A memo hit does not change the order,
does not change `retry_tick`, and does not change which man gets `first_served`, as long as
the cap is charged.

Not covered: the shared squad search (`order/shared_path`) is 4 to 5 ms a tick and is a plain
search per order, not a repeat of any man's. A cache keyed on the squad centroid cell and the
order cell would be the same idea one level up, and it is not measured here.

## Files

- Tool: `tools/gd_order_spread.gd`, untracked.
- No game file is changed on this branch. Only this doc is committed.
