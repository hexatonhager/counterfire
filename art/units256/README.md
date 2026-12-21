# Units 256 (sharp pass)

Four unit frames redrawn in the sharp, Firefight-like look: hard edges, flat
colour bands, no blur halo. Every pixel is alpha 0 or 255, except one flat cast
shadow at alpha 70.

Built by `tools/art_cf_units/build_units.py` (no image library needed, it writes
the PNGs itself). Run it from the repo root:

    python3 tools/art_cf_units/build_units.py

## Frames

| file | actor | stance |
| --- | --- | --- |
| `usa_rifleman_stand.png` | usa_rifleman | stand |
| `usa_rifleman_prone.png` | usa_rifleman | prone |
| `usa_squad_leader_stand.png` | usa_squad_leader | stand |
| `usa_team_leader_stand.png` | usa_team_leader | stand |

- 256 x 256 px, anchor (128, 128): the ground point under the torso centre, the
  same anchor as the 96 px library cells, so a frame drops into the same node
  with a scale of 2/3.
- Facing N (rifle to the top of the frame). The 96 px library uses 8 direction
  rows; these are the N pose of each.
- Names match the library actor and stance, so the game can point at
  `art/units256/<actor>_<stance>.png` where it now reads the library cell.
- Palette: olive fatigues `#5c6346` with `#727a56` light and `#3e442f` dark, tan
  plate `#b4a07e` (`#d0be9c` / `#86785c`), helmet `#6a714e` (`#8e966a` /
  `#3a3f2b`), boots `#24261f`, rifle `#22262b` (`#464d55`), outline `#121518`,
  faction patch `#8fae5a` (US Army accent).

## Previews

`previews/units_sand.png` and `previews/units_panel.png` at 128 px cells on the
sand `#c4ad85` and the dark panel `#0d0f0d`; the `*_48px_*` files are the same
frames at phone-marker size, nearest-neighbour.

`units256_manifest.json` lists every frame with its actor, stance, facing, the
scale-out of the current cell and the palette.
