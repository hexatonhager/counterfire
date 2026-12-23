"""HUD and fight-read art for Counterfire, job art-cf-hud-status.

Three sets, one script, seeded so a run gives the same files every time:

1. squad status icons, 32x32, dark plate with the same rim as the squad icons,
2. order icons, 32x32, same plate,
3. small fight effects: hit dust, blast smoke, a ground scorch decal and a
   short tracer streak, all short loops off frames 0 to 3.

Palette: the Counterfire theme. Soot #1a1714 for every outline and every plate,
amber #c9a25a, bone #e2dccb, muted #948f7e, good #8aa37a, bad #b8564a.
No blood anywhere.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pnglib import new, write_png, scale, over

ART = "art/hud"
PREV = "docs/art-previews/cfhudstatus"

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
GOLD = (0xd8, 0xb2, 0x6a)
GOOD = (0x8a, 0xa3, 0x7a)
GOOD_D = (0x5f, 0x72, 0x54)
BAD = (0xb8, 0x56, 0x4a)
BAD_D = (0x7d, 0x36, 0x2e)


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


def shape(px, w, h, cx, cy, rx, ry, col, ring=1):
    disc(px, w, h, cx, cy, rx + ring, ry + ring, OUTLINE)
    disc(px, w, h, cx, cy, rx, ry, col)


def limb(px, w, h, x0, y0, x1, y1, r, col, outline=True):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    if outline:
        for i in range(n + 1):
            t = i / float(n)
            disc(px, w, h, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r + 1, r + 1, OUTLINE)
    for i in range(n + 1):
        t = i / float(n)
        disc(px, w, h, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, r, col)


def box(px, w, h, x0, y0, bw, bh, col, ring=1):
    for y in range(y0 - ring, y0 + bh + ring):
        for x in range(x0 - ring, x0 + bw + ring):
            put(px, w, h, x, y, OUTLINE)
    for y in range(y0, y0 + bh):
        for x in range(x0, x0 + bw):
            put(px, w, h, x, y, col)


def tri(px, w, h, cx, cy, half, col):
    """A down pointing solid triangle, three pixels at the top, one at the tip."""
    for row in range(half * 2):
        span = half * 2 - row
        if span <= 0:
            break
        for k in range(span):
            put(px, w, h, cx - span // 2 + k, cy + row, col)


# ---------------------------------------------------------------------------
# Plates: 32x32, dark fill, a two pixel rim in the state colour, one pixel of
# soot around it. The squad icons use the same rim, so a status reads as a chip
# of the same set.
# ---------------------------------------------------------------------------

def plate(rim, rim_d, rim_l=None):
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
    # a faint inner line so the glyph sits in a well
    for x in range(5, 27):
        put(px, w, h, x, 5, PLATE_L, 120)
    return px


def icon_ok():
    px = plate(GOOD, GOOD_D)
    for i in range(7):
        put(px, 32, 32, 10 + i, 15 + i // 1, GOOD)
    for i in range(9):
        put(px, 32, 32, 15 + i, 21 - i, GOOD)
    for i in range(7):
        put(px, 32, 32, 10 + i, 16 + i, GOOD_D, 180)
    for i in range(9):
        put(px, 32, 32, 15 + i, 22 - i, GOOD_D, 180)
    return px


def icon_pinned():
    px = plate(AMBER, AMBER_D)
    # a down arrow into a line: held in place
    for y in range(8, 18):
        for x in range(14, 18):
            put(px, 32, 32, x, y, AMBER)
    tri(px, 32, 32, 16, 18, 4, AMBER)
    for x in range(9, 24):
        put(px, 32, 32, x, 24, AMBER_D)
        put(px, 32, 32, x, 25, AMBER, 120)
    return px


def icon_suppressed():
    px = plate(MUTED, MUTED_D)
    # a figure under a heavy line: heads down
    for x in range(8, 24):
        put(px, 32, 32, x, 8, MUTED)
        put(px, 32, 32, x, 9, MUTED_D)
    disc(px, 32, 32, 16, 15, 3.0, 2.8, BONE_D)
    for y in range(18, 25):
        for x in range(13, 20):
            put(px, 32, 32, x, y, BONE_D)
    put(px, 32, 32, 9, 20, MUTED, 200)
    put(px, 32, 32, 23, 20, MUTED, 200)
    return px


def icon_wounded():
    px = plate(BAD, BAD_D)
    # a bandage across the plate with a red cross on it, no gore
    limb(px, 32, 32, 8, 22, 22, 9, 3.2, BONE)
    limb(px, 32, 32, 10, 20, 20, 11, 1.4, BONE_D, outline=False)
    for i in range(5):
        put(px, 32, 32, 14 + i, 15, BAD)
        put(px, 32, 32, 16, 13 + i, BAD)
    return px


def icon_no_ammo():
    px = plate(MUTED, MUTED_D)
    # an empty magazine: a box with the rounds gone, only the slot marks left
    box(px, 32, 32, 12, 10, 8, 14, (0x3d, 0x38, 0x31), 1)
    for y in range(12, 22, 3):
        for x in range(13, 19):
            put(px, 32, 32, x, y, MUTED_D, 170)
    for x in range(13, 19):
        put(px, 32, 32, x, 9, MUTED, 200)
    return px


def icon_broken():
    px = plate(BAD, BAD_D)
    # a chevron with a break down the middle and a crack on each side
    for i in range(7):
        put(px, 32, 32, 8 + i, 11 + i, BAD_D)
        put(px, 32, 32, 9 + i, 10 + i, BAD)
        put(px, 32, 32, 22 - i, 11 + i, BAD_D)
        put(px, 32, 32, 21 - i, 10 + i, BAD)
    for y in range(8, 14):
        put(px, 32, 32, 15, y, OUTLINE)
        put(px, 32, 32, 16, y, OUTLINE)
    for i in range(4):
        put(px, 32, 32, 15 - i, 17 + i, OUTLINE, 190)
        put(px, 32, 32, 16 + i, 17 + i, OUTLINE, 190)
    return px


def icon_elite():
    px = plate(GOLD, (0x8f, 0x6f, 0x33), (0xe8, 0xc6, 0x82))
    # a five point star, gold on the dark plate
    pts = []
    for k in range(10):
        ang = -math.pi / 2 + k * math.pi / 5
        r = 9.0 if k % 2 == 0 else 4.0
        pts.append((16 + r * math.cos(ang), 15.5 + r * math.sin(ang)))
    for k in range(10):
        x0, y0 = pts[k]
        x1, y1 = pts[(k + 1) % 10]
        for i in range(9):
            t = i / 8.0
            put(px, 32, 32, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, GOLD)
    for k in range(10):
        x0, y0 = pts[k]
        x1, y1 = pts[(k + 1) % 10]
        for i in range(9):
            t = i / 8.0
            put(px, 32, 32, 16 + (x0 + (x1 - x0) * t - 16) * 0.55,
                15.5 + (y0 + (y1 - y0) * t - 15.5) * 0.55, (0xf0, 0xd6, 0x96))
    return px


def icon_hold():
    px = plate(AMBER, AMBER_D)
    # a shield: hold this ground
    for y in range(7, 20):
        half = 7 if y < 16 else 7 - (y - 16)
        for x in range(16 - half, 16 + half):
            put(px, 32, 32, x, y, AMBER_D if x > 16 else AMBER)
    for y in range(20, 26):
        span = 6 - (y - 20)
        for x in range(16 - span, 16 + span):
            put(px, 32, 32, x, y, AMBER_D)
    for x in range(11, 21):
        put(px, 32, 32, x, 8, (0xe0, 0xbe, 0x7e))
    return px


def icon_move():
    px = plate(BONE, BONE_D)
    # a right arrow with a motion trail
    for x in range(7, 19):
        for y in range(14, 18):
            put(px, 32, 32, x, y, BONE_D)
    for x in range(8, 17):
        put(px, 32, 32, x, 14, BONE)
    tri_right(px, 18, 16, 7, BONE_D)
    tri_right(px, 18, 15, 5, BONE)
    for y in (10, 21):
        for x in range(7, 11):
            put(px, 32, 32, x, y, MUTED, 160)
    return px


def tri_right(px, x, cy, half, col):
    # a solid right pointing triangle: tip at x + half, base at x
    for dx in range(half):
        span = half - dx
        for dy in range(-span + 1, span):
            put(px, 32, 32, x + dx, cy + dy, col)


def icon_fire():
    px = plate(BAD, BAD_D)
    # a crosshair with a centre dot: fire at will
    for r in (8.0, 5.0):
        for k in range(72):
            ang = k * math.pi * 2 / 72
            put(px, 32, 32, 16 + r * math.cos(ang), 16 + r * math.sin(ang), BAD)
    for d in (9, 10, 11, 12):
        put(px, 32, 32, 16, 16 - d, BAD)
        put(px, 32, 32, 16, 16 + d, BAD)
        put(px, 32, 32, 16 - d, 16, BAD)
        put(px, 32, 32, 16 + d, 16, BAD)
    disc(px, 32, 32, 16, 16, 1.4, 1.4, BAD)
    return px


def icon_ambush():
    px = plate(GOOD, GOOD_D)
    # an eye: wait, watch, then hit. An almond lid, a round rim and a pupil.
    for x in range(8, 24):
        arc = int(round(5 * math.sin(math.pi * (x - 8) / 15.0)))
        put(px, 32, 32, x, 16 - arc, GOOD)
        put(px, 32, 32, x, 16 + arc, GOOD_D)
    for k in range(48):
        ang = k * math.pi * 2 / 48
        put(px, 32, 32, 16 + 5 * math.cos(ang), 16 + 5 * math.sin(ang), GOOD)
    disc(px, 32, 32, 16, 16, 2.2, 2.2, OUTLINE)
    put(px, 32, 32, 15, 15, (0xd8, 0xd2, 0xc0))
    return px


def icon_mount():
    px = plate(AMBER, AMBER_D)
    # a hull line with two wheels and an up arrow: get on
    for x in range(7, 25):
        put(px, 32, 32, x, 20, AMBER_D)
        put(px, 32, 32, x, 21, AMBER_D)
    disc(px, 32, 32, 11, 24, 2.6, 2.6, (0x3d, 0x38, 0x31))
    disc(px, 32, 32, 21, 24, 2.6, 2.6, (0x3d, 0x38, 0x31))
    for y in range(8, 17):
        for x in range(15, 18):
            put(px, 32, 32, x, y, AMBER)
    tri_up(px, 16, 8, 4, AMBER)
    return px


def tri_up(px, cx, y, half, col):
    for row in range(half * 2):
        span = row
        for k in range(max(1, span)):
            put(px, 32, 32, cx - span // 2 + k, y + row - half, col)


ICONS = {
    "status_ok": icon_ok,
    "status_pinned": icon_pinned,
    "status_suppressed": icon_suppressed,
    "status_wounded": icon_wounded,
    "status_no_ammo": icon_no_ammo,
    "status_broken": icon_broken,
    "status_elite": icon_elite,
    "order_hold": icon_hold,
    "order_move": icon_move,
    "order_fire": icon_fire,
    "order_ambush": icon_ambush,
    "order_mount": icon_mount,
}

# ---------------------------------------------------------------------------
# Fight effects. Cell 96x96, frames 0 to 3, short loops. All random choices
# come from a seeded generator so a run is the same file every time.
# ---------------------------------------------------------------------------

F = 96


def rnd(seed):
    return random.Random(seed)


def fx_hit_dust():
    out = []
    g = rnd(1101)
    grains = [(g.uniform(-1, 1), g.uniform(-1, 0.35), g.uniform(0.5, 1.0)) for _ in range(26)]
    for f in range(4):
        px = new(F, F)
        t = f / 3.0
        # the strike point sits at the middle of the cell, against a wall
        for x in range(38, 59):
            put(px, F, F, x, 24, (0x5a, 0x54, 0x48), int(150 * (1.0 - t)))
        for (dx, dy, sz) in grains:
            r = 2.5 + 5.0 * t * sz
            x = 48 + dx * (4 + 22 * t)
            y = 34 + dy * (3 + 16 * t) + 8 * t * t
            col = (0xcf, 0xc4, 0xaa) if sz > 0.8 else (0xa8, 0x9d, 0x86)
            a = int(240 * (1.0 - 0.75 * t))
            disc(px, F, F, x, y, r, r * 0.85, col, a)
        # a few hard grit pixels that fall
        for (dx, dy, sz) in grains[:8]:
            x = 48 + dx * (5 + 28 * t)
            y = 32 + (dy + 1.2) * (4 + 30 * t * t)
            put(px, F, F, x, y, (0x2e, 0x2a, 0x24), int(220 * (1.0 - 0.6 * t)))
        out.append(px)
    return out


def fx_blast_smoke():
    out = []
    g = rnd(2202)
    puffs = [(g.uniform(-1, 1), g.uniform(-0.6, 0.9), g.uniform(0.7, 1.25)) for _ in range(9)]
    for f in range(4):
        px = new(F, F)
        t = f / 3.0
        cy = 62 - 26 * t
        r = 12 + 20 * t
        disc(px, F, F, 48, cy, r, r * 0.92, (0x6a, 0x66, 0x5e), int(190 - 40 * t))
        disc(px, F, F, 48, cy - 3, r * 0.78, r * 0.7, (0x86, 0x81, 0x76), int(200 - 50 * t))
        disc(px, F, F, 48, cy - 6, r * 0.5, r * 0.45, (0xa5, 0x9f, 0x92), int(190 - 60 * t))
        for (dx, dy, sz) in puffs:
            rr = (5 + 8 * t) * sz
            x = 48 + dx * (14 + 22 * t)
            y = cy + dy * (9 + 18 * t)
            col = (0xa8, 0xa2, 0x94) if sz > 0.9 else (0x92, 0x8c, 0x80)
            disc(px, F, F, x, y, rr, rr * 0.9, col, int(150 - 25 * t))
        # the hot centre only on the first two frames
        if f < 2:
            disc(px, F, F, 48, cy + 8, 9 - 3 * f, 6 - 2 * f, (0xd8, 0x8a, 0x40), 170 - 60 * f)
        out.append(px)
    return out


def fx_ground_scorch():
    w, h = 56, 40
    px = new(w, h)
    g = rnd(3303)
    disc(px, w, h, 28, 20, 22, 14, (0x24, 0x20, 0x1c), 120)
    disc(px, w, h, 28, 20, 15, 9, (0x1a, 0x17, 0x14), 170)
    disc(px, w, h, 28, 20, 8, 5, (0x11, 0x0f, 0x0d), 190)
    for _ in range(18):
        ang = g.uniform(0, math.pi * 2)
        rr = g.uniform(0.55, 1.0)
        x = 28 + math.cos(ang) * 22 * rr
        y = 20 + math.sin(ang) * 14 * rr
        put(px, w, h, x, y, (0x1a, 0x17, 0x14), int(g.uniform(60, 150)))
    # embers that survived, faint amber
    for _ in range(5):
        x = 28 + g.uniform(-9, 9)
        y = 20 + g.uniform(-5, 5)
        put(px, w, h, x, y, (0x9a, 0x7b, 0x44), 120)
    return [px]


def fx_tracers():
    out = []
    for f in range(3):
        px = new(F, F)
        t = f / 3.0
        # one thin streak, never longer than 40 px, travelling left to right
        x0 = 10 + 46 * t
        for i in range(40):
            x = x0 + i
            if x >= F:
                break
            a = 255 if i > 26 else int(60 + 190 * (i / 26.0))
            y = 52 - int(i * 0.12)
            put(px, F, F, x, y, (0xe2, 0xdc, 0xcb), a)
            put(px, F, F, x, y + 1, (0xc9, 0xa2, 0x5a), int(a * 0.75))
            if i > 30:
                put(px, F, F, x, y - 1, (0xff, 0xf2, 0xd0), int(a * 0.8))
        # the muzzle point stays put, a small bright dot
        put(px, F, F, 8, 53, (0xff, 0xf2, 0xd0), 220)
        put(px, F, F, 9, 53, (0xc9, 0xa2, 0x5a), 180)
        out.append(px)
    return out


# ---------------------------------------------------------------------------

def sheet(frames, cw, ch):
    w = cw * len(frames)
    out = new(w, ch)
    for i, f in enumerate(frames):
        over(out, w, ch, f, cw, ch, i * cw, 0)
    return w, ch, out


def save(path, w, h, px):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_png(path, w, h, px)
    print("wrote", path, w, "x", h)


def contact(parts, k, path, bg=(0x3c, 0x40, 0x3e)):
    pad = 12
    Wc = max(p[0] for p in parts) * k + pad * 2
    Hc = sum(p[1] * k + pad for p in parts) + pad
    out = new(Wc, Hc)
    for i in range(Wc * Hc):
        out[i * 4:i * 4 + 4] = bytes((bg[0], bg[1], bg[2], 255))
    y = pad
    for (w, h, px, _n) in parts:
        nw, nh, big = scale(w, h, px, k)
        over(out, Wc, Hc, big, nw, nh, pad, y)
        y += nh + pad
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_png(path, Wc, Hc, out)
    print("wrote", path, Wc, "x", Hc)


def main():
    icons = []
    for name, fn in ICONS.items():
        px = fn()
        save(ART + "/" + name + ".png", 32, 32, px)
        icons.append((32, 32, px, name))

    fx = []
    for name, fn in (("hit_dust", fx_hit_dust), ("blast_smoke", fx_blast_smoke),
                     ("ground_scorch", fx_ground_scorch), ("tracers", fx_tracers)):
        frames = fn()
        cw, ch = (56, 40) if name == "ground_scorch" else (F, F)
        w, h, px = sheet(frames, cw, ch)
        save(ART + "/" + name + ".png", w, h, px)
        fx.append((w, h, px, name))

    contact(icons, 8, PREV + "/contact_hud_icons.png")
    contact(icons[:7], 10, PREV + "/contact_hud_status_10x.png")
    contact(icons[7:], 10, PREV + "/contact_hud_orders_10x.png")
    contact(fx, 4, PREV + "/contact_hud_fx.png")
    contact(fx, 6, PREV + "/contact_hud_fx_6x.png")


if __name__ == "__main__":
    main()
