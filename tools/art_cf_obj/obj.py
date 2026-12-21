"""Counterfire objective icons and status pips.

One colour per icon (bone), transparent holes for the inner detail, so the
game can tint them. Drawn in 96 design units and rendered at 96 and 48; the
48 px file is drawn from the same numbers, so the edge stays hard and the
alpha is only 0 or 255.
"""
import math

from hardpaint import C

BONE = (232, 236, 230, 255)


def _px(v, s):
    return int(round(v * s))


class Icon:
    def __init__(self, size, design=96.0):
        self.s = size / design
        self.c = C(size, size, None)

    def add(self, mask):
        self.c.fill(mask, BONE)

    def cut(self, mask):
        for (x, y) in mask:
            if 0 <= x < self.c.w and 0 <= y < self.c.h:
                self.c.px[y][x] = None

    def rect(self, x0, y0, x1, y1):
        s = self.s
        return self.c.m_rect(_px(x0, s), _px(y0, s), _px(x1, s), _px(y1, s))

    def rrect(self, x0, y0, x1, y1, r):
        s = self.s
        return self.c.m_rrect(_px(x0, s), _px(y0, s), _px(x1, s), _px(y1, s), _px(r, s))

    def ell(self, cx, cy, rx, ry):
        s = self.s
        return self.c.m_ellipse(_px(cx, s), _px(cy, s), _px(rx, s), _px(ry, s))

    def poly(self, pts):
        s = self.s
        return self.c.m_poly([(_px(x, s), _px(y, s)) for (x, y) in pts])

    def star(self, cx, cy, r_out, r_in, points=8):
        pts = []
        for i in range(points * 2):
            a = -math.pi / 2 + i * math.pi / points
            r = r_out if i % 2 == 0 else r_in
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        return self.poly(pts)


def capture(ic):
    """A flag planted on a base plate."""
    ic.add(ic.rect(26, 12, 34, 78))                    # pole
    ic.add(ic.poly([(34, 16), (84, 28), (34, 44)]))     # pennant
    ic.add(ic.rrect(18, 76, 56, 86, 3))                 # base
    ic.cut(ic.poly([(44, 24), (70, 29), (44, 36)]))     # coarse inner detail


def defend(ic):
    """A shield with a chevron cut out of it."""
    ic.add(ic.poly([(48, 8), (86, 20), (86, 50), (48, 88), (10, 50), (10, 20)]))
    ic.cut(ic.poly([(28, 36), (48, 56), (68, 36), (68, 50), (48, 70), (28, 50)]))


def extract(ic):
    """An arrow rising out of an open box."""
    ic.add(ic.poly([(12, 50), (22, 50), (22, 84), (12, 84)]))          # left wall
    ic.add(ic.poly([(74, 50), (84, 50), (84, 84), (74, 84)]))          # right wall
    ic.add(ic.poly([(12, 76), (84, 76), (84, 86), (12, 86)]))          # floor
    ic.add(ic.poly([(42, 40), (54, 40), (54, 80), (42, 80)]))          # shaft
    ic.add(ic.poly([(30, 40), (66, 40), (48, 8)]))                     # head
    ic.cut(ic.poly([(44, 62), (52, 62), (52, 74), (44, 74)]))          # shaft notch


def destroy(ic):
    """A burst with a clear core."""
    ic.add(ic.star(48, 48, 42, 18, 8))
    ic.cut(ic.ell(48, 48, 9, 9))


def escort(ic):
    """Two stacked arrows moving right together."""
    ic.add(ic.poly([(14, 24), (52, 48), (14, 72)]))
    ic.add(ic.poly([(44, 24), (82, 48), (44, 72)]))
    ic.cut(ic.poly([(56, 42), (66, 48), (56, 54)]))


def survive(ic):
    """An hourglass: time runs out. Solid, pinched at the waist, so it holds at 48."""
    ic.add(ic.poly([(20, 10), (76, 10), (76, 22), (54, 48), (76, 74), (76, 86), (20, 86), (20, 74), (42, 48), (20, 22)]))
    ic.cut(ic.rect(30, 20, 60, 26))   # sand line, top bulb
    ic.cut(ic.rect(30, 70, 60, 76))   # sand line, bottom bulb


MODES = [
    ("capture", capture),
    ("defend", defend),
    ("extract", extract),
    ("destroy", destroy),
    ("escort", escort),
    ("survive", survive),
]


def pip_held(ic):
    """Held: one solid block."""
    ic.add(ic.rrect(4, 4, 28, 28, 3))


def pip_contested(ic):
    """Contested: the same block split in two, moving apart."""
    ic.add(ic.rect(3, 5, 14, 27))
    ic.add(ic.rect(18, 5, 29, 27))
    ic.cut(ic.rect(13, 3, 19, 29))


PIPS = [
    ("pip_held", pip_held),
    ("pip_contested", pip_contested),
]


def render(draw, size, path, design=96.0):
    ic = Icon(size, design)
    draw(ic)
    ic.c.save(path)
    return path
