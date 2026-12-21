# Counterfire damage feedback

Art only. Nothing here is wired into a scene yet. Order: room msg 819, slot 2.

## What is here

`art/damage/`

| file | size | use |
|---|---|---|
| `arc_front_512.png`, `arc_front_256.png` | 512x512, 256x256 | damage from the top of the screen |
| `arc_back_512.png`, `arc_back_256.png` | 512x512, 256x256 | damage from the bottom |
| `arc_left_512.png`, `arc_left_256.png` | 512x512, 256x256 | damage from the left |
| `arc_right_512.png`, `arc_right_256.png` | 512x512, 256x256 | damage from the right |
| `low_health_frame_1080x2400.png` | 1080x2400 | the low health edge frame |
| `hitmarker_64.png`, `hitmarker_32.png` | 64, 32 | hit marker cross for the crosshair |
| `damage_manifest.json` | - | file list, meanings, band sizes, alpha check per file |
| `previews/` | - | arcs on a sky and a dark wall, the 1220 px HUD scene, the frame on both |

## Rules kept

- Alpha is 0 or 255 only. Every file is checked, and the alpha values are in the
  manifest. No soft edge, no glow, no fade.
- Each arc is a 47 px band: 4 px dark keyline, 34 px red, 6 px bone hot line,
  3 px dark keyline. The dark keyline is what keeps the red readable on a bright
  sky, and the bone line keeps it readable on a dark wall.
- Each arc covers 60 degrees and sits 22 px in from its edge at the apex, so the
  four arcs leave a clear gap at each corner and read as four separate hits.
- The low health frame is four flat bands and four bone corner braces. No glow.
- The hit marker has a clear middle so it does not hide the target.

## Previews

`previews/arcs_with_hud_1220x686.png` places all four arcs, the hit marker and the
frame at 1220 px wide. The HUD blocks in it are a stand-in drawn by the tool for
composition only. They are not game assets.

## Rebuild

    python3 tools/art_cf_damage/gen_damage.py
    python3 tools/art_cf_damage/make_manifest.py

`gen_damage.py` writes every PNG straight, with no PIL and no ImageMagick.
