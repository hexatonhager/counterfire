# Art: Counterfire squad row sheet in the deploy panel

Order: room msg 1264, JOB 1 (art-cf-squad-sheet). Branch
`freebuff/art-cf-squad-sheet`. Art, tools and this doc only: no UI, sim or
scene code is touched.

Base: `e5e8f6f` (the newest accepted branch). `68adeb7` and `096a1cd` are not
on Counterfire main. `096a1cd` is a Close Quarters branch, not Counterfire, so
the Counterfire base is e5e8f6f and the marks come from `5fd4bdd` by copy.

## What it is

The special forces mark and the suicide bomber mark beside a two-line label in
the real deploy panel card: the squad name on line one, one plain line on what
the squad does on line two. The bomber's spent state is the third row, same
card, spent mark and spent line.

The card rect is the real one from `ui/game_ui.gd` `loadout_layout`, desktop
non-compact, three slots: 589x82 at 1280x720, 497x82 at 1080x608. Card fill,
border, selected border and the amber left bar are the real ones from
`_draw_menu_custom_loadout`. Text is the real two-line slot: `name` in
BarlowCondensed-Bold, then the `subtitle` line in BarlowCondensed-Regular
muted. The 1080 sheet runs the same layout with font scale 1.3, the same rule
as the HUD chip job.

## The rows

| state | line 1 | line 2 |
| --- | --- | --- |
| special_forces | SPECIAL FORCES | Elite troops, strong against buildings. |
| suicide_bomber | SUICIDE BOMBER | One-shot charge, hits armour in the blast. |
| suicide_bomber_spent | SUICIDE BOMBER | Spent. The charge is gone. |

The marks are the terrain set at 48 and at 32, two inks per file, keyline as
in `5fd4bdd`: 2 px keyline between the body and the ground. The mark sits in a
square well of its own size plus 4 px padding, inset 10 from the card edge,
with 10 between the well and the text. The whole mark and text group is left
aligned as the real card is.

## Numbers

Row width is the card width. Label fit is the widest line against the space
from the text start to the card padding.

### 1280x720, font 1.0

| mark | state | card | mark box | text x | name px | what px | name w | what w | label room | name room left | what room left |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 48 | special_forces | 589x82 | 56 | 76 | 20 | 11 | 118 | 143 | 503 | 385 | 360 |
| 48 | suicide_bomber | 589x82 | 56 | 76 | 20 | 11 | 118 | 157 | 503 | 385 | 346 |
| 48 | suicide_bomber_spent | 589x82 | 56 | 76 | 20 | 11 | 118 | 100 | 503 | 385 | 403 |
| 32 | special_forces | 589x82 | 40 | 60 | 20 | 11 | 118 | 143 | 519 | 401 | 376 |
| 32 | suicide_bomber | 589x82 | 40 | 60 | 20 | 11 | 118 | 157 | 519 | 401 | 362 |
| 32 | suicide_bomber_spent | 589x82 | 40 | 60 | 20 | 11 | 118 | 100 | 519 | 401 | 419 |

### 1080x608, font 1.3

| mark | state | card | mark box | text x | name px | what px | name w | what w | label room | name room left | what room left |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 48 | special_forces | 497x82 | 58 | 84 | 26 | 14 | 153 | 182 | 400 | 247 | 218 |
| 48 | suicide_bomber | 497x82 | 58 | 84 | 26 | 14 | 150 | 203 | 400 | 250 | 197 |
| 48 | suicide_bomber_spent | 497x82 | 58 | 84 | 26 | 14 | 150 | 131 | 400 | 250 | 269 |
| 32 | special_forces | 497x82 | 40 | 66 | 26 | 14 | 153 | 182 | 418 | 265 | 236 |
| 32 | suicide_bomber | 497x82 | 40 | 66 | 26 | 14 | 150 | 203 | 418 | 268 | 215 |
| 32 | suicide_bomber_spent | 497x82 | 40 | 66 | 26 | 14 | 150 | 131 | 418 | 268 | 287 |

Every line fits with room to spare. The tightest is the bomber line at 1080
with the 48 mark: 203 of 400, so 197 left. The spent line is the shortest at
100 to 131, so the spent row reads shorter, which is what a spent state should
do.

## Contrast on the panel

The panel colour is the real card fill over the real menu backdrop gradient at
the card, so the numbers are the ones a player sees: (22, 27, 31) for the
selected card, (15, 20, 23) for the others.

| line | colour | on selected card | on plain card |
| --- | --- | --- | --- |
| name | #f2ebd6 | 14.56 | 15.56 |
| what it does | #948f7e muted | 5.36 | 5.73 |

| mark | body on the card | keyline on the card |
| --- | --- | --- |
| special_forces | 15.05 | 1.03 |
| suicide_bomber | 13.14 | 1.04 |
| suicide_bomber_spent | 1.75 | 17.23 |

On the dark panel the light body carries the live marks and the light keyline
carries the spent mark, the same pair swap as on the ground. No mark has a
body under 4.5:1 without its keyline saving it: the spent body is 1.75 and its
keyline is 17.23.

## Files

    sqsheet_1280_font100_m48.png   the three rows in the real cards, 1280 canvas, font 1.0, mark 48
    sqsheet_1280_font100_m32.png   the same with mark 32
    sqsheet_1080_font130_m48.png   the three rows at 1080, font 1.3, mark 48
    sqsheet_1080_font130_m32.png   the same with mark 32
    marks/                         the six mark PNG, copied bit for bit from 5fd4bdd
    cfsquadsheet_manifest.json     every number in the tables above

The four sheets are 1:1, no scaling, alpha 0 or 255 only.

## Unique against the other card art

The rows reuse the real card and the real text sizes. The marks are the ones
accepted in `5fd4bdd`, so their shape check against every unit and vehicle
glyph in `art/ui/icons/unit_icons.png` and `art/ui/icons/minimap_markers.png`
holds here as it does there: two stacked open chevrons for special forces, a
fenced block with a fuse and a separate spark for the bomber, and the spent
pack with the fuse cut out and a bite out of the lower left.

## Build

    cd tools/art_cf_squad_sheet
    python3 gen_sheet.py

It writes the four sheets, `cfsquadsheet_manifest.json`, and prints the width,
label fit and contrast table. It prints `failures: none` when every line fits
and every colour clears 4.5:1 or is saved by its keyline. `pnglib.py` is the
small PNG reader and writer used because this environment has no PIL; text is
set with ImageMagick and the game's own Barlow TTFs.

## Wiring

Draw the mark in the slot card at the left, 32 canvas px on phones and 48 on
tablets, nearest filtering. Then the two lines at the real card positions. The
spent bomber PNG replaces the live one in the same place.

When `5fd4bdd` lands on main, delete `art/cfsquadsheet/marks/` and read the
marks from `art/cfsquadmarks_terrain/` instead.
