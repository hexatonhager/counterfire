"""Counterfire menu art: a menu background for phone and landscape, and a
mission card frame in a normal and a locked state.

Order: room msg 823 slot 2. Alpha 0 or 255 only. Previews on light and dark.

The menu background stays flat and dark. Its top third has no detail, so the
Combined Command mark sits there without a second background.
"""
import os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hardpaint import C

OUT = os.path.join(HERE, "..", "..", "art", "cfmenu")
PREV = os.path.join(OUT, "previews")

BLACK = (0x08, 0x0a, 0x0c, 255)
FIELD = (0x14, 0x16, 0x0f, 255)
EDGE = (0x0c, 0x0e, 0x0d, 255)
SLATE = (0x1b, 0x22, 0x28, 255)
SLATE2 = (0x23, 0x2c, 0x33, 255)
STEEL = (0x2c, 0x35, 0x3a, 255)
AMBER = (0xe0, 0xa0, 0x30, 255)
BONE = (0xe8, 0xec, 0xe6, 255)
GREY = (0x5a, 0x60, 0x62, 255)
MUTED = (0x3a, 0x3f, 0x40, 255)


def clean(c):
    for y in range(c.h):
        for x in range(c.w):
            p = c.px[y][x]
            c.px[y][x] = None if p is None else (p[0], p[1], p[2], 255)


# ----------------------------------------------------------------- menu back
def menu_bg(w, h, portrait):
    """Flat dark sheet. The mark space is plain: top third on a phone, left
    third on a landscape screen."""
    c = C(w, h, bg=BLACK)
    if portrait:
        # a very low sky band, then a plant skyline, then the floor
        c.fill(c.m_rect(0, int(h * 0.46), w, int(h * 0.78)), (0x0e, 0x13, 0x16, 255))
        # tower blocks, kept below 0.46 h so the mark space stays clean
        blocks = [(0.02, 0.30, 0.60), (0.34, 0.20, 0.68), (0.56, 0.36, 0.56),
                  (0.78, 0.24, 0.64)]
        for (fx, fw, ftop) in blocks:
            c.fill(c.m_rect(int(w * fx), int(h * (0.78 - ftop)),
                            int(w * (fx + fw)), int(h * 0.78)), SLATE)
        # two chimney stacks and a gantry beam
        for fx in (0.10, 0.16):
            c.fill(c.m_rect(int(w * fx), int(h * 0.40), int(w * (fx + 0.022)), int(h * 0.78)),
                   (0x26, 0x2e, 0x33, 255))
        c.fill(c.m_rect(int(w * 0.06), int(h * 0.52), int(w * 0.94), int(h * 0.53)),
               (0x26, 0x2e, 0x33, 255))
        # floor band, then a plain foot
        c.fill(c.m_rect(0, int(h * 0.78), w, int(h * 0.88)), (0x11, 0x15, 0x18, 255))
        c.fill(c.m_rect(0, int(h * 0.88), w, int(h * 0.885)), (0x22, 0x28, 0x2a, 255))
        c.fill(c.m_rect(0, int(h * 0.885), w, h), FIELD)
        # amber hairline under the mark space
        c.fill(c.m_rect(int(w * 0.08), int(h * 0.335), int(w * 0.32), int(h * 0.335) + 3),
               AMBER)
    else:
        c.fill(c.m_rect(int(w * 0.34), 0, w, h), (0x0e, 0x13, 0x16, 255))
        # soil band and a plant row on the right, all clear of the left third
        c.fill(c.m_rect(int(w * 0.34), int(h * 0.74), w, h), (0x11, 0x15, 0x18, 255))
        for (fx, fw, fy) in ((0.42, 0.10, 0.30), (0.56, 0.07, 0.42), (0.68, 0.12, 0.24),
                             (0.84, 0.08, 0.36)):
            c.fill(c.m_rect(int(w * fx), int(h * fy), int(w * (fx + fw)), int(h * 0.74)), SLATE)
        c.fill(c.m_rect(int(w * 0.36), int(h * 0.60), int(w * 0.98), int(h * 0.61)), STEEL)
        for fx in (0.46, 0.62, 0.78):
            c.fill(c.m_rect(int(w * fx), int(h * 0.30), int(w * fx) + 10, int(h * 0.74)),
                   SLATE2)
        c.fill(c.m_rect(int(w * 0.07), int(h * 0.10), int(w * 0.07) + 3, int(h * 0.42)), AMBER)
    return c


# ------------------------------------------------------------- mission cards
def card(w, h, locked):
    """Frame round a clear picture window, with a title strip at the bottom.
    The window is left transparent so a thumbnail sits behind the frame."""
    c = C(w, h)
    line = MUTED if locked else AMBER
    strip_top = h - 52
    b = 10                                   # frame border width

    # outer rim and border, round the picture window only
    c.fill(c.m_rect(0, 0, w, h), EDGE)
    c.fill(c.m_rect(2, 2, w - 2, strip_top), FIELD)
    c.fill(c.m_rect(2, 2, w - 2, 6), line)                   # top accent
    c.fill(c.m_rect(b, b, w - b, strip_top), None)           # clear the window
    # a dark line inside the window edge, so the frame edge stays hard
    c.fill(c.m_rect(b - 2, b - 2, w - b + 2, b), EDGE)
    c.fill(c.m_rect(b - 2, strip_top - 2, w - b + 2, strip_top), EDGE)
    c.fill(c.m_rect(b - 2, b - 2, b, strip_top), EDGE)
    c.fill(c.m_rect(w - b, b - 2, w - b + 2, strip_top), EDGE)

    # title strip at the bottom
    c.fill(c.m_rect(2, strip_top - 4, w - 2, strip_top), line)
    c.fill(c.m_rect(2, strip_top, w - 2, h - 2), (0x0c, 0x0e, 0x0d, 255))
    c.fill(c.m_rect(18, strip_top + 20, 18 + int((w - 120) * 0.62), strip_top + 32),
           BONE if not locked else MUTED)
    c.fill(c.m_rect(w - 44, strip_top + 18, w - 20, strip_top + 34),
           AMBER if not locked else MUTED)

    if locked:
        # flat hatch inside the window: dark bars, so the thumbnail stays visible
        for i in range(-h, w, 30):
            c.fill(c.m_rect(i, b - 1, i + 9, strip_top - 1), (0x0c, 0x0e, 0x0d, 255))
        cx, cy = w // 2, (b + strip_top) // 2
        # shackle: top half of a ring, then two legs
        ring = c.m_ellipse(cx, cy - 8, 24, 24) - c.m_ellipse(cx, cy - 8, 14, 14)
        ring = {(x, y) for (x, y) in ring if y <= cy - 8}
        c.fill(ring, (0x0c, 0x0e, 0x0d, 255))
        c.fill(c.m_rect(cx - 30, cy - 8, cx - 16, cy + 6), (0x0c, 0x0e, 0x0d, 255))
        c.fill(c.m_rect(cx + 16, cy - 8, cx + 30, cy + 6), (0x0c, 0x0e, 0x0d, 255))
        body = c.m_rect(cx - 32, cy + 2, cx + 32, cy + 46)
        c.fill(body, GREY)
        c.fill(c.m_ellipse(cx, cy + 20, 6, 6), EDGE)
        c.fill(c.m_rect(cx - 3, cy + 20, cx + 3, cy + 36), EDGE)
    return c


def stand_in(w, h):
    """A flat stand-in picture for the card preview. Not a game asset."""
    c = C(w, h, bg=(0x18, 0x22, 0x2a, 255))
    c.fill(c.m_rect(0, int(h * 0.66), w, h), (0x12, 0x18, 0x1d, 255))
    c.fill(c.m_rect(int(w * 0.10), int(h * 0.34), int(w * 0.34), int(h * 0.66)),
           (0x22, 0x2e, 0x36, 255))
    c.fill(c.m_rect(int(w * 0.40), int(h * 0.24), int(w * 0.52), int(h * 0.66)),
           (0x1e, 0x29, 0x31, 255))
    c.fill(c.m_rect(int(w * 0.58), int(h * 0.44), int(w * 0.90), int(h * 0.66)),
           (0x22, 0x2e, 0x36, 255))
    c.fill(c.m_rect(0, int(h * 0.66), w, int(h * 0.665)), AMBER)
    return c


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)

    for (w, h, portrait, name) in ((1080, 2400, True, "menu_bg_1080x2400"),
                                   (1220, 686, False, "menu_bg_1220x686")):
        c = menu_bg(w, h, portrait)
        clean(c)
        c.save(os.path.join(OUT, name + ".png"))
        print("bg", name)

    for locked, name in ((False, "mission_card_480x270"), (True, "mission_card_locked_480x270")):
        c = card(480, 270, locked)
        clean(c)
        c.save(os.path.join(OUT, name + ".png"))
        print("card", name)

    # filled card previews: flat stand-in behind the clear window
    for locked, name in ((False, "card_filled_480x270"), (True, "card_locked_filled_480x270")):
        c = C(480, 270)
        si = stand_in(480, 270)
        for y in range(270):
            for x in range(480):
                c.px[y][x] = si.px[y][x]
        fr = card(480, 270, locked)
        for y in range(270):
            for x in range(480):
                if fr.px[y][x] is not None:
                    c.px[y][x] = fr.px[y][x]
        c.save(os.path.join(PREV, name + ".png"))
        print("filled", name)


if __name__ == "__main__":
    main()
