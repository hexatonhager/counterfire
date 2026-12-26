extends SceneTree
## Armour single-vehicle slot suite (v0.25.3). The armour slot picks one vehicle:
## one MRAP or one light armour (scout armoured car), never a group. Every big
## map and battle size gives exactly one vehicle for the slot, the per-side
## limits (2 MRAP, 1 light armour) still hold, and an old saved armour group id
## loads as one MRAP.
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
	print("=== Counterfire armour single-vehicle slot tests ===")
	check(CFLoadouts.ARMOUR_LIMIT_MRAP == 2, "the MRAP limit is still 2 a side", str(CFLoadouts.ARMOUR_LIMIT_MRAP))
	check(CFLoadouts.ARMOUR_LIMIT_LIGHT == 1, "the light armour limit is still 1 a side", str(CFLoadouts.ARMOUR_LIMIT_LIGHT))

	# The picker offers two single-vehicle picks, no group.
	var shelves: Array = []
	for opt in CFLoadouts._armor_options():
		shelves.append(String((opt as Dictionary)["id"]))
	check(shelves == ["mrap", "light_armour"], "the picker offers one MRAP and one light armour", str(shelves))
	check(shelves.size() == 2, "the picker offers two armour picks, not three groups", str(shelves))
	var plan_ok: bool = true
	for shelf in shelves + ["armored", "tank_mrap", "tank_only"]:
		var plan: Dictionary = CFLoadouts.fleet_plan_for(String(shelf))
		var total: int = 0
		for k in plan.keys():
			total += int(plan[k])
		if total != 1:
			plan_ok = false
	check(plan_ok, "every armour pick, old group ids included, spawns exactly one vehicle")
	check(CFLoadouts.canonical_armour("armored") == "mrap" and CFLoadouts.canonical_armour("tank_mrap") == "mrap" and CFLoadouts.canonical_armour("tank_only") == "mrap", "old saved armour groups map to one MRAP")
	check(CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)[4] == "mrap", "the US default armour pick is one MRAP", str(CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)))

	var big_maps: Array = []
	for id in CFMaps.all_ids():
		if String(id) != CFMaps.TEST_ID:
			big_maps.append(String(id))
	check(big_maps.size() >= 4, "four big maps carry the armour", str(big_maps))

	for mid in big_maps:
		# A skirmish has no armour slot; its US fleet is the map's own list.
		var ws: SimWorld = _world(mid, CF.SIZE_SKIRMISH, "mrap")
		check(_over_limit(ws) == "" and _count_kind(ws, CF.Team.US, "mrap") >= 1 and _count_kind(ws, CF.Team.US, "mrap") <= CFLoadouts.ARMOUR_LIMIT_MRAP, "%s size 6: map fleet holds the MRAP limits" % mid, _over_limit(ws))
		for size in [CF.SIZE_GRAND, CF.SIZE_ARMY]:
			for shelf in shelves + ["armored", "tank_mrap", "tank_only"]:
				var w: SimWorld = _world(mid, size, String(shelf))
				var tag: String = "%s size %d %s" % [mid, size, String(shelf)]
				var us_n: int = _count_team(w, CF.Team.US)
				var us_m: int = _count_kind(w, CF.Team.US, "mrap")
				var us_c: int = _count_kind(w, CF.Team.US, "armored_car")
				var ins_m: int = _count_kind(w, CF.Team.INS, "mrap")
				# Tank + exactly one vehicle from the slot.
				check(us_n == 2, "%s: US fields exactly the tank and one slot vehicle" % tag, str(us_n))
				if shelf == "light_armour":
					check(us_c == 1 and us_m == 0, "%s: light armour pick spawns one scout car and no MRAP" % tag, "%d mrap / %d car" % [us_m, us_c])
				else:
					check(us_m == 1 and us_c == 0, "%s: MRAP pick (or old group) spawns one MRAP and no scout car" % tag, "%d mrap / %d car" % [us_m, us_c])
				check(ins_m >= CFLoadouts.ARMOUR_MIN_MRAP and ins_m <= CFLoadouts.ARMOUR_LIMIT_MRAP, "%s: INS map fleet stays at 1 to 2 MRAP" % tag, str(ins_m))
				check(_count_kind(w, CF.Team.INS, "armored_car") <= CFLoadouts.ARMOUR_LIMIT_LIGHT, "%s: INS light armour at or under 1" % tag, str(_count_kind(w, CF.Team.INS, "armored_car")))
				check(_over_limit(w) == "", "%s: neither side is over a limit" % tag, _over_limit(w))

	# Old saved loadout with an armour group loads as the single MRAP pick.
	var settings: CFGameSettings = CFGameSettings.new()
	settings.saved_loadouts["us_firefight_grand"] = ["rifle", "rifle", "rifle", "rifle", "armored"]
	var loaded: Array = CFLoadouts.saved_choices(settings, CF.Team.US, "firefight", CF.SIZE_GRAND)
	check(loaded[4] == "mrap", "an old saved armoured-fleet loadout loads as one MRAP", str(loaded))
	settings.saved_loadouts["us_firefight_grand"] = ["rifle", "rifle", "rifle", "rifle", "tank_mrap"]
	check(CFLoadouts.saved_choices(settings, CF.Team.US, "firefight", CF.SIZE_GRAND)[4] == "mrap", "an old saved tank+2 MRAP loadout loads as one MRAP")
	settings.saved_loadouts["us_firefight_grand"] = ["rifle", "rifle", "rifle", "rifle", "tank_only"]
	check(CFLoadouts.saved_choices(settings, CF.Team.US, "firefight", CF.SIZE_GRAND)[4] == "mrap", "an old saved tank+1 MRAP loadout loads as one MRAP")
	var w_old: SimWorld = SimWorld.new(4207, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, ["rifle", "rifle", "rifle", "rifle", "armored"])
	w_old.spawn_map_vehicles()
	check(_count_kind(w_old, CF.Team.US, "mrap") == 1 and _count_team(w_old, CF.Team.US) == 2, "a world given an old armour group spawns one MRAP, not a fleet", "%d mrap / %d total" % [_count_kind(w_old, CF.Team.US, "mrap"), _count_team(w_old, CF.Team.US)])

	# The one MRAP uses the map's own spawn position, not the origin.
	var placed: bool = true
	for v in w_old.vehicles:
		if v == null or v.team != CF.Team.US or v.kind != "mrap":
			continue
		if v.pos.length() < 1.0:
			placed = false
	check(placed, "the single MRAP uses the map's own spawn position")

	# A map whose list has no MRAP is left alone, and nothing is invented.
	var allow: Array = CFWorldScenario._with_min_mrap([], [{"kind": "apc", "pos": Vector2(1, 2)}], [])
	check(allow.is_empty(), "no MRAP is invented when the map has none", str(allow.size()))

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
