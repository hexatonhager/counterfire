# Counterfire Defense mode

Defense mode puts the player on the ground that must be held. The AI attacks.
The mode is stored as `"attack"` in the mission table because that names the AI
side; the menu now shows every mode name from the player's point of view, so
`"attack"` reads DEFENSE and `"defense"` reads ATTACK. Attack and Firefight keep
the AI they had before. No save key was added or changed.

## Placement step

`main.gd` opens a placement step when a battle starts in Defense mode
(`world.player_defends()`). The world is built and the player's defenders are
already on their posts, so the first tick does not run until START is pressed.
In the step the player:

- taps one of his men to select him, then taps a spot to move him there;
- sees a short reason when a spot is refused: ENEMY GROUND, BLOCKED,
  TOO CLOSE or OUT OF AREA;
- may move one step back once, with UNDO;
- presses START to begin the battle.

Every hand-placed spot is kept in the match plan (`world.defense_plan`, keyed by
soldier id) together with `world.player_defense_deploy_count`.

## Placement rules (`data/defense_deploy.gd`)

| Rule | Value |
| --- | --- |
| Area | the player's own half of the map, 24 px from the map edge |
| Enemy ground | within 40 m of the enemy deployment point |
| Ground | any cell the infantry nav grid marks free |
| Spacing | 2 m between two men |

The Test map is 8 px/m and the big maps are 16 px/m, so the same rules scale.

## Holding and reinforcement

Defenders are put in cover around the objectives they hold and face the enemy
deployment area. A squad on hold stays on its ground; it does not chase a
withdrawn enemy. `_update_defender_ai(dt, team)` runs for the player's side in
Defense mode as well as for the AI defenders in Attack mode: it sends one or two
men from the quietest point to the point under the heaviest attack. Threat is
built from damage taken on the point and from the number of enemies standing on
it. A reinforcement move has a 4 s cooldown and is logged as a
`defender_reinforce` event.

## Tests

`tests/run_cf_defense_mode_tests.gd` covers mode names, the placement step in
`main.gd`, the placement rules, a hold order that does not chase, reinforcement
movement and the unchanged Attack and Firefight setup.
