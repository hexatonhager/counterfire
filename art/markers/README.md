# Counterfire faction markers

One marker per faction in `art/manifest.json`, one accent colour each, no text.
Each faction also has its own silhouette shape and its own glyph, so a marker
still reads when the colour is lost or the screen is small.

Built by `tools/art_cf_markers/build_markers.py` (writes its own PNGs, no image
library needed). Run from the repo root:

    python3 tools/art_cf_markers/build_markers.py

| faction | colour | shape | glyph |
| --- | --- | --- | --- |
| us_army | `#8fae5a` | shield | five point star |
| us_navy_sf | `#4b9ab5` | circle | trident |
| philippine_army | `#6aa653` | hexagon | sun with eight rays |
| philippine_sf | `#3fa89d` | diamond | lightning bolt |
| un_peacekeepers | `#4b8fe0` | rounded square | globe |
| insurgent | `#c65b35` | triangle, point down | flame |
| militia | `#c99a3d` | pin, point down | crossed bars |

- Files: `marker_<faction>_{48,128,256}.png`. Each size is drawn at that size,
  not scaled from a bigger one, so the 48 px marker is clean.
- True alpha: every pixel is alpha 0 or 255. Flat accent fill with a thin light
  and shade rim, dark glyph `#141715`, outline `#121412`.
- No facing: markers sit upright on the map and in the roster.
- `markers_manifest.json` lists every faction with its colour, shape, glyph and
  files. Previews: `previews/markers_48_sand.png`, `markers_48_panel.png`,
  `markers_128_sand.png`, `markers_256_panel.png` (sand `#c4ad85`, panel
  `#0d0f0d`).
