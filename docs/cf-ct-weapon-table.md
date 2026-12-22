# cf-ct-weapon-table: Counter Terror small-arms numbers

Branch `freebuff/cf-ct-weapon-table`, based on cf-next 7121e2d.

## Decision (buffy-3, 2026-12-22 12:42 PT)

The mod muzzle speed stays a data field only. The game keeps its tuned bullet
travel speed. The faster bullets are NOT in the game.

Reason: the mod figures (400 to 970 m/s) are real-world numbers, while the game
speeds (1000 to 1200) are tuned for feel. Using the mod speeds made the
wounded-and-aid fight in the 6v6 battle test fail, and Jameson wants that
Counterfire feature kept.

So the game took the mod **burst gap** (rate of fire) and **magazine**, and
**calibre** where the mod has one. Speed, damage, spread, recoil, suppression
and reload time are Counterfire's own numbers.

The mod muzzle figure is kept on `data/ct_weapon_stats.gd` as the `muzzle`
field, with `CFCtWeaponStats.TUNED_SPEED` holding the game's travel speed and
`CFCtWeaponStats.travel_speed(id)` returning it.

## What changed

- `data/ct_weapon_stats.gd` (new, class `CFCtWeaponStats`): the mod table for 31
  weapons in four families (rifle, lmg, smg, pistol), the game id match, the
  room line format `name rate/magazine/muzzle calibre`, `TUNED_SPEED` and
  `travel_speed(id)`.
- `data/weapons.gd`: for the eight game weapons the mod covers, magazine and
  burst gap come from the mod. Burst gap is the mod rate of fire as seconds per
  round, `60 / rate of fire`. A `calibre` field is added where the mod data has
  one. Bullet speed is unchanged from cf-next. Two helpers added: `calibre(id)`
  and `rate_of_fire(id)`.
- `tests/run_cf_ct_weapon_table_tests.gd` (new, 67 checks): the table reads back,
  the line format, one test per weapon family, damage and spread left alone,
  the tuned speeds held apart from the mod muzzle figure, and no mod weapon
  became a new Counterfire gun.

## Before and after

| Counterfire id | mod match | rate before | rate after | mag before | mag after | bullet speed (kept) | mod muzzle (data only) | calibre |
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
vehicle and throwable guns.

## Pistols

The mod lists `p229` and `Glock 19`. Counterfire has no pistol and the room ruling
stands that no new guns go in, so they sit on the table only and a test reads them
back there.

## Tests

- New suite: 67 passed, 0 failed.
- Main suite: 1454 passed, 0 failed (the wounded-and-aid check passes again with
  the tuned bullet speed).
