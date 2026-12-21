"""Counterfire end screen panels: win and loss.

One colour fill (bone) with transparent cuts, so the game tints the whole
plate: amber for a win, red for a loss. Drawn in 512 x 288 design units and
rendered at 512x288 and at 256x144 from the same numbers.

Layout, in design units:
  outer frame      ring, 4 px, r 18
  header rule      y 96, full width inside the frame
  score band       y 112 to 196 left clear, corner ticks at both ends
  retry button     outline 196 x 44 at y 226, centred, with a retry arc glyph
  emblem           circle r 34 at (64, 56), star for a win, down chevrons for a loss
"""
from hardpaint import C

BONE = (0xE8, 0xEC, 0xE6, 255)


class Panel:
    def __init__(self, w, h, design=(512, 288)):
        self.s = min(w / float(design[0]), h / float(design[1]))
        self.w, self.h = w, h
        self.c = C(w, h, None)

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
        self.c.fill(mask, BONE)

    def cut(self, mask):
        for (x, y) in mask:
            if 0 <= x < self.w and 0 <= y < self.h:
                self.c.px[y][x] = None


def _frame(p, w=512, h=288):
    p.add(p.rrect(0, 0, w, h, 18))
    p.cut(p.rrect(4, 4, w - 4, h - 4, 15))
    # inner guide hairline
    p.add(p.rrect(14, 14, w - 14, h - 14, 11))
    p.cut(p.rrect(15, 15, w - 15, h - 15, 10))


def _star(p, cx, cy, r, ri=0.46):
    import math
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * ri
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts


def draw_panel(kind, w, h):
    p = Panel(w, h)
    _frame(p)

    # header rule with a gap around the emblem
    p.add(p.rect(112, 94, 484, 98))
    p.add(p.rect(28, 94, 96, 98))

    # score band ticks: four corner brackets, band left clear for the score line
    t = 3
    for (x, y) in ((28, 112), (484 - 26, 112), (28, 196 - 26), (484 - 26, 196 - 26)):
        p.add(p.rect(x, y, x + 26, y + t))
        p.add(p.rect(x if x < 256 else x + 26 - t, y, x + t if x < 256 else x + 26, y + 26))

    # emblem: ring with a star (win) or two down chevrons (loss)
    p.add(p.ell(64, 56, 34))
    p.cut(p.ell(64, 56, 27))
    if kind == "win":
        p.add(p.poly(_star(p, 64, 56, 22)))
    else:
        p.add(p.cap(50, 46, 64, 60, 4))
        p.add(p.cap(78, 46, 64, 60, 4))
        p.add(p.cap(50, 60, 64, 74, 4))
        p.add(p.cap(78, 60, 64, 74, 4))

    # retry button: outline with a retry arc at its left and a label guide bar
    p.add(p.rrect(158, 226, 354, 270, 10))
    p.cut(p.rrect(162, 230, 350, 266, 8))
    p.add(p.rect(196, 246, 320, 250))
    # arc with an arrow head
    ring = p.ell(180, 248, 9) - p.ell(180, 248, 4)
    p.add(ring)
    p.cut(p.poly([(180, 248), (180, 232), (198, 236)]))
    p.add(p.poly([(186, 235), (196, 242), (184, 246)]))
    return p.c
