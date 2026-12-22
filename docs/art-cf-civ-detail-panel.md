# Counterfire civilian detail panel sheet

The panel under the top bar chip (39e2296) was a flat plate. This ships the
plate as art with room for the four rows, the same look as the chip and the two
banners: dark plate, 1 px amber keyline, an amber rule under the title, a
hairline between rows, and a muted tick where the number column starts. The code
keeps drawing the title, the labels and the live numbers on top.

## Panel size

From data/civ_detail.gd, unchanged:

- Font 1.0: 300 x 162. Pad 14, title 30, row 26, row text 14, number column 60.
- Font 1.3: 360 x 202. Pad 18, title 38, row 32, row text 18, number column 76.

The size follows the font scale only, so the same plate serves 1280x720 and
1080x608. Previews for both canvases are in the folder.

## Repaint rects, font 1.0 (x, y, w, h)

| row | label area | number repaint |
|---|---|---|
| SAVED | 14, 45, 201, 25 | 226, 45, 60, 25 |
| LOST | 14, 71, 201, 25 | 226, 71, 60, 25 |
| ALLOWED | 14, 97, 201, 25 | 226, 97, 60, 25 |
| MISSION LIMIT | 14, 123, 201, 25 | 226, 123, 60, 25 |

## Repaint rects, font 1.3 (x, y, w, h)

| row | label area | number repaint |
|---|---|---|
| SAVED | 18, 57, 234, 31 | 266, 57, 76, 31 |
| LOST | 18, 89, 234, 31 | 266, 89, 76, 31 |
| ALLOWED | 18, 121, 234, 31 | 266, 121, 76, 31 |
| MISSION LIMIT | 18, 153, 234, 31 | 266, 153, 76, 31 |

Draw the label in the label area, left aligned, in COL_MUTED; draw the number
right aligned inside the number repaint rect, in COL_TEXT (COL_LOST when LOST
is above 0). Nothing else on the plate changes when the value changes, so the
repaint rect is the whole of what has to be redrawn.

## Files

    art/cfcivdetailpanel/civdetail_font100.png            300 x 162 plate
    art/cfcivdetailpanel/civdetail_font130.png            360 x 202 plate
    art/cfcivdetailpanel/preview_font100_on_1280.png      plate under the chip, 1280x720
    art/cfcivdetailpanel/preview_font130_on_1280.png
    art/cfcivdetailpanel/preview_font100_on_1080.png      plate under the chip, 1080x608
    art/cfcivdetailpanel/preview_font130_on_1080.png
    art/cfcivdetailpanel/cfcivdetailpanel_manifest.json   every rect above

## Build

    cd tools/art_cf_civ_detail_panel
    python3 gen_civdetail.py
