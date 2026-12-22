"""Civilian art for Counterfire: a man, a woman and an elder in street clothes,
a fleeing runner, a person on the ground, and the two civilian state icons.

Pure python: pnglib writes the PNGs. Hard pixel art, like the rest of the set:
flat colour, a two pixel outline, dithered rims, no blur. Every random choice
is seeded, so a run gives the same sheets every time.

Palette: muted street tones from the same family as the riflemen, the theme
amber #c9a25a, bone #e2dccb, bad #b8564a and soot #1a1714 for every outline.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pnglib import new, write_png, scale, over

ART = "art/civilian"
PREV = "docs/art-previews/cfcivflee"

OUTLINE = (0x1a, 0x17, 0x14)
SHADOW = (0x1a, 0x17, 0x14)
BONE = (0xe2, 0xdc, 0xcb)
BONE_D = (0xb9, 0xb3, 0xa2)
AMBER = (0xc9, 0xa2, 0x5a)
AMBER_D = (0x9a, 0x7b, 0x44)
BAD = (0xb8, 0x56, 0x4a)
BAD_D = (0x7d, 0x36, 0x2e)
GOOD = (0x8a, 0xa3, 0x7a)
GOOD_D = (0x5f, 0x72, 0x54)

SKIN = (0x9c, 0x7e, 0x62)
SKIN_D = (0x7a, 0x60, 0x49)
SKIN_L = (0xb4, 0x95, 0x76)
HAIR = (0x33, 0x2c, 0x24)
HAIR_L = (0x4a, 0x40, 0x34)
SHOE = (0x2a, 0x24, 0x1d)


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


def dither_rim(px, w, h, cx, cy, rx, ry, col, a=160, seed=0):
    for dy in range(-int(ry) - 3, int(ry) + 4):
        for dx in range(-int(rx) - 3, int(rx) + 4):
            d = (dx / max(rx, 0.5)) ** 2 + (dy / max(ry, 0.5)) ** 2
            if 0.72 < d <= 1.0 and (dx + dy + seed) % 2 == 0:
                put(px, w, h, cx + dx, cy + dy, col, a)


# ---------------------------------------------------------------------------
# Kit
# ---------------------------------------------------------------------------
# Each kit is a dict of colours and flags. One body code draws all of them, so
# every civilian stands the same height and walks the same way as the soldiers.

MAN_KIT = {
    "shirt": (0x5f, 0x6b, 0x63), "shirt_l": (0x76, 0x83, 0x79), "shirt_d": (0x44, 0x4e, 0x47),
    "legs": (0x4a, 0x44, 0x38), "legs_d": (0x36, 0x31, 0x28),
    "shoe": SHOE, "sash": None,
    "hair": HAIR, "hair_l": HAIR_L, "wrap": None, "height": 1.0,
}

WOMAN_KIT = {
    "shirt": (0x6d, 0x51, 0x50), "shirt_l": (0x86, 0x65, 0x62), "shirt_d": (0x50, 0x3a, 0x39),
    "legs": (0x3f, 0x3d, 0x3a), "legs_d": (0x2e, 0x2c, 0x2a),
    "shoe": SHOE, "sash": (0x9a, 0x8f, 0x76),
    "hair": (0x3b, 0x2c, 0x26), "hair_l": (0x53, 0x40, 0x37), "wrap": None, "height": 1.0,
}

ELDER_KIT = {
    "shirt": (0x6f, 0x6a, 0x5c), "shirt_l": (0x86, 0x80, 0x6f), "shirt_d": (0x52, 0x4d, 0x42),
    "legs": (0x53, 0x4e, 0x44), "legs_d": (0x3c, 0x38, 0x30),
    "shoe": SHOE, "sash": None,
    "hair": (0xb9, 0xb3, 0xa2), "hair_l": BONE, "wrap": (0xd8, 0xd2, 0xc0),
    "height": 0.93,
}

# Walk cycle: (front foot dx, front foot lift, back foot dx, back foot lift, bob)
WALK = [
    (7, 0, -8, 1, 0),
    (2, 2, -3, 0, -1),
    (-5, 0, 5, 1, 0),
    (-9, 1, 2, 2, -1),
]
IDLE = (2, 0, -3, 0, 0)
# The elder takes the same steps, shorter: he reads as old from the stoop and
# the wrap, never from a broken walk.
WALK_SHORT = [(5, 0, -6, 0, 0), (1, 1, -2, 0, -1), (-4, 0, 4, 1, 0)]

# The flight: a startle with the hands up, then four fast steps, then a stumble
# where the head is still turned back. Same cell, same ground point.
FLEE = [
    (4, 0, -5, 0, 0),
    (9, 2, -10, 1, -1),
    (1, 3, -1, 0, -2),
    (-7, 1, 6, 2, -1),
    (-10, 0, 3, 3, -2),
    (6, 1, -8, 0, -1),
]

W = H = 96
GROUND = (48, 72)


def draw_legs(px, kit, front, back, short=0.0):
    hx, hy = 47, 61
    for (dx, lift, c_leg, c_shoe) in (back, front):
        foot = (hx + dx, 71 - lift)
        knee = (hx + dx * 0.55, 66 - lift * 0.6)
        limb(px, W, H, hx, hy, knee[0], knee[1], 3.0, kit["legs_d"])
        limb(px, W, H, knee[0], knee[1], foot[0], foot[1], 2.7, c_leg)
        shape(px, W, H, foot[0] + 1, foot[1], 3.0, 2.2, c_shoe)
        if short:
            # rolled cuff just above the shoe, so the ankle reads at phone size
            put(px, W, H, foot[0], foot[1] - 3, kit["legs_d"])


def draw_hands_up(px, kit, bob):
    """Both arms up beside the head, open hands, elbows soft. The shape a
    civilian makes when a squad walks into the street."""
    sy = 49 + bob
    for side, c in ((1, kit["shirt_l"]), (-1, kit["shirt_d"])):
        sx = 50 + side * 4
        limb(px, W, H, sx, sy, sx + side * 4, 43 + bob, 2.5, c)
        limb(px, W, H, sx + side * 4, 43 + bob, sx + side * 3, 33 + bob, 2.3, c)
        hx = sx + side * 3
        shape(px, W, H, hx, 30 + bob, 2.9, 3.0, SKIN)
        for i, dx in enumerate((-2, 0, 2)):
            put(px, W, H, hx + dx, 26 + bob - (i == 1), SKIN, 235)
            put(px, W, H, hx + dx, 25 + bob - (i == 1), OUTLINE, 190)


def draw_arms_down(px, kit, bob, swing=0):
    sy = 49 + bob
    limb(px, W, H, 51, sy, 54 + swing, 59 + bob, 2.4, kit["shirt_l"])
    shape(px, W, H, 55 + swing, 60 + bob, 2.3, 2.0, SKIN)
    limb(px, W, H, 44, sy + 1, 41 - swing, 59 + bob, 2.3, kit["shirt_d"])
    shape(px, W, H, 40 - swing, 60 + bob, 2.2, 1.9, SKIN_D)


def draw_head(px, kit, bob, look_back=False):
    """Head with hair, the elder's skull cap, the woman's shoulder length hair.
    look_back turns the face away and shows the back of the head, so the flee
    run reads: he is watching what he runs from."""
    if look_back:
        shape(px, W, H, 49, 44 + bob, 6.2, 5.8, SKIN)
        # the back of the head towards the viewer, a sliver of face on the west
        disc(px, W, H, 48, 43 + bob, 5.4, 4.9, kit["hair"])
        disc(px, W, H, 47, 41 + bob, 3.6, 2.6, kit["hair_l"])
        disc(px, W, H, 43, 46 + bob, 1.7, 2.0, SKIN)
        for x in range(44, 53):
            put(px, W, H, x, 48 + bob, kit["hair"], 200)
        return
    shape(px, W, H, 50, 44 + bob, 6.0, 5.6, SKIN)
    # hair: crown and back, the face stays open to the east
    disc(px, W, H, 49, 40 + bob, 5.6, 3.8, kit["hair"])
    disc(px, W, H, 48, 38 + bob, 3.8, 2.2, kit["hair_l"])
    for dy in range(3):
        put(px, W, H, 44 - dy // 2, 44 + dy + bob, kit["hair"])
        put(px, W, H, 43 - dy // 2, 45 + dy + bob, kit["hair"])
    if kit.get("wrap"):
        # skull cap and a short scarf tail, the elder mark
        disc(px, W, H, 49, 39 + bob, 5.8, 3.4, kit["wrap"])
        for dy in range(4):
            put(px, W, H, 43 - dy // 2, 43 + dy + bob, kit["wrap"])
            put(px, W, H, 42 - dy // 2, 44 + dy + bob, BONE_D)
    # brow shadow, eye, cheek and a mouth line
    put(px, W, H, 53, 43 + bob, OUTLINE)
    put(px, W, H, 54, 43 + bob, OUTLINE, 210)
    put(px, W, H, 55, 45 + bob, SKIN_D)
    put(px, W, H, 56, 47 + bob, SKIN_D)
    put(px, W, H, 54, 48 + bob, SKIN_D, 200)
    disc(px, W, H, 51, 42 + bob, 2.2, 1.4, SKIN_L, 130)


def draw_civ(kit, pose, arms="down", look_back=False, fall=0.0):
    w, h = W, H
    px = new(w, h)
    bob = pose[4]
    if fall:
        return draw_down_frame(px, kit, fall)
    disc(px, w, h, GROUND[0], 71, 14, 4, SHADOW, 80)
    dither_rim(px, w, h, GROUND[0], 71, 17, 6, SHADOW, 70, 3)

    draw_legs(px, kit, (pose[0], pose[1], kit["legs"], kit["shoe"]),
              (pose[2], pose[3], kit["legs_d"], kit["shoe"]))

    # torso: a loose shirt, narrower than a soldier's jacket
    shape(px, w, h, 48, 56 + bob, 8.6, 8.0, kit["shirt"])
    disc(px, w, h, 49, 53 + bob, 5.8, 3.0, kit["shirt_l"])
    # collar
    for x in range(44, 53):
        put(px, w, h, x, 50 + bob, kit["shirt_d"], 220)
    # belt or sash
    for x in range(41, 56):
        put(px, w, h, x, 62 + bob, kit["shirt_d"] if not kit.get("sash") else kit["sash"], 230)
    if kit.get("sash"):
        # a folded shawl over one shoulder, the woman's read at phone size
        for i in range(9):
            put(px, w, h, 45 + i // 3, 51 + bob + i, kit["sash"], 220)
            put(px, w, h, 44 + i // 3, 52 + bob + i, kit["sash"], 160)

    if arms == "up":
        draw_hands_up(px, kit, bob)
    else:
        draw_arms_down(px, kit, bob, pose[0] // 3)

    draw_head(px, kit, bob, look_back)
    return px


def draw_down_frame(px, kit, stage):
    """Frames of a person going down: 1 falling with the arms out, 2 on the
    ground, 3 still. No gore, no blood, the same clothes."""
    w, h = W, H
    if stage == 1:
        # caught mid fall: body tipped east, one knee bent, arms out
        disc(px, w, h, 50, 70, 20, 5, SHADOW, 90)
        limb(px, w, h, 46, 60, 58, 70, 3.0, kit["legs_d"])
        limb(px, w, h, 46, 60, 66, 64, 2.8, kit["legs"])
        shape(px, w, h, 52, 56, 9.0, 7.4, kit["shirt"])
        disc(px, w, h, 53, 53, 6.0, 3.0, kit["shirt_l"])
        limb(px, w, h, 48, 52, 38, 44, 2.5, kit["shirt_l"])
        shape(px, w, h, 36, 43, 2.7, 2.5, SKIN)
        limb(px, w, h, 57, 53, 66, 46, 2.4, kit["shirt_d"])
        shape(px, w, h, 68, 45, 2.6, 2.4, SKIN_D)
        shape(px, w, h, 63, 47, 6.0, 5.4, SKIN)
        disc(px, w, h, 63, 44, 5.4, 3.4, kit["hair"])
        return px
    # on the ground, lying east to west, the head to the west
    disc(px, w, h, 48, 68, 26, 5, SHADOW, 95)
    if stage == 2:
        # arms half open, one knee up
        limb(px, w, h, 44, 66, 34, 70, 2.9, kit["legs_d"])
        limb(px, w, h, 44, 66, 30, 64, 2.7, kit["legs"])
        shape(px, w, h, 52, 66, 10.5, 5.6, kit["shirt"])
        disc(px, w, h, 53, 64, 7.0, 2.6, kit["shirt_l"])
        limb(px, w, h, 57, 68, 68, 70, 2.4, kit["shirt_l"])
        shape(px, w, h, 70, 70, 2.6, 2.3, SKIN)
        limb(px, w, h, 52, 70, 46, 74, 2.2, kit["shirt_d"])
        shape(px, w, h, 34, 64, 5.6, 5.0, SKIN)
        disc(px, w, h, 32, 62, 5.0, 3.2, kit["hair"])
        put(px, w, h, 36, 65, OUTLINE)
        put(px, w, h, 35, 65, OUTLINE, 200)
        return px
    # still: limbs settled, nothing moving
    limb(px, w, h, 44, 66, 33, 69, 2.8, kit["legs_d"])
    limb(px, w, h, 44, 66, 34, 71, 2.6, kit["legs"])
    shape(px, w, h, 52, 67, 10.5, 5.2, kit["shirt"])
    limb(px, w, h, 56, 69, 66, 71, 2.2, kit["shirt_l"])
    shape(px, w, h, 68, 71, 2.4, 2.1, SKIN)
    limb(px, w, h, 51, 70, 44, 73, 2.0, kit["shirt_d"])
    shape(px, w, h, 33, 65, 5.4, 4.8, SKIN)
    disc(px, w, h, 31, 63, 4.8, 3.0, kit["hair"])
    put(px, w, h, 35, 66, OUTLINE, 200)
    dither_rim(px, w, h, 48, 68, 28, 7, SHADOW, 60, 4)
    return px


def unit_frames(kit, walk, arms_up_last=True, short=False):
    frames = [draw_civ(kit, IDLE)]
    for p in walk:
        frames.append(draw_civ(kit, p))
    if arms_up_last:
        frames.append(draw_civ(kit, IDLE, arms="up"))
    return frames


# ---------------------------------------------------------------------------
# The runaway: six frames, hands up, then the run with the head turned back
# ---------------------------------------------------------------------------

def flee_frames():
    frames = [draw_civ(MAN_KIT, FLEE[0], arms="up")]
    for p in FLEE[1:]:
        frames.append(draw_civ(MAN_KIT, p, arms="up", look_back=True))
    return frames


# ---------------------------------------------------------------------------
# Icons 32x32: safe with an amber rim, lost with a red rim
# ---------------------------------------------------------------------------

def draw_icon(kind):
    w = h = 32
    px = new(w, h)
    rim = AMBER_D if kind == "safe" else BAD_D
    rim_l = AMBER if kind == "safe" else BAD
    box(px, w, h, 2, 2, 28, 28, OUTLINE, 1)
    for x in range(3, 29):
        put(px, w, h, x, 3, rim_l)
        put(px, w, h, x, 28, rim)
    for y in range(3, 29):
        put(px, w, h, 3, y, rim_l)
        put(px, w, h, 28, y, rim)
    if kind == "safe":
        # one standing figure, both arms up and clear of the head: the civilian
        # who got out. Big and simple so it reads at 32 px on a phone card.
        # legs
        box(px, w, h, 13, 21, 3, 6, (0x2e, 0x2c, 0x2a), 0)
        box(px, w, h, 18, 21, 3, 6, (0x2e, 0x2c, 0x2a), 0)
        # torso
        shape(px, w, h, 17, 18, 5.0, 4.6, GOOD_D)
        disc(px, w, h, 18, 16, 3.2, 1.8, GOOD)
        # head
        shape(px, w, h, 17, 11, 3.2, 3.0, SKIN)
        disc(px, w, h, 17, 9, 3.0, 1.8, HAIR)
        # arms up, hands level with the top of the head
        limb(px, w, h, 13, 15, 10, 7, 1.6, GOOD)
        limb(px, w, h, 21, 15, 24, 7, 1.6, GOOD)
        put(px, w, h, 10, 6, SKIN)
        put(px, w, h, 9, 6, SKIN_D)
        put(px, w, h, 24, 6, SKIN)
        put(px, w, h, 25, 6, SKIN_D)
    else:
        # a figure down on the ground, one arm out: the civilian lost
        disc(px, w, h, 16, 21, 11, 3, (0x33, 0x2b, 0x28), 200)
        shape(px, w, h, 17, 19, 7.5, 3.4, (0x5f, 0x6b, 0x63))
        limb(px, w, h, 15, 22, 8, 17, 1.7, (0x5f, 0x6b, 0x63))
        put(px, w, h, 6, 16, SKIN)
        put(px, w, h, 6, 17, SKIN_D)
        shape(px, w, h, 26, 18, 3.4, 3.2, SKIN)
        disc(px, w, h, 27, 16, 3.0, 2.0, HAIR)
        put(px, w, h, 24, 19, OUTLINE)
        put(px, w, h, 23, 19, OUTLINE, 200)
        # the lost mark: a small red cross line above
        for i in range(4):
            put(px, w, h, 14 + i, 8, BAD, 230)
            put(px, w, h, 16, 6 + i, BAD, 230)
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
    parts = []

    for name, kit, walk, up in (
        ("civ_man", MAN_KIT, WALK, True),
        ("civ_woman", WOMAN_KIT, WALK, True),
        ("civ_elder", ELDER_KIT, WALK_SHORT, True),
    ):
        frames = unit_frames(kit, walk, arms_up_last=up)
        w, h, px = sheet(frames, 96, 96)
        save(ART + "/" + name + ".png", w, h, px)
        parts.append((w, h, px, name))

    frames = flee_frames()
    w, h, px = sheet(frames, 96, 96)
    save(ART + "/civ_flee.png", w, h, px)
    parts.append((w, h, px, "flee"))

    down = []
    for stage in (1, 2, 3):
        p = new(W, H)
        down.append(draw_down_frame(p, MAN_KIT, stage))
    w, h, px = sheet(down, 96, 96)
    save(ART + "/civ_down.png", w, h, px)
    parts.append((w, h, px, "down"))

    icons = []
    for kind in ("safe", "lost"):
        px = draw_icon(kind)
        save(ART + "/icon_civ_" + kind + ".png", 32, 32, px)
        icons.append((32, 32, px, kind))

    contact(parts, 4, PREV + "/contact_civ_flee.png")
    contact(icons, 8, PREV + "/contact_civ_icons.png")
    contact(parts, 6, PREV + "/contact_civ_flee_6x.png")


if __name__ == "__main__":
    main()
