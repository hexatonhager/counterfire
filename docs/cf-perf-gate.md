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

## The rule

`run_tests` runs alone. Never start it beside another suite, a bot pass, an import
or a build on the same box.

The box has 2 shared cores. With 9 suites running at the same time, the same district
row read avg 7.99, 9.47 and 7.96 ms with p95 17.8 to 21.1 ms, and all three maps
failed. Those failures are machine load, not game code, so they do not call for a
code change or a test row change. The row stays as written. A suite that needs to
share the box waits for the perf run to finish.
