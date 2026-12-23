"""Special squad icons for Counterfire, job art-cf-squads (buffy-3 room 1643).

One icon per special squad the game actually has. The game knows exactly two:
CFSpecialSquads.ids() returns "special_forces" and "suicide_bomber", and the
suicide bomber is also the no-mix "bomber" kind in data/squad_mix.gd. Nothing
else is drawn, because nothing else exists.

Files go to art/cfsquadicons/:
  icon_<id>_256.png   the master
  icon_<id>_192.png
  icon_<id>_128.png
  icon_<id>_96.png    the card size
  badge_<id>_64.png   small marks for a squad card row
  badge_<id>_48.png
  badge_<id>_32.png
  badge_strip_256x64.png   both badges side by side, for a card legend
  cfsquadicons_manifest.json

Look: the mission select night palette from the missselect set, so an icon sits
beside that screen without a clash. A chamfered soot tile (#1a1714) with a plate
face (#24201c), a bone rim (#e2dccb), amber corner cuts (#c9a25a) and an amber
accent on the figure. The silhouette is bone, keyed in soot, so it reads on the
card and on the map. No text.

Every size is drawn from the same 256-unit drawing, supersampled 4x and then
hard thresholded, so alpha is 0 or 255 and the forms stay crisp at 96.

Run from the repo root: python3 tools/art_cf_squad_icons/gen_squad_icons.py
Needs Pillow (PYTHONPATH to pylibs if it is not system wide).
"""
import json
import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    sys.path.insert(0, os.path.expanduser("~/pylibs"))
    from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "cfsquadicons")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfsquadicons")
TMP = os.path.join(HERE, "tmp")

SOOT = (0x1A, 0x17, 0x14)
PLATE = (0x24, 0x20, 0x1C)
BONE = (0xE2, 0xDC, 0xCB)
MUTED = (0x94, 0x8F, 0x7E)
AMBER = (0xC9, 0xA2, 0x5A)
GOLD = (0xD8, 0xB2, 0x6A)

PALETTE = [SOOT, PLATE, BONE, MUTED, AMBER, GOLD]

ICON_SIZES = [256, 192, 128, 96]
BADGE_SIZES = [64, 48, 32]
SS = 4
U = 256.0

TILE = [(8, 36), (36, 8), (220, 8), (248, 36), (248, 220),
        (220, 248), (36, 248), (8, 220)]


def snap(img):
    """Threshold alpha to hard 0/255 and snap every colour to the palette."""
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    src = img.load()
    dst = out.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a < 128:
                continue
            best = PALETTE[0]
            bd = 1 << 30
            for c in PALETTE:
                d = (r - c[0]) ** 2 + (g - c[1]) ** 2 + (b - c[2]) ** 2
                if d < bd:
                    bd, best = d, c
            dst[x, y] = (best[0], best[1], best[2], 255)
    return out


def canvas(size):
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img), s / U


def P(pts, k):
    return [(x * k, y * k) for x, y in pts]


def tile(d, k, corner=True):
    d.polygon(P(TILE, k), fill=PLATE)
    d.line(P(TILE + [TILE[0]], k), fill=BONE, width=max(1, int(round(5 * k))))
    # inner soot keyline 7 units in, so the bone rim never reads as one fat band
    inset = [(8 + 7, 36 + 3), (36 + 3, 8 + 7), (220 - 3, 8 + 7), (248 - 7, 36 + 3),
             (248 - 7, 220 - 3), (220 - 3, 248 - 7), (36 + 3, 248 - 7), (8 + 7, 220 - 3)]
    d.line(P(inset + [inset[0]], k), fill=SOOT, width=max(1, int(round(3 * k))))
    if corner:
        for x0, y0, dx, dy in ((17, 41, 40, -24), (239, 41, -40, -24),
                               (17, 215, 40, 24), (239, 215, -40, 24)):
            d.line(P([(x0, y0), (x0 + dx, y0 + dy)], k), fill=AMBER,
                   width=max(1, int(round(4 * k))))


def bust(d, k, half=82, base=232, shoulder=184, neckx=26, neck=150, heady=110):
    """Head, neck and shoulders as one silhouette, filling the tile."""
    pts = [(128 - half, base), (128 - half + 12, shoulder), (128 - 54, shoulder - 12),
           (128 - neckx, neck), (128 + neckx, neck),
           (128 + 54, shoulder - 12), (128 + half - 12, shoulder), (128 + half, base)]
    d.polygon(P(pts, k), fill=BONE)
    d.line(P(pts + [pts[0]], k), fill=SOOT, width=max(1, int(round(3 * k))))
    d.ellipse([(128 - 34) * k, (heady - 40) * k, (128 + 34) * k, (heady + 40) * k], fill=BONE)
    d.ellipse([(128 - 34) * k, (heady - 40) * k, (128 + 34) * k, (heady + 40) * k],
              outline=SOOT, width=max(1, int(round(3 * k))))


def special_forces(detail=True):
    img, d, k = canvas(256)
    tile(d, k)
    # One bust silhouette: sloped shoulders, a trapezoid neck, then the helmet.
    # No floating parts, so the shape still reads as a soldier at 32.
    sh = [(20, 240), (54, 198), (90, 176), (166, 176), (202, 198), (236, 240)]
    d.polygon(P(sh, k), fill=BONE)
    d.line(P(sh + [sh[0]], k), fill=SOOT, width=max(1, int(round(4 * k))))
    # Helmet dome, a brim past the head, then a dark visor band on the face.
    d.ellipse([(128 - 42) * k, (124 - 42) * k, (128 + 42) * k, (124 + 42) * k], fill=BONE)
    d.ellipse([(128 - 42) * k, (124 - 42) * k, (128 + 42) * k, (124 + 42) * k],
              outline=SOOT, width=max(1, int(round(3 * k))))
    d.ellipse([(128 - 44) * k, (92 - 36) * k, (128 + 44) * k, (92 + 36) * k], fill=BONE)
    d.rectangle([58 * k, 120 * k, 198 * k, 136 * k], fill=BONE)
    d.rectangle([58 * k, 120 * k, 198 * k, 136 * k], outline=SOOT,
                width=max(1, int(round(4 * k))))
    d.rectangle([104 * k, 136 * k, 152 * k, 150 * k], fill=SOOT)
    # amber chevron on the crown
    d.polygon(P([(102, 84), (128, 62), (154, 84), (154, 98), (128, 76), (102, 98)], k),
              fill=AMBER)
    # amber rank tabs on both shoulders
    d.polygon(P([(44, 212), (78, 200), (82, 216), (48, 228)], k), fill=AMBER)
    d.polygon(P([(212, 212), (178, 200), (174, 216), (208, 228)], k), fill=AMBER)
    if detail:
        # Dagger held point down across the chest: amber pommel, amber guard,
        # a wide muted blade with a soot keyline so it reads at 96.
        d.polygon(P([(158, 180), (172, 180), (196, 220), (180, 226)], k), fill=MUTED)
        d.line(P([(158, 180), (172, 180), (196, 220), (180, 226), (158, 180)], k),
               fill=SOOT, width=max(1, int(round(3 * k))))
        d.polygon(P([(146, 172), (182, 172), (184, 184), (144, 184)], k), fill=AMBER)
        d.polygon(P([(154, 158), (172, 158), (170, 170), (156, 170)], k), fill=AMBER)
    return img


def suicide_bomber(detail=True):
    img, d, k = canvas(256)
    tile(d, k)
    bust(d, k, half=84, base=236, shoulder=188, neckx=24, neck=150)
    # Flat cap with a band, so the head does not read as a bare egg.
    d.rectangle([(128 - 34) * k, 66 * k, (128 + 34) * k, 88 * k], fill=AMBER)
    d.rectangle([(128 - 34) * k, 66 * k, (128 + 34) * k, 88 * k],
                outline=SOOT, width=max(1, int(round(4 * k))))
    d.rectangle([(128 - 40) * k, 88 * k, (128 + 40) * k, 98 * k], fill=AMBER)
    d.rectangle([(128 - 40) * k, 88 * k, (128 + 40) * k, 98 * k],
                outline=SOOT, width=max(1, int(round(3 * k))))
    # Charge vest over the chest: bone plate, three amber sticks, soot gaps.
    d.rectangle([(128 - 54) * k, 164 * k, (128 + 54) * k, 236 * k], fill=BONE)
    d.rectangle([(128 - 54) * k, 164 * k, (128 + 54) * k, 236 * k],
                outline=SOOT, width=max(1, int(round(4 * k))))
    for i in (-1, 0, 1):
        x0 = 128 + i * 32 - 10
        d.rectangle([x0 * k, 176 * k, (x0 + 20) * k, 228 * k], fill=AMBER)
        d.rectangle([x0 * k, 176 * k, (x0 + 20) * k, 228 * k],
                    outline=SOOT, width=max(1, int(round(3 * k))))
    if detail:
        # Fuse from the vest up to a detonator in the raised hand, with a spark.
        d.line(P([(176, 168), (204, 148), (212, 126)], k), fill=SOOT,
               width=max(1, int(round(13 * k))))
        d.line(P([(176, 168), (204, 148), (212, 126)], k), fill=MUTED,
               width=max(1, int(round(7 * k))))
        d.rectangle([198 * k, 100 * k, 220 * k, 128 * k], fill=BONE)
        d.rectangle([198 * k, 100 * k, 220 * k, 128 * k], outline=SOOT,
                    width=max(1, int(round(3 * k))))
        d.polygon(P([(208, 78), (220, 62), (214, 84), (228, 76), (214, 98)], k), fill=AMBER)
    return img


ICONS = {
    "special_forces": special_forces,
    "suicide_bomber": suicide_bomber,
}


# The badge is its own drawing, not a shrunken icon: no corner cuts and no small
# dagger or fuse, so the helmet or the vest still reads at 32.
BADGES = {
    "special_forces": lambda: special_forces(detail=False),
    "suicide_bomber": lambda: suicide_bomber(detail=False),
}


def render(kind, size):
    img = ICONS[kind]()
    return snap(img.resize((size, size), Image.LANCZOS))


def render_badge(kind, size):
    img = BADGES[kind]()
    return snap(img.resize((size, size), Image.LANCZOS))


def badge_strip(entries, size=48, w=256, h=64):
    """Both badges side by side in one 256x64 strip, split by a hairline."""
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    y = (h - size) // 2
    left = (w // 2 - size) // 2 + 4
    right = w // 2 + (w // 2 - size) // 2 + 4
    out.alpha_composite(render_badge(entries[0], size), (left, y))
    out.alpha_composite(render_badge(entries[1], size), (right, y))
    d = ImageDraw.Draw(out)
    x = w // 2
    d.line([(x, 12), (x, h - 13)], fill=BONE)
    d.line([(x + 1, 12), (x + 1, h - 13)], fill=SOOT)
    return out


def main():
    for d in (ART, PREV, TMP):
        os.makedirs(d, exist_ok=True)
    files = {}
    for kind in ICONS:
        for size in ICON_SIZES:
            path = os.path.join(ART, "icon_%s_%d.png" % (kind, size))
            img = render(kind, size)
            img.save(path, "PNG", optimize=True)
            files["art/cfsquadicons/icon_%s_%d.png" % (kind, size)] = os.path.getsize(path)
        for size in BADGE_SIZES:
            path = os.path.join(ART, "badge_%s_%d.png" % (kind, size))
            img = render_badge(kind, size)
            img.save(path, "PNG", optimize=True)
            files["art/cfsquadicons/badge_%s_%d.png" % (kind, size)] = os.path.getsize(path)
    strip = badge_strip(list(ICONS.keys()))
    path = os.path.join(ART, "badge_strip_256x64.png")
    strip.save(path, "PNG", optimize=True)
    files["art/cfsquadicons/badge_strip_256x64.png"] = os.path.getsize(path)

    # ------------------------------------------------------------- manifest
    rows = []
    for kind in ICONS:
        for size in ICON_SIZES:
            rows.append({
                "file": "cfsquadicons/icon_%s_%d.png" % (kind, size),
                "category": "ui_runtime",
                "id": "cfsquadicon_%s_%d" % (kind, size),
                "label": "Special squad icon, %s, %dx%d: soot tile, bone rim, amber accent, no text" % (kind, size, size),
                "size_px": [size, size], "cell_px": [size, size],
                "columns": 1, "rows": 1, "anchor_px": [size // 2, size // 2],
                "frames": 1, "fps": 1, "loop": False,
            })
        for size in BADGE_SIZES:
            rows.append({
                "file": "cfsquadicons/badge_%s_%d.png" % (kind, size),
                "category": "ui_runtime",
                "id": "cfsquadbadge_%s_%d" % (kind, size),
                "label": "Squad card badge, %s, %dx%d" % (kind, size, size),
                "size_px": [size, size], "cell_px": [size, size],
                "columns": 1, "rows": 1, "anchor_px": [size // 2, size // 2],
                "frames": 1, "fps": 1, "loop": False,
            })
    rows.append({
        "file": "cfsquadicons/badge_strip_256x64.png",
        "category": "ui_runtime",
        "id": "cfsquadbadge_strip_256x64",
        "label": "Both squad badges side by side, 256x64, for a card legend or a help row",
        "size_px": [256, 64], "cell_px": [256, 64],
        "columns": 1, "rows": 1, "anchor_px": [0, 0],
        "frames": 1, "fps": 1, "loop": False,
    })
    own = {
        "set": "cf_squad_icons",
        "job": "art-cf-squads",
        "source_of_truth": "CFSpecialSquads.ids() returns special_forces and suicide_bomber. Nothing else is drawn.",
        "palette": {"soot": "#1a1714", "plate": "#24201c", "bone": "#e2dccb",
                    "muted": "#948f7e", "amber": "#c9a25a", "gold": "#d8b26a"},
        "alpha": "hard 0 or 255",
        "no_text": True,
        "sizes": {"icon": ICON_SIZES, "badge": BADGE_SIZES, "strip": [256, 64]},
        "files": [{"file": r["file"], "id": r["id"], "size_px": r["size_px"]} for r in rows],
    }
    with open(os.path.join(ART, "cfsquadicons_manifest.json"), "w") as f:
        json.dump(own, f, indent=2)
        f.write("\n")

    mpath = os.path.join(ROOT, "art", "manifest.json")
    mani = json.load(open(mpath))
    ids = {e.get("id") for e in mani["sheets"]}
    added = 0
    for r in rows:
        if r["id"] in ids:
            continue
        mani["sheets"].append(r)
        added += 1
    mani["summary"]["sheet_entries"] = len(mani["sheets"])
    mani["summary"]["by_category"]["ui_runtime"] = sum(
        1 for e in mani["sheets"] if e.get("category") == "ui_runtime")
    mani["summary"]["art_png_files"] += added
    mani["summary"]["all_png_files_incl_previews"] += added
    with open(mpath, "w") as f:
        json.dump(mani, f, indent=2)
        f.write("\n")
    print("manifest: added %d entries, sheet_entries %d, ui_runtime %d"
          % (added, mani["summary"]["sheet_entries"], mani["summary"]["by_category"]["ui_runtime"]))

    # ------------------------------------------------------------- previews
    font = None
    for p in ("assets/fonts/BarlowCondensed-Bold.ttf", "assets/fonts/BarlowCondensed-Regular.ttf"):
        fp = os.path.join(ROOT, p)
        if os.path.exists(fp):
            font = ImageFont.truetype(fp, 20)
            break
    panels = {"panel": (0x24, 0x20, 0x1C), "page": (0x1A, 0x17, 0x14), "light": (0x94, 0x8F, 0x7E)}

    for size in ICON_SIZES:
        w = 3 * (size + 24) + 24
        h = size + 56
        sheet = Image.new("RGB", (w, h), panels["panel"])
        for i, bg in enumerate(("page", "panel", "light")):
            cell = Image.new("RGB", (size + 24, size + 24), panels[bg])
            x = 24 + i * (size + 24)
            sheet.paste(cell, (x, 8))
            for j, kind in enumerate(ICONS):
                pass
        # two icons per cell pair: rebuild clean, one row per icon
        sheet = Image.new("RGB", (w, 2 * (size + 16) + 24), panels["panel"])
        for r, kind in enumerate(ICONS):
            for i, bg in enumerate(("page", "panel", "light")):
                cell = Image.new("RGB", (size + 16, size + 16), panels[bg])
                x = 24 + i * (size + 24)
                y = 16 + r * (size + 16)
                sheet.paste(cell, (x, y))
                icon = render(kind, size)
                sheet.paste(icon, (x + 8, y + 8), icon)
                if font is not None and i == 0:
                    pass
        sheet.save(os.path.join(PREV, "icons_%d_on_panels.png" % size), optimize=True)

    # card row mock: a squad card strip with the badge, name and a type line
    cw, ch = 640, 96
    card = Image.new("RGB", (cw * 2 + 36, ch + 32), (0x14, 0x12, 0x10))
    for i, kind in enumerate(ICONS):
        x = 12 + i * (cw + 12)
        d = ImageDraw.Draw(card)
        d.rectangle([x, 12, x + cw, 12 + ch], fill=PLATE, outline=SOOT)
        d.rectangle([x + 4, 20, x + 8, 20 + ch - 16], fill=AMBER)
        badge = render_badge(kind, 48)
        card.paste(badge, (x + 20, 12 + (ch - 48) // 2), badge)
        if font is not None:
            title = "SPECIAL FORCES" if kind == "special_forces" else "SUICIDE BOMBER"
            d.text((x + 84, 12 + 18), title, font=font, fill=BONE)
            d.text((x + 84, 12 + 48), "8 MEN  ·  ELITE  ·  NO LAUNCHER" if kind == "special_forces"
                   else "3 MEN  ·  VEST  ·  PISTOL ONLY", font=font, fill=MUTED)
    card.save(os.path.join(PREV, "squad_card_rows.png"), optimize=True)

    # badge sheet with the strip and every badge size
    bw = 8 + 3 * (64 + 12) + 8
    sheet = Image.new("RGB", (max(bw, 256 + 24), 64 + 48 + 64 + 40), panels["panel"])
    for i, kind in enumerate(ICONS):
        for j, size in enumerate(BADGE_SIZES):
            b = render_badge(kind, size)
            sheet.paste(b, (12 + j * 76, 12 + i * 76), b)
    sheet.paste(strip, (12, 12 + 2 * 76 - 12), strip)
    sheet.save(os.path.join(PREV, "badges_and_strip.png"), optimize=True)

    # 4x zoom of the 96 px icon, so the hard edges can be checked
    zoom = Image.new("RGB", (96 * 4 * 2 + 36, 96 * 4 + 24), panels["panel"])
    for i, kind in enumerate(ICONS):
        z = render(kind, 96).resize((96 * 4, 96 * 4), Image.NEAREST)
        zoom.paste(z, (12 + i * (96 * 4 + 12), 12), z)
    zoom.save(os.path.join(PREV, "icons_96_x4.png"), optimize=True)

    # --------------------------------------------------------------- checks
    for kind in ICONS:
        for size in ICON_SIZES + BADGE_SIZES:
            img = Image.open(os.path.join(ART, ("icon_%s_%d.png" if size in ICON_SIZES else "badge_%s_%d.png") % (kind, size))).convert("RGBA")
            assert img.size == (size, size), (kind, size)
            alphas = {p[3] for p in img.getdata()}
            assert alphas <= {0, 255}, (kind, size, sorted(alphas)[:6])
            corner = img.getpixel((0, 0))[3]
            assert corner == 0, (kind, size)
            solid = sum(1 for p in img.getdata() if p[3] == 255)
            print("%-15s %3d  solid %5d  alpha %s" % (kind, size, solid, sorted(alphas)))
    print("files: %d, total %d bytes" % (len(files), sum(files.values())))
    for k, v in sorted(files.items()):
        print("  %-46s %6d" % (k, v))


if __name__ == "__main__":
    main()
