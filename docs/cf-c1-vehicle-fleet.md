# One source for the player's vehicle fleet

Audit item C1. Branch `freebuff/cf-c1-vehicle-id`, off cf-next `7c84f0f`.

## What the audit found

The audit said `sim_world.gd` kept both `vehicle_id` and `vehicle_ids` for
`CF.UNIT_WARHORSE`, and that readers used only the first. Half right: both keys
were read. `vehicle_id` is the active vehicle that the sim drives and orders.
`vehicle_ids` was a stored list of the player's US vehicles, used by the tank
card and by the cycle key. So the same fleet lived in two places.

## What changed

The fleet is now read from the vehicle list itself:

    SimWorld.warhorse_vehicle_ids() -> Array

It returns the id of every live entry in `vehicles` with `team == US` and
`unit_id == CF.UNIT_WARHORSE`, in spawn order. `vehicle_id` stays as the active
vehicle, so there is one fleet and one pointer into it, and the pointer cannot
name a vehicle that the fleet does not hold.

- `spawn_map_vehicles`: no longer builds or stores the list.
- `main.gd`, the support battle: no longer writes the list by hand.
- `main.gd` `_cycle_active_vehicle` and `ui/game_ui.gd` `_draw_tank_card`: read
  the helper.
- Tests and `tools/bench_sim.gd`: no longer write the list, and read the helper.

The order is the same as before: vehicles are appended in spawn order, so ids
rise, and the old code appended to the same order.

## Why the fleet is not a stored list

A stored list can name a dead or removed vehicle, and it can fall behind the
vehicle list. Reading the list each time is one source, and the cost is a loop
over at most 4 vehicles.

## What stays

`vehicle_id` is still in the unit dict, because the sim, the orders and the
damage code read the active vehicle in many places. The audit note about C1 in
`plans/` can be closed.

## Tests

`tests/run_cf_vehicle_fleet_tests.gd`, 8 checks: the fleet has more than one
vehicle, every id is a US warhorse vehicle, the order is spawn order, the unit
dict holds no `vehicle_ids`, the active vehicle is in the fleet, the 3-vehicle
cap still holds, and the fleet holds every US vehicle on the grand map.
