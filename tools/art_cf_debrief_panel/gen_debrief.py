"""Debrief panel art for Counterfire, job art-cf-debrief-panel.

One script, seeded and repeatable:

1. Debrief panel frames at 320x200 and 240x150 in three states: win (bone rim,
   amber top bar), loss (muted rim, soot top bar), civ_fail (#b8564a rim, red
   top bar, the civilian limit mark in the corner). No text inside.
2. Stat row marks at 16x16 on the same small dark coin as the effect marks:
   stat_kills, stat_civ, stat_squads, stat_time, stat_points and the five
   grade pips stat_grade_1 .. stat_grade_5 (one pip state each).
3. Grade stamps at 48x48 in three states: grade_a (gold ring), grade_b (bone
   ring), grade_fail (red ring with the break mark).
4. Previews at 1280 and 1080, font 1.3: a win debrief with MISSION COMPLETE,
   the stat rows and the grade stamp, a loss debrief and the civilian failure
   debrief with CIVILIANS LOST, on sand and asphalt.

Palette: plate #24201c, soot #1a1714, bone #e2dccb, muted #948f7e, amber
#c9a25a, gold #d8b26a, good #8aa37a, bad #b8564a.

Run from the repo root: python3 tools/art_cf_debrief_panel/gen_debrief.py
"""
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from pnglib import new, write_png, read_png, scale, over

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "debrief")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfdebrief")
TMP = os.path.join(HERE, "tmp_debrief")

FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
TILE_SAND = os.path.join(ROOT, "art", "terrain", "tile_sand.png")
TILE_ASPHALT = os.path.join(ROOT, "art", "terrain", "tile_asphalt.png")

OUTLINE = (0x1a, 0x17, 0x14)
SOOT = (0x1a, 0x17, 0x14)
SOOT_L = (0x26, 0x22, 0x1e)
PLATE = (0x24, 0x20, 0x1c)
PLATE_L = (0x32, 0x2d, 0x27)
PLATE_D = (0x1c, 0x19, 0x16)
WELL = (0x14, 0x12, 0x10)
WELL_L = (0x1e, 0x1b, 0x18)
BONE = (0xe2, 0xdc, 0xcb)
BONE_D = (0xb9, 0xb3, 0xa2)
MUTED = (0x94, 0x8f, 0x7e)
MUTED_D = (0x6b, 0x67, 0x5a)
AMBER = (0xc9, 0xa2, 0x5a)
AMBER_D = (0x9a, 0x7b, 0x44)
AMBER_L = (0xe0, 0xbc, 0x74)
GOLD = (0xd8, 0xb2, 0x6a)
GOLD_L = (0xf0, 0xd6, 0x96)
GOOD = (0x8a, 0xa3, 0x7a)
GOOD_D = (0x5f, 0x72, 0x54)
BAD = (0xb8, 0x56, 0x4a)
BAD_D = (0x7d, 0x36, 0x2e)
BAD_L = (0xe8, 0x8a, 0x7a)


def put(px, w, h, x, y, col, a=255):
    x, y = int(x), int(y)
    if x < 0 or y < 0 or x >= w or y >= h or a <= 0:
        return
    i = (y * w + x) * 4
    r, g, b = col
    sa = a / 255.0
    da = px[i + 3] / 255.0
    oa = sa + da * (1.0 - sa)
    if oa <= 0.0:
        return
    for k, cv in enumerate((r, g, b)):
        px[i + k] = int((cv * sa + px[i + k] * da * (1.0 - sa)) / oa)
    px[i + 3] = int(oa * 255.0)


def rect(px, w, h, x0, y0, bw, bh, col, a=255):
    for y in range(y0, y0 + bh):
        for x in range(x0, x0 + bw):
            put(px, w, h, x, y, col, a)


def disc(px, w, h, cx, cy, rx, ry, col, a=255):
    for dy in range(-int(ry) - 2, int(ry) + 3):
        for dx in range(-int(rx) - 2, int(rx) + 3):
            if (dx / max(rx, 0.5)) ** 2 + (dy / max(ry, 0.5)) ** 2 <= 1.0:
                put(px, w, h, cx + dx, cy + dy, col, a)


def ring(px, w, h, cx, cy, r_out, r_in, col_out, col_in=None):
    col_in = col_in or PLATE
    for yy in range(int(cy - r_out) - 1, int(cy + r_out) + 2):
        for xx in range(int(cx - r_out) - 1, int(cx + r_out) + 2):
            d2 = (xx - cx) ** 2 + (yy - cy) ** 2
            if r_in ** 2 < d2 <= r_out ** 2:
                put(px, w, h, xx, yy, col_out)
            elif d2 <= r_in ** 2:
                put(px, w, h, xx, yy, col_in)


# ---------------------------------------------------------------------------
# Panels: 320x200 and 240x150, three states
# ---------------------------------------------------------------------------

def panel_state_cols(state):
    if state == "win":
        return BONE, BONE_D, AMBER_D, AMBER, AMBER_L
    if state == "civ_fail":
        return BAD, BAD_D, BAD_D, BAD, BAD_L
    # loss
    return MUTED_D, (0x4c, 0x49, 0x40), SOOT_L, MUTED_D, MUTED


def civ_mark(px, w, h, cx, cy, col=BONE, tick=BAD):
    """The small figure with a red count tick under it, 10x14 around cx, cy."""
    rect(px, w, h, cx - 1, cy - 6, 3, 3, col)
    rect(px, w, h, cx - 2, cy - 3, 5, 5, col)
    rect(px, w, h, cx - 2, cy + 2, 2, 3, BONE_D)
    rect(px, w, h, cx + 1, cy + 2, 2, 3, BONE_D)
    rect(px, w, h, cx - 4, cy + 6, 9, 2, tick)
    rect(px, w, h, cx - 1, cy + 8, 3, 2, tick)


def debrief_panel(w, h, state):
    rim, rim_d, bar, bar_l, bar_hi = panel_state_cols(state)
    px = new(w, h)
    for y in range(h):
        for x in range(w):
            edge = x == 0 or y == 0 or x == w - 1 or y == h - 1
            put(px, w, h, x, y, SOOT if edge else PLATE)
    # 1 px rim inside the soot edge, bright at the top, dark at the bottom
    for x in range(1, w - 1):
        put(px, w, h, x, 1, rim)
        put(px, w, h, x, h - 2, rim_d)
    for y in range(1, h - 1):
        put(px, w, h, 1, y, rim)
        put(px, w, h, w - 2, y, rim_d)
    # the top bar: the title plate, in the state colour
    bh = 22 if w >= 320 else 18
    rect(px, w, h, 2, 2, w - 4, bh, bar)
    for x in range(2, w - 2):
        put(px, w, h, x, 2, bar_l)
        put(px, w, h, x, 2 + bh - 1, PLATE_D)
    if state == "civ_fail":
        civ_mark(px, w, h, w - 18, 12)
        # a red corner flag over the top right too
        for i in range(7):
            put(px, w, h, w - 1 - i, 1 + i, BAD)
    # the body well: rows of stats would sit here
    wx, wy, ww, wh = 8, bh + 8, w - 16, h - bh - 20
    rect(px, w, h, wx, wy, ww, wh, WELL)
    rect(px, w, h, wx, wy, ww, 1, WELL_L)
    step = max(16, wh // 6)
    for ry in range(wy + step, wy + wh - 4, step):
        rect(px, w, h, wx + 6, ry, ww - 12, 1, (0x21, 0x1e, 0x1a))
    return px


# ---------------------------------------------------------------------------
# Stat marks, 16x16 on the small dark coin of the effect marks
# ---------------------------------------------------------------------------

def coin():
    px = new(16, 16)
    rect(px, 16, 16, 1, 1, 14, 14, PLATE, 255)
    for x in range(1, 15):
        put(px, 16, 16, x, 1, PLATE_L)
    for y in range(1, 15):
        put(px, 16, 16, 1, y, PLATE_L, 180)
    for x in range(1, 15):
        put(px, 16, 16, x, 14, SOOT, 200)
    for y in range(1, 15):
        put(px, 16, 16, 14, y, SOOT, 200)
    return px


def stat_kills():
    px = coin()
    # a target: a bone ring, an amber core and a tick at each side
    disc(px, 16, 16, 8, 8, 5.0, 5.0, BONE_D)
    disc(px, 16, 16, 8, 8, 3.4, 3.4, PLATE_D)
    disc(px, 16, 16, 8, 8, 2.0, 2.0, AMBER)
    put(px, 16, 16, 7, 7, GOLD)
    for d in (1, 2):
        put(px, 16, 16, 8 - 5 - d, 8, BONE)
        put(px, 16, 16, 8 + 4 + d, 8, BONE)
    return px


def stat_civ():
    px = coin()
    civ_mark(px, 16, 16, 8, 8, BONE, BAD)
    return px


def stat_squads():
    px = coin()
    # three chevrons, stacked down
    for k in range(3):
        y0 = 4 + k * 4
        col = AMBER if k == 0 else AMBER_D
        for i in range(3):
            rect(px, 16, 16, 5 + i, y0 + i, 2, 1, col)
            rect(px, 16, 16, 8 - i + 2, y0 + i, 2, 1, col)
        rect(px, 16, 16, 8, y0 + 3, 1, 1, col)
    return px


def stat_time():
    px = coin()
    disc(px, 16, 16, 8, 8, 5.6, 5.6, BONE_D)
    disc(px, 16, 16, 8, 8, 4.2, 4.2, PLATE_D)
    rect(px, 16, 16, 7, 5, 2, 4, BONE)
    rect(px, 16, 16, 8, 8, 3, 2, BONE)
    put(px, 16, 16, 7, 7, AMBER)
    return px


def stat_points():
    px = coin()
    # one coin on the left, a spend bar on the right
    disc(px, 16, 16, 5, 7, 3.4, 3.4, AMBER_D)
    disc(px, 16, 16, 5, 7, 2.2, 2.2, GOLD)
    put(px, 16, 16, 4, 6, GOLD_L)
    rect(px, 16, 16, 9, 5, 6, 2, PLATE_D)
    rect(px, 16, 16, 9, 5, 4, 2, GOOD)
    put(px, 16, 16, 9, 5, GOOD_D)
    rect(px, 16, 16, 9, 9, 6, 1, MUTED_D)
    return px


def stat_grade_n(n):
    px = coin()
    # five pips in a row, n of them lit in gold
    for k in range(5):
        x = 2 + k * 3
        on = k < n
        rect(px, 16, 16, x, 6, 2, 5, GOLD if on else MUTED_D)
        if on:
            put(px, 16, 16, x, 6, GOLD_L)
        else:
            put(px, 16, 16, x, 6, PLATE_D)
            put(px, 16, 16, x, 10, SOOT)
    return px


STATS = {
    "stat_kills": stat_kills,
    "stat_civ": stat_civ,
    "stat_squads": stat_squads,
    "stat_time": stat_time,
    "stat_points": stat_points,
}
for _n in range(1, 6):
    STATS["stat_grade_%d" % _n] = (lambda n=_n: stat_grade_n(n))


# ---------------------------------------------------------------------------
# Grade stamps, 48x48
# ---------------------------------------------------------------------------

def grade_stamp(state):
    w = h = 48
    px = new(w, h)
    if state == "grade_a":
        rim, rim_d, hi, deep = GOLD, AMBER_D, GOLD_L, AMBER
    elif state == "grade_b":
        rim, rim_d, hi, deep = BONE, BONE_D, (0xf2, 0xec, 0xdc), MUTED
    else:
        rim, rim_d, hi, deep = BAD, BAD_D, BAD_L, (0x5a, 0x24, 0x1f)
    for y in range(h):
        for x in range(w):
            edge = x == 0 or y == 0 or x == w - 1 or y == h - 1
            put(px, w, h, x, y, SOOT if edge else PLATE)
    # 2 px rim inside the soot edge
    for x in range(1, w - 1):
        put(px, w, h, x, 1, rim)
        put(px, w, h, x, 2, hi if state != "grade_fail" else rim)
        put(px, w, h, x, h - 2, rim_d)
        put(px, w, h, x, h - 3, deep)
    for y in range(1, h - 1):
        put(px, w, h, 1, y, rim)
        put(px, w, h, 2, y, hi if state != "grade_fail" else rim)
        put(px, w, h, w - 2, y, rim_d)
        put(px, w, h, w - 3, y, deep)
    # the inner ring, a pixel circle in the state colour
    ring(px, w, h, 23.5, 23.5, 16.5, 14.5, rim, PLATE_D)
    for k in range(40):
        ang = k * math.pi * 2 / 40
        put(px, w, h, 23.5 + 15.5 * math.cos(ang), 23.5 + 15.5 * math.sin(ang), hi, 160)
    if state == "grade_a":
        # three stacked chevrons up in gold
        for k in range(3):
            y0 = 15 + k * 6
            for i in range(5):
                rect(px, w, h, 23 - i, y0 + i - k * 0, 2, 2, GOLD)
                rect(px, w, h, 23 + i, y0 + i, 2, 2, GOLD)
            put(px, w, h, 23, y0, GOLD_L)
            put(px, w, h, 24, y0, GOLD_L)
    elif state == "grade_b":
        # two chevrons up in bone
        for k in range(2):
            y0 = 19 + k * 8
            for i in range(5):
                rect(px, w, h, 23 - i, y0 + i, 2, 2, BONE)
                rect(px, w, h, 23 + i, y0 + i, 2, 2, BONE)
    else:
        # the break mark through the ring: two slanted halves with a gap
        for k in range(22):
            y = 12 + k
            x = 23 + (k - 11) // 2
            if 20 <= k <= 25:
                continue
            rect(px, w, h, x, y, 2, 1, BAD)
            put(px, w, h, x - 1, y, BAD_L if k < 11 else BAD_D)
        rect(px, w, h, 18, 23, 12, 2, SOOT)
        rect(px, w, h, 21, 25, 7, 2, BAD_D)
    return px


STAMPS = {"grade_a": "grade_a", "grade_b": "grade_b", "grade_fail": "grade_fail"}


# ---------------------------------------------------------------------------
# Previews
# ---------------------------------------------------------------------------

def text_png(txt, size, color, name, font=FONT_COND_BOLD):
    os.makedirs(TMP, exist_ok=True)
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0",
                    "label:" + txt, "PNG32:" + path], check=True)
    return read_png(path)


def tile_canvas(tile_path, w, h):
    tw, th, tpx = read_png(tile_path)
    out = new(w, h)
    for y in range(h):
        for x in range(w):
            i = ((y % th) * tw + (x % tw)) * 4
            j = (y * w + x) * 4
            out[j:j + 4] = tpx[i:i + 4]
    return out


def draw_text_at(dst, dw, dh, txt, size, color, x, y, name, font=FONT_COND_BOLD):
    tw, th, tpx = text_png(txt, size, color, name, font)
    over(dst, dw, dh, tpx, tw, th, x, y)
    return tw, th


def preview(name, S, tile_path):
    W, H = 720, 560
    out = tile_canvas(tile_path, W, H)
    sz = int(round(20 * S))
    sz_s = int(round(14 * S))
    sz_xs = int(round(12 * S))
    win_x, win_y = 20, 16
    loss_x, loss_y = 372, 16

    def stat_row(px_x, py_y, ic, label, val, col_label, col_val):
        mark = STATS[ic]()
        over(out, W, H, mark, 16, 16, px_x, py_y)
        draw_text_at(out, W, H, label, sz_s, col_label, px_x + 24, py_y + 1, name + "_lbl" + label.replace(" ", ""))
        draw_text_at(out, W, H, val, sz_s, col_val, px_x + 178, py_y + 1, name + "_val" + label.replace(" ", ""))

    # the win debrief, full 320x200
    win = debrief_panel(320, 200, "win")
    over(out, W, H, win, 320, 200, win_x, win_y)
    draw_text_at(out, W, H, "MISSION COMPLETE", sz, AMBER_L, win_x + 24, win_y + 5, name + "_win_t")
    rows = [("stat_kills", "HOSTILES DOWN", "18"), ("stat_civ", "CIVILIANS LOST", "1 / 2"),
            ("stat_squads", "SQUADS FIELDED", "4"), ("stat_time", "TIME", "04:12"),
            ("stat_points", "POINTS SPENT", "14 / 16")]
    ry = win_y + 36
    for ic, label, val in rows:
        stat_row(win_x + 22, ry, ic, label, val, BONE_D, BONE)
        ry += 26
    stamp = grade_stamp("grade_a")
    over(out, W, H, stamp, 48, 48, win_x + 254, win_y + 126)

    # the loss debrief, 320x200
    loss = debrief_panel(320, 200, "loss")
    over(out, W, H, loss, 320, 200, loss_x, loss_y)
    draw_text_at(out, W, H, "MISSION FAILED", sz, MUTED, loss_x + 24, loss_y + 5, name + "_loss_t")
    for i, (ic, label, val) in enumerate([("stat_kills", "HOSTILES DOWN", "6"),
                                          ("stat_civ", "CIVILIANS LOST", "0 / 2"),
                                          ("stat_time", "TIME", "01:48"),
                                          ("stat_points", "POINTS SPENT", "8 / 12")]):
        stat_row(loss_x + 22, loss_y + 36 + i * 26, ic, label, val, MUTED, BONE_D)
    st_f = grade_stamp("grade_fail")
    over(out, W, H, st_f, 48, 48, loss_x + 254, loss_y + 126)

    # the civilian failure debrief, 240x150
    cx, cy = 20, 232
    cf = debrief_panel(240, 150, "civ_fail")
    over(out, W, H, cf, 240, 150, cx, cy)
    draw_text_at(out, W, H, "CIVILIANS LOST", int(round(17 * S)), BAD_L, cx + 24, cy + 2, name + "_civ_t")
    for i, (ic, label, val) in enumerate([("stat_civ", "CIVILIANS LOST", "4 / 2"),
                                          ("stat_kills", "HOSTILES DOWN", "11"),
                                          ("stat_time", "TIME", "02:30")]):
        mark = STATS[ic]()
        over(out, W, H, mark, 16, 16, cx + 18, cy + 28 + i * 26)
        draw_text_at(out, W, H, label, sz_s, BONE_D, cx + 42, cy + 29 + i * 26, name + "_c_" + ic)
        draw_text_at(out, W, H, val, sz_s, BAD_L, cx + 158, cy + 29 + i * 26, name + "_cv_" + ic)
    # a caption under each frame
    draw_text_at(out, W, H, "320 x 200  WIN", sz_xs, OUTLINE, win_x, win_y + 206, name + "_cap1")
    draw_text_at(out, W, H, "320 x 200  LOSS", sz_xs, OUTLINE, loss_x, loss_y + 206, name + "_cap2")
    draw_text_at(out, W, H, "240 x 150  CIV FAIL", sz_xs, OUTLINE, cx, cy + 156, name + "_cap3")

    # the stat marks and the three grade stamps, on their own plate at right
    px0, py0 = 372, 240
    for pw in range(px0, px0 + 320):
        for ph in range(py0, py0 + 300):
            j = (ph * W + pw) * 4
            out[j:j + 3] = bytes(PLATE)
            out[j + 3] = 255
    for xx in range(px0, px0 + 320):
        put(out, W, H, xx, py0, PLATE_L)
        put(out, W, H, xx, py0 + 299, SOOT)
    for yy in range(py0, py0 + 300):
        put(out, W, H, px0, yy, PLATE_L)
        put(out, W, H, px0 + 319, yy, SOOT)
    draw_text_at(out, W, H, "STAT MARKS", sz_xs, MUTED, px0 + 12, py0 + 8, name + "_strip_h1")
    marks = ["stat_kills", "stat_civ", "stat_squads", "stat_time", "stat_points",
             "stat_grade_1", "stat_grade_2", "stat_grade_4", "stat_grade_5"]
    for i, mk in enumerate(marks):
        m = STATS[mk]()
        over(out, W, H, m, 16, 16, px0 + 12 + (i % 5) * 60, py0 + 28 + (i // 5) * 24)
    draw_text_at(out, W, H, "GRADE STAMPS", sz_xs, MUTED, px0 + 12, py0 + 92, name + "_strip_h2")
    for i, stn in enumerate(("grade_a", "grade_b", "grade_fail")):
        st = grade_stamp(stn)
        over(out, W, H, st, 48, 48, px0 + 16 + i * 96, py0 + 112)
    draw_text_at(out, W, H, "A", sz_s, GOLD, px0 + 34, py0 + 166, name + "_sa")
    draw_text_at(out, W, H, "B", sz_s, BONE, px0 + 130, py0 + 166, name + "_sb")
    draw_text_at(out, W, H, "FAIL", sz_s, BAD_L, px0 + 210, py0 + 166, name + "_sf")
    draw_text_at(out, W, H, "SIZES: PANELS 320 x 200 AND 240 x 150", sz_xs, MUTED, px0 + 12, py0 + 232, name + "_strip_h3")
    draw_text_at(out, W, H, "MARKS 16 x 16, STAMPS 48 x 48", sz_xs, MUTED, px0 + 12, py0 + 252, name + "_strip_h4")
    os.makedirs(PREV, exist_ok=True)
    path = os.path.join(PREV, name)
    write_png(path, W, H, out)
    print("wrote", path, W, "x", H)


def contact(parts, k, path, bg=(0x3c, 0x40, 0x3e)):
    pad = 12
    Wc = max(p[0] for p in parts) * k + pad * 2
    Hc = sum(p[1] * k + pad for p in parts) + pad
    out = new(Wc, Hc)
    for i in range(Wc * Hc):
        out[i * 4:i * 4 + 4] = bytes((bg[0], bg[1], bg[2], 255))
    y = pad
    for (w, h, px) in parts:
        nw, nh, big = scale(w, h, px, k)
        over(out, Wc, Hc, big, nw, nh, pad, y)
        y += nh + pad
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_png(path, Wc, Hc, out)
    print("wrote", path, Wc, "x", Hc)


def main():
    os.makedirs(ART, exist_ok=True)
    panels = []
    for w, h in ((320, 200), (240, 150)):
        for state in ("win", "loss", "civ_fail"):
            p = debrief_panel(w, h, state)
            nm = "debrief_%s_%d.png" % (state, w)
            write_png(os.path.join(ART, nm), w, h, p)
            panels.append((w, h, p))
    print("wrote", len(panels), "panel frames")
    stat_list = []
    for name in ("stat_kills", "stat_civ", "stat_squads", "stat_time", "stat_points",
                 "stat_grade_1", "stat_grade_2", "stat_grade_3", "stat_grade_4", "stat_grade_5"):
        p = STATS[name]()
        write_png(os.path.join(ART, name + ".png"), 16, 16, p)
        stat_list.append((16, 16, p))
    print("wrote", len(stat_list), "stat marks")
    stamps = []
    for st in ("grade_a", "grade_b", "grade_fail"):
        p = grade_stamp(st)
        write_png(os.path.join(ART, st + ".png"), 48, 48, p)
        stamps.append((48, 48, p))
    print("wrote", len(stamps), "grade stamps")
    contact(stat_list, 8, os.path.join(PREV, "contact_debrief_stats_8x.png"))
    contact(stamps, 5, os.path.join(PREV, "contact_debrief_stamps_5x.png"))
    contact(panels, 2, os.path.join(PREV, "contact_debrief_panels_2x.png"))
    preview("preview_debrief_1280_font100_sand.png", 1.0, TILE_SAND)
    preview("preview_debrief_1080_font130_sand.png", 1.3, TILE_SAND)
    preview("preview_debrief_1080_font130_asphalt.png", 1.3, TILE_ASPHALT)


if __name__ == "__main__":
    main()
