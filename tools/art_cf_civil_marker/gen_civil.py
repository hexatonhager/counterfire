"""Builds the Counterfire civilian marker at 16, 32 and 48, live and lost.

Run from tools/art_cf_civil_marker:
  python3 gen_civil.py

Writes art/cfcivilmarker/<civilian|civilian_lost>_{48,32,16}.png, a manifest
with the numbers per file, and previews: contact sheets at 1:1 on sand and on
asphalt, the same sheets at 6x, and a map row over the real terrain tiles.
"""
import json
import os
import struct
import subprocess
import zlib
from collections import OrderedDict

import civil

SAND = (0xC4, 0xAD, 0x85)
ASPHALT = (0x3C, 0x40, 0x3E)
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def read_png(path):
    data = open(path, "rb").read()
    i, idat, w, h, ct = 8, b"", 0, 0, 0
    while i < len(data):
        ln = struct.unpack(">I", data[i:i + 4])[0]
        typ = data[i + 4:i + 8]
        chunk = data[i + 8:i + 8 + ln]
        if typ == b"IHDR":
            w, h, _bd, ct = struct.unpack(">IIBB", chunk[:10])
        elif typ == b"IDAT":
            idat += chunk
        i += 8 + ln + 4
    raw = zlib.decompress(idat)
    ch = {0: 1, 2: 3, 4: 2, 6: 4}[ct]
    stride = w * ch
    rows, prev, pos = [], bytearray(stride), 0
    for _y in range(h):
        f = raw[pos]
        pos += 1
        line = bytearray(raw[pos:pos + stride])
        pos += stride
        for x in range(stride):
            a = line[x - ch] if x >= ch else 0
            b = prev[x]
            c = prev[x - ch] if x >= ch else 0
            if f == 1:
                line[x] = (line[x] + a) & 255
            elif f == 2:
                line[x] = (line[x] + b) & 255
            elif f == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[x] = (line[x] + pr) & 255
        rows.append(line)
        prev = line
    return w, h, ch, rows


def px(path):
    w, h, ch, rows = read_png(path)
    return [[tuple(rows[y][x * ch:(x + 1) * ch]) for x in range(w)] for y in range(h)]


def rel_lum(col):
    def f(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(col[0]) + 0.7152 * f(col[1]) + 0.0722 * f(col[2])


def contrast(a, b):
    la, lb = rel_lum(a), rel_lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def main():
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    outdir = os.path.join(root, "art", "cfcivilmarker")
    prev = os.path.join(outdir, "previews")
    tmp = "/mnt/archil/buffy/home/tmp/cfcivil"
    os.makedirs(prev, exist_ok=True)
    os.makedirs(tmp, exist_ok=True)

    man = OrderedDict()
    man["set"] = "cfcivilmarker"
    man["order"] = "room msg 1244, job 2, art-cf-civil-marker"
    man["base"] = "Counterfire main 70e240a"
    man["sizes"] = [48, 32, 16]
    man["states"] = OrderedDict([("live", "#f4f7f9 body, #14181a keyline"),
                                ("lost", "#7a1a13 body, #f4f7f9 keyline")])
    man["keyline"] = "2 px at 48 and 32, 1 px at 16"
    man["alpha"] = "0 or 255 only, no dither"
    man["grounds"] = OrderedDict([("sand", "#c4ad85"), ("asphalt", "#3c403e")])
    man["marks"] = OrderedDict()
    failures = []

    for state in civil.STATES:
        per = OrderedDict()
        fill = civil.LIGHT if state == "live" else civil.RED
        key_col = civil.KEY if state == "live" else civil.LIGHT
        for S in civil.SIZES:
            name = "%s_%d" % ("civilian" if state == "live" else "civilian_lost", S)
            path = os.path.join(outdir, name + ".png")
            c = civil.build(S, state)
            c.save(path)
            g = px(path)
            inks = sorted({p for row in g for p in row if p[3] == 255})
            soft = sum(1 for row in g for p in row if 0 < p[3] < 255)
            cells = [(x, y) for y in range(S) for x in range(S) if g[y][x][3] == 255]
            xs = [p[0] for p in cells]
            ys = [p[1] for p in cells]
            # no body pixel may touch the ground: the keyline always sits between
            key = key_col
            bare = 0
            for (x, y) in cells:
                if g[y][x] != fill:
                    continue
                n = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
                for nx, ny in n:
                    if not (0 <= nx < S and 0 <= ny < S) or g[ny][nx][3] == 0:
                        bare += 1
                        break
            rec = OrderedDict([
                ("file", name + ".png"),
                ("ink_box_wxh", "%dx%d" % (max(xs) - min(xs) + 1, max(ys) - min(ys) + 1)),
                ("margin_px", min(min(xs), min(ys), S - 1 - max(xs), S - 1 - max(ys))),
                ("soft_px", soft),
                ("ink_colours", len(inks)),
                ("body_px", sum(1 for (x, y) in cells if g[y][x] == fill)),
                ("key_px", sum(1 for (x, y) in cells if g[y][x] == key)),
                ("body_px_on_ground", bare),
            ])
            if soft:
                failures.append((name, "soft", soft))
            if len(inks) != 2:
                failures.append((name, "inks", len(inks)))
            if bare:
                failures.append((name, "body px on the ground", bare))
            if rec["margin_px"] < 1:
                failures.append((name, "no clear margin", rec["margin_px"]))
            per["%d" % S] = rec
        man["marks"][state] = per

    man["contrast"] = OrderedDict([
        ("keyline_#14181a_on_sand", round(contrast(civil.KEY, SAND), 2)),
        ("keyline_#14181a_on_asphalt", round(contrast(civil.KEY, ASPHALT), 2)),
        ("live_body_#f4f7f9_on_sand", round(contrast(civil.LIGHT, SAND), 2)),
        ("live_body_#f4f7f9_on_asphalt", round(contrast(civil.LIGHT, ASPHALT), 2)),
        ("lost_body_#7a1a13_on_sand", round(contrast(civil.RED, SAND), 2)),
        ("lost_body_#7a1a13_on_asphalt", round(contrast(civil.RED, ASPHALT), 2)),
        ("live_keyline_as_lost_keyline_#f4f7f9_on_sand", round(contrast(civil.LIGHT, SAND), 2)),
        ("lost_keyline_#f4f7f9_on_asphalt", round(contrast(civil.LIGHT, ASPHALT), 2)),
    ])
    json.dump(man, open(os.path.join(outdir, "cfcivilmarker_manifest.json"), "w"), indent=2)

    def label(text, w, h, fg, bg, path, size=11):
        subprocess.run(["convert", "-size", "%dx%d" % (w, h), "xc:" + bg, "-fill", fg,
                        "-font", FONT, "-pointsize", str(size), "-gravity", "center",
                        "-annotate", "+0+0", text, "-depth", "8", path], check=True)

    # contact sheets at 1:1 on each ground, then a 6x zoom
    for tag, tone in (("sand", "#c4ad85"), ("asphalt", "#3c403e")):
        cells = []
        for S in civil.SIZES:
            for state in civil.STATES:
                f = "%s/%s_%s_%d.png" % (tmp, tag, state, S)
                subprocess.run(["convert", os.path.join(outdir, "%s_%d.png" % ("civilian" if state == "live" else "civilian_lost", S)),
                                "-background", tone, "-gravity", "center",
                                "-extent", "%dx%d" % (max(S + 12, 48), max(S + 12, 48)), f], check=True)
                cells.append(f)
        out = os.path.join(prev, "contact-sheet_1to1_%s.png" % tag)
        subprocess.run(["montage"] + cells + ["-tile", "6x1", "-geometry", "+0+0",
                                              "-background", tone, out], check=True)
        # label the columns under the row, one cell per mark
        lab = []
        for S in civil.SIZES:
            for state in civil.STATES:
                f = "%s/lbl_%s_%d_%s.png" % (tmp, tag, S, state)
                label("%s %d" % (state, S), max(S + 12, 48), 16,
                      "#ffffff" if tag == "asphalt" else "#1a1a1a", tone, f, size=9)
                lab.append(f)
        row = "%s/labs_%s.png" % (tmp, tag)
        subprocess.run(["convert"] + lab + ["+append", "-depth", "8", row], check=True)
        subprocess.run(["convert", out, row, "-append", "-depth", "8", out], check=True)
        subprocess.run(["convert", out, "-filter", "Point", "-resize", "600%",
                        out.replace(".png", "_zoom.png")], check=True)

    # a map row over the real terrain tiles: sand then asphalt
    tiles = os.path.join(root, "art", "terrain")
    strip = os.path.join(tmp, "map_strip.png")
    subprocess.run(["convert", os.path.join(tiles, "tile_sand.png"),
                    "-resize", "256x64^", "-gravity", "center", "-extent", "256x64",
                    os.path.join(tmp, "g1.png")], check=True)
    subprocess.run(["convert", os.path.join(tiles, "tile_asphalt.png"),
                    "-resize", "256x64^", "-gravity", "center", "-extent", "256x64",
                    os.path.join(tmp, "g2.png")], check=True)
    subprocess.run(["convert", os.path.join(tmp, "g1.png"), os.path.join(tmp, "g2.png"),
                    "+append", strip], check=True)
    # place markers: live 32 and 16 and lost 32 and 16 on sand, same on asphalt
    places = [(40, 16, "live", 32), (96, 24, "live", 16), (140, 16, "lost", 32), (190, 24, "lost", 16),
              (280, 16, "live", 32), (336, 24, "live", 16), (390, 16, "lost", 32), (440, 24, "lost", 16)]
    args = [strip]
    for i, (x, y, state, S) in enumerate(places):
        m = os.path.join(outdir, "%s_%d.png" % ("civilian" if state == "live" else "civilian_lost", S))
        args += [m, "-geometry", "+%d+%d" % (x, y), "-composite"]
    maprow = os.path.join(prev, "map-row_1to1.png")
    subprocess.run(["convert"] + args + ["-depth", "8", maprow], check=True)
    subprocess.run(["convert", maprow, "-filter", "Point", "-resize", "300%",
                    maprow.replace(".png", "_zoom.png")], check=True)

    print("files", len(civil.SIZES) * len(civil.STATES), "set", man["set"])
    for state, per in man["marks"].items():
        for S, r in per.items():
            print("  %-12s %2s ink %-6s ink_cols %d soft %d body %4d key %4d bare %d" % (
                state, S, r["ink_box_wxh"], r["ink_colours"], r["soft_px"],
                r["body_px"], r["key_px"], r["body_px_on_ground"]))
    print("contrast", dict(man["contrast"]))
    print("failures:", failures if failures else "none")


if __name__ == "__main__":
    main()
