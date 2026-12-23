"""Attachment art for Counterfire, job art-cf-attach-icons.

One script, seeded and repeatable:

1. Scope icons, 32x32 and 16x16: scope_iron, scope_acog, scope_thermal,
   scope_none.
2. Gear icons, 32x32 and 16x16: gear_sling, gear_laser, gear_suppressor,
   gear_bipod, gear_mount, gear_none.
3. Slot frames 96x32 and 128x32, empty (dashed well) and filled (1 px bone rim).
4. Effect marks, 16x16: eff_range, eff_accuracy, eff_spot.
5. Previews at 1280 and 1080, font 1.3, on sand and asphalt.

Palette: the HUD set plate #24201c, soot #1a1714, bone #e2dccb, muted #948f7e,
amber #c9a25a, gold #d8b26a, good #8aa37a, bad #b8564a, cold lens #7fb3c8.

Run from the repo root: python3 tools/art_cf_attach_icons/gen_attach.py
"""
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from pnglib import new, write_png, read_png, scale, over

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "attach")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfattach")
TMP = os.path.join(HERE, "tmp_attach")

FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_REG = os.path.join(ROOT, "assets", "fonts", "Barlow-Regular.ttf")
TILE_SAND = os.path.join(ROOT, "art", "terrain", "tile_sand.png")
TILE_ASPHALT = os.path.join(ROOT, "art", "terrain", "tile_asphalt.png")

OUTLINE = (0x1a, 0x17, 0x14)
SOOT = (0x1a, 0x17, 0x14)
PLATE = (0x24, 0x20, 0x1c)
PLATE_L = (0x32, 0x2d, 0x27)
BONE = (0xe2, 0xdc, 0xcb)
BONE_D = (0xb9, 0xb3, 0xa2)
MUTED = (0x94, 0x8f, 0x7e)
MUTED_D = (0x6b, 0x67, 0x5a)
AMBER = (0xc9, 0xa2, 0x5a)
AMBER_D = (0x9a, 0x7b, 0x44)
GOOD = (0x8a, 0xa3, 0x7a)
GOOD_D = (0x5f, 0x72, 0x54)
BAD = (0xb8, 0x56, 0x4a)
BAD_D = (0x7d, 0x36, 0x2e)
STEEL = (0x5a, 0x5e, 0x60)
STEEL_L = (0x86, 0x8c, 0x8e)
STEEL_D = (0x36, 0x39, 0x3b)
COLD = (0x7f, 0xb3, 0xc8)
COLD_D = (0x4f, 0x7f, 0x93)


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


def half(px, w, h, k=2):
    """Nearest 1/k shrink, kept alpha hard: the 16x16 icon of a 32x32 one."""
    nw = w // k
    nh = h // k
    out = new(nw, nh)
    for y in range(nh):
        for x in range(nw):
            si = ((y * k) * w + x * k) * 4
            di = (y * nw + x) * 4
            out[di:di + 4] = px[si:si + 4]
    return out


# ---------------------------------------------------------------------------
# Scope icons, 32x32. Side view, pointing right.
# ---------------------------------------------------------------------------

def scope_iron():
    px = plate32()
    # iron sights: a small notch at the rear and a post at the front
    rect(px, 32, 32, 9, 19, 5, 4, MUTED_D)
    put(px, 32, 32, 11, 18, MUTED)
    rect(px, 32, 32, 9, 22, 14, 2, MUTED_D)
    rect(px, 32, 32, 20, 11, 3, 12, MUTED)
    put(px, 32, 32, 21, 10, BONE_D)
    put(px, 32, 32, 21, 11, BONE_D)
    rect(px, 32, 32, 19, 22, 5, 2, MUTED_D)
    return px


def scope_acog():
    px = plate32()
    # short tube, wide front lens at the right
    rect(px, 32, 32, 7, 13, 12, 6, STEEL)
    rect(px, 32, 32, 7, 13, 12, 1, STEEL_L)
    rect(px, 32, 32, 7, 18, 12, 1, STEEL_D)
    rect(px, 32, 32, 10, 10, 4, 3, STEEL_D)
    rect(px, 32, 32, 12, 10, 1, 3, MUTED)
    # mount rings
    rect(px, 32, 32, 8, 19, 2, 3, MUTED_D)
    rect(px, 32, 32, 16, 19, 2, 3, MUTED_D)
    # front bell: wider, with a glass lens
    rect(px, 32, 32, 19, 10, 5, 12, STEEL)
    rect(px, 32, 32, 19, 10, 5, 1, STEEL_L)
    rect(px, 32, 32, 19, 21, 5, 1, STEEL_D)
    rect(px, 32, 32, 23, 11, 2, 10, AMBER_D)
    rect(px, 32, 32, 24, 12, 1, 8, GOOD)
    put(px, 32, 32, 23, 12, BONE)
    put(px, 32, 32, 23, 13, GOOD)
    return px


def scope_thermal():
    px = plate32()
    # a plain tube with a cold blue front lens and a heat blob inside
    rect(px, 32, 32, 6, 12, 15, 8, STEEL_D)
    rect(px, 32, 32, 6, 12, 15, 1, STEEL)
    rect(px, 32, 32, 6, 19, 15, 1, OUTLINE)
    rect(px, 32, 32, 10, 9, 5, 3, STEEL)
    rect(px, 32, 32, 9, 20, 2, 3, MUTED_D)
    rect(px, 32, 32, 16, 20, 2, 3, MUTED_D)
    rect(px, 32, 32, 20, 10, 5, 12, STEEL)
    rect(px, 32, 32, 24, 11, 2, 10, COLD_D)
    rect(px, 32, 32, 25, 12, 1, 8, COLD)
    # the heat blob: a warm core on the tube body and one in the lens
    disc(px, 32, 32, 13, 16, 2.2, 1.8, AMBER, 230)
    put(px, 32, 32, 13, 16, (0xf0, 0xd6, 0x96))
    disc(px, 32, 32, 24, 16, 1.0, 1.6, (0xf0, 0xd6, 0x96), 220)
    put(px, 32, 32, 24, 14, BONE, 180)
    return px


def scope_none():
    px = plate32(MUTED, MUTED_D)
    # an empty mount rail: two low ridges and a gap where a scope would sit
    rect(px, 32, 32, 7, 18, 18, 3, MUTED_D)
    rect(px, 32, 32, 7, 21, 18, 1, OUTLINE)
    rect(px, 32, 32, 9, 15, 3, 3, MUTED)
    rect(px, 32, 32, 20, 15, 3, 3, MUTED)
    for x in range(13, 20):
        put(px, 32, 32, x, 19, OUTLINE, 200)
        if x % 2 == 0:
            put(px, 32, 32, x, 18, MUTED, 160)
    return px


SCOPES = {"scope_iron": scope_iron, "scope_acog": scope_acog,
          "scope_thermal": scope_thermal, "scope_none": scope_none}


# ---------------------------------------------------------------------------
# Gear icons, 32x32
# ---------------------------------------------------------------------------

def gear_sling():
    px = plate32()
    # a strap loop hanging from two hooks
    for k in range(40):
        ang = k * math.pi * 2 / 40
        put(px, 32, 32, 16 + 8 * math.cos(ang), 17 + 7 * math.sin(ang), AMBER_D if math.sin(ang) > 0 else AMBER)
    for k in range(40):
        ang = k * math.pi * 2 / 40
        put(px, 32, 32, 16 + 6.4 * math.cos(ang), 17 + 5.4 * math.sin(ang), PLATE)
    rect(px, 32, 32, 10, 8, 4, 3, BONE_D)
    rect(px, 32, 32, 18, 8, 4, 3, BONE_D)
    put(px, 32, 32, 11, 9, BONE)
    put(px, 32, 32, 19, 9, BONE)
    return px


def gear_laser():
    px = plate32()
    # a small pod on the rail and a thin red beam out to the right
    rect(px, 32, 32, 7, 13, 10, 7, STEEL)
    rect(px, 32, 32, 7, 13, 10, 1, STEEL_L)
    rect(px, 32, 32, 7, 19, 10, 1, STEEL_D)
    rect(px, 32, 32, 9, 20, 2, 3, MUTED_D)
    rect(px, 32, 32, 17, 15, 3, 3, STEEL_D)
    put(px, 32, 32, 18, 16, BONE)
    # the beam: one pixel thin, with a soft glow above and below
    for x in range(20, 30):
        put(px, 32, 32, x, 16, (0xe8, 0x6a, 0x5a))
        put(px, 32, 32, x, 15, BAD, 90)
        put(px, 32, 32, x, 17, BAD, 90)
    rect(px, 32, 32, 29, 15, 2, 3, BAD, 220)
    put(px, 32, 32, 29, 16, (0xff, 0xd0, 0xc0))
    return px


def gear_suppressor():
    px = plate32()
    # a fat tube with a ring near the back
    rect(px, 32, 32, 6, 11, 21, 10, STEEL_D)
    rect(px, 32, 32, 6, 11, 21, 1, STEEL)
    rect(px, 32, 32, 6, 20, 21, 1, OUTLINE)
    rect(px, 32, 32, 6, 14, 21, 1, STEEL, 150)
    rect(px, 32, 32, 10, 10, 3, 12, MUTED)
    rect(px, 32, 32, 10, 10, 3, 1, BONE_D)
    rect(px, 32, 32, 10, 21, 3, 1, OUTLINE)
    # the front cap vents
    for y in (13, 16, 19):
        put(px, 32, 32, 24, y, OUTLINE)
        put(px, 32, 32, 25, y, OUTLINE)
    return px


def gear_bipod():
    px = plate32()
    # a hinge block and two legs down and apart
    rect(px, 32, 32, 12, 9, 8, 4, STEEL)
    rect(px, 32, 32, 12, 9, 8, 1, STEEL_L)
    for i in range(13):
        put(px, 32, 32, 14 - i // 3, 12 + i, MUTED)
        put(px, 32, 32, 15 - i // 3, 12 + i, MUTED_D)
        put(px, 32, 32, 18 + i // 3, 12 + i, MUTED)
        put(px, 32, 32, 17 + i // 3, 12 + i, MUTED_D)
    rect(px, 32, 32, 8, 25, 4, 2, GOOD_D)
    rect(px, 32, 32, 20, 25, 4, 2, GOOD_D)
    put(px, 32, 32, 15, 13, BONE_D)
    put(px, 32, 32, 16, 13, BONE_D)
    return px


def gear_mount():
    px = plate32()
    # a rail plate with two bolts
    rect(px, 32, 32, 6, 12, 20, 8, STEEL_D)
    rect(px, 32, 32, 6, 12, 20, 1, STEEL_L)
    rect(px, 32, 32, 6, 19, 20, 1, OUTLINE)
    for x in range(8, 26, 4):
        rect(px, 32, 32, x, 14, 2, 4, PLATE)
        put(px, 32, 32, x, 14, OUTLINE)
    disc(px, 32, 32, 10, 16, 1.6, 1.6, AMBER)
    put(px, 32, 32, 9, 15, BONE)
    disc(px, 32, 32, 22, 16, 1.6, 1.6, AMBER)
    put(px, 32, 32, 21, 15, BONE)
    return px


def gear_none():
    px = plate32(MUTED, MUTED_D)
    # a bare bracket: an open U on the rail, nothing fitted
    rect(px, 32, 32, 8, 19, 16, 2, MUTED_D)
    rect(px, 32, 32, 10, 12, 2, 7, MUTED_D)
    rect(px, 32, 32, 20, 12, 2, 7, MUTED_D)
    put(px, 32, 32, 10, 12, MUTED)
    put(px, 32, 32, 20, 12, MUTED)
    for x in range(13, 20, 2):
        put(px, 32, 32, x, 15, MUTED, 170)
    return px


GEARS = {"gear_sling": gear_sling, "gear_laser": gear_laser,
         "gear_suppressor": gear_suppressor, "gear_bipod": gear_bipod,
         "gear_mount": gear_mount, "gear_none": gear_none}


# ---------------------------------------------------------------------------
# Effect marks, 16x16 on transparent, bone on a dark coin so they read on any
# row. Hard alpha only.
# ---------------------------------------------------------------------------

def mark_base():
    px = new(16, 16)
    rect(px, 16, 16, 1, 1, 14, 14, PLATE, 255)
    for x in range(1, 15):
        put(px, 16, 16, x, 1, PLATE_L)
    for y in range(1, 15):
        put(px, 16, 16, 1, y, PLATE_L, 180)
    return px


def eff_range():
    px = mark_base()
    # two arrows apart: range
    for i in range(4):
        put(px, 16, 16, 3 + i, 8 - i, AMBER)
        put(px, 16, 16, 3 + i, 8 + i, AMBER)
    rect(px, 16, 16, 5, 8, 6, 1, AMBER)
    for i in range(4):
        put(px, 16, 16, 12 - i, 8 - i, AMBER)
        put(px, 16, 16, 12 - i, 8 + i, AMBER)
    put(px, 16, 16, 7, 7, BONE)
    put(px, 16, 16, 8, 7, BONE)
    return px


def eff_accuracy():
    px = mark_base()
    # a crosshair with a centre dot
    for k in range(48):
        ang = k * math.pi * 2 / 48
        put(px, 16, 16, 8 + 5.2 * math.cos(ang), 8 + 5.2 * math.sin(ang), GOOD)
    for d in (2, 3, 4):
        put(px, 16, 16, 8, 8 - d, GOOD)
        put(px, 16, 16, 8, 8 + d, GOOD)
        put(px, 16, 16, 8 - d, 8, GOOD)
        put(px, 16, 16, 8 + d, 8, GOOD)
    rect(px, 16, 16, 8, 8, 1, 1, BONE)
    return px


def eff_spot():
    px = mark_base()
    # an eye: almond lid, round rim and a pupil
    for x in range(3, 13):
        arc = int(round(3 * math.sin(math.pi * (x - 3) / 9.0)))
        put(px, 16, 16, x, 8 - arc, BONE)
        put(px, 16, 16, x, 8 + arc, BONE_D)
    for k in range(32):
        ang = k * math.pi * 2 / 32
        put(px, 16, 16, 8 + 3.0 * math.cos(ang), 8 + 3.0 * math.sin(ang), GOOD)
    put(px, 16, 16, 7, 7, OUTLINE)
    put(px, 16, 16, 9, 9, OUTLINE)
    put(px, 16, 16, 8, 8, OUTLINE)
    put(px, 16, 16, 7, 7, BONE)
    return px


MARKS = {"eff_range": eff_range, "eff_accuracy": eff_accuracy, "eff_spot": eff_spot}


# ---------------------------------------------------------------------------
# Slot frames: 96x32 and 128x32, empty (dashed well) and filled (1 px bone rim)
# ---------------------------------------------------------------------------

def slot_frame(w, filled):
    h = 32
    px = new(w, h)
    for y in range(h):
        for x in range(w):
            edge = x < 1 or y < 1 or x >= w - 1 or y >= h - 1
            put(px, w, h, x, y, SOOT if edge else PLATE)
    if filled:
        # 1 px bone rim all round, inside the soot edge
        for x in range(1, w - 1):
            put(px, w, h, x, 1, BONE)
            put(px, w, h, x, h - 2, BONE_D)
        for y in range(1, h - 1):
            put(px, w, h, 1, y, BONE)
            put(px, w, h, w - 2, y, BONE_D)
        # a solid well: filled, dark, with a light top line
        rect(px, w, h, 4, 4, w - 8, h - 8, (0x2c, 0x27, 0x22))
        rect(px, w, h, 4, 4, w - 8, 1, (0x3a, 0x34, 0x2d))
    else:
        # dashed well: a dashed inner outline and a faint dashed bar
        for x in range(1, w - 1):
            put(px, w, h, x, 1, PLATE_L)
            put(px, w, h, x, h - 2, SOOT, 200)
        for y in range(1, h - 1):
            put(px, w, h, 1, y, PLATE_L, 160)
            put(px, w, h, w - 2, y, SOOT, 200)
        for x in range(4, w - 4):
            put(px, w, h, x, 4, MUTED_D, 150 if (x // 3) % 2 else 80)
            put(px, w, h, x, h - 5, MUTED_D, 150 if (x // 3) % 2 else 80)
        for y in range(5, h - 5):
            put(px, w, h, 4, y, MUTED_D, 150 if (y // 3) % 2 else 80)
            put(px, w, h, w - 5, y, MUTED_D, 150 if (y // 3) % 2 else 80)
        for x in range(6, w - 6):
            if (x // 4) % 2 == 0:
                put(px, w, h, x, h // 2, MUTED_D, 110)
                put(px, w, h, x, h // 2 - 1, MUTED_D, 70)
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


def put_rgba(dst, dw, dh, src, sw, sh, ox, oy):
    over(dst, dw, dh, src, sw, sh, ox, oy)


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
    """Two panels on one ground: the picker row with ACOG LASER after the
    cost, and the attachment panel with both slots, every choice and its
    effect line. Font scale S (1.0 on the 1280 shot, 1.3 on the 1080 shot).
    """
    W, H = 720, 500
    out = tile_canvas(tile_path, W, H)
    sz = int(round(20 * S))
    sz_s = int(round(15 * S))
    # panel 1: picker row
    panel(out, W, H, 24, 20, W - 48, 64)
    draw_text_at(out, W, H, "RIFLE SQUAD", sz, BONE, 44, 34, name + "_row1")
    draw_text_at(out, W, H, "4 PTS", sz, AMBER, 250, 34, name + "_row2")
    draw_text_at(out, W, H, "ACOG  LASER", sz, GOOD, 350, 34, name + "_row3")
    # fitted slot frames under the row: ACOG and LASER each in a filled slot
    f96 = slot_frame(96, True)
    put_rgba(out, W, H, f96, 96, 32, 44, 96)
    put_rgba(out, W, H, f96, 96, 32, 160, 96)
    ic = SCOPES["scope_acog"]()
    put_rgba(out, W, H, ic, 32, 32, 48, 96)
    ic2 = GEARS["gear_laser"]()
    put_rgba(out, W, H, ic2, 32, 32, 164, 96)
    # panel 2: attachment panel with both slots, choices and effect lines
    px0, py0, pw, ph = 24, 150, W - 48, 328
    panel(out, W, H, px0, py0, pw, ph)
    draw_text_at(out, W, H, "ATTACHMENTS", sz, BONE, px0 + 20, py0 + 12, name + "_head")
    draw_text_at(out, W, H, "SCOPE", sz_s, MUTED, px0 + 20, py0 + 50, name + "_s1")
    rows = [
        (SCOPES["scope_iron"], "IRON SIGHTS", "range 0  accuracy 0", False),
        (SCOPES["scope_acog"], "ACOG", "range + 12 m  accuracy + 2 %", True),
        (SCOPES["scope_thermal"], "THERMAL", "spotting + 3 %", False),
        (SCOPES["scope_none"], "NONE", "range 0  accuracy 0", False),
    ]
    y = py0 + 76
    for fn, label, eff, fitted in rows:
        if fitted:
            panel(out, W, H, px0 + 14, y - 4, pw - 28, 26, PLATE_L, BONE)
        ic = fn()
        put_rgba(out, W, H, ic, 32, 32, px0 + 20, y - 6)
        col = BONE if fitted else BONE_D
        draw_text_at(out, W, H, label, sz_s, col, px0 + 62, y, name + "_" + label.replace(" ", ""))
        draw_text_at(out, W, H, eff, sz_s, GOOD if fitted else MUTED, px0 + 220, y, name + "_e_" + label.replace(" ", ""))
        y += 32
    # second slot line
    y2 = y + 6
    draw_text_at(out, W, H, "GEAR", sz_s, MUTED, px0 + 20, y2, name + "_s2")
    ic = GEARS["gear_laser"]()
    put_rgba(out, W, H, ic, 32, 32, px0 + 20, y2 + 22)
    draw_text_at(out, W, H, "LASER", sz_s, BONE, px0 + 62, y2 + 28, name + "_laser")
    draw_text_at(out, W, H, "spotting + 3 %", sz_s, GOOD, px0 + 220, y2 + 28, name + "_laser_e")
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
    icons32 = []
    for name, fn in list(SCOPES.items()) + list(GEARS.items()):
        p = fn()
        write_png(os.path.join(ART, name + "_32.png"), 32, 32, p)
        p16 = half(p, 32, 32)
        write_png(os.path.join(ART, name + "_16.png"), 16, 16, p16)
        icons32.append((32, 32, p))
    print("wrote", 2 * len(icons32), "icon files")
    frames = []
    for w in (96, 128):
        for filled in (False, True):
            p = slot_frame(w, filled)
            nm = "slot_%d_%s.png" % (w, "filled" if filled else "empty")
            write_png(os.path.join(ART, nm), w, 32, p)
            frames.append((w, 32, p))
    print("wrote", len(frames), "slot frames")
    marks = []
    for name, fn in MARKS.items():
        p = fn()
        write_png(os.path.join(ART, name + ".png"), 16, 16, p)
        marks.append((16, 16, p))
    print("wrote", len(marks), "effect marks")
    contact(icons32, 6, os.path.join(PREV, "contact_attach_icons_32_6x.png"))
    contact(marks + frames, 6, os.path.join(PREV, "contact_attach_marks_frames_6x.png"))
    preview("preview_attach_1280_font100_sand.png", 1.0, TILE_SAND)
    preview("preview_attach_1080_font130_sand.png", 1.3, TILE_SAND)
    preview("preview_attach_1080_font130_asphalt.png", 1.3, TILE_ASPHALT)


if __name__ == "__main__":
    main()
