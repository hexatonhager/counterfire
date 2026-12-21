# Counterfire attachment slot icons

Six weapon attachment slot icons at 96 px and 48 px, plus two 32 px state pips
per slot.

| slot | files |
|---|---|
| muzzle | muzzle_96.png, muzzle_48.png |
| magazine | magazine_96.png, magazine_48.png |
| optic | optic_96.png, optic_48.png |
| underbarrel | underbarrel_96.png, underbarrel_48.png |
| stock | stock_96.png, stock_48.png |
| side rail | side_rail_96.png, side_rail_48.png |

Pips: `pip_<slot>_worn_32.png` is a filled plate with a cracked corner and a
hole. `pip_<slot>_empty_32.png` is a hollow plate. Both are named per slot so
a HUD row can address each one. The design is the same for every slot; pass
the slot name in the path.

- Design units 96. The 48 px file is drawn again from the same numbers, not
  scaled. Alpha is 0 or 255 only.
- One colour, bone #e8ece6, with transparent cuts, so the game can tint them
  to the HUD state. No text is baked in.
- Shapes: brake with ports, ribbed box magazine, scope with turret and mounts,
  rail with foregrip, shoulder stock, toothed rail strip.
- contact-sheet.png shows dark HUD ground and a light ground for contrast.
- cfattach_manifest.json lists every file.

Regenerate: `python3 tools/art_cf_attach/gen_attach.py` from the repo root.
