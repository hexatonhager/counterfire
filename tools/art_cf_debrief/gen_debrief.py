"""Counterfire debrief art: victory and defeat banners, five rank badges,
four stat icons.

Rules kept from the work order (msg 819): one meaning per colour, alpha 0 or
255 only, previews on light and dark, art/debrief/debrief_manifest.json.

Colour meanings:
    amber  #e0a030  a win, success, reward
    red    #c23b2e  a loss, failure
    bronze #b06a3a  rank 1
    silver #c8d2dc  rank 2
    gold   #e0a030  rank 3
    plat   #8fb8c3  rank 4
    elite  #e04a3a  rank 5
    bone   #e8ece6  a stat, neutral information
    dark   #14160f  the panel field under everything
"""
import os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hardpaint import C

OUT = os.path.join(HERE, "..", "..", "art", "debrief")

EDGE = (0x0c, 0x0e, 0x0d, 255)
FIELD = (0x14, 0x16, 0x0f, 255)
AMBER = (0xe0, 0xa0, 0x30, 255)
RED = (0xc2, 0x3b, 0x2e, 255)
BRONZE = (0xb0, 0x6a, 0x3a, 255)
SILVER = (0xc8, 0xd2, 0xdc, 255)
GOLD = (0xe0, 0xa0, 0x30, 255)
PLAT = (0x8f, 0xb8, 0xc3, 255)
ELITE = (0xe0, 0x4a, 0x3a, 255)
BONE = (0xe8, 0xec, 0xe6, 255)


def star_pts(cx, cy, r):
    """Five point star, one point up."""
    import math
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.40
        pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
    return pts


def chevron_pts(cx, cy, half_w, thick):
    """A thick upward chevron with its lowest point at cy."""
    h = half_w * 0.55
    return [(cx - half_w, cy), (cx, cy - h), (cx + half_w, cy),
            (cx + half_w, cy + thick), (cx, cy - h + thick), (cx - half_w, cy + thick)]


# ---------------------------------------------------------------- banners
def banner(w, h, frame, kind):
    """Wide debrief banner: a solid coloured frame round a dark field, a
    medallion on the left, clear space on the right for the result text."""
    c = C(w, h)
    X = lambda v: v * w / 512.0
    Y = lambda v: v * h / 256.0
    R = lambda v: v * h / 256.0

    # plate: dark rim, a solid coloured band, then the dark field
    c.fill(c.m_rrect(X(4), Y(24), X(508), Y(232), R(22)), EDGE)
    c.fill(c.m_rrect(X(12), Y(32), X(500), Y(224), R(16)), frame)
    c.fill(c.m_rrect(X(26), Y(46), X(486), Y(210), R(8)), FIELD)

    # medallion on the left: ring, dark well, emblem
    cx, cy, rr = X(112), Y(128), R(64)
    c.fill(c.m_ellipse(cx, cy, rr, rr), EDGE)
    c.fill(c.m_ellipse(cx, cy, rr - R(7), rr - R(7)), frame)
    c.fill(c.m_ellipse(cx, cy, rr - R(16), rr - R(16)), FIELD)

    if kind == "victory":
        c.fill(c.m_poly(star_pts(cx, cy, rr * 0.62)), frame)
    else:
        # a broken bar: two pieces with a clear gap, reads as a break, not a win
        top = c.m_poly([(cx - R(34), cy - R(30)), (cx - R(4), cy - R(30)),
                        (cx - R(4), cy - R(18)), (cx - R(34), cy - R(18))])
        bot = c.m_poly([(cx + R(4), cy + R(2)), (cx + R(34), cy + R(2)),
                        (cx + R(34), cy + R(14)), (cx + R(4), cy + R(14))])
        c.fill(top, frame)
        c.fill(bot, frame)
        c.fill(c.m_rect(cx - R(26), cy - R(6), cx + R(26), cy + R(6)), EDGE)
    return c


# ------------------------------------------------------------- rank badges
def rank(c, S, colour, chev, star, wings):
    k = S / 256.0
    P = lambda v: v * k

    c.fill(c.m_poly([(P(34), P(22)), (P(222), P(22)), (P(222), P(152)),
                     (P(128), P(240)), (P(34), P(152))]), EDGE)
    c.fill(c.m_poly([(P(46), P(34)), (P(210), P(34)), (P(210), P(146)),
                     (P(128), P(226)), (P(46), P(146))]), colour)
    c.fill(c.m_poly([(P(64), P(52)), (P(192), P(52)), (P(192), P(136)),
                     (P(128), P(200)), (P(64), P(136))]), FIELD)

    if wings:
        for x0 in (P(66), P(158)):
            c.fill(c.m_rect(x0, P(146), x0 + P(32), P(154)), colour)
            c.fill(c.m_rect(x0 + P(6), P(158), x0 + P(26), P(164)), colour)

    ys = {1: [P(150)], 2: [P(166), P(126)], 3: [P(176), P(146), P(116)]}[chev]
    if star and chev == 3:
        ys = [P(174), P(146), P(118)]
    for y in ys:
        c.fill(c.m_poly(chevron_pts(P(128), y, P(38), P(15))), colour)
    if star:
        c.fill(c.m_poly(star_pts(P(128), P(76), P(22))), colour)
    return c


# --------------------------------------------------------------- stat icons
def stat(c, S, kind):
    """One meaning per shape, bone colour with a dark rim so it reads on both."""
    c2 = S
    k = S / 96.0
    P = lambda v: v * k
    rim = max(1, int(round(2 * k)))

    def pop(mask, col):
        c.fill(mask, EDGE)
        grow = mask
        for _ in range(rim):
            ring = set()
            for (x, y) in grow:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    p = (x + dx, y + dy)
                    if p not in grow:
                        ring.add(p)
            grow = grow | ring
        c.fill(grow, EDGE)
        c.fill(mask, col)

    if kind == "kills":
        # a tally: three bars and one slash across them
        for x0 in (P(22), P(41), P(60)):
            pop(c.m_rect(x0, P(24), x0 + P(9), P(74)), BONE)
        pop(c.m_capsule(P(16), P(66), P(76), P(32), P(5)), BONE)
    elif kind == "accuracy":
        # crosshair: ring, four ticks, centre dot
        ring = c.m_ellipse(P(48), P(48), P(26), P(26)) - c.m_ellipse(P(48), P(48), P(19), P(19))
        pop(ring, BONE)
        for (x0, y0, x1, y1) in ((P(45), P(6), P(52), P(18)), (P(45), P(78), P(52), P(90)),
                                 (P(6), P(45), P(18), P(52)), (P(78), P(45), P(90), P(52))):
            pop(c.m_rect(x0, y0, x1, y1), BONE)
        pop(c.m_ellipse(P(48), P(48), P(6), P(6)), BONE)
    elif kind == "objectives":
        pop(c.m_rect(P(20), P(10), P(28), P(88)), BONE)
        flag = c.m_poly([(P(30), P(14)), (P(82), P(27)), (P(30), P(46))])
        pop(flag, BONE)
        pop(c.m_rect(P(12), P(84), P(36), P(90)), BONE)
    elif kind == "time":
        pop(c.m_rect(P(42), P(4), P(54), P(11)), BONE)           # button
        pop(c.m_rect(P(38), P(9), P(58), P(16)), BONE)           # crown
        ring = c.m_ellipse(P(48), P(56), P(28), P(28)) - c.m_ellipse(P(48), P(56), P(22), P(22))
        pop(ring, BONE)
        pop(c.m_capsule(P(48), P(56), P(59), P(43), P(2)), BONE)  # hand to 2 o'clock
        pop(c.m_ellipse(P(48), P(56), P(3), P(3)), BONE)
    return c


def half(c):
    out = C(c.w // 2, c.h // 2)
    for y in range(c.h // 2):
        for x in range(c.w // 2):
            px = [c.px[2 * y + dy][2 * x + dx] for dy in (0, 1) for dx in (0, 1)]
            got = [p for p in px if p is not None]
            if len(got) >= 2:
                out.px[y][x] = max(set(got), key=got.count)
    return out


def clean(c):
    for y in range(c.h):
        for x in range(c.w):
            p = c.px[y][x]
            c.px[y][x] = None if p is None else (p[0], p[1], p[2], 255)


RANKS = [
    ("bronze", BRONZE, 1, False, False),
    ("silver", SILVER, 2, False, False),
    ("gold", GOLD, 3, False, False),
    ("platinum", PLAT, 3, True, False),
    ("elite", ELITE, 3, True, True),
]

STATS = [("kills", "kills"), ("accuracy", "accuracy"),
         ("objectives", "objectives"), ("time", "time")]


def main():
    os.makedirs(OUT, exist_ok=True)
    for kind, frame in (("victory", AMBER), ("defeat", RED)):
        c = banner(512, 256, frame, kind)
        clean(c)
        c.save(os.path.join(OUT, "banner_%s_512x256.png" % kind))
        half(c).save(os.path.join(OUT, "banner_%s_256x128.png" % kind))
        print("banner", kind)

    for name, colour, chev, star, wings in RANKS:
        for S in (256, 96, 48):
            c = C(S, S)
            rank(c, S, colour, chev, star, wings)
            clean(c)
            c.save(os.path.join(OUT, "rank_%s_%d.png" % (name, S)))
        print("rank", name)

    for kind, _ in STATS:
        for S in (96, 48):
            c = C(S, S)
            stat(c, S, kind)
            clean(c)
            c.save(os.path.join(OUT, "stat_%s_%d.png" % (kind, S)))
        print("stat", kind)


if __name__ == "__main__":
    main()
