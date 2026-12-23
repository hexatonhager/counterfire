# Briefing panel frame art (art-cf-briefpanel)

The briefing screen draws its block on a plain plate: the map card, the header
line, six objective rows, the points budget row and START. This is the frame
that block sits in. The map card frames and the six objective icons already
exist in `art/briefing/` and are not remade here.

Job: room 1610 `art-cf-briefpanel`. Branch `freebuff/art-cf-briefpanel`, off
cf-next ac13125. Image only: no game code and no hook table change.

Palette is the HUD set: plate #24201c, soot #1a1714, bone #e2dccb, muted #948f7e,
amber #c9a25a, gold #d8b26a.

## Files

| id | File | Size | Border |
| --- | --- | --- | --- |
| `briefpanel_9slice` | `art/briefpanel/panel_9slice.png` | 96x96 | 16 px |
| `briefpanel_header_9slice` | `art/briefpanel/header_9slice.png` | 96x32 | 12 px sides, 8 top, 10 bottom |
| `briefpanel_edge_1280` | `art/briefpanel/panel_edge_1280.png` | 612x436 | whole frame |
| `briefpanel_edge_1080` | `art/briefpanel/panel_edge_1080.png` | 612x364 | whole frame |

The two nine slices are the ones to use: stretch the panel to any rect and the
edges keep their weight. The two fixed frames are the briefing block at its
two layouts, block plus 6 px of pad on each side, for a screen that would
rather draw one picture.

## Where they sit

`ui/game_ui.gd` `briefing_layout()` puts the block at x 46, top 180 at
1280x720 and top 146 at 1080x608, width up to 600. The block ends at the START
button: 604 tall edge at 1280x720 and 498 at 1080x608, so the fixed frames are
612x436 and 612x364 placed at (46, 180) and (46, 146). The map card, the rows
and START draw over the frame. The header bar is optional: the screen already
draws MISSION BRIEF above the block at 18 px amber, so the bar only suits a
layout that wants the title inside the frame.

## Look

Soot edge, a 1 px bone rim inside it, plate fill at about 84 per cent, and the
faint 2A2620 inner line 2 px inside the 16 px border so the rim does not read
as one thick band. Amber 2 px corner cuts, the same slash the garage menus use.
The fixed frames also carry a bone hairline every 24 px down the body, the
objective row rhythm, at 12 of 255 alpha so it never fights a row label.

## Repeatable build

    PYTHONPATH=~/pylibs python3 tools/art_cf_briefpanel/gen_briefpanel.py

Seed 20261223. The previews in `docs/art-previews/cfbriefpanel/` show the frame
at both layouts with a mock title, six rows and the points line inside it.

Manifest entries are added by `python3 tools/art_cf_briefpanel/add_manifest.py`.

## Test

    godot --headless --path . -s res://tests/run_cf_briefpanel_tests.gd
