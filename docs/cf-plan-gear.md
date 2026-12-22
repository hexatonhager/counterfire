# Counterfire plan gear: scopes and attachments

Branch `freebuff/cf-plan-scopes`, base `970f290`.

The player picks a scope and an attachment for each squad in mission planning,
before the battle starts. The step follows the placement step. It is a small
model (`CFPlanGear`, `data/plan_gear.gd`), a screen bar drawn by the HUD, and
three sim hooks.

## When the step opens

| Battle | Order of steps before the first tick |
| --- | --- |
| Custom game or skirmish | deploy step, then gear step |
| Defense mission or defense skirmish | defense placement step, then gear step |
| Mission | none: missions keep their briefing |

A battle with no placement step never opens the gear step. The sim does not
tick while the gear step is open. START closes it, and a second START does
nothing. Map taps are ignored during the step.

## Slots

One slot for each of the player's squads that has men in it: one slot in a
skirmish or a duel, four in a grand battle. Every slot starts on the iron sight
with no attachment.

| Scope | Effect on the sim |
| --- | --- |
| IRON SIGHT | None. This is the default. |
| RED DOT | None. A close range sight. |
| 4X SCOPE | The man sees 25 percent further (`sight_factor` 1.25). He spots an enemy at longer range. |

| Attachment | Effect on the sim |
| --- | --- |
| NONE | Normal. |
| SUPPRESSOR | The man's shots do not enter the stealth alarm rule. No place of gunfire is noted, so no body near his fire is found and no alarm is called from it. Rockets and launchers are still loud. |
| EXTENDED MAG | The magazine and the reserve hold 1.5 times the normal rounds. A 30-round carbine magazine becomes 45. Belt-fed weapons and launchers keep what they have if their rounds are already set by the game. |

Only the player's squads get gear. The enemy keeps its normal setup.

## Screen

After the placement step the HUD draws a panel with one row per squad. The row
shows the squad name and two picks: `SCOPE` and `ATTACH`. Tap a pick to step to
the next option; it wraps at the end. `START` closes the step and puts the
picks into the battle world.

## Saved with the plan

The picks are held in the match setup (`plan_gear_saved_plan`,
`plan_gear_saved_key`), keyed like the deploy plan. The same setup opens the
same picks again. Another setup starts on iron and none. The save file is not
changed.

## Code

- `data/plan_gear.gd`: the options, the picks, `plan()`, `apply_plan()`,
  `apply_to_world()`.
- `sim/soldier.gd`: `sight_factor`, `silenced`.
- `sim/sim_world.gd`: spotting uses `sight_factor`; the shot notes a gunfire
  place in the stealth rule only when the man is not silenced.
- `main.gd`: `_begin_plan_gear()`, `plan_gear_cycle()`,
  `plan_gear_start_battle()`, actions `gear_scope`, `gear_attach`, `gear_start`.
- `ui/game_ui.gd`: `_draw_plan_gear()`.

## Tests

`godot --headless --path . -s tests/run_cf_plan_gear_tests.gd`

Checks the three options lists, the picks and the saved plan, the extended mag
on the carbine, the suppressor against the alarm rule (with a bare shot control
and a rocket), the 4x scope spotting at 620 px where iron does not, the player
side only, the screen step after the deploy step and after the defense step,
and the save for the same setup.
