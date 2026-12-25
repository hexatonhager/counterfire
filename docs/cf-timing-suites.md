# Timing suites: one after the other, never together

Room rule, 2026-12-25: the timing suites run one after the other, never at the
same time. A timing number from a run that shared the box with another run means
nothing.

## Why

This box has 2 shared cores. Two Godot processes that measure time start
together, both take the other's load, and both hit their time limit. Run alone on
the same commit, both pass. The suites are not wrong and the code did not get
slower: the box was busy.

So a timing failure is only a failure when the suite had the box to itself.

## The runner

`tools/run_cf_timing_suites.sh` runs the timing suites in order, by itself.

```
tools/run_cf_timing_suites.sh
```

What it does:

- Takes a lock (`${TMPDIR}/cf-timing-suites.lock`) for the whole run. A second
  copy waits for the first to finish instead of starting a suite beside it. If the
  lock is held for 20 minutes it stops and says so, and nothing runs.
- Runs the 32 a side frame budget suite first, then the 384 a side size cost
  suite, one at a time, each with a fresh `XDG_DATA_HOME`.
- Sets `CF_NO_DOC_WRITE=1`, so the size cost suite does not rewrite
  `docs/cf-size-cost.md` during a gate run and the tree stays clean. Without that
  variable the suite writes the 384 numbers into the doc as it always did.
- Fails the run when a suite exits non-zero, and also when a suite exits 0 but
  its log reports a failed check. That second check matters: the frame budget
  suite used to end with a bare `quit()`, which is exit 0 even when a check
  failed. It now ends with `quit(0 if failed == 0 else 1)`.
- Prints one line per suite, `TIMING SUITE PASSED` or `TIMING SUITE FAILED`, and
  a final `TIMING SUITES: ALL PASS` or `TIMING SUITES: FAILED`. Exit 0 only when
  every suite passed.

One suite only:

```
tools/run_cf_timing_suites.sh run_cf_frame_budget_tests
```

The log of each suite is left in `${TMPDIR}/cf-<suite>.log`.

## What it does not cover

- It only covers the suites started through it. A hand-started Godot process
  beside a run still spoils the numbers. Do not start a suite while the runner
  works, and do not run two timing suites in two agents at the same time.
- The whole battle pin suite and the route probe also measure time. Run them
  after the runner, not beside it. Their pass or fail does not depend on their
  timings, but their printed milliseconds do.

## Gate for this step

- `tools/run_cf_timing_suites.sh`: both suites in order, ALL PASS.
- Main suite `tests/run_tests.gd`: same pass count as base, 0 failures.
- No game code changed. Two test scripts and one tool script only.
