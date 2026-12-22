"""Wounded and aid art for Counterfire: downed breathing, crawl, buddy aid,
aid marker and blood decals.

Pure python: pnglib writes the PNGs. Hard pixel art: shapes are filled with a
two pixel outline, colour is flat, rims are dithered. Every random choice is
seeded, so a run gives the same sheets every time.

The soldier tones are sampled from art/sprites/actors/us_army/usa_rifleman:
uniform #7a7158 with lighter #948a6c, helmet #8a8168, boots #2a241d.
Palette: amber #c9a25a, bone #e2dccb, muted #948f7e, bad #b8564a, soot #1a1714.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pnglib import new, write_png, scale, over

ART = "art/wounded"
PREV = "docs/art-previews/cfwoundedaid"

OUTLINE = (0x1a, 0x17, 0x14)
SHADOW = (0x1a, 0x17, 0x14)
SOOT = (0x1a, 0x17, 0x14)
UNIFORM = (0x7a, 0x71, 0x58)
UNIFORM_L = (0x94, 0x8a, 0x6c)
UNIFORM_D = (0x5b, 0x53, 0x40)
HELMET = (0x8a, 0x81, 0x68)
HELMET_L = (0xa2, 0x99, 0x7e)
BOOT = (0x2a, 0x24, 0x1d)
SKIN = (0x9c, 0x7e, 0x62)
BONE = (0xe2, 0xdc, 0xcb)
BONE_D = (0xb9, 0xb3, 0xa2)
AMBER = (0xc9, 0xa2, 0x5a)
AMBER_D = (0x9a, 0x7b, 0x44)
BLOOD = (0x7d, 0x2a, 0x26)
BLOOD_D = (0x5a, 0x22, 0x20)
BLOOD_FADE = (0x59, 0x34, 0x2f)
BLOOD_FADE_L = (0x6c, 0x48, 0x40)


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
    """Solid ellipse with a hard outline ring of `ring` px."""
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


def dither_rim(px, w, h, cx, cy, rx, ry, col, a=160, seed=0):
    """Dither only band just outside an ellipse, used for soft ground marks."""
    for dy in range(-int(ry) - 3, int(ry) + 4):
        for dx in range(-int(rx) - 3, int(rx) + 4):
            d = (dx / max(rx, 0.5)) ** 2 + (dy / max(ry, 0.5)) ** 2
            if 0.72 < d <= 1.0 and (dx + dy + seed) % 2 == 0:
                put(px, w, h, cx + dx, cy + dy, col, a)


# ---------------------------------------------------------------------------
# 1. Downed soldier, two breathing frames, cell 96x96, anchor (48, 72)
# ---------------------------------------------------------------------------

def draw_downed(frame):
    w = h = 96
    px = new(w, h)
    breath = 0 if frame == 0 else -1
    disc(px, w, h, 48, 67, 29, 6, SHADOW, 80)
    dither_rim(px, w, h, 48, 67, 33, 9, SHADOW, 70, frame)
    # blood pool under the hips and back
    disc(px, w, h, 54, 62, 19, 6, BLOOD, 200)
    disc(px, w, h, 58, 63, 12, 4, BLOOD_D, 210)
    dither_rim(px, w, h, 54, 62, 24, 9, BLOOD, 170, 1)
    # legs bent, lying on the side
    limb(px, w, h, 63, 57, 79, 60, 3.6, UNIFORM_D)
    limb(px, w, h, 63, 60, 78, 67, 3.6, UNIFORM)
    shape(px, w, h, 82, 60, 3.4, 2.8, BOOT)
    shape(px, w, h, 81, 68, 3.4, 2.8, BOOT)
    # far arm thrown out on the ground
    limb(px, w, h, 44, 60, 30, 64, 2.8, UNIFORM_L)
    shape(px, w, h, 28, 64, 2.6, 2.2, SKIN)
    # torso, chest rises on the breath frame
    shape(px, w, h, 51, 55 + breath, 13.5, 7.2, UNIFORM)
    disc(px, w, h, 50, 53 + breath, 9, 3.4, UNIFORM_L)
    # vest strap and pouch
    put(px, w, h, 52, 54 + breath, UNIFORM_D, 255)
    for yy in range(-3, 4):
        put(px, w, h, 54, 55 + breath + yy, UNIFORM_D, 255)
    # near arm across the chest
    limb(px, w, h, 46, 57 + breath, 58, 60 + breath, 2.6, UNIFORM_L)
    shape(px, w, h, 60, 60 + breath, 2.4, 2.0, SKIN)
    # head, helmet rolled to the left
    shape(px, w, h, 36, 52 + breath, 6.6, 6.2, HELMET)
    disc(px, w, h, 35, 50 + breath, 4.2, 3.4, HELMET_L)
    disc(px, w, h, 38, 56 + breath, 3.0, 2.2, SKIN)
    # helmet rim
    for dx in range(-6, 7):
        put(px, w, h, 36 + dx, 55 + breath + int(abs(dx) * 0.25), OUTLINE, 220)
    # open wound at the shoulder, stays visible on both frames
    disc(px, w, h, 45, 58 + breath, 2.0, 1.6, BLOOD)
    put(px, w, h, 44, 60 + breath, BLOOD_D, 255)
    return px


# ---------------------------------------------------------------------------
# 2. Wounded crawl, four frames, cell 96x96, anchor (48, 72), facing right
# ---------------------------------------------------------------------------

def draw_crawl(frame):
    w = h = 96
    px = new(w, h)
    # arm reach cycle: far reach, plant, pull, short
    reach = [7, 4, 0, 3][frame]
    lift = [0, 0, 1, 0][frame]
    shift = [0, 1, 1, 0][frame]
    disc(px, w, h, 48, 67, 29, 6, SHADOW, 80)
    dither_rim(px, w, h, 48, 67, 33, 9, SHADOW, 70, frame)
    # drag smear behind the knees
    disc(px, w, h, 34, 63, 13, 3.4, BLOOD_FADE, 150)
    dither_rim(px, w, h, 34, 63, 17, 6, BLOOD_FADE, 120, frame)
    # legs dragged behind, left one lower, small kick on frame 2
    kick = 1 if frame == 2 else 0
    limb(px, w, h, 44, 60, 26, 64 - kick, 3.4, UNIFORM_D)
    limb(px, w, h, 44, 61, 28, 69, 3.4, UNIFORM)
    shape(px, w, h, 23, 64 - kick, 3.2, 2.6, BOOT)
    shape(px, w, h, 25, 70, 3.2, 2.6, BOOT)
    # hip and torso, flat to the ground
    shape(px, w, h, 52 + shift, 59 - lift, 13.0, 6.6, UNIFORM)
    disc(px, w, h, 53 + shift, 56 - lift, 8.4, 3.0, UNIFORM_L)
    for yy in range(-3, 4):
        put(px, w, h, 55, 57 - lift + yy, UNIFORM_D, 255)
    # wound on the back hip, dark red
    disc(px, w, h, 46, 58, 2.4, 2.0, BLOOD)
    disc(px, w, h, 46, 58, 1.2, 1.0, BLOOD_D)
    # head raised toward the crawl direction, helmet
    shape(px, w, h, 68 + shift, 52 + lift, 6.4, 6.0, HELMET)
    disc(px, w, h, 70 + shift, 50 + lift, 4.0, 3.2, HELMET_L)
    disc(px, w, h, 72 + shift, 55 + lift, 2.6, 2.2, SKIN)
    # pulling arm: elbow on the ground, hand forward
    limb(px, w, h, 60, 57, 64 + reach, 65, 2.6, UNIFORM_L)
    shape(px, w, h, 66 + reach, 66, 2.4, 2.0, SKIN)
    # other arm tucked under the chest
    limb(px, w, h, 60, 63, 70, 64, 2.4, UNIFORM_D)
    # dirty bandage on the trailing shin
    disc(px, w, h, 33, 63, 2.0, 2.2, BONE_D)
    return px


# ---------------------------------------------------------------------------
# 3. Buddy aid pair, four frames, cell 192x96, anchor (144, 72)
#    helper kneeling on the left, wounded lying on the right, head to the right
# ---------------------------------------------------------------------------

def draw_aid(frame):
    w, h = 192, 96
    px = new(w, h)
    # --- wounded man, lying on his back, head to the right ---
    disc(px, w, h, 132, 68, 40, 7, SHADOW, 80)
    dither_rim(px, w, h, 132, 68, 46, 10, SHADOW, 70, frame)
    disc(px, w, h, 118, 62, 15, 5, BLOOD, 190)
    dither_rim(px, w, h, 118, 62, 20, 8, BLOOD, 160, 2)
    # legs toward the helper side
    limb(px, w, h, 112, 58, 100, 60, 3.6, UNIFORM_D)
    limb(px, w, h, 112, 61, 101, 67, 3.6, UNIFORM)
    shape(px, w, h, 97, 60, 3.4, 2.8, BOOT)
    shape(px, w, h, 98, 68, 3.4, 2.8, BOOT)
    # torso
    shape(px, w, h, 126, 58, 14.0, 7.4, UNIFORM)
    disc(px, w, h, 126, 55, 9.0, 3.4, UNIFORM_L)
    for yy in range(-3, 4):
        put(px, w, h, 123, 57 + yy, UNIFORM_D, 255)
    # arm out to the far side
    limb(px, w, h, 130, 62, 144, 66, 2.6, UNIFORM_L)
    shape(px, w, h, 146, 66, 2.4, 2.0, SKIN)
    # head and helmet
    shape(px, w, h, 148, 55, 6.6, 6.2, HELMET)
    disc(px, w, h, 150, 53, 4.2, 3.4, HELMET_L)
    disc(px, w, h, 145, 59, 2.8, 2.2, SKIN)
    for dx in range(-6, 7):
        put(px, w, h, 148 + dx, 58 + int(abs(dx) * 0.22), OUTLINE, 210)
    # wound at the chest
    disc(px, w, h, 128, 61, 2.6, 2.2, BLOOD_D)
    # --- bandage state by frame: 0 reach, 1 press, 2 wrap, 3 tie and sit back ---
    if frame == 0:
        limb(px, w, h, 68, 54, 88, 60, 3.2, UNIFORM_L)   # helper arm reaching
        shape(px, w, h, 90, 61, 2.6, 2.2, SKIN)
        # rolled bandage carried in the hand
        for yy in range(3):
            for xx in range(4):
                put(px, w, h, 90 + xx, 56 + yy, BONE if (xx + yy) % 2 == 0 else BONE_D)
    elif frame == 1:
        limb(px, w, h, 66, 56, 86, 62, 3.2, UNIFORM_L)
        shape(px, w, h, 88, 63, 2.6, 2.2, SKIN)
        # flat pad pressed onto the chest wound
        for yy in range(3):
            for xx in range(5):
                put(px, w, h, 123 + xx, 57 + yy, BONE_D if (xx + yy) % 2 == 0 else BONE)
    elif frame == 2:
        limb(px, w, h, 66, 58, 86, 64, 3.2, UNIFORM_L)
        shape(px, w, h, 88, 65, 2.6, 2.2, SKIN)
        # band drawn round the chest, two wraps, dark seam
        for xx in range(10):
            put(px, w, h, 120 + xx, 56, BONE)
            put(px, w, h, 120 + xx, 57, BONE_D)
        for xx in range(9):
            put(px, w, h, 121 + xx, 60, BONE)
            put(px, w, h, 121 + xx, 61, BONE_D)
        for yy in range(3):
            put(px, w, h, 127, 58 + yy, BONE_D)
    else:
        limb(px, w, h, 64, 52, 80, 54, 3.2, UNIFORM_L)   # arm pulled back
        shape(px, w, h, 82, 54, 2.6, 2.2, SKIN)
        for xx in range(10):
            put(px, w, h, 120 + xx, 56, BONE)
            put(px, w, h, 120 + xx, 57, BONE_D)
        for xx in range(9):
            put(px, w, h, 121 + xx, 60, BONE)
            put(px, w, h, 121 + xx, 61, BONE_D)
        for yy in range(3):
            put(px, w, h, 127, 58 + yy, BONE_D)
        # tied knot and the loose end of the bandage
        put(px, w, h, 128, 58, BONE)
        put(px, w, h, 129, 59, BONE)
        put(px, w, h, 130, 60, BONE_D)
    # --- helper, kneeling on the left, facing right ---
    lean = [0, 2, 3, -2][frame]
    disc(px, w, h, 58, 68, 22, 6, SHADOW, 80)
    dither_rim(px, w, h, 58, 68, 26, 9, SHADOW, 70, frame)
    # back leg kneeling: thigh down, shin back along the ground
    limb(px, w, h, 54, 62, 48, 68, 3.8, UNIFORM_D)
    limb(px, w, h, 48, 68, 34, 68, 3.6, UNIFORM)
    shape(px, w, h, 31, 68, 3.4, 2.8, BOOT)
    # front leg: knee up, foot planted
    limb(px, w, h, 60, 62, 66, 66, 3.8, UNIFORM_D)
    limb(px, w, h, 66, 66, 66, 76, 3.4, UNIFORM)
    shape(px, w, h, 68, 77, 3.4, 2.4, BOOT)
    # hips and torso, leaning over the wounded
    shape(px, w, h, 58, 58 + lean * 0.4, 9.0, 9.5, UNIFORM)
    shape(px, w, h, 61, 52 + lean, 7.0, 6.0, UNIFORM_L)
    for xx in range(-2, 3):
        put(px, w, h, 60 + xx, 57 + lean, UNIFORM_D, 255)
    # head and helmet, turned to the wounded
    shape(px, w, h, 64, 43 + lean, 6.4, 6.0, HELMET)
    disc(px, w, h, 66, 41 + lean, 4.0, 3.2, HELMET_L)
    disc(px, w, h, 68, 46 + lean, 2.4, 2.2, SKIN)
    # pack on the back
    shape(px, w, h, 48, 54 + lean, 5.0, 6.5, UNIFORM_D)
    # bandage roll on the belt
    disc(px, w, h, 52, 63, 2.2, 2.2, BONE)
    return px


# ---------------------------------------------------------------------------
# 4. Aid marker, two frames, cell 24x24, anchor (12, 22), muted amber, no glow
# ---------------------------------------------------------------------------

def draw_aid_marker(frame):
    w = h = 24
    px = new(w, h)
    oy = 0 if frame == 0 else -1
    # a small pointer stem under the plate, so it reads as "above this man"
    for y in range(17 + oy, 22 + oy):
        for x in range(11, 13):
            put(px, w, h, x, y, OUTLINE)
    for y in range(18 + oy, 21 + oy):
        put(px, w, h, 11, y, AMBER_D)
        put(px, w, h, 12, y, AMBER_D)
    # hard edged plate: 14 wide, 12 tall, no gradient
    x0, y0, pw, ph = 5, 4 + oy, 14, 12
    for y in range(y0 - 1, y0 + ph + 1):
        for x in range(x0 - 1, x0 + pw + 1):
            put(px, w, h, x, y, OUTLINE)
    for y in range(y0, y0 + ph):
        for x in range(x0, x0 + pw):
            put(px, w, h, x, y, AMBER_D)
    for y in range(y0, y0 + ph):
        for x in range(x0, x0 + pw):
            if x == x0 or y == y0:
                put(px, w, h, x, y, AMBER, 200)
            elif x == x0 + pw - 1 or y == y0 + ph - 1:
                put(px, w, h, x, y, AMBER_D, 160)
    # bone cross inside: 2 px bars
    for y in range(y0 + 2, y0 + ph - 2):
        put(px, w, h, 11, y, BONE)
        put(px, w, h, 12, y, BONE)
    for x in range(x0 + 3, x0 + pw - 3):
        put(px, w, h, x, y0 + 5, BONE)
        put(px, w, h, x, y0 + 6, BONE)
    return px


# ---------------------------------------------------------------------------
# 5. Faded blood decals, three sizes: 24x16, 40x24, 64x40, anchor centre
# ---------------------------------------------------------------------------

def draw_decal(w, h, seed, blots, droplets, pool):
    px = new(w, h)
    rnd = random.Random(seed)
    cx, cy = w // 2, h // 2
    # main pool: broad, flat, faded
    for i in range(pool):
        ox = rnd.uniform(-w * 0.16, w * 0.16)
        oy = rnd.uniform(-h * 0.10, h * 0.10)
        rx = w * rnd.uniform(0.18, 0.30)
        ry = h * rnd.uniform(0.14, 0.24)
        disc(px, w, h, cx + ox, cy + oy, rx, ry, BLOOD_FADE, 150)
    # inner darker pooling, still faded
    disc(px, w, h, cx, cy + h * 0.04, w * 0.16, h * 0.10, BLOOD_FADE_L, 140)
    # small satellite blots
    for i in range(blots):
        ox = rnd.uniform(-w * 0.36, w * 0.36)
        oy = rnd.uniform(-h * 0.32, h * 0.32)
        r = rnd.uniform(max(1.4, w * 0.04), max(2.2, w * 0.085))
        disc(px, w, h, cx + ox, cy + oy, r, r * rnd.uniform(0.7, 1.0), BLOOD_FADE, 150)
    # droplets thrown out from the pool, one or two pixels each
    for i in range(droplets):
        ang = rnd.uniform(0.0, 6.283)
        dist = rnd.uniform(max(w * 0.24, 5.0), w * 0.47)
        x = cx + int(ang * 0 + dist * __import__("math").cos(ang))
        y = cy + int(dist * 0.62 * __import__("math").sin(ang))
        r = 0 if rnd.random() < 0.6 else 1
        if r == 0:
            put(px, w, h, x, y, BLOOD_FADE, 160)
        else:
            disc(px, w, h, x, y, 1.2, 1.2, BLOOD_FADE, 150)
    # dithered rim so the edge is soft without any gradient
    dither_rim(px, w, h, cx, cy, w * 0.42, h * 0.38, BLOOD_FADE, 110, seed)
    return px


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
    """Contact sheet: every sheet at k times on the sand/asphalt background."""
    pad = 12
    W = max(p[0] for p in parts) * k + pad * 2
    H = sum(p[1] * k + pad for p in parts) + pad
    out = new(W, H)
    for i in range(W * H):
        out[i * 4:i * 4 + 4] = bytes((bg[0], bg[1], bg[2], 255))
    y = pad
    for (w, h, px, _n) in parts:
        nw, nh, big = scale(w, h, px, k)
        over(out, W, H, big, nw, nh, pad, y)
        y += nh + pad
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_png(path, W, H, out)
    print("wrote", path, W, "x", H)


def main():
    parts = []
    d = [draw_downed(i) for i in range(2)]
    w, h, px = sheet(d, 96, 96)
    save(ART + "/wounded_downed.png", w, h, px)
    parts.append((w, h, px, "downed"))

    c = [draw_crawl(i) for i in range(4)]
    w, h, px = sheet(c, 96, 96)
    save(ART + "/wounded_crawl.png", w, h, px)
    parts.append((w, h, px, "crawl"))

    a = [draw_aid(i) for i in range(4)]
    w, h, px = sheet(a, 192, 96)
    save(ART + "/wounded_buddy_aid.png", w, h, px)
    parts.append((w, h, px, "aid"))

    m = [draw_aid_marker(i) for i in range(2)]
    w, h, px = sheet(m, 24, 24)
    save(ART + "/aid_marker.png", w, h, px)
    parts.append((w, h, px, "marker"))

    s = 24, 16
    px = draw_decal(s[0], s[1], 11, 3, 6, 3)
    save(ART + "/blood_decal_small.png", s[0], s[1], px)
    parts.append((s[0], s[1], px, "small"))

    s = 40, 24
    px = draw_decal(s[0], s[1], 23, 5, 10, 4)
    save(ART + "/blood_decal_medium.png", s[0], s[1], px)
    parts.append((s[0], s[1], px, "medium"))

    s = 64, 40
    px = draw_decal(s[0], s[1], 37, 8, 16, 5)
    save(ART + "/blood_decal_large.png", s[0], s[1], px)
    parts.append((s[0], s[1], px, "large"))

    contact(parts, 3, PREV + "/contact_wounded_aid.png")
    contact(parts, 6, PREV + "/contact_wounded_aid_6x.png")


if __name__ == "__main__":
    main()
