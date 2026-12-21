# Counterfire menu art

Art only. Nothing here is wired into a scene yet. Order: room msg 823, slot 2.

## What is here

`art/cfmenu/`

| file | size | use |
|---|---|---|
| `menu_bg_1080x2400.png` | 1080x2400 | phone menu background |
| `menu_bg_1220x686.png` | 1220x686 | landscape menu background |
| `mission_card_480x270.png` | 480x270 | mission card frame with a clear picture window |
| `mission_card_locked_480x270.png` | 480x270 | the locked card |
| `cfmenu_manifest.json` | - | files, mark space, card geometry, alpha check |
| `previews/` | - | cards on light and dark, menu sheets, a filled card |

## Mark space

- Phone: the top third (0 to 800 px on 1080x2400) is plain. A short amber
  hairline sits at y 804 under it.
- Landscape: the left third (0 to 400 px on 1220x686) is plain, with a short
  amber rule at x 85.

Plant silhouettes are low contrast on purpose. They start at 46% of the height
on the phone and at 34% of the width on landscape, so the mark never fights them.

## Mission card

- The picture window is transparent: 10 px in from each side and the top, and
  62 px up from the bottom. Put a thumbnail behind the frame.
- The title strip is the bottom 52 px. It is opaque, with an amber rule above it,
  a title bar guide from x 18 to 62% of the width, and a rank tick at the right.
- The locked card mutes the rule and the title bar, lays flat dark hatch bars
  across the window, and puts a padlock in the middle. The thumbnail still shows
  between the bars.

## Rules kept

- Alpha is 0 or 255 only, checked per file in the manifest.
- No text is baked in. The previews put a stand-in mark block and a stand-in
  thumbnail in place; those are not game assets.

## Rebuild

    python3 tools/art_cf_menu/gen_cfmenu.py
    python3 tools/art_cf_menu/make_manifest.py
