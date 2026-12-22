"""The Counterfire civilian marker: one person, at 16, 32 and 48.

Order: room msg 1244, job 2 (art-cf-civil-marker). Art and tools only.

Why a person: on the tactical map a circle is friendly, a diamond is the enemy,
a ring is an objective or an extraction and a cross is a casualty. None of them
is a person, so a single person reads as civilian at a glance and takes nothing
from the markers already in play. The two figures of hostage_vip keep their own
blue ring, so the pair does not clash with this one.

Two inks on purpose. The map is drawn over sand (#c4ad85) and over asphalt
(#3c403e), and no single tone clears 4.5:1 on both. So the mark is a light body
with a dark keyline: the keyline carries it on sand, the light body carries it
on asphalt, and no light pixel is further than one pixel from the keyline. The
lost state is the same person in red, with the head cut clear of the body.

Each size is drawn on its own pixel grid from the table below, so 16 is a
chunky master and not a downscale of 48.
"""
from hardpaint import C

LIGHT = (0xF4, 0xF7, 0xF9, 255)   # live body
RED = (0x7A, 0x1A, 0x13, 255)     # lost body, dark enough to hold on sand
KEY = (0x14, 0x18, 0x1A, 255)     # keyline, carries the mark on sand

SIZES = (48, 32, 16)
STATES = ("live", "lost")

# size: keyline px, head centre x, head centre y, head radius, body top y,
# body base y, body half width at the base, body half width at the top,
# lost gap px
TABLE = {
    48: (2, 24.0, 15.0, 7.0, 24.0, 44.5, 13.0, 6.6, 2),
    32: (2, 16.0, 10.2, 4.7, 16.2, 28.6, 8.4, 4.3, 2),
    16: (1, 8.0, 5.0, 2.5, 8.7, 13.9, 4.8, 2.5, 1),
}


def dilate(mask, r):
    out = set()
    for (x, y) in mask:
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                out.add((x + dx, y + dy))
    return out


def build(S, state):
    key_w, hx, hy, hr, top, base, wb, wt, gap = TABLE[S]
    c = C(S, S)
    head = c.m_ellipse(hx, hy, hr, hr)
    body = c.m_poly([(hx - wb, base), (hx + wb, base),
                     (hx + wt, top), (hx - wt, top)])
    sil = head | body
    if state == "lost":
        band = {(x, y) for (x, y) in sil if int(round(top)) - gap <= y <= int(round(top))}
        sil = sil - band
    key = dilate(sil, key_w) - sil
    # live: light body, dark keyline (dark carries sand, light carries asphalt).
    # lost: dark red body, light keyline (light carries asphalt, dark red carries
    # sand), so the two states never read the same and both hold on both grounds.
    if state == "lost":
        c.fill(key, LIGHT)
        c.fill(sil, RED)
    else:
        c.fill(key, KEY)
        c.fill(sil, LIGHT)
    return c
