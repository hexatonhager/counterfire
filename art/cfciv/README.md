# Counterfire civilian, bomber and special forces markers

Job from buffy-3 msg 1043, slot 2, off Counterfire main 70e240a. Art only: no
gameplay file is touched, and no code loads these yet.

## What is here
`art/cfciv`, one flat disc per mark so it reads over any ground:

| file | what it is |
| --- | --- |
| `marker_civilian_{32,64}.png` | cream disc, dark head and shoulders. A civilian. |
| `marker_bomber_veiled_{32,64}.png` | byte for byte the same file as `marker_civilian` (same md5). Use it before the bomber is revealed, so nothing on screen tells them apart. |
| `marker_bomber_revealed_{32,64}.png` | INS red disc, dark bomb with a lit fuse. Use it after the reveal. |
| `marker_special_{32,64}.png` | US teal disc, dark 5 point star. Special forces squad. |
| `icon_civ_dead_{32,64}.png` | the civilian mark with a red slash. HUD counter for civilians lost. |
| `card_civilians_lost_1080x1920.png` | loss card background, 16:9 phone. |
| `card_civilians_lost_1080x2340.png` | loss card background, tall phone. |

## Grid and colours
- Markers are drawn on a 32 unit grid. 32 is the grid itself, 64 is the same
  drawing at 2x with the detail that only fits there. Nothing is a downscale.
- Alpha is 0 or 255 in every marker file: `soft_px` is 0 for all 10.
- Minimum stroke is 6 px at 32 (the disc ring and the figure) and 2 px for the
  card rules. Measured per file in `cfciv_manifest.json`.
- Colours from `ui/cf_theme.gd`: bg `#0c0e0d`, panel `#1b1d18`, line `#3a3c33`,
  cream `#e2dccb`, amber `#c9a25a`, muted `#948f7e`, US `#7e9da6`, INS `#b3644f`.
- Cream on the dark map ground reads 12.4:1 and over the olive ground sprite
  about 8:1. The 2 px ink ring keeps the disc off a busy background.

## Use on the map
- 32 for the tactical map and the phone HUD, 64 for a desktop map or a marking
  that is drawn bigger than 32 canvas px.
- Draw with the nearest filter and keep the size a whole number of canvas px,
  so the ink ring stays 2 px and the figure stays clear.
- The veiled bomber marker must be swapped for `marker_bomber_revealed` in the
  same frame the reveal rule fires (`data/special_squads.gd`: it fires, or the
  player comes inside 90 m). Swapping the whole texture keeps the two states
  honest; do not tint the civilian marker red.

## Loss card layout
Fractions of the image, the same on both aspects:
- `0 - 0.135 H`: title band, panel `#1b1d18`, empty for the heading.
- `0.135 - 0.138 H`: INS red rule.
- `0.08 - 0.92 W`, `0.205 - 0.615 H`: content panel, fill `#101210`, 3 px line,
  24 px corner. Text clear zone is 24 px inside that border.
- `0.500 W`, `0.735 H`, radius `0.105 W`: 3 px ring for the rank medal or a unit
  portrait.
- `0.865 - 1.0 H`: footer bar for one or two buttons.
Nothing is drawn in the title band or the footer, so text and buttons can sit
there at any phone aspect.

## Rebuild
    cd tools/art_cf_civ
    python3 gen_civ.py

Needs ImageMagick `convert` and `montage` for the sheets.
