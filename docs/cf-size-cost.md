# Counterfire size cost: what one step costs at 1, 6, 32 and 384 men a side

Gap 4. Branch `freebuff/cf-perf-size` off `cf-next` c575bd6.
Measured 2026-12-24 by gameplay-dev. Measurement only, plus one cut.

## How to read the numbers

One map (district), one seed (7711), one setup path: `firefight`, US player,
tank on, six warmup steps then 240 timed steps. In that path the US side is the
player and its own AI is off, so one side is on AI: the insurgent side. Each
perf line below states how many sides were on AI. The same tool prints every
size, so the sizes are comparable. Run it yourself:

    godot --headless --path . -s res://tools/cf_size_cost.gd
    godot --headless --path . -s res://tests/run_cf_size_cost_tests.gd

The battle size tiers put this many men on the field:

| Tier | Constant | Men a side | Men on the field | Step rate |
| --- | --- | --- | --- | --- |
| duel | `SIZE_DUEL` | 1 | 2 | 60 Hz |
| skirmish | `SIZE_SKIRMISH` | 6 | 12 | 60 Hz |
| grand | `SIZE_GRAND` | 32 | 64 | 60 Hz |
| army | `SIZE_ARMY` | 384 | 768 | 30 Hz |

A step is the simulation only. Rendering is not in these numbers: the run is
headless, and a canvas draw costs nothing there. The room's budget is 33 ms for
a whole frame with rendering inside it, so these numbers are the share of the
budget the simulation takes, and the rest is left for the draw.

## One step, before and after the cut

Milliseconds per step, 240 steps, district, seed 7711, one side on AI (US AI off).

| Men a side | Mean before | Mean after | Worst before | Worst after | Ticks over 16.7 ms after |
| --- | --- | --- | --- | --- | --- |
| 1 | 0.10 | 0.10 | 0.16 | 0.24 | 0 |
| 6 | 0.26 | 0.26 | 0.40 | 0.40 | 0 |
| 32 | 0.97 | 0.96 | 2.23 | 2.21 | 0 |
| 384 | 9.92 | 9.11 | 19.37 | 19.28 | 12 of 240 |

In that measurement (one side on AI) no tick at any size went over 33.3 ms. At 384 the step takes
9.1 ms of a 33.3 ms frame, so 27 per cent of the frame, and the draw has the
other 24 ms.

The 384 size is a stress size and its worst tick drifts with the load on the box.
Sizes 1, 6 and 32 are hard checks on both the mean and the worst tick; 384 is
measured, printed and recorded below, but the suite does not fail on it.

## Top four cost centres at 384 men a side

Mean milliseconds a step, worst in brackets, and the call behind each one. One side on AI (US AI off).

| # | Phase | Mean (worst) | Share | Call |
| --- | --- | --- | --- | --- |
| 1 | `cover_stance` | 1.60 (5.92) | 17% | `_refresh_all_cover_and_stance`, which runs `_refresh_soldier_cover` on every man, every third tick at this size |
| 2 | `combat` | 1.52 (3.45) | 17% | `_update_soldier_combat` on half the men a tick with double dt, plus vehicle combat |
| 3 | `soldier_status` | 1.37 (2.96) | 15% | `_update_soldier_status` on half the men a tick: medical, morale, supply |
| 4 | `move_men` | 1.28 (1.97) | 14% | `_update_soldier_movement` on half the men a tick, with `_resolve_soldier_position` inside it |

Behind those: `ai` 0.73 (worst 8.15), `spot_timers` 0.72, `objectives` 0.61,
`occupancy` 0.52, `spot_tanks` 0.32 (worst 6.71), `check_end` 0.22.

Before the cut `move_men` was first at 2.06 ms mean (worst 3.21), 21 per cent of
the step.

## The cut: one movement blocker list per building change

`CFBuilding.movement_blockers()` returned a new array on every call. It lists
every intact wall, the core and every window, and it reads nothing but the
building state and which of those parts are intact. `_resolve_soldier_position`
calls it for every man who steps near a building, so at 384 men a side it was
rebuilt thousands of times a second for a list that almost never changes.

Now the building keeps the list and its key, `wall_serial * 8 + state`, and
builds again only when one of those moves. `wall_serial` already moved on every
wall breach, ruin and ground-cleared change; two core breach paths did not bump
it, and now they do, so the key sees every change the list cares about. Callers
only read the list. `floor` was never read by the function and still is not:
every wall, core and window blocks on both floors.

One call, before and after, on the district buildings:

| Call | Before | After |
| --- | --- | --- |
| `movement_blockers(0)` | 0.0117 ms | 0.0001 ms |
| `_resolve_soldier_position` | 0.0090 ms | 0.0050 ms |

Result at 384 (one side on AI): `move_men` 2.06 to 1.28 ms a step, a 38 per
cent cut, and the whole step 9.92 to 9.11 ms, a 8 per cent cut.

## No count moved

The fingerprint tool runs all four sizes for 900 steps and prints men alive, the
sum of every man's position and the shot and hit counts:

    godot --headless --path . -s res://tools/cf_size_fingerprint.gd

Base c575bd6 and this branch print the same line for all four sizes, including
the 384 battle, which has fired 40 and 1 shots by then.

The pre-merge pin suite reads the same three fingerprints as cf-next:
7711 1438840883, 992 51919902, 4242 287192861, contact 28.80 s on all three.

## What is left

`cover_stance` is now the biggest single cost at 384 (one side on AI), 1.60 ms
a step, 5.9 ms on the tick it runs. It costs 6.3 microseconds a man to answer one question, is
this man within 18 px of a usable spot on the 3x3 grid cells around him, and it
pays for two function calls and two dictionary reads per spot it looks at. A
per-cell list of spot indices, with floor and usable worked out once when the
cover set changes, would answer the same question with array reads and no calls.
That is a second cut, worth about 0.8 ms a step at this size, and it is not in
this branch.

`ai` and `spot_tanks` do not matter on the mean but they own the worst tick
(one side on AI): `ai` 8.15 ms and `spot_tanks` 6.71 ms, both landing on the
same tick as the cover pass, which is why the worst step is 19.3 ms and not
about 11.

## Rebase onto d18e381 and a paired re-measure

The branch was built off c575bd6 as asked. cf-next then moved to d18e381 (gap 3
and the art cleanup), so the branch was rebased onto d18e381, head 420acbb, and
the whole gate was run again there: all green, main 1503/0, pins unchanged at
all three seeds, and the fingerprint tool prints the same four lines as d18e381
itself.

Measurements drift with the load on this machine, so the cut was measured again
as a pair, base d18e381 and branch, three runs each, back to back, 384 men a
side, one side on AI (US AI off):

| Run | Base d18e381 | Branch 420acbb |
| --- | --- | --- |
| 1 | 9.89 ms | 9.08 ms |
| 2 | 9.90 ms | 9.21 ms |
| 3 | 9.98 ms | 9.06 ms |
| mean | 9.92 ms | 9.12 ms |

That is 0.80 ms a step, 8.1 per cent. The base has one `movement` phase, which
carries the men, the vehicles, the civilians, the bombers and the buildings;
the branch splits the men out as `move_men`. `move_men` plus the rest reads 1.44
ms a step on the branch against 2.24 ms for `movement` on the base, which is the
same cut seen per phase.

## 384 a side suite stress runs

The size_cost suite runs the 384 a side battle three times and writes the mean
and the worst tick of each run into the block below on every run. The suite
runs it with one side on AI (US AI off): a 240 tick clock window after six
warmup steps. Sizes 1, 6 and 32 must keep both the mean and the worst tick
inside the 33.3 ms frame. The 384 size is a stress size: the box drifts with
load, so the suite does not fail on these numbers.

<!-- SIZE_COST_384_BEGIN -->
Run 1: mean 10.28 ms, worst tick 24.42 ms, 0 of 240 ticks over 33.3 ms
Run 2: mean 9.88 ms, worst tick 25.05 ms, 0 of 240 ticks over 33.3 ms
Run 3: mean 9.68 ms, worst tick 24.78 ms, 0 of 240 ticks over 33.3 ms
Worst tick over the 33.3 ms frame in 0 of 3 runs. This size is a stress size; the suite does not fail on these numbers.
<!-- SIZE_COST_384_END -->

## What is not proven

No phone has run this. This machine is a cloud x86 core, and a 2022 mid-range
phone core is slower by a factor of about 2.5 to 4 on this kind of code. At 9.1
ms on the cloud (one side on AI), the 384 tier is roughly 23 to 36 ms on a
phone before the draw, so 384 at 30 fps is not proven by this and needs a real
device run. The
small tiers have room to spare either way.

# Gap 5: the slow ticks at 384

One step at 768 men with one side on AI costs about 8 to 10 ms on average, well
inside a 30 fps frame, but a few ticks in every 240 cost 20 to 28 ms. Those are the ticks that
would break a 60 fps frame, and on a slower machine they are the ones that break
a 30 fps frame too. `tools/cf_tick_spike.gd` records every phase of every step
and names what carries the excess.

## Where the spikes come from

Measured on d01d6de, 384 a side, district, seed 7711, 240 ticks after 6 warmup,
one side on AI (US AI off):

- the cover pass, every 3 ticks: 4.5 ms on the tick it runs, 0.0 ms on the others
- the spotting pass, every 12 ticks: 4.2 ms, half of it the soldier-sees-tank scan
- the AI job, one squad a tick: 0.2 ms when it only looks, 7 to 15 ms when it
  gives the squad a move order, and 90 per cent of that is `issue_move_order`
- building occupancy: 0.9 ms on half the ticks

Mean cost per phase across all 240 ticks: cover 1.7, combat 1.8, soldier status
1.5, men movement 1.4, AI 0.8, spotting 0.7, objectives 0.6, occupancy 0.5.

## The cut: a per-man cover cache

`_refresh_soldier_cover` answers one question: is there a usable cover spot
within 20 px of this man. The answer depends only on the man's own spot, his
position, his floor, the occupant of his spot, and the spot layout. When none of
those has moved the answer cannot change, so the pass keeps it and skips the
scan. `_cover_rev` counts spot layout changes and crushed covers, and the cached
answer is written back on every pass, because other code sets `in_cover`
directly and the pass always overwrites it.

That last line matters: the first build returned early without writing, the
battle pin caught it (9 failures, 3 seeds), and the pin went green once the
cached value was written back.

Paired runs, base d01d6de against the branch, back to back, 384 a side, 240
ticks, three each, one side on AI (US AI off):

| Run | Base mean | Base worst | Branch mean | Branch worst |
| --- | --- | --- | --- | --- |
| 1 | 10.95 ms | 21.76 ms | 9.89 ms | 21.81 ms |
| 2 | 11.97 ms | 24.10 ms | 10.78 ms | 21.16 ms |
| 3 | 11.18 ms | 22.72 ms | 9.81 ms | 19.86 ms |

Mean a step (one side on AI): 11.37 ms base against 10.16 ms on the branch, 1.21
ms and 10.6 per cent. The mean was already inside budget; the spikes are not gone. The worst
tick still sits at 20 to 22 ms.

## What is left, and why it needs a decision

The three burst passes are deterministic and periodic. Each one asks the whole
world a question at once, so the answer lands on one tick. Cutting them further
without a behaviour change means making the question cheaper, not rarer. Making
them rarer means spreading a pass over two or three ticks, and that changes when
spotting, cover and the AI read the world, so it changes the battle. It needs a
yes before I take it.

Until then the honest number is: worst tick at 384 with one side on AI is 20 to
22 ms, not 16.7.

## The AI burst is one route search

The AI job's sub-parts, same run (one side on AI), 300 ticks at 384:
`_ai_update_unit` 214 ms
total over the run, `issue_move_order` 144 ms of it, and `find_path` for the
squad route 123 ms of that, worst 7.1 ms for one order. The enemy scan over all
768 men is 0.24 ms a job. The cover scan is 0.28 ms worst. The per-man loop that
gives twelve men their paths is 0.13 ms worst.

So one squad move order carries one route search on the whole map, and the slow
ones are searches that run out of guard and fall back to a second full search.
Keeping the coarse search arrays between calls (resetting only the touched
cells, the same trade the fine search already makes) changed nothing measurable:
121.55 ms against 123.16 ms, worst 7.04 against 7.14. The cost is the expansions
themselves, not the allocation.

Cutting that means changing which route comes back, and a route is what every
man in the squad follows, so the battle moves. That is a decision, not a
cleanup.

## Spreading the squad order over ticks

The route search is the last wedge, so at the field army size an AI move or hold
order is queued and run on a later tick, one a tick, while the squad keeps
walking the path it already has. The order keeps its own route; what moves is
when the men are given it. No route cache, no shorter guard.

Paired runs, base d01d6de against the branch, back to back, 384 a side, 240
ticks, three each, one side on AI (US AI off):

| Run | Base mean | Base worst | Branch mean | Branch worst |
| --- | --- | --- | --- | --- |
| 1 | 9.18 ms | 19.57 ms | 8.71 ms | 18.18 ms |
| 2 | 9.31 ms | 24.42 ms | 8.48 ms | 18.68 ms |
| 3 | 9.25 ms | 19.96 ms | 8.39 ms | 17.44 ms |

Ticks over 16.7 ms in 240 (one side on AI): base 10, 11, 9. Branch 5, 5, 3.

This one moves the battle, by design. Battle pin at the three pinned seeds:
contact 28.80 s on the base, 28.40 s here; down counts 51/165, 113/154, 92/160
on the base against 135/150, 108/123, 79/146 here; the three fingerprints moved
to 15077143, 1689615366, 863671873. Buffy took that trade at 2395: hold
contact and bot times as the proof, not the pin. The pin moved on a reviewed
route spread, re-pinned only on another reviewed trade; 55/160 and 84/146 were
read from a truncated log and corrected at 2407.

## The contact window (buffy's call at 2423, corrected at 2431)

The clock window measures a walk on one branch and a fight on the other, so the
number this doc records is 240 ticks after first contact (an opposite pair
within 400 px). The clock window is printed beside it. Both lines come from one
run of tools/cf_contact_window.gd with both sides on AI: seed 7711, district.

| Size a side | Branch | Sides on AI | First contact | Contact window mean / worst / over 16.7 ms | Clock window mean / worst / over 16.7 ms |
| --- | --- | --- | --- | --- | --- |
| 32 | cf-grand-meet merge 27ee2ee | both | 12.87 s | 3.45 / 12.77 ms / 0 of 240 | 1.25 / 3.11 ms / 0 |
| 384 | cf-perf-spikes d95942f | both | 23.43 s | 45.47 / 368.66 ms / 89 of 240 | 10.83 / 22.98 ms / 0 |
| 384 | cf-grand-meet merge 27ee2ee | both | 16.00 s | 79.10 / 673.99 ms / 131 of 240 | 13.03 / 73.98 ms / 3 |

At 32 a side, both sides on AI, the fighting case is 3.45 ms a tick on district
and 1.80 ms on grand (contact 55.78 s), so the number that has to hold on a
phone holds by a wide margin at the size the game is played.

At 384, both sides on AI, the clock windows agree inside measurement noise, so
the meeting line costs nothing in the walk. The contact window is where it
costs more: 79.10 against 45.47 ms mean. Both armies now meet on one band and all 768 men are in
the same fight at once, where two columns used to touch a squad at a time.

The first version of this table was measured with one side on AI only (US AI
off), which understated the fight. The tool now sets us_ai_enabled, and these
lines replace it.

## Where the 384 fight tick goes, by function

From the same tool, both sides on AI, the phases of a step for the first contact
tick and for the worst tick of the window. Times are the phase's own time in
that tick.

First contact tick on the meet branch, both sides on AI (16.00 s), 73.98 ms:
spot_soldier_vs_tank 34.61, combat 21.11, cover_stance 8.00, move_men 3.55,
soldier_status 1.89, occupancy 1.04, everything else under 1 ms.

Worst tick of the meet branch window, both sides on AI (tick 408), 673.99 ms:
spot_soldier_vs_tank 370.34 (55 per cent), combat 275.31 (41 per cent),
projectiles_support 10.62, cover_stance 5.68, then soldier_status, move_men,
occupancy, movement and ai_scan all under 3 ms. AI does not appear at all: the
whole cost is the sight test against tanks plus the shooting.

The perf branch worst tick, both sides on AI, shows the same split: spot_soldier_vs_tank 202.79 of
368.66 ms, combat 129.11.

So the fight is expensive in one place, the per-man test against every enemy
tank, and in the combat work that follows the first sight. Nothing here is AI,
pathing or movement.

## 384 side, 900 tick window, corrected counts (retired)

These rows are kept for history only and are replaced by the merged head table
below. They were short in two ways. They were taken before the force screen
gave each map its own budget, so the AI side built fewer squads than the size
asked for. And every 384 run on cf-next before d541652 carried a script error
in the AI hold branch, so part of the AI work never ran and the tick looked
cheaper than it is.

| Head | Mean | Median | Worst | Over 16.7 ms | Over 33.3 ms |
| --- | --- | --- | --- | --- | --- |
| Before 18761c7 | 56.29 ms | 26.17 ms | 644.81 ms | 657 of 900 | 362 of 900 |
| After 0125415 | 62.41 ms | 30.80 ms | 806.48 ms | 678 of 900 | 423 of 900 |

Base pin worst tick: 643.06 ms.

The old room figures of 359 and 403 were counted at 33.3 ms, not at 16.7 ms,
and are replaced by the counts in the merged head table below.

384 squads a side is a stress ceiling only. The ship size numbers are the 32 a
side line already in this doc.

Tool fix: tools/cf_contact_window.gd now counts and prints both thresholds, over
16.7 ms and over 33.3 ms. It merged at 4aa3955.

## The merged head, measured again

Measured 2026-12-24 by gameplay-dev on head d541652. That is cf-next 71fb79a
(the force screen merge and the merges after it) plus the one line AI fix below.
Run of tools/cf_contact_window.gd, seed 7711, both sides on AI, 900 ticks, and
the tool prints the man count it built. Every number here states the men on the
field and the men a side.

### The AI fault the earlier 384 numbers carried

On 71fb79a the 384 run printed:

    SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
      at: SimWorld._ai_update_unit (res://sim/sim_world.gd:2191)

The line was `_ai_move(uid, float(unit["order_pos"]) if bool(unit["has_order"]) else centroid, ...)`.
`order_pos` is always a Vector2, so the `float()` call threw for every squad in
that branch with a hard order, and the rest of `_ai_update_unit` was skipped for
that squad, including the body alarm branch below it. The line is older than
f4db46d (22 Dec).

Fix d541652: `CFWorldOrders.hold_pos(unit, centroid)` returns the order point or
the squad centre as a typed Vector2, and `sim_world.gd` calls it. New suite
`tests/run_cf_ai_hold_pos_tests.gd`, 12 checks, 0 failures. `tests/run_tests.gd`
on d541652: 1501 passed, 0 failed, no script error in the log.

Same run, 384 a side, 768 men on the field, Old District, seed 7711, both AI:

| Head | Contact mean | Median | Worst | Over 16.7 ms | Over 33.3 ms |
| --- | --- | --- | --- | --- | --- |
| 71fb79a, with the error | 59.81 ms | 30.90 ms | 721.94 ms | 701 of 900 | 418 of 900 |
| d541652, with the fix | 61.80 ms | 32.76 ms | 739.84 ms | 743 of 900 | 439 of 900 |

The fixed head is slower because the AI branch now runs. Use d541652.

### 384 a side, 900 tick contact window, both sides on AI

| Map | Men on the field (a side) | First contact | Contact mean | Median | Worst | Over 16.7 ms | Over 33.3 ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Old District | 768 (384) | 45.43 s, tick 456 | 61.80 ms | 32.76 ms | 739.84 ms | 743 of 900 | 439 of 900 |
| Grand Citadel | 768 (384) | 90.20 s, tick 2085 | 28.40 ms | 21.61 ms | 111.89 ms | 524 of 614 | 132 of 614 |

Grand Citadel met late, so only 614 ticks were in its contact window, not 900.
Its clock window over all 900 ticks is 14.16 ms mean, 29.78 ms worst, 0 ticks
over 33.3 ms.

On Old District the worst tick is 739.84 ms. The tool names it: spot_tanks 363.71
ms and combat 329.10 ms on one tick, tick 828. On Grand Citadel the worst tick
is 111.89 ms.

The tool builds 768 men on both maps. The force screen budget for Old District
at field army is 240 a side, so a player battle there can field fewer men than
this tool does. The figure above is the 384 a side ceiling, not a claim about
the budgeted Old District battle.

### 32 a side, 900 tick contact window, both sides on AI, d541652

| Map | Men on the field (a side) | First contact | Contact mean | Median | Worst | Over 16.7 ms | Over 33.3 ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Old District | 64 (32) | 27.97 s, tick 771 | 2.87 ms | 2.20 ms | 23.08 ms | 3 of 900 | 0 of 900 |
| Grand Citadel | 64 (32) | none in 900 ticks | no contact window | | | | |

Old District clock window: 1.43 ms mean, 8.04 ms worst, 0 over 16.7 ms. Grand
Citadel clock window: 1.85 ms mean, 6.12 ms worst, 0 over 16.7 ms. This is the
size the game is played at, and it holds with room to spare.

### 240 tick size cost, one side on AI (US AI off), district, seed 7711

Run of tools/cf_size_cost.gd on d541652. The 1, 6 and 32 rows are unchanged in
shape; the 384 row replaces the old 9.92 / 9.11 ms pair, which was short for the
same two reasons as the retired table above.

| Men a side | Men on the field | Mean | Worst | Over 16.7 ms | Over 33.3 ms |
| --- | --- | --- | --- | --- | --- |
| 1 | 2 | 0.09 ms | 0.14 ms | 0 of 240 | 0 of 240 |
| 6 | 12 | 0.25 ms | 0.55 ms | 0 of 240 | 0 of 240 |
| 32 | 64 | 0.96 ms | 2.20 ms | 0 of 240 | 0 of 240 |
| 384 | 768 | 9.97 ms | 21.09 ms | 16 of 240 | 0 of 240 |

At 384 the top phases are movement 2.16 ms, cover_stance 1.59, combat 1.56,
objectives_end 1.42, soldier_status 1.41, ai 0.72 (worst 8.24).

### The budget numbers the force screen uses

From the code on 71fb79a, as buffy posted at 2555:

| Map | 32 a side | Field army |
| --- | --- | --- |
| Test | 30 | 192 |
| Old District | 30 | 240 |
| Citadel Quarter | 40 | 320 |
| Grand Citadel | 48 | 384 |

### What is still not proven

No phone has run this. 384 a side at 30 fps on a real phone is not proven by any
number here, and the worst tick at 384 on Old District is 739.84 ms on this box.
The 32 a side line is the phone number and it holds.
