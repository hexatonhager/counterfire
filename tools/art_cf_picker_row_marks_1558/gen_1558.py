"""Counterfire in-battle picker rows at 1558x720 (the phone landscape case).

The picker rows are 588.8 wide at 1280, 496.8 at 1080 and 640.0 wide at
1558x720. This draws the two new squads in a row 640 wide and 64 tall at font
1.0 and 1.3, with the 48 mark in a 54 well and the slim mark (32) in a 38 well,
same look as the 340f4e5 rows: amber pick on the selected row, BONE name,
amber men count right aligned on line 1, MUTED one-line effect on line 2.

One sheet per case, plus one contact sheet. Marks are the accepted 49fa617
marks from art/cfsquadsheet/marks. Text is set with ImageMagick from the
game's own Barlow TTFs.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfpickermarks1558")
MARKS = os.path.join(ROOT, "art", "cfsquadsheet", "marks")
TMP = os.path.join(HERE, "tmp_1558")
FONT = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")
FONT_SEMI = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

ROW_FILL = (11, 17, 22)
ROW_FILL_SEL = (20, 28, 36)
ROW_EDGE = (110, 107, 87)
AMBER = (201, 162, 90)
BONE = (242, 235, 214)
MUTED = (148, 143, 126)
WELL = (18, 24, 30)
SCREEN_BACK = (26, 30, 26)
SHEET_BACK = (8, 10, 12)
CAPTION = (148, 143, 126)

ROW_W = 640
ROW_H = 64
WELL_48 = 54
WELL_SLIM = 38

ROWS = [
    {"state": "special_forces", "mark": "special_forces", "name": "SPECIAL FORCES",
     "count": "4 MEN", "effect": "Elite troops, strong vs buildings."},
    {"state": "suicide_bomber", "mark": "suicide_bomber", "name": "SUICIDE BOMBER",
     "count": "1 MAN", "effect": "One-shot charge, armour blast."},
]

# 48 mark = 48 px in the 54 well; slim mark = 32 px in the 38 well.
CASES = [
    {"tag": "1558_font100_m48", "S": 1.0, "mark_px": 48, "well": WELL_48},
    {"tag": "1558_font100_m32", "S": 1.0, "mark_px": 32, "well": WELL_SLIM},
    {"tag": "1558_font130_m48", "S": 1.3, "mark_px": 48, "well": WELL_48},
    {"tag": "1558_font130_m32", "S": 1.3, "mark_px": 32, "well": WELL_SLIM},
]


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    return P.read_png(path)


def ratio(a, b):
    def lum(c):
        def ch(v):
            v = v / 255.0
            return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
        return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def geom(S, well):
    inset = int(round(6 * S))
    text_gap = int(round(8 * S))
    return inset, well, text_gap, inset + well + text_gap


def build(case):
    S, mark_px, well = case["S"], case["mark_px"], case["well"]
    tag = case["tag"]
    inset, well, text_gap, start_x = geom(S, well)
    name_px = int(round(23 * S))
    count_px = int(round(13 * S))
    effect_px = int(round(11 * S))
    cap_px = 15
    gw = ROW_W + 20
    cap_h = 46
    gh = cap_h + 2 * (ROW_H + 6) + 8
    sheet = P.new(gw, gh, SCREEN_BACK + (255,))
    cap = "1558x720  row %dx%d  font %.1f  mark %d (well %d)  text starts x %d" % (
        ROW_W, ROW_H, S, mark_px, well, start_x)
    cw_, ch_, cpx_ = text_png(cap, FONT_SEMI, cap_px, CAPTION, "cap_%s" % tag)
    P.over(sheet, gw, gh, cpx_, cw_, ch_, 10, 14)
    checks = []
    for i, row in enumerate(ROWS):
        ox = 10
        oy = cap_h + i * (ROW_H + 6)
        sel = i == 0
        P.fill_rect(sheet, gw, gh, ox, oy, ROW_W, ROW_H, ROW_EDGE + (255,))
        P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, ROW_W - 2, ROW_H - 2,
                    (ROW_FILL_SEL if sel else ROW_FILL) + (255,))
        if sel:
            P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, 4, ROW_H - 2, AMBER + (255,))
        wx = ox + inset
        wy = oy + (ROW_H - well) // 2
        P.fill_rect(sheet, gw, gh, wx, wy, well, well, WELL + (255,))
        mw, mh, mpx = P.read_png(os.path.join(MARKS, "%s_%d.png" % (row["mark"], mark_px)))
        P.over(sheet, gw, gh, mpx, mw, mh, wx + (well - mw) // 2, wy + (well - mh) // 2)
        tx = ox + start_x
        room = ox + ROW_W - inset - start_x
        nw, nh, npx = text_png(row["name"], FONT_BOLD, name_px, BONE, "n_%s_%s" % (tag, row["state"]))
        cw, chh, cpx = text_png(row["count"], FONT_SEMI, count_px, AMBER, "c_%s_%s" % (tag, row["state"]))
        ew, eh, epx = text_png(row["effect"], FONT, effect_px, MUTED, "e_%s_%s" % (tag, row["state"]))
        gap = int(round(2 * S))
        block_h = nh + gap + eh
        ty = oy + (ROW_H - block_h) // 2
        P.over(sheet, gw, gh, npx, nw, nh, tx, ty)
        P.over(sheet, gw, gh, cpx, cw, chh, ox + ROW_W - inset - cw, ty + (nh - chh) // 2)
        P.over(sheet, gw, gh, epx, ew, eh, tx, ty + nh + gap)
        line1_need = nw + int(round(6 * S)) + cw
        fill = ROW_FILL_SEL if sel else ROW_FILL
        checks.append({
            "tag": tag, "state": row["state"], "canvas": "1558x720",
            "row_w": ROW_W, "row_h": ROW_H, "font_scale": S,
            "mark_px": mark_px, "mark_box": well, "text_x": start_x, "room": room,
            "name_px": name_px, "name_w": nw, "count_px": count_px, "count_w": cw,
            "effect_px": effect_px, "effect_w": ew,
            "line1_need": line1_need, "line1_room_left": room - line1_need,
            "effect_room_left": room - ew,
            "fits": line1_need <= room and ew <= room,
            "name_contrast": round(ratio(BONE, fill), 2),
            "count_contrast": round(ratio(AMBER, fill), 2),
            "effect_contrast": round(ratio(MUTED, fill), 2),
        })
    name = "marks1558_%s.png" % tag
    path = os.path.join(OUT, name)
    P.write_png(path, gw, gh, sheet)
    return name, gw, gh, checks


def contact(sheets):
    gap = 14
    w = max(s[1] for s in sheets) + 2 * gap
    h = sum(s[2] for s in sheets) + gap * (len(sheets) + 1)
    img = P.new(w, h, SHEET_BACK + (255,))
    y = gap
    for name, sw, sh, _ in sheets:
        _, _, spx = P.read_png(os.path.join(OUT, name))
        P.over(img, w, h, spx, sw, sh, (w - sw) // 2, y)
        y += sh + gap
    P.write_png(os.path.join(OUT, "contact_1558.png"), w, h, img)
    return w, h


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    sheets = []
    checks = []
    for case in CASES:
        name, gw, gh, c = build(case)
        sheets.append((name, gw, gh, c))
        checks.extend(c)
    cw_, ch_ = contact(sheets)
    starts = {}
    for c in checks:
        starts.setdefault(c["tag"], c["text_x"])
    verdict = "fits" if all(c["fits"] for c in checks) else "does not fit"
    with open(os.path.join(OUT, "cfpickermarks1558_manifest.json"), "w") as f:
        json.dump({
            "base": "10a8694", "marks_from": "49fa617 art/cfsquadsheet/marks",
            "row_w": ROW_W, "row_h": ROW_H, "canvas": "1558x720",
            "text_start_x": starts,
            "text_start_note": "pixel column from the row's left edge where name and effect may start: %s" % starts,
            "slim_mark": "32 px in a 38 well (the existing m32 mark); 48 mark in a 54 well",
            "sheets": [s[0] for s in sheets], "contact": "contact_1558.png (%dx%d)" % (cw_, ch_),
            "runs": checks, "verdict": verdict,
        }, f, indent=1)
    print("%-20s %-16s %-4s %-4s %-5s %-6s %-6s %-6s %-6s %-6s" % (
        "tag", "state", "x", "room", "name", "count", "line1", "left", "effect", "effleft"))
    for c in checks:
        print("%-20s %-16s %-4d %-4d %-5d %-6d %-6d %-6d %-6d %-6d" % (
            c["tag"], c["state"], c["text_x"], c["room"], c["name_w"], c["count_w"],
            c["line1_need"], c["line1_room_left"], c["effect_w"], c["effect_room_left"]))
    print("text starts at x:", starts)
    print("verdict:", verdict)
    print("wrote:", ", ".join(s[0] for s in sheets), "contact_1558.png")


if __name__ == "__main__":
    main()
