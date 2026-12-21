# Props 256 (sharp map props)

Eight map props at 256 px in the same sharp look as `art/units256`: hard edges,
flat colour bands, no blur halo. Alpha is 0 or 255 everywhere, except one flat
cast shadow at alpha 70.

Built by `tools/art_cf_props/build_props.py` (writes its own PNGs, no image
library). Run from the repo root:

    python3 tools/art_cf_props/build_props.py

- Scale: 32 px per metre, same as the art library, so 256 px is 8 m.
- Anchor: (128, 128) for every prop, the middle of its footprint. Each entry in
  the manifest says what that point sits on.
- Facing: drawn top down, seen from straight above. Which way each prop points
  is in the manifest, `faces`.

| file | footprint | faces |
| --- | --- | --- |
| `sandbag_wall.png` | 6.1 x 2.8 m | long axis east-west, face to the south |
| `jersey_barrier.png` | 6.0 x 1.7 m | long axis east-west, ridge on top |
| `jersey_barrier_damaged.png` | 5.2 x 1.7 m | long axis east-west, broken east end |
| `oil_drum.png` | 2.9 x 2.9 m | upright, no facing |
| `oil_drum_damaged.png` | 2.9 x 2.9 m | upright, no facing, dent east, hole in the lid |
| `burnt_car_wreck.png` | 5.6 x 2.9 m | faces east, nose to the right |
| `camo_net_frame.png` | 5.5 x 4.6 m | square frame, no facing |
| `ammo_crates.png` | 5.5 x 4.4 m | stack, top crate square to the map |

Palette: sandbag `#a8946e` (`#c0ac84` / `#7d6c4e`), concrete `#9a978f`
(`#b5b2a8` / `#6e6b64`), drum olive `#6b6e4a` (`#84875d` / `#4b4d33`), rust
`#8a5434`, scorch `#2e2c28`, burnt car `#3a3835` (`#4e4b46` / `#262522`), net
`#4f5a3a` (`#3a432a`), crate olive `#4f5a3a` (`#64704a` / `#39422a`), steel
`#8d8a7a`, outline `#121412`.

`props256_manifest.json` lists every prop with its anchor note, footprint and
facing. Previews: `previews/props_128_sand.png`, `props_128_panel.png`,
`props_48_sand.png`, `props_48_panel.png` (sand `#c4ad85`, panel `#0d0f0d`).
