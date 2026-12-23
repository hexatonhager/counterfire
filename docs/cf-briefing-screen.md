# Mission briefing screen

The custom game flow now opens on a short briefing before the squad picker, the
way Firefight does. The picker stays above the tactical map and its code is
untouched: the briefing only sits in front of it.

```
CUSTOM GAME: MAP -> MODE -> SIDE -> DIFFICULTY AND SIZE -> BRIEF -> PICK YOUR FORCE -> battle
```

## What the panel shows

One screen, no scrolling.

- The map card: the map name and the one plain line of the map, the same words
  the map picker uses (`CFMaps.map_desc`).
- A header line: map, mode and side.
- The objective rows of the map and the mode.
- The points budget of the map with the spend line.
- One START word, which opens the squad picker for the same map and the same
  budget. The usual BACK word returns to map select.

No battle ever starts from the briefing. START goes to the picker, and only the
picker's own deploy starts a battle. BACK from the picker returns to the
briefing.

## The one objective table

`data/briefing.gd` holds `CFBriefing`. Every objective name and line lives in
one table, so the text and the art agree:

| id | name | line |
| --- | --- | --- |
| `hold` | HOLD | Hold the objectives until the timer ends. |
| `take` | TAKE | Take and hold the objectives. |
| `escort` | ESCORT | Bring the convoy through the map in one piece. |
| `survive` | SURVIVE | Keep your squad alive until the timer ends. |
| `civ_safe` | CIVILIANS SAFE | Civilians are on the map. Your fire can kill them. |
| `civ_limit` | CIVILIAN LIMIT | You lose the mission when too many civilians die. |

The order is fixed by `CFBriefing.ORDER`, so the panel never shuffles its rows.

Which rows a map shows:

- mode `attack` (you hold): `hold`.
- mode `defense` or `firefight`: `take`.
- a mission adds its own goal (`defend` reads as `hold`, `capture` and
  `eliminate` read as `take`), `survive` when it defends for a time, and
  `civ_safe` / `civ_limit` when it has civilians and a limit.
- the take line counts the map's own objectives, so the maps differ:
  Test 2, Old District 3, Twin Valley 4, Citadel Quarter 4, Grand Citadel 8.

## Points budget

The budget comes from `CFFactions.MAP_BUDGET` through `CFFactions.squad_budget`,
the same table the picker uses: Test 24, Old District 30, Twin Valley 34,
Citadel Quarter 40, Grand Citadel 48. The panel shows `POINTS n` with the mark,
then `SPEND n OF budget`.

## Art hooks

The art is already in `CFArtHooks`:

- `BRIEF_ART` holds the map card frames, the six objective icons at 16 and 32 px,
  and the budget line mark.
- `map_card(w, state)` gives the frame name: 192 px wide under 224, else 256,
  with the state `plain`, `picked` or `locked`. The panel uses `picked` for the
  chosen map.
- `objective_icon(name, size)` gives the icon name for an objective.
- `load_budget_line()` gives the 24 x 24 points mark.

If a sheet is missing, `load_brief_art` returns null and the panel draws a plain
plate and plain text. A card is never left blank.

## Layout

`CFGameUI.briefing_layout(viewport)` gives every rect of the panel and is the
same at both canvases:

| canvas | card | icons | rows | START |
| --- | --- | --- | --- | --- |
| 1280 x 720 | 256 x 160 | 32 px | 24 px | 56 px |
| 1080 x 608 | 192 x 120 | 16 px | 20 px | 52 px |

Six rows fit in both, and START ends above the BACK button, so the panel never
scrolls on the phone.

## Code map

- `data/briefing.gd`: `CFBriefing`. The objective table, the rows of a map and a
  mode, the budget line, the spend line and the whole brief in one dictionary.
- `main.gd`: `custom_pick_force` opens the briefing, the `briefing_start` and
  `briefing_back` actions, and BACK from the picker returns to the briefing.
- `ui/game_ui.gd`: the `custom_briefing` page, `briefing_layout` and
  `_draw_menu_custom_briefing`.

## Tests

`tests/run_cf_briefing_screen_tests.gd` runs 191 checks: the six objectives and
their art names, the rows of every map and mode, the mission rows, the budget
line against `CFFactions.MAP_BUDGET`, the brief of every map, the flow from map
select to the briefing to the picker and back, that no battle starts from the
briefing, the layout at 1280 x 720 and 1080 x 608, and the art hooks with the
plain text fallback.

The main suite was updated to step through the briefing before the picker. It
runs 1455 checks.
