# Counterfire mode and placement-step icons

Seven marks for the new Counterfire modes and the deploy step, in one set.

| name | what it means |
| --- | --- |
| `mode_attack` | Attack: the player pushes forward |
| `mode_defense` | Defense: the player holds the ground |
| `mode_firefight` | Firefight: both sides shoot, no ground changes hands |
| `mode_deploy` | Deploy: place the unit before Start |
| `action_undo` | Undo: take the last placement off again |
| `ground_blocked` | Blocked ground: enemy ground, out of area or too close |
| `ground_valid` | Valid ground: the ground takes a placement |

## Files

Each mark comes at 96 and at 32: `mode_attack_96.png`, `mode_attack_32.png`,
and so on. Sizes: 14 files, 7 marks.

- `cfmodeicons_manifest.json` has every file, its use, the inked pixel count,
  the soft pixel count, the thinnest run and its phone size.
- `previews/contact-sheet_mode_96_panel_background.png`
- `previews/contact-sheet_mode_32_panel_background.png`
- `previews/contact-sheet_mode_32_and_device.png` shows each 32 file at 1:1 and
  as an 18 px phone would show it, lifted 4x.

The tool that builds them is `tools/art_cf_mode_icons/`.

## What the art is

- One flat amber, `#e0a030` (tintable). The white shape is the icon, so a code
  tint sets the colour in one step.
- Alpha is 0 or 255 only. No dither, no soft pixels. The worst soft pixel count
  in both sizes is 0.
- Both sizes are drawn from the same 96 design grid, each at its own size. The
  32 files are real 32 masters, not a shrink of the 96. The smallest bar or ring
  line at 32 is 2 px. A pointed tip can end 1 px wide, which is what a point is.
- Contrast of `#e0a030` on the Counterfire panel `#0d0f0d` is 8.47:1, on the
  background `#0c0e0d` 8.52:1.

## Phone size

Counterfire draws 1280 canvas px across a 720 wide phone, so one canvas px is
0.5625 device px:

- 96 canvas px comes out at 54 device px, about a large button mark.
- 32 canvas px comes out at 18 device px, about a small map mark.

At 18 device px the blocked and valid ground marks read best, because they are a
solid box with the mark cut out. The four mode marks and undo still read, and
the cut out mark holds the shape at that size.
