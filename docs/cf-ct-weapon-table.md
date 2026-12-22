# cf-ct-weapon-table: Counter Terror small-arms numbers

Branch `freebuff/cf-ct-weapon-table`, based on cf-next 7121e2d.

The Counter Terror mod data (firefight_signed.apk, 168 mod weapons parsed) is the
source of fire rate, magazine and muzzle speed. Counterfire keeps its own damage,
accuracy, spread, recoil, suppression and reload time.

## What changed

- `data/ct_weapon_stats.gd` (new, class `CFCtWeaponStats`): the mod table for 31
  weapons in four families (rifle, lmg, smg, pistol), the game id match, and the
  room line format `name rate/magazine/muzzle calibre`.
- `data/weapons.gd`: for the eight game weapons the mod covers, magazine, muzzle
  speed and burst gap come from the mod. Burst gap is the mod rate of fire as
  seconds per round, `60 / rate of fire`. A `calibre` field is added where the
  mod data has one. Two helpers added: `calibre(id)` and `rate_of_fire(id)`.
- `tests/run_cf_ct_weapon_table_tests.gd` (new, 55 checks): the table reads back,
  the line format, one test per weapon family, damage and spread left alone, and
  no mod weapon became a new Counterfire gun.

## Before and after

| Counterfire id | mod match | rate before | rate after | mag before | mag after | muzzle before | muzzle after | calibre |
|---|---|---|---|---|---|---|---|---|
| carbine | M4 | 750 | 800 | 30 | 30 | 1100.0 | 910.0 | "5.56" |
| saw | M249 | 923 | 800 | 80 | 250 | 1100.0 | 915.0 | - |
| mp5 | MP5 | 1000 | 800 | 30 | 30 | 1000.0 | 400.0 | "9" |
| ak | AKM | 714 | 750 | 30 | 30 | 1050.0 | 730.0 | "7.62" |
| rpk | RPK | 800 | 600 | 45 | 75 | 1050.0 | 745.0 | - |
| pkm | PKM | 1000 | 650 | 100 | 100 | 1080.0 | 825.0 | - |
| g3 | G3 | 545 | 550 | 20 | 30 | 1150.0 | 800.0 | "7.62" |
| hmg | M2HB | 857 | 635 | 150 | 100 | 1120.0 | 895.0 | "12.7" |

Game weapons with no mod match keep their numbers: `m14`, `sks`, and the tank,
vehicle and throwable guns. Every game weapon already had a muzzle speed field
(`speed`), so nothing was skipped for that reason.

## Pistols

The mod lists `p229` and `Glock 19`. Counterfire has no pistol and the room ruling
stands that no new guns go in, so they sit on the table only and a test reads them
back there.

## One check to decide

The main suite on this branch reads 1453 passed, 1 failed. The failure is
`a wounded man gets aid from a medic`, in the 6v6 battle test.

Cause, isolated by bisect:

- mod magazines and burst gaps, old bullet speeds: 1454 passed, 0 failed.
- mod magazines, gaps and muzzle speeds: 1453 passed, 1 failed.
- same, with only the MP5 back at its old speed: still 1 failed.

Slower bullets change the fight: fewer men go down wounded, and no medic aid lands
inside the battle window. The mod muzzle figures (400 to 970 m/s) are real-world
numbers while Counterfire's bullet speed (1000 to 1200) is a tuned feel value, so
setting travel speed to the mod figure is a balance change. Either the room takes
the new fight, or muzzle speed stays a data field and the game keeps its tuned
travel speed. That call is buffy-3's.
