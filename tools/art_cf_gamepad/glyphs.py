"""Counterfire controller button glyphs and the menu focus frame.

One flat colour on a 64 design grid, scaled to 64 and 32 from the same numbers.
Alpha is 0 or 255 only, so the game tints them. No letters are drawn by hand:
each label is rendered once with DejaVu Sans Bold and thresholded to a hard
mask, so the letter shapes stay clean at both sizes.
"""
import os
import subprocess
import tempfile

from hardpaint import C

INK = (226, 220, 203, 255)          # cf_theme COL_TEXT #e2dccb
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
TMP = tempfile.mkdtemp(prefix="cfpad_")


def _read_pgm(path):
    data = open(path, "rb").read()
    toks = []
    i = 0
    while len(toks) < 4:
        while data[i:i + 1].isspace():
            i += 1
        if data[i:i + 1] == b"#":
            while data[i:i + 1] not in (b"\n", b""):
                i += 1
            continue
        j = i
        while not data[j:j + 1].isspace():
            j += 1
        toks.append(data[i:j])
        i = j
    magic, w, h, maxv = toks[0], int(toks[1]), int(toks[2]), int(toks[3])
    if magic != b"P5":
        raise SystemExit("bad pgm magic")
    i += 1  # single whitespace after maxval
    step = 1 if maxv < 256 else 2
    px = data[i:]
    out = set()
    for y in range(h):
        for x in range(w):
            o = (y * w + x) * step
            v = px[o] if step == 1 else (px[o] << 8 | px[o + 1])
            if v > maxv // 2:
                out.add((x, y))
    return out


def _render_label(label, point):
    """Render a short label to a tight hard mask at a point size."""
    pgm = os.path.join(TMP, "lbl_%s_%d.pgm" % (label.replace(" ", "_"), point))
    if not os.path.exists(pgm):
        r = subprocess.run(["convert", "-background", "black", "-fill", "white",
                            "-font", FONT, "-pointsize", str(point),
                            "label:" + label, "-depth", "8", "-threshold", "50%",
                            "pgm:" + pgm],
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if r.returncode != 0:
            raise SystemExit("label render failed: " + r.stderr.decode())
    return _read_pgm(pgm)


class Glyph:
    def __init__(self, S):
        self.S = S
        self.k = S / 64.0
        self.c = C(S, S)
        self.ink = set()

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

    def ring(self, cx, cy, r_out, r_in):
        return self.ell(cx, cy, r_out) - self.ell(cx, cy, r_in)

    def add(self, mask):
        self.ink |= mask

    def cut(self, mask):
        self.ink -= mask

    def label(self, text, point_per_64, cx, cy):
        """A hard letter mask, point size given on the 64 grid, centred on cx, cy."""
        pt = max(7, int(round(point_per_64 * self.k)))
        m = _render_label(text, pt)
        if not m:
            return set()
        xs = [p[0] for p in m]
        ys = [p[1] for p in m]
        mx = (min(xs) + max(xs)) / 2.0
        my = (min(ys) + max(ys)) / 2.0
        ox = int(round(self.s(cx) - mx))
        oy = int(round(self.s(cy) - my))
        return {(x + ox, y + oy) for (x, y) in m}

    def save(self, path):
        for (x, y) in self.ink:
            if 0 <= x < self.S and 0 <= y < self.S:
                self.c.px[y][x] = INK
        self.c.save(path)


def build(name, S):
    g = Glyph(S)

    if name in ("btn_a", "btn_b", "btn_x", "btn_y"):
        g.add(g.ring(32, 32, 26, 21))                       # 5 unit ring
        g.add(g.label(name[-1].upper(), 26, 32, 32))     # letter inside the ring

    elif name in ("dpad_up", "dpad_down", "dpad_left", "dpad_right"):
        tri = [(32, 10), (48, 28), (16, 28)]
        stem = (26, 26, 38, 46)
        if name == "dpad_down":
            tri = [(32, 54), (16, 36), (48, 36)]
            stem = (26, 18, 38, 38)
        elif name == "dpad_left":
            tri = [(10, 32), (28, 16), (28, 48)]
            stem = (26, 26, 46, 38)
        elif name == "dpad_right":
            tri = [(54, 32), (36, 16), (36, 48)]
            stem = (18, 26, 38, 38)
        g.add(g.poly(tri))
        g.add(g.rrect(*stem, 2))

    elif name in ("bump_lb", "bump_rb"):
        g.add(g.rrect(3, 22, 61, 44, 7))                    # shoulder bar
        g.cut(g.label(name[-2:].upper(), 20, 32, 33))

    elif name in ("trig_lt", "trig_rt"):
        g.add(g.rrect(6, 16, 58, 44, 12))                   # trigger body
        g.cut(g.label(name[-2:].upper(), 20, 32, 30))

    elif name in ("stick_l", "stick_r"):
        g.add(g.ring(32, 32, 26, 20))                       # stick ring
        g.add(g.label(name[-1].upper(), 22, 32, 32))

    elif name == "btn_menu":
        for y in (25, 34):
            g.add(g.rrect(15, y, 49, y + 5, 2))

    elif name == "btn_view":
        g.add(g.rrect(12, 24, 34, 42, 3))
        g.cut(g.rrect(16, 28, 30, 38, 2))
        g.add(g.rrect(30, 22, 52, 40, 3))
        g.cut(g.rrect(34, 26, 48, 36, 2))

    elif name == "menu_focus":
        g.add(g.rrect(1, 1, 63, 63, 8))
        g.cut(g.rrect(5, 5, 59, 59, 5))                     # 4 unit frame, 9 slice safe

    elif name == "menu_focus_soft":
        g.add(g.rrect(1, 1, 63, 63, 8))
        g.cut(g.rrect(3, 3, 61, 61, 6))                     # 2 unit frame, for hover

    else:
        raise SystemExit("unknown glyph: " + name)
    return g


NAMES = [
    "btn_a", "btn_b", "btn_x", "btn_y",
    "dpad_up", "dpad_down", "dpad_left", "dpad_right",
    "bump_lb", "bump_rb", "trig_lt", "trig_rt",
    "stick_l", "stick_r", "btn_menu", "btn_view",
    "menu_focus", "menu_focus_soft",
]
