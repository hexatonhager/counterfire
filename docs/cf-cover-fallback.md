# CF cover fallback: the stage filter and the dead run

Date: 2026-12-24.
Branch: `freebuff/ld-cf-cover-fallback`, off cf-next `d18e381`.
By: level-design.
Read only survey behind it: room post 2368, on cf-next `c575bd6`, seed 4101,
both sides on AI, 8 px = 1 m.

## The finding

`_ai_stage_target` picks the next cover spot on the way to a side's staging
line. It takes a spot 40 to 300 px from the squad centroid and within 260 px of
the staging point. The two windows only overlap when the squad centroid is
inside 560 px of its staging point.

At size 6, both sides on AI, the spots that passed the filter from the spawn
centroid were:

| Map | US | INS |
| --- | --- | --- |
| district | 21 | 14 |
| valley | 0 | 0 |
| citadel | 0 | 0 |
| grand | 0 | 0 |

The spots were there. Usable spots on the map: valley 722, citadel 2140,
grand 13993. Spots within 260 px of the staging point: valley 60 / 80,
citadel 32 / 24, grand 20 / 11. The band threw them away.

Walking the line from the spawn, the first centroid that got any spot: valley
25 px in, citadel 725 US / 700 INS, grand 700 US / 675 INS. So the filter
could never have saved the opening, and a squad whose pick came back empty
stood still.

## The change

`sim/sim_world.gd` only.

1. `_ai_stage_fallback_target(staging, centroid)`: one 300 px step at the line,
   clamped at the line, nothing inside 45 px of it. The caller takes it only
   when the filter comes back empty. 300 px is the filter's own outer band, so
   the squad lands inside the reach the next pick assumes, and it crosses the
   worst dead run (725 px) in three orders at the 2.4 s think cadence.
2. Second pass in `_ai_stage_target`: when the centroid is within 300 px of the
   staging point and no spot passed the band, take the nearest usable
   unoccupied spot within 260 px of the staging point. This answers grand INS,
   where only 11 spots sit in the window and one occupant can take the best.

## Reach

The stage filter drives the advance only on the Test map below the grand size.
A 6 vs 6 on a big map walks straight at its line (gap 3), and the grand
firefight and the field army advance through `_ai_grand_firefight`, which has
its own 150 px bound and does not call the filter. So this change is a guard:
it is live on the Test map, and it becomes live again on the big maps the day
cover picks come back at small size.

## Proof

- `tests/run_cf_cover_fallback_tests.gd`, 19 checks, 0 failures: the step is
  300 px, keeps the line's heading, is clamped at the line, gives nothing
  within 45 px, and the second pass returns a spot inside the 260 px window.
- Gate on the branch: 63 suites, every one read a result, 0 failures. The known
  `fail_summary_lines` flake read 36/1 under the gate and 37/0 alone, as its
  note says.
- Battle pin: three seeds, 1800 ticks each, contact 28.80 s held.
