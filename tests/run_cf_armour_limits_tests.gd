extends SceneTree
## Armour limits suite: a hard per-side count for MRAP and for light armour,
## read by the loadout cap and enforced by the scenario spawner.
## Run: godot --headless --path . -s res://tests/run_cf_armour_limits_tests.gd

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

func _world(map_id: String, size: int, loadout: Array = []) -> SimWorld:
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
	print("=== Counterfire armour limits tests ===")

	# The stated hard numbers.
	check(CFLoadouts.ARMOUR_LIMIT_MRAP == 2, "the MRAP limit per side is 2", str(CFLoadouts.ARMOUR_LIMIT_MRAP))
	check(CFLoadouts.ARMOUR_LIMIT_LIGHT == 1, "the light armour limit per side is 1", str(CFLoadouts.ARMOUR_LIMIT_LIGHT))
	check(CFLoadouts.armour_limit_for("mrap") == 2, "mrap reads the MRAP limit")
	check(CFLoadouts.armour_limit_for("armored_car") == 1, "the scout armoured car reads the light armour limit")
	check(CFLoadouts.armour_limit_for("mbt") == 0, "the main battle tank has no limit of its own")
	check(CFLoadouts.armour_limit_for("technical_mg") == 0, "an unarmoured technical is not light armour")
	check(not CFLoadouts.is_light_armour("technical_mg"), "a technical is not light armour")
	check(CFLoadouts.is_light_armour("armored_car"), "the scout car is light armour")

	# The clamp itself.
	var clamped: Array = CFLoadouts.clamp_fleet_kinds(["mrap", "mrap", "mrap"])
	check(clamped.size() == 2, "the clamp drops a third MRAP", str(clamped))
	var clamped2: Array = CFLoadouts.clamp_fleet_kinds(["armored_car", "armored_car"])
	check(clamped2.size() == 1, "the clamp drops a second light armour", str(clamped2))
	var clamped3: Array = CFLoadouts.clamp_fleet_kinds(["technical_mg", "technical_rocket", "mrap", "apc"])
	check(clamped3.size() == 4, "the clamp keeps everything under the limits", str(clamped3))

	# The full armoured column in a grand battle: the most a US side may field.
	var big_maps: Array = []
	for id in CFMaps.all_ids():
		if String(id) != CFMaps.TEST_ID:
			big_maps.append(id)
	# v0.25.3: the armour slot spawns one vehicle, so the US fleet is the tank
	# plus that one vehicle. The INS map fleet still holds 2 MRAP and 1 light.
	for mid in big_maps:
		var wg: SimWorld = _world(String(mid), CF.SIZE_GRAND, ["rifle", "rifle", "rifle", "rifle", "mrap"])
		check(_over_limit(wg) == "", "grand %s mrap: no side is over a limit" % String(mid), _over_limit(wg))
		check(_count_kind(wg, CF.Team.US, "mrap") == 1 and _count_kind(wg, CF.Team.US, "armored_car") == 0, "grand %s mrap: US fields exactly one MRAP" % String(mid), str(_count_kind(wg, CF.Team.US, "mrap")))
		check(_count_kind(wg, CF.Team.INS, "mrap") == CFLoadouts.ARMOUR_LIMIT_MRAP, "grand %s: INS still fields 2 MRAP" % String(mid), str(_count_kind(wg, CF.Team.INS, "mrap")))
		check(_count_kind(wg, CF.Team.INS, "armored_car") == CFLoadouts.ARMOUR_LIMIT_LIGHT, "grand %s: INS still fields 1 light armour" % String(mid), str(_count_kind(wg, CF.Team.INS, "armored_car")))
		check(_count_team(wg, CF.Team.US) == 2, "grand %s mrap: US fields the tank and one slot vehicle" % String(mid), str(_count_team(wg, CF.Team.US)))
		check(_count_team(wg, CF.Team.INS) <= 4, "grand %s: INS fleet stays at 4 vehicles" % String(mid), str(_count_team(wg, CF.Team.INS)))

	# The light armour pick is one scout car, with no MRAP added to the slot.
	var w2: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_GRAND, ["rifle", "rifle", "rifle", "rifle", "light_armour"])
	check(_count_kind(w2, CF.Team.US, "mrap") == 0, "light armour pick fields no US MRAP", str(_count_kind(w2, CF.Team.US, "mrap")))
	check(_count_kind(w2, CF.Team.US, "armored_car") == 1, "light armour pick fields one US scout car", str(_count_kind(w2, CF.Team.US, "armored_car")))
	check(_count_team(w2, CF.Team.US) == 2, "light armour pick fields 2 US vehicles (tank + car)", str(_count_team(w2, CF.Team.US)))
	check(_over_limit(w2) == "", "light armour pick: no side is over a limit", _over_limit(w2))

	# Old saved group shelves each load as one MRAP.
	for old_id in ["armored", "tank_mrap", "tank_only"]:
		var w3: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_GRAND, ["rifle", "rifle", "rifle", "rifle", String(old_id)])
		check(_count_kind(w3, CF.Team.US, "mrap") == 1 and _count_team(w3, CF.Team.US) == 2, "old %s shelf loads as one MRAP" % String(old_id), "%d mrap / %d total" % [_count_kind(w3, CF.Team.US, "mrap"), _count_team(w3, CF.Team.US)])
		check(_over_limit(w3) == "", "old %s shelf: no side is over a limit" % String(old_id), _over_limit(w3))

	# The limit is per side. The map fleet of one side does not spend the other
	# side's allowance.
	var w4: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_GRAND)
	var us_mrap: int = _count_kind(w4, CF.Team.US, "mrap")
	var ins_light: int = _count_kind(w4, CF.Team.INS, "armored_car")
	check(us_mrap == CFLoadouts.ARMOUR_LIMIT_MRAP and ins_light == CFLoadouts.ARMOUR_LIMIT_LIGHT, "both map fleets hold their own limit at once", "%d and %d" % [us_mrap, ins_light])

	# A skirmish carries the same armour as a grand battle (buffy, m2329).
	var w5: SimWorld = _world(CFMaps.DISTRICT_ID, CF.SIZE_SKIRMISH)
	check(_count_team(w5, CF.Team.US) == 4, "skirmish: US fields 4 vehicles", str(_count_team(w5, CF.Team.US)))
	check(_count_team(w5, CF.Team.INS) == 4, "skirmish: INS fields 4 vehicles", str(_count_team(w5, CF.Team.INS)))
	check(_over_limit(w5) == "", "skirmish: no side is over a limit", _over_limit(w5))

	# A map asking for more than the limit is clamped.
	var raw: Array = [
		{"kind": "mrap", "pos": Vector2.ZERO}, {"kind": "mrap", "pos": Vector2.ZERO},
		{"kind": "mrap", "pos": Vector2.ZERO}, {"kind": "armored_car", "pos": Vector2.ZERO},
		{"kind": "armored_car", "pos": Vector2.ZERO}
	]
	var allow: Array = CFWorldScenario._allowed_armour(raw, [])
	check(allow.size() == 3, "a map listing 3 MRAP and 2 scout cars keeps 2 and 1", str(allow.size()))
	var allow2: Array = CFWorldScenario._allowed_armour([{"kind": "mrap", "pos": Vector2.ZERO}], ["mrap", "mrap"])
	check(allow2.is_empty(), "a side already at the MRAP limit gets no more", str(allow2.size()))

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	# The suite quits on its own, so a batch run does not wait on it after the
	# last check. It used to print its result and then keep running.
	quit(0 if failed == 0 else 1)
