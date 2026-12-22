"""Counterfire civilian, bomber and special forces markers, plus a loss card.

Markers come from one 32 unit drawing grid so every edge is a whole pixel:
the 32 file is drawn on the grid, the 64 file is the same drawing stepped up
2x with the detail that only fits there.

Palette (ui/cf_theme.gd): bg #0c0e0d, panel light #1b1d18, amber #c9a25a,
text cream #e2dccb, muted #948f7e, US teal #7e9da6, INS red #b3644f.
"""
import math

from hardpaint import C

GRID = 32.0
BG = (12, 14, 13, 255)
INK = (12, 14, 13, 255)
CREAM = (226, 220, 203, 255)
AMBER = (201, 162, 90, 255)
MUTED = (148, 143, 126, 255)
TEAL = (126, 157, 166, 255)
RED = (179, 100, 79, 255)
PANEL = (27, 29, 24, 255)
LINE = (58, 60, 51, 255)


class Mark:
    def __init__(self, S):
        self.S = S
        self.k = S / GRID
        self.c = C(S, S)

    def s(self, v):
        return v * self.k

    def rect(self, x0, y0, x1, y1):
        return self.c.m_rect(self.s(x0), self.s(y0), self.s(x1), self.s(y1))

    def disc(self, r, cx=16.0, cy=16.0):
        return self.c.m_ellipse(self.s(cx), self.s(cy), self.s(r), self.s(r))

    def ring(self, r_out, r_in, cx=16.0, cy=16.0):
        return self.disc(r_out, cx, cy) - self.disc(r_in, cx, cy)

    def poly(self, pts):
        return self.c.m_poly([(self.s(x), self.s(y)) for (x, y) in pts])

    def star(self, r_out, r_in, cy=16.0, cx=16.0):
        pts = []
        for i in range(10):
            ang = -math.pi / 2 + i * math.pi / 5
            r = r_out if i % 2 == 0 else r_in
            pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
        return self.poly(pts)

    def paint(self, mask, col):
        self.c.fill(mask, col)

    def save(self, path):
        self.c.save(path)


def person(m):
    """Head and shoulders, cut out of the disc so it reads at 32."""
    body = m.poly([(11, 24), (11, 18), (13, 16), (19, 16), (21, 18), (21, 24)])
    body |= m.disc(2.7, 16, 11.5)
    return body


def marker(name, S):
    m = Mark(S)
    hexring = m.ring(11.5, 9.5)

    if name in ("marker_civilian", "marker_bomber_veiled"):
        m.paint(m.disc(9.5), CREAM)
        m.paint(hexring, INK)
        m.paint(person(m), INK)
    elif name == "marker_bomber_revealed":
        m.paint(m.disc(9.5), RED)
        m.paint(hexring, INK)
        # bomb ball, fuse and spark, ink on red
        m.paint(m.disc(4.2, 15.5, 18.5), INK)
        m.paint(m.rect(17, 11, 20, 14), INK)
        m.paint(m.rect(20, 9, 22, 14), INK)
        m.paint(m.rect(22, 8, 24, 10), CREAM)   # spark
        m.paint(m.rect(13, 6, 15, 8), CREAM)    # second spark
    elif name == "marker_special":
        m.paint(m.disc(9.5), TEAL)
        m.paint(hexring, INK)
        m.paint(m.star(6.2, 2.7), INK)
    else:
        raise ValueError(name)
    return m


def dead_icon(name, S):
    """Civilian lost: the civilian mark with a red strike band across it."""
    m = Mark(S)
    m.paint(m.disc(9.5), CREAM)
    m.paint(m.ring(11.5, 9.5), INK)
    m.paint(person(m), INK)
    # red slash with a 2 px ink edge on each side, so it reads on any ground
    m.paint(m.poly([(2, 24), (25, 2), (30, 2), (7, 30)]), INK)
    m.paint(m.poly([(2, 24), (25, 2), (27, 2), (4, 26)]), RED)
    return m
