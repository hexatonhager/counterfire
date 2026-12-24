# Vehicle parity: 2 MRAP and 1 light armour a side

Status: built, gate green, waiting for buffy's accept. Branch `freebuff/cf-veh-parity`
off `cf-next` 25a5b67. Buffy's calls are in room message m2329.

## The rule

On the four big maps a side carries 2 MRAP and 1 light armour. The class exists on
both sides, so a player reading the enemy column sees the same shape.

| side | column |
| --- | --- |
| US | 1 MBT (Warhorse), 2 MRAP (Cougar, Nomad), 1 light armour (Puma) |
| INS | 2 MRAP, 1 light armour, plus one unarmoured technical at the grand size |

The US main tank is already on the map and counts as one of the side's four vehicles.

## What changed

1. `data/maps.gd`, four big maps (district, valley, citadel, grand):
   - the Mule APC is gone from the US column;
   - the US column is now `mbt`, `mrap` Cougar, `armored_car` Puma, `mrap` Nomad;
   - the INS column is now `mrap`, `mrap`, `armored_car`;
   - `us_extra_vehicle` is gone, because the second MRAP is now in the main list;
   - `ins_extra_vehicle` stays an unarmoured technical, so the INS side keeps a
     rocket or MG truck at the grand size.
2. `sim/cf_world_scenario.gd`, `spawn_map_vehicles`: the default cap is 4 vehicles a
   side at both big-map sizes. Before, the skirmish size capped a side at 3, which
   could not hold two MRAP and a light armour next to the US tank. `per_side` still
   trims a side when a caller asks for it, so the old 3-vehicle measurement works.
3. `tests/run_cf_armour_limits_tests.gd`: the skirmish check follows the new rule,
   4 vehicles a side instead of 3.
4. `tests/run_cf_vehicle_parity_tests.gd` is new. It counts per side, not in total.

The Test map is unchanged. It has no map vehicles of its own and adds none.

## The proof

`tests/run_cf_vehicle_parity_tests.gd`, 110 checks, 0 failed. For each of the four
big maps at size 6 and at size 32:

- US: 2 MRAP, 1 light armour, 1 MBT, no APC, 4 vehicles.
- INS: 2 MRAP, 1 light armour, 3 or 4 vehicles, at most one technical.
- both sides hold the MRAP limit of 2 and the light armour limit of 1 at once.
- the MRAP and light armour counts are the same at 6 and at 32.

`tests/run_cf_armour_limits_tests.gd`, 47 checks, 0 failed.

## Open question for Jameson

The skirmish size now fields 4 vehicles a side instead of 3. That is the one number
that moved. If he wants the 6 vs 6 battle to stay at 3 vehicles a side, the light
armour has to leave the skirmish fleet, and the US side cannot hold two MRAP there.
