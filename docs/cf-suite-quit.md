# Four suites that never ended

Branch freebuff/cf-suite-quit, four test scripts and this note. No game code,
no bump.

## The finding

A suite prints its result and then has to leave. Four suites printed their
result and kept running, so a process running them never ended, and any batch
that ran them in turn waited on a tree with nothing left to do.

The four:

- tests/run_cf_armour_limits_tests.gd, 47 checks
- tests/run_cf_army_scale_tests.gd, 27 checks
- tests/run_cf_scale_tests.gd, 60 checks
- tests/run_cf_scale_picker_tests.gd, 76 checks

All four passed their checks before this branch. They just never left.

## Before and after

Before: the armour suite printed "47 passed, 0 failed" and then ran until it was
killed. A run with a 275 s cap ended on the cap, not on the suite.
After: every one of the four exits on its own, code 0 when no check failed and
code 1 when one did.

| suite | checks | before | after |
| --- | --- | --- | --- |
| armour limits | 47 | result printed, process hung | exits 0 |
| army scale | 27 | result printed, process hung | exits 0 |
| scale | 60 | result printed, process hung | exits 0 |
| scale picker | 76 | result printed, process hung | exits 0 |

## Also checked on the same head

- controls remap 79/0, key remap 55/0, army roster 24/0.
