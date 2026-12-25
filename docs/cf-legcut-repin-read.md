# Legcut merge and re-pin, cf-next

Room 2801 and 2810. `freebuff/cf-legcut` 6fff6cc merged into `freebuff/cf-next`
19b0aec as 1b62cf7. The pin file is re-pinned and every moved row has its reason
line. No version bump, no APK.

## What moved

Contact time stays 13.60 s on all three seeds, so the first contact does not
move and the drift comes from the fight after it. Every row moved for one
reason: a man with a spot route that held an illegal segment now walks a cut,
legal route instead of being refused and given a searched path of his own.

| seed | us down | ins down | fingerprint | re-pathed |
|------|---------|----------|-------------|-----------|
| 7711 | 271 -> 212 | 267 -> 263 | 2053373600 -> 594730811 | 46 -> 7 |
| 992 | 125 -> 180 | 317 -> 266 | 908779136 -> 1558734182 | 40 -> 16 |
| 4242 | 214 -> 197 | 304 -> 263 | 757370696 -> 1918716454 | 30 -> 14 |

## Gates on the re-pinned head

- battle pin: 15 checks, 0 failures
- last leg: 10 checks, 0 failures
- path legality: 8 checks, 0 failures
- stale path: 11 checks, 0 failures
- c3 scenario guard: 116 checks, 0 failures
- main suite: 1522 passed, 0 failed

## Order route probe (room 2810)

`tools/cf_route_probe.gd`, three pinned seeds, 1800 ticks, 32 squads a side on
Old District, checked on every tick at the moment each squad order is given:

| seed | squad orders | men given a route | men without a route | stuck men |
|------|--------------|-------------------|---------------------|-----------|
| 7711 | 393 | 4438 | 0 | 0 |
| 992 | 404 | 4474 | 0 | 0 |
| 4242 | 407 | 4627 | 0 | 0 |

Probe: 6 checks, 0 failures. Stuck means an ordered man who has stood still for
2.0 s or more, so the 7711 fight changing is routes and not stuck men.

One point routes. A squad whose shared route is one clear straight line from its
centre to the target hands its men that one point, and a man whose own slot the
grid does not let him see keeps it as his whole route. On this head that reads
131, 149 and 148 men a seed and 3, 3 and 4 squads a seed. The base head 19b0aec
reads 146, 116 and 136 men and 3, 5 and 3 squads, so this fix adds none of them
and it is older than legcut. It is its own job.

## Tick cost, 32 a side, Old District, seed 992, 1400 ticks, both sides on AI

mean tick 4.33 ms, mean AI phase 0.363 ms, worst AI phase 69.73 ms at tick 723
with 18 grid searches that tick. Base 19b0aec read 6.43 ms mean and 82.45 ms
worst AI phase at the same tick.
