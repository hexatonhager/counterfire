"""Counterfire 4X scope reticle, one mark on the same 128 design grid.

The scope4 optic gets its own reticle: a broken outer ring, a fine crosshair with
a gap at the centre, heavy posts on the left, right and lower arms and a three
rung BDC ladder below the aim point. One colour bone #e8ece6, transparent cuts,
alpha 0 or 255 only. Every mark stays inside r 44 on the design grid, the same
limit the hitkill mark uses, so 22 px at 64.
"""
import math

from reticles import Reticle

C0 = 64.0


def build_scope4(S):
    g = Reticle(S)
    # Outer ring, broken at the four cardinal arms so the crosshair reads through.
    g.add(g.arcs(C0, C0, 44, 39, (math.radians(45), math.radians(135),
                                  math.radians(225), math.radians(315)),
                 math.radians(30)))
    # Fine crosshair, 9 to 44 on all four arms. Nine px gap at the centre.
    for a in (0, math.pi / 2, math.pi, -math.pi / 2):
        g.add(g.bar(C0, C0, a, 9, 44, 2.5))
    # Heavy posts on the left, right and lower arms.
    for a in (0, math.pi, math.pi / 2):
        g.add(g.bar(C0, C0, a, 30, 44, 8))
    # BDC ladder below the aim point: three rungs, each shorter than the one above.
    for (r, half, thick) in ((12, 8.0, 3.0), (20, 6.0, 3.0), (27, 4.5, 2.5)):
        g.add(g.rect(C0 - half, C0 + r - thick / 2.0, C0 + half, C0 + r + thick / 2.0))
    # Two short hold ticks on each side arm, clear of the posts.
    for d in (20, 26):
        for sx in (-1, 1):
            g.add(g.rect(C0 + sx * d - 1.0, C0 - 9, C0 + sx * d + 1.0, C0 - 6))
    return g
