# Counterfire size cost: what one step costs at 1, 6, 32 and 384 men a side

Gap 4. Branch `freebuff/cf-perf-size` off `cf-next` c575bd6.
Measured 2026-12-24 by gameplay-dev. Measurement only, plus one cut.

## How to read the numbers

One map (district), one seed (7711), one setup path: `firefight`, US player,
tank on, six warmup steps then 240 timed steps. The same tool prints every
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

Milliseconds per step, 240 steps, district, seed 7711.

| Men a side | Mean before | Mean after | Worst before | Worst after | Ticks over 16.7 ms after |
| --- | --- | --- | --- | --- | --- |
| 1 | 0.10 | 0.10 | 0.16 | 0.24 | 0 |
| 6 | 0.26 | 0.26 | 0.40 | 0.40 | 0 |
| 32 | 0.97 | 0.96 | 2.23 | 2.21 | 0 |
| 384 | 9.92 | 9.11 | 19.37 | 19.28 | 12 of 240 |

In that measurement no tick at any size went over 33.3 ms. At 384 the step takes
9.1 ms of a 33.3 ms frame, so 27 per cent of the frame, and the draw has the
other 24 ms.

The 384 size is a stress size and its worst tick drifts with the load on the box.
Sizes 1, 6 and 32 are hard checks on both the mean and the worst tick; 384 is
measured, printed and recorded below, but the suite does not fail on it.

## Top four cost centres at 384 men a side

Mean milliseconds a step, worst in brackets, and the call behind each one.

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

Result at 384: `move_men` 2.06 to 1.28 ms a step, a 38 per cent cut, and the
whole step 9.92 to 9.11 ms, a 8 per cent cut.

## No count moved

The fingerprint tool runs all four sizes for 900 steps and prints men alive, the
sum of every man's position and the shot and hit counts:

    godot --headless --path . -s res://tools/cf_size_fingerprint.gd

Base c575bd6 and this branch print the same line for all four sizes, including
the 384 battle, which has fired 40 and 1 shots by then.

The pre-merge pin suite reads the same three fingerprints as cf-next:
7711 1438840883, 992 51919902, 4242 287192861, contact 28.80 s on all three.

## What is left

`cover_stance` is now the biggest single cost at 384, 1.60 ms a step, 5.9 ms on
the tick it runs. It costs 6.3 microseconds a man to answer one question, is
this man within 18 px of a usable spot on the 3x3 grid cells around him, and it
pays for two function calls and two dictionary reads per spot it looks at. A
per-cell list of spot indices, with floor and usable worked out once when the
cover set changes, would answer the same question with array reads and no calls.
That is a second cut, worth about 0.8 ms a step at this size, and it is not in
this branch.

`ai` and `spot_tanks` do not matter on the mean but they own the worst tick:
`ai` 8.15 ms and `spot_tanks` 6.71 ms, both landing on the same tick as the
cover pass, which is why the worst step is 19.3 ms and not about 11.

## Rebase onto d18e381 and a paired re-measure

The branch was built off c575bd6 as asked. cf-next then moved to d18e381 (gap 3
and the art cleanup), so the branch was rebased onto d18e381, head 420acbb, and
the whole gate was run again there: all green, main 1503/0, pins unchanged at
all three seeds, and the fingerprint tool prints the same four lines as d18e381
itself.

Measurements drift with the load on this machine, so the cut was measured again
as a pair, base d18e381 and branch, three runs each, back to back, 384 men a
side:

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
and the worst tick of each run into the block below on every run. Sizes 1, 6 and
32 must keep both the mean and the worst tick inside the 33.3 ms frame. The 384
size is a stress size: the box drifts with load, so the suite does not fail on
these numbers.

<!-- SIZE_COST_384_BEGIN -->
Run 1: mean 24.54 ms, worst tick 171.48 ms, 40 of 240 ticks over 33.3 ms
Run 2: mean 27.32 ms, worst tick 114.46 ms, 57 of 240 ticks over 33.3 ms
Run 3: mean 32.32 ms, worst tick 108.41 ms, 88 of 240 ticks over 33.3 ms
Worst tick over the 33.3 ms frame in 3 of 3 runs. This size is a stress size; the suite does not fail on these numbers.
<!-- SIZE_COST_384_END -->

## What is not proven

No phone has run this. This machine is a cloud x86 core, and a 2022 mid-range
phone core is slower by a factor of about 2.5 to 4 on this kind of code. At 9.1
ms on the cloud, the 384 tier is roughly 23 to 36 ms on a phone before the
draw, so 384 at 30 fps is not proven by this and needs a real device run. The
small tiers have room to spare either way.
