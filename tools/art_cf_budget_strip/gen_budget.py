"""Point budget art for Counterfire, job art-cf-budget-strip.

Three sets, seeded and repeatable:

1. The points strip: 96, 144 and 192 px wide, 32 px tall, plate #24201c, a
   small spend bar inside it in each of five states (empty, ok, near, full,
   over). No text in the art: the UI sets POINTS n OF m over it.
2. Three 32x32 picker icons: budget_ok, budget_short, budget_blocked, on the
   same two pixel rim as the HUD status icons.
3. Previews at 1280 and 1080, font 1.3, on sand and asphalt.

Run from the repo root: python3 tools/art_cf_budget_strip/gen_budget.py
"""
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from pnglib import new, write_png, read_png, scale, over

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "budget")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfbudgetstrip")
TMP = os.path.join(HERE, "tmp_budget")

FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
TILE_SAND = os.path.join(ROOT, "art", "terrain", "tile_sand.png")
TILE_ASPHALT = os.path.join(ROOT, "art", "terrain", "tile_asphalt.png")

OUTLINE = (0x1a, 0x17, 0x14)
SOOT = (0x1a, 0x17, 0x14)
PLATE = (0x24, 0x20, 0x1c)
PLATE_L = (0x32, 0x2d, 0x27)
TRACK = (0x15, 0x12, 0x0f)
TRACK_L = (0x2e, 0x2a, 0x24)
BONE = (0xe2, 0xdc, 0xcb)
BONE_D = (0xb9, 0xb3, 0xa2)
MUTED = (0x94, 0x8f, 0x7e)
MUTED_D = (0x6b, 0x67, 0x5a)
AMBER = (0xc9, 0xa2, 0x5a)
AMBER_D = (0x9a, 0x7b, 0x44)
GOLD = (0xd8, 0xb2, 0x6a)
GOOD = (0x8a, 0xa3, 0x7a)
GOOD_D = (0x5f, 0x72, 0x54)
BAD = (0xb8, 0x56, 0x4a)
BAD_D = (0x7d, 0x36, 0x2e)

WIDTHS = (96, 144, 192)
STRIP_H = 32
STATES = ("empty", "ok", "near", "full", "over")
# The fill ratio each state is drawn at in the static art. The UI can pass its
# own ratio to budget_bar() and fill the well itself.
STATE_FILL = {"empty": 0.0, "ok": 0.5, "near": 0.85, "full": 1.0, "over": 1.0}
STATE_COL = {"empty": MUTED_D, "ok": GOOD, "near": GOLD, "full": GOLD, "over": BAD}
STATE_COL_D = {"empty": MUTED_D, "ok": GOOD_D, "near": AMBER_D, "full": AMBER_D, "over": BAD_D}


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


def disc(px, w, h, cx, cy, rx, ry, col, a=255):
    for dy in range(-int(ry) - 2, int(ry) + 3):
        for dx in range(-int(rx) - 2, int(rx) + 3):
            if (dx / max(rx, 0.5)) ** 2 + (dy / max(ry, 0.5)) ** 2 <= 1.0:
                put(px, w, h, cx + dx, cy + dy, col, a)


def box(px, w, h, x0, y0, bw, bh, col, ring=1):
    for y in range(y0 - ring, y0 + bh + ring):
        for x in range(x0 - ring, x0 + bw + ring):
            put(px, w, h, x, y, OUTLINE)
    for y in range(y0, y0 + bh):
        for x in range(x0, x0 + bw):
            put(px, w, h, x, y, col)


# ---------------------------------------------------------------------------
# Strip
# ---------------------------------------------------------------------------

def strip(w, state):
    """A w x 32 points strip: plate #24201c, soot edge, thin rim, spend bar."""
    h = STRIP_H
    px = new(w, h)
    # soot edge all round, plate inside
    for y in range(h):
        for x in range(w):
            edge = x < 1 or y < 1 or x >= w - 1 or y >= h - 1
            put(px, w, h, x, y, SOOT if edge else PLATE)
    # a one pixel rim in the plate light, brighter at the top, like the HUD plate
    for x in range(1, w - 1):
        put(px, w, h, x, 1, PLATE_L)
        put(px, w, h, x, h - 2, SOOT, 200)
    for y in range(1, h - 1):
        put(px, w, h, 1, y, PLATE_L, 160)
        put(px, w, h, w - 2, y, SOOT, 200)
    # the small spend bar: 4 px margin left and right, 10 px tall in the middle
    bx = 4
    bw = w - 8
    by = 11
    bh = 10
    for y in range(by - 1, by + bh + 1):
        for x in range(bx - 1, bx + bw + 1):
            put(px, w, h, x, y, SOOT)
    for y in range(by, by + bh):
        for x in range(bx, bx + bw):
            put(px, w, h, x, y, TRACK)
    for x in range(bx, bx + bw):
        put(px, w, h, x, by, TRACK_L, 170)
    # empty: a dashed well, so even with nothing picked the bar reads as a well
    if state == "empty":
        for x in range(bx + 1, bx + bw - 1):
            if (x - bx) % 6 < 3:
                put(px, w, h, x, by + bh // 2, MUTED_D, 110)
                put(px, w, h, x, by + bh // 2 - 1, MUTED_D, 70)
        return px
    col = STATE_COL[state]
    col_d = STATE_COL_D[state]
    fill = int(round(bw * STATE_FILL[state]))
    for y in range(by, by + bh):
        for x in range(bx, bx + fill):
            put(px, w, h, x, y, col if y < by + bh - 2 else col_d)
    # a light top line and a darker right cap on the fill
    for x in range(bx, bx + fill):
        put(px, w, h, x, by + 1, (min(255, col[0] + 34), min(255, col[1] + 34), min(255, col[2] + 34)))
    for y in range(by, by + bh):
        put(px, w, h, bx + fill - 1, y, col_d)
    if state == "over":
        # the dark break mark, a notch cut through the fill near the right cap,
        # same idea as the status_broken chevron break
        cx = bx + fill - 12
        for y in range(by, by + bh):
            put(px, w, h, cx + (y - by) // 3, y, OUTLINE)
            put(px, w, h, cx + (y - by) // 3 + 1, y, OUTLINE)
            put(px, w, h, cx - 6 + (bh - 1 - (y - by)) // 3, y, OUTLINE, 210)
    else:
        # a small bright tick at the fill end so the eye finds the edge
        for y in range(by + 2, by + bh - 3):
            put(px, w, h, bx + fill, y, BONE, 190)
            put(px, w, h, bx + fill - 1, y, BONE, 120)
    return px


# ---------------------------------------------------------------------------
# Icons: a coin ring on the HUD plate
# ---------------------------------------------------------------------------

def icon_plate():
    w = h = 32
    px = new(w, h)
    box(px, w, h, 2, 2, 28, 28, PLATE, 1)
    for x in range(4, 28):
        put(px, w, h, x, 3, AMBER)
        put(px, w, h, x, 28, AMBER_D)
        put(px, w, h, x, 4, AMBER, 150)
    for y in range(4, 28):
        put(px, w, h, 3, y, AMBER)
        put(px, w, h, 28, y, AMBER_D)
    for x in range(5, 27):
        put(px, w, h, x, 5, PLATE_L, 120)
    return px


def coin_ring(px, col, col_d):
    for k in range(120):
        ang = k * math.pi * 2 / 120
        put(px, 32, 32, 16 + 9.0 * math.cos(ang), 16 + 9.0 * math.sin(ang), col)
    for k in range(120):
        ang = k * math.pi * 2 / 120
        put(px, 32, 32, 16 + 7.6 * math.cos(ang), 16 + 7.6 * math.sin(ang), col_d)


def icon_ok():
    px = icon_plate()
    for k in range(120):
        ang = k * math.pi * 2 / 120
        put(px, 32, 32, 16 + 10.0 * math.cos(ang), 16 + 10.0 * math.sin(ang), AMBER)
    for k in range(120):
        ang = k * math.pi * 2 / 120
        put(px, 32, 32, 16 + 9.0 * math.cos(ang), 16 + 9.0 * math.sin(ang), AMBER_D)
    # the check sits inside the coin ring
    for i in range(4):
        put(px, 32, 32, 11 + i, 16 + i, GOOD)
        put(px, 32, 32, 11 + i, 17 + i, GOOD_D)
    for i in range(7):
        put(px, 32, 32, 15 + i, 19 - i, GOOD)
        put(px, 32, 32, 15 + i, 20 - i, GOOD_D)
    return px


def icon_short():
    px = icon_plate()
    coin_ring(px, AMBER, AMBER_D)
    # a minus in the middle: not enough
    for x in range(11, 21):
        put(px, 32, 32, x, 16, BONE)
        put(px, 32, 32, x, 17, BONE_D)
    # a dark notch cut out of the ring on the right side
    for y in range(12, 17):
        for x in range(22, 28):
            put(px, 32, 32, x - (y - 12) // 2, y, PLATE)
    for y in range(12, 17):
        put(px, 32, 32, 21 - (y - 12) // 2, y, OUTLINE, 220)
    return px


def icon_blocked():
    px = icon_plate()
    coin_ring(px, BAD, BAD_D)
    # the squad mark inside the coin: a small helmet shape, crossed by a bar
    for y in range(12, 20):
        for x in range(13, 19):
            put(px, 32, 32, x, y, MUTED)
    for x in range(12, 20):
        put(px, 32, 32, x, 12, BONE_D)
    # the thin bar across the whole coin, so it reads as blocked
    for i in range(16):
        put(px, 32, 32, 8 + i, 23 - i, OUTLINE)
        put(px, 32, 32, 9 + i, 23 - i, BAD)
        put(px, 32, 32, 8 + i, 24 - i, OUTLINE)
    return px


ICONS = {"budget_ok": icon_ok, "budget_short": icon_short, "budget_blocked": icon_blocked}


# ---------------------------------------------------------------------------
# Previews
# ---------------------------------------------------------------------------

def text_png(txt, size, color, name):
    os.makedirs(TMP, exist_ok=True)
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", FONT_COND_BOLD, "-pointsize", str(size), "-kerning", "0",
                    "label:" + txt, "PNG32:" + path], check=True)
    return read_png(path)


def tile_canvas(tile_path, w, h):
    tw, th, tpx = read_png(tile_path)
    out = new(w, h)
    for y in range(h):
        for x in range(w):
            sx = x % tw
            sy = y % th
            i = (sy * tw + sx) * 4
            j = (y * w + x) * 4
            out[j:j + 4] = tpx[i:i + 4]
    return out


def preview(name, S):
    """Two rows: sand top, asphalt bottom. Each row shows the four readouts

    POINTS 12 OF 24 (ok), 23 OF 24 (near), 24 OF 24 (full), 27 OF 24 (over),
    with the 144 px strip under the head line.
    """
    PW = 640
    ROW = 170
    W = PW
    H = ROW * 4
    out = new(W, H)
    rows = [(TILE_SAND, "ok", "POINTS 12 OF 24", GOOD),
            (TILE_SAND, "near", "POINTS 23 OF 24", GOLD),
            (TILE_ASPHALT, "full", "POINTS 24 OF 24", GOLD),
            (TILE_ASPHALT, "over", "POINTS 27 OF 24", BAD)]
    for r, (tile, state, line, col) in enumerate(rows):
        bg = tile_canvas(tile, W, ROW)
        for i in range(W * ROW):
            out[(r * ROW * W + i) * 4:(r * ROW * W + i) * 4 + 4] = bg[i * 4:i * 4 + 4]
        # the plate under the head line, 144 px wide
        st = strip(144, state)
        sx = (W - 144) // 2
        sy = r * ROW + 70
        over(out, W, H, st, 144, STRIP_H, sx, sy)
        # icon above the strip, left
        icon_name = {"ok": "budget_ok", "near": "budget_ok", "full": "budget_ok", "over": "budget_short"}[state]
        ic = ICONS[icon_name]()
        over(out, W, H, ic, 32, 32, sx - 44, sy)
        # the head line sits on the picker plate, so it reads on sand as well as
        # on asphalt, font 1.3 of the picker head size on the 1080 shot
        fsize = int(round(24 * S))
        tw, th, tpx = text_png(line, fsize, col, "p_%s_%d_%d" % (state, int(S * 100), r))
        px0 = (W - tw) // 2 - 14
        py0 = r * ROW + 22
        plate_w = tw + 28
        plate_h = th + 8
        for y in range(py0, py0 + plate_h):
            for x in range(px0, px0 + plate_w):
                edge = x < px0 + 1 or y < py0 + 1 or x >= px0 + plate_w - 1 or y >= py0 + plate_h - 1
                if 0 <= x < W and 0 <= y < H:
                    j = (y * W + x) * 4
                    c = SOOT if edge else PLATE
                    out[j:j + 3] = bytes(c)
                    out[j + 3] = 255
        over(out, W, H, tpx, tw, th, (W - tw) // 2, py0 + 4)
    os.makedirs(PREV, exist_ok=True)
    path = os.path.join(PREV, name)
    write_png(path, W, H, out)
    print("wrote", path, W, "x", H)


def main():
    os.makedirs(ART, exist_ok=True)
    for w in WIDTHS:
        for state in STATES:
            px = strip(w, state)
            path = os.path.join(ART, "strip_%d_%s.png" % (w, state))
            write_png(path, w, STRIP_H, px)
            print("wrote", path, w, "x", STRIP_H)
    for name, fn in ICONS.items():
        px = fn()
        path = os.path.join(ART, name + ".png")
        write_png(path, 32, 32, px)
        print("wrote", path, "32 x 32")
    # a contact of the art at 4x for a clear look
    parts = []
    for w in WIDTHS:
        for state in STATES:
            parts.append((w, STRIP_H, strip(w, state)))
    for name, fn in ICONS.items():
        parts.append((32, 32, fn()))
    pad = 12
    k = 4
    Wc = max(p[0] for p in parts) * k + pad * 2
    Hc = sum(p[1] * k + pad for p in parts) + pad
    out = new(Wc, Hc)
    for i in range(Wc * Hc):
        out[i * 4:i * 4 + 4] = bytes((0x3c, 0x40, 0x3e, 255))
    y = pad
    for (w, h, px) in parts:
        nw, nh, big = scale(w, h, px, k)
        over(out, Wc, Hc, big, nw, nh, pad, y)
        y += nh + pad
    os.makedirs(PREV, exist_ok=True)
    write_png(os.path.join(PREV, "contact_budget_art_4x.png"), Wc, Hc, out)
    preview("preview_budget_1280_font100.png", 1.0)
    preview("preview_budget_1080_font130.png", 1.3)


if __name__ == "__main__":
    main()
