"""Special squads art for Counterfire: a special forces rifleman, its squad
leader, a rebel suicide bomber with its detonation burst and scorch mark, and
the two 32x32 picker icons.

Pure python: pnglib writes the PNGs. Hard pixel art: shapes are filled with a
two pixel outline, colour is flat, rims are dithered. Every random choice is
seeded, so a run gives the same sheets every time.

Palette: the army tones sampled from art/sprites/actors/us_army/usa_rifleman
(uniform #7a7158, lit #948a6c, shade #5b5340, boots #2a241d), the rebel tones
of the irregulars (jacket #4c4337), the theme amber #c9a25a, bone #e2dccb,
bad #b8564a and soot #1a1714.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pnglib import new, write_png, scale, over

ART = "art/special"
PREV = "docs/art-previews/cfspecialsquads"

OUTLINE = (0x1a, 0x17, 0x14)
SHADOW = (0x1a, 0x17, 0x14)
SOOT = (0x1a, 0x17, 0x14)
BONE = (0xe2, 0xdc, 0xcb)
BONE_D = (0xb9, 0xb3, 0xa2)
AMBER = (0xc9, 0xa2, 0x5a)
AMBER_D = (0x9a, 0x7b, 0x44)
BAD = (0xb8, 0x56, 0x4a)
BAD_D = (0x7d, 0x36, 0x2e)
SKIN = (0x9c, 0x7e, 0x62)
SKIN_D = (0x7a, 0x60, 0x49)

# Army regular tones, for reference and for the two icons.
UNIFORM = (0x7a, 0x71, 0x58)
UNIFORM_L = (0x94, 0x8a, 0x6c)
UNIFORM_D = (0x5b, 0x53, 0x40)
BOOT = (0x2a, 0x24, 0x1d)

# Special forces: the same kit, lighter and greyer, no helmet cover.
SF_BODY = (0x8b, 0x8a, 0x70)
SF_BODY_L = (0xa4, 0xa1, 0x84)
SF_BODY_D = (0x66, 0x64, 0x50)
SF_HELMET = (0x55, 0x51, 0x45)
SF_HELMET_L = (0x74, 0x6f, 0x5e)
SF_VEST = (0x7c, 0x7a, 0x60)
STEEL = (0x2f, 0x30, 0x2e)
STEEL_L = (0x55, 0x56, 0x4f)
RADIO = (0x3f, 0x42, 0x37)
RADIO_L = (0x5c, 0x60, 0x50)

# Rebel bomber: dark work jacket, sand vest, red sticks, dark wire.
REB_JACKET = (0x4c, 0x43, 0x37)
REB_JACKET_L = (0x63, 0x58, 0x47)
REB_JACKET_D = (0x35, 0x2e, 0x26)
REB_VEST = (0xa8, 0x93, 0x6a)
REB_VEST_L = (0xc0, 0xaa, 0x7e)
REB_VEST_D = (0x82, 0x6e, 0x4c)
STICK = (0x8c, 0x3a, 0x2e)
STICK_D = (0x63, 0x28, 0x22)
WIRE = (0x2a, 0x24, 0x1d)
CLOTH = (0x9a, 0x91, 0x77)
CLOTH_L = (0xb3, 0xa9, 0x8b)
CLOTH_D = (0x74, 0x6c, 0x56)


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


def box(px, w, h, x0, y0, bw, bh, col, ring=1):
    """Flat rectangle with a hard outline."""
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
# Each kit is a dict of colours and flags. The same body code draws every unit,
# so the three of them stand the same height and walk the same way.

SF_KIT = {
    "body": SF_BODY, "body_l": SF_BODY_L, "body_d": SF_BODY_D,
    "helmet": SF_HELMET, "helmet_l": SF_HELMET_L,
    "boot": (0x33, 0x30, 0x28),
    "vest": SF_VEST, "vest_l": SF_BODY_L, "vest_d": SF_BODY_D,
    "goggles": True, "helmet_cover": False,
    "gloves": True,
}

SF_LEADER_KIT = dict(SF_KIT)
SF_LEADER_KIT.update({"radio": True, "raised_hand": True})

BOMBER_KIT = {
    "body": REB_JACKET, "body_l": REB_JACKET_L, "body_d": REB_JACKET_D,
    "helmet": CLOTH, "helmet_l": CLOTH_D,
    "boot": (0x2a, 0x24, 0x1d),
    "vest": REB_VEST, "vest_l": REB_VEST_L, "vest_d": REB_VEST_D,
    "goggles": False, "helmet_cover": False,
    "gloves": False,
    "bomb_vest": True,
}

# Walk cycle: (front foot dx, front foot lift, back foot dx, back foot lift, bob)
WALK = [
    (7, 0, -8, 1, 0),
    (2, 2, -3, 0, -1),
    (-5, 0, 5, 1, 0),
    (-9, 1, 2, 2, -1),
]
IDLE = (2, 0, -3, 0, 0)

W = H = 96
GROUND = (48, 72)


def draw_legs(px, kit, front, back):
    """Two legs from the hips to the feet, back leg drawn first."""
    hx, hy = 47, 61
    for (dx, lift, c_body, c_boot) in (back, front):
        foot = (hx + dx, 71 - lift)
        knee = (hx + dx * 0.55, 66 - lift * 0.6)
        limb(px, W, H, hx, hy, knee[0], knee[1], 3.2, kit["body_d"])
        limb(px, W, H, knee[0], knee[1], foot[0], foot[1], 2.9, c_body)
        shape(px, W, H, foot[0] + 1, foot[1], 3.2, 2.4, c_boot)


def draw_weapon(px, bob, short):
    """Carbine held across the body, muzzle east. Short for the SF kit."""
    y = 53 + bob
    end = 72 if short else 80
    limb(px, W, H, 46, y + 1, end, y - 1, 1.6, STEEL)
    # stock, receiver, magazine, foregrip
    box(px, W, H, 42, y, 7, 4, STEEL, 1)
    box(px, W, H, 49, y - 1, 10, 5, STEEL_L, 1)
    box(px, W, H, 54, y + 4, 4, 5, STEEL, 1)
    box(px, W, H, 62, y + 3, 3, 4, STEEL, 1)
    # front sight
    put(px, W, H, end - 2, y - 3, STEEL_L)
    put(px, W, H, end - 2, y - 2, STEEL_L)


def draw_arms(px, kit, kit_name, bob, arm_swing, detonate=False):
    """Arms in front of the torso. The leader raises one hand, the bomber puts
    a thumb on the detonator on his last frame."""
    sy = 49 + bob
    hand = kit["vest_l"] if kit.get("gloves") else SKIN
    if detonate:
        # the near arm up to the shoulder, the hand on the box above the sticks,
        # a red lamp lit on the box so the beat reads at phone size
        limb(px, W, H, 50, sy + 1, 57, 50 + bob, 2.6, kit["body_l"])
        shape(px, W, H, 59, 51 + bob, 2.8, 2.6, SKIN)
        box(px, W, H, 60, 47 + bob, 7, 4, WIRE, 1)
        put(px, W, H, 62, 48 + bob, BAD)
        put(px, W, H, 65, 48 + bob, BAD_D)
        put(px, W, H, 61, 51 + bob, SKIN_D)
        # far hand braced on the belt
        limb(px, W, H, 45, sy + 1, 44, 57 + bob, 2.4, kit["body_d"])
        shape(px, W, H, 43, 58 + bob, 2.3, 2.0, SKIN_D)
        return
    if kit.get("raised_hand"):
        # near arm up and out: elbow below the shoulder, open hand clear of the
        # helmet so the order reads at phone size
        limb(px, W, H, 51, sy + 1, 55, 45 + bob, 2.8, kit["body_l"])
        limb(px, W, H, 55, 45 + bob, 61, 35 + bob, 2.6, kit["body_l"])
        shape(px, W, H, 62, 32 + bob, 3.0, 3.2, SKIN)
        for i, dx in enumerate((-2, 0, 2)):
            put(px, W, H, 62 + dx, 28 + bob - (i == 1), SKIN)
            put(px, W, H, 62 + dx, 27 + bob - (i == 1), OUTLINE)
        # far hand on the carbine grip
        limb(px, W, H, 46, sy + 1, 53, 54 + bob, 2.4, kit["body_d"])
        shape(px, W, H, 54, 54 + bob, 2.4, 2.0, hand)
        return
    if not kit.get("bomb_vest"):
        # both hands on the carbine
        limb(px, W, H, 49, sy, 55, 55 + bob, 2.6, kit["body_l"])
        shape(px, W, H, 56, 55 + bob, 2.4, 2.0, hand)
        limb(px, W, H, 45, sy + 1, 66, 54 + bob, 2.4, kit["body_d"])
        shape(px, W, H, 67, 54 + bob, 2.3, 2.0, hand)
        return
    # bomber: empty hands swinging at his sides
    limb(px, W, H, 50, sy, 54 + arm_swing, 58 + bob, 2.6, kit["body_l"])
    shape(px, W, H, 55 + arm_swing, 60 + bob, 2.4, 2.0, hand)
    limb(px, W, H, 45, sy + 1, 42 - arm_swing, 58 + bob, 2.4, kit["body_d"])
    shape(px, W, H, 41 - arm_swing, 60 + bob, 2.3, 2.0, SKIN_D)


def draw_unit(kit, pose, detonate=False):
    w, h = W, H
    px = new(w, h)
    bob = pose[4]
    # ground shadow, one soft oval per man
    disc(px, w, h, GROUND[0], 71, 15, 4, SHADOW, 80)
    dither_rim(px, w, h, GROUND[0], 71, 18, 6, SHADOW, 70, 1)

    # radio pack behind the torso, for the leader
    if kit.get("radio"):
        box(px, w, h, 38, 46 + bob, 9, 13, RADIO, 1)
        box(px, w, h, 40, 48 + bob, 5, 4, RADIO_L, 1)
        put(px, w, h, 41, 38 + bob, OUTLINE)
        put(px, w, h, 41, 36 + bob, OUTLINE)
        put(px, w, h, 41, 37 + bob, RADIO_L)
        # handset lead down the back
        for i in range(6):
            put(px, w, h, 44 + (i % 2), 56 + bob + i, WIRE)

    draw_legs(px, kit, (pose[0], pose[1], kit["body"], kit["boot"]),
              (pose[2], pose[3], kit["body_d"], kit["boot"]))

    # torso
    shape(px, w, h, 48, 56 + bob, 9.5, 8.5, kit["body"])
    disc(px, w, h, 49, 53 + bob, 6.5, 3.2, kit["body_l"])
    # belt
    for x in range(40, 57):
        put(px, w, h, x, 62 + bob, OUTLINE, 220)

    # vest, a touch wider than the chest so it reads at phone size
    box(px, w, h, 42, 51 + bob, 13, 9, kit["vest"], 1)
    box(px, w, h, 44, 52 + bob, 4, 4, kit["vest_l"], 0)
    box(px, w, h, 44, 57 + bob, 4, 3, kit["vest_d"], 0)

    if kit.get("bomb_vest"):
        # three vertical sticks of explosive on the vest, amber bands, wires
        for i, x in enumerate((43, 47, 51)):
            box(px, w, h, x, 51 + bob, 3, 10, STICK, 1)
            put(px, w, h, x, 53 + bob, AMBER_D)
            put(px, w, h, x + 1, 57 + bob, AMBER)
            put(px, w, h, x + 2, 59 + bob, STICK_D)
        # the wire arcing over the top stick to the near shoulder
        for i in range(6):
            put(px, w, h, 50 + i, 49 + bob - (i * i) // 14, WIRE)
        put(px, w, h, 45, 50 + bob, WIRE)
        put(px, w, h, 46, 49 + bob, WIRE)

    if kit.get("gloves"):
        pass

    draw_arms(px, kit, "sf", bob, WALK[0][0] if False else pose[0], detonate)

    if not kit.get("bomb_vest") and not detonate:
        draw_weapon(px, bob, short=not kit.get("radio"))

    # head
    shape(px, w, h, 50, 44 + bob, 6.2, 5.8, kit["helmet"])
    disc(px, w, h, 51, 42 + bob, 4.0, 3.0, kit["helmet_l"])
    if kit.get("helmet_cover"):
        for dx in range(-5, 6):
            put(px, w, h, 50 + dx, 47 + bob + int(abs(dx) * 0.2), OUTLINE, 200)
    # face: jaw and ear on the east side
    disc(px, w, h, 54, 46 + bob, 3.0, 2.6, SKIN)
    put(px, w, h, 56, 46 + bob, SKIN_D)
    if kit.get("goggles"):
        box(px, w, h, 51, 43 + bob, 8, 3, WIRE, 0)
        for x in range(52, 57):
            put(px, w, h, x, 44 + bob, AMBER, 235)
        put(px, w, h, 53, 44 + bob, BONE, 220)
        # strap round the back of the helmet
        for dx in range(0, 6):
            put(px, w, h, 50 - dx, 43 + bob + dx // 3, WIRE)
    else:
        # cloth wrap over the head: a band across the brow, cloth over the crown
        # and a short tail at the back. The jaw and eye stay open to the east.
        disc(px, w, h, 50, 41 + bob, 5.6, 4.4, CLOTH)
        disc(px, w, h, 50, 39 + bob, 4.0, 2.4, CLOTH_L)
        for x in range(45, 56):
            put(px, w, h, x, 43 + bob, CLOTH_D)
            put(px, w, h, x, 44 + bob, CLOTH_D, 190)
        for dy in range(3):
            put(px, w, h, 44 - dy // 2, 43 + dy + bob, CLOTH)
            put(px, w, h, 43 - dy // 2, 43 + dy + bob, CLOTH_D)
        # open face: brow shadow, cheek, eye and mouth line
        disc(px, w, h, 54, 46 + bob, 2.8, 2.4, SKIN)
        put(px, w, h, 56, 46 + bob, SKIN_D)
        put(px, w, h, 54, 45 + bob, OUTLINE)
        put(px, w, h, 53, 46 + bob, OUTLINE)
        put(px, w, h, 55, 48 + bob, SKIN_D)
    return px


# ---------------------------------------------------------------------------
# 1-3. The three units: idle, four walk frames, plus the bomber's detonate beat
# ---------------------------------------------------------------------------

def unit_frames(kit, detonate_beat=False):
    frames = [draw_unit(kit, IDLE)]
    for p in WALK:
        frames.append(draw_unit(kit, p))
    if detonate_beat:
        frames.append(draw_unit(kit, IDLE, detonate=True))
    return frames


# ---------------------------------------------------------------------------
# 4. Detonation: three frames 96x96 (flash, fireball, smoke), scorch 56x40
# ---------------------------------------------------------------------------

def draw_burst(frame):
    w = h = 96
    px = new(w, h)
    cx, cy = 48, 52
    rnd = random.Random(41 + frame)
    if frame == 0:
        # white-hot flash, short rays, first dust at the feet
        disc(px, w, h, cx, cy, 20, 18, BONE, 230)
        disc(px, w, h, cx, cy, 13, 12, (0xf6, 0xff, 0xff) if False else (0xf2, 0xee, 0xe0), 255)
        disc(px, w, h, cx, cy, 7, 6, BONE, 255)
        for i in range(14):
            ang = i / 14.0 * 6.283
            import math
            ln = rnd.uniform(20.0, 33.0)
            for t in range(int(ln)):
                a = int(200 * (1.0 - t / ln))
                put(px, w, h, cx + math.cos(ang) * t, cy + math.sin(ang) * t * 0.72, BONE, a)
        dither_rim(px, w, h, cx, cy, 30, 26, BONE, 90, 1)
    elif frame == 1:
        # amber fireball, soot ring, thrown clods
        disc(px, w, h, cx, cy - 2, 30, 26, SOOT, 200)
        disc(px, w, h, cx, cy - 2, 24, 21, AMBER_D, 240)
        disc(px, w, h, cx + 2, cy - 5, 16, 14, AMBER, 245)
        disc(px, w, h, cx + 3, cy - 7, 9, 8, BONE, 220)
        for i in range(22):
            ang = rnd.uniform(0.0, 6.283)
            dist = rnd.uniform(18.0, 40.0)
            import math
            x = cx + math.cos(ang) * dist
            y = cy + math.sin(ang) * dist * 0.7
            r = rnd.uniform(1.6, 3.6)
            disc(px, w, h, x, y, r, r, AMBER_D if i % 3 else WIRE, 210)
        # dirt clods under the ball
        for i in range(10):
            import math
            ang = rnd.uniform(0.0, 6.283)
            dist = rnd.uniform(26.0, 44.0)
            disc(px, w, h, cx + math.cos(ang) * dist, 64 + math.sin(ang) * 6,
                 rnd.uniform(1.4, 2.8), rnd.uniform(1.2, 2.2), REB_JACKET_D, 200)
    else:
        # dark smoke ball with embers, dust spreading low
        disc(px, w, h, cx, cy - 4, 31, 27, SOOT, 190)
        disc(px, w, h, cx - 4, cy - 6, 22, 19, (0x35, 0x30, 0x2b), 225)
        disc(px, w, h, cx - 8, cy - 8, 13, 11, (0x4a, 0x44, 0x3c), 225)
        for i in range(16):
            import math
            ang = rnd.uniform(0.0, 6.283)
            dist = rnd.uniform(10.0, 30.0)
            put(px, w, h, cx + math.cos(ang) * dist, cy + math.sin(ang) * dist * 0.7,
                AMBER if i % 2 else BAD, 210)
        disc(px, w, h, cx, 62, 34, 7, (0x5b, 0x53, 0x40), 160)
        dither_rim(px, w, h, cx, 62, 40, 11, SOOT, 130, 2)
    return px


def draw_scorch(w, h, seed):
    px = new(w, h)
    rnd = random.Random(seed)
    cx, cy = w // 2, h // 2
    for i in range(6):
        disc(px, w, h, cx + rnd.uniform(-3, 3), cy + rnd.uniform(-2, 2),
             w * rnd.uniform(0.18, 0.26), h * rnd.uniform(0.18, 0.26), SOOT, 170)
    disc(px, w, h, cx, cy, w * 0.27, h * 0.24, SOOT, 200)
    # burned rays out from the centre
    import math
    for i in range(16):
        ang = i / 16.0 * 6.283 + rnd.uniform(-0.12, 0.12)
        ln = rnd.uniform(w * 0.26, w * 0.47)
        for t in range(int(ln)):
            a = int(150 * (1.0 - t / ln))
            put(px, w, h, cx + math.cos(ang) * t, cy + math.sin(ang) * t * 0.66, SOOT, a)
    # a few amber flecks of ash
    for i in range(9):
        disc(px, w, h, cx + rnd.uniform(-w * 0.4, w * 0.4), cy + rnd.uniform(-h * 0.33, h * 0.33),
             1.2, 1.2, AMBER_D, 120)
    dither_rim(px, w, h, cx, cy, w * 0.44, h * 0.42, SOOT, 110, seed)
    return px


# ---------------------------------------------------------------------------
# 5. Picker icons 32x32: one special forces, one suicide bomber
# ---------------------------------------------------------------------------

def draw_icon(kind):
    w = h = 32
    px = new(w, h)
    # plate: hard edge, dark inside, a 1 px amber rim so it reads on the card
    box(px, w, h, 2, 2, 28, 28, SOOT, 1)
    for x in range(3, 29):
        put(px, w, h, x, 3, AMBER_D)
        put(px, w, h, x, 28, AMBER_D)
    for y in range(3, 29):
        put(px, w, h, 3, y, AMBER_D)
        put(px, w, h, 28, y, AMBER_D)
    if kind == "special_forces":
        # a low helmet with a clear amber goggle band, over a short carbine
        shape(px, w, h, 16, 12, 7.0, 5.0, SF_HELMET)
        disc(px, w, h, 15, 10, 4.2, 2.2, SF_HELMET_L)
        for x in range(5, 27):
            put(px, w, h, x, 11, OUTLINE)
        # brow band, then two lenses with a dark bridge
        box(px, w, h, 8, 13, 17, 4, WIRE, 0)
        box(px, w, h, 9, 14, 6, 2, AMBER, 0)
        box(px, w, h, 18, 14, 6, 2, AMBER, 0)
        put(px, w, h, 10, 14, BONE, 240)
        put(px, w, h, 19, 14, BONE, 240)
        put(px, w, h, 16, 14, WIRE)
        # carbine: long body, stock, magazine, muzzle
        box(px, w, h, 6, 22, 20, 3, STEEL, 1)
        box(px, w, h, 9, 22, 10, 1, STEEL_L, 0)
        box(px, w, h, 13, 25, 3, 3, STEEL, 1)
        put(px, w, h, 26, 23, STEEL_L)
    else:
        # a dark jacket with a sand vest panel and three upright sticks on it,
        # a wire up to a spark in the top corner
        shape(px, w, h, 16, 18, 9.5, 8.5, REB_JACKET)
        disc(px, w, h, 16, 12, 5.0, 3.4, REB_JACKET_L)
        box(px, w, h, 10, 14, 13, 10, REB_VEST, 1)
        for x in (11, 15, 19):
            box(px, w, h, x, 15, 3, 8, STICK, 1)
            put(px, w, h, x, 18, AMBER)
            put(px, w, h, x + 1, 20, STICK_D)
        # straps over the shoulders
        for i in range(4):
            put(px, w, h, 11 + i, 13 - i // 2, REB_VEST_D)
            put(px, w, h, 21 - i, 13 - i // 2, REB_VEST_D)
        # wire from the top stick to the spark
        for i in range(6):
            put(px, w, h, 17 + i, 14 - (i * i) // 10, WIRE)
        put(px, w, h, 23, 7, AMBER, 240)
        put(px, w, h, 22, 7, AMBER_D, 220)
        put(px, w, h, 24, 6, BONE, 240)
        put(px, w, h, 24, 8, BAD, 200)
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

    frames = unit_frames(SF_KIT)
    w, h, px = sheet(frames, 96, 96)
    save(ART + "/sf_rifleman.png", w, h, px)
    parts.append((w, h, px, "sf rifleman"))

    frames = unit_frames(SF_LEADER_KIT)
    w, h, px = sheet(frames, 96, 96)
    save(ART + "/sf_squad_leader.png", w, h, px)
    parts.append((w, h, px, "sf leader"))

    frames = unit_frames(BOMBER_KIT, detonate_beat=True)
    w, h, px = sheet(frames, 96, 96)
    save(ART + "/rebel_bomber.png", w, h, px)
    parts.append((w, h, px, "bomber"))

    b = [draw_burst(i) for i in range(3)]
    w, h, px = sheet(b, 96, 96)
    save(ART + "/bomber_detonation.png", w, h, px)
    parts.append((w, h, px, "detonation"))

    px = draw_scorch(56, 40, 7)
    save(ART + "/bomber_scorch.png", 56, 40, px)
    parts.append((56, 40, px, "scorch"))

    icons = []
    for kind in ("special_forces", "suicide_bomber"):
        px = draw_icon(kind)
        save(ART + "/icon_" + kind + ".png", 32, 32, px)
        icons.append((32, 32, px, kind))

    # two contact sheets: the units at 4x on the asphalt tone, the icons at 8x
    contact(parts, 4, PREV + "/contact_special_squads.png")
    contact(icons, 8, PREV + "/contact_special_squad_icons.png")
    contact(parts, 6, PREV + "/contact_special_squads_6x.png")


if __name__ == "__main__":
    main()
