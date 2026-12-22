# cf-bomber-ai-pick

The AI side now picks a bomber spot with the same rules the player has.

## What it does

- The pick is one whole navigation cell, 10 px, and the middle of that cell.
  The enemy bomber blows up on a cell centre, so the drawn circle is the circle
  that hurts.
- Out of the enemy positions it takes the nearest one he can walk to. A path
  search runs from the bomber to each cell, so a cell behind a wall or a closed
  door is never picked.
- A cell whose blast would catch his own side is skipped. The blast radius is
  `CFSpecialSquads.BOMBER_BLAST_RADIUS_PX` (60 px), the same circle the charge
  uses. Only when no clear cell can be walked to does he take a covered one, and
  the pick then says `FRIENDS_IN_BLAST`.
- Enemy squad centres, enemy vehicles and standing buildings are all candidate
  spots. Two enemies in one cell are one spot.

## Files

- `data/bomber_ai_pick.gd` (`CFBomberAiPick`): `cell_for`, `index_for`,
  `friend_in_blast`, `cells_from`, `choose`, `log_line`. `choose` takes a
  `reachable` Callable, so the walk rule can be tested without a nav grid.
- `sim/sim_world.gd`: `_ai_bomber_target`, `_bomber_cell_reachable`,
  `_bomber_candidates`, and `bomber_ai_pick` (the last pick, with its reason).
  `_bomber_target` sends the AI side through the new pick; the player picked
  spot still wins when there is one.
- `tests/run_cf_bomber_ai_pick_tests.gd`: 26 checks.

## Reasons a pick reports

| reason | meaning |
| --- | --- |
| `CLEAR` | a cell he can walk to, no friend inside the blast |
| `FRIENDS_IN_BLAST` | only a covered cell could be walked to |
| `NO_REACH` | no cell could be walked to, nearest one used |
| `NO_TARGET` | no enemy left on the field |

## Suites run

- `run_cf_bomber_ai_pick_tests`: 26 checks, 0 failures.
- `run_cf_bomber_target_tests`: 44 checks, 0 failures.
- `run_cf_special_squads_tests`: 40 checks, 0 failures.
- `run_cf_squad_deploy_tests`: 39 checks, 0 failures.

No change to player rules: the player pick, the wait, Escape and the cancel all
behave as before.
