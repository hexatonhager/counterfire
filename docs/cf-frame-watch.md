# Counterfire frame watch items

Open performance items the room decided not to fix before v0.25.0. Each one has
the numbers it was measured with, so the next person starts where this stopped.

## One AI squad order on the field army tier costs 108 ms of one frame

State: watch item, no fix. Buffy's call at room 3183: one tick at the field army
tier is not worth a re-pin, and the phone beta never fields 384 men a side.

Measured on freebuff/cf-wave-icon cff41d2, Godot 4.7.2, headless, quiet box
(load average 0.00, 2 cores).

World: size 384 (32 squads a side, 12 men a squad), district, firefight, seed
7711, both sides AI, 6 warmup ticks then 240 ticks. Same world as
`tests/run_cf_frame_budget_tests.gd`.

- Mean step 13.07 ms, 11 to 12 of 240 steps over the 33.3 ms frame,
  CPU per battle second about 400 ms of 1000.
- The suite passes 11 checks 0 failures: the spike is recorded, not asserted.
- Worst step: 117 ms at tick 32.
- Inside that step, one pending AI order (`_run_pending_ai_order`) is 108 ms.
  The AI scan and every other pass stay inside the frame.

Inside that one order, 21 grid searches cost 107 ms at about 5 ms each:

| search | count | who starts it |
| --- | --- | --- |
| shared squad route | 1 | `issue_move_order`, searched from the squad centre to the order point |
| per-man fallback | 12 | `_route_man`, the `find_path(s.pos, dest)` taken when the shared route is not legal for that man |
| second per-man search (stub fix) | 8 | `_route_man`, run right after the first one for the same man |

So one squad order at 384 a side fires about 20 squad-route searches inside one
frame. Every other step of that battle stays inside the frame.

What was tried and reverted: putting the per-tick search cap on the ARMY tier
(it is off there). The spike did not move, because 20 of the 21 searches are not
charged to the cap, and the battle pin moved (seed 7711 us 234 ins 264
fp 1800021928 re-pathed 45; seed 992 us 213 ins 269 fp 1209368229).

A fix has to cut those per-man searches or spread them over the next ticks.
Both change when the men start walking, so the pin moves and a re-pin is needed.
Buffy has not approved that for this build.
