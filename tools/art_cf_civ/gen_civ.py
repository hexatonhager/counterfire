"""Builds the Counterfire civilian / bomber / special forces marker set.

Run from tools/art_cf_civ:
  python3 gen_civ.py
Writes art/cfciv with the markers at 32 and 64, the dead civilian counter icon,
the civilian loss card background at two phone aspects, a manifest, contact
sheets and a readme.
"""
import json
import math
import os
import struct
import subprocess
import zlib
from collections import OrderedDict

import civmarkers as cm
from hardpaint import C

MARKERS = [
    "marker_civilian",
    "marker_bomber_veiled",
    "marker_bomber_revealed",
    "marker_special",
]
ICONS = ["icon_civ_dead"]
ASPECTS = [(1080, 1920, "16x9"), (1080, 2340, "tall")]


def read_png(path):
    data = open(path, "rb").read()
    i = 8
    idat = b""
    w = h = ct = 0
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
    rows = []
    prev = bytearray(stride)
    pos = 0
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


def alpha_grid(path):
    w, h, ch, rows = read_png(path)
    return [[rows[y][x * ch + ch - 1] for x in range(w)] for y in range(h)]


def soft_count(path, size):
    src = alpha_grid(path)
    n = len(src)
    soft = 0
    visible = 0
    for y in range(size):
        fy = (y + 0.5) * n / size - 0.5
        y0 = int(fy // 1)
        wy = fy - y0
        for x in range(size):
            fx = (x + 0.5) * n / size - 0.5
            x0 = int(fx // 1)
            wx = fx - x0
            v = 0.0
            for dy, wgy in ((0, 1 - wy), (1, wy)):
                if wgy == 0:
                    continue
                yy = min(n - 1, max(0, y0 + dy))
                for dx, wgx in ((0, 1 - wx), (1, wx)):
                    if wgx == 0:
                        continue
                    xx = min(n - 1, max(0, x0 + dx))
                    v += src[yy][xx] * wgx * wgy
            av = int(round(v))
            if av > 0:
                visible += 1
            if 0 < av < 255:
                soft += 1
    return soft, visible


def stroke_px(path):
    a = alpha_grid(path)
    n = len(a)
    filled = [(x, y) for y in range(n) for x in range(n) if a[y][x] >= 128]
    if not filled:
        return 0.0
    ds = []
    for (x, y) in filled:
        d = 99.0
        for r in range(1, 7):
            hit = False
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    if max(abs(dx), abs(dy)) != r:
                        continue
                    yy, xx = y + dy, x + dx
                    if not (0 <= yy < n and 0 <= xx < n) or a[yy][xx] < 128:
                        hit = True
                        break
                if hit:
                    break
            if hit:
                d = r
                break
        ds.append(d)
    ds.sort()
    return 2.0 * ds[len(ds) // 2]


def hard_alpha(path):
    """Forces alpha to 0 or 255, keeping the RGB already painted."""
    w, h, ch, rows = read_png(path)
    out = []
    for y in range(h):
        line = bytearray()
        for x in range(w):
            px = rows[y][x * ch:(x + 1) * ch]
            line += px if px[3] >= 128 else b"\x00\x00\x00\x00"
        out.append(bytes(line))
    write_png(path, w, h, out)


def write_png(path, w, h, rows):
    raw = b"".join(b"\x00" + bytes(r) for r in rows)
    comp = zlib.compress(raw, 9)

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", comp)
    png += chunk(b"IEND", b"")
    open(path, "wb").write(png)


def loss_card(path, W, H):
    """Civilian loss card background: title band, panel, medal slot, footer."""
    c = C(W, H, bg=cm.BG)
    bg = cm.BG
    panel = cm.PANEL
    line = cm.LINE
    red = cm.RED

    title_h = int(H * 0.135)
    band = int(H * 0.205)
    band_end = int(H * 0.615)
    foot = int(H * 0.865)

    # title band
    for y in range(0, title_h):
        for x in range(W):
            c.px[y][x] = panel
    for y in range(title_h, title_h + 6):
        k = y - title_h
        col = (red[0], red[1], red[2], 255) if k < 3 else line
        for x in range(W):
            c.px[y][x] = col

    # content panel, 3 px border, 24 px corner
    x0, x1 = int(W * 0.08), int(W * 0.92)
    r = 24
    outer = c.m_rrect(x0, band, x1, band_end, r)
    inner = c.m_rrect(x0 + 3, band + 3, x1 - 3, band_end - 3, r - 3)
    for (x, y) in outer - inner:
        c.px[y][x] = line
    for (x, y) in inner:
        c.px[y][x] = (16, 18, 16, 255)

    # medal / art slot ring, centred under the panel
    cx, cy = W // 2, int(H * 0.735)
    rad = int(W * 0.105)
    ring_o = c.m_ellipse(cx, cy, rad, rad)
    ring_i = c.m_ellipse(cx, cy, rad - 3, rad - 3)
    for (x, y) in ring_o - ring_i:
        c.px[y][x] = line

    # footer bar with a 2 px rule on top
    for y in range(foot, H):
        for x in range(W):
            c.px[y][x] = (17, 19, 17, 255)
    for y in range(foot, foot + 2):
        for x in range(W):
            c.px[y][x] = line

    # faint grain inside the panel only, kept to +-3 levels
    seed = 12345
    for y in range(band + 6, band_end - 6):
        for x in range(x0 + 6, x1 - 6):
            seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
            n = (seed >> 16) % 7 - 3
            p = c.px[y][x]
            c.px[y][x] = (max(0, p[0] + n), max(0, p[1] + n), max(0, p[2] + n), 255)
    c.save(path)


def main():
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    out = os.path.join(root, "art", "cfciv")
    prev = os.path.join(out, "previews")
    os.makedirs(prev, exist_ok=True)
    man = OrderedDict()
    man["set"] = "cfciv"
    man["grid"] = 32
    man["palette"] = {
        "bg": "#0c0e0d", "panel": "#1b1d18", "line": "#3a3c33",
        "cream": "#e2dccb", "amber": "#c9a25a", "muted": "#948f7e",
        "us_teal": "#7e9da6", "ins_red": "#b3644f",
    }
    man["marks"] = OrderedDict()

    for name in MARKERS + ICONS:
        entry = OrderedDict()
        for S in (32, 64):
            path = os.path.join(out, "%s_%d.png" % (name, S))
            m = cm.marker(name, S) if name in MARKERS else cm.dead_icon(name, S)
            m.save(path)
            hard_alpha(path)
            soft, visible = soft_count(path, S)
            entry["%d" % S] = OrderedDict([
                ("file", os.path.basename(path)),
                ("soft_px", soft),
                ("visible_px", visible),
                ("stroke_px", round(stroke_px(path), 2)),
            ])
        for dev in (27, 18):
            soft, vis = soft_count(os.path.join(out, "%s_32.png" % name), dev)
            entry["at_%d_device" % dev] = OrderedDict([
                ("soft_px", soft),
                ("soft_pct", round(100.0 * soft / max(1, vis), 1)),
            ])
        man["marks"][name] = entry

    for (W, H, tag) in ASPECTS:
        loss_card(os.path.join(out, "card_civilians_lost_%dx%d.png" % (W, H)), W, H)
    man["cards"] = OrderedDict([
        ("card_civilians_lost_1080x1920.png", {"size": [1080, 1920], "aspect": "16:9"}),
        ("card_civilians_lost_1080x2340.png", {"size": [1080, 2340], "aspect": "tall phone"}),
    ])
    man["cards_layout"] = OrderedDict([
        ("title_band", "0 to 0.135 H, panel #1b1d18, nothing drawn on it"),
        ("accent_rule", "0.135 H to 0.138 H, INS red"),
        ("panel", "0.08 W to 0.92 W, 0.205 H to 0.615 H, fill #101210, 3 px line"),
        ("text_clear", "inside the panel, 24 px in from each edge"),
        ("medal_slot", "ring at 0.500 W, 0.735 H, radius 0.105 W, 3 px line"),
        ("footer", "0.865 H to 1.0 H, fill #111311, for one or two buttons"),
    ])

    json.dump(man, open(os.path.join(out, "cfciv_manifest.json"), "w"), indent=2)

    font = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    # markers on the battlefield background at 32 and 64, plus a 27 device zoom
    for S in (32, 64):
        files = [os.path.join(out, "%s_%d.png" % (n, S)) for n in MARKERS + ICONS]
        subprocess.run([
            "montage", "-font", font, "-label", "%f",
        ] + files + [
            "-tile", "5x1", "-geometry", "%dx%d+8+8" % (S, S),
            "-background", "#3b4a3b", "-fill", "#e2dccb",
            os.path.join(prev, "contact-sheet_field_%d.png" % S),
        ], check=True)
    small = []
    tmpd = os.path.join(prev, ".small")
    os.makedirs(tmpd, exist_ok=True)
    for n in MARKERS + ICONS:
        f = os.path.join(tmpd, "%s.png" % n)
        subprocess.run([
            "convert", os.path.join(out, "%s_32.png" % n),
            "-filter", "Triangle", "-resize", "27x27", f,
        ], check=True)
        small.append(f)
    subprocess.run([
        "montage", "-font", font, "-label", "%f",
    ] + small + [
        "-tile", "5x1", "-geometry", "108x108+8+8", "-filter", "point",
        "-background", "#3b4a3b", "-fill", "#e2dccb",
        os.path.join(prev, "contact-sheet_field_27_device_zoom.png"),
    ], check=True)
    for f in small:
        os.remove(f)
    os.rmdir(tmpd)

    print("marks", len(man["marks"]))
    for name, e in man["marks"].items():
        print("  %-24s soft32 %d stroke32 %.1f  soft27 %d (%.0f%%)" % (
            name, e["32"]["soft_px"], e["32"]["stroke_px"],
            e["at_27_device"]["soft_px"], e["at_27_device"]["soft_pct"]))


if __name__ == "__main__":
    main()
