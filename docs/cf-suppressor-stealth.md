# Counterfire: suppressor and the alarm rule

Branch `freebuff/cf-suppressor-stealth`, off `cf-integrate` 31ace19.
Files: `data/stealth_alarms.gd`, `sim/sim_world.gd`, `tests/run_cf_suppressor_stealth_tests.gd`.

## The rule

A shot with a suppressor makes no gunfire memory. The two rings of the body
watch drop to zero:

| ring | loud shot | suppressed shot |
| --- | --- | --- |
| body must lie within, of gunfire | 12 m (96 px) | 0 m |
| living enemy must be inside, to find it | 8 m (64 px) | 0 m |

So a man shot with a suppressor is never found through his own fire, and no
alarm is called from it. A body found after a loud shot nearby still raises the
alarm: the rule looks at the place, not at who died.

The other numbers do not change:

- 3 s over the body before the alarm is called (`BODY_ALARM_DELAY_S`).
- 12 s of shot memory (`SHOT_MEMORY_S`).
- One alarm per side, cleared when the squad that called it is wiped.

Rockets and missiles stay loud with a suppressor fitted: `rpg`, `recoilless` and
`atgm`. This is `ALWAYS_LOUD_WEAPONS`.

## Code

`CFStealthAlarms`:

- `SILENCED_BODY_NEAR_SHOT_M = 0.0`, `SILENCED_ENEMY_NEAR_BODY_M = 0.0`.
- `shot_is_quiet(silenced, weapon_id)`: true only for a suppressed shot from a
  weapon that is not in `ALWAYS_LOUD_WEAPONS`.
- `body_near_shot_m(quiet)`, `enemy_near_body_m(quiet)`: the ring in metres.
- `note_shot(pos, team, t, silenced, weapon_id)`: a quiet shot returns at once
  and leaves nothing on the gunfire list.

`SimWorld` calls `_note_shot_for_stealth(s)` for every shot, which passes
`s.silenced` and `s.weapon_id`. The plan gear step sets `silenced` on the men of
a squad when the suppressor is picked.

## How to check

```
godot --headless --path . -s tests/run_cf_suppressor_stealth_tests.gd
```

Counts on this branch: suppressor 48/0, full `run_tests.gd` 1454/0, plan gear
111/0, stealth alarms 77/0, stealth alarms2 31/0.
