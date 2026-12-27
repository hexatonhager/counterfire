#!/usr/bin/env python3
"""Counterfire special squad marks at 72 native for the 1.5x phone.

The deploy picker draws every squad mark from CFArtHooks.draw_squad_mark at
MARK_PX 48 canvas. On the 2400 x 1080 phone the canvas is 1600 x 720, so 48
canvas is 72 device px. The two special squads carried only a 48 px file in
art/cfsquadsheet/marks, so the phone stretched 48 to 72 with the linear filter
and the mark read soft at full size. This script cuts the same two marks at 72
native from the same geometry, so the phone draws them 1:1 at the 1.5x stretch
and the 48 px file still draws at the 1.0x desktop stretch.

The geometry is the one from tools/art_cf_squad_marks/gen_marks.py (commit
5fd4bdd): a 48 unit design space, two inks each, keyline 2 px. Before writing
anything the script rasterises the geometry at 48 and proves it is byte for
byte the tracked 48 px file, so it cannot drift from the accepted marks.

Writes:
  art/cfsquadsheet/marks/special_forces_72.png     72 x 72
  art/cfsquadsheet/marks/suicide_bomber_72.png    72 x 72
  art_review/cf_squad_marks72_special/cf_squad_marks72_special.png

Run: PYTHONPATH=/mnt/archil/buffy/home/pylibs python3 tools/art_cf_squadmarks72/make_special.py
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_ART = os.path.join(ROOT, "art/cfsquadsheet/marks")
OUT_SHEET = os.path.join(ROOT, "art_review/cf_squad_marks72_special/cf_squad_marks72_special.png")

LIVEDARK = (0x14, 0x18, 0x1A)
SF_BODY = (0xE8, 0xF0, 0xF6)
BOMB_BODY = (0xFF, 0xD5, 0x4F)
STATES = {
    "special_forces": {"body": SF_BODY, "key": LIVEDARK, "lab": "SPECIAL FORCES"},
    "suicide_bomber": {"body": BOMB_BODY, "key": LIVEDARK, "lab": "SUICIDE BOMBER"},
}


class Icon:
    """Coverage mask in a 48 unit design space, rasterised at size S."""

    def __init__(self, S):
        self.S = S
        self.m = bytearray(S * S)

    def _px(self, x, y):
        return ((x + 0.5) * 48.0 / self.S, (y + 0.5) * 48.0 / self.S)

    def add(self, fn):
        for y in range(self.S):
            for x in range(self.S):
                if fn(*self._px(x, y)):
                    self.m[y * self.S + x] = 1


def disc(cx, cy, r):
    return lambda x, y: (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def box(x0, y0, x1, y1):
    return lambda x, y: x0 <= x <= x1 and y0 <= y <= y1


def capsule(x0, y0, x1, y1, w):
    def f(x, y):
        dx, dy = x1 - x0, y1 - y0
        L = dx * dx + dy * dy
        t = 0.0 if L == 0 else max(0.0, min(1.0, ((x - x0) * dx + (y - y0) * dy) / L))
        px, py = x0 + t * dx, y0 + t * dy
        return (x - px) ** 2 + (y - py) ** 2 <= (w * 0.5) ** 2
    return f


def dilate(mask, S, r):
    out = bytearray(S * S)
    for y in range(S):
        for x in range(S):
            if not mask[y * S + x]:
                continue
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < S and 0 <= ny < S:
                        out[ny * S + nx] = 1
    return out


def special_forces(S):
    g = Icon(S)
    w = 5.5 if S >= 32 else 6.0
    g.add(capsule(12, 25, 24, 17, w))
    g.add(capsule(24, 17, 36, 25, w))
    g.add(capsule(12, 39, 24, 31, w))
    g.add(capsule(24, 31, 36, 39, w))
    return g


def suicide_bomber(S):
    g = Icon(S)
    g.add(box(12, 22, 36, 42))
    g.add(capsule(28, 22.5, 34.0, 14.5, 4.0))
    g.add(disc(35.5, 10.5, 3.2))
    return g


BUILDERS = {"special_forces": special_forces, "suicide_bomber": suicide_bomber}


def render(name, S):
    ink = BUILDERS[name](S)
    # The design space is 48 units, so the accepted 2 px keyline at 48 is
    # 3 px at 72. Same weight on screen at both scales, never a thin one.
    stroke = max(1, int(round(2.0 * S / 48.0)))
    body = ink.m
    ring = dilate(body, S, stroke)
    for i in range(S * S):
        if body[i]:
            ring[i] = 0
    body_c = STATES[name]["body"]
    key_c = STATES[name]["key"]
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    for y in range(S):
        for x in range(S):
            i = y * S + x
            if body[i]:
                px[x, y] = body_c + (255,)
            elif ring[i]:
                px[x, y] = key_c + (255,)
    return im


def count(im, col):
    return sum(1 for v in im.getdata() if v == col + (255,))


def bbox(im):
    return im.getbbox()


def write_art():
    out = {}
    for name in BUILDERS:
        m48 = render(name, 48)
        on_disk = Image.open(os.path.join(OUT_ART, "%s_48.png" % name)).convert("RGBA")
        if on_disk.tobytes() != m48.tobytes():
            raise SystemExit("shape drift: %s_48.png is not what the geometry draws" % name)
        m72 = render(name, 72)
        m72.save(os.path.join(OUT_ART, "%s_72.png" % name))
        out[name] = (m48, m72)
    return out


def f_(path, px):
    return ImageFont.truetype(path, int(round(px)))


def main():
    art = write_art()
    FB = os.path.join(ROOT, "assets/fonts/BarlowCondensed-Bold.ttf")
    FR = os.path.join(ROOT, "assets/fonts/BarlowCondensed-Regular.ttf")
    AMBER = (201, 162, 90)
    TEXT = (242, 235, 219)
    MUTED = (148, 143, 126)
    WHITE = (240, 236, 224)
    BG = (11, 14, 17)
    WELL = (16, 12, 12)
    W, H = 1000, 760
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    d.text((40, 30), "CF SPECIAL SQUAD MARKS  ·  72 NATIVE FOR THE PHONE", font=f_(FB, 34), fill=WHITE)
    d.text((40, 76), "Branch freebuff/art/cf-squadmarks72-special, base 1caba76. special_forces and suicide_bomber.",
           font=f_(FR, 20), fill=MUTED)
    d.text((40, 102), "RULE  one file per device scale, never upscale: the 72 file draws at 1.5x, the 48 file at 1.0x.",
           font=f_(FB, 20), fill=AMBER)
    d.line([40, 134, W - 40, 134], fill=(40, 46, 50), width=2)

    d.text((40, 146), "01  WHAT THE PHONE SHOWS NOW, AND WHAT THIS CUTS", font=f_(FB, 24), fill=AMBER)
    d.text((40, 176), "Left: 48 stretched to 72 device with the linear filter. Right: the new 72 native. Both at 4x on the well.",
           font=f_(FR, 18), fill=MUTED)
    for i, (name, st) in enumerate(STATES.items()):
        m48, m72 = art[name]
        x0 = 40 + i * 470
        d.rectangle((x0, 206, x0 + 450, 520), fill=(18, 22, 26), outline=(48, 52, 56), width=1)
        d.text((x0 + 14, 218), st["lab"], font=f_(FB, 22), fill=AMBER)
        soft = m48.resize((72, 72), Image.BILINEAR)
        for j, (im, lab) in enumerate(((soft, "48 -> 72 linear"), (m72, "72 native"))):
            big = im.resize((288, 288), Image.NEAREST)
            cx = x0 + 120 + j * 210
            cy = 360
            d.rectangle((cx - 168, cy - 168, cx + 168, cy + 168), fill=WELL)
            sheet.paste(big, (cx - 144, cy - 144), big)
            d.text((cx - 90, 540), lab, font=f_(FB if j else FR, 18), fill=AMBER if j else MUTED)

    d.text((40, 590), "02  THE NUMBERS, PER FILE", font=f_(FB, 24), fill=AMBER)
    heads = ("MARK", "48 INK", "72 INK", "48 BOX", "72 BOX", "48 KEY", "72 KEY")
    xs = (40, 250, 350, 450, 560, 670, 780)
    for i, h in enumerate(heads):
        d.text((xs[i], 626), h, font=f_(FB, 18), fill=AMBER)
    for i, (name, st) in enumerate(STATES.items()):
        m48, m72 = art[name]
        y = 656 + i * 26
        b48, b72 = bbox(m48), bbox(m72)
        d.text((xs[0], y), st["lab"], font=f_(FB, 18), fill=TEXT)
        d.text((xs[1], y), str(count(m48, st["body"])), font=f_(FR, 18), fill=MUTED)
        d.text((xs[2], y), str(count(m72, st["body"])), font=f_(FR, 18), fill=MUTED)
        d.text((xs[3], y), "%dx%d" % (b48[2] - b48[0], b48[3] - b48[1]), font=f_(FR, 18), fill=MUTED)
        d.text((xs[4], y), "%dx%d" % (b72[2] - b72[0], b72[3] - b72[1]), font=f_(FR, 18), fill=MUTED)
        d.text((xs[5], y), str(count(m48, st["key"])), font=f_(FR, 18), fill=MUTED)
        d.text((xs[6], y), str(count(m72, st["key"])), font=f_(FR, 18), fill=MUTED)

    d.text((40, 718), "The 48 px files are untouched: the generator proves its 48 render is byte for byte the tracked file.",
           font=f_(FR, 18), fill=MUTED)
    os.makedirs(os.path.dirname(OUT_SHEET), exist_ok=True)
    sheet.save(OUT_SHEET)
    print("wrote", OUT_SHEET, os.path.getsize(OUT_SHEET), "bytes", sheet.size)
    for name, st in STATES.items():
        m48, m72 = art[name]
        print(name, "ink", count(m48, st["body"]), count(m72, st["body"]),
              "key", count(m48, st["key"]), count(m72, st["key"]),
              "box", bbox(m48), bbox(m72))


if __name__ == "__main__":
    main()
