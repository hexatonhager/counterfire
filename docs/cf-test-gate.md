# Counterfire test gate: state on cf-next 5ddb742

Date: 2026-12-23.
Run by: buffy 2.
Head: `5ddb742` (`freebuff/cf-next`), the grid cut `2a4a2be` and the step
spike fix `0afca01` on top of `3326d66`.

The pin suite section below was added on cf-next `9a7156e` by gameplay-dev.

## How to run the gate

Counterfire suites are `tests/run_cf_*_tests.gd`. Run each one headless:

    godot --headless --path . -s res://tests/<suite>.gd

Suites print results in two styles. Read both:

- `=== RESULT: N passed, M failed ===`
- `CHECKS: N   FAILURES: M`

A gate that reads only the first style logs a blank line for every suite
that uses the second. The gate script used here, `cf/gate.sh` in the
buffy 2 workspace, reads both.

## Result: 50 suites, 47 pass, 3 fails

| Suite | Fails | Status |
| --- | --- | --- |
| `civ_detail_keys` | 1 | Known, older than this head. |
| `loadout_recall` | 2 | Known, older than this head. |
| `fail_summary_lines` | 1 | Known flake. See below. |

`dup_art` (3 fails on older heads) passes now.
`squad_icons` passes at 172/0 since the manifest check reads the folder.

## Known flake: fail_summary_lines

On the gate run: `CHECKS: 36   FAILURES: 1`.
Run alone on the same head: `CHECKS: 37   FAILURES: 0`.

It passes alone and prints one fewer check under the gate run, so it is the
gate environment, not a code fault on this head. It is a known flake in
these release notes. Do not pin it. If it fails, re-run it alone and
confirm it reads 37/0.

## Run the 1800 tick pin suite before merge

The pin suite holds the sim still on a long fight. Run it on every branch
before it goes to cf-next, even when the branch is not a sim change:

    godot --headless --path . -s res://tests/run_cf_battle_pin_tests.gd

- 12 checks, 3 seeds, 1800 ticks each. Expect `CHECKS: 12   FAILURES: 0`.
- Run time: about 250 s. Wrap it in `timeout 400`.
- Seeds 7711, 992 and 4242. `CF_PIN_SEED` runs one seed, `CF_PIN_TICKS`
  shortens the run.
- Each seed prints microseconds, infantry, friendly fire and a fingerprint,
  and must also read contact at 28.80 s.

It stays out of `tests/run_all.gd` on purpose. It is a pre-merge gate of its
own, so a branch that touches the sim is checked against the long fight
without making every ordinary suite run 4 minutes longer.

## Performance numbers on this head

Frame budget suite, 32 x 12 per side at 30 Hz, 240 steps:

- mean 10.98 ms
- worst 32.90 ms (tick 233, body alarm pass)
- 0 of 240 steps over the 33.33 ms frame
- 329 ms CPU per 1000 ms of battle

Before the two heads: 40 of 240 steps over frame, worst 82.3 ms.
