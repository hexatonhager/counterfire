# Counterfire frame budget gate

The 32 vs 32 tick cost is gated inside the main suite. This file says where the rows
live, what they read when the machine is idle, and the rule for running them.

## Where the rows live

- `tests/run_tests.gd:5608` `test_phase5_performance_budgets()`.
- `tests/run_tests.gd:98` calls it from the main suite.
- `tests/run_tests.gd:5638` is the budget check:
  `avg_ms <= 8.0 and p95_ms <= 16.0`, message
  `<map> 32v32 AI <n> vehicles: average and p95 tick stay inside the 60 Hz frame budget`.
- `tests/run_tests.gd:5639` prints the reading:
  `PHASE5_PERF <map> 32v32 AI <n> vehicles ticks=<n> avg_ms= p95_ms= max_ms=`.

Six rows come out of the loop: district, valley and citadel, each at 8 vehicles
(150 ticks) and 6 vehicles (70 ticks). Every row builds a `SIZE_GRAND` world with
`no_end` set, both sides on AI, 64 soldiers and the stated vehicle count, so the
row measures a full 32 a side fight and nothing else.

## Idle numbers

Measured alone on cf-next `d5575d4`, one suite at a time, 3 runs plus one full
`run_tests` pass, district 8 vehicles:

- district avg 1.720 to 1.768 ms, p95 2.598 to 2.798 ms
- the full `run_tests` run passed 1529 checks with 0 failures

The 8.0 ms average line is the 60 Hz frame budget of 16.66 ms cut in half, so the
game code sits at about a fifth of the line at 32 a side on the heaviest map.

## The order tick at 32 a side

A profile on cf-next `8daa1db` found the order tick at about 10 ms on citadel at 32 a
side. That is one tick, not a frame budget row, so it was read as a whole frame before
anyone touched the code.

Headless Godot reports no process time inside a frame loop, `Performance.TIME_PROCESS`
reads 0. So the read took one clock sample around the whole tick and stopped at the
next frame, twice back to back, on the same box.

Probe: `SIZE_GRAND` world, 32 a side, both sides on AI, `no_end` set, 4 vehicles, 12
warmup ticks, 400 measured ticks, seeds 9510, 9520, 9530 and 9540 on district, valley,
citadel and grand. Values are ms per tick, run 1 / run 2.

| map | mean | p95 | worst |\n| --- | --- | --- | --- |
| district | 1.951 / 1.815 | 2.852 / 2.711 | 7.502 / 7.431 |
| valley | 1.496 / 1.421 | 2.109 / 2.022 | 7.779 / 7.846 |
| citadel | 1.875 / 1.844 | 2.521 / 2.722 | 10.175 / 10.193 |
| grand | 1.582 / 1.444 | 2.614 / 2.211 | 8.256 / 8.316 |

The order tick fires on 16 to 17 of the 400 ticks. At the worst frame it is 5.1 ms on
district, 6.5 on valley, 8.4 on citadel and 7.1 on grand, so the peak frame is mostly
the order tick and the rest of the tick fits beside it.

Count of ticks over the 60 Hz frame of 16.66 ms: 0 on every map, both runs. Count over
33.3 ms: 0 on every map, both runs.

Plain answer: at 32 a side a player does not drop a frame from the order tick. The
worst frame is 10.2 ms on citadel, and the frame budget row only reads over when the
box carries other suites. The order tick stays as it is, and the large scale frame row
is closed as machine load. Do not repeat this read for the same head.

## The rule

`run_tests` runs alone. Never start it beside another suite, a bot pass, an import
or a build on the same box.

The box has 2 shared cores. With 9 suites running at the same time, the same district
row read avg 7.99, 9.47 and 7.96 ms with p95 17.8 to 21.1 ms, and all three maps
failed. Those failures are machine load, not game code, so they do not call for a
code change or a test row change. The row stays as written. A suite that needs to
share the box waits for the perf run to finish.
