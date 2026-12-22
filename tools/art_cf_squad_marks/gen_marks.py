"""Counterfire squad roster marks for the map, 48, 32 and 16, two inks each.

Two squad marks that must read over sand (#c4ad85) and asphalt (#3c403e):
special forces (helmet dome, brim and a lifted visor) and suicide bomber
(charge globe, fuse and spark), plus the bomber's spent state.

Every size is rasterised from the same geometry at its own grid, so 16 is a
chunky master and not a downscale. Each file carries a body ink and a keyline
ink, and the keyline always sits between the body and the ground.
"""
import json
import math
import os
import sys

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))  # repo root
CF = ROOT
OUT = os.path.join(CF, "art", "cfsquadmarks_terrain")
PREV = os.path.join(OUT, "previews")

SAND = (0xC4, 0xAD, 0x85)
ASPHALT = (0x3C, 0x40, 0x3E)

LIVEDARK = (0x14, 0x18, 0x1A)
SF_BODY = (0xE8, 0xF0, 0xF6)
BOMB_BODY = (0xFF, 0xD5, 0x4F)
SPENT_BODY = (0x7A, 0x1A, 0x13)
SPENT_KEY = (0xF4, 0xF7, 0xF9)

STATES = {
    "special_forces": {"body": SF_BODY, "key": LIVEDARK},
    "suicide_bomber": {"body": BOMB_BODY, "key": LIVEDARK},
    "suicide_bomber_spent": {"body": SPENT_BODY, "key": SPENT_KEY},
}
SIZES = (48, 32, 16)


def lum(c):
    def ch(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])


def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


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

    def cut(self, fn):
        for y in range(self.S):
            for x in range(self.S):
                if fn(*self._px(x, y)):
                    self.m[y * self.S + x] = 0

    def copy(self):
        n = Icon(self.S)
        n.m = bytearray(self.m)
        return n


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
    """Two rank chevrons pointing up: the elite mark, no other shape in it."""
    g = Icon(S)
    w = 5.5 if S >= 32 else 6.0
    g.add(capsule(12, 25, 24, 17, w))
    g.add(capsule(24, 17, 36, 25, w))
    g.add(capsule(12, 39, 24, 31, w))
    g.add(capsule(24, 31, 36, 39, w))
    return g


def suicide_bomber(S):
    """Charge pack with a lit fuse: a block, a fuse and a spark clear above it."""
    g = Icon(S)
    g.add(box(12, 22, 36, 42))
    g.add(capsule(28, 22.5, 34.0, 14.5, 4.0))
    g.add(disc(35.5, 10.5, 3.2))
    return g


def suicide_bomber_spent(S):
    """The pack after the blast: fuse gone, a step and a bite out of the block."""
    g = Icon(S)
    g.add(box(12, 22, 36, 42))
    g.cut(box(28, 22, 48, 33))
    g.cut(box(12, 35.5, 18.0, 48))
    return g


BUILDERS = {
    "special_forces": special_forces,
    "suicide_bomber": suicide_bomber,
    "suicide_bomber_spent": suicide_bomber_spent,
}


def render(name, S):
    ink = BUILDERS[name](S)
    stroke = 2 if S >= 32 else 1
    body = ink.m
    ring = dilate(body, S, stroke)
    for i in range(S * S):
        if body[i]:
            ring[i] = 0
    body_c = STATES[name]["body"]
    key_c = STATES[name]["key"]
    px = P.new(S, S)
    for y in range(S):
        for x in range(S):
            i = y * S + x
            d = i * 4
            if body[i]:
                px[d:d + 4] = bytes(body_c + (255,))
            elif ring[i]:
                px[d:d + 4] = bytes(key_c + (255,))
    return px


def bbox(S, px):
    x0 = y0 = 10 ** 6
    x1 = y1 = -1
    for y in range(S):
        for x in range(S):
            if px[(y * S + x) * 4 + 3]:
                x0 = min(x0, x); x1 = max(x1, x)
                y0 = min(y0, y); y1 = max(y1, y)
    return x0, y0, x1, y1


def check(name, S, px):
    fails = []
    alpha = set()
    cols = set()
    for i in range(S * S):
        a = px[i * 4 + 3]
        alpha.add(a)
        if a == 255:
            cols.add(tuple(px[i * 4:i * 4 + 3]))
    if alpha - {0, 255}:
        fails.append("soft alpha")
    if cols != {STATES[name]["body"], STATES[name]["key"]}:
        fails.append("inks %s" % sorted(cols))
    x0, y0, x1, y1 = bbox(S, px)
    if min(x0, y0) < 1 or max(x1, y1) > S - 2:
        fails.append("margin %s" % ((x0, y0, x1, y1),))
    # No body pixel may touch the ground: each body pixel at the edge of the
    # body must have a keyline neighbour on that side.
    body = STATES[name]["body"]
    for y in range(S):
        for x in range(S):
            i = (y * S + x) * 4
            if tuple(px[i:i + 3]) != body or px[i + 3] != 255:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < S and 0 <= ny < S):
                    fails.append("body on edge %d,%d" % (x, y))
                    continue
                j = (ny * S + nx) * 4
                if px[j + 3] == 0:
                    fails.append("body touches ground %d,%d" % (x, y))
    return fails, (x0, y0, x1, y1)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    manifest = {"order": "room msg 1254 JOB 1", "ground_sand": list(SAND),
                "ground_asphalt": list(ASPHALT), "files": []}
    fails_all = []
    for name in BUILDERS:
        st = STATES[name]
        cr = {
            "sand": {"body": round(ratio(st["body"], SAND), 2), "key": round(ratio(st["key"], SAND), 2)},
            "asphalt": {"body": round(ratio(st["body"], ASPHALT), 2), "key": round(ratio(st["key"], ASPHALT), 2)},
        }
        for S in SIZES:
            px = render(name, S)
            path = os.path.join(OUT, "%s_%d.png" % (name, S))
            P.write_png(path, S, S, px)
            fails, bb = check(name, S, px)
            fails_all += ["%s_%d: %s" % (name, S, f) for f in set(fails)]
            manifest["files"].append({
                "file": os.path.basename(path), "state": name, "size_px": S,
                "body": "#%02x%02x%02x" % st["body"], "key": "#%02x%02x%02x" % st["key"],
                "ink_box": [bb[2] - bb[0] + 1, bb[3] - bb[1] + 1],
                "offset": [bb[0], bb[1]],
                "stroke_px": 2 if S >= 32 else 1,
                "contrast": cr,
            })
    # print the table
    print("file                 ink box  body/sand body/asph  key/sand key/asph")
    for f in manifest["files"]:
        print("%-20s %2dx%-2d   %7.2f  %7.2f   %7.2f  %6.2f" % (
            f["file"], f["ink_box"][0], f["ink_box"][1],
            f["contrast"]["sand"]["body"], f["contrast"]["asphalt"]["body"],
            f["contrast"]["sand"]["key"], f["contrast"]["asphalt"]["key"]))
    manifest["failures"] = sorted(set(fails_all))
    with open(os.path.join(OUT, "cfsquadmarks_terrain_manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)
        fh.write("\n")
    print("failures:", "none" if not fails_all else sorted(set(fails_all)))


if __name__ == "__main__":
    main()
