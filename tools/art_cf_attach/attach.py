"""Counterfire weapon attachment slot icons and state pips.

Six slot icons (muzzle, magazine, optic, underbarrel, stock, side rail)
drawn in 96 design units and rendered at 96 and 48 from the same numbers.
One colour (bone) with transparent cuts, so the game can tint them. No text.
Two 32 px state pips per slot: worn (filled plate with a crack notch) and
empty (hollow plate).
"""
from hardpaint import C

BONE = (0xE8, 0xEC, 0xE6, 255)
SLOTS = ["muzzle", "magazine", "optic", "underbarrel", "stock", "side_rail"]


class P:
    def __init__(self, size, design=96.0, col=BONE):
        self.s = size / design
        self.c = C(size, size, None)
        self.col = col

    def _p(self, v):
        return int(round(v * self.s))

    def rect(self, x0, y0, x1, y1):
        return self.c.m_rect(self._p(x0), self._p(y0), self._p(x1), self._p(y1))

    def rrect(self, x0, y0, x1, y1, r):
        return self.c.m_rrect(self._p(x0), self._p(y0), self._p(x1), self._p(y1), max(1, self._p(r)))

    def ell(self, cx, cy, rx, ry=None):
        ry = rx if ry is None else ry
        return self.c.m_ellipse(cx * self.s, cy * self.s, rx * self.s, ry * self.s)

    def poly(self, pts):
        return self.c.m_poly([(x * self.s, y * self.s) for (x, y) in pts])

    def cap(self, x0, y0, x1, y1, r):
        return self.c.m_capsule(x0 * self.s, y0 * self.s, x1 * self.s, y1 * self.s, max(0.6, r * self.s))

    def add(self, mask):
        self.c.fill(mask, self.col)

    def cut(self, mask):
        for (x, y) in mask:
            if 0 <= x < self.c.w and 0 <= y < self.c.h:
                self.c.px[y][x] = None


def draw_slot(slot, size):
    p = P(size)
    if slot == "muzzle":
        # Muzzle brake: cylinder with three ports and a barrel stub.
        p.add(p.rrect(6, 36, 70, 60, 6))
        p.add(p.rect(70, 43, 92, 53))
        for x in (18, 34, 50):
            p.cut(p.rect(x, 36, x + 8, 48))
        p.add(p.rect(6, 30, 70, 36))
    elif slot == "magazine":
        # Curved box magazine with two ribs and a base plate.
        p.add(p.poly([(30, 8), (62, 12), (66, 50), (62, 84), (30, 88), (22, 82),
                      (26, 50)]))
        p.cut(p.rect(36, 24, 56, 30))
        p.cut(p.rect(35, 42, 58, 48))
        p.cut(p.rect(34, 60, 58, 66))
        p.add(p.rect(26, 82, 66, 90))
    elif slot == "optic":
        # Scope tube with a turret and two mounts, lens ring at the right.
        p.add(p.rrect(6, 34, 90, 62, 10))
        p.add(p.rect(40, 20, 60, 34))
        p.add(p.rect(18, 62, 30, 80))
        p.add(p.rect(68, 62, 80, 80))
        p.cut(p.rrect(70, 42, 78, 54, 3))
        p.cut(p.rect(14, 44, 62, 52))
    elif slot == "underbarrel":
        # Rail section with a foregrip hanging under it.
        p.add(p.rect(6, 12, 90, 26))
        for x in range(10, 86, 16):
            p.cut(p.rect(x, 12, x + 6, 19))
        p.add(p.cap(42, 26, 42, 66, 13))
        p.cut(p.rect(34, 46, 50, 52))
        p.cut(p.rect(34, 60, 50, 66))
    elif slot == "stock":
        # Shoulder stock: neck at the left, butt plate at the right.
        p.add(p.poly([(4, 38), (62, 26), (72, 14), (90, 14), (90, 82), (72, 82),
                      (62, 62), (4, 56)]))
        p.cut(p.poly([(24, 44), (60, 36), (64, 42), (24, 50)]))
    elif slot == "side_rail":
        # Rail strip with teeth on top and a mount hole at the left.
        p.add(p.rect(4, 44, 92, 62))
        for x in range(14, 88, 14):
            p.add(p.rect(x, 34, x + 8, 44))
        p.cut(p.ell(14, 53, 4.5))
        p.cut(p.rect(92 - 14, 48, 92 - 6, 58))
    else:
        raise ValueError(slot)
    return p.c


def draw_pip(state, size=32):
    # 32 design units
    p = P(size, design=32.0)
    if state == "worn":
        p.add(p.rrect(3, 3, 29, 29, 6))
        # crack notch at the top right, plus a dot so worn reads at a glance
        p.cut(p.poly([(17, 3), (29, 3), (29, 15)]))
        p.cut(p.ell(16, 16, 4.5))
    elif state == "empty":
        p.add(p.rrect(3, 3, 29, 29, 6))
        p.cut(p.rrect(8, 8, 24, 24, 3))
    else:
        raise ValueError(state)
    return p.c
