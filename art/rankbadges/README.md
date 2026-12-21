# Counterfire rank badges

Bronze, silver and gold rank badges: a shield plate with one, two or three
chevrons. No text, true alpha (every pixel 0 or 255), hard edges.

Built by `tools/art_cf_markers/build_markers.py` together with the faction
markers. Run from the repo root:

    python3 tools/art_cf_markers/build_markers.py

| rank | plate | light | shade | chevrons |
| --- | --- | --- | --- | --- |
| bronze | `#b06a3a` | `#d18a54` | `#7a4522` | 1 |
| silver | `#c8d2dc` | `#eaf0f5` | `#8d98a3` | 2 |
| gold | `#e0a030` | `#f5c85e` | `#a06e1a` | 3 |

- Files: `badge_<rank>_{256,96,48}.png`. The 256 px badge is drawn at size; the
  96 and 48 px files are a nearest-neighbour take of it, so no soft pixels.
- `rankbadges_manifest.json` holds the colours, the chevron count per rank and
  the file names. Previews: `previews/badges_256_panel.png` and
  `badges_256_sand.png` (panel `#0d0f0d`, sand `#c4ad85`).
