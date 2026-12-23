# Damage and armour table

Every hit in Counterfire reads one table before it takes health or structure:
rows are damage types, columns are armour classes, each cell is the multiplier
the hit's raw damage takes against that class.

The table is a plain text file so a designer can tune a pair without touching
code:

```
data/damage_armor_table.csv
```

## The shape

```
# notes, one per line, starting with #
damage_type,soft_body,special_forces,light,medium,heavy,mrap,tank,building,bunker,crate,prop,aircraft
bullet,1.0,1.0,...
```

- The first line that does not start with `#` is the header. The first cell is
  the word `damage_type`, the rest are the armour classes.
- Every other line is one damage type, then one cell per armour class.
- A cell is a number. An empty cell reads `1.0`.
- A row with the wrong number of cells is dropped, so a typo never becomes a
  wrong number on a hit.
- **A new damage type is a new row. A new armour class is a new column.** No
  code change is needed for either.

## Damage types

`bullet`, `heavy_bullet`, `sniper_bullet`, `missile`, `rocket`, `explosion`,
`c4`, `fire`, `fall`, `crush`, `bash`, `blade`, `gas`, `script`.

The cause words the game already passes around read as these types through
`CFDamageTable.CAUSE_TYPES`, for example `rifle`, `mp5` and `test_bullet` read
as `bullet`, `saw` as `heavy_bullet`, `atgm` as `missile`, `rpg` as `rocket`,
`blast`, `ied`, `shell`, `mine` and `grenade` as `explosion`, `molotov` as
`fire`, `collapse` as `fall`, `tracked` as `crush`, `knife` as `blade` and
`bleedout` as `script`.

## Armour classes

`soft_body`, `special_forces`, `light`, `medium`, `heavy`, `mrap`, `tank`,
`building`, `bunker`, `crate`, `prop`, `aircraft`.

- A soldier: a special forces man is `special_forces`, every other man is
  `soft_body` (`CFDamageTable.armor_class_for_soldier`).
- A vehicle kind: `mbt` is `tank`, `mrap` is `mrap`, `apc` is `heavy`,
  `armored_car` is `medium`, `technical_mg` and `technical_rocket` are `light`,
  and an unknown kind is `light` (`CFDamageTable.armor_class_for_vehicle`).

## Fallbacks

A pair the table does not know never reads zero.

- An unknown damage type reads the row `bullet` (`DEFAULT_DAMAGE`).
- An unknown armour class reads the column `soft_body` (`DEFAULT_ARMOR`).
- A table that has neither, or is empty, reads `1.0` (`DEFAULT_MULT`).

`CFDamageTable.multiplier(type, class)` is the lookup. A cell of `0.0` is the
only way a table can say a hit does nothing.

## Where it is applied

- `apply_damage_to_soldier`: the hit is scaled by its cause and the man's armour
  class before the health comes off. The path's `1.0` damage floor still holds.
- `_hit_tank_with_rocket`: the hull damage is scaled by the cause and the
  vehicle's armour class, and the directional hull armour is applied right
  after it.
- `_hit_vehicle_with_throwable`: the same, before the open-top bonus.
- The small arms armour penetration hit: the same, before the hull armour.

## What the table does not change

Every cell is `1.0` today, so the damage numbers are exactly what the game had
before the table. These rules stay where they are, because they are gates and
not multipliers:

- The directional vehicle armour (front, side, rear, top) on each vehicle.
- The tank shell overmatch on thin armour.
- The grenade and molotov gate: only light and open-top vehicles take them.
- The heavy-cause rule that finishes a wounded man.

No value had to be guessed. If a future tuning pass wants a pair to differ, the
change is one cell in `data/damage_armor_table.csv`, and the tests below still
cover it.

## Code map

- `data/damage_table.gd`: `CFDamageTable`. The file path, the defaults, the
  cause and class mappings, `parse`, `table`, `multiplier`, `multiplier_in`,
  `soldier_damage`, `vehicle_damage` and `validate`.
- `data/damage_armor_table.csv`: the table itself.

## Tests

`tests/run_cf_damage_table_tests.gd` runs 658 checks: the file loads with every
damage type and armour class, every pair returns a number and is not zero, an
unknown type or class reads the default row or column, a pair unknown in both
still answers, a new row and a new column read from text with no code change, a
short row is dropped and a blank cell reads `1.0`, every cause word and vehicle
kind points at a row or column of the table, the sim damage path keeps its
numbers, and the `1.0` floor still holds.
