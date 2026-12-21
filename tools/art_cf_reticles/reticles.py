"""Counterfire reticle set.

Hard masks on a 128 design grid, scaled to 128 and 64 from the same numbers.
One colour bone #e8ece6, transparent cuts, alpha 0 or 255 only.
Every mark keeps the middle clear and stays inside a 24 px margin on the
design grid, which is a 12 px margin at 64.
"""
import math

from hardpaint import C

BONE = (232, 236, 230, 255)
NAMES = [
    "reticle_optic_red_dot",
    "reticle_optic_holo",
    "reticle_optic_acog",
    "reticle_optic_scope",
    "reticle_optic_canted",
    "reticle_optic_iron",
    "reticle_hitmarker",
    "reticle_hitkill",
]


class Reticle:
    def __init__(self, S):
        self.S = S
        self.k = S / 128.0
        self.c = C(S, S)
        self.bone = set()

    def s(self, v):
        return v * self.k

    def rect(self, x0, y0, x1, y1):
        return self.c.m_rect(int(round(self.s(x0))), int(round(self.s(y0))),
                             int(round(self.s(x1))), int(round(self.s(y1))))

    def rrect(self, x0, y0, x1, y1, r):
        return self.c.m_rrect(self.s(x0), self.s(y0), self.s(x1), self.s(y1),
                              max(1.0, self.s(r)))

    def ell(self, cx, cy, rx, ry=None):
        ry = rx if ry is None else ry
        return self.c.m_ellipse(self.s(cx), self.s(cy), self.s(rx), self.s(ry))

    def poly(self, pts):
        return self.c.m_poly([(self.s(x), self.s(y)) for (x, y) in pts])

    def bar(self, cx, cy, ang, r0, r1, w):
        """A thick bar on a ray from the centre, from r0 to r1."""
        dx, dy = math.cos(ang), math.sin(ang)
        half = w / 2.0
        pts = [
            (cx + dx * r0 - dy * half, cy + dy * r0 + dx * half),
            (cx + dx * r1 - dy * half, cy + dy * r1 + dx * half),
            (cx + dx * r1 + dy * half, cy + dy * r1 - dx * half),
            (cx + dx * r0 + dy * half, cy + dy * r0 - dx * half),
        ]
        return self.poly(pts)

    def ring(self, cx, cy, r_out, r_in):
        return self.ell(cx, cy, r_out) - self.ell(cx, cy, r_in)

    def arcs(self, cx, cy, r_out, r_in, angles, half_span):
        out = set()
        for a in angles:
            out |= (self.ell(cx, cy, r_out) - self.ell(cx, cy, r_in)) & self.wedge(cx, cy, a, half_span, r_out)
        return out

    def wedge(self, cx, cy, ang, half_span, r_out):
        pts = [(cx, cy)]
        n = 12
        for i in range(n + 1):
            a = ang - half_span + 2 * half_span * i / n
            pts.append((cx + math.cos(a) * (r_out + 4), cy + math.sin(a) * (r_out + 4)))
        return self.poly(pts)

    def add(self, mask):
        self.bone |= mask

    def cut(self, mask):
        self.bone -= mask

    def save(self, path):
        for (x, y) in self.bone:
            if 0 <= x < self.S and 0 <= y < self.S:
                self.c.px[y][x] = BONE
        self.c.save(path)


def build(name, S):
    """All shapes live on a 128 grid with the centre at (64, 64)."""
    g = Reticle(S)
    C0 = 64.0

    if name == "reticle_optic_red_dot":
        g.add(g.ring(C0, C0, 32, 26))          # ring round the dot
        g.add(g.ell(C0, C0, 3))                # 2 moa centre dot
        for a in (0, math.pi / 2, math.pi, -math.pi / 2):
            g.add(g.bar(C0, C0, a, 35, 40, 5))  # four outer ticks, inside the margin

    elif name == "reticle_optic_holo":
        g.add(g.ring(C0, C0, 40, 33))           # 65 moa ring
        g.add(g.ell(C0, C0, 4))                 # 1 moa dot
        for a in (math.radians(45), math.radians(135), math.radians(225), math.radians(315)):
            g.add(g.bar(C0, C0, a, 17, 26, 4))  # four hold marks

    elif name == "reticle_optic_acog":
        # downward chevron sits above the point of aim
        g.add(g.poly([(C0, 26), (C0 + 19, 52), (C0 + 11, 52), (C0, 38),
                      (C0 - 11, 52), (C0 - 19, 52)]))
        g.add(g.bar(C0, C0, math.pi / 2, 22, 40, 4))    # stem under the tip
        g.add(g.rrect(C0 - 22, 78, C0 + 22, 82, 2))     # range bar
        for x in (C0 - 32, C0 + 29):
            g.add(g.rrect(x, 73, x + 3, 87, 1))         # range ticks
        g.add(g.ell(C0, 64, 2))                          # centre pip

    elif name == "reticle_optic_scope":
        g.add(g.rect(C0 - 40, C0 - 4, C0 - 28, C0 + 4))  # heavy posts
        g.add(g.rect(C0 + 28, C0 - 4, C0 + 40, C0 + 4))
        g.add(g.rect(C0 - 4, C0 - 40, C0 + 4, C0 - 28))
        g.add(g.rect(C0 - 4, C0 + 28, C0 + 4, C0 + 40))
        g.add(g.rect(C0 - 28, C0 - 2, C0 - 9, C0 + 2))  # thin bars to the gap
        g.add(g.rect(C0 + 9, C0 - 2, C0 + 28, C0 + 2))
        g.add(g.rect(C0 - 2, C0 - 28, C0 + 2, C0 - 9))
        g.add(g.rect(C0 - 2, C0 + 9, C0 + 2, C0 + 28))
        for d in (15, 22):                               # mil dots on the bars
            for (dx, dy) in ((d, 0), (-d, 0), (0, d), (0, -d)):
                g.add(g.ell(C0 + dx, C0 + dy, 3))
        g.add(g.ell(C0, C0, 2))                          # centre dot

    elif name == "reticle_optic_canted":
        # crosshair turned 45 degrees, two hold bars per arm
        for a in (math.radians(45), math.radians(135), math.radians(225), math.radians(315)):
            g.add(g.bar(C0, C0, a, 11, 34, 5))
            g.add(g.bar(C0, C0, a, 40, 50, 5))
        g.add(g.ring(C0, C0, 8, 6))                       # small centre ring
        g.add(g.ell(C0, C0, 2))

    elif name == "reticle_optic_iron":
        g.add(g.rrect(C0 - 40, 92, C0 + 40, 100, 3))      # base
        g.add(g.rrect(C0 - 5, 34, C0 + 5, 95, 2))         # front post
        g.add(g.ell(C0, 36, 3))                            # post tip
        g.add(g.poly([(C0 - 38, 90), (C0 - 38, 70), (C0 - 30, 54), (C0 - 22, 66),
                      (C0 - 22, 90)]))                     # left ear
        g.add(g.poly([(C0 + 22, 90), (C0 + 22, 66), (C0 + 30, 54), (C0 + 38, 70),
                      (C0 + 38, 90)]))                     # right ear

    elif name == "reticle_hitmarker":
        for a in (math.radians(45), math.radians(135), math.radians(225), math.radians(315)):
            g.add(g.bar(C0, C0, a, 12, 26, 6))
        g.add(g.ell(C0, C0, 2))

    elif name == "reticle_hitkill":
        for a in (math.radians(45), math.radians(135), math.radians(225), math.radians(315)):
            g.add(g.bar(C0, C0, a, 12, 28, 6))
        # four short outer marks at the same diagonals, outside the ticks
        g.add(g.arcs(C0, C0, 44, 38, (math.radians(45), math.radians(135),
                                     math.radians(225), math.radians(315)),
                     math.radians(22)))
        g.add(g.ell(C0, C0, 2))

    else:
        raise SystemExit("unknown reticle: " + name)
    return g
