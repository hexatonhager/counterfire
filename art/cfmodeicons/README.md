# Counterfire mode, rule, role and placement-step icons

Eighteen marks in one set. Four modes, four rule marks, four squad role marks,
the deploy step, undo, and valid and blocked ground.

| name | what it means |
| --- | --- |
| `mode_skirmish` | Skirmish: a small contact between squads |
| `mode_grand` | Grand battle: the whole force attacks, all squads move |
| `mode_defense` | Defense: the player holds the ground |
| `mode_stealth` | Stealth: the squad moves unseen |
| `rule_obj_taken` | Rule: the squad took the objective this step |
| `rule_obj_lost` | Rule: the enemy took the objective |
| `rule_civ_lost` | Rule: civilians died in this step |
| `rule_alarm` | Rule: the enemy called the alarm |
| `role_rifleman` | A squad of line soldiers |
| `role_special` | A squad of special forces |
| `role_bomber` | A squad that carries a charge |
| `role_launcher` | A squad with a rocket launcher |
| `mode_attack` | Attack: the player pushes forward |
| `mode_firefight` | Firefight: both sides shoot, no ground changes hands |
| `mode_deploy` | Deploy: place the unit before Start |
| `action_undo` | Undo: take the last placement off again |
| `ground_valid` | Valid ground: the ground takes a placement |
| `ground_blocked` | Blocked ground: enemy ground, out of area or too close |

`mode_attack` and `mode_firefight` are the older marks that the attack and
firefight steps already use. The four mode marks in the brief are
`mode_skirmish`, `mode_grand`, `mode_defense` and `mode_stealth`.

## Files

Each mark comes at 96, 48 and 32: `mode_skirmish_96.png`,
`mode_skirmish_48.png`, `mode_skirmish_32.png`, and so on. Sizes: 54 files,
18 marks.

- `cfmodeicons_manifest.json` has every file, its use, the inked pixel count,
  the soft pixel count, the thinnest run and its phone size.
- `previews/contact-sheet_mode_96_panel_background.png`
- `previews/contact-sheet_mode_48_panel_background.png`
- `previews/contact-sheet_mode_32_panel_background.png`
- `previews/contact-sheet_mode_32_and_device.png` shows each 32 file at 1:1 and
  as an 18 px phone would show it, lifted 4x.
- `previews/contact-sheet_mode_1080_wide.png` shows every mark at the size a
  1080 wide phone draws it: 81, 40 and 27 device px, from the 96, 48 and 32
  files.

The tool that builds them is `tools/art_cf_mode_icons/`. Run
`python3 gen_mode_icons.py` from that folder. It needs ImageMagick `convert`
and `montage`, and it stops with a failure if any soft pixel is written.

## What the art is

- One flat amber, `#e0a030` (tintable). The white shape is the icon, so a code
  tint sets the colour in one step.
- Alpha is 0 or 255 only. No dither, no soft pixels. Soft pixel count is 0 in
  all 54 files at all three sizes.
- Every size is drawn from the same 96 design grid at its own size, so 48 and
  32 are real masters, not a shrink of the 96.
- Ring and bar lines are at least 2 px at 32. A pointed tip can end 1 px wide,
  which is what a point is.
- Contrast of `#e0a030` on the Counterfire panel `#0d0f0d` is 8.47:1, on the
  background `#0c0e0d` 8.52:1.

## Phone size

Counterfire draws 1280 canvas px across a 720 wide phone, so one canvas px is
0.5625 device px. At 1080 wide it is 0.84375 device px.

- 96 canvas px: 54 device px at 720, 81 at 1080. Large button mark.
- 48 canvas px: 27 device px at 720, 40 at 1080. Row and list mark.
- 32 canvas px: 18 device px at 720, 27 at 1080. Small map mark.

At 18 device px the disc marks read best, because the cut out glyph holds the
shape. The role marks are the thinnest of the set at that size, and they read
as squad chips rather than as detail.
