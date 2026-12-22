"""Counterfire planning-screen gear marks, 96 grid with real 48 and 32 masters.

Nine marks for the gear rows of the plan screen: scope_2x, scope_4x,
suppressor, ext_mag, grip, laser, stance_stand, stance_crouch, stance_prone.

Same rules as the mode mark set: one 96 design grid, each size drawn from the
same geometry at its own size, one flat amber #e0a030 (tintable), alpha 0 or
255 only, no dither, every bar and ring at least 2 px at 32.
"""
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
_MODE = os.path.abspath(os.path.join(_HERE, "..", "art_cf_mode_icons"))
if _MODE not in sys.path:
    sys.path.insert(0, _MODE)

from mode_icons import AMBER, Icon  # noqa: E402  reused grid and stroke floor


def _lens(g):
    """Magnifier: ring and handle, the shared body of both scope marks."""
    g.add(g.ell(38, 38, 28) - g.ell(38, 38, 19))
    g.add(g.cap(58, 58, 76, 76, 13))


def scope_2x(g):
    """Magnifier with two dots: a 2x scope."""
    _lens(g)
    g.add(g.ell(38, 84, 7))
    g.add(g.ell(58, 84, 7))


def scope_4x(g):
    """Magnifier with four dots: a 4x scope."""
    _lens(g)
    for cx in (14, 40, 66, 92):
        g.add(g.ell(cx, 84, 6))


def suppressor(g):
    """Barrel with a fat ribbed can on the end: the suppressor."""
    g.add(g.cap(6, 48, 36, 48, 20))
    body = g.rrect(28, 26, 90, 70, 10)
    g.add(body - g.rect(50, 31, 55, 65) - g.rect(62, 31, 67, 65))

def ext_mag(g):
    """A magazine with a plus beside it: the extended magazine."""
    g.add(g.poly([(22, 24), (50, 24), (58, 68), (30, 68)]))
    g.add(g.cap(76, 36, 76, 62, 8))
    g.add(g.cap(63, 49, 89, 49, 8))


def grip(g):
    """A tilted vertical grip with a flared base under a rail: the foregrip."""
    g.add(g.cap(10, 12, 86, 12, 7))
    g.add(g.rrect(32, 14, 64, 24, 4))
    g.add(g.poly([(38, 22), (62, 26), (54, 70), (30, 66)]))
    g.add(g.poly([(28, 64), (56, 70), (50, 86), (22, 80)]))
    g.cut(g.rect(33, 38, 58, 42))
    g.cut(g.rect(32, 52, 57, 56))

def laser(g):
    """A box with a beam and a hot dot: the laser."""
    g.add(g.rrect(6, 34, 42, 62, 6))
    g.add(g.cap(42, 48, 74, 48, 7))
    g.add(g.ell(86, 48, 7))


def stance_stand(g):
    """A figure on its feet with the rifle up: standing stance."""
    g.add(g.ell(48, 18, 10))
    g.add(g.rrect(38, 28, 58, 54, 6))
    g.add(g.cap(38, 34, 33, 56, 8))
    g.add(g.cap(58, 34, 63, 56, 8))
    g.add(g.cap(44, 52, 41, 80, 9))
    g.add(g.cap(52, 52, 55, 80, 9))
    g.add(g.cap(58, 36, 92, 36, 6))
    g.add(g.cap(70, 36, 70, 46, 5))
    g.add(g.cap(26, 86, 70, 86, 6))


def stance_crouch(g):
    """A figure low, knee up, rifle forward: crouching stance."""
    g.add(g.ell(40, 34, 10))
    g.add(g.poly([(32, 44), (54, 44), (56, 64), (30, 64)]))
    g.add(g.cap(34, 48, 28, 66, 8))
    g.add(g.cap(48, 64, 64, 58, 9))
    g.add(g.cap(64, 58, 60, 80, 9))
    g.add(g.cap(36, 64, 28, 80, 9))
    g.add(g.cap(56, 40, 92, 34, 6))
    g.add(g.cap(68, 37, 68, 47, 5))
    g.add(g.cap(22, 86, 74, 86, 6))


def stance_prone(g):
    """A figure flat on the ground, head up: prone stance."""
    g.add(g.ell(76, 44, 10))
    g.add(g.cap(28, 62, 66, 52, 16))
    g.add(g.cap(30, 62, 16, 72, 9))
    g.add(g.cap(66, 56, 74, 70, 8))
    g.add(g.cap(48, 44, 88, 42, 6))
    g.add(g.cap(12, 86, 86, 86, 6))


BUILDERS = {
    "scope_2x": scope_2x,
    "scope_4x": scope_4x,
    "suppressor": suppressor,
    "ext_mag": ext_mag,
    "grip": grip,
    "laser": laser,
    "stance_stand": stance_stand,
    "stance_crouch": stance_crouch,
    "stance_prone": stance_prone,
}

INFO = {
    "scope_2x": ("2x scope", "the low-power optic on the plan screen"),
    "scope_4x": ("4x scope", "the high-power optic on the plan screen"),
    "suppressor": ("Suppressor", "quiet muzzle, cuts the alarm range"),
    "ext_mag": ("Extended magazine", "more rounds before the reload"),
    "grip": ("Foregrip", "steadier hold on the weapon"),
    "laser": ("Laser", "beam and dot, aim without the optic"),
    "stance_stand": ("Standing", "full height, fastest move, no cover bonus"),
    "stance_crouch": ("Crouching", "lower silhouette, better cover"),
    "stance_prone": ("Prone", "flat on the ground, best cover, slowest"),
}

ORDER = list(BUILDERS)


def build(name, S):
    g = Icon(S)
    BUILDERS[name](g)
    return g
