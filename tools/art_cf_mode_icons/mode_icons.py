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


def skirmish(g):
    """Two short arrows that meet: a small contact, squad on squad."""
    sw = 10
    g.add(g.cap(10, 48, 28, 48, sw))
    g.add(g.poly([(28, 30), (46, 48), (28, 66)]))
    g.add(g.cap(86, 48, 68, 48, sw))
    g.add(g.poly([(68, 30), (50, 48), (68, 66)]))


def grand(g):
    """Three columns over one line: a grand battle, the whole force moves."""
    for cx in (22, 48, 74):
        g.add(g.cap(cx, 72, cx, 42, 10))
        g.add(g.poly([(cx - 12, 46), (cx + 12, 46), (cx, 20)]))
    g.add(g.cap(8, 82, 88, 82, 8))


def stealth(g):
    """A solid eye with a bar across it: the squad is not seen."""
    eye = g.poly([(4, 48), (26, 32), (48, 28), (70, 32), (92, 48),
                  (70, 64), (48, 68), (26, 64)])
    g.add(eye - g.ell(48, 48, 12))
    g.cut(g.cap(8, 88, 88, 8, 11))


def _person(g, cy=0, s=1.0):
    return g.ell(48, 32 + cy, 8 * s) | g.poly([(48 - 12 * s, 62 + cy),
                                              (48 + 12 * s, 62 + cy),
                                              (48 + 15 * s, 80 + cy),
                                              (48 - 15 * s, 80 + cy)])


def rule_obj_taken(g):
    """Solid disc with a check cut out: the objective is ours."""
    g.add(g.ell(48, 48, 34) - g.line([(28, 50), (43, 65), (70, 30)], 13))


def rule_obj_lost(g):
    """Solid disc with a cross cut out: the objective is gone."""
    disc = g.ell(48, 48, 34)
    g.add(disc - g.line([(30, 30), (66, 66)], 12) - g.line([(66, 30), (30, 66)], 12))


def rule_civ_lost(g):
    """Solid disc with a person cut out: civilians were lost."""
    g.add(g.ell(48, 48, 34) - _person(g, cy=-2))


def rule_alarm(g):
    """A bell: the alarm was called."""
    dome = g.ell(48, 52, 26, 26)
    body = g.poly([(22, 52), (74, 52), (68, 74), (28, 74)])
    g.add((dome & g.rect(22, 40, 74, 74)) | body)
    g.add(g.cap(14, 76, 82, 76, 8))
    g.add(g.ell(48, 84, 6))


def role_rifleman(g):
    """A rifle on the level: the line soldier."""
    g.add(g.cap(24, 36, 86, 36, 7))
    g.add(g.poly([(6, 26), (24, 26), (28, 46), (6, 56)]))
    g.add(g.cap(52, 38, 47, 58, 7))
    g.add(g.cap(30, 46, 36, 62, 6))


def role_special(g):
    """Winged dagger: special forces."""
    g.add(g.poly([(48, 6), (56, 42), (48, 56), (40, 42)]))
    g.add(g.cap(28, 58, 68, 58, 8))
    g.add(g.cap(48, 58, 48, 82, 7))
    g.add(g.poly([(28, 58), (8, 44), (22, 66)]))
    g.add(g.poly([(68, 58), (88, 44), (74, 66)]))


def role_bomber(g):
    """A figure with a charge on the chest: the suicide bomber."""
    g.add(g.ell(48, 22, 9))
    g.add(g.poly([(34, 38), (62, 38), (64, 76), (32, 76)]))
    g.add(g.ell(48, 56, 12))
    for (x0, y0, x1, y1) in ((48, 42, 48, 34), (62, 56, 70, 56),
                             (48, 70, 48, 78), (34, 56, 26, 56)):
        g.add(g.cap(x0, y0, x1, y1, 7))


def role_launcher(g):
    """A tube with a rocket leaving it: the launcher."""
    g.add(g.rrect(6, 38, 54, 58, 5))
    g.add(g.poly([(60, 39), (90, 48), (60, 57)]))
    g.add(g.cap(28, 58, 24, 76, 7))
    g.add(g.cap(40, 38, 44, 26, 6))


BUILDERS = {
    "mode_attack": attack,
    "mode_defense": defense,
    "mode_firefight": firefight,
    "mode_deploy": deploy,
    "action_undo": undo,
    "ground_blocked": ground_blocked,
    "ground_valid": ground_valid,
    "mode_skirmish": skirmish,
    "mode_grand": grand,
    "mode_stealth": stealth,
    "rule_obj_taken": rule_obj_taken,
    "rule_obj_lost": rule_obj_lost,
    "rule_civ_lost": rule_civ_lost,
    "rule_alarm": rule_alarm,
    "role_rifleman": role_rifleman,
    "role_special": role_special,
    "role_bomber": role_bomber,
    "role_launcher": role_launcher,
}

INFO = {
    "mode_attack": ("Attack", "the player attacks: push forward"),
    "mode_defense": ("Defense", "the player defends: hold the ground"),
    "mode_firefight": ("Firefight", "both sides shoot, no ground changes hands"),
    "mode_deploy": ("Deploy", "place the unit on the ground before Start"),
    "action_undo": ("Undo", "take the last placement off again"),
    "ground_blocked": ("Blocked ground", "enemy ground, out of area or too close"),
    "ground_valid": ("Valid ground", "the ground takes a placement"),
    "mode_skirmish": ("Skirmish", "a small contact between squads"),
    "mode_grand": ("Grand battle", "the whole force attacks, all squads move"),
    "mode_stealth": ("Stealth", "the squad moves unseen"),
    "rule_obj_taken": ("Objective taken", "the squad took the objective this step"),
    "rule_obj_lost": ("Objective lost", "the enemy took the objective"),
    "rule_civ_lost": ("Civilians lost", "civilians died in this step"),
    "rule_alarm": ("Alarm", "the enemy called the alarm"),
    "role_rifleman": ("Rifleman", "a squad of line soldiers"),
    "role_special": ("Special forces", "a squad of special forces"),
    "role_bomber": ("Suicide bomber", "a squad that carries a charge"),
    "role_launcher": ("Launcher", "a squad with a rocket launcher"),
}

ORDER = list(BUILDERS)


def build(name, S):
    g = Icon(S)
    BUILDERS[name](g)
    return g
