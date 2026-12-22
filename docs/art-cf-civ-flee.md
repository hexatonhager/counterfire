# Civilian art: how they stand, walk, run and go down

Art for the civilians of a Counterfire street: a man, a woman and an elder
standing about and walking, a runaway, a person on the ground, and the two
32x32 state icons the card and the banner use.

Job: room 1419 `art-cf-civilian-flee`. Branch `freebuff/art-cf-civ-flee`, off
cf-next bbd439f.

Before this set, civilians existed only as HUD marks: the civilian chip, the
safe banner and the fail banner plate. There was no actor art, so this adds it
and nothing else. No new screen and no code outside `art/` and the hooks.

## What is in the set

Strips, one row. Frame `n` starts at column `n`. Units use the soldier cell
96x96 with the ground point at (48, 72), the same rig as the soldiers and the
wounded set, so one draw call places any of them at the same height.

| Sheet | File | Cell | Frames | fps | Reads as |
|---|---|---|---|---|---|
| Civilian man | `art/civilian/civ_man.png` | 96x96 | 6 | 8 loop | Frame 0 idle, 1 to 4 walk, 5 hands up. Grey green shirt, dark trousers, short hair. |
| Civilian woman | `art/civilian/civ_woman.png` | 96x96 | 6 | 8 loop | Same frames. Dusty rose shirt, a folded shawl on one shoulder, shoulder length dark hair. |
| Civilian elder | `art/civilian/civ_elder.png` | 96x96 | 5 | 8 loop | Slightly shorter, stooped, white hair and a bone skull cap. Frame 0 idle, 1 to 3 short steps, 4 hands up. |
| Runaway | `art/civilian/civ_flee.png` | 96x96 | 6 | 10 loop | Frame 0 startle with the hands up, 1 to 4 fast steps with the head turned back over the shoulder, 5 the last step. |
| Person down | `art/civilian/civ_down.png` | 96x96 | 3 | 8 once | Going down with the arms out, then on the ground with a knee up, then still. No blood, no gore. |
| Safe icon | `art/civilian/icon_civ_safe.png` | 32x32 | 1 | - | Dark plate, amber rim, one figure with both arms up clear of the head. |
| Lost icon | `art/civilian/icon_civ_lost.png` | 32x32 | 1 | - | Dark plate, red rim, a figure lying with one arm out and a small red cross above. |

Palette from the same family as the riflemen: shirt `#5f6b63`, `#6d5150`,
`#6f6a5c`, trousers `#4a4438`, skin `#9c7e62`, hair `#332c24`, amber `#c9a25a`,
good `#8aa37a`, bad `#b8564a`, and a 1 to 2 px `#1a1714` outline on everything.

## How to draw them

- **Standing about**: frames 0 to 4 at 8 fps, slow. A civilian walks at about
  seven tenths of a soldier's speed, and the walk frames carry the idle.
- **Hands up**: hold frame 5. Use it when a squad is close, when a shot lands
  near, and when the civilian is being moved out. The pose is the same on all
  three standing sheets, so a mixed crowd reads as one reaction.
- **Flight**: play `civ_flee` from 0 at 10 fps. Frame 0 is the startle, so let
  it show for a third of a second before the run, else the run looks like a
  stroll. The head turned back is the tell: a civilian running *from* something.
- **Down**: play 0, 1, 2 once and hold frame 2. Do not loop and do not fade the
  body out: a body on the street is part of the loss the banner counts.
- **The elder** walks three frames, not four. Take his step from frame 1 to 3
  and keep frame 4 for the hands up, never the other way round.
- **Icons**: `CFArtHooks.civ_icon("safe")` and `civ_icon("lost")`. A state with
  no icon returns an empty name: keep the plain plate, never draw a placeholder.

## Hooks

`data/cf_art_hooks.gd`, beside the special squad hooks:

- `CIV_ART` names the seven sheets, `CIV_CELL` gives the cell of each.
- `is_civ_art(id)`, `civ_paths(id)`, `load_civ_art(id)`: the view asks these and
  falls back to a plain colour box when the art is not on the branch.
- `CIV_WALK_FIRST` (1), `CIV_FLEE_FRAMES` (6), `CIV_DOWN_FRAMES` (3).
- `civ_icon(kind)`: `safe`, `kept` or `alive` give the safe icon, `lost`, `dead`
  or `down` the lost icon, anything else an empty name.

`hook_report()` lists all seven beside the other sets: 33 rows now.
`tests/run_cf_art_hooks_tests.gd` checks every one: paths, loads, cells, the
ground point, the walk column, the hands up frame, the elder's three steps, the
flight length, the still frame, and the icon mapping.

## Rebuild

```
python3 tools/art_cf_civ_flee/gen_civ.py
python3 tools/art_cf_civ_flee/add_manifest.py
```

Both are seeded, so a run gives the same sheets. The contact sheets go to
`docs/art-previews/cfcivflee/`: the units at 4x, the icons at 8x, and the units
at 6x for a phone-size check.
