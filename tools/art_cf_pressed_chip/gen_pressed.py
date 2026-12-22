"""Counterfire civilian chip: the pressed sheet, shown while its panel is open.

Same size as the live chip, byte for byte the same layout and mark, so nothing
shifts when the chip is pressed: 119 x 40 at 1280 font 1.0 and 146 x 42 at 1080
font 1.3. The pressed state reads as held down: the plate warms toward amber and
darkens a step, the edge turns solid amber, and the label goes amber.

Colours come from the chip in art/cfcivchipbar (35b9f99). The delta against the
normal live chip is printed and put in the manifest.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfcivpressedchip")
LIVE = os.path.join(ROOT, "art", "cfcivchipbar")
MARKS = os.path.join(ROOT, "art", "cfcivilhud")
TMP = os.path.join(HERE, "tmp_pressed")
FONT = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

# Normal chip, from gen_chip_bar.py.
CHIP_FILL = (16, 18, 15, 219)
CHIP_EDGE = (110, 107, 87, 150)
TEXT = (226, 220, 203)
# Pressed chip.
PRESS_FILL = (34, 30, 22, 240)
PRESS_EDGE = (201, 162, 90, 255)
PRESS_TEXT = (201, 162, 90)

TOP_BAR = (9, 13, 17, 245)
AMBER_LINE = (217, 158, 82, 140)
AMBER = (201, 162, 90)
BTN_FILL = (23, 31, 38, 247)
BTN_EDGE = (168, 161, 133, 217)
OBJECTIVE = "MISSION  \u00b7  CLEAR THE BLOCK  \u00b7  HOSTILES 12  \u00b7  03:45"


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    return P.read_png(path)


def frame(w, h, fill, edge):
    px = P.new(w, h)
    P.fill_rect(px, w, h, 0, 0, w, h, edge)
    P.fill_rect(px, w, h, 1, 1, w - 2, h - 2, fill)
    return px


def size_for(S):
    pad_l = int(round(10 * S))
    gap = int(round(6 * S))
    size = int(round(15 * S))
    pad_v = int(round(4 * S))
    h = 32 + 2 * pad_v
    return pad_l, gap, size, h


def chip(pressed, S, tag):
    pad_l, gap, size, h = size_for(S)
    label = "CIVILIANS 6"
    tw, th, tpx = text_png(label, FONT, size, PRESS_TEXT if pressed else TEXT,
                           "chip_%s_%d" % (tag, int(S * 100)))
    mw, mh, mpx = P.read_png(os.path.join(MARKS, "civilian_32.png"))
    w = pad_l + mw + gap + tw + pad_l
    if pressed:
        px = frame(w, h, PRESS_FILL, PRESS_EDGE)
        # A 1 px inner amber hint on the top edge, so the chip reads as held.
        P.fill_rect(px, w, h, 1, 1, w - 2, 1, (120, 96, 52, 255))
    else:
        px = frame(w, h, CHIP_FILL, CHIP_EDGE)
    P.over(px, w, h, mpx, mw, mh, pad_l, (h - mh) // 2)
    P.over(px, w, h, tpx, tw, th, pad_l + mw + gap, (h - th) // 2)
    return w, h, px


def hud_row(w, pressed, S, chip_px, chip_w, chip_h):
    h = int(round(w * 9.0 / 16.0))
    img = P.new(w, h, (30, 34, 30, 255))
    P.fill_rect(img, w, h, 0, 0, w, 50, TOP_BAR)
    P.fill_rect(img, w, h, 0, 50, w, 1, AMBER_LINE)
    P.fill_rect(img, w, h, 8, 7, 36, 36, (26, 31, 36, 255))
    P.fill_rect(img, w, h, 12, 20, 8, 8, AMBER + (255,))
    tw, th, tpx = text_png("COUNTERFIRE", FONT_BOLD, int(round(24 * S)), AMBER, "title_%d" % int(S * 100))
    P.over(img, w, h, tpx, tw, th, 48, 10)
    obj_x = 178.0
    obj_w = w - 212.0 - obj_x
    fsz = 16 if obj_w >= 430.0 else 13
    ow, oh, opx = text_png(OBJECTIVE, FONT, int(round(fsz * S)), TEXT, "obj_%d" % int(S * 100))
    P.over(img, w, h, opx, ow, oh, int(obj_x), 14)
    for rect, label in (((w - 196.0, 3.0, 90.0, 44.0), "MAP"), ((w - 100.0, 3.0, 92.0, 44.0), "MENU")):
        bw, bh = int(rect[2]), int(rect[3])
        bpx = frame(bw, bh, BTN_FILL, BTN_EDGE)
        P.over(img, w, h, bpx, bw, bh, int(rect[0]), int(rect[1]))
        lw, lh, lpx = text_png(label, FONT_BOLD, 17, TEXT, "btn_%s_%d" % (label, int(S * 100)))
        P.over(img, w, h, lpx, lw, lh, int(rect[0]) + (int(rect[2]) - lw) // 2, int(rect[1]) + (int(rect[3]) - lh) // 2)
    chip_x = int(w - 196.0 - 12 - chip_w)
    P.over(img, w, h, chip_px, chip_w, chip_h, chip_x, (50 - chip_h) // 2)
    return img, chip_x


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    runs = []
    made = []
    for w, S in ((1280, 1.0), (1080, 1.3)):
        nw, nh, npx = chip(False, S, "live")
        pw, ph, ppx = chip(True, S, "pressed")
        lw_, lh_, lpx_ = P.read_png(os.path.join(LIVE, "civchip_live_%d.png" % w))
        same = (nw, nh) == (pw, ph) == (lw_, lh_)
        name = "civchip_pressed_%d.png" % w
        P.write_png(os.path.join(OUT, name), pw, ph, ppx)
        made.append(name)
        bar, cx = hud_row(w, True, S, ppx, pw, ph)
        bn = "civbar_pressed_%d.png" % w
        P.write_png(os.path.join(OUT, bn), w, int(round(w * 9.0 / 16.0)), bar)
        made.append(bn)
        # Normal next to pressed at 1:1 on the top bar colour.
        cmp_w = nw + pw + 36
        cmp_h = max(nh, ph) + 20
        cmp_img = P.new(cmp_w, cmp_h, TOP_BAR[:3] + (255,))
        P.over(cmp_img, cmp_w, cmp_h, npx, nw, nh, 12, 10)
        P.over(cmp_img, cmp_w, cmp_h, ppx, pw, ph, 12 + nw + 12, 10)
        cn = "civchip_normal_vs_pressed_%d.png" % w
        P.write_png(os.path.join(OUT, cn), cmp_w, cmp_h, cmp_img)
        made.append(cn)
        runs.append({
            "canvas": w, "font_scale": S, "chip_w": pw, "chip_h": ph,
            "same_size_as_live": same, "chip_x": cx, "chip_y": (50 - ph) // 2,
            "normal": {"fill": list(CHIP_FILL), "edge": list(CHIP_EDGE), "text": list(TEXT)},
            "pressed": {"fill": list(PRESS_FILL), "edge": list(PRESS_EDGE), "text": list(PRESS_TEXT)},
            "delta": {
                "fill_rgba": [PRESS_FILL[i] - CHIP_FILL[i] for i in range(4)],
                "edge_rgba": [PRESS_EDGE[i] - CHIP_EDGE[i] for i in range(4)],
                "text_rgb": [PRESS_TEXT[i] - TEXT[i] for i in range(3)],
                "fill_rgb_hex": ["#%02x%02x%02x" % PRESS_FILL[:3], "#%02x%02x%02x" % CHIP_FILL[:3]],
                "edge": ["#c9a25a full alpha", "#6e6b57 at alpha 150"],
            },
        })
    with open(os.path.join(OUT, "cfcivpressedchip_manifest.json"), "w") as f:
        json.dump({"base": "35b9f99", "note": "Pressed looks of the top bar civilian chip while its panel is open. Same width and height as the live chip at both canvases, so nothing in the bar moves. Mark unchanged.",
                   "runs": runs, "files": made}, f, indent=1)
    for r in runs:
        print("%d S=%.1f chip %dx%d same size as live: %s  x=%d y=%d" % (
            r["canvas"], r["font_scale"], r["chip_w"], r["chip_h"], r["same_size_as_live"], r["chip_x"], r["chip_y"]))
        print("   delta fill RGBA %s, edge RGBA %s, text RGB %s" % (
            r["delta"]["fill_rgba"], r["delta"]["edge_rgba"], r["delta"]["text_rgb"]))
    print("wrote:", ", ".join(made))


if __name__ == "__main__":
    main()
