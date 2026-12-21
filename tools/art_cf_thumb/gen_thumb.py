"""Counterfire map thumbnails: one 480x270 schematic per map, one 96 px corner
mark per map, and a locked overlay. Optics look: dark field, thin amber and
bone lines, no baked text."""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from hardpaint import write_png
import read_maps

OUT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "..", "art", "cfthumb"))
TW, TH = 480, 270
BG = (0x0c, 0x0e, 0x0d, 255)
FIELD = (0x14, 0x16, 0x0f, 255)
ROAD = (0x2c, 0x2c, 0x26, 255)
BUILD = (0x3d, 0x3e, 0x34, 255)
COVER = (0x24, 0x25, 0x1d, 255)
FRAME = (0x2b, 0x2b, 0x28, 255)
HAIR = (0x1e, 0x1f, 0x19, 255)
AMBER = (0xe0, 0xa0, 0x30, 255)
BONE = (0xe8, 0xec, 0xe6, 255)
CLEAR = (0, 0, 0, 0)


class Img:
    def __init__(self, w, h, col=None):
        self.w, self.h = w, h
        self.px = [[col] * w for _ in range(h)]

    def rect(self, x0, y0, x1, y1, col):
        x0, y0 = max(0, int(round(x0))), max(0, int(round(y0)))
        x1, y1 = min(self.w, int(round(x1))), min(self.h, int(round(y1)))
        if x1 <= x0 or y1 <= y0:
            return
        row = [col] * (x1 - x0)
        for y in range(y0, y1):
            self.px[y][x0:x1] = row

    def ring(self, cx, cy, r, width, col):
        """Square-ish ring, cheap to draw and sharp at small sizes."""
        self.rect(cx - r, cy - r, cx + r, cy - r + width, col)
        self.rect(cx - r, cy + r - width, cx + r, cy + r, col)
        self.rect(cx - r, cy - r, cx - r + width, cy + r, col)
        self.rect(cx + r - width, cy - r, cx + r, cy + r, col)

    def save(self, path):
        write_png(path, self.w, self.h,
                  [b"".join(bytes(c if c is not None else CLEAR) for c in r) for r in self.px])


def fit(mw, mh, x0, y0, x1, y1):
    aw, ah = x1 - x0, y1 - y0
    s = min(aw / mw, ah / mh)
    w, h = mw * s, mh * s
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    return cx - w / 2, cy - h / 2, s


def thumbnail(m, path):
    im = Img(TW, TH, BG)
    # Outer hairline, so the card edge reads on a light menu.
    im.rect(4, 4, TW - 4, 5, HAIR)
    im.rect(4, TH - 5, TW - 4, TH - 4, HAIR)
    im.rect(4, 4, 5, TH - 4, HAIR)
    im.rect(TW - 5, 4, TW - 4, TH - 4, HAIR)
    x0, y0, s = fit(m["w"], m["h"], 16, 16, TW - 16, TH - 16)
    fw, fh = m["w"] * s, m["h"] * s
    im.rect(x0, y0, x0 + fw, y0 + fh, FIELD)
    im.rect(x0 - 1, y0 - 1, x0 + fw + 1, y0, FRAME)
    im.rect(x0 - 1, y0 + fh, x0 + fw + 1, y0 + fh + 1, FRAME)
    im.rect(x0 - 1, y0, x0, y0 + fh, FRAME)
    im.rect(x0 + fw, y0, x0 + fw + 1, y0 + fh, FRAME)

    def px(v):
        return x0 + v * s

    def py(v):
        return y0 + v * s

    for r in m["roads"]:
        im.rect(px(r[0]), py(r[1]), px(r[0] + r[2]), py(r[1] + r[3]), ROAD)
    for b in m["buildings"]:
        im.rect(px(b[0]), py(b[1]), px(b[0] + b[2]), py(b[1] + b[3]), BUILD)
    for c in m["covers"]:
        im.rect(px(c[1]), py(c[2]), max(px(c[1] + c[3]), px(c[1]) + 1), max(py(c[2] + c[4]), py(c[2]) + 1), COVER)
    # Objectives: amber ring with a bone centre dot.
    for o in m["objectives"]:
        r = max(6.0, o["r"] * s * 0.55)
        im.ring(px(o["x"]), py(o["y"]), r, 2, AMBER)
        im.rect(px(o["x"]) - 1, py(o["y"]) - 1, px(o["x"]) + 1, py(o["y"]) + 1, BONE)
    # Spawn sides: bone on the US side, amber on the insurgent side.
    for frac in (0.28, 0.5, 0.72):
        yy = y0 + fh * frac
        im.rect(x0 + 3, yy - 4, x0 + 8, yy + 4, BONE)
        im.rect(x0 + fw - 8, yy - 4, x0 + fw - 3, yy + 4, AMBER)
    # Optics corner ticks.
    for (cx, cy, dx, dy) in ((10, 10, 1, 1), (TW - 10, 10, -1, 1), (10, TH - 10, 1, -1), (TW - 10, TH - 10, -1, -1)):
        hx0, hx1 = cx, cx + dx * 18
        im.rect(min(hx0, hx1), cy if dy > 0 else cy - 3, max(hx0, hx1), cy + 3 if dy > 0 else cy, BONE)
        vy0, vy1 = cy, cy + dy * 18
        im.rect(cx if dx > 0 else cx - 3, min(vy0, vy1), cx + 3 if dx > 0 else cx, max(vy0, vy1), BONE)
    im.save(path)


def locked_overlay(path):
    """Darkening hatch over the frame, thinner in the mark window so the mark stays readable."""
    im = Img(TW, TH, None)
    wx0, wy0, wx1, wy1 = TW - 132, TH - 132, TW - 8, TH - 8
    for y in range(TH):
        for x in range(TW):
            in_window = wx0 <= x < wx1 and wy0 <= y < wy1
            if in_window:
                continue                      # the mark window stays clear, so the mark reads
            if (x + y) % 10 < 6:
                im.px[y][x] = BG
    # Frame rim in bone, so the locked card still has an edge.
    im.rect(8, 8, TW - 8, 10, BONE)
    im.rect(8, TH - 10, TW - 8, TH - 8, BONE)
    im.rect(8, 8, 10, TH - 8, BONE)
    im.rect(TW - 10, 8, TW - 8, TH - 8, BONE)
    # Clear window outline for the mark.
    im.rect(wx0, wy0, wx1, wy0 + 2, AMBER)
    im.rect(wx0, wy1 - 2, wx1, wy1, AMBER)
    im.rect(wx0, wy0, wx0 + 2, wy1, AMBER)
    im.rect(wx1 - 2, wy0, wx1, wy1, AMBER)
    im.save(path)


def line(im, x0, y0, x1, y1, w, col):
    """Sharp thick line, drawn as one short bar per step."""
    steps = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(steps + 1):
        t = i / steps
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t
        im.rect(x - w / 2, y - w / 2, x + w / 2, y + w / 2, col)


SHAPES = {  # each map one shape, so the mark alone names the map
    "test": "one bar: a single street block",
    "district": "two bars with a road gap: a town on both sides of one road",
    "valley": "a V between two ridge lines",
    "citadel": "a walled square with a gate gap",
    "grand": "a 2x2 grid: four quarters",
}


def mark(map_id, path, size=96):
    im = Img(size, size, None)
    t = 8  # stroke
    if map_id == "test":
        im.rect(32, 32, 32 + t, 64, AMBER)          # one small block: the test street
        im.rect(56, 32, 56 + t, 64, AMBER)
        im.rect(32, 32, 64, 32 + t, AMBER)
        im.rect(32, 64 - t, 64, 64, AMBER)
        im.rect(38, 46, 58, 50, BONE)
    elif map_id == "district":
        im.rect(22, 26, 74, 26 + t, AMBER)
        im.rect(22, 46, 74, 46, CLEAR)
        im.rect(22, 62, 74, 62 + t, AMBER)
    elif map_id == "valley":
        line(im, 24, 24, 46, 64, t, AMBER)      # left slope, down to the centre
        line(im, 72, 24, 50, 64, t, AMBER)      # right slope
        im.rect(20, 14, 76, 14 + t, BONE)       # ridge line above
        im.rect(20, 74, 76, 74 + t, BONE)       # ridge line below
    elif map_id == "citadel":
        im.rect(20, 20, 76, 20 + t, AMBER)
        im.rect(20, 68, 76, 68 + t, AMBER)
        im.rect(20, 20, 20 + t, 68 + t, AMBER)
        im.rect(68, 20, 68 + t, 44, AMBER)   # gate gap on the right wall
    elif map_id == "grand":
        for ox in (18, 52):
            for oy in (18, 52):
                im.rect(ox, oy, ox + 26, oy + 26, AMBER)
        im.rect(46, 18, 50, 78, BONE)
        im.rect(18, 46, 78, 50, BONE)
    im.save(path)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.join(OUT, "marks"), exist_ok=True)
    data = read_maps.parse()
    for mid, m in data.items():
        thumbnail(m, os.path.join(OUT, "map_%s_480x270.png" % mid))
        mark(mid, os.path.join(OUT, "marks", "mark_%s_96.png" % mid))
    locked_overlay(os.path.join(OUT, "map_locked_480x270.png"))
    for mid in data:
        print(mid, data[mid]["w"], "x", data[mid]["h"], "covers", len(data[mid]["covers"]),
              "buildings", len(data[mid]["buildings"]), "objs", len(data[mid]["objectives"]))


if __name__ == "__main__":
    main()
