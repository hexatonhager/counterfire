"""Briefing card art for Counterfire, job art-cf-briefing-card.

One script, seeded and repeatable:

1. Map card frames at 192x120 and 256x160 in three states: plain (soot edge,
   1 px bone rim), picked (2 px amber rim and a corner slash at the top right),
   locked (muted, with a dark break mark on the left edge). No text inside.
2. Objective icons, 32x32 and 16x16: obj_hold, obj_take, obj_escort,
   obj_survive, obj_civ_safe, obj_civ_limit.
3. The points budget line icon, 24x24, budget_line.
4. Previews at 1280 and 1080, font 1.3: three map cards, one picked, one
   locked, with the objective row under each, on sand and asphalt.

Palette: the HUD set plate #24201c, soot #1a1714, bone #e2dccb, muted #948f7e,
amber #c9a25a, gold #d8b26a, good #8aa37a, bad #b8564a.

Run from the repo root: python3 tools/art_cf_briefing_card/gen_brief.py
"""
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from pnglib import new, write_png, read_png, scale, over

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "briefing")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfbrief")
TMP = os.path.join(HERE, "tmp_brief")

FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_REG = os.path.join(ROOT, "assets", "fonts", "Barlow-Regular.ttf")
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
GOLD = (0xd8, 0xb2, 0x6a)
GOOD = (0x8a, 0xa3, 0x7a)
GOOD_D = (0x5f, 0x72, 0x54)
BAD = (0xb8, 0x56, 0x4a)
BAD_D = (0x7d, 0x36, 0x2e)
STEEL = (0x5a, 0x5e, 0x60)
STEEL_D = (0x36, 0x39, 0x3b)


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


def box(px, w, h, x0, y0, bw, bh, col, ring=1):
    for y in range(y0 - ring, y0 + bh + ring):
        for x in range(x0 - ring, x0 + bw + ring):
            put(px, w, h, x, y, OUTLINE)
    rect(px, w, h, x0, y0, bw, bh, col)


def half(px, w, h, k=2):
    nw = w // k
    nh = h // k
    out = new(nw, nh)
    for y in range(nh):
        for x in range(nw):
            si = ((y * k) * w + x * k) * 4
            di = (y * nw + x) * 4
            out[di:di + 4] = px[si:si + 4]
    return out


def plate32(rim=AMBER, rim_d=AMBER_D, rim_l=None):
    w = h = 32
    px = new(w, h)
    box(px, w, h, 2, 2, 28, 28, PLATE, 1)
    rim_l = rim_l or rim
    for x in range(4, 28):
        put(px, w, h, x, 3, rim_l)
        put(px, w, h, x, 28, rim_d)
        put(px, w, h, x, 4, rim_l, 150)
    for y in range(4, 28):
        put(px, w, h, 3, y, rim_l)
        put(px, w, h, 28, y, rim_d)
    for x in range(5, 27):
        put(px, w, h, x, 5, PLATE_L, 120)
    return px


# ---------------------------------------------------------------------------
# Map card frames: 192x120 and 256x160, three states, no text inside.
# ---------------------------------------------------------------------------

def map_frame(w, h, state):
    px = new(w, h)
    # plate fill, soot edge all round
    for y in range(h):
        for x in range(w):
            edge = x == 0 or y == 0 or x == w - 1 or y == h - 1
            put(px, w, h, x, y, SOOT if edge else PLATE)
    # the inner well: the map art would sit here
    wx, wy, ww, wh = 4, 4, w - 8, h - 8
    rect(px, w, h, wx, wy, ww, wh, WELL)
    rect(px, w, h, wx, wy, ww, 1, WELL_L)
    # faint map read: a horizon line and two blocks, so the well is not a hole
    # a faint street grid and three blocks, so the well reads as a map, no text
    for gx in (int(ww * 0.18), int(ww * 0.52), int(ww * 0.86)):
        rect(px, w, h, wx + gx, wy + 2, 1, wh - 4, (0x20, 0x1d, 0x19))
    for gy in (int(wh * 0.30), int(wh * 0.62)):
        rect(px, w, h, wx + 2, wy + gy, ww - 4, 1, (0x20, 0x1d, 0x19))
    for bx, by, bw, bh in ((int(ww * 0.08), int(wh * 0.16), max(6, w // 9), max(4, h // 8)),
                           (int(ww * 0.30), int(wh * 0.38), max(8, w // 7), max(5, h // 7)),
                           (int(ww * 0.60), int(wh * 0.12), max(6, w // 10), max(4, h // 9))):
        rect(px, w, h, wx + bx, wy + by, bw, bh, (0x23, 0x20, 0x1c))
        put(px, w, h, wx + bx, wy + by, (0x2c, 0x28, 0x23))
        put(px, w, h, wx + bx + bw - 1, wy + by, (0x2c, 0x28, 0x23))
    if state == "picked":
        # 2 px amber rim inside the soot edge, bright at the top and left
        for x in range(1, w - 1):
            put(px, w, h, x, 1, AMBER)
            put(px, w, h, x, 2, AMBER_D)
            put(px, w, h, x, h - 2, AMBER_D)
            put(px, w, h, x, h - 3, (0x22, 0x1e, 0x19))
        for y in range(1, h - 1):
            put(px, w, h, 1, y, AMBER)
            put(px, w, h, 2, y, AMBER_D)
            put(px, w, h, w - 2, y, AMBER_D)
            put(px, w, h, w - 3, y, (0x22, 0x1e, 0x19))
        # corner slash, two strokes, top right, like the garage menus
        for i in range(9):
            put(px, w, h, w - 16 + i, 4 + i, GOLD)
            put(px, w, h, w - 15 + i, 4 + i, AMBER_D)
            put(px, w, h, w - 17 + i, 4 + i, SOOT)
        put(px, w, h, w - 15, 5, BONE)
        put(px, w, h, w - 15, 6, BONE)
    elif state == "locked":
        # muted edge: no bright rim, the well is dimmer, and a break mark sits
        # on the left edge so a locked card reads at a glance
        for x in range(1, w - 1):
            put(px, w, h, x, 1, MUTED_D, 170)
            put(px, w, h, x, h - 2, SOOT)
        for y in range(1, h - 1):
            put(px, w, h, 1, y, MUTED_D, 170)
            put(px, w, h, w - 2, y, SOOT)
        for x in range(wx, wx + ww):
            for y in range(wy, wy + wh):
                put(px, w, h, x, y, SOOT, 120)
        my0 = h // 2 - max(8, h // 8)
        my1 = h // 2 + max(8, h // 8)
        rect(px, w, h, 1, my0, 5, my1 - my0, SOOT)
        for i in range(my1 - my0):
            y = my0 + i
            cut = abs(i - (my1 - my0) // 2)
            rect(px, w, h, 1 + (cut // 2), y, 4 - (cut // 2), 1, BAD_D)
            put(px, w, h, 1 + (cut // 2), y, BAD)
    else:
        # plain: 1 px bone rim inside the soot edge
        for x in range(1, w - 1):
            put(px, w, h, x, 1, BONE)
            put(px, w, h, x, h - 2, BONE_D)
        for y in range(1, h - 1):
            put(px, w, h, 1, y, BONE)
            put(px, w, h, w - 2, y, BONE_D)
    return px


# ---------------------------------------------------------------------------
# Objective icons, 32x32. Plate and two pixel rim, same as the HUD icons.
# ---------------------------------------------------------------------------

def obj_hold():
    px = plate32()
    # a shield with a line under it: flat top, straight sides, pointed bottom
    rows = []
    for y in range(8, 22):
        if y < 16:
            half_w = 7
        else:
            half_w = 7 - (y - 15)
        rows.append((y, max(half_w, 0)))
    for y, hw in rows:
        rect(px, 32, 32, 16 - hw, y, hw * 2, 1, PLATE_D)
    for y, hw in rows:
        put(px, 32, 32, 16 - hw, y, BONE)
        put(px, 32, 32, 16 + hw - 1, y, BONE)
        put(px, 32, 32, 16 - hw + 1, y, BONE_D, 120)
    rect(px, 32, 32, 9, 8, 14, 2, BONE)
    put(px, 32, 32, 9, 9, BONE_D)
    put(px, 32, 32, 22, 9, BONE_D)
    # a held ground bar inside the shield
    rect(px, 32, 32, 12, 13, 8, 2, GOOD)
    rect(px, 32, 32, 12, 15, 8, 1, GOOD_D)
    rect(px, 32, 32, 14, 10, 4, 1, GOOD_D)
    # the line under the shield
    rect(px, 32, 32, 9, 24, 14, 2, BONE_D)
    put(px, 32, 32, 9, 24, BONE)
    return px


def obj_take():
    px = plate32()
    # a flag on a pole, with a chevron over the pennant
    rect(px, 32, 32, 10, 7, 2, 17, BONE_D)
    put(px, 32, 32, 10, 7, BONE)
    # the pennant: a triangle out to the right
    for x in range(12, 24):
        for y in range(8, 20):
            if x - 12 < (10 - abs(y - 13)):
                put(px, 32, 32, x, y, GOOD if y < 12 else GOOD_D)
    for y in range(8, 19):
        put(px, 32, 32, 12, y, GOOD)
    # the chevron: a clean > in bone, sitting inside the pennant
    for i in range(3):
        rect(px, 32, 32, 15 + i, 13 - i, 2, 1, BONE)
        rect(px, 32, 32, 15 + i, 13 + i, 2, 1, BONE)
    rect(px, 32, 32, 18, 12, 2, 2, BONE)
    rect(px, 32, 32, 7, 24, 12, 2, MUTED_D)
    put(px, 32, 32, 7, 24, MUTED)
    return px


def obj_escort():
    px = plate32()
    # two figures with an arrow between them
    for fx, col in ((8, MUTED), (23, BONE)):
        rect(px, 32, 32, fx, 10, 3, 3, col)
        rect(px, 32, 32, fx - 1, 13, 5, 6, col)
        rect(px, 32, 32, fx - 1, 19, 2, 4, MUTED_D if col is MUTED else BONE_D)
        rect(px, 32, 32, fx + 2, 19, 2, 4, MUTED_D if col is MUTED else BONE_D)
    # the arrow: a 2 px shaft with a real head
    for x in range(13, 21):
        put(px, 32, 32, x, 15, AMBER)
        put(px, 32, 32, x, 16, AMBER_D)
    for i in range(4):
        put(px, 32, 32, 20 + i, 14 - i, AMBER)
        put(px, 32, 32, 21 + i, 14 - i, AMBER_D)
        put(px, 32, 32, 20 + i, 17 + i, AMBER)
        put(px, 32, 32, 21 + i, 17 + i, AMBER_D)
    return px


def pixel_circle(px, w, h, cx, cy, r, col, thick=1):
    """A hard pixel ring: horizontal runs, no scattered dots."""
    for y in range(-r - 1, r + 2):
        span = r * r - y * y
        if span < 0:
            continue
        run = int(math.sqrt(span))
        for t in range(thick):
            rect(px, w, h, cx - run, cy + y + t * 0, run * 2 + 1, 1, col)
        for t in range(thick):
            rect(px, w, h, cx - run, cy + y + t, 1, 1, col)
            rect(px, w, h, cx + run, cy + y + t, 1, 1, col)


def obj_survive():
    px = plate32()
    # a clock face: solid pixel rim, four ticks, two hands
    disc(px, 32, 32, 16, 16, 9.4, 9.4, BONE_D)
    disc(px, 32, 32, 16, 16, 7.6, 7.6, PLATE_D)
    for yy in range(6, 27):
        put(px, 32, 32, 16, yy, PLATE_D)
    for d in (8, 6):
        put(px, 32, 32, 16, 16 - 9, MUTED)
        put(px, 32, 32, 16, 16 + 8, MUTED)
        put(px, 32, 32, 16 - 9, 16, MUTED)
        put(px, 32, 32, 16 + 8, 16, MUTED)
        break
    # minute hand up, hour hand right, both 2 px near the centre
    rect(px, 32, 32, 15, 9, 2, 7, BONE)
    for i in range(5):
        put(px, 32, 32, 16 + i, 16 + (i // 3), BONE)
        put(px, 32, 32, 16 + i, 17 + (i // 3), BONE_D)
    put(px, 32, 32, 16, 16, AMBER)
    put(px, 32, 32, 17, 16, AMBER_D)
    return px


def civ_figure(px, cx, top, col, dark):
    rect(px, 32, 32, cx - 1, top, 3, 3, col)
    rect(px, 32, 32, cx - 2, top + 3, 5, 6, col)
    rect(px, 32, 32, cx - 2, top + 9, 2, 3, dark)
    rect(px, 32, 32, cx + 1, top + 9, 2, 3, dark)


def obj_civ_safe():
    px = plate32()
    # a figure inside a closed good green ring, drawn in hard runs
    disc(px, 32, 32, 16, 16, 11.2, 11.2, GOOD_D)
    disc(px, 32, 32, 16, 16, 10.0, 10.0, PLATE)
    for yy in range(4, 29):
        for xx in range(4, 29):
            if (xx - 16) ** 2 + (yy - 16) ** 2 <= 11.2 ** 2 and (xx - 16) ** 2 + (yy - 16) ** 2 > 10.0 ** 2:
                put(px, 32, 32, xx, yy, (0xa6, 0xc2, 0x92) if yy < 16 else GOOD)
    put(px, 32, 32, 16, 4, BONE, 200)
    civ_figure(px, 16, 9, BONE, BONE_D)
    return px


def obj_civ_limit():
    px = plate32()
    # the same figure, with a red count tick under it
    civ_figure(px, 16, 6, BONE, BONE_D)
    rect(px, 32, 32, 9, 21, 14, 2, PLATE_D)
    for x in range(9, 23):
        put(px, 32, 32, x, 21, BAD if (x // 2) % 2 else BAD_D)
        put(px, 32, 32, x, 22, BAD_D)
    rect(px, 32, 32, 15, 23, 2, 3, BAD)
    put(px, 32, 32, 15, 23, (0xe8, 0x8a, 0x7a))
    return px


OBJ = {
    "obj_hold": obj_hold,
    "obj_take": obj_take,
    "obj_escort": obj_escort,
    "obj_survive": obj_survive,
    "obj_civ_safe": obj_civ_safe,
    "obj_civ_limit": obj_civ_limit,
}


def budget_line():
    """24x24: a spend line for the briefing. Two stacked coins and a bar."""
    w = h = 24
    px = new(w, h)
    box(px, w, h, 1, 1, 22, 22, PLATE, 1)
    for x in range(3, 21):
        put(px, w, h, x, 2, AMBER_D)
        put(px, w, h, x, 21, AMBER_D)
    for y in range(3, 21):
        put(px, w, h, 2, y, AMBER_D)
        put(px, w, h, 21, y, AMBER_D)
    # two coins at the left
    for cy in (8, 12, 16):
        disc(px, w, h, 8, cy, 3.2, 2.0, AMBER_D)
        disc(px, w, h, 8, cy - 1, 3.2, 1.6, GOLD)
        put(px, w, h, 7, cy - 2, BONE, 200)
    # the spend bar at the right
    rect(px, w, h, 13, 12, 8, 3, PLATE_D)
    rect(px, w, h, 13, 12, 5, 3, GOOD)
    put(px, w, h, 13, 12, GOOD_D)
    rect(px, w, h, 13, 16, 8, 1, MUTED_D)
    return px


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


def panel(dst, dw, dh, x, y, w, h, fill=PLATE, rim=None):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if 0 <= xx < dw and 0 <= yy < dh:
                edge = xx == x or yy == y or xx == x + w - 1 or yy == y + h - 1
                j = (yy * dw + xx) * 4
                c = SOOT if edge else fill
                dst[j:j + 3] = bytes(c)
                dst[j + 3] = 255
    if rim:
        for xx in range(x + 1, x + w - 1):
            for yy in (y + 1, y + h - 2):
                j = (yy * dw + xx) * 4
                dst[j:j + 3] = bytes(rim)
                dst[j + 3] = 255


def preview(name, S, tile_path):
    """The briefing panel: three map cards (plain, picked, locked), the
    objective row under each, the spend line with its cost and the GO row.
    Font scale S (1.0 on the 1280 shot, 1.3 on the 1080 shot).
    """
    W, H = 720, 500
    out = tile_canvas(tile_path, W, H)
    sz = int(round(20 * S))
    sz_s = int(round(15 * S))
    sz_xs = int(round(12 * S))
    panel(out, W, H, 20, 16, W - 40, H - 32)
    draw_text_at(out, W, H, "MISSION BRIEFING", sz, BONE, 40, 30, name + "_head")
    draw_text_at(out, W, H, "PICK A MAP", sz_xs, MUTED, 40, 56, name + "_sub")
    cards = [
        (map_frame(192, 120, "plain"), "192", "plain", False),
        (map_frame(192, 120, "picked"), "192", "picked", True),
        (map_frame(192, 120, "locked"), "192", "locked", False),
    ]
    cx = 40
    label_x = [cx, cx + 208, cx + 416]
    for i, (cp, cwid, state, picked) in enumerate(cards):
        over(out, W, H, cp, 192, 120, label_x[i], 78)
        nm = name + "_card_" + state
        if picked:
            draw_text_at(out, W, H, "HARBOUR WATCH", sz_s, BONE, label_x[i] + 4, 78 + 6, nm + "_t")
            draw_text_at(out, W, H, "TAKE  ·  4 PTS", sz_xs, AMBER, label_x[i] + 4, 78 + 30, nm + "_o")
        elif state == "locked":
            draw_text_at(out, W, H, "PAPER VAULT", sz_s, MUTED, label_x[i] + 10, 78 + 6, nm + "_t")
            draw_text_at(out, W, H, "LOCKED", sz_xs, BAD, label_x[i] + 10, 78 + 30, nm + "_o")
        else:
            draw_text_at(out, W, H, "HIGH WIRE", sz_s, BONE_D, label_x[i] + 4, 78 + 6, nm + "_t")
            draw_text_at(out, W, H, "HOLD  ·  3 PTS", sz_xs, MUTED, label_x[i] + 4, 78 + 30, nm + "_o")
        # the objective row under the card, two by two, on the plate so it
        # reads on both grounds
        ry = 78 + 120 + 4
        panel(out, W, H, label_x[i], ry, 192, 46)
        names = [("obj_hold", "HOLD"), ("obj_take", "TAKE"), ("obj_escort", "ESCORT"), ("obj_survive", "SURVIVE")]
        for j, (ic, label) in enumerate(names):
            icp = OBJ[ic]()
            icp16 = half(icp, 32, 32)
            ox = label_x[i] + 10 + (j % 2) * 96
            oy = ry + 6 + (j // 2) * 20
            over(out, W, H, icp16, 16, 16, ox, oy)
            draw_text_at(out, W, H, label, sz_xs, BONE if picked else BONE_D,
                         ox + 22, oy + 1, nm + "_" + label)
    # the objective strip with the two civilian objectives, in full size
    sy = 78 + 120 + 60
    panel(out, W, H, 40, sy, W - 80, 52)
    draw_text_at(out, W, H, "OBJECTIVE", sz_xs, MUTED, 52, sy + 6, name + "_objhead")
    for j, (ic, label) in enumerate((("obj_civ_safe", "CIV SAFE"), ("obj_civ_limit", "CIV LIMIT"))):
        icp = OBJ[ic]()
        over(out, W, H, icp, 32, 32, 52 + j * 210, sy + 16)
        draw_text_at(out, W, H, label, sz_s, BONE, 92 + j * 210, sy + 22, name + "_" + label.replace(" ", ""))
    # the spend row: the budget line icon, the spend, and the GO plate
    py = sy + 64
    panel(out, W, H, 40, py, W - 80, 60)
    bl = budget_line()
    over(out, W, H, bl, 24, 24, 52, py + 18)
    draw_text_at(out, W, H, "SPEND 4 OF 6 PTS", sz_s, BONE, 86, py + 20, name + "_spend")
    panel(out, W, H, 470, py + 12, 170, 36, AMBER_D, AMBER)
    draw_text_at(out, W, H, "DEPLOY", sz, BONE, 512, py + 16, name + "_go")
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
    cards = []
    for w, h in ((192, 120), (256, 160)):
        for state in ("plain", "picked", "locked"):
            p = map_frame(w, h, state)
            nm = "frame_%s_%d.png" % (state, w)
            write_png(os.path.join(ART, nm), w, h, p)
            cards.append((w, h, p))
    print("wrote", len(cards), "map frames")
    icons32 = []
    for name, fn in OBJ.items():
        p = fn()
        write_png(os.path.join(ART, name + "_32.png"), 32, 32, p)
        p16 = half(p, 32, 32)
        write_png(os.path.join(ART, name + "_16.png"), 16, 16, p16)
        icons32.append((32, 32, p))
    print("wrote", 2 * len(icons32), "objective icons")
    bl = budget_line()
    write_png(os.path.join(ART, "budget_line.png"), 24, 24, bl)
    print("wrote budget line")
    contact(icons32, 6, os.path.join(PREV, "contact_brief_objectives_32_6x.png"))
    contact(cards, 3, os.path.join(PREV, "contact_brief_cards_3x.png"))
    contact([(24, 24, bl)], 8, os.path.join(PREV, "contact_brief_budget_line_8x.png"))
    preview("preview_brief_1280_font100_sand.png", 1.0, TILE_SAND)
    preview("preview_brief_1080_font130_sand.png", 1.3, TILE_SAND)
    preview("preview_brief_1080_font130_asphalt.png", 1.3, TILE_ASPHALT)


if __name__ == "__main__":
    main()
