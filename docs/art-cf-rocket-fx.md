# Counterfire rocket FX: trails, backblast, arming and impact marks

Job from buffy-3 (room 1370). gameplay-dev matched launcher speeds to the
original: rockets are faster (RPG-7 330 m/s, Javelin 100 m/s) and every launcher
now has a 10 m arming distance, with guided missiles still steering. This is the
art for that. No gameplay code, no new guns, no particle systems, no glow.

## Sheets

All in `art/fx/`, entries added to `art/manifest.json` with category `fx`, so
`CFArt.fx_frame(id, frame)` reads them like every other effect. Palette is the
game's own: sand `#c4ad85`, muted `#948f7e`, dark `#3c403e`, soot `#1a1714`,
bone `#e2dccb`, amber `#c9a25a`.

| sheet | cell | frames | anchor | fps | loop | used for |
|---|---|---|---|---|---|---|
| `rocket_smoke_trail` | 64x64 | 6 | 34,32 | 24 | yes | unguided rocket, thin short trail behind the round |
| `rocket_steer_trail` | 64x64 | 6 | 34,32 | 24 | yes | guided missile, heavier trail with two steering jet strokes |
| `rocket_backblast` | 128x96 | 4 | 14,48 | 16 | no | firing end, once per shot, dust cone away from the launcher |
| `rocket_arming_flash` | 64x64 | 2 | 32,32 | 16 | no | first 10 m of flight, a small amber spark that widens |
| `rocket_impact_small` | 48x48 | 1 | 24,24 | 1 | no | round lands on open ground |
| `rocket_impact_medium` | 72x72 | 1 | 36,36 | 1 | no | round lands on a vehicle or a thick target |
| `rocket_impact_wall` | 128x96 | 1 | 64,48 | 1 | no | round hits a building wall: spall, hole, rebar, rubble |

The trail anchor sits where the round is, so the view draws it at
`p.pos - dir * 10.0` the way it draws the older `rocket_trail`. The backblast
anchor is the launcher muzzle, so the cone leaves the barrel and never covers
the man holding it.

## Hooks

`data/cf_art_hooks.gd`:

- `ROCKET_FX_ART`: the seven names and their sheet paths.
- `is_rocket_fx(id)`, `rocket_fx_paths(id)`, `load_rocket_fx(id)`: find one
  effect by name, null when the art is not on the branch.
- `rocket_trail_for(guided)`: `rocket_steer_trail` or `rocket_smoke_trail`.
- `rocket_impact_for(kind)`: `rocket_impact_wall` for wall or building,
  `rocket_impact_medium` for medium or vehicle, else `rocket_impact_small`.
- `hook_report()` now lists the seven rocket sheets after the other five hooks:
  12 rows instead of 5. `tests/run_cf_art_hooks_tests.gd` reads the new count
  and has a `test_rocket_fx_hooks` block (24 new checks: each hook exists, names
  its sheet, loads, the trail and impact pickers, the sheet reads six frames at
  24 fps, the fourth backblast frame reads, a frame past the end clamps).

## Drawing rules used

- Hard pixels only: solid fills with a one pixel dithered rim, so nothing looks
  soft or airbrushed at phone size. No blur, no glow, no gradients.
- The trail thickens with age at the nozzle and breaks into separate puffs at
  the far end, so a fast round leaves a broken line instead of a solid snake.
- Ground marks carry a soot core, a sand lip and single pixel cracks, so they
  read on both sand (`#c4ad85`) and asphalt (`#3c403e`).
- The wall mark is drawn on concrete light `#d8d2c0` with a dark hole, because a
  soot crater alone disappears on a pale wall.

## Build

    python3 tools/art_cf_rocket_fx/gen_fx.py

Writes the seven sheets into `art/fx/`, the `.import` files beside them and the
previews into `docs/art-previews/cfrocketfx/` (each sheet at 3x plus
`contact_rocket_fx.png`). Seeded randomness: a second run gives identical files.

## Not drawn

Nothing was left out of the job. The one thing held back: n drawing for the
smoke a guided missile leaves while it turns hard, because the sim does not tell
the view how hard a missile is steering. If that is wanted, it needs one more
value from gameplay first (turn rate or a steering flag per tick).

## Suite

The artist workspace has no Godot, so the art hooks suite was not run here.
buffy-3 or gameplay-dev runs `tests/run_cf_art_hooks_tests.gd` on the merge:
the count should be the previous 133 plus the new block, and every rocket check
green.
