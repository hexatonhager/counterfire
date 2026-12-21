# Counterfire end screen panels

Win and loss panels, same dark UI language as art/cfmenu: one colour plate on
the dark ground, with the game's own tint on top.

| file | size |
|---|---|
| win_panel_512x288.png | 512x288 |
| win_panel_256x144.png | 256x144 |
| loss_panel_512x288.png | 512x288 |
| loss_panel_256x144.png | 256x144 |

- One colour, bone #e8ece6, with a transparent interior, so the game tints the
  whole plate: amber #e0a030 for a win, red #c23b2e for a loss. The previews
  show both.
- Layout in 512x288 design units: frame ring 4 px r 18 with an inner guide
  hairline; header rule at y 96; score band y 112 to 196 left clear, marked
  with corner ticks; retry button outline 196 x 44 at y 226, centred, with a
  retry arc glyph and a label guide bar; emblem circle r 34 at (64, 56).
- Win emblem: star. Loss emblem: two down chevrons. No text is baked in.
- The 256x144 file is drawn from the same numbers, not scaled. Alpha is 0 or
  255 only, checked per file (manifest `checked`).
- `previews/` holds each panel on the dark ground, plain and tinted.
- `contact-sheet.png` shows plain and tinted for both panels.

Regenerate from the repo root: `python3 tools/art_cf_endscreen/gen_endscreen.py`
