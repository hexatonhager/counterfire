import json, os, struct, zlib, hashlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "art", "debrief")


def dims(path):
    with open(path, "rb") as f:
        head = f.read(24)
    return struct.unpack(">II", head[16:24])


def alpha_set(path):
    """Report the alpha values present, so the 0/255 rule can be checked."""
    data = open(path, "rb").read()
    w, h = dims(path)
    i, idat = 8, b""
    while i < len(data):
        ln = struct.unpack(">I", data[i:i + 4])[0]
        typ = data[i + 4:i + 8]
        if typ == b"IDAT":
            idat += data[i + 8:i + 8 + ln]
        i += 12 + ln
    raw = zlib.decompress(idat)
    stride = w * 4 + 1
    seen = set()
    for y in range(h):
        row = raw[y * stride + 1:(y + 1) * stride]
        seen |= set(row[3::4])
    return sorted(seen)


MAN = {
    "set": "counterfire debrief",
    "version": 1,
    "order_ref": "room msg 819 slot 1",
    "author": "artist",
    "alpha_rule": "0 or 255 only, no partial alpha",
    "colour_meaning": {
        "amber #e0a030": "a win, a reward, a gold rank",
        "red #c23b2e": "a loss or failure",
        "bronze #b06a3a": "rank 1",
        "silver #c8d2dc": "rank 2",
        "gold #e0a030": "rank 3",
        "platinum #8fb8c3": "rank 4",
        "elite #e04a3a": "rank 5",
        "bone #e8ece6": "a stat, neutral information",
        "dark #14160f": "the panel field"
    },
    "banners": {
        "anchor": "left medallion at 22% of the width, vertical centre",
        "text_space": "clear from 42% of the width to the right inner edge",
        "files": {
            "victory": {"512": "banner_victory_512x256.png", "256": "banner_victory_256x128.png"},
            "defeat": {"512": "banner_defeat_512x256.png", "256": "banner_defeat_256x128.png"}
        }
    },
    "ranks": {
        "order": ["bronze", "silver", "gold", "platinum", "elite"],
        "shapes": {
            "bronze": "shield, 1 chevron",
            "silver": "shield, 2 chevrons",
            "gold": "shield, 3 chevrons",
            "platinum": "shield, 3 chevrons and a star",
            "elite": "shield, 3 chevrons, a star and two side bars"
        },
        "sizes": [256, 96, 48]
    },
    "stats": {
        "order": ["kills", "accuracy", "objectives", "time"],
        "shapes": {
            "kills": "tally bars with a slash",
            "accuracy": "crosshair ring with four ticks and a centre dot",
            "objectives": "flag on a pole",
            "time": "stopwatch"
        },
        "sizes": [96, 48]
    },
    "previews": [
        "previews/banners_on_light.png", "previews/banners_on_dark.png",
        "previews/ranks_on_light.png", "previews/ranks_on_dark.png",
        "previews/stats_on_light.png", "previews/stats_on_dark.png"
    ],
    "tool": "tools/art_cf_debrief/gen_debrief.py",
    "files": []
}

for name in sorted(os.listdir(OUT)):
    if not name.endswith(".png"):
        continue
    p = os.path.join(OUT, name)
    w, h = dims(p)
    MAN["files"].append({
        "path": "art/debrief/" + name,
        "w": w, "h": h,
        "alpha_values": alpha_set(p),
        "md5": hashlib.md5(open(p, "rb").read()).hexdigest()
    })

with open(os.path.join(OUT, "debrief_manifest.json"), "w") as f:
    json.dump(MAN, f, indent=2)
    f.write("\n")
print("files", len(MAN["files"]))
for e in MAN["files"]:
    if e["alpha_values"] != [0, 255]:
        print("ALPHA WARN", e["path"], e["alpha_values"])
