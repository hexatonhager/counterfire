"""Counterfire mission planning attachment icons, 96 set.

The same 64 design grid as the cfplan set, scaled to 96, 48 and 32.
One colour bone #e8ece6, transparent cuts, alpha 0 or 255 only.
The eight locked marks keep the full silhouette and use no dither: a flat fill
with one transparent diagonal slash cut through it, so the shape still reads at
32. Nothing else about the shapes changed.
"""
from hardpaint import C

BONE = (232, 236, 230, 255)


class Icon:
    def __init__(self, S):
        self.S = S
        self.k = S / 64.0
        self.c = C(S, S)
        self.bone = set()

    def s(self, v):
        return v * self.k

    def m(self):
        return max(1.0, self.k)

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

    def cap(self, x0, y0, x1, y1, r):
        return self.c.m_capsule(self.s(x0), self.s(y0), self.s(x1), self.s(y1),
                                max(1.0, self.s(r)))

    def add(self, mask):
        self.bone |= mask

    def cut(self, mask):
        self.bone -= mask

    def save(self, path):
        for (x, y) in self.bone:
            if 0 <= x < self.S and 0 <= y < self.S:
                self.c.px[y][x] = BONE
        self.c.save(path)


def slash(mask, S):
    """Cut a diagonal gap through the fill, then draw the slash bar in it.

    No dither. The fill stays flat, so the silhouette holds at every size.
    """
    k = S / 64.0
    c = C(S, S)
    gap = c.m_capsule(3 * k, 61 * k, 61 * k, 3 * k, max(1.0, 6.0 * k))
    bar = c.m_capsule(3 * k, 61 * k, 61 * k, 3 * k, max(1.0, 2.0 * k))
    return (mask - gap) | bar


def build(name, S):
    g = Icon(S)
    base = name[:-7] if name.endswith("_locked") else name

    if base == "optic_iron":
        g.add(g.rrect(6, 42, 58, 52, 3))       # base
        g.add(g.rrect(12, 12, 22, 44, 3))      # left ear
        g.add(g.rrect(42, 12, 52, 44, 3))      # right ear
        g.add(g.rrect(28, 22, 36, 44, 2))      # post
        g.cut(g.rrect(17, 20, 19, 36, 1))      # ear slots
        g.cut(g.rrect(45, 20, 47, 36, 1))

    elif base == "optic_reddot":
        g.add(g.rrect(16, 42, 48, 52, 3))      # mount foot
        g.add(g.ell(32, 32, 17))               # body
        g.add(g.ell(32, 14, 6, 4))             # hood knob
        g.cut(g.ell(32, 32, 10))               # lens hole
        g.add(g.ell(32, 32, 4))                # dot

    elif base == "optic_scope2":
        g.add(g.rrect(4, 18, 12, 46, 3))       # front bell
        g.add(g.rrect(50, 16, 60, 48, 4))      # eyepiece
        g.add(g.rrect(8, 24, 54, 40, 6))       # tube
        g.add(g.rrect(18, 40, 26, 54, 2))      # mounts
        g.add(g.rrect(38, 40, 46, 54, 2))
        g.cut(g.rrect(30, 28, 34, 36, 2))      # turret mark

    elif base == "optic_scope4":
        g.add(g.rrect(50, 12, 60, 52, 4))      # eyepiece
        g.add(g.rrect(6, 18, 24, 46, 7))       # big objective bell
        g.add(g.rrect(16, 26, 54, 38, 6))      # tube
        g.add(g.rrect(24, 38, 32, 56, 2))      # mounts
        g.add(g.rrect(42, 38, 50, 56, 2))
        g.cut(g.rrect(10, 26, 14, 38, 2))      # bell face cut

    elif base == "muzzle_none":
        g.add(g.rrect(4, 24, 46, 40, 3))       # barrel
        g.add(g.rrect(46, 27, 56, 37, 2))      # muzzle step
        g.cut(g.rrect(18, 30, 20, 34, 1))

    elif base == "muzzle_suppressor":
        g.add(g.rrect(4, 28, 14, 36, 2))       # barrel stub
        g.add(g.rrect(12, 18, 58, 46, 8))      # fat can
        for x in (24, 34, 44):
            g.cut(g.rrect(x, 21, x + 3, 43, 1))
        g.cut(g.rrect(14, 30, 16, 34, 1))

    elif base == "muzzle_brake":
        g.add(g.rrect(4, 28, 30, 36, 2))       # barrel
        g.add(g.rrect(28, 20, 60, 44, 3))      # brake block
        for x in (37, 45, 53):
            g.cut(g.rrect(x, 24, x + 4, 40, 1))

    elif base == "muzzle_comp":
        g.add(g.rrect(4, 28, 26, 36, 2))       # barrel
        g.add(g.rrect(24, 22, 58, 42, 3))      # comp block
        for x in (33, 43, 53):
            g.cut(g.ell(x, 32, 3))

    elif base == "under_grip":
        g.add(g.rrect(6, 8, 58, 16, 2))        # rail
        g.add(g.cap(32, 22, 36, 42, 10))       # vertical grip
        g.add(g.rrect(26, 16, 42, 26, 3))
        for y in (30, 38):
            g.cut(g.rrect(22, y, 46, y + 3, 1))
        g.add(g.rrect(26, 44, 44, 56, 3))      # cap

    elif base == "under_bipod":
        g.add(g.rrect(6, 8, 58, 16, 2))        # rail
        g.add(g.rrect(26, 14, 38, 24, 3))      # hinge
        g.add(g.cap(30, 18, 16, 54, 3))        # legs
        g.add(g.cap(34, 18, 48, 54, 3))
        g.add(g.ell(16, 54, 5))                # feet
        g.add(g.ell(48, 54, 5))
        g.cut(g.ell(32, 20, 2))

    elif base == "under_laser":
        g.add(g.rrect(6, 8, 58, 16, 2))        # rail
        g.add(g.rrect(14, 18, 40, 42, 4))      # box
        g.add(g.poly([(40, 26), (60, 20), (60, 44), (40, 34)]))  # beam
        g.cut(g.ell(22, 30, 3))

    elif base == "under_launcher":
        g.add(g.rrect(6, 6, 58, 14, 2))        # rail
        g.add(g.rrect(8, 20, 46, 42, 8))       # tube
        g.add(g.ell(46, 31, 12, 11))           # nose
        g.cut(g.rrect(38, 22, 42, 40, 1))      # seam
        g.cut(g.rrect(16, 42, 26, 50, 3))      # trigger guard gap

    elif base == "mag_std":
        g.add(g.poly([(18, 8), (38, 8), (42, 26), (46, 52), (18, 52), (20, 26)]))
        g.add(g.rrect(14, 2, 42, 10, 2))       # lip
        g.add(g.rrect(12, 48, 52, 58, 2))      # floorplate
        for y in (24, 34):
            g.cut(g.rrect(20, y, 44, y + 3, 1))

    elif base == "mag_ext":
        g.add(g.poly([(18, 4), (38, 4), (42, 24), (48, 56), (16, 56), (20, 24)]))
        g.add(g.rrect(14, 0, 42, 8, 2))
        g.add(g.rrect(10, 52, 54, 62, 2))      # floorplate
        for y in (20, 30, 40):
            g.cut(g.rrect(20, y, 45, y + 3, 1))

    elif base == "mag_drum":
        g.add(g.rrect(22, 4, 42, 22, 3))       # feed tower
        g.add(g.ell(32, 36, 24))               # drum
        g.cut(g.ell(32, 36, 7))                # hub hole
        g.cut(g.rrect(30, 6, 34, 18, 1))
        for a in ((24, 24), (24, 48), (40, 48)):
            g.cut(g.ell(a[0], a[1], 3))

    elif base == "stock_none":
        g.add(g.rrect(4, 26, 50, 38, 4))       # buffer tube
        g.add(g.rrect(48, 22, 56, 42, 3))      # end plate
        g.cut(g.rrect(20, 30, 22, 34, 1))

    elif base == "stock_light":
        g.add(g.rrect(6, 18, 58, 28, 3))       # top strut
        g.add(g.rrect(6, 38, 44, 48, 3))       # bottom strut
        g.add(g.rrect(44, 12, 56, 54, 4))      # butt plate
        g.add(g.cap(16, 42, 34, 24, 3))        # diagonal strut

    elif base == "stock_heavy":
        g.add(g.poly([(6, 20), (50, 12), (58, 16), (58, 48), (50, 52), (6, 44)]))
        g.add(g.rrect(4, 18, 12, 46, 3))
        g.cut(g.poly([(20, 32), (36, 28), (36, 36), (20, 40)]))  # lightening hole
        g.cut(g.rrect(44, 22, 47, 42, 1))

    elif base == "rail_none":
        g.add(g.rrect(4, 36, 60, 48, 2))
        for x in (8, 18, 28, 38, 48):
            g.add(g.rrect(x, 24, x + 6, 38, 1))

    elif base == "rail_light":
        g.add(g.rrect(4, 40, 60, 52, 2))
        for x in (8, 20, 32, 44):
            g.add(g.rrect(x, 40, x + 6, 48, 1))
        g.add(g.rrect(14, 14, 40, 40, 5))      # lamp head
        g.cut(g.ell(30, 27, 6))                # lens
        for (x0, y0, x1, y1) in ((40, 27, 58, 14), (42, 27, 60, 27), (40, 27, 58, 40)):
            g.add(g.cap(x0, y0, x1, y1, 2))    # 3 rays

    elif base == "rail_laser":
        g.add(g.rrect(4, 40, 60, 52, 2))
        for x in (8, 20, 32, 44):
            g.add(g.rrect(x, 40, x + 6, 48, 1))
        g.add(g.rrect(10, 20, 34, 42, 5))      # laser box
        g.cut(g.ell(28, 31, 4))                # lens
        g.add(g.rrect(34, 29, 60, 33, 2))      # beam

    else:
        raise SystemExit("unknown icon: " + base)

    if name.endswith("_locked"):
        g.bone = slash(g.bone, S)   # flat fill, one diagonal slash cut, no dither
    return g


SLOTS = {
    "optic": ["optic_iron", "optic_reddot", "optic_scope2", "optic_scope4"],
    "muzzle": ["muzzle_none", "muzzle_suppressor", "muzzle_brake", "muzzle_comp"],
    "under": ["under_grip", "under_bipod", "under_laser", "under_launcher"],
    "mag": ["mag_std", "mag_ext", "mag_drum"],
    "stock": ["stock_none", "stock_light", "stock_heavy"],
    "rail": ["rail_none", "rail_light", "rail_laser"],
}

LOCKED = [
    "optic_reddot_locked", "optic_scope4_locked",
    "muzzle_suppressor_locked", "muzzle_comp_locked",
    "under_bipod_locked", "under_launcher_locked",
    "mag_drum_locked", "stock_heavy_locked",
]


def icon_list():
    out = []
    for slot, names in SLOTS.items():
        for n in names:
            out.append((slot, n))
    for n in LOCKED:
        slot = n.split("_")[0]
        out.append((slot, n))
    return out
