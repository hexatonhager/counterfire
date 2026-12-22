# Special squads art

Art for the special squads of a Counterfire fight: a special forces rifleman,
its squad leader, and the rebel suicide bomber, plus the burst he makes and the
mark it leaves on the ground. Two 32x32 icons let the deploy picker say which
squad is which.

Job: room 1394 `art-cf-special-squads`. Branch `freebuff/art-cf-special-squads`,
off cf-next 4067d7d.

## What is in the set

All sheets are strips: frame `n` starts at column `n`, one row. Sizes are art
pixels. The units use the soldier cell 96x96 with the ground point at (48, 72),
the same rig as the wounded set, so one draw call places any of them.

| Sheet | File | Cell | Frames | fps | Reads as |
|---|---|---|---|---|---|
| Special forces rifleman | `art/special/sf_rifleman.png` | 96x96 | 5 | 8 loop | Frame 0 idle, frames 1 to 4 walk. Lighter kit than the army rifleman, no helmet cover, amber goggles, short carbine held across the body. |
| Special forces leader | `art/special/sf_squad_leader.png` | 96x96 | 5 | 8 loop | Same build with a radio pack, an aerial, a handset lead and the near arm up, open hand clear of the helmet: the order. He carries the longer rifle. |
| Rebel suicide bomber | `art/special/rebel_bomber.png` | 96x96 | 6 | 8 loop | Frame 0 idle, frames 1 to 4 walk with the vest of three sticks in view, frame 5 the beat: the hand up on the detonator box, its red lamp lit. |
| Detonation | `art/special/bomber_detonation.png` | 96x96 | 3 | 14, no loop | Frame 0 white-hot flash with short rays, frame 1 amber fireball in a soot ring with thrown clods, frame 2 dark smoke ball with embers and dust spreading low. |
| Scorch | `art/special/bomber_scorch.png` | 56x40 | 1 | - | Burned ground, flat centre, dithered rays, a few amber flecks of ash. Faded, so it sits under the actors. |
| Special forces icon | `art/special/icon_special_forces.png` | 32x32 | 1 | - | Dark plate, amber rim, a low helmet with a goggle band, a short carbine under it. |
| Suicide bomber icon | `art/special/icon_suicide_bomber.png` | 32x32 | 1 | - | Dark plate, amber rim, a dark jacket with a sand vest panel, three sticks and a lit fuse. |

Palette: the army tones sampled from `usa_rifleman` (uniform `#7a7158`, lit
`#948a6c`, shade `#5b5340`, boots `#2a241d`), lifted for the special forces kit
(`#8b8a70` / `#a4a184` / `#666450`), the rebel jacket `#4c4337`, the sand vest
`#a8936a`, the sticks `#8c3a2e`, the goggles amber `#c9a25a`, bone `#e2dccb`,
bad `#b8564a` and soot `#1a1714`. Outline is one to two pixels of `#1a1714`
everywhere, same as the rest of the runtime art.

## Where each is used

- **Rifleman and leader**: draw in place of the regular actor sheet when a
  special forces squad is on the field. Frame 0 is the stand and idle; pick
  frames 1 to 4 for the walk at 8 fps, the speed the soldier walk reads at.
- **Leader**: one man per special forces squad, never a whole squad of them.
  The raised hand is his order beat, so it shows while a squad order goes out.
- **Bomber**: frames 1 to 4 are his walk with the vest in view, which is the
  warning the player gets. Hold on frame 5 for about a third of a second when
  he is in reach of his target, then play the burst on his ground point.
- **Detonation**: play frames 0, 1, 2 once at 14 fps, on the bomber's ground
  point. Do not loop it and do not leave it on the screen.
- **Scorch**: drop `art/special/bomber_scorch.png` on the ground layer at the
  blast point, centred (`CFArtHooks.SCORCH_ANCHOR`), and keep it for the rest
  of the match. It goes under actors and under the wounded decals.
- **Icons**: one 32x32 icon under the squad name on the picker card, from
  `CFArtHooks.squad_picker_icon(squad_id)`. A squad with no icon keeps the plain
  plate, so never draw a placeholder.

## Hooks

`data/cf_art_hooks.gd`:

- `SPECIAL_SQUADS_ART` names the seven sheets, `SPECIAL_SQUADS_CELL` gives the
  cell of each.
- `is_special_squad_art(id)`, `special_squad_paths(id)` and
  `load_special_squad_art(id)`: the view asks these and falls back to the
  regular actor sheets when the art is not on the branch.
- `SPECIAL_SQUADS_WALK_FIRST` (1) and `BOMBER_DETONATE_FRAME` (5): where the
  walk starts and the beat sits.
- `DETONATION_FPS` (14.0), `SCORCH_ANCHOR` (28, 20): the burst speed and where
  the mark centres.
- `squad_picker_icon(squad_id)` and `bomber_scorch_path()`.

`hook_report()` lists all seven, and `tests/run_cf_art_hooks_tests.gd` checks
each one: paths, loads, cells, anchors, the walk column, the beat, the clamping
past the end, and the icon mapping.

## Rebuild

```
python3 tools/art_cf_special_squads/gen_special.py
python3 tools/art_cf_special_squads/add_manifest.py
```

Both are seeded, so a run gives the same sheets. The generator writes the
contact sheets to `docs/art-previews/cfspecialsquads/`.
