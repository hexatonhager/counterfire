"""Build the Counterfire mode and placement-step icons into art/cfmodeicons/.

Run from tools/art_cf_mode_icons:  python3 gen_mode_icons.py
Needs ImageMagick `convert` and `montage`.

Seven marks at 96 and at 32. Both sizes come from one 96 design grid and each is
drawn at its own size, so the 32 files are real 32 masters with no soft pixels
and a 2 px stroke floor. Flat amber #e0a030, alpha 0 or 255, no dither.
"""
import json
import os
import subprocess
import tempfile

from mode_icons import AMBER, INFO, ORDER, build

SIZES = (96, 48, 32)
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfmodeicons")
PREV = os.path.join(OUT, "previews")
TMP = tempfile.mkdtemp(prefix="cfmodeicons_")

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
GROUNDS = (("panel", (0x0D, 0x0F, 0x0D)), ("background", (0x0C, 0x0E, 0x0D)))
# Counterfire draws 1280 canvas px across a 720 wide phone, so 0.5625 per px.
DEVICE = 0.5625


def run(args):
    r = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if r.returncode != 0:
        raise SystemExit("failed: %s\n%s" % (" ".join(args), r.stderr))


def hexcol(c):
    return "#%02x%02x%02x" % c


def lum(c):
    def f(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2])


def contrast(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def ink_stats(path):
    """Count inked pixels, soft pixels and the thinnest run of ink on a row."""
    out = subprocess.run(["convert", path, "txt:-"], stdout=subprocess.PIPE, text=True).stdout
    filled = 0
    alpha_soft = 0
    widths = []
    for line in out.splitlines()[1:]:
        head, rest = line.split(":", 1)
        if "(" not in rest:
            continue
        vals = rest.split("(")[1].split(")")[0].replace("%", "").split(",")
        a = int(vals[3]) if len(vals) > 3 else 255
        if a not in (0, 255):
            alpha_soft += 1
        if a > 0:
            filled += 1
    rows = subprocess.run(["convert", path, "-alpha", "extract", "txt:-"],
                          stdout=subprocess.PIPE, text=True).stdout
    grid = {}
    for line in rows.splitlines()[1:]:
        head, rest = line.split(":", 1)
        x, y = (int(v) for v in head.split(","))
        a = int(rest.split("(")[1].split(")")[0].replace("%", "").split(",")[0])
        grid[(x, y)] = 1 if a > 0 else 0
    for y in range(max(p[1] for p in grid) + 1):
        run_len = 0
        best = None
        for x in range(max(p[0] for p in grid) + 1):
            if grid.get((x, y)):
                run_len += 1
            elif run_len:
                best = run_len if best is None else min(best, run_len)
                run_len = 0
        if run_len:
            best = run_len if best is None else min(best, run_len)
        if best:
            widths.append(best)
    return filled, alpha_soft, (min(widths) if widths else 0)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    made = {}
    for name in ORDER:
        for S in SIZES:
            out = os.path.join(OUT, "%s_%d.png" % (name, S))
            build(name, S).save(out)
            made[(name, S)] = out

    contrast_out = {}
    for gname, gcol in GROUNDS:
        contrast_out[gname] = {"ground": hexcol(gcol),
                               "value": round(contrast(AMBER[:3], gcol), 2)}

    icons = []
    worst_soft = 0
    for name in ORDER:
        label, note = INFO[name]
        files = {}
        stats = {}
        for S in SIZES:
            filled, soft, thin = ink_stats(made[(name, S)])
            worst_soft = max(worst_soft, soft)
            files[str(S)] = "%s_%d.png" % (name, S)
            stats[str(S)] = {"inked_px": filled, "soft_px": soft,
                             "min_run_px": thin,
                             "device_px_at_0.5625": round(S * DEVICE, 1)}
        icons.append({"name": name, "label": label, "use": note,
                      "files": files, "stats": stats})

    manifest_path = os.path.join(OUT, "cfmodeicons_manifest.json")
    manifest = {
        "set": "Counterfire mode and placement-step icons",
        "colour": {"name": "amber", "hex": hexcol(AMBER[:3]), "tintable": True},
        "sizes": list(SIZES),
        "grid": 96,
        "notes": ("Both sizes are drawn from the one 96 design grid at their own "
                  "size, so 32 is a real 32 master and not a shrink. Flat fill, "
                  "alpha 0 or 255 only, no dither. Smallest part 2 px."),
        "stroke_floor_px": 2,
        "min_run_px": ("the thinnest run of ink on any row, both sizes. A "
                       "pointed tip of an arrow or a check can be 1 px wide at "
                       "its end; every bar and ring line is at least 2 px at 32."),
        "worst_soft_px": worst_soft,
        "device_scale": {"canvas": 1280, "phone_wide_px": 720, "per_canvas_px": DEVICE},
        "contrast": contrast_out,
        "icons": icons,
        "sheets": {
            "96": "previews/contact-sheet_mode_96_panel_background.png",
            "48": "previews/contact-sheet_mode_48_panel_background.png",
            "32": "previews/contact-sheet_mode_32_panel_background.png",
            "device": "previews/contact-sheet_mode_32_and_device.png",
            "device_1080": "previews/contact-sheet_mode_1080_wide.png",
        },
    }
    with open(manifest_path, "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    # Contact sheets: every mark once, panel and background, at 1:1.
    for S in SIZES:
        box = 96 + 2 * 12
        cells = []
        for name in ORDER:
            for gname, gcol in GROUNDS:
                cell = os.path.join(TMP, "c_%s_%s_%d.png" % (name, gname, S))
                run(["convert", "-size", "%dx%d" % (box, box + 40), "xc:" + hexcol(gcol),
                     "-gravity", "north", "-background", "none",
                     "(", made[(name, S)], "-gravity", "north", ")",
                     "-geometry", "+0+%d" % ((box - S) // 2), "-composite",
                     "-font", FONT, "-pointsize", "12", "-fill", hexcol(AMBER[:3]),
                     "-gravity", "south", "-annotate", "+0+18",
                     "%s\n%d px" % (name, S),
                     "-fill", "#948f7e", "-annotate", "+0+4", "%s %.2f:1" % (gname, contrast(AMBER[:3], gcol)),
                     cell])
                cells.append(cell)
        sheet = os.path.join(PREV, "contact-sheet_mode_%d_panel_background.png" % S)
        run(["montage"] + cells + ["-tile", "6x", "-geometry", "+4+4",
                                   "-background", "#0a0e14", sheet])

    # 32 at 1:1 beside the same mark as the phone shows it, lifted 4x so it shows.
    cells = []
    gcol = GROUNDS[0][1]
    for name in ORDER:
        dev = os.path.join(TMP, "dev_%s.png" % name)
        run(["convert", made[(name, 32)], "-filter", "point", "-resize", "18x18", dev])
        cell = os.path.join(TMP, "d_%s.png" % name)
        run(["convert", "-size", "260x150", "xc:" + hexcol(gcol),
             "-gravity", "north", "(", made[(name, 32)], "-gravity", "north", ")",
             "-geometry", "+0+14", "-composite",
             "-gravity", "northwest", "(", dev, "-filter", "point", "-resize", "72x72",
             "-gravity", "northwest", ")", "-geometry", "+170+22", "-composite",
             "-font", FONT, "-pointsize", "11", "-fill", hexcol(AMBER[:3]),
             "-gravity", "south", "-annotate", "+0+26", name,
             "-fill", "#948f7e", "-annotate", "+0+10",
             "32 px 1:1   |   18 px phone, shown 4x", cell])
        cells.append(cell)
    dev_sheet = os.path.join(PREV, "contact-sheet_mode_32_and_device.png")
    run(["montage"] + cells + ["-tile", "4x", "-geometry", "+4+4",
                               "-background", "#0a0e14", dev_sheet])

    # Every mark at the size a 1080 wide phone shows it, on the panel ground.
    W1080 = 1080.0 / 1280.0
    cells = []
    for name in ORDER:
        parts = []
        for S in SIZES:
            dev = max(1, int(round(S * W1080)))
            p = os.path.join(TMP, "w1080_%s_%d.png" % (name, S))
            run(["convert", made[(name, S)], "-filter", "point", "-resize", "%dx%d" % (dev, dev), p])
            parts.append((p, dev))
        cell = os.path.join(TMP, "w_%s.png" % name)
        args = ["convert", "-size", "300x230", "xc:" + hexcol(GROUNDS[0][1]),
                "-font", FONT, "-pointsize", "13", "-fill", hexcol(AMBER[:3]),
                "-gravity", "north", "-annotate", "+0+10", name]
        x = 22
        for (p, dev) in parts:
            args += ["-gravity", "northwest", "(", p, ")",
                     "-geometry", "+%d+%d" % (x, 130 - dev // 2), "-composite",
                     "-pointsize", "11", "-fill", "#948f7e",
                     "-gravity", "northwest", "-annotate", "+%d+185" % (x - 4), "%d" % dev]
            x += max(dev, 24) + 22
        run(args + [cell])
        cells.append(cell)
    wide_sheet = os.path.join(PREV, "contact-sheet_mode_1080_wide.png")
    run(["montage"] + cells + ["-tile", "6x", "-geometry", "+4+4",
                               "-background", "#0a0e14", wide_sheet])

    print("icons:", len(ORDER), "files:", len(made), "worst soft px:", worst_soft)
    if worst_soft:
        raise SystemExit("soft pixels found: %d" % worst_soft)


if __name__ == "__main__":
    main()
