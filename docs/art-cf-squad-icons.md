# Special squad icons (art-cf-squads)

Job from buffy-3, room 1643: one icon per special squad the game already has,
at card sizes, in the mission select night palette, plus a small badge so a
squad card can show which special type it is.

## What exists, and so what was drawn

The game has exactly two special squads. `data/special_squads.gd`
(`CFSpecialSquads.ids()`) returns:

- `special_forces`, 8 elite men, light kit, no launcher
- `suicide_bomber`, 3 men with a vest and a pistol

`data/squad_mix.gd` names the same bomber kind in `NO_MIX` as `suicide_bomber`
and `bomber`; it is one squad kind with two ids, not two squads. No other kind
has special rules, so no other icon exists. The five plain kinds (rifle,
assault, heavy, recon, at) are ordinary squads and are not in this set.

## Look

The mission select palette, so an icon sits beside that screen:

| name | hex | use |
| --- | --- | --- |
| soot | `#1a1714` | tile ground, keyline |
| plate | `#24201c` | tile face |
| bone | `#e2dccb` | rim, figure |
| muted | `#948f7e` | fuse, blade |
| amber | `#c9a25a` | corner cuts, accent |
| gold | `#d8b26a` | spare accent |

Each icon is a chamfered tile: soot body, plate face, a 2 px bone rim with a
soot keyline inside it, amber cuts on the four corners, and the figure in bone
with an amber accent. No text, no logos. Alpha is 0 or 255, hard, like the rest
of the CF runtime art.

- **special forces**: a helmeted bust. Dome helmet with a bone brim, a soot
  visor slit, an amber chevron on the crown, amber rank tabs on both shoulders
  and a dagger held across the chest.
- **suicide bomber**: a bust with a flat amber cap, a bone charge vest with
  three amber sticks, a fuse line up to a detonator and an amber spark.

## Files, `art/cfsquadicons/`

| file | size | use |
| --- | --- | --- |
| `icon_<id>_256.png` | 256 | master, big card or store shot |
| `icon_<id>_192.png` | 192 | large card |
| `icon_<id>_128.png` | 128 | panel header |
| `icon_<id>_96.png` | 96 | the squad card size |
| `badge_<id>_64.png` | 64 | card row badge |
| `badge_<id>_48.png` | 48 | card row badge, small |
| `badge_<id>_32.png` | 32 | inline chip in a type line |
| `badge_strip_256x64.png` | 256x64 | both badges side by side with a hairline divider, for a legend or a help row |

`<id>` is `special_forces` or `suicide_bomber`.

Every size is drawn from the same 256 unit drawing, supersampled 4x and then
hard thresholded, so the shapes stay crisp at 96 and 32. The outer 1 px ring of
every file is clear, so a tile dropped on a card shows no cut edge.

Manifest entries: 15 rows in `art/manifest.json` (`cfsquadicon_<id>_<size>`,
`cfsquadbadge_<id>_<size>`, `cfsquadbadge_strip_256x64`), with the summary
counts bumped to match. The set also has `cfsquadicons_manifest.json` in its own
folder, which repeats the palette, the sizes and the id list.

## Previews, `docs/art-previews/cfsquadicons/`

- `icons_96_on_panels.png`, `icons_128_on_panels.png`, `icons_192_on_panels.png`,
  `icons_256_on_panels.png`: both icons on the page colour, the panel colour and
  a light grey, so the rim and the figure can be judged on any card.
- `squad_card_rows.png`: two real squad card rows at 640x96, badge, name and a
  type line, to prove the 48 px badge reads next to text.
- `badges_and_strip.png`: every badge size and the strip.
- `icons_96_x4.png`: the 96 px icon at 4x, nearest, so the hard edges can be
  checked.

## Wiring

The icons are runtime art, so `CF.art_path` style lookups work through the
`ui_runtime` ids in `art/manifest.json`. Suggested use: the 96 px icon on the
squad card beside the squad name, the 48 px badge in a picker row, the 32 px
badge inline in a type line, and the 256 px icon in the loadout or store view.
Nothing in the game code was changed by this job.

## Checks

`tests/run_cf_squad_icons_tests.gd`, 172 checks, 0 failures:

- 15 files load at the right size as RGBA8
- hard alpha only, no soft pixels
- tile fills most of the frame and keeps a clear ground; the outer 1 px ring is
  clear on every file
- bone, amber and soot keyline present on every size; the amber accent stays a
  small share of the tile at 96 and below
- both kinds differ at 96 px and both carry a bone figure in the centre
- the strip is 256x64, holds both badges and has a divider
- `art/manifest.json` holds all 15 ids, and its `sheet_entries` and
  `ui_runtime` counts match the sheet list

Run: `godot --headless --path . -s tests/run_cf_squad_icons_tests.gd`
(use `--import` first in a fresh clone, or the art suites fail on missing
`.import` files).

## Final pass (2026-12-23)

The set is taken to final. Two changes to the drawing:

- **special forces** is one bust silhouette now: sloped shoulders, a helmet dome
  with an amber chevron, a bone brim that runs past the head and a narrow soot
  visor slit on the face. The old drawing had a floating brim and a neck block
  that read as a pedestal at 96, and a hairline dagger. The dagger is now point
  down on the chest: amber pommel, amber guard, a wide muted blade with a soot
  keyline.
- **suicide bomber** keeps its shape. The cap gained a band and a wider peak,
  and the fuse is drawn as a soot line under a muted line, so it still reads on
  the light panel.

The badges are their own drawing now, not a shrunken icon: no corner cuts, no
dagger and no fuse, and the head and shoulders are bigger in the tile, so the
helmet or the vest still reads at 32. `gen_squad_icons.py` has
`render_badge()` and a `detail` flag on both figures for this.

`tests/run_cf_squad_icons_tests.gd` is unchanged and still passes, 172 checks,
0 failures. Previews regenerated in `docs/art-previews/cfsquadicons/`.
