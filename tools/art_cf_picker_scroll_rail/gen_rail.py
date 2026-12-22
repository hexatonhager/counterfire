"""Counterfire picker scroll rail: ground, thumb and end caps.

The row list scrolls with a thin rail in the gap beside it (4 px wide, from the
first visible card's top to the last one's bottom). The thumb is amber and is
never shorter than 24 px. This ships the parts the code draws now as plain
rects, drawn to the same numbers:

    rail ground   4 px wide, tileable, a dim slate line
    thumb         4 px wide, amber, any height from 24 up, with a 1 px lighter
                  core so it reads as a grip at small height
    end caps      one at the top and one at the bottom, 8x6 at font 1.0 and
                  10x8 at 1.3, so the rail ends cleanly instead of a hard cut

One sheet per font case, each with the rail beside a scrolled list and the
thumb at the top and at the bottom, plus one contact sheet.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfpickerscrollrail")
TMP = os.path.join(HERE, "tmp_rail")
FONT_SEMI = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

TRACK = (26, 33, 41)         # ground, #1a2129 over the panel gap
TRACK_EDGE = (17, 22, 28)
THUMB = (201, 162, 90)       # CFTheme.COL_AMBER
THUMB_CORE = (226, 196, 132) # a lighter line down the middle
CAP = (34, 42, 51)
SHEET_BACK = (26, 30, 26)
CARD = (15, 20, 24)
CARD_SEL = (22, 28, 33)
CARD_EDGE = (110, 107, 87)
AMBER = (201, 162, 90)
BONE = (242, 235, 214)
MUTED = (148, 143, 126)
CAPTION = (148, 143, 126)

RAIL_W = 4
THUMB_MIN_H = 24

CASES = [
    {"tag": "font100", "S": 1.0, "row_h": 64, "gap": 4, "rows": 9, "cap_w": 8, "cap_h": 6},
    {"tag": "font130", "S": 1.3, "row_h": 82, "gap": 5, "rows": 9, "cap_w": 10, "cap_h": 8},
]


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    return P.read_png(path)


def make_parts(case):
    """The three parts, saved on their own so the code can use them by name."""
    tag, cw, ch = case["tag"], case["cap_w"], case["cap_h"]
    made = []
    # Ground tile, 4 x 16, a dim slate line with a 1 px darker edge on the right.
    tile = P.new(RAIL_W, 16)
    P.fill_rect(tile, RAIL_W, 16, 0, 0, RAIL_W, 16, TRACK + (217,))
    P.fill_rect(tile, RAIL_W, 16, RAIL_W - 1, 0, 1, 16, TRACK_EDGE + (230,))
    name = "rail_ground_4x16_%s.png" % tag
    P.write_png(os.path.join(OUT, name), RAIL_W, 16, tile)
    made.append(name)
    # Thumb at the minimum and at a long height, amber with a lighter core.
    for th in (THUMB_MIN_H, 48, 96):
        thb = P.new(RAIL_W, th)
        P.fill_rect(thb, RAIL_W, th, 0, 0, RAIL_W, th, THUMB + (255,))
        P.fill_rect(thb, RAIL_W, th, 0, 0, 1, th, THUMB_CORE + (255,))
        n2 = "rail_thumb_4x%d_%s.png" % (th, tag)
        P.write_png(os.path.join(OUT, n2), RAIL_W, th, thb)
        made.append(n2)
    # End caps: a small block that rounds the rail's top and bottom.
    for which in ("top", "bottom"):
        cap = P.new(cw, ch)
        P.fill_rect(cap, cw, ch, 0, 0, cw, ch, CAP + (255,))
        P.fill_rect(cap, cw, ch, (cw - RAIL_W) // 2, 0 if which == "top" else ch - 1,
                    RAIL_W, 1, TRACK_EDGE + (255,))
        n3 = "rail_cap_%s_%dx%d_%s.png" % (which, cw, ch, tag)
        P.write_png(os.path.join(OUT, n3), cw, ch, cap)
        made.append(n3)
    return made


def build_sheet(case):
    S, tag = case["S"], case["tag"]
    row_h, gap, rows = case["row_h"], case["gap"], case["rows"]
    cw, ch = case["cap_w"], case["cap_h"]
    card_w = 588 if S < 1.1 else 640
    gt = 74
    list_h = rows * row_h + (rows - 1) * gap
    gw = card_w + 120
    gh = gt + list_h + 46
    sheet = P.new(gw, gh, SHEET_BACK + (255,))
    cap = "row %d  gap %d  rail %d px  thumb min %d  caps %dx%d  font %.1f" % (
        row_h, gap, RAIL_W, THUMB_MIN_H, cw, ch, S)
    tw, th_, tpx = text_png(cap, FONT_SEMI, 15, CAPTION, "cap_%s" % tag)
    P.over(sheet, gw, gh, tpx, tw, th_, 10, 16)
    lw, lh, lpx = text_png("SCROLLED LIST  ·  12 ROWS, %d IN VIEW, ROWS 4 TO 12 SHOWN" % rows, FONT_BOLD, 13, AMBER, "hdr_%s" % tag)
    P.over(sheet, gw, gh, lpx, lw, lh, 10, 44)
    x0 = 10
    y0 = gt
    titles = ["ASSAULT", "SPECIAL FORCES", "SUPPORT", "RECON", "ENGINEERS", "ARMOUR",
              "ARTILLERY", "MEDICS", "SNIPERS"]
    for i in range(rows):
        y = y0 + i * (row_h + gap)
        sel = i == 1
        P.fill_rect(sheet, gw, gh, x0, y, card_w, row_h, CARD_EDGE + (255,))
        P.fill_rect(sheet, gw, gh, x0 + 1, y + 1, card_w - 2, row_h - 2,
                    (CARD_SEL if sel else CARD) + (255,))
        if sel:
            P.fill_rect(sheet, gw, gh, x0 + 1, y + 1, 4, row_h - 2, AMBER + (255,))
        title = "ROW %d  ·  %s" % (i + 4, titles[i % len(titles)])
        t2, h2, p2 = text_png(title, FONT_BOLD, int(round(23 * S)), BONE, "t_%s_%d" % (tag, i))
        P.over(sheet, gw, gh, p2, t2, h2, x0 + 16, y + 12)
        e2, eh2, ep2 = text_png("Tap to pick this squad.", FONT_SEMI, int(round(11 * S)), MUTED, "e_%s_%d" % (tag, i))
        P.over(sheet, gw, gh, ep2, e2, eh2, x0 + 16, y + row_h - eh2 - 12)
    track_h = list_h
    _, _, tile = P.read_png(os.path.join(OUT, "rail_ground_4x16_%s.png" % tag))
    _, _, cpt = P.read_png(os.path.join(OUT, "rail_cap_top_%dx%d_%s.png" % (cw, ch, tag)))
    _, _, cpb = P.read_png(os.path.join(OUT, "rail_cap_bottom_%dx%d_%s.png" % (cw, ch, tag)))
    vis, total, first, span = rows, 12, 4, 12 - rows
    thumb_h = max(THUMB_MIN_H, int(round(track_h * vis / float(total))))
    thm = P.new(RAIL_W, thumb_h)
    P.fill_rect(thm, RAIL_W, thumb_h, 0, 0, RAIL_W, thumb_h, THUMB + (255,))
    P.fill_rect(thm, RAIL_W, thumb_h, 0, 0, 1, thumb_h, THUMB_CORE + (255,))
    # Two rails: the one on the list, and a second one showing the top position.
    for rail_i, label, f in ((0, "SCROLLED", first), (1, "AT TOP", 0)):
        rx = x0 + card_w + 7 + rail_i * 30
        for yy in range(0, track_h, 16):
            P.over(sheet, gw, gh, tile, RAIL_W, min(16, track_h - yy), rx, y0 + yy)
        P.over(sheet, gw, gh, cpt, cw, ch, rx - (cw - RAIL_W) // 2, y0 - ch + 2)
        P.over(sheet, gw, gh, cpb, cw, ch, rx - (cw - RAIL_W) // 2, y0 + track_h - 2)
        ty = int(round((track_h - thumb_h) * float(f) / float(max(1, span))))
        P.over(sheet, gw, gh, thm, RAIL_W, thumb_h, rx, y0 + ty)
        l2, h3, p3 = text_png(label, FONT_SEMI, 11, MUTED, "rl_%s_%d" % (tag, rail_i))
        P.over(sheet, gw, gh, p3, l2, h3, rx - 14, y0 + track_h + 14)
    lbl, hh, pp = text_png("thumb %d px = %d of %d rows" % (thumb_h, vis, total),
                           FONT_SEMI, 13, MUTED, "lbl_%s" % tag)
    P.over(sheet, gw, gh, pp, lbl, hh, 10, y0 + track_h + 14)
    name = "rail_sheet_%s.png" % tag
    P.write_png(os.path.join(OUT, name), gw, gh, sheet)
    return name, gw, gh, thumb_h, track_h


def contact(sheets):
    gap = 14
    w = max(s[1] for s in sheets) + 2 * gap
    h = sum(s[2] for s in sheets) + gap * (len(sheets) + 1)
    img = P.new(w, h, (8, 10, 12, 255))
    y = gap
    for name, sw, sh, *_ in sheets:
        _, _, spx = P.read_png(os.path.join(OUT, name))
        P.over(img, w, h, spx, sw, sh, (w - sw) // 2, y)
        y += sh + gap
    P.write_png(os.path.join(OUT, "contact_rail.png"), w, h, img)
    return w, h


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    runs, made = [], []
    sheets = []
    for case in CASES:
        made.extend(make_parts(case))
        name, gw, gh, thumb_h, track_h = build_sheet(case)
        sheets.append((name, gw, gh))
        made.append(name)
        runs.append({"tag": case["tag"], "font_scale": case["S"], "rail_w": RAIL_W,
                     "thumb_min_h": THUMB_MIN_H, "thumb_h_4_of_12": thumb_h,
                     "track_h": track_h, "row_h": case["row_h"], "row_gap": case["gap"],
                     "visible_rows": case["rows"], "cap_w": case["cap_w"], "cap_h": case["cap_h"],
                     "sheet": name})
    cw_, ch_ = contact(sheets)
    with open(os.path.join(OUT, "cfpickerscrollrail_manifest.json"), "w") as f:
        json.dump({"base": "758e2e8", "rail_px": RAIL_W, "thumb_min_px": THUMB_MIN_H,
                   "gap_px": 18, "offset_from_cards_px": 7,
                   "note": "The rail sits in the 18 px gap 7 px right of the card edge, from the first visible card top to the last one bottom. Ground is a 4x16 tile, the thumb is 4 px wide at any height from 24, the caps round the two ends. Colours: ground #1a2129, edge #11161c, thumb #c9a25a with a #e2c484 core, caps #222a33.",
                   "contact": "contact_rail.png (%dx%d)" % (cw_, ch_),
                   "runs": runs, "files": made}, f, indent=1)
    for r in runs:
        print("%-8s rail %d px  thumb min %d  thumb %d of track %d  row %d gap %d  caps %dx%d" % (
            r["tag"], r["rail_w"], r["thumb_min_h"], r["thumb_h_4_of_12"], r["track_h"],
            r["row_h"], r["row_gap"], r["cap_w"], r["cap_h"]))
    print("wrote:", ", ".join(made))


if __name__ == "__main__":
    main()
