"""Counterfire squad marks, 96 grid with real 48 and 32 masters.

Two marks for the squad rows: special_forces (a helmet with the visor lifted up
and a short blade beside it) and suicide_bomber (a figure with a strapped charge
box and a lit fuse).

Same rules as the gear and mode sets: one 96 design grid, each size drawn from
the same geometry at its own size, one flat amber #e0a030 (tintable), alpha 0 or
255 only, no dither, every bar and ring at least 2 px at 32.
"""
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
_GEAR = os.path.abspath(os.path.join(_HERE, "..", "art_cf_gear_icons"))
if _GEAR not in sys.path:
    sys.path.insert(0, _GEAR)

from gear_icons import AMBER, Icon  # noqa: E402  reused grid and stroke floor


def _helmet(g):
    """Dome, brim and an open face slot: the head of the special forces mark."""
    g.add(g.ell(44, 52, 25) - g.rect(0, 62, 96, 96))
    g.add(g.rrect(26, 56, 62, 74, 6))
    g.add(g.cap(18, 60, 70, 60, 8))
    g.cut(g.rect(33, 62, 55, 70))


def special_forces(g):
    """Helmet with the visor lifted above it, and a short blade beside it."""
    _helmet(g)
    # Visor up: a chevron plate clear of the dome, tips turned down at the hinges.
    g.add(g.line([(20, 26), (44, 10), (68, 26)], 9))
    # Blade: straight spine, slanted edge, guard and grip under it.
    g.add(g.poly([(76, 44), (84, 8), (90, 18), (88, 44)]))
    g.add(g.cap(70, 48, 94, 48, 7))
    g.add(g.cap(84, 52, 82, 72, 9))


def suicide_bomber(g):
    """A figure with a strapped charge box: three sticks of charge on its chest."""
    g.add(g.ell(48, 14, 9))
    # Arms hanging outside the box, legs below it.
    g.add(g.cap(38, 28, 26, 50, 7))
    g.add(g.cap(58, 28, 70, 50, 7))
    g.add(g.cap(44, 58, 41, 84, 9))
    g.add(g.cap(52, 58, 55, 84, 9))
    # Charge box sits in front of the body: a dark ring keeps it separate.
    outer = g.rrect(28, 26, 68, 62, 7)
    box = g.rrect(33, 31, 63, 57, 4)
    g.cut(outer - box)
    g.add(box)
    # Three vertical slots read as sticks of charge, not a weapon.
    for x in (38, 46, 54):
        g.cut(g.rect(x, 35, x + 3, 54))
    # Straps over the shoulders.
    g.add(g.cap(38, 24, 34, 36, 6))
    g.add(g.cap(58, 24, 62, 36, 6))


BUILDERS = {
    "special_forces": special_forces,
    "suicide_bomber": suicide_bomber,
}

INFO = {
    "special_forces": ("Special forces", "helmet with the visor up, short blade"),
    "suicide_bomber": ("Suicide bomber", "figure with a strapped box of charge"),
}

ORDER = list(BUILDERS)


def build(name, S):
    g = Icon(S)
    BUILDERS[name](g)
    return g
