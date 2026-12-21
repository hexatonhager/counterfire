"""Counterfire damage feedback: four screen edge arcs, a low health frame and
a hit marker cross.

Order: room msg 819 slot 2. Alpha 0 or 255 only, no soft glow, every piece
shown on a sky and a dark wall, and on a 1220 px wide preview with the HUD.

The arcs are elliptical bands that hug one screen edge. front is the top edge,
back the bottom, left and right the sides. Each band is, from the edge inward:
a dark keyline, the damage red, a bone hot line, a dark keyline. That is what
makes it read on a bright sky and on a dark wall.
"""
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hardpaint import C

OUT = os.path.join(HERE, "..", "..", "art", "damage")
PREV = os.path.join(OUT, "previews")

EDGE = (0x0c, 0x0e, 0x0d, 255)
RED = (0xc2, 0x3b, 0x2e, 255)
BONE = (0xf2, 0xf4, 0xee, 255)
PANEL = (0x14, 0x16, 0x0f, 255)
AMBER = (0xe0, 0xa0, 0x30, 255)
FIELD = (0x24, 0x28, 0x22, 255)

# band edges, px in from the outer edge
BANDS = [(0, 4, EDGE), (4, 38, RED), (38, 44, BONE), (44, 47, EDGE)]

SIDES = {"front": "up", "back": "down", "left": "left", "right": "right"}


def draw_arc(c, side, rx, ry, cx, cy, half_deg=30.0, thick=47):
    """Paint one edge arc into c. rx, ry are the outer radii in px, thick is the
    band thickness in px. The band is measured inward from the outer ellipse."""
    ca = math.cos(math.radians(half_deg))
    up = SIDES[side]

    for y in range(c.h):
        for x in range(c.w):
            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            nx = dx / rx
            ny = dy / ry
            e = (nx * nx + ny * ny) ** 0.5
            if e > 1.0:
                continue
            # px distance inward from the outer ellipse
            f = math.hypot(dx / (rx * rx), dy / (ry * ry))
            if f == 0.0:
                continue
            din = (1.0 - e) / f
            if din > thick:
                continue
            if up == "up":
                if -ny / e < ca:
                    continue
            elif up == "down":
                if ny / e < ca:
                    continue
            elif up == "left":
                if -nx / e < ca:
                    continue
            else:
                if nx / e < ca:
                    continue
            for (p0, p1, col) in BANDS:
                if p0 <= din < p1:
                    c.px[y][x] = col
                    break


def edge_arc(w, h, side, margin=22, thick=47):
    c = C(w, h)
    t = thick
    rxh = w * 0.62
    ryv = h * 0.60
    if side == "front":
        rx, ry = max(rxh, t * 2), ryv
        draw_arc(c, side, rx, ry, w / 2.0, margin + ry, 30.0, t)
    elif side == "back":
        rx, ry = max(rxh, t * 2), ryv
        draw_arc(c, side, rx, ry, w / 2.0, h - margin - ry, 30.0, t)
    elif side == "left":
        rx, ry = rxh, max(ryv, t * 2)
        draw_arc(c, side, rx, ry, margin + rx, h / 2.0, 30.0, t)
    else:
        rx, ry = rxh, max(ryv, t * 2)
        draw_arc(c, side, rx, ry, w - margin - rx, h / 2.0, 30.0, t)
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


def hitmarker(S):
    """Cross of four ticks with a clear gap in the middle. No soft edge."""
    c = C(S, S)
    k = S / 64.0
    P = lambda v: v * k
    rim = max(1, int(round(2 * k)))
    ticks = [(P(28), P(4), P(36), P(23)), (P(28), P(41), P(36), P(60)),
             (P(4), P(28), P(23), P(36)), (P(41), P(28), P(60), P(36))]
    for (x0, y0, x1, y1) in ticks:
        c.fill(c.m_rect(x0 - rim, y0 - rim, x1 + rim, y1 + rim), EDGE)
    for (x0, y0, x1, y1) in ticks:
        c.fill(c.m_rect(x0, y0, x1, y1), BONE)
    return c


def band_ring(c, p, q, col):
    """An unfilled rectangular frame from p px in to q px in."""
    W, H = c.w, c.h
    for (x0, y0, x1, y1) in ((0, p, W, q), (0, H - q, W, H - p),
                             (p, p, q, H - p), (W - q, p, W - p, H - p)):
        c.fill(c.m_rect(x0, y0, x1, y1), col)


def low_health(w=1080, h=2400):
    """A clear red edge frame. No glow, no fade: four flat bands."""
    c = C(w, h)
    band_ring(c, 0, 8, EDGE)
    band_ring(c, 8, 30, RED)
    band_ring(c, 30, 36, EDGE)
    # corner braces in bone on the inside of the frame, two bars per corner
    p, b, t = 46, 150, 14
    for (left, top) in ((0, 0), (1, 0), (0, 1), (1, 1)):
        x0 = p if left == 0 else w - p - b
        y0 = p if top == 0 else h - p - t
        c.fill(c.m_rect(x0, y0, x0 + b, y0 + t), BONE)
        x1 = p if left == 0 else w - p - t
        y1 = p if top == 0 else h - p - b
        c.fill(c.m_rect(x1, y1, x1 + t, y1 + b), BONE)
    return c


def clean(c):
    for y in range(c.h):
        for x in range(c.w):
            p = c.px[y][x]
            c.px[y][x] = None if p is None else (p[0], p[1], p[2], 255)


# ------------------------------------------------------------------ previews
SKY = (0x8f, 0xb8, 0xd8, 255)
WALL = (0x2b, 0x2b, 0x28, 255)


def scene(w, h, side_colour):
    c = C(w, h, bg=side_colour)
    return c


def hud_stand_in(c):
    """A rough HUD block for the preview only. Not a game asset."""
    w, h = c.w, c.h
    # bottom left ammo panel
    c.fill(c.m_rrect(28, h - 132, 300, h - 28, 10), EDGE)
    c.fill(c.m_rrect(34, h - 126, 294, h - 34, 8), PANEL)
    for i in range(3):
        c.fill(c.m_rect(48, h - 116 + i * 22, 48 + 96 - i * 18, h - 106 + i * 22), AMBER)
    c.fill(c.m_rect(48, h - 60, 168, h - 52), BONE)
    # top right objective block
    c.fill(c.m_rrect(w - 372, 28, w - 28, 92, 8), EDGE)
    c.fill(c.m_rrect(w - 366, 34, w - 34, 86, 6), PANEL)
    c.fill(c.m_rect(w - 348, 52, w - 168, 60), BONE)
    c.fill(c.m_rect(w - 348, 66, w - 220, 72), AMBER)
    return c


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)

    for side in ("front", "back", "left", "right"):
        c = edge_arc(512, 512, side)
        clean(c)
        c.save(os.path.join(OUT, "arc_%s_512.png" % side))
        half(c).save(os.path.join(OUT, "arc_%s_256.png" % side))
        print("arc", side)

    for S in (64, 32):
        c = hitmarker(S)
        clean(c)
        c.save(os.path.join(OUT, "hitmarker_%d.png" % S))
    print("hitmarker")

    c = low_health()
    clean(c)
    c.save(os.path.join(OUT, "low_health_frame_1080x2400.png"))
    print("frame")

    # previews: sky, dark wall, and the 1220 px HUD scene
    for name, bg in (("sky", SKY), ("dark", WALL)):
        c = C(512, 512, bg=bg)
        centres = {"front": (256, 22 + 512 * 0.60),
                   "back": (256, 490 - 512 * 0.60),
                   "left": (22 + 512 * 0.62, 256),
                   "right": (490 - 512 * 0.62, 256)}
        for side in ("front", "back", "left", "right"):
            a = C(512, 512)
            cx, cy = centres[side]
            draw_arc(a, side, max(512 * 0.62, 94), 512 * 0.60, cx, cy, 30.0, 47)
            for y in range(512):
                for x in range(512):
                    if a.px[y][x] is not None:
                        c.px[y][x] = a.px[y][x]
        hm = hitmarker(64)
        for y in range(64):
            for x in range(64):
                p = hm.px[y][x]
                if p is not None:
                    c.px[256 - 32 + y][256 - 32 + x] = p
        c.save(os.path.join(PREV, "arcs_on_%s_512.png" % name))
        print("preview", name)

    w, h = 1220, 686
    c = C(w, h, bg=SKY)
    c.fill(c.m_rect(0, 340, w, h), WALL)
    for side in ("front", "back", "left", "right"):
        a = edge_arc(w, h, side)
        for y in range(h):
            for x in range(w):
                if a.px[y][x] is not None:
                    c.px[y][x] = a.px[y][x]
    hud_stand_in(c)
    hm = hitmarker(64)
    for y in range(64):
        for x in range(64):
            p = hm.px[y][x]
            if p is not None:
                c.px[h // 2 - 32 + y][w // 2 - 32 + x] = p
    c.save(os.path.join(PREV, "arcs_with_hud_1220x686.png"))
    print("preview hud")

    # the frame on its own, on the two backgrounds
    lf = low_health()
    for name, bg in (("dark", WALL), ("sky", SKY)):
        c = C(540, 1200, bg=bg)
        for y in range(1200):
            for x in range(540):
                sy = int(y * 2400 / 1200)
                sx = int(x * 1080 / 540)
                p = lf.px[sy][sx]
                if p is not None:
                    c.px[y][x] = p
        c.save(os.path.join(PREV, "low_health_frame_on_%s.png" % name))
    print("preview frame")


if __name__ == "__main__":
    main()
