"""Counterfire mode and placement-step icons, 96 and 32 sets.

Seven marks on one 96 design grid: attack, defense, firefight, deploy, undo,
blocked ground and valid ground. One flat colour amber #e0a030, alpha 0 or 255
only, no dither. Each size is drawn from the same geometry at its own size, so
the 32 set is a real 32 master and not a shrink of the 96: the smallest stroke
there is 2 px and the smallest part is 2 px wide.
"""
from hardpaint import C

AMBER = (0xE0, 0xA0, 0x30, 255)

# One design grid for every mark.
GRID = 96.0


class Icon:
    def __init__(self, S):
        self.S = S
        self.k = S / GRID
        self.c = C(S, S)
        self.ink = set()

    def s(self, v):
        return v * self.k

    # Smallest drawn part: 6 grid px at 96, floored at 2 px so the 32 set holds.
    def st(self, grid_stroke):
        return max(2.0, self.s(grid_stroke))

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

    def cap(self, x0, y0, x1, y1, grid_stroke):
        return self.c.m_capsule(self.s(x0), self.s(y0), self.s(x1), self.s(y1),
                                self.st(grid_stroke) / 2.0)

    def line(self, pts, grid_stroke):
        """Polyline drawn as joined capsules, no notch at the corners."""
        out = set()
        for a, b in zip(pts, pts[1:]):
            out |= self.cap(a[0], a[1], b[0], b[1], grid_stroke)
        for (x, y) in pts:
            out |= self.ell(x, y, self.st(grid_stroke) / 2.0)
        return out

    def add(self, mask):
        self.ink |= mask

    def cut(self, mask):
        self.ink -= mask

    def save(self, path):
        for (x, y) in self.ink:
            if 0 <= x < self.S and 0 <= y < self.S:
                self.c.px[y][x] = AMBER
        self.c.save(path)


def _ring(g, cx, cy, r_out, grid_stroke):
    return g.ell(cx, cy, r_out) - g.ell(cx, cy, max(1.0, r_out - grid_stroke))


def attack(g):
    """Block arrow forward: the player pushes in."""
    g.add(g.poly([(12, 38), (48, 38), (48, 14), (86, 48),
                  (48, 82), (48, 58), (12, 58)]))


def defense(g):
    """Shield: hold the ground you were given."""
    sw = 8
    outer = g.poly([(48, 10), (80, 22), (80, 48), (48, 88), (16, 48), (16, 22)])
    inner = g.poly([(48, 10 + sw * 1.9), (80 - sw * 1.5, 22 + sw * 0.6),
                    (80 - sw * 1.5, 48 - sw * 0.2), (48, 88 - sw * 2.4),
                    (16 + sw * 1.5, 48 - sw * 0.2), (16 + sw * 1.5, 22 + sw * 0.6)])
    g.add(outer - inner)


def firefight(g):
    """Crosshair: both sides shoot, no ground changes hands."""
    sw = 6
    g.add(_ring(g, 48, 48, 26, sw))
    for (x0, y0, x1, y1) in ((48, 10, 48, 18), (48, 78, 48, 86),
                             (10, 48, 18, 48), (78, 48, 86, 48)):
        g.add(g.cap(x0, y0, x1, y1, sw))
    g.add(g.ell(48, 48, 5.5))


def deploy(g):
    """Arrow down onto a ground line: put the unit on the ground."""
    g.add(g.cap(48, 14, 48, 46, 12))
    g.add(g.poly([(26, 44), (70, 44), (48, 74)]))
    g.add(g.cap(16, 82, 80, 82, 8))


def undo(g):
    """Arrow that turns back: take the last placement off again."""
    sw = 12
    g.add(g.cap(26, 30, 60, 30, sw))
    g.add(g.cap(60, 30, 60, 66, sw))
    g.add(g.poly([(4, 30), (32, 8), (32, 52)]))


def ground_blocked(g):
    """Rounded box with a bar: the ground cannot be used."""
    solid = g.rrect(10, 10, 86, 86, 16)
    g.add(solid - g.cap(24, 72, 72, 24, 13))


def ground_valid(g):
    """Rounded box with a check: the ground can be used."""
    solid = g.rrect(10, 10, 86, 86, 16)
    g.add(solid - g.line([(24, 50), (41, 67), (73, 28)], 13))


BUILDERS = {
    "mode_attack": attack,
    "mode_defense": defense,
    "mode_firefight": firefight,
    "mode_deploy": deploy,
    "action_undo": undo,
    "ground_blocked": ground_blocked,
    "ground_valid": ground_valid,
}

INFO = {
    "mode_attack": ("Attack", "the player attacks: push forward"),
    "mode_defense": ("Defense", "the player defends: hold the ground"),
    "mode_firefight": ("Firefight", "both sides shoot, no ground changes hands"),
    "mode_deploy": ("Deploy", "place the unit on the ground before Start"),
    "action_undo": ("Undo", "take the last placement off again"),
    "ground_blocked": ("Blocked ground", "enemy ground, out of area or too close"),
    "ground_valid": ("Valid ground", "the ground takes a placement"),
}

ORDER = list(BUILDERS)


def build(name, S):
    g = Icon(S)
    BUILDERS[name](g)
    return g
