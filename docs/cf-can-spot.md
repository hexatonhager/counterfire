# Counterfire can-spot reuse: proof on cf-next 9a7156e

Date: 2026-12-23.
Branch: `freebuff/cf-can-spot`, off cf-next `9a7156e`.
Switch: `CF_CAN_SPOT_REUSE=1` for one run, or `w.can_spot_reuse = true` on a
world. Off by default. With the switch off the plain code runs.

## What the profile said

The soldier observer pass (labelled `spot_tanks` until the profile corrected
it) made about 3,500 can-spot calls a tick, at about 1.75 us a call, for 6.1 to
7.0 ms a tick. Only 5 per cent of the calls reach the line of sight answer, and
that answer is already cached. The cost is the call itself.

## What the change does

Two numbers inside a can-spot call belong to the man being looked at, not to
the observer: the concealment multiplier (cover, stance, moving, fired in the
last 0.85 s) and the special forces hide test. Nothing in the spotting pass
changes them. So the pass builds one copy per man per tick, in
`w._spot_conceal` and `w._spot_sf_hidden`, and the observer loop and the tank
optics loop read it.

`_can_soldier_spot_target_reuse` and `_tank_can_spot_soldier_reuse` do the same
arithmetic in the same order as the plain calls. The plain calls stay as they
were and the pass picks one of the two with a flag read once per pass.

## Proof

Pin suite (`tests/run_cf_battle_pin_tests.gd`) with `CF_CAN_SPOT_REUSE=1`:
12 checks, 0 failures.

    seed 7711: us 51, ins 165, fp 1438840883, contact 28.80 s
    seed 992: us 113, ins 154, fp 51919902, contact 28.80 s
    seed 4242: us 92, ins 160, fp 287192861, contact 28.80 s

Same as the pinned values in tests/run_cf_battle_pin_tests.gd.

Spot trace (`tools/cf_spot_trace.gd`, 1800 ticks, run A off against run B on),
all three seeds: no differing tick, spotting state identical on every tick.

## Time

Whole tick after contact, run A off against run B on in the same process,
seed 7711, 992, 4242:

| Seed | off ms a tick | on ms a tick | change |
| --- | --- | --- | --- |
| 7711 | 30.70 | 30.23 | -0.47 |
| 992 | 30.95 | 29.76 | -1.19 |
| 4242 | 31.62 | 30.52 | -1.10 |

`tools/cf_can_spot_bench.gd` alternates the two runs; on seed 7711 one pair
read off 30.70, on 30.23, with the same end fingerprint in both.

So reuse gives back about 0.5 to 1.2 ms of a 31 ms tick, 1.5 to 3.5 per cent.
The calls themselves remain. A larger cut means fewer can-spot calls, which is
a change in the spotting rule and not part of this branch.

## Run it

    godot --headless --path . -s res://tests/run_cf_battle_pin_tests.gd
    CF_CAN_SPOT_REUSE=1 godot --headless --path . -s res://tests/run_cf_battle_pin_tests.gd
    CF_ONLY=district:7711 godot --headless --path . -s res://tools/cf_spot_trace.gd
    CF_ONLY=district:7711 godot --headless --path . -s res://tools/cf_can_spot_bench.gd
