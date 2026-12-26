"""Review sheet for the CF phone picker man pips: 9.8 x 10.5 to 12 x 12 device px.

Draws each row at true device size on a phone landscape screen (2400 x 1080,
scale 1.50), plus a zoom of the pip row, and writes
art_review/cf_pips12/pips12_sheet.png.
"""
from PIL import Image, ImageDraw, ImageFont

ROOT = __file__.rsplit("/tools/", 1)[0]
CARD_BG = (11, 17, 22)
CARD_EDGE = (110, 107, 87)
CREAM = (126, 157, 166)      # CFTheme.COL_US, the effective man pip
WARN = (201, 162, 90)        # CFTheme.COL_WARN, a wounded man
DEAD = (56, 64, 69)          # a man who has left
PANEL = (18, 22, 26)
TEXT = (222, 226, 214)
DIM = (150, 156, 148)


def draw_row(d, x, y, pips, pip_w, pip_h, pitch, gap):
    """A 220 x 80 canvas card drawn at device size, pips set the way the code does."""
    s = 1.5
    w, h = 220 * s, 80 * s
    d.rectangle([x, y, x + w, y + h], fill=CARD_BG, outline=CARD_EDGE)
    d.rectangle([x, y, x + 6 * s, y + h], fill=WARN)             # selected stripe
    n = len(pips)
    row_w = n * pitch - gap
    px0 = w - 12 * s - row_w * s
    py = h - 13 * s
    for i, col in enumerate(pips):
        px = x + px0 + i * pitch * s
        d.rectangle([px, y + py, px + pip_w * s, y + py + pip_h * s], fill=col)
    return x + px0, y + py, row_w * s, max(pip_w, pip_h) * s


def main():
    W, H = 1080, 780
    img = Image.new("RGB", (W, H), PANEL)
    d = ImageDraw.Draw(img)
    ft = ImageFont.truetype(ROOT + "/assets/fonts/BarlowCondensed-Bold.ttf", 40)
    fb = ImageFont.truetype(ROOT + "/assets/fonts/BarlowCondensed-Bold.ttf", 30)
    fs = ImageFont.truetype(ROOT + "/assets/fonts/Barlow-Regular.ttf", 21)

    d.text((40, 28), "CF phone picker card, man pips", font=ft, fill=TEXT)
    d.text((40, 74), "2400 x 1080 landscape, scale 1.50. Everything here is true device pixels.",
           font=fs, fill=DIM)

    pips = [CREAM, CREAM, CREAM, CREAM, WARN, DEAD]
    rows = [
        ("BEFORE", 6.5, 7.0, 9.0, 2.5, "6.5 x 7 canvas = 9.8 x 10.5 device px"),
        ("AFTER", 8.0, 8.0, 9.5, 1.5, "8 x 8 canvas = 12 x 12 device px"),
    ]
    y = 130
    for tag, pw, ph, pitch, gap, size in rows:
        d.text((40, y + 4), tag, font=fb, fill=TEXT)
        d.text((136, y + 8), size, font=fs, fill=DIM)
        x0, py, row_w, pip_h = draw_row(d, 60, y + 44, pips, pw, ph, pitch, gap)
        d.text((60, y + 44 + 120 + 6), "card at true size, 330 x 120 device, 6 men",
               font=fs, fill=DIM)
        # zoom of the pip row itself
        z = 6
        left, top = int(x0) - 8, int(py) - 8
        right, bottom = int(x0 + row_w) + 8, int(py + pip_h) + 8
        crop = img.crop((left, top, right, bottom))
        crop = crop.resize((crop.width * z, crop.height * z), Image.NEAREST)
        zx, zy = 470, y + 44
        d.rectangle([zx, zy, zx + crop.width + 16, zy + crop.height + 16], fill=CARD_BG,
                    outline=CARD_EDGE)
        img.paste(crop, (zx + 8, zy + 8))
        d.text((zx, y + 44 + crop.height + 26), "6x zoom of the pip row", font=fs, fill=DIM)
        y += 250

    d.text((40, H - 74), "The pip is the only mark on this card a player must read: it now meets the 12 px floor.",
           font=fb, fill=TEXT)
    d.text((40, H - 34), "Nothing else on the card changed. Portrait is out of scope by buffy's call, CF is landscape only.",
           font=fs, fill=DIM)
    img.save(ROOT + "/art_review/cf_pips12/pips12_sheet.png")


main()
