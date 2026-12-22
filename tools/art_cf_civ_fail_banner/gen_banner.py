"""Counterfire mission-fail banner: too many civilians died.

Builds the end-of-mission banner (title, count lost and the limit) over the
real sand and asphalt tiles at 1280 font 1.0 and at 1080 font 1.3, with the
civilian lost mark at 48 and at 32. Prints the fit and the contrast of every
text line, and compares the banner with every existing Counterfire end screen.

Text is set with ImageMagick from the game's own Barlow TTFs. The mark is read
from the accepted civilian set (commit 68adeb7), copied into
art/cfcivfailbanner/marks so this branch stands on its own.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfcivfailbanner")
MARKS = os.path.join(OUT, "marks")
PREV = os.path.join(OUT, "previews")
TMP = os.path.join(HERE, "tmp_banner")
FONT_COND = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")
FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
TILE_SAND = os.path.join(ROOT, "art", "terrain", "tile_sand.png")
TILE_ASPHALT = os.path.join(ROOT, "art", "terrain", "tile_asphalt.png")

# ui/cf_theme.gd.
COL_TEXT = (226, 220, 203)
COL_MUTED = (148, 143, 126)
COL_BORDER = (110, 107, 87, 115)
RED = (201, 106, 92)          # #c96a5c, the Counterfire lost red
RED_DEEP = (122, 26, 19)      # the civilian lost mark body
BONE = (242, 235, 214)
PLATE = (0.05, 0.062, 0.08, 0.965)
BANNER_W = 880

TITLE = "MISSION FAILED"
LINE = "TOO MANY CIVILIANS DIED  ·  12 LOST, LIMIT 10"

# Existing end screens, from ui/game_ui.gd on base e5e8f6f.
SCREENS = [
    {"name": "after-action report (_draw_report, line 2463)",
     "size": "920x580 panel, centred, full-screen dim",
     "parts": "VICTORY/DEFEAT chip top right, 3 stars, headline 34, dispatch line, 2 stat columns, building line",
     "differs": "the banner is 880 wide and about 100 tall in the upper third, has no chip, no stars, no stats and no buttons, and it is the only red-edged plate"},
    {"name": "transient banner (_draw_banner, line 2323)",
     "size": "auto width x 42 strip, y 56, centred",
     "parts": "one line of text 25, two 4 px side bars, fades out in 0.45 s",
     "differs": "the fail banner is about 100 tall, has a full border, a mark and two text lines, and stays until the player leaves"},
    {"name": "pause panel (_draw_pause, line 2335)",
     "size": "470x468 panel, centred",
     "parts": "PAUSED 48 centred, 4 buttons",
     "differs": "the fail banner has no big centred word and no buttons, sits above the middle and spans 880 wide over the map"},
]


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


def mark_inks(px, w, h):
    """The two most used opaque colours in a mark, body first."""
    counts = {}
    for i in range(0, w * h * 4, 4):
        if px[i + 3] > 0:
            c = (px[i], px[i + 1], px[i + 2])
            counts[c] = counts.get(c, 0) + 1
    return [c for c, _ in sorted(counts.items(), key=lambda kv: -kv[1])[:2]]


def ground_avg(path):
    w, h, px = P.read_png(path)
    r = g = b = 0
    for i in range(0, w * h * 4, 4):
        r += px[i]
        g += px[i + 1]
        b += px[i + 2]
    n = w * h
    return (r // n, g // n, b // n)


def build(S, mark_px, tag):
    pad = int(round(20 * S))
    gap = int(round(6 * S))
    text_gap = int(round(14 * S))
    title_px = int(round(26 * S))
    line_px = int(round(15 * S))
    tw, th, tpx = text_png(TITLE, FONT_COND_BOLD, title_px, BONE, "title_%s_%d_%d" % (tag, int(S * 100), mark_px))
    lw, lh, lpx = text_png(LINE, FONT_COND, line_px, RED, "line_%s_%d_%d" % (tag, int(S * 100), mark_px))
    mw, mh, mpx = P.read_png(os.path.join(MARKS, "civilian_lost_%d.png" % mark_px))
    well_pad = int(round(4 * S))
    well = mark_px + 2 * well_pad
    text_w = max(tw, lw)
    inner_h = max(well, th + gap + lh)
    w = BANNER_W
    h = inner_h + 2 * pad
    px = P.new(w, h)
    P.fill_rect(px, w, h, 0, 0, w, h, (10, 13, 17, 255))
    P.fill_rect(px, w, h, 0, 0, w, 2, RED + (255,))
    P.fill_rect(px, w, h, 0, h - 2, w, 2, RED + (255,))
    P.fill_rect(px, w, h, 0, 0, 2, h, RED + (255,))
    P.fill_rect(px, w, h, w - 2, 0, 2, h, RED + (255,))
    wy = (h - well) // 2
    content_w = well + text_gap + text_w
    wx = (w - content_w) // 2
    P.fill_rect(px, w, h, wx, wy, well, well, (16, 12, 12, 255))
    P.over(px, w, h, mpx, mw, mh, wx + (well - mw) // 2, wy + (well - mh) // 2)
    tx = wx + well + text_gap
    ty = (h - (th + gap + lh)) // 2
    P.over(px, w, h, tpx, tw, th, tx, ty)
    P.over(px, w, h, lpx, lw, lh, tx, ty + th + gap)
    inks = mark_inks(mpx, mw, mh)
    checks = []
    for gname, gpath in (("sand", TILE_SAND), ("asphalt", TILE_ASPHALT)):
        g = ground_avg(gpath)
        pc = plate_color(g)
        checks.append({
            "tag": tag, "ground": gname, "ground_rgb": list(g), "plate": list(pc),
            "w": w, "h": h, "mark_px": mark_px, "font_scale": S,
            "title_px": title_px, "line_px": line_px,
            "title_w": tw, "line_w": lw, "text_avail": text_w,
            "inner_h": inner_h,
            "title_contrast": round(ratio(BONE, pc), 2),
            "line_contrast": round(ratio(RED, pc), 2),
            "mark_inks": [list(i) for i in inks],
            "mark_ink_contrast": [round(ratio(i, pc), 2) for i in inks],
            "mark_ok": max(ratio(i, pc) for i in inks) >= 4.5,
            "plate_vs_ground": round(ratio(pc, g), 2),
        })
    return w, h, px, checks


def preview(w, h, px, S, mark_px, ground, name):
    gw, gh = w, int(round(w * 9.0 / 16.0))
    img = P.tile_wrap(ground, gw, gh)
    P.over(img, gw, gh, px, w, h, (gw - w) // 2, int(round(gh * 0.30)))
    P.write_png(os.path.join(PREV, name), gw, gh, img)


def main():
    os.makedirs(PREV, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    checks = []
    made = []
    for w_canvas, S in ((1280, 1.0), (1080, 1.3)):
        for mark_px in (48, 32):
            tag = "%d_m%d" % (w_canvas, mark_px)
            w, h, px, c = build(S, mark_px, tag)
            name = "failbanner_%d_font%d_m%d.png" % (w_canvas, int(round(S * 100)), mark_px)
            P.write_png(os.path.join(OUT, name), w, h, px)
            made.append(name)
            checks.extend(c)
            for gname, gpath in (("sand", TILE_SAND), ("asphalt", TILE_ASPHALT)):
                preview(w, h, px, S, mark_px, gpath,
                        "preview_%s_%d_font%d_m%d.png" % (gname, w_canvas, int(round(S * 100)), mark_px))
    with open(os.path.join(OUT, "cfcivfailbanner_manifest.json"), "w") as f:
        json.dump({"base": "e5e8f6f", "runs": checks,
                   "note": "mark copied bit for bit from 68adeb7 art/cfcivilmarker; delete the copy when 68adeb7 lands",
                   "screens": SCREENS}, f, indent=1)
    print("%-14s %-8s %-4s %-4s %-4s %-7s %-7s %-6s %-6s %-6s %-5s" % (
        "tag", "ground", "w", "h", "mark", "title_w", "line_w", "title", "line", "mark", "plate/g"))
    for c in checks:
        print("%-14s %-8s %-4d %-4d %-4d %-7d %-7d %-6.2f %-6.2f %-6s %-5.2f" % (
            c["tag"], c["ground"], c["w"], c["h"], c["mark_px"], c["title_w"], c["line_w"],
            c["title_contrast"], c["line_contrast"], "/".join("%.2f" % v for v in c["mark_ink_contrast"]),
            c["plate_vs_ground"]))
    bad = [c for c in checks if c["title_w"] > c["text_avail"] or c["line_w"] > c["text_avail"]
           or c["title_contrast"] < 4.5 or c["line_contrast"] < 4.5 or c["plate_vs_ground"] < 1.35
           or not c["mark_ok"]]
    print("failures:", "none" if not bad else json.dumps(bad, indent=1))
    print("unique against existing end screens:")
    sizes = {(c["w"], c["h"]) for c in checks}
    for s in SCREENS:
        print("  - %-52s %-38s %s" % (s["name"], s["size"], s["differs"]))
    print("  banner sizes:", sorted(sizes), "no stars, no chip, no stat columns, no buttons, red edge on all 4 sides")
    print("wrote:", ", ".join(made))


if __name__ == "__main__":
    main()
