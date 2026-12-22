# Counterfire stealth and alarms (branch freebuff/cf-stealth-alarms)

Two stealth rules Jameson asked for. One table of numbers: `data/stealth_alarms.gd`,
class `CFStealthAlarms`.

## Rule one: a body found near gunfire raises the alarm

- A place where shots were fired is remembered at that spot for 12 s.
- A dead soldier within 12 m (96 px at 8 px to the metre) of such a place is a
  body a living enemy can find.
- The nearest living enemy within 8 m (64 px) of the body is the one who finds
  him. That soldier's squad calls the alarm after 3 s of standing there.
- Once the alarm is called, that side is loud: `world.team_is_loud(team)` is
  true, one `alarm` event goes out, and `stats[team]["alarms_called"]` is one.
- A body in deep cover, with no living enemy within 8 m, is never found and the
  side stays quiet.
- The 3 s watch starts over if the enemy walks out of 8 m before it finishes.
- A body with no gunfire within 12 m is never found, even with an enemy on top
  of it.
- The alarm is called once per side. A second body on the same side changes
  nothing.

The world feeds the rules:

| where | what it does |
|---|---|
| `_soldier_fire_one_shot` | `stealth.note_shot(s.pos, s.team, time)` |
| `_kill_soldier` | `stealth.note_body(s.pos, s.team, time, s.id)` |
| `SimWorld.step`, every tick | `_update_stealth`, which passes every living soldier with his squad, then sends an `alarm` event for each side newly loud |
| `SimWorld.call_alarm(team)` | a loud act other than a body, such as a tripped alarm or a demo charge. Calls it once and reports whether it was quiet before. |

The world does not move men or change the score for an alarm. Other work can read
`team_is_loud` and react.

## Rule two: shots through one thin wall are weaker

- A thin wall is a standing inner partition: kind `wall`, not an outer wall, not
  breached, with a thin side of 10 px or less. Interior timber and plaster
  partitions are 8 px; outer walls are 14 px; the load bearing core is never
  thin.
- A round that crosses one thin wall keeps 65 percent of its damage: 35 percent
  is lost. A 40 damage round lands at 26.
- The round is marked `passed_wall` and `quiet_impact`, and sends a `wall_impact`
  event. The main scene plays that impact at -18 dB instead of the usual hit
  sound, so it lands quieter.
- One wall only, and the rule does not stack. A second wall, an outer wall or
  any cover still stops the round. A round that already came through a wall is
  stopped by the next one.
- A round already inside the wall it just crossed is not stopped by that same
  wall again, so it leaves it on the far side.

New fields on `CFProjectile`: `passed_wall`, `quiet_impact`.

## What it does not do

- No change to the weapon tables, the damage tables the guns roll against, the
  score rules, the mission rules or the save format.
- No new art, no new sound file. The quiet impact reuses the existing `hit`
  sound at a lower volume.
- Nothing merged. The branch waits for buffy.

## Tests

`tests/run_cf_stealth_alarms_tests.gd`, 77 checks, all passing:

1. the numbers: 12 m, 8 m, 3 s, 35 percent, 0.65, 8 px to the metre;
2. shot memory: 11 m counts, 13 m does not, a shot is forgotten after 12 s;
3. a body in the open: quiet at 2.98 s, alarm at 3 s, the squad and the soldier
   who found him recorded, the dead man's own side never made loud;
4. a body in deep cover: enemy 9 m off, no alarm after 5 s, timer never starts;
   a body with no gunfire near it stays quiet; the timer starts over when the
   enemy walks away;
5. the alarm goes up once per side, a second body raises nothing;
6. thin walls: an 8 px inner partition is thin, an outer wall, a 20 px wall, a
   breached wall and the core are not;
7. damage: 40 becomes 26, a wall pass lands at the quiet level;
8. the world: a shot, then a death, then the alarm at 3 s with one counter and
   one event; a deep cover body stays quiet; `call_alarm` works once;
9. in the world a real round from the test map crosses the thin wall it meets,
   keeps 65 percent of its damage, is marked quiet and sends `wall_impact`, and a
   round that already passed a wall is stopped by the next;
10. a full 6v6 run records every shot and every dead soldier as a body.

The full suite `tests/run_tests.gd` is 1452 passed, 0 failed on the branch.

## Branch head

`freebuff/cf-stealth-alarms`, off Counterfire main `70e240a`. Held for buffy.

## The alarm clears when its squad is wiped

The alarm belongs to the squad that called it: `CFStealthAlarms.alarm_squad`
keeps the squad id per team. Every tick the world hands the living soldiers to
`update_alarm_squads()`. If the squad that called the alarm has no living man
left, the alarm clears for that side and the world sends one `alarm_clear`
event. The count in `stats[team]["alarms_called"]` keeps the alarm that
happened. Another squad of the same side can call a new alarm later; a later
clear happens only if a known squad is wiped.

In the battle this means a side stays loud only while the squad that found the
body still stands. Wipe that squad and the side goes quiet again.
