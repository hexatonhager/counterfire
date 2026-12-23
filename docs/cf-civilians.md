# Civilians in a mission

This page says how civilians work in Counterfire. It is the rule sheet for the
civilians work of 22 December 2026 (branch `freebuff/cf-civ-rules`).

## Where they come from

Every map has civilian zones. A zone is an open area of the map: a market lane,
a yard, a street. Civilians stand in small groups of two or three inside a
zone, near its buildings.

There are three kinds: men, women and elders. All are unarmed. A group carries
all three kinds in turn.

A civilian never starts inside a wall or a solid cover, and never starts in a
doorway.

## What they do

A civilian is idle, fleeing or hands up.

| State | When | What the player sees |
| --- | --- | --- |
| Idle | No gunfire and no soldier close | A slow walk near home |
| Flee | Gunfire or a blast within 120 px in the last 3 s | Running away from the shot |
| Hands up | A soldier of either side within 40 px | Standing still, both arms up |

Hands up wins over fleeing. A soldier right there stops the civilian dead.

A civilian never stands in a door opening and never steps into one. A step that
would put them within 26 px of a door turns aside. So a civilian never blocks a
lane or a door.

## What kills them

- A bullet from either side that passes within 11 px of the civilian.
- A blast whose radius reaches them: shell, rocket, grenade, bomber vest, mine
  and artillery all count.
- Indirect fire counts exactly like a bullet.

## The mission limit

Each mission has a civilian limit. A civilian killed by a player squad counts
one. A civilian killed by enemy fire counts one too. Both count full.

The top bar shows the counter as `CIVILIANS LOST n OF limit`.

At the limit the mission goes on. One past the limit the mission fails at once,
even if every objective is met. The fail plate carries the reason
`TOO MANY CIVILIANS LOST` and the count.

A mission with no civilian deaths shows `CIVILIANS SAFE` in its result.

## The limit per mission

| Mission | Map | Civilians | Limit |
| --- | --- | --- | --- |
| First Contact | Test map | 6 | 3 |
| Hold the Line | Old District | 8 | 3 |
| Twin Valley Push | Twin Valley | 4 | 1 |
| Valley Ambush | Twin Valley | 5 | 2 |

A custom game has no civilians and no limit.

## The civilian zones per map

| Map | Zones |
| --- | --- |
| Test map | Market Lane, Bakery Corner, Well Square |
| Old District | Main Road, Clinic Yard, Market Lanes |
| Twin Valley | West Hamlet, Ridge Road, East Hamlet |
| Citadel Quarter | Old Souq, Mosque Yard, House Lanes |
| Grand Citadel | North Market, South Courtyard, West Street |

## The code

- `data/civ_rules.gd` holds the zones, the kinds, the states, the doorway rule
  and the words. It also holds the spawn rule.
- `data/civilians.gd` holds the mission count and limit, the bullet path test
  and the fail text.
- `data/civ_hud.gd` holds the chip and the lost counter.
- `data/civ_fail.gd` holds the fail plate and its reason.
- `sim/sim_world.gd` runs the civilians each tick and counts the dead per side.

## Tests

New suite: `tests/run_cf_civ_rules_tests.gd`. It covers the zones, the spawn,
the kinds, the states, the flee direction, hands up, the doorway rule, the
count per side, the limit, indirect fire, `CIVILIANS SAFE` and the HUD line.

Older suites that changed with this work:

- `run_cf_civilians_tests.gd`: Test map limit is now 3.
- `run_cf_civ_hud_tests.gd`: the chip reads the lost counter against the limit.
- `run_cf_civ_fail_tests.gd`: the fail reason is `TOO MANY CIVILIANS LOST`.
- `run_cf_fail_summary_lines_tests.gd`: the plate line reads `n LOST OF limit`.

Run one suite with:

```
godot --headless --path . -s res://tests/run_cf_civ_rules_tests.gd
```
