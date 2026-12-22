# Defense mode and the deploy phase on one branch (Counterfire)

Branch `freebuff/cf-defense-deploy` brings two branches together on top of
`freebuff/cf-squads-civ` 9bf8340:

* `freebuff/cf-defense-mode` 4d5bcab: Defense mode, defender hold posts,
  reinforcement and a placement step. Rules in `docs/cf-defense-mode.md`.
* `freebuff/cf-deploy-phase` 8cf2594: a placement step before the first tick
  in skirmish and custom games, with a plan kept per match setup. Rules in
  `docs/cf-deploy-phase.md`.

`freebuff/cf-stealth-alarms` 4df55c5 is left out.

## The one decision: one step per battle

Both branches had built almost the same placement step under different names
(`defense_deploy_active` with CFDefenseDeploy, and `deploy_active` with
CFDeployPhase). Neither was changed. They now sit side by side and only one
opens for a battle:

| Battle | Step that opens |
| --- | --- |
| Defense mode, mission or skirmish (the player holds the ground) | the defense step |
| Skirmish or custom game in any other mode | the deploy phase |
| Any mission that is not Defense mode | no step, the briefing runs as before |

`_begin_deploy_phase()` returns at once when `world.player_defends()` is true,
so a Defense battle never shows two placement bars. The sim waits while either
step is open (`not defense_deploy_active and not deploy_active`).

Two small changes were needed to let them live together:

* The defense tap handler is now `_defense_click`, since the deploy phase had
  its own `_deploy_click`. A tap during either step goes to that step only.
* The battle start calls both openers; each one stands down when it does not
  apply to the battle.

## Tests

New suite `tests/run_cf_defense_deploy_tests.gd`, 36 checks, 0 failures:

* a custom game opens the deploy phase only, not the defense step;
* a skirmish opens the deploy phase only;
* a Defense mode mission opens the defense step only and takes a legal spot;
* a Defense mode skirmish opens the defense step only, not the deploy phase;
* START closes the open step, a second START opens no step, and neither step
  steps the world;
* the source keeps both openers, the two flags in the tick guard, the
  stand-down line and the two tap handlers, and the HUD draws both bars.

## Test counts

Before this branch (`freebuff/cf-squads-civ` 9bf8340):

| Suite | Checks | Failures |
| --- | --- | --- |
| `run_tests.gd` (full) | 1454 | 0 |
| `run_cf_defense_mode_tests.gd` | not on this base | - |
| `run_cf_deploy_phase_tests.gd` | not on this base | - |

After this branch:

| Suite | Checks | Failures |
| --- | --- | --- |
| `run_cf_defense_deploy_tests.gd` (new) | 36 | 0 |
| `run_cf_defense_mode_tests.gd` | 78 | 0 |
| `run_cf_deploy_phase_tests.gd` | 52 | 0 |
| `run_cf_squads_civ_tests.gd` | 45 | 0 |
| `run_cf_special_squads_tests.gd` | 40 | 0 |
| `run_cf_civilians_tests.gd` | 28 | 0 |
| `run_tests.gd` (full) | 1454 | 0 |

The base `main` 70e240a gives 1452 passed, 0 failed on the full suite, and the
two old `SCRIPT ERROR: Out of bounds get index '4'` lines in the surrender
tests show there too.

## Not in this branch

* `cf-stealth-alarms` 4df55c5.
* No APK and no tag.
