# Counterfire debrief art

Art only. Nothing here is wired into a scene yet. Order: room msg 819, slot 1.

## What is here

`art/debrief/`

| file | size | use |
|---|---|---|
| `banner_victory_512x256.png`, `banner_victory_256x128.png` | 512x256, 256x128 | win banner on the result card |
| `banner_defeat_512x256.png`, `banner_defeat_256x128.png` | 512x256, 256x128 | loss banner on the result card |
| `rank_<name>_{256,96,48}.png` | 256, 96, 48 | rank badge, name is bronze, silver, gold, platinum, elite |
| `stat_{kills,accuracy,objectives,time}_{96,48}.png` | 96, 48 | stat row icons |
| `debrief_manifest.json` | - | file list, colour meanings, shapes, alpha check per file |
| `previews/` | - | the same art on a light sheet (#EEF1F4) and a dark sheet (#14160F) |

## Rules kept

- Alpha is 0 or 255 only. Every file is checked, and the alpha values are in the
  manifest. No soft edges, no glow.
- One meaning per colour: amber win, red loss, bronze/silver/gold/platinum/elite
  for ranks 1 to 5, bone for a stat.
- Banners keep the right side clear from 42% of the width, so a result word and a
  score fit there without a background change. The medallion sits at 22%.
- Rank shapes tell the ranks apart without colour: 1, 2 and 3 chevrons, then a
  star, then a star and two side bars.
- Every icon reads on a light sky and a dark wall, because each shape has a dark
  rim and the fill is light or saturated.

## Rebuild

    python3 tools/art_cf_debrief/gen_debrief.py
    python3 tools/art_cf_debrief/make_manifest.py

`gen_debrief.py` writes the PNGs straight, with no PIL and no ImageMagick. Previews
use ImageMagick montage on the two sheet colours.
