extends SceneTree
## MRAP minimum suite: every armour shelf, battle size and big map leaves each
## side with 1 or 2 MRAP and never over a hard per-side limit (buffy, 3053).
## Run: godot --headless --path . -s res://tests/run_cf_mrap_min_tests.gd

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

func _world(map_id: String, size: int, shelf: String) -> SimWorld:
	var loadout: Array = ["rifle", "rifle", "rifle", "rifle", shelf]
	var w: SimWorld = SimWorld.new(4207, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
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

func _over_limit(w: SimWorld) -> String:
	for team in [CF.Team.US, CF.Team.INS]:
		var counts: Dictionary = {}
		for v in w.vehicles:
			if v == null or v.team != team:
				continue
			var kind: String = v.kind
			counts[kind] = int(counts.get(kind, 0)) + 1
			var lim: int = CFLoadouts.armour_limit_for(kind)
			if lim > 0 and int(counts[kind]) > lim:
				return "team %d kind %s count %d over %d" % [team, kind, int(counts[kind]), lim]
	return ""

func _initialize() -> void:
	print("=== Counterfire MRAP minimum tests ===")
	check(CFLoadouts.ARMOUR_MIN_MRAP == 1, "the MRAP minimum is 1 a side", str(CFLoadouts.ARMOUR_MIN_MRAP))
	check(CFLoadouts.ARMOUR_LIMIT_MRAP == 2, "the MRAP limit is still 2 a side", str(CFLoadouts.ARMOUR_LIMIT_MRAP))
	check(CFLoadouts.ARMOUR_LIMIT_LIGHT == 1, "the light armour limit is still 1 a side", str(CFLoadouts.ARMOUR_LIMIT_LIGHT))

	# Every shelf the picker offers.
	var shelves: Array = []
	for opt in CFLoadouts._armor_options():
		shelves.append(String((opt as Dictionary)["id"]))
	check(shelves.size() == 3, "the picker offers three armour shelves", str(shelves))

	var big_maps: Array = []
	for id in CFMaps.all_ids():
		if String(id) != CFMaps.TEST_ID:
			big_maps.append(String(id))
	check(big_maps.size() >= 4, "four big maps carry the armour", str(big_maps))

	for mid in big_maps:
		for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY]:
			for shelf in shelves:
				var w: SimWorld = _world(mid, size, shelf)
				var tag: String = "%s size %d %s" % [mid, size, shelf]
				var us_m: int = _count_kind(w, CF.Team.US, "mrap")
				var ins_m: int = _count_kind(w, CF.Team.INS, "mrap")
				check(us_m >= CFLoadouts.ARMOUR_MIN_MRAP and us_m <= CFLoadouts.ARMOUR_LIMIT_MRAP, "%s: US fields 1 to 2 MRAP" % tag, str(us_m))
				check(ins_m >= CFLoadouts.ARMOUR_MIN_MRAP and ins_m <= CFLoadouts.ARMOUR_LIMIT_MRAP, "%s: INS fields 1 to 2 MRAP" % tag, str(ins_m))
				check(_count_kind(w, CF.Team.US, "armored_car") <= CFLoadouts.ARMOUR_LIMIT_LIGHT, "%s: US light armour at or under 1" % tag, str(_count_kind(w, CF.Team.US, "armored_car")))
				check(_count_kind(w, CF.Team.INS, "armored_car") <= CFLoadouts.ARMOUR_LIMIT_LIGHT, "%s: INS light armour at or under 1" % tag, str(_count_kind(w, CF.Team.INS, "armored_car")))
				check(_over_limit(w) == "", "%s: neither side is over a limit" % tag, _over_limit(w))

	# The shelf ladder is armour, not vehicle count: 1 MRAP, 2 MRAP, 2 MRAP with
	# the scout car.
	var w_full: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_ARMY, "armored")
	check(_count_team(w_full, CF.Team.US) == 4, "armoured at field army keeps 4 US vehicles", str(_count_team(w_full, CF.Team.US)))
	check(_count_kind(w_full, CF.Team.US, "mrap") == 2, "armoured keeps 2 MRAP", str(_count_kind(w_full, CF.Team.US, "mrap")))
	check(_count_kind(w_full, CF.Team.US, "armored_car") == 1, "armoured keeps 1 scout car", str(_count_kind(w_full, CF.Team.US, "armored_car")))
	var w_two: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_ARMY, "tank_mrap")
	check(_count_team(w_two, CF.Team.US) == 3, "tank + MRAP at field army keeps 3 US vehicles", str(_count_team(w_two, CF.Team.US)))
	check(_count_kind(w_two, CF.Team.US, "mrap") == 2, "tank + MRAP keeps 2 MRAP", str(_count_kind(w_two, CF.Team.US, "mrap")))
	check(_count_kind(w_two, CF.Team.US, "armored_car") == 0, "tank + MRAP carries no scout car", str(_count_kind(w_two, CF.Team.US, "armored_car")))
	var w_one: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_ARMY, "tank_only")
	check(_count_team(w_one, CF.Team.US) == 2, "tank only at field army keeps the tank and its MRAP", str(_count_team(w_one, CF.Team.US)))
	check(_count_kind(w_one, CF.Team.US, "mrap") == 1, "tank only fields exactly one MRAP", str(_count_kind(w_one, CF.Team.US, "mrap")))
	check(_count_kind(w_one, CF.Team.US, "armored_car") == 0, "tank only carries no scout car", str(_count_kind(w_one, CF.Team.US, "armored_car")))
	# Every shelf of the ladder on every big map, by count.
	for mid in big_maps:
		var want: Dictionary = {"armored": [2, 1, 4], "tank_mrap": [2, 0, 3], "tank_only": [1, 0, 2]}
		for shelf in want.keys():
			var ws: SimWorld = _world(String(mid), CF.SIZE_GRAND, String(shelf))
			var row: Array = want[shelf]
			check(_count_kind(ws, CF.Team.US, "mrap") == int(row[0]) and _count_kind(ws, CF.Team.US, "armored_car") == int(row[1]) and _count_team(ws, CF.Team.US) == int(row[2]), "%s %s: US fleet %d MRAP, %d scout, %d vehicles" % [String(mid), String(shelf), int(row[0]), int(row[1]), int(row[2])], "%d/%d/%d" % [_count_kind(ws, CF.Team.US, "mrap"), _count_kind(ws, CF.Team.US, "armored_car"), _count_team(ws, CF.Team.US)])

	# The MRAP stands where the map put it, not at the origin.
	var placed: bool = true
	for v in w_one.vehicles:
		if v == null or v.team != CF.Team.US or v.kind != "mrap":
			continue
		if v.pos.length() < 1.0:
			placed = false
	check(placed, "the kept MRAP uses the map's own spawn position")

	# A map whose list has no MRAP is left alone, and nothing is invented.
	var allow: Array = CFWorldScenario._with_min_mrap([], [{"kind": "apc", "pos": Vector2(1, 2)}], [])
	check(allow.is_empty(), "no MRAP is invented when the map has none", str(allow.size()))

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
