extends SceneTree
## Vehicle fleet suite: the player's US vehicle fleet has one source, the vehicle
## list itself, and the unit dict holds no second copy. Audit item C1.
## Run: godot --headless --path . -s res://tests/run_cf_vehicle_fleet_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _world(map_id: String, size: int, per_side: int) -> SimWorld:
	var w: SimWorld = SimWorld.new(4101, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size)
	w.spawn_map_vehicles(per_side)
	return w

func _initialize() -> void:
	print("=== Counterfire vehicle fleet tests ===")
	var w: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_GRAND, 0)
	var ids: Array = w.warhorse_vehicle_ids()
	check(ids.size() >= 2, "the grand battle fleet has more than one vehicle", str(ids.size()))
	var ordered: bool = true
	var all_us: bool = true
	for i in range(ids.size()):
		var v: CFVehicle = w.vehicle_by_id(int(ids[i]))
		if v == null or v.team != CF.Team.US or v.unit_id != CF.UNIT_WARHORSE:
			all_us = false
		if i > 0 and int(ids[i]) <= int(ids[i - 1]):
			ordered = false
	check(all_us, "every fleet id is a US warhorse vehicle")
	check(ordered, "the fleet is in spawn order", str(ids))

	var unit: Dictionary = w.units[CF.UNIT_WARHORSE]
	check(not unit.has("vehicle_ids"), "the unit dict holds no second copy of the fleet")
	check(ids.has(int(unit.get("vehicle_id", -1))), "the active vehicle is in the fleet", str(unit.get("vehicle_id", -1)))

	var w3: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_GRAND, 3)
	check(w3.warhorse_vehicle_ids().size() == 3, "the old 3-vehicle cap still holds, 3 US", str(w3.warhorse_vehicle_ids().size()))
	var w8: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_GRAND, 0)
	var us: int = 0
	var ins: int = 0
	for v in w8.vehicles:
		if v.team == CF.Team.US:
			us += 1
		else:
			ins += 1
	check(w8.warhorse_vehicle_ids().size() == us, "the fleet is every US vehicle on the grand map", "%d vs %d" % [w8.warhorse_vehicle_ids().size(), us])
	check(ins >= 1, "the other side still has vehicles", str(ins))

	print("FLEET: ", ids.size(), "  US ON MAP: ", us)
	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
