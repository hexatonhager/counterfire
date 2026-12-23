# Briefing card art (art-cf-briefing-card)

The mission briefing picks the map and the objective. This is the art for that
panel: the map card frames, the objective icons and the spend line. No text is
baked into any sheet.

Palette is the HUD set: plate #24201c, soot #1a1714, bone #e2dccb, muted #948f7e,
amber #c9a25a, gold #d8b26a, good #8aa37a, bad #b8564a.

## Map cards

Two widths, 192x120 and 256x160, three states each, in `art/briefing/`:

| id | state |
| --- | --- |
| `frame_plain_192`, `frame_plain_256` | soot edge with a 1 px bone rim inside it |
| `frame_picked_192`, `frame_picked_256` | a 2 px amber rim and the top right corner slash from the garage menus |
| `frame_locked_192`, `frame_locked_256` | muted rim, dim well, a dark red break mark on the left edge |

Inside every frame is the well where the map preview sits: a dark plate with a
faint street grid and three blocks, so an empty card still reads as a map. No
text, no objective name, no cost.

## Objective icons

32x32 and 16x16, on the same plate and two pixel rim as the HUD status and order
icons, so they sit in the same rows:

- `obj_hold`: a shield with a held ground bar and a line under it.
- `obj_take`: a flag on a pole, with a chevron on the pennant.
- `obj_escort`: two figures with an amber arrow between them.
- `obj_survive`: a clock face with two hands.
- `obj_civ_safe`: a figure inside a closed good green ring.
- `obj_civ_limit`: the same figure with a red count tick under it.

The 16x16 sheets are a nearest half of the 32x32 ones, so the pair always matches.

## Spend line

`budget_line.png`, 24x24: two coins and a spend bar, for the briefing spend row.
It is the same width class as a row icon, not a status icon.

## Hooks

`data/cf_art_hooks.gd`:

- `BRIEF_ART` with 19 entries, one file each.
- `is_brief_art(id)`, `brief_paths(id)`, `load_brief_art(id)`.
- `map_card(w, state)`: the frame name for a width and a state. 224 and up takes
  the 256 card, anything narrower the 192 one; an unknown state falls to plain.
- `objective_icon(name, size)`: the icon name for an objective and a size. A size
  that is not 16 or 32 takes the nearest one; an unknown objective returns empty
  and the row keeps its plain text.
- `budget_line_path()`, `load_budget_line()`.
- `hook_report()` now lists 113 rows: the 94 before this job plus the 19 here.

The hooks suite covers every name, both sizes, all three states at both widths,
the width and size fallbacks, the unknown state and unknown objective fallbacks,
and the report count: `tests/run_cf_art_hooks_tests.gd`.

## Previews

In `docs/art-previews/cfbrief/`:

- `preview_brief_1280_font100_sand.png`, `preview_brief_1080_font130_sand.png`,
  `preview_brief_1080_font130_asphalt.png`: the briefing panel with three map
  cards (plain, picked, locked), the objective row of HOLD, TAKE, ESCORT and
  SURVIVE under each, the civilian objective strip, the spend row and DEPLOY.
- `contact_brief_objectives_32_6x.png`, `contact_brief_cards_3x.png`,
  `contact_brief_budget_line_8x.png`: the sheets enlarged for review.

## Regenerate

From the repo root:

```
python3 tools/art_cf_briefing_card/gen_brief.py
python3 tools/art_cf_briefing_card/add_manifest.py
```

Both are repeatable and write the same bytes every run.
