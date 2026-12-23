"""End of mission card art for Counterfire, job art-cf-endcard.

The debrief screen opens when a mission ends. Today the block is drawn on a
plain plate with vector buttons. This set gives it a card: a nine slice panel
that fits any phone size, a result band in amber for a win and in red for a
loss, a rule, a reason well, a pay row and two buttons, plus a small shield mark
for each result.

No text on any shipped file. The result word, the reason and the pay number go
on top in game code.

Writes to art/cfendcard/:

    endcard_panel_9slice_384x384.png              40 px border
    endcard_band_win_9slice_640x96.png            28 px border, amber band
    endcard_band_fail_9slice_640x96.png           28 px border, red band
    endcard_rule_512x8.png                        hairline with amber tick, tiles in x
    endcard_reason_9slice_512x112.png             20 px border, inset well
    endcard_pay_9slice_448x64.png                 14 px border, pay row
    endcard_button_9slice_256x72.png              16 px border, primary
    endcard_button_hover_9slice_256x72.png
    endcard_button_secondary_9slice_256x72.png
    endcard_button_secondary_hover_9slice_256x72.png
    endcard_badge_win_128.png, _96, _64           shield mark
    endcard_badge_fail_128.png, _96, _64          cracked shield mark
    endcard_manifest.json

Previews go to docs/art-previews/cfendcard/.

Palette is the HUD set: soot #1a1714, plate #24201c, bone #e2dccb, muted
#948f7e, amber #c9a25a, gold #d8b26a, plus the fail red #a8452f and the
objective green #8aa37a.

Run from the repo root:
    PYTHONPATH=~/pylibs python3 tools/art_cf_endcard/gen_endcard.py
"""
import json
import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    sys.path.insert(0, os.path.join(os.path.expanduser("~"), "pylibs"))
    from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "cfendcard")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfendcard")

SOOT = (0x1A, 0x17, 0x14)
PLATE = (0x24, 0x20, 0x1C)
PLATE_HI = (0x2E, 0x29, 0x23)
WELL = (0x1D, 0x1A, 0x17)
BONE = (0xE2, 0xDC, 0xCB)
MUTED = (0x94, 0x8F, 0x7E)
AMBER = (0xC9, 0xA2, 0x5A)
GOLD = (0xD8, 0xB2, 0x6A)
RED = (0xA8, 0x45, 0x2F)
RED_DARK = (0x7A, 0x2E, 0x1F)
GREEN = (0x8A, 0xA3, 0x7A)

FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_REG = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def panel_sheet(w=384, h=384, edge=40):
    """Nine slice: soot edge, bone rim, plate fill, amber corner cuts."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=rgba(SOOT, 240))
    d.rectangle([1, 1, w - 2, h - 2], outline=rgba(BONE, 104), width=1)
    d.rectangle([3, 3, w - 4, h - 4], fill=rgba(PLATE, 228))
    d.rectangle([edge - 2, edge - 2, w - edge + 1, h - edge + 1], outline=(0x2A, 0x26, 0x20, 128), width=1)
    cut = 14
    for cx, cy, sx, sy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):
        d.line([(cx, cy + sy * cut), (cx + sx * cut, cy)], fill=rgba(AMBER, 200), width=3)
    # a soft dusting of specks, well inside the plate so the slice stays flat
    for i in range(90):
        x = 6 + (i * 97) % (w - 12)
        y = 6 + (i * 61) % (h - 12)
        inside = edge <= x <= w - edge - 1 and edge <= y <= h - edge - 1
        if inside:
            continue
        d.point((x, y), fill=rgba(BONE, 18))
    return img


def band_sheet(w, h, accent, edge=28):
    """Result band: soot edge, accent fill, gold hairline, darker left cap."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=rgba(SOOT, 240))
    d.rectangle([1, 1, w - 2, h - 2], fill=rgba(accent, 242))
    d.rectangle([1, 1, w - 2, h - 2], outline=rgba(GOLD if accent == AMBER else BONE, 190), width=1)
    d.line([(2, h - 3), (w - 3, h - 3)], fill=rgba(SOOT, 220), width=2)
    # the left cap reads as the band coming out of a taller plate
    d.rectangle([0, 0, edge // 3, h - 1], fill=rgba(SOOT, 120))
    # a hard shadow under the cap, one column, keeps it cut not faded
    d.line([(edge // 3 + 1, 2), (edge // 3 + 1, h - 3)], fill=rgba(SOOT, 90), width=1)
    return img


def rule_sheet(w=512, h=8):
    """Hairline with an amber tick, tiles in x without a seam."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.line([(0, h // 2), (w - 1, h // 2)], fill=rgba(BONE, 96), width=1)
    d.rectangle([0, h // 2 - 1, 63, h // 2 + 1], fill=rgba(AMBER, 210))
    d.rectangle([w - 8, h // 2 - 2, w - 1, h // 2 + 2], fill=rgba(AMBER, 210))
    return img


def reason_sheet(w=512, h=112, edge=20):
    """Inset well for the reason line, with a muted left bar."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=rgba(SOOT, 190))
    d.rectangle([2, 2, w - 3, h - 3], fill=rgba(WELL, 236))
    d.rectangle([2, 2, w - 3, h - 3], outline=(0x33, 0x2D, 0x26, 200), width=1)
    d.rectangle([6, 8, 9, h - 9], fill=rgba(MUTED, 220))
    return img


def pay_sheet(w=448, h=64, edge=14):
    """Pay row plate with an amber tick at the left."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=rgba(SOOT, 200))
    d.rectangle([1, 1, w - 2, h - 2], fill=rgba(PLATE_HI, 235))
    d.rectangle([1, 1, w - 2, h - 2], outline=rgba(BONE, 70), width=1)
    d.rectangle([4, 6, 7, h - 7], fill=rgba(AMBER, 230))
    return img


def button_sheet(w=256, h=72, edge=16, primary=True, hover=False):
    """Nine slice button. Primary wears amber, secondary wears muted bone."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    line = AMBER if primary else MUTED
    fill = (0x38, 0x30, 0x27) if primary else PLATE
    if hover:
        fill = (0x46, 0x3B, 0x2D) if primary else (0x2E, 0x29, 0x23)
        line = GOLD if primary else BONE
    d.rectangle([0, 0, w - 1, h - 1], fill=rgba(SOOT, 220))
    d.rectangle([1, 1, w - 2, h - 2], fill=rgba(fill, 244))
    d.rectangle([1, 1, w - 2, h - 2], outline=rgba(line, 230), width=2)
    # the cut corner on the right, the same slash as the menus
    cut = 12
    d.line([(w - 1 - cut, 1), (w - 2, 1 + cut)], fill=rgba(SOOT, 240), width=3)
    if primary:
        d.line([(6, h - 5), (w - 7, h - 5)], fill=rgba(SOOT, 120), width=1)
    return img


def badge(size, won):
    """Sharp shield mark. Win wears amber and gold, fail wears red and cracks."""
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    body = AMBER if won else RED
    rim = GOLD if won else RED_DARK
    # shield: flat top, straight sides, pointed base, no curve so the pixels stay hard
    top, side, tip = 28, 40, 232
    pts = [(side, top), (256 - side, top), (256 - side, 150), (128, tip), (side, 150)]
    d.polygon(pts, fill=rgba(body, 255))
    d.line(pts + [pts[0]], fill=rgba(rim, 255), width=8, joint="curve")
    # inner cut, so the mark reads as a plate not a blob
    inner = [(side + 18, top + 20), (256 - side - 18, top + 20),
             (256 - side - 18, 145), (128, tip - 32), (side + 18, 145)]
    d.polygon(inner, fill=rgba(SOOT, 220))
    if won:
        # a solid chevron up, the same shape the HUD uses for a held objective
        d.polygon([(128, 78), (176, 150), (152, 150), (128, 112), (104, 150), (80, 150)],
                  fill=rgba(GOLD, 255))
        d.rectangle([112, 158, 144, 170], fill=rgba(GOLD, 255))
    else:
        # a broken bar and a crack through the plate
        d.rectangle([84, 96, 118, 108], fill=rgba(BONE, 210))
        d.rectangle([138, 96, 172, 108], fill=rgba(BONE, 150))
        d.line([(132, 60), (120, 116), (146, 150), (130, 196)], fill=rgba(SOOT, 255), width=10)
    small = img.resize((size, size), Image.NEAREST)
    return small


def preview(files):
    """A debrief mock at 1280 by 720, text drawn here only."""
    W, H = 1280, 720
    img = Image.new("RGB", (W, H), (0x0B, 0x0C, 0x0E))
    panel = Image.open(os.path.join(ART, files["panel"])).convert("RGBA")
    # nine slice stretch by hand: corners kept, edges and centre repeated
    pw, ph, e = 680, 560, 40
    sheet = panel
    canvas = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    canvas.paste(sheet.crop((0, 0, e, e)), (0, 0))
    canvas.paste(sheet.crop((sheet.width - e, 0, sheet.width, e)), (pw - e, 0))
    canvas.paste(sheet.crop((0, sheet.height - e, e, sheet.height)), (0, ph - e))
    canvas.paste(sheet.crop((sheet.width - e, sheet.height - e, sheet.width, sheet.height)), (pw - e, ph - e))
    for x in range(e, pw - e, max(1, sheet.width - 2 * e)):
        canvas.paste(sheet.crop((e, 0, sheet.width - e, e)), (x, 0))
        canvas.paste(sheet.crop((e, sheet.height - e, sheet.width - e, sheet.height)), (x, ph - e))
    for y in range(e, ph - e, max(1, sheet.height - 2 * e)):
        canvas.paste(sheet.crop((0, e, e, sheet.height - e)), (0, y))
        canvas.paste(sheet.crop((sheet.width - e, e, sheet.width, sheet.height - e)), (pw - e, y))
    for x in range(e, pw - e, max(1, sheet.width - 2 * e)):
        for y in range(e, ph - e, max(1, sheet.height - 2 * e)):
            canvas.paste(sheet.crop((e, e, sheet.width - e, sheet.height - e)), (x, y))
    ox, oy = (W - pw) // 2, (H - ph) // 2
    img.paste(canvas, (ox, oy), canvas)

    band = Image.open(os.path.join(ART, files["band"])).convert("RGBA").resize((pw - 80, 76), Image.NEAREST)
    img.paste(band, (ox + 40, oy + 28), band)
    rule = Image.open(os.path.join(ART, files["rule"])).convert("RGBA").resize((pw - 96, 8), Image.NEAREST)
    img.paste(rule, (ox + 48, oy + 128), rule)
    well = Image.open(os.path.join(ART, files["reason"])).convert("RGBA")
    well = well.crop((0, 0, well.width, well.height)).resize((pw - 96, 96), Image.NEAREST)
    img.paste(well, (ox + 48, oy + 250), well)
    pay = Image.open(os.path.join(ART, files["pay"])).convert("RGBA").resize((pw - 220, 60), Image.NEAREST)
    img.paste(pay, (ox + 48, oy + 372), pay)
    b1 = Image.open(os.path.join(ART, files["button"])).convert("RGBA")
    b2 = Image.open(os.path.join(ART, files["secondary"])).convert("RGBA")
    img.paste(b1, (ox + 48, oy + 462), b1)
    img.paste(b2, (ox + 48 + 272, oy + 462), b2)
    mark = Image.open(os.path.join(ART, files["badge"])).convert("RGBA").resize((64, 64), Image.NEAREST)
    img.paste(mark, (ox + pw - 108, oy + 34), mark)

    d = ImageDraw.Draw(img)
    fb = ImageFont.truetype(FONT_BOLD, 40)
    fs = ImageFont.truetype(FONT_BOLD, 22)
    fr = ImageFont.truetype(FONT_REG, 20)
    d.text((ox + 84, oy + 40), "SUCCESS", font=fb, fill=(0x1A, 0x17, 0x14))
    d.text((ox + 84, oy + 146), "MISSION", font=fs, fill=(0xC9, 0xA2, 0x5A))
    d.text((ox + 84, oy + 174), "THE RELAY", font=fb, fill=(0xE2, 0xDC, 0xCB))
    d.text((ox + 84, oy + 214), "MARSHALL COLUMN", font=fr, fill=(0x94, 0x8F, 0x7E))
    d.text((ox + 84, oy + 268), "The column broke before the relay fell. Pad held.",
           font=fr, fill=(0xE2, 0xDC, 0xCB))
    d.text((ox + 84, oy + 386), "PAY", font=fs, fill=(0xC9, 0xA2, 0x5A))
    d.text((ox + 178, oy + 384), "12 400", font=fb, fill=(0xE2, 0xDC, 0xCB))
    d.text((ox + 300, oy + 392), "MISSION TIME 14:22", font=fr, fill=(0x94, 0x8F, 0x7E))
    d.text((ox + 48 + 74, oy + 486), "CONTINUE", font=fs, fill=(0xE2, 0xDC, 0xCB))
    d.text((ox + 48 + 272 + 82, oy + 486), "BACK", font=fs, fill=(0x94, 0x8F, 0x7E))
    img.save(os.path.join(PREV, "debrief_mock_1280x720.png"), optimize=True)

    # parts sheet: the bands, rule, well, buttons and marks on one plate
    sheet_w, sheet_h = 1100, 560
    parts = Image.new("RGB", (sheet_w, sheet_h), (0x0B, 0x0C, 0x0E))
    y = 20
    for name in (files["band"], files["band_fail"]):
        im = Image.open(os.path.join(ART, name)).convert("RGBA").resize((900, 76), Image.NEAREST)
        parts.paste(im, (30, y), im)
        y += 92
    rule = Image.open(os.path.join(ART, files["rule"])).convert("RGBA").resize((900, 8), Image.NEAREST)
    parts.paste(rule, (30, y), rule)
    y += 28
    well = Image.open(os.path.join(ART, files["reason"])).convert("RGBA").resize((900, 88), Image.NEAREST)
    parts.paste(well, (30, y), well)
    y += 104
    pay = Image.open(os.path.join(ART, files["pay"])).convert("RGBA").resize((560, 60), Image.NEAREST)
    parts.paste(pay, (30, y), pay)
    y += 78
    for i, name in enumerate((files["button"], files["button_hover"], files["secondary"], files["secondary_hover"])):
        im = Image.open(os.path.join(ART, name)).convert("RGBA")
        parts.paste(im, (30 + i * 268, y), im)
        glue = 0
    y += 88
    for i, (name, size) in enumerate(((files["badge"], 128), (files["badge_fail"], 128))):
        im = Image.open(os.path.join(ART, name)).convert("RGBA")
        parts.paste(im, (30 + i * 200, y), im)
        for j, s in enumerate((64, 48)):
            small = im.resize((s, s), Image.NEAREST)
            parts.paste(small, (30 + i * 200 + 150 + j * 60, y + 30), small)
    parts.save(os.path.join(PREV, "parts_sheet.png"), optimize=True)


def main():
    os.makedirs(ART, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    names = {}
    out = {}
    made = {}
    made["panel"] = ("endcard_panel_9slice_384x384.png", panel_sheet(), 384, 384, 40)
    made["band"] = ("endcard_band_win_9slice_640x96.png", band_sheet(640, 96, AMBER), 640, 96, 28)
    made["band_fail"] = ("endcard_band_fail_9slice_640x96.png", band_sheet(640, 96, RED), 640, 96, 28)
    made["rule"] = ("endcard_rule_512x8.png", rule_sheet(), 512, 8, None)
    made["reason"] = ("endcard_reason_9slice_512x112.png", reason_sheet(), 512, 112, 20)
    made["pay"] = ("endcard_pay_9slice_448x64.png", pay_sheet(), 448, 64, 14)
    made["button"] = ("endcard_button_9slice_256x72.png", button_sheet(primary=True), 256, 72, 16)
    made["button_hover"] = ("endcard_button_hover_9slice_256x72.png", button_sheet(primary=True, hover=True), 256, 72, 16)
    made["secondary"] = ("endcard_button_secondary_9slice_256x72.png", button_sheet(primary=False), 256, 72, 16)
    made["secondary_hover"] = ("endcard_button_secondary_hover_9slice_256x72.png",
                               button_sheet(primary=False, hover=True), 256, 72, 16)
    for key, (fname, im, w, h, m) in made.items():
        im.save(os.path.join(ART, fname), optimize=True)
        names[key] = fname
        out[fname] = (w, h, m)
    for won, key in ((True, "badge"), (False, "badge_fail")):
        for size in (128, 96, 64):
            fname = "endcard_badge_%s_%d.png" % ("win" if won else "fail", size)
            badge(size, won).save(os.path.join(ART, fname), optimize=True)
            names[key] = fname
            out[fname] = (size, size, None)

    files = []
    for fname, (w, h, m) in out.items():
        row = dict(path="art/cfendcard/" + fname, w=w, h=h,
                   kind="9slice" if m else "sheet", no_text=True)
        if m:
            row["margin"] = m
        files.append(row)
    manifest = dict(set="cf_endcard", palette=dict(
        soot="#1a1714", plate="#24201c", bone="#e2dccb", muted="#948f7e",
        amber="#c9a25a", gold="#d8b26a", red="#a8452f", objective_green="#8aa37a"),
        no_text=True, layouts=["1280x720", "1080x608"], files=files)
    with open(os.path.join(ART, "endcard_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    preview(names)
    for fname in sorted(out):
        print("  %-46s %7d  %dx%d%s" % (fname, os.path.getsize(os.path.join(ART, fname)),
                                        out[fname][0], out[fname][1],
                                        " margin %d" % out[fname][2] if out[fname][2] else ""))
    print("previews: %d" % len([f for f in os.listdir(PREV) if f.endswith(".png")]))


if __name__ == "__main__":
    main()
