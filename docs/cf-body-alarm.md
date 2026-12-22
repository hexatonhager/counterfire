# cf-body-alarm: a body in sight raises the alarm

Branch `freebuff/cf-body-alarm`, off cf-next 2075e5d.

From Jameson's queued list: a body near recent gunfire should raise the alarm.

## Rule as built

- A soldier who comes within sight of a body that fell in the last 30 seconds
  puts his squad on alert for 20 seconds.
- While alert, the squad drops its old task and moves to the kill spot. It stops
  inside 40 px of the spot and watches it.
- Once per squad per body. The squad keeps a list of the bodies it has seen.
- A wall blocks the sight. The check uses the sim line of sight, so a body
  behind a building, a wall or solid cover raises nothing.
- The sight range is 18 m, which is 144 px at the 8 px map scale.

## Numbers

| value | meaning |
|---|---|
| 30 s | a body counts as fresh |
| 20 s | how long the squad stays alert |
| 144 px | sight range to a body (18 m) |
| 40 px | close enough to the kill spot |

## Player squads

The player's own squads are not moved by this rule. Taking a squad off the
player's order for 20 seconds is a player rule, and the room rule is that player
rules need an explicit yes from Jameson.

`data/body_alarm.gd` holds `ALERT_PLAYER_SQUADS = false`. Set it to true only
after that yes. Everything else is ready for it: the alert and the move work the
same way for both sides.

## What changed

- `data/body_alarm.gd` (new, class `CFBodyAlarm`): the numbers, the fresh body
  test, the sight test and the rule line.
- `sim/soldier.gd`: `death_time`, so a body knows when the man fell.
- `sim/sim_world.gd`:
  - `_update_body_alarms()` runs with the medic and surrender pass, 4 times a
    second. It walks the effective men, finds a fresh body they can see, and
    calls `_raise_body_alarm()` for the squad.
  - `_raise_body_alarm()` marks the body seen, sets `body_alert_until` and
    `body_alert_pos`, points `ai_last_seen` at the spot, and logs a
    `body_alert` event.
  - `_ai_update_unit()` gets one branch: while the alert runs, the squad moves
    to the kill spot instead of its old task.
  - Three unit keys: `body_alert_until`, `body_alert_pos`, `body_seen_bodies`.

## Tests

- `tests/run_cf_body_alarm_tests.gd` (new, 25 checks): the numbers, a fresh body
  alerts, an old body does nothing, a wall blocks the sight, a body past 18 m
  does nothing, one alert per squad per body, and the squad gets a new task
  toward the kill spot.
- Main suite: 1454 passed, 0 failed.
