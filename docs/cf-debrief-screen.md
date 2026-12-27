# End of mission debrief

A campaign mission and a custom game now end on a short debrief. The debrief
opens when the battle result is set: the last objective is done, the player
extracts, or the battle is lost. It reads only what the mission state already
holds. No scoring is worked out here. The other battles (the existing modes)
keep the after-action report.

## What the panel shows

One screen, no scrolling, at 1280 x 720 and at 1080 x 608.

- The result word in the top bar of the frame: `SUCCESS` or `FAILED`.
- The mission name, and the side the player fought for. A custom game is
  titled by its map name.
- One plain reason line, the same reason the sim ended the battle with. When
  the sim gives none, a short line of its own: `Mission complete.` or
  `Mission failed.`
- The objective rows, each marked `DONE` or `FAILED`. A campaign mission leads
  with its own goal row (`HOLD` or `TAKE`, from the briefing table, marked done
  when the mission was won). Then one row per map objective, marked done when
  the player's side holds it.
- Four stat lines, in order: mission time, soldiers lost, civilians lost,
  objectives met (`n OF m`).
- One `CONTINUE` word and one `BACK` word.

There is no rating line. The budget code gives no rating numbers, so
`CFDebrief.rating_line` reads empty. `SimWorld.compute_stars` exists for the
after-action report and is not a budget rating.

## Where each stat comes from

| stat | source |
| --- | --- |
| mission time | `world.result_time`, or `world.time` when no result time is set, as minutes and seconds |
| soldiers lost | `world.stats[player_side]["casualties"]` |
| civilians lost | `world.civilian_dead` of `world.civilian_total`, or `NONE` when the battle has no civilians |
| objectives met | the done rows of the debrief against all rows |

The mission name, the side, the result, the reason and the objectives come from
`world.mission_name`, `world.player_side`, `world.player_won()`,
`world.result_reason` and `world.objectives` (each point held by
`world.objective_held_by`, by presence alone).

## The two words

- `CONTINUE` opens the mission brief of the next mission of the campaign
  (`CFMissions` order). After the last mission, or after a custom game, the
  mission list opens.
- `BACK` opens the mission list.
- Enter does what `CONTINUE` does and Escape does what `BACK` does.

## Art hooks

The debrief uses the `art-cf-debrief-panel` sheets from `CFArtHooks`:

- `debrief_panel(w, state)` picks the frame: `debrief_<state>_<320 or 240>`.
  The state is `win`, `loss` or `civ_fail`. The wide canvas takes the 320 frame
  and the compact canvas the 240 frame.
- `stat_mark(name)` names the 16 x 16 marks of the stat rows. The time,
  soldiers and civilians lines carry `stat_time`, `stat_squads` and `stat_civ`.
  The objectives line has no mark and keeps plain text.
- When a sheet is missing, `load_debrief_art` returns null and the panel draws
  a plain plate in the state colours and plain text. A row is never left blank.

## Layout

`CFGameUI.debrief_layout(viewport)` gives every rect of the screen. The panel
keeps the 320 x 200 art shape.

| canvas | panel | objective row | stat row | buttons |
| --- | --- | --- | --- | --- |
| 1280 x 720 | 640 x 400 at 2x | 20 px | 24 px | 200 x 54 |
| 1080 x 608 | 480 x 300 at 1.5x | 15 px | 18 px | 168 x 48 |

Inside the panel the objective rows sit in the left column and the four stat
lines in the right column. Nine objective rows (the biggest map plus a mission
goal row) fit inside the panel on both canvases. Both buttons sit under the
panel and inside the canvas.

## Code map

- `data/debrief.gd`: `CFDebrief`. The result word, the frame state, the title,
  the side, the reason line, the objective rows, the four stat lines, the next
  mission and the whole debrief in one dictionary.
- `main.gd`: `battle_custom` marks a custom game, `_finish_battle` opens the
  debrief for a campaign mission or a custom game, the `debrief_continue` and
  `debrief_back` actions and `_debrief_continue`.
- `ui/game_ui.gd`: the `debrief` screen, `debrief_layout` and `_draw_debrief`.

## Tests

`tests/run_cf_debrief_screen_tests.gd` runs 149 checks: a won and a lost
campaign mission, the reason line and its fallback, the objective rows and the
objectives met count, the four stat lines and their sources, the civilian and
time shapes, the next mission walk, the layout at 1280 x 720 and 1080 x 608
with nine rows, the art hooks with the plain fallback, the rank medal row of
the band (three marks, the sim's star count, the size, the gaps and the badge
room), and the flow from a campaign mission and from a custom game, with
`CONTINUE`, `BACK` and the existing mode that keeps the report.

The main suite was updated for the one mission flow check that expected the
report after a won mission. It runs 1455 checks.
