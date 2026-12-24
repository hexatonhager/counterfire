# Counterfire release note: v0.23.0 to the next build

File name: this is the note for the next build after v0.23.0. If the build chat
numbers it v0.24.0, rename the file to match.

Written 2026-12-24 by gameplay-dev. Condensed from `v0.23.0` to the head
`1879238` on branch `freebuff/cf-wall-scan`, which is the state of `cf-next`
plus the wall scan cut. The build chat sets the version and the version code;
the numbers here are what the code does, not what the store shows.

No save format changed. No player rule changed. No new content.

## What this build is

The sight model was wrong and is now true. A man could be seen through a wall
that had come down, and two men standing close together could share one sight
answer. Both are fixed, the speed at the size we ship is kept, and everything
that depended on the old answers is re-pinned.

## What a player notices

- **A wall that comes down changes what can be seen in the same tick.** Every
  breach, every core collapse and every ruined building moves a sight counter
  that the sight cache carries in its key, so an answer taken before the wall
  fell can never be served after it.
- **Two men close together no longer share one sight answer.** The old cache
  answered for any pair of positions inside the same 2 unit cell, so a man who
  moved less than 2 units could be given an older answer. The key now holds the
  exact positions, so a man is seen or not seen on where he
  stands.
- **A line of sight near a live tank or a smoke cloud is never taken from the
  cache.** Before, a tank moving inside one eighth of a unit kept a stale
  answer near it. Those lines are now computed every time.
- **The fight you get is the fight that was drawn.** Contact at 15.60 s on all
  three pin battles, the same as the pins this build replaces, and the three
  battle fingerprints are pinned in `tests/run_cf_battle_pin_tests.gd`.

## What was re-pinned, and why

The old fingerprints were retired because they were measured through the wrong
answer, not because the battle changed on purpose.

| Seed | Old fingerprint (retired) | New fingerprint | Contact |
| --- | --- | --- | --- |
| 7711 | 1300339232 | 419285260 | 15.60 s |
| 992 | 1704994849 | 1440522658 | 15.60 s |
| 4242 | 491925998 | 1480045084 | 15.60 s |

Do not quote the old three again.

## Cost at the size we ship

32 squads a side, district, seed 7711, both sides on AI, 240 ticks from first
contact. One side on AI is not this measurement: both sides were on AI.

| Head | Mean | Worst | Over 16.7 ms | Over 33.3 ms |
| --- | --- | --- | --- | --- |
| v0.23.0, old key (18761c7) | 3.44 ms | 12.50 ms | 0 of 240 | 0 of 240 |
| Exact key (0125415) | 4.06 to 4.14 ms | 17.86 to 22.39 ms | 6 to 8 of 240 | 0 of 240 |
| Exact key plus wall scan cut (1879238) | 3.92 to 4.31 ms | 16.40 to 19.40 ms | 0 to 5 of 240 | 0 of 240 |

Ranges are over three runs of the same tool, seed and map, and no run on
either head went over 33.3 ms.

The exact key costs 0.62 to 0.70 ms a tick more than the old key at 32 a side,
from the mean range against 3.44 ms, and that cost is the price of a true
answer: the old key answered 52 per cent of the 31,192 sight queries in the
window from cache, and the exact key answers 21.5 per cent. The wall scan cut
takes back what it can without a wrong answer. Quiet ticks before contact cost
1.25 ms both before and after.

384 squads a side is a stress ceiling only, at 30 Hz, and nobody plays it. It is
in `docs/cf-size-cost.md` with its own 900 tick window and its own counts.

## Tests

- `tests/run_tests.gd`: 1,513 checks, 0 failed. Includes the sight cache cases
  that fail when the fix is taken out.
- `tests/run_cf_los_cache_tests.gd`: 14 checks, 0 failed. The verify flag checks
  every cache hit against a fresh scan: 0 stale in 240 ticks.
- `tests/run_cf_battle_pin_tests.gd`: 12 checks, 0 failures, contact 15.60 s on
  all three seeds.
- `tools/cf_los_cache_probe.gd`: 0 stale reads in 471,647 checked pairs over
  1,800 ticks, both cache ceilings.
- `tests/run_cf_c3_scenario_guard_tests.gd`: 116 checks, 0 failures.

## Doc and tool corrections in this build

- `docs/cf-size-cost.md` has a 900 tick section at 384 squads a side with the
  true counts. The old room figures of 359 and 403 of 900 were counted at
  33.3 ms, not at 16.7 ms. The true counts are 657 and 362 of 900 before,
  678 and 423 of 900 after.
- `tools/cf_contact_window.gd` now counts and prints both a 16.7 ms and a
  33.3 ms threshold. Before, the line said 16.7 ms and counted 33.3 ms.

## Not in this build

- No change to save files, to the alarm rule or to any player-facing rule.
  `CFBodyAlarm.ALERT_PLAYER_SQUADS` is still false and still waits on Jameson.
- No controller button remap, no MRAP or light armour per-side limits. Those are
  open beta gaps, not part of this note.
- No new art, no new mission, no new weapon.

## How to check it

    godot --headless --path . -s res://tests/run_tests.gd
    godot --headless --path . -s res://tests/run_cf_battle_pin_tests.gd
    godot --headless --path . -s res://tests/run_cf_los_cache_tests.gd
    godot --headless --path . -s res://tools/cf_los_cache_probe.gd
    godot --headless --path . -s res://tools/cf_contact_window.gd -- 32 240 district 7711
