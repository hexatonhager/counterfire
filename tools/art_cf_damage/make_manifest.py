import json, os, struct, zlib, hashlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "art", "damage")


def dims(p):
    return struct.unpack(">II", open(p, "rb").read(24)[16:24])


def alpha_set(path):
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
        seen |= set(raw[y * stride + 4:(y + 1) * stride:4])
    return sorted(seen)


MAN = {
    "set": "counterfire damage feedback",
    "version": 1,
    "order_ref": "room msg 819 slot 2",
    "author": "artist",
    "alpha_rule": "0 or 255 only, no partial alpha and no soft glow",
    "colors": {
        "damage red #c23b2e": "incoming damage",
        "bone #f2f4ee": "the hot line at the inner edge of a band, and the hit marker",
        "dark #0c0e0d": "keyline that keeps the band readable on a bright sky"
    },
    "arcs": {
        "meaning": {"front": "damage from the top of the screen", "back": "damage from the bottom",
                    "left": "damage from the left", "right": "damage from the right"},
        "sizes": [512, 256],
        "anchor": "outer edge of the band is 22 px in from the screen edge at its apex, at 512 px",
        "band": "47 px thick: 4 px dark keyline, 34 px red, 6 px bone hot line, 3 px dark keyline",
        "angle": "60 degrees of arc, so the four arcs leave a clear gap at each corner",
        "files": {"front": ["arc_front_512.png", "arc_front_256.png"],
                  "back": ["arc_back_512.png", "arc_back_256.png"],
                  "left": ["arc_left_512.png", "arc_left_256.png"],
                  "right": ["arc_right_512.png", "arc_right_256.png"]}
    },
    "low_health_frame": {
        "file": "low_health_frame_1080x2400.png",
        "use": "stretch or 9-slice to the screen; flat bands only, no glow",
        "bands": "0-8 px dark, 8-30 px red, 30-36 px dark, bone corner braces 150 px long inside"
    },
    "hitmarker": {
        "files": ["hitmarker_64.png", "hitmarker_32.png"],
        "use": "centre at the crosshair; the middle is clear, four ticks with a dark rim",
        "anchor": "image centre"
    },
    "previews": [
        "previews/arcs_on_sky_512.png", "previews/arcs_on_dark_512.png",
        "previews/arcs_with_hud_1220x686.png",
        "previews/low_health_frame_on_sky.png", "previews/low_health_frame_on_dark.png"
    ],
    "tool": "tools/art_cf_damage/gen_damage.py",
    "files": []
}

for name in sorted(os.listdir(OUT)):
    if not name.endswith(".png"):
        continue
    p = os.path.join(OUT, name)
    w, h = dims(p)
    MAN["files"].append({"path": "art/damage/" + name, "w": w, "h": h,
                         "alpha_values": alpha_set(p),
                         "md5": hashlib.md5(open(p, "rb").read()).hexdigest()})

with open(os.path.join(OUT, "damage_manifest.json"), "w") as f:
    json.dump(MAN, f, indent=2)
    f.write("\n")
print("files", len(MAN["files"]))
for e in MAN["files"]:
    if e["alpha_values"] != [0, 255]:
        print("ALPHA WARN", e["path"], e["alpha_values"])
