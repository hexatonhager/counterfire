"""Counterfire civilian count chip placed in the real top bar: stills and bar rows.

Builds the chip and a mock of the real top bar from the numbers in
ui/game_ui.gd (_draw_hud) and ui/cf_theme.gd, at 1280 font 1.0 and at 1080
font 1.3, and prints the layout check.

Text is set with ImageMagick from the game's own Barlow TTFs, mark art is read
from the accepted civilian set, everything else is drawn here.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfcivchipbar")
MARKS = os.path.join(ROOT, "art", "cfcivilhud")
PREV = os.path.join(OUT, "previews")
TMP = os.path.join(HERE, "tmp_hud")
FONT = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

# Palette from ui/cf_theme.gd and _draw_hud / _draw_hud_button.
TOP_BAR = (9, 13, 17, 245)
AMBER_LINE = (217, 158, 82, 140)
AMBER = (201, 162, 90)
TEXT = (226, 220, 203)
# Chip plate: COL_PANEL_SOFT over the top bar, edge COL_BORDER.
CHIP_FILL = (16, 18, 15, 219)
CHIP_EDGE = (110, 107, 87, 150)
CHIP_EDGE_LOST = (201, 106, 92, 255)
LOST_TEXT = (201, 106, 92)
ZERO_TEXT = (148, 143, 126)
BTN_FILL = (23, 31, 38, 247)
BTN_EDGE = (168, 161, 133, 217)

OBJECTIVE = "MISSION  \u00b7  CLEAR THE BLOCK  \u00b7  HOSTILES 12  \u00b7  03:45"
LONGEST = "ATTACK  \u00b7  CAPTURE  \u00b7  02:30  \u00b7  OBJECTIVES 1/3"


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    hexc = "#%02x%02x%02x" % color
    subprocess.run(["convert", "-background", "none", "-fill", hexc, "-font", font,
                    "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    w, h, px = P.read_png(path)
    return w, h, px


def solid(w, h, rgba):
    px = P.new(w, h)
    P.fill_rect(px, w, h, 0, 0, w, h, rgba)
    return w, h, px


def frame(w, h, fill, edge, edge_px=1):
    iw, ih, px = solid(w, h, edge)
    fw, fh, fpx = solid(w - 2 * edge_px, h - 2 * edge_px, fill)
    P.over(px, w, h, fpx, fw, fh, edge_px, edge_px)
    return w, h, px


def ratio(a, b):
    def lum(c):
        def ch(v):
            v = v / 255.0
            return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
        return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def chip(state, scale):
    """Chip stills. scale 1.0 is the 1280 row, 1.3 the 1080 row."""
    S = 1.3 if scale > 1.1 else 1.0
    pad_l = int(round(10 * S))
    pad_r = int(round(10 * S))
    gap = int(round(6 * S))
    size = int(round(15 * S))
    pad_v = int(round(4 * S))
    h = 32 + 2 * pad_v
    label = {"live": "CIVILIANS 6", "lost": "CIVILIANS 5", "zero": "CIVILIANS 0"}[state]
    color = TEXT if state == "live" else (LOST_TEXT if state == "lost" else ZERO_TEXT)
    tw, th, tpx = text_png(label, FONT, size, color, "chip_%s_%d" % (state, int(S * 100)))
    mark_name = "civilian_lost_32.png" if state == "lost" else "civilian_32.png"
    mw, mh, mpx = P.read_png(os.path.join(MARKS, mark_name))
    w = pad_l + mw + gap + tw + pad_r
    edge = CHIP_EDGE_LOST if state == "lost" else CHIP_EDGE
    cw, chh, cpx = frame(w, h, CHIP_FILL, edge)
    P.over(cpx, w, h, mpx, mw, mh, pad_l, (h - mh) // 2)
    P.over(cpx, w, h, tpx, tw, th, pad_l + mw + gap, (h - th) // 2)
    return w, h, cpx


def hud_row(w, h, scale, state, objective=OBJECTIVE):
    """The real top bar from _draw_hud, with the chip in it."""
    S = scale
    top_h = 50
    img = P.new(w, h, (30, 34, 30, 255))
    P.fill_rect(img, w, h, 0, 0, w, top_h, TOP_BAR)
    P.fill_rect(img, w, h, 0, top_h, w, 1, AMBER_LINE)
    # Emblem slot and title.
    P.fill_rect(img, w, h, 8, 7, 36, 36, (26, 31, 36, 255))
    P.fill_rect(img, w, h, 12, 20, 8, 8, AMBER + (255,))
    tw, th, tpx = text_png("COUNTERFIRE", FONT_BOLD, int(round(24 * S)), AMBER, "title_%d" % int(S * 100))
    P.over(img, w, h, tpx, tw, th, 48, 10)
    # Objective line, at the font _draw_hud picks.
    obj_x = 178.0
    obj_w = w - 212.0 - obj_x
    fsz = 16 if obj_w >= 430.0 else 13
    ow, oh, opx = text_png(objective, FONT, int(round(fsz * S)), TEXT,
                           "obj_%d_%d" % (int(S * 100), len(objective)))
    P.over(img, w, h, opx, ow, oh, int(obj_x), 14)
    # MAP and MENU, the real rects.
    for rect, label in (((w - 196.0, 3.0, 90.0, 44.0), "MAP"), ((w - 100.0, 3.0, 92.0, 44.0), "MENU")):
        bw, bh, bpx = frame(int(rect[2]), int(rect[3]), BTN_FILL, BTN_EDGE)
        P.over(img, w, h, bpx, bw, bh, int(rect[0]), int(rect[1]))
        lw, lh, lpx = text_png(label, FONT_BOLD, 17, TEXT, "btn_" + label + "_%d" % int(S * 100))
        P.over(img, w, h, lpx, lw, lh, int(rect[0]) + (int(rect[2]) - lw) // 2,
               int(rect[1]) + (int(rect[3]) - lh) // 2)
    cw, chh, cpx = chip(state, S)
    map_x = w - 196.0
    chip_x = int(map_x - 12 - cw)
    chip_y = (top_h - chh) // 2
    P.over(img, w, h, cpx, cw, chh, chip_x, chip_y)
    check = {
        "width": w, "scale": S, "state": state,
        "objective_end": int(obj_x) + ow,
        "chip_x": chip_x, "chip_w": cw, "chip_h": chh, "chip_y": chip_y,
        "map_x": int(map_x),
        "clear_objective": chip_x - (int(obj_x) + ow),
        "clear_map": int(map_x) - (chip_x + cw),
    }
    return img, check


def main():
    os.makedirs(PREV, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    rows = []
    for state in ("live", "lost", "zero"):
        for S in (1.0, 1.3):
            w, h, px = chip(state, S)
            tag = "%s_%d" % (state, int(S * 100))
            P.write_png(os.path.join(OUT, "civchip_%s_%d.png" % (state, 1280 if S < 1.1 else 1080)), w, h, px)
            rows.append((w, h, px, "chip %s" % tag))

    checks = []
    for scale, w in ((1.0, 1280), (1.3, 1080)):
        h = int(round(w * 9.0 / 16.0))
        for state in ("live", "lost", "zero"):
            img, check = hud_row(w, h, scale, state)
            checks.append(check)
            P.write_png(os.path.join(OUT, "civbar_%s_%d.png" % (state, w)), w, h, img)
        # worst case objective for that width
        img, check = hud_row(w, h, scale, "live", LONGEST)
        checks.append(check)
        P.write_png(os.path.join(OUT, "civbar_longest_%d.png" % w), w, h, img)

    # Sheet: the six chip stills at 1:1 over the top bar colour.
    cw = max(c[0] for c in rows) + 24
    ch = sum(c[1] + 10 for c in rows) + 10
    sheet = P.new(cw, ch, (9, 13, 17, 255))
    y = 10
    for w, h, px, label in rows:
        P.over(sheet, cw, ch, px, w, h, 12, y)
        y += h + 10
    P.write_png(os.path.join(OUT, "civchip_sizes_1to1.png"), cw, ch, sheet)

    with open(os.path.join(OUT, "cfcivchipbar_manifest.json"), "w") as f:
        json.dump({"base": "e5e8f6f", "checks": checks,
                   "contrast": {"live": round(ratio(TEXT, TOP_BAR[:3]), 2),
                                "lost": round(ratio(LOST_TEXT, TOP_BAR[:3]), 2),
                                "zero": round(ratio(ZERO_TEXT, TOP_BAR[:3]), 2)},
                   "bar": list(TOP_BAR[:3]),
                   "note": "marks read from art/cfcivilhud on base e5e8f6f"},
                  f, indent=1)
    print("check")
    for c in checks:
        print("w=%4d S=%.1f %-8s obj_end=%4d chip=%4d..%4d h=%d y=%d map=%4d  clear_obj=%4d clear_map=%4d"
              % (c["width"], c["scale"], c["state"], c["objective_end"], c["chip_x"],
                 c["chip_x"] + c["chip_w"], c["chip_h"], c["chip_y"], c["map_x"],
                 c["clear_objective"], c["clear_map"]))
    print("contrast: text %.2f, lost %.2f, muted zero %.2f on top bar %s"
          % (ratio(TEXT, TOP_BAR[:3]), ratio(LOST_TEXT, TOP_BAR[:3]), ratio(ZERO_TEXT, TOP_BAR[:3]), TOP_BAR[:3]))
    bad = [c for c in checks if c["clear_objective"] < 12 or c["clear_map"] < 8]
    print("failures:", "none" if not bad else bad)


if __name__ == "__main__":
    main()
