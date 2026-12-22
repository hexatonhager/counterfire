# Civilian chip, pressed state

The chip is pressed while its panel is open. Same size as the live chip at both
canvases so nothing in the top bar moves:

| canvas | font | chip | x | y |
|---|---|---|---|---|
| 1280x720 | 1.0 | 119 x 40 | 953 | 5 |
| 1080x608 | 1.3 | 146 x 42 | 726 | 4 |

Colour delta against the live chip:

- Plate: #10120f at alpha 219 to #221e16 at alpha 240. Delta RGBA +18, +12, +7, +21.
- Edge: #6e6b57 at alpha 150 to #c9a25a at full alpha. Delta RGBA +91, +55, +3, +105.
- Label: #e2dccb to #c9a25a. Delta RGB -25, -58, -113.
- A 1 px #786034 hint on the inner top edge reads as held down. The civilian
  mark, its position and the label size are unchanged.

Files:

    art/cfcivpressedchip/civchip_pressed_1280.png
    art/cfcivpressedchip/civchip_pressed_1080.png
    art/cfcivpressedchip/civbar_pressed_1280.png      the chip in the real top bar
    art/cfcivpressedchip/civbar_pressed_1080.png
    art/cfcivpressedchip/civchip_normal_vs_pressed_1280.png   normal and pressed at 1:1
    art/cfcivpressedchip/civchip_normal_vs_pressed_1080.png
    art/cfcivpressedchip/cfcivpressedchip_manifest.json

Build: `cd tools/art_cf_pressed_chip && python3 gen_pressed.py`
