extends SceneTree
## Vehicle parity suite: the map fleet carries 2 MRAP and 1 light armour a side,
## on the four big maps, at 6 and at 32 (buffy, m2329). The Test map is unchanged.
## Run: godot --headless --path . -s res://tests/run_cf_vehicle_parity_tests.gd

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

func _world(map_id: String, size: int) -> SimWorld:
	var w: SimWorld = SimWorld.new(4207, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size)
	w.spawn_map_vehicles()
	return w

func _count_kind(w: SimWorld, team: int, kind: String) -> int:
	var n: int = 0
	for v in w.vehicles:
		if v != null and v.team == team and v.kind == kind:
			n += 1
	return n

func _count_team(w: SimWorld, team: int) -> int:
	var n: int = 0
	for v in w.vehicles:
		if v != null and v.team == team:
			n += 1
	return n

func _team_kinds(w: SimWorld, team: int) -> String:
	var out: Array = []
	for v in w.vehicles:
		if v != null and v.team == team:
			out.append(v.kind)
	return str(out)

func _initialize() -> void:
	print("=== Counterfire vehicle parity tests ===")

	# The MRAP class is one class, drawn from one hull, so both sides read the
	# same shape in their own colours.
	var spec: Dictionary = CFVehicles.get_vehicle("mrap")
	check(String(spec.get("sprite", "")) == "mrap_cougar", "the MRAP hull is the Cougar", String(spec.get("sprite", "")))
	check(CFVehicles.has_kind("mrap"), "the MRAP class exists")

	var big_maps: Array = []
	for id in CFMaps.all_ids():
		if String(id) != CFMaps.TEST_ID:
			big_maps.append(String(id))
	check(big_maps.size() == 4, "there are four big maps", str(big_maps))

	for mid in big_maps:
		for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
			var label: String = "%s at %d" % [mid, size]
			var w: SimWorld = _world(mid, size)
			# Per side, not in total.
			check(_count_kind(w, CF.Team.US, "mrap") == 2, label + ": US fields 2 MRAP", _team_kinds(w, CF.Team.US))
			check(_count_kind(w, CF.Team.US, "armored_car") == 1, label + ": US fields 1 light armour", _team_kinds(w, CF.Team.US))
			check(_count_kind(w, CF.Team.US, "mbt") == 1, label + ": US keeps its main battle tank", _team_kinds(w, CF.Team.US))
			check(_count_kind(w, CF.Team.US, "apc") == 0, label + ": US fields no Mule APC", _team_kinds(w, CF.Team.US))
			check(_count_team(w, CF.Team.US) == 4, label + ": US fields 4 vehicles", _team_kinds(w, CF.Team.US))
			check(_count_kind(w, CF.Team.INS, "mrap") == 2, label + ": INS fields 2 MRAP", _team_kinds(w, CF.Team.INS))
			check(_count_kind(w, CF.Team.INS, "armored_car") == 1, label + ": INS fields 1 light armour", _team_kinds(w, CF.Team.INS))
			check(_count_kind(w, CF.Team.INS, "technical_mg") + _count_kind(w, CF.Team.INS, "technical_rocket") <= 1, label + ": INS keeps at most one unarmoured technical", _team_kinds(w, CF.Team.INS))
			check(_count_team(w, CF.Team.INS) >= 3 and _count_team(w, CF.Team.INS) <= 4, label + ": INS fields 3 or 4 vehicles", _team_kinds(w, CF.Team.INS))
			# The hard limits hold on both sides at once.
			check(_count_kind(w, CF.Team.US, "mrap") <= CFLoadouts.ARMOUR_LIMIT_MRAP and _count_kind(w, CF.Team.INS, "mrap") <= CFLoadouts.ARMOUR_LIMIT_MRAP, label + ": both sides hold the MRAP limit")
			check(_count_kind(w, CF.Team.US, "armored_car") <= CFLoadouts.ARMOUR_LIMIT_LIGHT and _count_kind(w, CF.Team.INS, "armored_car") <= CFLoadouts.ARMOUR_LIMIT_LIGHT, label + ": both sides hold the light armour limit")

	# Skirmish and grand carry the same armour package: no difference in armour
	# between the two sizes, only the one unarmoured technical on the INS side.
	for mid in big_maps:
		var w6: SimWorld = _world(mid, CF.SIZE_SKIRMISH)
		var w32: SimWorld = _world(mid, CF.SIZE_GRAND)
		check(_count_kind(w6, CF.Team.US, "mrap") == _count_kind(w32, CF.Team.US, "mrap"), "%s: US MRAP count matches at 6 and 32" % mid)
		check(_count_kind(w6, CF.Team.INS, "mrap") == _count_kind(w32, CF.Team.INS, "mrap"), "%s: INS MRAP count matches at 6 and 32" % mid)
		check(_count_kind(w6, CF.Team.US, "armored_car") == _count_kind(w32, CF.Team.US, "armored_car"), "%s: US light armour matches at 6 and 32" % mid)
		check(_count_kind(w6, CF.Team.INS, "armored_car") == _count_kind(w32, CF.Team.INS, "armored_car"), "%s: INS light armour matches at 6 and 32" % mid)

	# The Test map keeps no map vehicles: the pin reads it. Whatever the world
	# starts with is what it keeps.
	# A grand battle on the Test map loads the district map, so only the smaller
	# sizes are the Test map itself.
	for size in [CF.SIZE_DUEL, CF.SIZE_SKIRMISH]:
		var wt: SimWorld = SimWorld.new(4208, true, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", size)
		var before: int = wt.vehicles.size()
		wt.spawn_map_vehicles()
		check(wt.vehicles.size() == before and wt.vehicles[0].kind == "mbt", "the Test map at %d adds no map vehicles" % size, str(wt.vehicles.size()))

	# The old 3-vehicle cap still trims a side when a caller asks for it.
	var w3: SimWorld = SimWorld.new(4401, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	w3.spawn_map_vehicles(3)
	check(_count_team(w3, CF.Team.US) == 3 and _count_team(w3, CF.Team.INS) == 3, "the old 3-vehicle cap still trims both sides", "%d and %d" % [_count_team(w3, CF.Team.US), _count_team(w3, CF.Team.INS)])

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
