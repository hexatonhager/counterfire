# Counterfire objective icons and status pips

Six objective types at 96 and 48, plus two status pips at 32. One colour
(bone `#e8ece6`) with transparent holes for the inner detail, so the game can
tint each icon per mode and per state. Alpha is only 0 or 255, and there is no
blur halo: the 48 and 32 px files are drawn again from the same numbers,
not scaled down.

```
art/cfobj/objective_capture_96.png   capture     flag planted on a base plate
art/cfobj/objective_defend_96.png    defend      shield with a chevron cut out
art/cfobj/objective_extract_96.png   extract     arrow rising out of an open box
art/cfobj/objective_destroy_96.png   destroy     eight point burst, clear core
art/cfobj/objective_escort_96.png    escort      two arrows moving right together
art/cfobj/objective_survive_96.png   survive     hourglass, pinched waist
     the same six again with _48.png at 48 x 48
art/cfobj/pip_held_32.png            held        one solid block
art/cfobj/pip_contested_32.png       contested   the block split in two with a gap
art/cfobj/contact.png                every icon with its file name, 96 row and 48 + 32 row
art/cfobj/cfobj_manifest.json        modes, sizes, fill, content box
art/cfobj/previews/                  48 row on the dark UI and on the map road colour, pips, 96 named row
tools/art_cf_obj/obj.py              the drawing code
tools/art_cf_obj/gen_obj.py          writes the whole set
tools/art_cf_obj/hardpaint.py        tiny PNG painter (no PIL)
```

## Reading at 48

Each shape is a different silhouette at 48 px: a flag, a shield, an arrow out
of a box, a burst, twin arrows, an hourglass. The inner detail is coarse (one
notch or one hole), never a line, so nothing turns to grey at 48. The pips are
told apart by shape: held is one block, contested is the same block with a
clear gap down the middle, so a colour loss still reads.

## Size and placement

Icons are drawn in 96 design units with the art inside an 8 px margin
(content box 8..88), so a 96 icon can sit on a 96 button and a 48 icon on a
48 chip without touching the edge. The pips use a 32 grid, art inside 3..29.

## Colours

One fill only: `#e8ece6`. The game tints it (amber `#e0a030` for capture and
defend, red `#c23b2e` for destroy, bone for the rest, for example). Because
the icons are single colour with knocked-out holes, any tint keeps the shape.

## Rebuilding

```
cd tools/art_cf_obj
python3 gen_obj.py
```

The PNGs need only Python 3. The contact sheet and previews also need
ImageMagick (`montage`, `convert`). Art and tools only: no game file touched.
