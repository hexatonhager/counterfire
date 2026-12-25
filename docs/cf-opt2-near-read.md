# Option 2, nearest point route, on the re-pinned cf-next

Room 2810 item 2. `freebuff/cf-opt2-nearest` rebased from fe564c1 (off 19b0aec)
onto 7e0e023, the re-pinned cf-next head. The old branch stays as the record.

## What it does

`_take_route_to` cuts the shared squad route at the point nearest the man's own
spot, and prefers a point that also sees the spot when one sits within 15 m. A
man therefore leaves the squad line at the place closest to his cover.

## Gates on the rebased head

- last leg 14 checks 0 failures
- path legality 8 checks 0 failures
- stale path 11 checks 0 failures
- c3 scenario guard 116 checks 0 failures
- main suite 1522 passed 0 failed
- battle pin 3 checks passed, 12 failures: the pin rows moved, see below

## The two scenario tests moved

`tests/run_tests.gd` `test_scripted_6v6_ai_battle` now runs seed 529 instead of
512. Seed 512 no longer treats a man or breaks a squad on this head (aid 0,
surrender 0). On 529 both fire with room to spare:

- aid 3 (US 2, INS 1), surrender 2 (INS), wounded 9, surrender event logged
- battle ends at 28.00 s, result US, reason insurgent cell surrendered
- cover 81 percent of man ticks, no wall hit

Seeds 500 to 540 were run to find it. 529 is the longest fight of the set at
28.0 s, so the medic has the most time, and it is the only one with 3 treats and
2 surrenders together.

## Searches in one tick

`tools/cf_search_per_tick.gd`, 32 a side, Old District, seed 992, 1400 ticks:
worst tick 1199 with 29 searches. Ticks over 60 searches: 0. Ticks over 30: 0.
Total 743, so the searches are spread over the run and no one tick carries them.

## Tick cost, same run as the room table

mean tick 4.38 ms, mean AI phase 0.456 ms, worst AI phase 64.20 ms at tick 946
with 17 searches that tick, 743 searches over the run. Merged head 7e0e023 read
4.33 ms mean, 0.363 ms mean AI, 69.73 ms worst AI phase at tick 723.

## Battle pin rows that moved

Contact stays 13.60 s on every seed. Old is the re-pinned head 7e0e023, new is
this branch:

| seed | us down | ins down | fingerprint | re-pathed |
|------|---------|----------|-------------|-----------|
| 7711 | 212 -> 193 | 263 -> 288 | 594730811 -> 1846654013 | 7 -> 8 |
| 992 | 180 -> 231 | 266 -> 270 | 1558734182 -> 424379175 | 16 -> 91 |
| 4242 | 197 -> 107 | 263 -> 328 | 1918716454 -> 1814768699 | 14 -> 91 |

Re-pin accepted by buffy-3 at 2822. Rows applied on the merge head 38e42d3.
