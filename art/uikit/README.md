# Counterfire UI kit

Flat, hard-edged control art in the game palette, with no text. Alpha is 0 or
255 on every file, so the shapes stay crisp when the game scales them.

Built by `tools/art_cf_uikit/build_uikit.py` (writes its own PNGs, no image
library). Run from the repo root:

    python3 tools/art_cf_uikit/build_uikit.py

## Panel frame (9-slice)

`panel_frame_96x96.png`, 96 x 96, slice margins **24 px on all four sides**
(`nine_slice_margins_px` in the manifest). The centre stretches. The four amber
corner ticks are inside the corner slices and the edge slices are flat, so a
stretch in the middle of a screen stays clean.

## Files

| element | files | states |
| --- | --- | --- |
| button | `button_<state>_192x64.png`, `button_<state>_96x32.png` | normal, hover, pressed, disabled |
| tab | `tab_<state>_128x48.png`, `tab_<state>_64x24.png` | active, inactive, hover |
| checkbox | `checkbox_<state>_48x48.png`, `checkbox_<state>_96x96.png` | on, off |
| slider | `slider_track_192x16.png`, `slider_track_96x8.png`, `slider_knob_48x48.png`, `slider_knob_24x24.png` | track has an amber run up to the middle so both sides show |
| scrollbar | `scrollbar_track_16x192.png`, `scrollbar_thumb_16x64.png` | vertical |

Every control carries an amber edge cue on one side (left for buttons, top for
tabs and thumbs) so the state reads on a phone.

## Palette

| name | hex |
| --- | --- |
| ground | `#0c0e0d` |
| fill | `#14160f` |
| fill hover | `#23251e` |
| fill pressed | `#101208` |
| border | `#726e5b` |
| border dim | `#38382e` |
| amber | `#c9a25a` |
| amber dark | `#77602f` |
| groove | `#0a0b09` |

Preview: `previews/uikit_strip_panel.png` shows every control together on the
panel ground. `uikit_manifest.json` lists every file with its size, the panel
slice margins, the palette and the states.
