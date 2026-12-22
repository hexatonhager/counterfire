# Counterfire squad marks

Two marks for the squad rows of the plan screen, drawn by our own tools.

| mark | what it shows |
| --- | --- |
| `special_forces` | helmet with the visor lifted above it, short blade beside it |
| `suicide_bomber` | figure with a strapped box of charge on its chest |

## Files

Each mark comes at 96, 48 and 32 canvas px: `special_forces_96.png`, `_48.png`,
`_32.png`, and the same for `suicide_bomber`. Six PNG, nothing else.

`cfsquadmarks_manifest.json` holds the ink count, the soft pixel count, the
thinnest run of ink and the device size for every file, plus the contrast of the
amber on the panel and on the background.

## Rules followed (same as the mode and gear sets)

- One 96 design grid. Every size is drawn from the same geometry at its own
  size, so the 32 files are real 32 masters and not shrinks of the 96.
- One flat amber `#e0a030`, tintable in code. No second colour.
- Alpha 0 or 255 only. No soft pixels, no dither.
- Smallest bar or ring is 2 px at 32. A pointed blade tip or the end of a
  chevron can be 1 px wide at its very end.
- Contrast: 8.47:1 on the panel `#0d0f0d`, 8.52:1 on the background `#0c0e0d`.

## Device size

Counterfire draws 1280 canvas px across a 720 wide phone, so 0.5625 device px
per canvas px: 96 = 54, 48 = 27, 32 = 18 device px. Read the 32 files at 1:1
with nearest filtering. Do not smooth them.

## Build

```
cd tools/art_cf_squad_marks
python3 gen_squad_marks.py
```

Needs ImageMagick `convert` and `montage`. The generator writes the six PNG, the
manifest and five sheets in `previews/`:

- `contact-sheet_squad_96_panel_background.png` (and 48, 32): every mark on both
  grounds at 1:1.
- `contact-sheet_squad_32_and_device.png`: the 32 master beside the same mark at
  the 18 px a 720 phone shows, lifted 4x so it can be seen.
- `contact-sheet_squad_1080_wide.png`: each size at the size a 1080 wide phone
  shows.

`tools/art_cf_squad_marks/squad_marks.py` reuses the 96 grid, the stroke floor
and the `Icon` class from `tools/art_cf_gear_icons/gear_icons.py`, which reuses
`tools/art_cf_mode_icons/mode_icons.py`. One grid for all three sets.

## Wiring

Put the row mark at the left of a squad row, 48 canvas px on tablets and 32 on
phones, tinted amber. Both marks read at 18 device px, so a phone row can use the
32 file. Art and tools only: no gameplay or scene file is touched by this branch.
