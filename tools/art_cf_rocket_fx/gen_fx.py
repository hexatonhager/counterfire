"""Rocket FX sheets for Counterfire: trails, backblast, arming flash, impact marks.

Pure python: pnglib writes the PNGs. Hard pixel art: shapes are filled solid and
their rims are dithered, so nothing is soft or glowing. Every random choice is
seeded, so a run gives the same sheets every time.

Sheet cells follow art/manifest.json: a strip of frames, anchor in the cell.
Palette is the game's own: amber #c9a25a, bone #e2dccb, muted #948f7e,
dark #3c403e, sand #c4ad85, bad #b8564a, lost #c96a5c.
"""
import random
import os
from pnglib import new, write_png, scale, over

OUT = "art/fx"
PREV = "docs/art-previews/cfrocketfx"

SMOKE = [(0x6e, 0x6b, 0x57), (0x94, 0x8f, 0x7e), (0xb9, 0xb3, 0xa2)]
AMBER = (0xc9, 0xa2, 0x5a)
BONE = (0xe2, 0xdc, 0xcb)
SAND = (0xc4, 0xad, 0x85)
BAD = (0xb8, 0x56, 0x4a)
DARK = (0x3c, 0x40, 0x3e)
SOOT = (0x1a, 0x17, 0x14)
SPALL = (0xd8, 0xd2, 0xc0)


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


def dotted(x, y, pattern=0):
    """Dither mask: a 50 percent checker with a seed so bands do not line up."""
    return (x + y + pattern) % 2 == 0


def disc(px, w, h, cx, cy, radius, col, rim=None, pattern=0):
    """Solid disc with a one pixel dithered rim."""
    r = int(radius) + 1
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = (dx * dx + dy * dy) ** 0.5
            if d <= radius - 0.5:
                put(px, w, h, cx + dx, cy + dy, col)
            elif d <= radius + 0.6 and dotted(cx + dx, cy + dy, pattern):
                put(px, w, h, cx + dx, cy + dy, rim or col)


def capsule(px, w, h, x0, y0, x1, y1, r0, r1, col, rim=None, pattern=0):
    """A tapered blob from (x0,y0) to (x1,y1): smoke trail body, hard edges."""
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for s in range(n):
        t = s / max(1.0, n - 1.0)
        cx = x0 + (x1 - x0) * t
        cy = y0 + (y1 - y0) * t
        rr = r0 + (r1 - r0) * t
        ri = int(rr) + 1
        for dy in range(-ri, ri + 1):
            for dx in range(-ri, ri + 1):
                d = (dx * dx + dy * dy) ** 0.5
                x, y = cx + dx, cy + dy
                if d <= rr - 0.5:
                    put(px, w, h, x, y, col)
                elif d <= rr + 0.6 and dotted(int(x), int(y), pattern):
                    put(px, w, h, x, y, rim or col)


# ---------------------------------------------------------------------------
# 1 and 2: smoke trails, 6 frames, thin (unguided) and heavier (steered)
# ---------------------------------------------------------------------------

TW, TH = 64, 64
TANCHOR = (34, 32)


def trail_sheet(heavy):
    w, h = TW * 6, TH
    px = new(w, h)
    rng = random.Random(7 if heavy else 3)
    for f in range(6):
        ox = f * TW
        ax, ay = ox + TANCHOR[0], TANCHOR[1]
        back = 12.0 + 3.4 * f
        r0 = 4.2 if heavy else 2.9
        r1 = 1.6 if heavy else 1.0
        # One solid tapered body, then detached puffs that drift off the end.
        capsule(px, w, h, ax - 3.0, ay, ax - 3.0 - back, ay, r0, r1, SMOKE[0], SMOKE[0])
        capsule(px, w, h, ax - 3.0, ay, ax - 3.0 - back * 0.55, ay, r0 * 0.72, r1, SMOKE[1], SMOKE[1])
        capsule(px, w, h, ax - 3.0, ay, ax - 3.0 - back * 0.22, ay, r0 * 0.45, r1, SMOKE[2], SMOKE[2])
        # Hot nozzle: three amber pixels that cool into the smoke.
        for s in range(3 if heavy else 2):
            put(px, w, h, ax - 4 - s, ay, AMBER if s < 2 else BONE, 255)
        # The tail breaks into separate puffs as it ages.
        puffs = 3 if heavy else 2
        for i in range(puffs):
            cx = ax - 6.0 - back - rng.random() * 6.0 - i * 3.0
            cy = ay + rng.randint(-3, 3)
            disc(px, w, h, cx, cy, (1.8 if heavy else 1.2) + 0.4 * rng.random(), SMOKE[0], SMOKE[0], i)
            if i > 0:
                put(px, w, h, cx - 2, cy + 1, SMOKE[0])
        if heavy:
            # Steering jet fins: two short hard strokes above and below.
            for s in range(3):
                put(px, w, h, ax - 6 - s, ay - 4 - s, SMOKE[1])
                put(px, w, h, ax - 6 - s, ay + 4 + s, SMOKE[1])
    return w, h, px


# ---------------------------------------------------------------------------
# 3: backblast, 4 frames, the cone blows away from the firing end
# ---------------------------------------------------------------------------

BW, BH = 128, 96
BANCHOR = (14, 48)


def backblast_sheet():
    w, h = BW * 4, BH
    px = new(w, h)
    rng = random.Random(11)
    for f in range(4):
        ox = f * BW
        ax, ay = ox + BANCHOR[0], BANCHOR[1]
        reach = 22.0 + 14.0 * f
        half = 7.0 + 8.0 * f
        # Hard cone: solid sand inside, dithered grey at the rim, ragged tip.
        for s in range(int(reach)):
            t = s / reach
            hw = half * (0.30 + 0.95 * t) + rng.uniform(-1.0, 1.0)
            x = ax + 4.0 + s
            for k in range(-int(hw), int(hw) + 1):
                y = ay + k
                inside = abs(k) <= hw - 1.0
                if not inside and not dotted(int(x), y, f):
                    continue
                if f >= 3 and rng.random() < 0.25:
                    continue
                col = SAND if abs(k) <= hw * 0.6 else SMOKE[1]
                if t > 0.75 and abs(k) > hw * 0.5:
                    col = SMOKE[0]
                put(px, w, h, x, y, col)
        # Mouth flash on the first two frames.
        if f < 2:
            capsule(px, w, h, ax + 2.0, ay, ax + 9.0, ay, 4.0 - f, 6.0 + f, BONE, BONE)
            for k in (-1, 0, 1):
                put(px, w, h, ax + 1.0, ay + k * 3, AMBER)
        # Dust that escapes the cone.
        for _ in range(5):
            x = ax + 6.0 + rng.random() * reach
            y = ay + rng.choice((-1, 1)) * (half * (0.5 + rng.random() * 0.9))
            put(px, w, h, x, y, SAND if rng.random() < 0.6 else SMOKE[1])
    return w, h, px


# ---------------------------------------------------------------------------
# 4: arming flash, 2 frames, for the first 10 m of flight
# ---------------------------------------------------------------------------

AW, AH = 64, 64
AANCHOR = (32, 32)


def arming_sheet():
    w, h = AW * 2, AH
    px = new(w, h)
    for f in range(2):
        ox = f * AW
        ax, ay = ox + AANCHOR[0], AANCHOR[1]
        # A four point amber spark, small and hard, plus a one pixel seed.
        long_arm = 7 if f == 0 else 10
        put(px, w, h, ax, ay, BONE)
        for k in range(1, long_arm):
            col = AMBER if k < long_arm - 1 else SMOKE[2]
            put(px, w, h, ax + k, ay, col)
            put(px, w, h, ax - k, ay, col)
            put(px, w, h, ax, ay + k, col)
            put(px, w, h, ax, ay - k, col)
        for d in (-2, 2):
            for k in range(1, 4 if f == 0 else 5):
                put(px, w, h, ax + d * k, ay + d * k, AMBER if k < 3 else SMOKE[2])
                put(px, w, h, ax + d * k, ay - d * k, AMBER if k < 3 else SMOKE[2])
    return w, h, px


# ---------------------------------------------------------------------------
# 5: impact marks, three sizes
# ---------------------------------------------------------------------------


def cracks_from(px, w, h, cx, cy, count, length, rng, col, width=1):
    for _ in range(count):
        ang = rng.random() * 6.2831853
        x, y = float(cx), float(cy)
        n = int(length * (0.6 + 0.7 * rng.random()))
        for s in range(n):
            x += __import__("math").cos(ang)
            y += __import__("math").sin(ang)
            for k in range(width):
                put(px, w, h, round(x) + k, round(y), col)
            if rng.random() < 0.10:
                ang += (rng.random() - 0.5) * 0.9


def impact_ground(size, core_r, rubble, crack_n, rng):
    w = h = size
    px = new(w, h)
    cx, cy = w // 2, h // 2
    # Crater: soot core, sand lip, dark rim so it reads on sand and asphalt.
    disc(px, w, h, cx, cy, core_r, SOOT, SOOT)
    disc(px, w, h, cx, cy, core_r * 0.55, (0x0f, 0x0d, 0x0b), (0x0f, 0x0d, 0x0b))
    for i in range(int(core_r * 8)):
        ang = 6.2831853 * i / max(1, int(core_r * 8))
        rr = core_r + 1.2
        x = round(cx + rr * __import__("math").cos(ang))
        y = round(cy + rr * 0.86 * __import__("math").sin(ang))
        put(px, w, h, x, y, SAND)
        put(px, w, h, x, y + 1, DARK if dotted(x, y) else SAND)
    for i in range(int(core_r * 10)):
        ang = 6.2831853 * i / max(1, int(core_r * 10))
        rr = core_r * (1.55 + 0.18 * rng.random())
        x = round(cx + rr * __import__("math").cos(ang))
        y = round(cy + rr * 0.82 * __import__("math").sin(ang))
        if dotted(x, y, i):
            put(px, w, h, x, y, SAND if rng.random() < 0.7 else DARK)
    cracks_from(px, w, h, cx, cy, crack_n, core_r * 1.9, rng, SOOT)
    for _ in range(rubble):
        ang = rng.random() * 6.2831853
        rr = core_r * (0.35 + 0.95 * rng.random())
        x = round(cx + rr * __import__("math").cos(ang))
        y = round(cy + rr * 0.85 * __import__("math").sin(ang))
        col = BONE if rng.random() < 0.4 else SAND
        put(px, w, h, x, y, col)
        if rng.random() < 0.6:
            put(px, w, h, x + 1, y, col)
            put(px, w, h, x + 1, y + 1, SOOT)
    return w, h, px


def impact_wall(rng):
    w, h = 128, 96
    px = new(w, h)
    cx, cy = w // 2, h // 2
    # Pale concrete spall patch with a dark hole punched through it.
    disc(px, w, h, cx, cy, 15.0, SPALL, SPALL)
    disc(px, w, h, cx, cy, 9.0, (0x8b, 0x86, 0x79), (0x8b, 0x86, 0x79))
    disc(px, w, h, cx, cy, 5.5, SOOT, SOOT)
    disc(px, w, h, cx, cy, 2.5, (0x0f, 0x0d, 0x0b), (0x0f, 0x0d, 0x0b))
    cracks_from(px, w, h, cx, cy, 7, 22.0, rng, SOOT)
    # Rebar hook and rubble on the floor under the hole.
    for s in range(9):
        put(px, w, h, cx + 2 + s // 3, cy - 1 - (s % 3), (0x6b, 0x5f, 0x4e))
    for _ in range(14):
        x = cx + rng.randint(-16, 16)
        y = cy + 16 + rng.randint(0, 10)
        col = BONE if rng.random() < 0.45 else SAND
        put(px, w, h, x, y, col)
        put(px, w, h, x, y + 1, SOOT)
    return w, h, px


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    made = []

    w, h, px = trail_sheet(False)
    write_png(os.path.join(OUT, "rocket_smoke_trail.png"), w, h, px)
    made.append(("rocket_smoke_trail", w, h, px))

    w, h, px = trail_sheet(True)
    write_png(os.path.join(OUT, "rocket_steer_trail.png"), w, h, px)
    made.append(("rocket_steer_trail", w, h, px))

    w, h, px = backblast_sheet()
    write_png(os.path.join(OUT, "rocket_backblast.png"), w, h, px)
    made.append(("rocket_backblast", w, h, px))

    w, h, px = arming_sheet()
    write_png(os.path.join(OUT, "rocket_arming_flash.png"), w, h, px)
    made.append(("rocket_arming_flash", w, h, px))

    for name, size, core, rub, crk in [
        ("rocket_impact_small", 48, 7.0, 6, 4),
        ("rocket_impact_medium", 72, 12.0, 10, 6),
    ]:
        w, h, px = impact_ground(size, core, rub, crk, random.Random(len(name)))
        write_png(os.path.join(OUT, name + ".png"), w, h, px)
        made.append((name, w, h, px))

    w, h, px = impact_wall(random.Random(23))
    write_png(os.path.join(OUT, "rocket_impact_wall.png"), w, h, px)
    made.append(("rocket_impact_wall", w, h, px))

    # Previews: each sheet at 3x, plus one contact sheet of everything.
    pad = 6
    sheets = []
    for name, w, h, px in made:
        nw, nh, npx = scale(w, h, px, 3)
        write_png(os.path.join(PREV, name + "_3x.png"), nw, nh, npx)
        sheets.append((name, nw, nh, npx))
    cw = max(s[1] for s in sheets) + pad * 2
    ch = sum(s[2] + pad for s in sheets) + pad
    contact = new(cw, ch, (0x14, 0x1c, 0x24, 255))
    y = pad
    for name, nw, nh, npx in sheets:
        over(contact, cw, ch, npx, nw, nh, pad, y)
        y += nh + pad
    write_png(os.path.join(PREV, "contact_rocket_fx.png"), cw, ch, contact)
    for name, w, h, _ in made:
        print("%-22s %dx%d -> art/fx/%s.png" % (name, w, h, name))


if __name__ == "__main__":
    main()
