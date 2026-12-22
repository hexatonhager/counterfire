# Art: Counterfire squad roster marks for the map

Order: room msg 1254, JOB 1 (art-cf-squad-marks). Branch
`freebuff/art-cf-squad-marks`. Art and tools only: no gameplay, sim, scene or
manifest file is touched by this branch.

Two squad marks for the roster and the map, at 48, 32 and 16, each size drawn
on its own grid, plus the bomber's spent state.

This set is the terrain set. It is a separate delivery from the amber
plan-screen pair in `art/cfsquadmarks/` (commit 5f50eeb, 96/48/32, one flat
amber `#e0a030` on the dark panel). The amber pair stays as it is for the plan
screen. This set is built to sit on the ground tiles and carries two inks per
file.

## The marks

- `special_forces`: two rank chevrons pointing up, stacked, nothing else in
  the shape. Rank chevrons read as elite at every size and the open V is a
  shape no other unit mark uses.
- `suicide_bomber`: a charge pack, a plain block with a fuse and a spark clear
  above it. The fuse rises to the right at about 40 degrees and the spark is a
  small disc separate from the fuse tip, so the pack reads as a charge and not
  as a crate.
- `suicide_bomber_spent`: the same pack after the blast. The fuse and spark
  are gone, a step is cut out of the top right of the block where the fuse
  was, and a bite is taken out of the bottom left. The body turns dark red and
  the keyline turns light, the same pair swap as the civilian lost mark. So the
  spent mark changes its shape, its size and its ink, not only its colour.

## Two inks, and why

The ground is sand `#c4ad85` or asphalt `#3c403e`. No single tone clears 4.5:1
on both, so each file carries a body and a keyline, and the keyline always sits
between the body and the ground. The check in the tool confirms no body pixel
touches the ground.

| state | body | keyline | body on sand | body on asphalt | keyline on sand | keyline on asphalt |
| --- | --- | --- | --- | --- | --- | --- |
| special_forces | #e8f0f6 | #14181a | 1.89 | **9.14** | **8.22** | 1.70 |
| suicide_bomber | #ffd54f | #14181a | 1.54 | **7.46** | **8.22** | 1.70 |
| suicide_bomber_spent | #7a1a13 | #f4f7f9 | **4.87** | 1.01 | 2.02 | **9.78** |

Bold is 4.5:1 or more. So on sand each live mark is carried by its dark
keyline, and on asphalt by its light body. The spent mark turns the pair
round: a dark red body carried by sand, a light keyline carried by asphalt.

The keyline is 2 px at 48 and 32, and 1 px at 16.

## Files

Nine PNG in `art/cfsquadmarks_terrain/`, alpha 0 or 255 only, two inks plus
clear, no dither, no soft pixels.

| state | 48 | 32 | 16 |
| --- | --- | --- | --- |
| special_forces | special_forces_48.png | special_forces_32.png | special_forces_16.png |
| suicide_bomber | suicide_bomber_48.png | suicide_bomber_32.png | suicide_bomber_16.png |
| suicide_bomber_spent | suicide_bomber_spent_48.png | suicide_bomber_spent_32.png | suicide_bomber_spent_16.png |

| state | size | ink box | body px | keyline px | margin |
| --- | --- | --- | --- | --- | --- |
| special_forces | 48 | 34x32 | 5.5 | 2 | 3 or more |
| special_forces | 32 | 24x22 | 3.7 | 2 | 2 or more |
| special_forces | 16 | 12x11 | 2 | 1 | 2 |
| suicide_bomber | 48 | 31x39 | block 24 wide | 2 | 2 or more |
| suicide_bomber | 32 | 22x27 | block 16 wide | 2 | 2 or more |
| suicide_bomber | 16 | 11x14 | block 8 wide | 1 | 1 or more |
| suicide_bomber_spent | 48 | 28x24 | block 24 wide | 2 | 2 or more |
| suicide_bomber_spent | 32 | 20x17 | block 16 wide | 2 | 2 or more |
| suicide_bomber_spent | 16 | 10x9 | block 8 wide | 1 | 2 or more |

The 16 files are chunky masters drawn on their own 16 grid, not downscales.
At the Counterfire phone scale (1280 canvas across 720 device px, 0.5625
device px per canvas px) 48 = 27, 32 = 18 and 16 = 9 device px. Use the 32
file for phone roster rows and the 16 file only where 9 device px is enough.

`art/cfsquadmarks_terrain/cfsquadmarks_terrain_manifest.json` holds the ink
box, offset, stroke and contrast for every file.

## Unique against every Counterfire unit mark

Compared against `art/ui/icons/unit_icons.png` (5x6, 64 px cells), read from the
committed file, and against `art/ui/icons/minimap_markers.png` (4x4, 24 px
cells).

Infantry and team glyphs in `unit_icons`:

| key | what its glyph is | how the special forces chevrons differ |
| --- | --- | --- |
| rifle_squad | horizontal rifle over two figures | no weapon, no figure, no horizontal stroke |
| mg_team | rifle on a bipod with a wide diagonal band | no diagonal band, no weapon, two open V's instead |
| rpg_team | tube with a diagonal rocket | no tube, no 45 degree diagonal, no filled mass at the right |
| sniper_team | one long diagonal stripe with a rifle | no diagonal stripe, no rifle |
| sf_team | one diagonal bolt with two dots at the foot | no diagonal, no dots, no bolt, two chevrons stacked |
| mortar_team | diagonal band with a baseplate | no diagonal band, no base, no circle |
| at_team | diagonal band with a launcher | no diagonal band, no launcher block |
| medic_team | cross with angled arms | no cross, no star of arms |
| engineer_team | gear ring with a diagonal wrench | no ring, no gear teeth, no diagonal |
| militia_squad | person shape with a diagonal band and chevron marks at the foot | the chevrons here are the whole mark, wide and upright, no person and no diagonal band |
| peacekeeper_squad | closed shield with a cross inside | chevrons are open, never a closed outline, no cross inside |
| recon_team | wide diagonal band with a circle | no diagonal band, no circle |
| sapper_team | box with a wire and timer details | no box, no wire, no small detail |
| guard_team | closed diamond outline with a filled diamond inside | chevrons are open V's, not a closed diamond, and have no inner fill |
| crew_weapons | three vertical shells | no vertical bars, no side-by-side repeat |

Vehicle glyphs in the same sheet (mbt, light_tank, apc, ifv, mrap,
armored_car, technical_mg, technical_rocket, cargo_truck, jeep, ambulance,
civilian_car, bus, motorcycle, suicide_truck): all are side views of a hull on
wheels or tracks, so none has an open V or a fenced block with a fuse.

Minimap markers (friendly_unit, friendly_squad, enemy_infantry,
enemy_vehicle, unknown_contact, objective, hostage_vip, ied, ammo_cache,
weapon_pickup, extraction, fire, smoke, casualty, civilian, waypoint): circle,
diamond, ring and cross shapes at 24 px, none is a chevron stack.

| key | what its glyph is | how the suicide bomber pack differs |
| --- | --- | --- |
| the 15 infantry glyphs | figures, rifles, diagonal bands, rings, a cross, a shield, a diamond, three shells | no figure, no rifle, no diagonal band, no ring; a single upright block with a fuse and a separate spark |
| the 15 vehicle glyphs | side views of hulls on wheels or tracks | no wheels, no hull profile |
| ammo_cache | stack of crates in a ring, 24 px minimap cell | the bomber pack is one block with a thin fuse and a spark above it, and no crate stack or ring |

One thing to know: the 32 and 16 bomber files keep the fuse at 1 to 2 px wide
because the fuse is a 4 unit stroke in the 48 design space. That is the same
rule the civilian mark follows for its pointed edges. The pack block itself is
16 px wide at 32 and 8 px wide at 16.

## Previews

    previews/contact-sheet_1to1_sand.png      the nine marks at 1:1 over tile_sand, plus each 16 at 4x
    previews/contact-sheet_1to1_asphalt.png   the same over tile_asphalt
    previews/map-row_1to1.png                 a row of all nine at 1:1 over the real sand and asphalt tiles, and the same row at 3x

## Build

    cd tools/art_cf_squad_marks
    python3 gen_marks.py     # writes the nine PNG, the manifest and prints the contrast table
    python3 gen_sheets.py    # writes the three sheets, needs ImageMagick montage

`gen_marks.py` checks every file and prints `failures: none` when the set is
clean: alpha only 0 or 255, exactly two inks, a clear margin, and no body pixel
on the ground. `pnglib.py` is the small PNG reader and writer used because this
environment has no PIL.

## Wiring

Draw the mark at the left of a squad roster row: 32 canvas px on phones, 48 on
tablets, nearest filtering, no smoothing. The spent bomber file replaces the
live file in the same place, the same way the civilian lost file replaces the
live civilian mark. Art and tools only.
