# Counterfire planning-screen gear marks

Nine marks for the gear rows of the plan screen: `scope_2x`, `scope_4x`,
`suppressor`, `ext_mag`, `grip`, `laser`, `stance_stand`, `stance_crouch`,
`stance_prone`.

Same rules as `art/cfmodeicons/`:

- one 96 design grid, each size drawn from the same geometry at its own size
- 96, 48 and 32 files, so 32 is a real 32 master and not a shrink
- one flat amber `#e0a030`, tintable at runtime
- alpha 0 or 255 only, no dither, zero soft pixels
- every bar and ring at least 2 px at 32 (a pointed tip of a diagonal can end at
  1 px, as in the mode set)

Files: `art/cfgearicons/<name>_<size>.png`, index and numbers in
`cfgearicons_manifest.json`.

Sheets in `previews/`:

- `contact-sheet_gear_96_panel_background.png`, `_48_`, `_32_` — every mark on
  the panel and background ground at 1:1
- `contact-sheet_gear_32_and_device.png` — 32 at 1:1 beside the same mark at the
  size the phone shows it, lifted 4x
- `contact-sheet_gear_1080_wide.png` — every mark at the size a 1080 wide phone
  shows it

Device scale is the same as the mode set: Counterfire draws 1280 canvas px
across a 720 wide phone, so 0.5625 per canvas px (18 px for a 32 mark).

Regenerate from `tools/art_cf_gear_icons/`: `python3 gen_gear_icons.py`.
It needs ImageMagick `convert` and `montage`. It fails on any soft pixel.

Mark meanings (also in the manifest, for the plan screen rows):

| Mark | Meaning |
|---|---|
| `scope_2x` | the low-power optic, magnifier with two dots |
| `scope_4x` | the high-power optic, magnifier with four dots |
| `suppressor` | ribbed can on the barrel, cuts the alarm range |
| `ext_mag` | magazine with a plus, more rounds before the reload |
| `grip` | vertical grip with a flared base under a rail |
| `laser` | box with a beam and a hot dot |
| `stance_stand`, `stance_crouch`, `stance_prone` | the three stances, rifle shown so they read at 32 |
