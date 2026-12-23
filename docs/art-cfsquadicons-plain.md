# Squad icons: the plain five kinds

Art for the five squad kinds a player picks in skirmish and custom games. It
sits beside the two special sets already in `art/cfsquadicons/`
(special_forces and suicide_bomber) and uses the same plate, palette and sizes.

## The five kinds

| id | reads as | what is drawn |
| --- | --- | --- |
| rifle | the yardstick squad | peaked cap, rifle held across the chest |
| assault | closes with the enemy | helmet, short carbine raised |
| heavy | brings a machine gun | helmet with ear flaps, gun on a bipod, drum mag |
| recon | sees first | boonie hat, binoculars over the eyes |
| at | kills vehicles | flat cap, rocket tube across the chest |

Ids match `CFSpecialSquads.COST` in `data/special_squads.gd`. Nothing else is
drawn, so a kind that is not in that table has no icon.

## What is in the set

Each kind has:

- `icon_<kind>_256.png`, `_192`, `_128`, `_96`: the plate icon.
- `badge_<kind>_64.png`, `_48`, `_32`: the same art at badge size.

One strip, `badge_strip_640x128.png`, holds all five at 120 px, in the order
rifle, assault, heavy, recon, at, one 128 px cell each.

Every file is in the Counterfire palette, has hard alpha (0 or 255) and no text.
`cfsquadicons_manifest.json` lists every file with its id and size.

## Approval sheet

`docs/art-previews/cfsquadicons/squad_icons_plain_sheet.png` shows the two old
icons beside the five new ones at 256, 64 and 32 px, so the family reads as one
set. The plate, border and corner ticks are the same pixels as the special
forces icon, so a row of all seven lines up.

## Where it goes

These are library assets. No scene loads them yet: the squad picker draws its
own rows. When the picker or the end card asks for a plain squad icon, it asks
for `icon_<kind>_<size>.png` with the kind id from the table above.
