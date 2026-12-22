"""Counterfire squad row sheet in the real deploy panel (loadout cards).

Builds the three rows (special forces, suicide bomber, bomber spent) on the
real card rects from ui/game_ui.gd loadout_layout, at 1280 font 1.0 and at
1080 font 1.3, with the mark at 48 and at 32, and prints the width, label
fit and contrast check.

Text is set with ImageMagick from the game's own Barlow TTFs. Marks are read
from the accepted terrain squad marks (commit 5fd4bdd), copied into
art/cfsquadsheet/marks so this branch stands on its own.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfsquadsheet")
MARKS = os.path.join(OUT, "marks")
TMP = os.path.join(HERE, "tmp_sheet")
FONT_COND = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")
FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

# ui/cf_theme.gd and ui/game_ui.gd (_draw_menu_backdrop, _draw_menu_custom_loadout).
BASE = (12, 14, 13)
CARD_FILL = (0.06, 0.078, 0.095, 0.94)
CARD_FILL_SEL = (0.085, 0.105, 0.12, 0.98)
CARD_EDGE = (0.43, 0.42, 0.34, 0.45)
COL_AMBER = (201, 162, 90)
COL_MUTED = (148, 143, 126)
NAME_COLOR = (242, 235, 214)
WELL = (10, 13, 16, 255)

ROWS = [
    {"state": "special_forces", "name": "SPECIAL FORCES",
     "what": "Elite troops, strong against buildings.", "mark": "special_forces"},
    {"state": "suicide_bomber", "name": "SUICIDE BOMBER",
     "what": "One-shot charge, hits armour in the blast.", "mark": "suicide_bomber"},
    {"state": "suicide_bomber_spent", "name": "SUICIDE BOMBER",
     "what": "Spent. The charge is gone.", "mark": "suicide_bomber_spent"},
]

# Two inks per mark, from art/cfsquadmarks_terrain (5fd4bdd).
INKS = {
    "special_forces": {"body": (232, 240, 246), "keyline": (20, 24, 26)},
    "suicide_bomber": {"body": (255, 213, 79), "keyline": (20, 24, 26)},
    "suicide_bomber_spent": {"body": (122, 26, 19), "keyline": (244, 247, 249)},
}


def comp(top, under):
    """Composite RGBA top over RGB under; returns RGB ints."""
    a = top[3] / 255.0
    return tuple(int(round(top[i] * a + under[i] * (1.0 - a))) for i in range(3))


def backdrop(x, w):
    """_draw_menu_backdrop colour at x, over BASE."""
    c = BASE
    bw = w * 0.62
    for i in range(14):
        t = i / 14.0
        x0 = t * bw
        x1 = x0 + bw / 14.0 + 1.0
        if x0 <= x <= x1:
            col = (0.035, 0.05, 0.065, 0.95 * (1.0 - t * 0.74))
            c = comp(tuple(int(round(v * 255)) for v in col[:3]) + (int(round(col[3] * 255)),), c)
    c = comp((5, 8, 10, 41), c)
    return c


def panel_color(x, w, selected=False):
    fill = CARD_FILL_SEL if selected else CARD_FILL
    rgba = tuple(int(round(v * 255)) for v in fill[:3]) + (int(round(fill[3] * 255)),)
    return comp(rgba, backdrop(x, w))


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    hexc = "#%02x%02x%02x" % color
    subprocess.run(["convert", "-background", "none", "-fill", hexc, "-font", font,
                    "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    w, h, px = P.read_png(path)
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


def layout(w, h, n=3):
    """Desktop non-compact card rects from loadout_layout, as ints."""
    top = 146.0 if h < 600.0 else 180.0
    cards_w = min(600.0, w * 0.46)
    cards_top = top + 10.0
    cards_bottom = h - 72.0
    ch = max(44.0, min(82.0, (cards_bottom - cards_top - 6.0 * (n - 1)) / n))
    rects = []
    for i in range(n):
        rects.append((46, int(round(cards_top + i * (ch + 6.0))), int(round(cards_w)), int(round(ch))))
    return rects


def build(w, h, S, mark_px, tag):
    rects = layout(w, h)
    cx0 = rects[0][0]
    cy0 = rects[0][1]
    cx1 = max(r[0] + r[2] for r in rects)
    cy1 = max(r[1] + r[3] for r in rects)
    pad = 8
    sw = (cx1 - cx0) + 2 * pad
    sh = (cy1 - cy0) + 2 * pad
    sheet = P.new(sw, sh, backdrop(cx0, w) + (255,))
    checks = []
    for i, row in enumerate(ROWS):
        rx, ry, rw, rh = rects[i]
        ox, oy = rx - cx0 + pad, ry - cy0 + pad
        sel = i == 0
        pc = panel_color(rx + rw // 2, w, sel)
        edge = COL_AMBER + (255,) if sel else comp(tuple(int(round(v * 255)) for v in CARD_EDGE[:3]) + (int(round(CARD_EDGE[3] * 255)),), pc) + (255,)
        P.fill_rect(sheet, sw, sh, ox, oy, rw, rh, edge)
        P.fill_rect(sheet, sw, sh, ox + 1, oy + 1, rw - 2, rh - 2, pc + (255,))
        if sel:
            P.fill_rect(sheet, sw, sh, ox + 1, oy + 1, 4, rh - 2, COL_AMBER + (255,))
        # Mark well and mark.
        well_pad = int(round(4 * S)) if mark_px > 32 else 4
        mw, mh, mpx = P.read_png(os.path.join(MARKS, "%s_%d.png" % (row["mark"], mark_px)))
        well = mark_px + 2 * well_pad
        wx = ox + int(round(10 * S))
        wy = oy + (rh - well) // 2
        P.fill_rect(sheet, sw, sh, wx, wy, well, well, WELL)
        P.over(sheet, sw, sh, mpx, mw, mh, wx + (well - mw) // 2, wy + (well - mh) // 2)
        # Two-line label.
        tx = wx + well + int(round(10 * S))
        avail = ox + rw - int(round(10 * S)) - tx
        nsize = int(round(20 * S))
        wsize = int(round(11 * S))
        nw, nh, npx = text_png(row["name"], FONT_COND_BOLD, nsize, NAME_COLOR, "%s_name_%s" % (tag, row["state"]))
        ww, wh, wpx = text_png(row["what"], FONT_COND, wsize, COL_MUTED, "%s_what_%s" % (tag, row["state"]))
        block_h = nh + wh + int(round(2 * S))
        ty = oy + (rh - block_h) // 2
        P.over(sheet, sw, sh, npx, nw, nh, tx, ty)
        P.over(sheet, sw, sh, wpx, ww, wh, tx, ty + nh + int(round(2 * S)))
        inks = INKS[row["mark"]]
        checks.append({
            "tag": tag, "state": row["state"], "mark_px": mark_px, "font_scale": S,
            "canvas": "%dx%d" % (w, h), "card_w": rw, "card_h": rh,
            "mark_box": well, "text_x_inset": tx - ox,
            "name_px": nsize, "what_px": wsize,
            "name_w": nw, "what_w": ww, "label_avail": avail,
            "name_slack": avail - nw, "what_slack": avail - ww,
            "panel": list(pc), "name_contrast": round(ratio(NAME_COLOR, pc), 2),
            "what_contrast": round(ratio(COL_MUTED, pc), 2),
            "edge_contrast": round(ratio((201, 106, 92) if False else COL_AMBER if sel else COL_MUTED, pc), 2) if sel else None,
            "mark_body": list(inks["body"]), "mark_keyline": list(inks["keyline"]),
            "body_contrast": round(ratio(inks["body"], pc), 2),
            "keyline_contrast": round(ratio(inks["keyline"], pc), 2),
            "body_ok": ratio(inks["body"], pc) >= 4.5 or ratio(inks["keyline"], pc) >= 4.5,
        })
    name = "sqsheet_%d_font%d_m%d" % (w, int(round(S * 100)), mark_px)
    P.write_png(os.path.join(OUT, name + ".png"), sw, sh, sheet)
    return name, checks


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    all_checks = []
    names = []
    for w, h, S in ((1280, 720, 1.0), (1080, 608, 1.3)):
        for mark_px in (48, 32):
            name, checks = build(w, h, S, mark_px, "%d_%d" % (w, mark_px))
            names.append(name + ".png")
            all_checks.extend(checks)
    with open(os.path.join(OUT, "cfsquadsheet_manifest.json"), "w") as f:
        json.dump({"base": "e5e8f6f", "rows": all_checks,
                   "note": "marks copied bit for bit from 5fd4bdd art/cfsquadmarks_terrain; delete the copies when 5fd4bdd lands"},
                  f, indent=1)
    print("%-34s %-20s %-5s %-4s %-4s %-5s %-5s %-5s %-5s %-6s %-6s" % (
        "sheet", "state", "card", "mark", "inset", "name_w", "avail", "n_slk", "w_slk", "name_c", "what_c"))
    for c in all_checks:
        print("%-34s %-20s %-5d %-4d %-5d %-6d %-5d %-5d %-5d %-6.2f %-6.2f  body %.2f key %.2f" % (
            c["tag"], c["state"], c["card_w"], c["mark_px"], c["text_x_inset"], c["name_w"],
            c["label_avail"], c["name_slack"], c["what_slack"], c["name_contrast"], c["what_contrast"],
            c["body_contrast"], c["keyline_contrast"]))
    bad = [c for c in all_checks if c["name_slack"] < 0 or c["what_slack"] < 0 or c["name_contrast"] < 4.5
           or c["what_contrast"] < 4.5 or not c["body_ok"]]
    print("failures:", "none" if not bad else json.dumps(bad, indent=1))
    print("wrote:", ", ".join(names))


if __name__ == "__main__":
    main()
