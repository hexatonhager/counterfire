"""Counterfire mission-safe banner: the civilians were kept.

The win-side partner of the fail plate in bddd7a0. Same plate family and size
rules: 880 wide, same padding, same 2 px border, same two text rows at the same
measured band, so the code can repaint the live line in the same place. The
edge is a quiet green-amber and there is no red anywhere.

Two states: all kept (0 lost) and some kept under the limit. A short mission
with no civilians shows no plate at all, which is noted in the doc.

Text is set with ImageMagick from the game's own Barlow TTFs. The mark is the
live civilian mark from 68adeb7, copied into art/cfcivsafebanner/marks.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfcivsafebanner")
MARKS = os.path.join(OUT, "marks")
TMP = os.path.join(HERE, "tmp_safe")
FONT_COND = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")
FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
TILE_SAND = os.path.join(ROOT, "art", "terrain", "tile_sand.png")
TILE_ASPHALT = os.path.join(ROOT, "art", "terrain", "tile_asphalt.png")

COL_TEXT = (226, 220, 203)
COL_MUTED = (148, 143, 126)
COL_GOOD = (138, 163, 122)      # #8aa37a, the Counterfire good green
SAFE_EDGE = (150, 161, 115)     # quiet green-amber, no red
BONE = (242, 235, 214)
PLATE = (0.05, 0.062, 0.08, 0.965)
BANNER_W = 880

STATES = [
    {"key": "allkept", "title": "NO CIVILIANS LOST", "line": "10 SAVED OF 10 ALLOWED"},
    {"key": "somekept", "title": "CIVILIANS KEPT", "line": "7 SAVED OF 10 ALLOWED"},
]

# From bddd7a0, for the repaint band check.
FAIL_TITLE_PX = {1.0: 26, 1.3: 34}
FAIL_LINE_PX = {1.0: 15, 1.3: 20}


def comp(top, under):
    a = top[3] / 255.0
    return tuple(int(round(top[i] * a + under[i] * (1.0 - a))) for i in range(3))


def plate_color(ground):
    rgba = tuple(int(round(v * 255)) for v in PLATE[:3]) + (int(round(PLATE[3] * 255)),)
    return comp(rgba, ground)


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


def ground_avg(path):
    w, h, px = P.read_png(path)
    r = g = b = 0
    for i in range(0, w * h * 4, 4):
        r += px[i]
        g += px[i + 1]
        b += px[i + 2]
    n = w * h
    return (r // n, g // n, b // n)


def layout(S, mark_px):
    """The fail plate geometry, unchanged."""
    pad = int(round(20 * S))
    gap = int(round(6 * S))
    text_gap = int(round(14 * S))
    title_px = int(round(FAIL_TITLE_PX[round(S, 1)] * S)) if False else int(round(26 * S))
    line_px = int(round(15 * S))
    well_pad = int(round(4 * S))
    well = mark_px + 2 * well_pad
    return pad, gap, text_gap, title_px, line_px, well


def build(S, mark_px, state, tag):
    pad, gap, text_gap, title_px, line_px, well = layout(S, mark_px)
    tw, th, tpx = text_png(state["title"], FONT_COND_BOLD, title_px, BONE, "t_%s_%s" % (tag, state["key"]))
    lw, lh, lpx = text_png(state["line"], FONT_COND, line_px, COL_GOOD, "l_%s_%s" % (tag, state["key"]))
    mw, mh, mpx = P.read_png(os.path.join(MARKS, "civilian_%d.png" % mark_px))
    inner_h = max(well, th + gap + lh)
    w = BANNER_W
    h = inner_h + 2 * pad
    px = P.new(w, h)
    P.fill_rect(px, w, h, 0, 0, w, h, (10, 13, 17, 255))
    P.fill_rect(px, w, h, 0, 0, w, 2, SAFE_EDGE + (255,))
    P.fill_rect(px, w, h, 0, h - 2, w, 2, SAFE_EDGE + (255,))
    P.fill_rect(px, w, h, 0, 0, 2, h, SAFE_EDGE + (255,))
    P.fill_rect(px, w, h, w - 2, 0, 2, h, SAFE_EDGE + (255,))
    text_w = max(tw, lw)
    content_w = well + text_gap + text_w
    wx = (w - content_w) // 2
    wy = (h - well) // 2
    P.fill_rect(px, w, h, wx, wy, well, well, (14, 16, 12, 255))
    P.over(px, w, h, mpx, mw, mh, wx + (well - mw) // 2, wy + (well - mh) // 2)
    tx = wx + well + text_gap
    ty = (h - (th + gap + lh)) // 2
    P.over(px, w, h, tpx, tw, th, tx, ty)
    P.over(px, w, h, lpx, lw, lh, tx, ty + th + gap)
    line_y = ty + th + gap
    checks = []
    for gname, gpath in (("sand", TILE_SAND), ("asphalt", TILE_ASPHALT)):
        g = ground_avg(gpath)
        pc = plate_color(g)
        checks.append({
            "tag": tag, "state": state["key"], "ground": gname,
            "w": w, "h": h, "mark_px": mark_px, "font_scale": S,
            "title": state["title"], "line": state["line"],
            "title_px": title_px, "line_px": line_px,
            "title_w": tw, "line_w": lw, "text_avail": text_w,
            "title_contrast": round(ratio(BONE, pc), 2),
            "line_contrast": round(ratio(COL_GOOD, pc), 2),
            "edge_contrast": round(ratio(SAFE_EDGE, pc), 2),
            "plate_vs_ground": round(ratio(pc, g), 2),
            "repaint_band": [pad, line_y, w - 2 * pad, lh],
        })
    return w, h, px, checks


def preview(w, h, px, ground, name):
    gw, gh = w, int(round(w * 9.0 / 16.0))
    img = P.tile_wrap(ground, gw, gh)
    P.over(img, gw, gh, px, w, h, (gw - w) // 2, int(round(gh * 0.30)))
    P.write_png(os.path.join(OUT, "previews", name), gw, gh, img)


def read_apart():
    """The fail title and the two safe titles at 18 px, for the sheet."""
    rows = []
    for label, txt, col in (("fail", "MISSION FAILED", (201, 106, 92)),
                            ("all kept", "NO CIVILIANS LOST", BONE),
                            ("some kept", "CIVILIANS KEPT", BONE)):
        tw, th, tpx = text_png(txt, FONT_COND_BOLD, 18, col, "apart_" + label.replace(" ", "_"))
        rows.append((label, txt, tw, th, tpx))
    w = max(r[2] for r in rows) + 40
    h = sum(r[3] + 14 for r in rows) + 14
    sheet = P.new(w, h, (10, 13, 17, 255))
    y = 8
    out = []
    for label, txt, tw, th, tpx in rows:
        P.over(sheet, w, h, tpx, tw, th, 20, y)
        y += th + 14
        out.append({"state": label, "text": txt, "width_at_18": tw, "height_at_18": th})
    P.write_png(os.path.join(OUT, "read_apart_18px.png"), w, h, sheet)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.join(OUT, "previews"), exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    checks = []
    made = []
    for w_canvas, S, label in ((1280, 1.0, "1280_font100"), (1080, 1.3, "1080_font130")):
        for mark_px in (48, 32):
            for state in STATES:
                tag = "%s_m%d" % (label, mark_px)
                w, h, px, c = build(S, mark_px, state, tag)
                suffix = "" if (state["key"] == "allkept" and mark_px == 48) else "_%s_m%d" % (state["key"], mark_px)
                if state["key"] == "allkept" and mark_px == 48:
                    name = "safebanner_%s.png" % label
                else:
                    name = "safebanner_%s%s.png" % (label, suffix)
                P.write_png(os.path.join(OUT, name), w, h, px)
                made.append(name)
                # Every name the hook asks for exists: the all-kept default is
                # also written under its full "_allkept_m48" name, byte for byte.
                if state["key"] == "allkept" and mark_px == 48:
                    alias = "safebanner_%s_allkept_m48.png" % label
                    P.write_png(os.path.join(OUT, alias), w, h, px)
                    made.append(alias)
                checks.extend(c)
                if mark_px == 48:
                    preview(w, h, px, TILE_SAND, "preview_sand_%s%s.png" % (label, "" if state["key"] == "allkept" else "_" + state["key"]))
    apart = read_apart()
    with open(os.path.join(OUT, "cfcivsafebanner_manifest.json"), "w") as f:
        json.dump({"base": "f7e20b9", "name_set": sorted(n for n in made if n.endswith(".png")),
                   "runs": checks, "read_apart_at_18px": apart,
                   "note": "mark copied from 68adeb7; delete the copy when 68adeb7 lands. Same plate geometry as bddd7a0, band for the live line in repaint_band. safebanner_<canvas>_<font>.png is the all-kept default (mark 48) and is also shipped as _allkept_m48.png, same bytes."},
                  f, indent=1)
    print("%-22s %-9s %-5s %-4s %-6s %-6s %-6s %-6s %-6s %-7s" % (
        "tag", "state", "w", "h", "title_px", "title_w", "line_w", "title", "line", "band"))
    for c in checks:
        print("%-22s %-9s %-5d %-4d %-8d %-7d %-6d %-6.2f %-6.2f %s" % (
            c["tag"], c["state"], c["w"], c["h"], c["title_px"], c["title_w"], c["line_w"],
            c["title_contrast"], c["line_contrast"], c["repaint_band"]))
    bad = [c for c in checks if c["title_contrast"] < 4.5 or c["line_contrast"] < 4.5
           or c["edge_contrast"] < 1.5 or c["plate_vs_ground"] < 1.35]
    print("failures:", "none" if not bad else json.dumps(bad, indent=1))
    print("read apart at 18 px:", ", ".join("%s %s %dpx" % (a["state"], a["text"], a["width_at_18"]) for a in apart))
    print("wrote:", ", ".join(made))


if __name__ == "__main__":
    main()
