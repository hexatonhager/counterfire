"""Counterfire civilian detail panel: the real sheet behind the chip panel.

The drawn fallback (39e2296) is a flat plate with text on it. This ships the
plate as art: dark panel, 1 px amber keyline, an amber rule under the title, a
hairline between the four rows, a label area and a number area per row, and a
muted tick where the number column starts. The code keeps drawing the labels
and the live numbers on top, inside the repaint rect reported for each number.

Panel size comes from data/civ_detail.gd, unchanged: 300 x 162 at font 1.0 and
360 x 202 at 1.3. Same look as the chip (COL_PANEL_SOFT, amber keyline, muted
labels, BONE numbers).
"""
import json
import os

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfcivdetailpanel")

PLATE = (13, 18, 23)          # #0d1217, over the battle
PLATE_DEEP = (9, 12, 16)      # title strip, a touch darker
AMBER = (201, 162, 90)        # CFTheme.COL_AMBER
AMBER_DIM = (119, 96, 47)     # AMBER at 0.62 over the plate
BONE = (242, 235, 214)        # CFTheme.COL_TEXT
MUTED = (148, 143, 126)       # CFTheme.COL_MUTED
HAIRLINE = (38, 44, 48)       # row divider
TICK = (110, 90, 50)          # number column tick

# data/civ_detail.gd
CASES = [
    {"tag": "font100", "S": 1.0, "w": 300, "pad": 14, "title_h": 30, "row_h": 26, "row_px": 14, "num_w": 60},
    {"tag": "font130", "S": 1.3, "w": 360, "pad": 18, "title_h": 38, "row_h": 32, "row_px": 18, "num_w": 76},
]
# The panel size follows the font scale only, not the canvas width, so the same
# plate serves 1280x720 and 1080x608. One preview per canvas and font.
CANVASES = [(1280, 720), (1080, 608)]

ROWS = 4


def build(case):
    pad, th, rh, num_w = case["pad"], case["title_h"], case["row_h"], case["num_w"]
    w = case["w"]
    h = pad * 2 + th + rh * ROWS
    px = P.new(w, h)
    P.fill_rect(px, w, h, 0, 0, w, h, PLATE + (248,))
    # Title strip, a touch darker, down to the amber title rule.
    P.fill_rect(px, w, h, 1, 1, w - 2, pad + th - 1, PLATE_DEEP + (255,))
    # 1 px amber keyline.
    P.fill_rect(px, w, h, 0, 0, w, 1, AMBER + (210,))
    P.fill_rect(px, w, h, 0, h - 1, w, 1, AMBER + (210,))
    P.fill_rect(px, w, h, 0, 0, 1, h, AMBER + (210,))
    P.fill_rect(px, w, h, w - 1, 0, 1, h, AMBER + (210,))
    # Amber title rule.
    ty = pad + th - 1
    P.fill_rect(px, w, h, pad, ty, w - 2 * pad, 1, AMBER_DIM + (255,))
    # Short amber tab on the left of the rule, so the title reads as a header.
    P.fill_rect(px, w, h, pad, ty - 1, max(12, int(round(26 * case["S"]))), 2, AMBER + (255,))
    # Rows: label area, tick, number area, and a hairline under each row but the
    # last one.
    row_x = pad
    row_w = w - 2 * pad
    top = pad + th
    rects = []
    for i in range(ROWS):
        y = top + rh * i
        num_x = row_x + row_w - num_w
        if i > 0:
            P.fill_rect(px, w, h, row_x, y, row_w, 1, HAIRLINE + (255,))
        # Number column tick, 1 px wide and 60% of the row tall.
        tick_h = max(8, int(round(rh * 0.56)))
        P.fill_rect(px, w, h, num_x - max(6, int(round(9 * case["S"]))), y + (rh - tick_h) // 2, 1, tick_h, TICK + (255,))
        rects.append({
            "row": i + 1,
            "label_area": [row_x, y + 1, num_x - row_x - max(8, int(round(11 * case["S"]))), rh - 1],
            "number_area": [num_x, y + 1, num_w, rh - 1],
            "number_repaint": [num_x, y + 1, num_w, rh - 1],
        })
    name = "civdetail_%s.png" % case["tag"]
    P.write_png(os.path.join(OUT, name), w, h, px)
    return name, w, h, rects


def preview(case, name, w, h, gw, gh):
    """The panel over a stand-in battle HUD: top bar 50, map field, chip."""
    img = P.new(gw, gh, (26, 30, 26, 255))
    P.fill_rect(img, gw, gh, 0, 0, gw, 50, (9, 13, 17, 255))
    P.fill_rect(img, gw, gh, 0, 50, gw, 1, AMBER_DIM + (140,))
    for x in range(0, gw, 40):
        P.fill_rect(img, gw, gh, x, 51, 1, gh - 51, (33, 38, 33, 255))
    for y in range(51, gh, 40):
        P.fill_rect(img, gw, gh, 0, y, gw, 1, (33, 38, 33, 255))
    # Chip stand-in at the right of the top bar, 119 wide, 40 tall, with the MAP
    # button to its right as on the real bar.
    chip_x = gw - 196 - 12 - 119
    P.fill_rect(img, gw, gh, chip_x, 5, 119, 40, (16, 20, 16, 220))
    P.fill_rect(img, gw, gh, chip_x, 5, 119, 1, MUTED + (160,))
    # Panel under the chip, right edges aligned, 8 below.
    pxx = chip_x + 119 - w
    pyy = 5 + 40 + 8
    _, _, ppx = P.read_png(os.path.join(OUT, name))
    P.fill_rect(img, gw, gh, pxx + 3, pyy + 4, w, h, (0, 0, 0, 87))
    P.over(img, gw, gh, ppx, w, h, pxx, pyy)
    out = "preview_%s_on_%d.png" % (case["tag"], gw)
    P.write_png(os.path.join(OUT, out), gw, gh, img)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    runs = []
    made = []
    for case in CASES:
        name, w, h, rects = build(case)
        made.append(name)
        for gw, gh in CANVASES:
            made.append(preview(case, name, w, h, gw, gh))
        runs.append({"tag": case["tag"], "file": name, "panel_w": w, "panel_h": h,
                     "pad": case["pad"], "title_h": case["title_h"], "row_h": case["row_h"],
                     "row_px": case["row_px"], "number_w": case["num_w"],
                     "rows": rects})
    with open(os.path.join(OUT, "cfcivdetailpanel_manifest.json"), "w") as f:
        json.dump({"base": "39e2296", "colors": {
            "plate": "#0d1217", "title_strip": "#090c10", "keyline": "#c9a25a",
            "title_rule": "#77602f with a #c9a25a tab", "hairline": "#262c30",
            "number_tick": "#6e5a32"},
            "note": "Panel size and row geometry come from data/civ_detail.gd. Draw the labels in the label area and the live number right aligned in the number repaint rect; nothing else on the plate moves.",
            "runs": runs, "files": made}, f, indent=1)
    for r in runs:
        print("%-14s panel %dx%d pad %d title %d row %d (text %d) number col %d" % (
            r["tag"], r["panel_w"], r["panel_h"], r["pad"], r["title_h"], r["row_h"], r["row_px"], r["number_w"]))
        for row in r["rows"]:
            print("   row %d  label %s  number %s" % (row["row"], row["label_area"], row["number_repaint"]))
    print("wrote:", ", ".join(made))


if __name__ == "__main__":
    main()
