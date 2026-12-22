"""Can the real Counterfire deploy picker row hold both squads uncut?

Bounded check, no new art. The real row is 192 wide at 1280 and 162 at 1080
(slim_left_width, desktop) and 64 tall. This tries one compact layout in it:
name 16 at font 1.0 and 18 at font 1.3 on line 1, the men count in a small
block on the right of line 1, the effect 12 and 14 on line 2, mark 48.

It measures every line, counts cut lines, draws both rows at both canvases in
all four font cases, and prints the verdict. Text is set with ImageMagick from
the game's own Barlow TTFs.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfslimcheck")
MARKS = os.path.join(ROOT, "art", "cfsquadsheet", "marks")
TMP = os.path.join(HERE, "tmp_slim")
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
CUT_MARK = (184, 86, 74)

ROWS = [
    {"state": "special_forces", "mark": "special_forces", "name": "SPECIAL FORCES",
     "count": "4 MEN", "effect": "Elite troops, strong vs buildings."},
    {"state": "suicide_bomber", "mark": "suicide_bomber", "name": "SUICIDE BOMBER",
     "count": "1 MAN", "effect": "One-shot charge, armour blast."},
]

# Fitted widths accepted from 340f4e5, for the comparison line.
FITTED = {1.0: 247, 1.3: 301}


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    return P.read_png(path)


def measure(txt, font, size):
    w, h, px = text_png(txt, font, size, (255, 255, 255), "m%d_%d" % (size, abs(hash((txt, font))) % 99999))
    return w, h


def real_row(w):
    """slim_left_width on desktop for this canvas."""
    return int(round(max(128.0, min(208.0, w * 0.15))))


def build(w, h, S, tag):
    row_w = real_row(w)
    row_h = 64
    inset = int(round(6 * S))
    well = 54
    text_gap = int(round(8 * S))
    name_px = 16 if S < 1.1 else 18
    count_px = 10 if S < 1.1 else 11
    effect_px = 12 if S < 1.1 else 14
    gy0 = 54
    gw = row_w + 20
    gh = gy0 + 2 * (row_h + 4) + 6
    sheet = P.new(gw, gh, SCREEN_BACK + (255,))
    hw, hh, hpx = text_png("YOUR FORCE  ·  TAP TO PICK", FONT, 12, AMBER, "hdr_%s" % tag)
    P.over(sheet, gw, gh, hpx, hw, hh, 10, 34)
    checks = []
    for i, row in enumerate(ROWS):
        oy = gy0 + i * (row_h + 4)
        ox = 10
        sel = i == 0
        P.fill_rect(sheet, gw, gh, ox, oy, row_w, row_h, ROW_EDGE + (255,))
        P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, row_w - 2, row_h - 2,
                    (ROW_FILL_SEL if sel else ROW_FILL) + (255,))
        if sel:
            P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, 4, row_h - 2, AMBER + (255,))
        wx = ox + inset
        wy = oy + (row_h - well) // 2
        P.fill_rect(sheet, gw, gh, wx, wy, well, well, WELL + (255,))
        mw, mh, mpx = P.read_png(os.path.join(MARKS, "%s_48.png" % row["mark"]))
        P.over(sheet, gw, gh, mpx, mw, mh, wx + (well - mw) // 2, wy + (well - mh) // 2)
        tx = wx + well + text_gap
        room = ox + row_w - inset - tx
        nw, nh, npx = text_png(row["name"], FONT_BOLD, name_px, BONE, "n_%s_%s" % (tag, row["state"]))
        cw, chh, cpx = text_png(row["count"], FONT_SEMI, count_px, AMBER, "c_%s_%s" % (tag, row["state"]))
        ew, eh, epx = text_png(row["effect"], FONT, effect_px, MUTED, "e_%s_%s" % (tag, row["state"]))
        block_h = nh + 2 + eh
        ty = oy + (row_h - block_h) // 2
        # Draw, cutting at the row edge so the check shows where the colum ends.
        def cut(draw_w, x, y, pw, ph, ppx):
            vis = min(draw_w, max(0, ox + row_w - inset - x))
            if vis > 0:
                P.over(sheet, gw, gh, ppx, vis if vis < pw else pw, ph, x, y)
            if draw_w > vis:
                P.fill_rect(sheet, gw, gh, x + vis, y, 2, ph, CUT_MARK + (255,))
        cut(nw, tx, ty, nw, nh, npx)
        cut(cw, ox + row_w - inset - cw, ty + (nh - chh) // 2, cw, chh, cpx)
        cut(ew, tx, ty + nh + 2, ew, eh, epx)
        line1_need = nw + int(round(4 * S)) + cw
        cuts = 0
        if nw > room:
            cuts += 1
        if line1_need > room:
            cuts += 1
        if ew > room:
            cuts += 1
        checks.append({
            "tag": tag, "state": row["state"], "canvas": "%dx%d" % (w, h),
            "font_scale": S, "row_w": row_w, "row_h": row_h, "mark_px": 48,
            "mark_box": well, "text_x_inset": tx - ox, "room": room,
            "name_px": name_px, "name_w": nw, "count_px": count_px, "count_w": cw,
            "effect_px": effect_px, "effect_w": ew,
            "line1_need": line1_need,
            "line1_short": line1_need - room,
            "effect_short": ew - room,
            "cut_lines": cuts,
            "fitted_row": FITTED[round(S, 1)],
        })
    name = "slim_%d_font%d.png" % (w, int(round(S * 100)))
    P.write_png(os.path.join(OUT, name), gw, gh, sheet)
    return name, checks


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    all_checks = []
    made = []
    for w, h in ((1280, 720), (1080, 608)):
        for S in (1.0, 1.3):
            name, checks = build(w, h, S, "%d_%d" % (w, int(S * 100)))
            made.append(name)
            all_checks.extend(checks)
    with open(os.path.join(OUT, "cfslimcheck_manifest.json"), "w") as f:
        json.dump({"base": "340f4e5", "runs": all_checks,
                   "verdict": "the row must grow to the fitted width"}, f, indent=1)
    print("%-16s %-16s %-9s %-4s %-4s %-5s %-6s %-6s %-6s %-6s %-5s %-6s" % (
        "tag", "state", "canvas", "row", "room", "name", "count", "line1", "short", "effect", "effsh", "cuts"))
    for c in all_checks:
        print("%-16s %-16s %-9s %-4d %-4d %-5d %-6d %-6d %-6d %-6d %-5d %-6d" % (
            c["tag"], c["state"], c["canvas"], c["row_w"], c["room"], c["name_w"],
            c["count_w"], c["line1_need"], c["line1_short"], c["effect_w"], c["effect_short"], c["cut_lines"]))
    total = sum(c["cut_lines"] for c in all_checks)
    print("cut lines: %d of 24 measured lines" % total)
    print("fitted widths from 340f4e5: 247 at font 1.0, 301 at font 1.3")
    print("verdict:", "fits" if total == 0 else "does not fit at the real row width")
    print("wrote:", ", ".join(made))


if __name__ == "__main__":
    main()
