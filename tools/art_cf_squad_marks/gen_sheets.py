"""Contact sheets for the Counterfire squad roster marks.

Sheets:
  previews/contact-sheet_1to1_sand.png      the nine marks at 1:1 over tile_sand
  previews/contact-sheet_1to1_asphalt.png   the same over tile_asphalt
  previews/map-row_1to1.png                 the marks over the real tiles, 1:1, plus a 3x zoom
"""
import os
import subprocess
import sys

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))  # repo root
CF = ROOT
OUT = os.path.join(CF, "art", "cfsquadmarks_terrain")
PREV = os.path.join(OUT, "previews")
TERRAIN = os.path.join(CF, "art", "terrain")
TMP = os.path.join(HERE, "tmp_sheets")

STATES = ["special_forces", "suicide_bomber", "suicide_bomber_spent"]
SIZES = [48, 32, 16]
LABEL = {"special_forces": "special forces", "suicide_bomber": "suicide bomber",
         "suicide_bomber_spent": "bomber spent"}


def ground(tile, w, h):
    return w, h, P.tile_wrap(tile, w, h)


def cell(tile, name, S, pad=10, zoom=1):
    mw, mh, mpx = P.read_png(os.path.join(OUT, "%s_%d.png" % (name, S)))
    if zoom != 1:
        mw, mh, mpx = P.scale(mw, mh, mpx, zoom)
    w = max(mw, 48 * zoom) + pad * 2
    h = max(mh, 48 * zoom) + pad * 2
    bw, bh, bg = ground(tile, w, h)
    P.over(bg, w, h, mpx, mw, mh, (w - mw) // 2, (h - mh) // 2)
    return w, h, bg


def montage(cells, out, tile_fmt):
    paths = []
    for c, label in cells:
        p = os.path.join(TMP, "%s.png" % label.replace(" ", "_"))
        P.write_png(p, c[0], c[1], c[2])
        paths.append((p, label))
    args = ["montage"]
    for p, label in paths:
        args += ["-label", label, p]
    args += ["-tile", tile_fmt, "-geometry", "+3+3", "-background", "#0a0e14",
             "-fill", "#e6eef6", "-pointsize", "11", "-font", "DejaVu-Sans", out]
    subprocess.run(args, check=True)


def main():
    os.makedirs(PREV, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    sand = os.path.join(TERRAIN, "tile_sand.png")
    asphalt = os.path.join(TERRAIN, "tile_asphalt.png")
    for tile, out in ((sand, "contact-sheet_1to1_sand.png"),
                      (asphalt, "contact-sheet_1to1_asphalt.png")):
        cells = []
        for name in STATES:
            for S in SIZES:
                cells.append((cell(tile, name, S), "%s %d" % (LABEL[name], S)))
            # one zoomed 16 master, so the chunky grid can be seen
            cells.append((cell(tile, name, 16, zoom=4), "%s 16 at 4x" % LABEL[name]))
        montage(cells, os.path.join(PREV, out), "4x")

    # A row of marks over the real tiles at 1:1, plus the same row at 3x.
    rows = []
    for tile, tag in ((sand, "sand"), (asphalt, "asphalt")):
        w, h, g = ground(tile, 360, 72)
        x = 12
        for name in STATES:
            for S in SIZES:
                mw, mh, mpx = P.read_png(os.path.join(OUT, "%s_%d.png" % (name, S)))
                P.over(g, w, h, mpx, mw, mh, x, (h - mh) // 2)
                x += max(mw, 48) + 10
        rows.append((w, h, g))
        zw, zh, zg = ground(tile, 360 * 3, 72 * 3)
        x = 36
        for name in STATES:
            for S in SIZES:
                mw, mh, mpx = P.read_png(os.path.join(OUT, "%s_%d.png" % (name, S)))
                mw, mh, mpx = P.scale(mw, mh, mpx, 3)
                P.over(zg, zw, zh, mpx, mw, mh, x, (zh - mh) // 2)
                x += max(mw, 144) + 30
        rows.append((zw, zh, zg))
    # stack the four rows
    w = max(r[0] for r in rows)
    h = sum(r[1] for r in rows) + 3 * 6
    sheet = P.new(w, h, (10, 14, 20, 255))
    y = 0
    for rw, rh, rpx in rows:
        P.over(sheet, w, h, rpx, rw, rh, 0, y)
        y += rh + 6
    P.write_png(os.path.join(PREV, "map-row_1to1.png"), w, h, sheet)
    print("wrote", ", ".join(sorted(os.listdir(PREV))))


if __name__ == "__main__":
    main()
