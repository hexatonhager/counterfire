"""Write the six Counterfire attachment slot icons, their pips, and a contact sheet."""
import json
import os
import subprocess

from attach import SLOTS, draw_slot, draw_pip

OUT = "art/cfatt"
SIZES = [96, 48]

os.makedirs(OUT, exist_ok=True)
os.makedirs("tmpsheet", exist_ok=True)
for slot in SLOTS:
    for s in SIZES:
        draw_slot(slot, s).save(os.path.join(OUT, "%s_%d.png" % (slot, s)))
    for state in ("worn", "empty"):
        draw_pip(state, 32).save(os.path.join(OUT, "pip_%s_%s_32.png" % (slot, state)))

# contact sheet: dark ground (HUD) plus a light ground strip for contrast check
GROUNDS = [("dark", (0x0C, 0x0E, 0x0D)), ("light", (0xD8, 0xDB, 0xE0))]
sheets = []
for gname, gcol in GROUNDS:
    files = []
    for slot in SLOTS:
        for s in SIZES:
            src = os.path.join(OUT, "%s_%d.png" % (slot, s))
            dst = "tmpsheet/cfatt_%s_%s_%d.png" % (gname, slot, s)
            subprocess.run(["convert", src, "-background", "rgb(%d,%d,%d)" % gcol,
                            "-gravity", "center", "-extent", "112x112", dst], check=True)
            files.append(dst)
    for slot in SLOTS:
        for state in ("worn", "empty"):
            src = os.path.join(OUT, "pip_%s_%s_32.png" % (slot, state))
            dst = "tmpsheet/cfatt_%s_pip_%s_%s.png" % (gname, slot, state)
            subprocess.run(["convert", src, "-background", "rgb(%d,%d,%d)" % gcol,
                            "-gravity", "center", "-extent", "112x112", dst], check=True)
            files.append(dst)
    out = "tmpsheet/cfatt_sheet_%s.png" % gname
    subprocess.run(["montage"] + files + ["-tile", "6x4", "-geometry", "+2+2",
                                          "-background", "rgb(%d,%d,%d)" % gcol, out], check=True)
    sheets.append(out)

subprocess.run(["convert"] + sheets + ["-append", "-bordercolor", "rgb(20,27,35)",
                                        "-border", "4", os.path.join(OUT, "contact-sheet.png")], check=True)

manifest = {
    "set": "cf_attachment_slots",
    "design_units": 96,
    "sizes": SIZES,
    "colour": "single bone #e8ece6, tint in game",
    "ground": "transparent",
    "slots": [
        {"slot": s,
         "files": ["art/cfatt/%s_%d.png" % (s, sz) for sz in SIZES],
         "pips": {"worn": "art/cfatt/pip_%s_worn_32.png" % s,
                  "empty": "art/cfatt/pip_%s_empty_32.png" % s}}
        for s in SLOTS
    ],
    "pip_note": "32 px pips: worn is a filled plate with a cracked corner and a hole, empty is a hollow plate. Named per slot so a HUD row can address each one.",
}
with open(os.path.join(OUT, "cfattach_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")

print("wrote", len(SLOTS) * (len(SIZES) + 2) + 1, "png")
