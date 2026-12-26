extends SceneTree
## Step 1 map kit gate: prop-owned cover, Old District cover conversion, and
## road speed built but off by default. No nav grid or map spot data is changed.
## Run: godot --headless --path . -s res://tests/run_cf_map_kit_tests.gd

var checks: int = 0
var fails: int = 0

func check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: %s%s" % [what, ("  " + detail) if detail != "" else ""])

func _initialize() -> void:
	var md_d: Dictionary = CFMaps.get_map(CFMaps.DISTRICT_ID)
	var props: Array = md_d.get("props", [])
	var covers: Array = md_d.get("covers", [])
	check(props.size() == 59, "Old District has 59 prop records", str(props.size()))
	check(covers.size() == 59, "Old District cover list is built from its props", str(covers.size()))
	var owned_ok: bool = true
	var flags_ok: bool = true
	for i in range(props.size()):
		var p: Dictionary = props[i] as Dictionary
		var p_cv: Dictionary = p.get("cover", {}) as Dictionary
		if not (p.get("rect") is Rect2) or p_cv.is_empty() or not p_cv.has("low") or not p_cv.has("tall"):
			owned_ok = false
			break
		if i < covers.size():
			var c: Dictionary = covers[i] as Dictionary
			if int(c.get("prop_id", -1)) != i or String(c["kind"]) != String(p["kind"]) or (c["rect"] as Rect2) != (p["rect"] as Rect2):
				flags_ok = false
			for key in ["low", "tall", "blocks_move", "tank_crush"]:
				if bool(c[key]) != bool(p_cv[key]):
					flags_ok = false
	check(owned_ok, "every Old District prop owns its cover flags")
	check(flags_ok, "Old District covers keep prop index, kind, rect and flags")
	check(String((covers[0] as Dictionary)["kind"]) == "barrier" and (covers[0] as Dictionary)["rect"] == Rect2(340, 460, 90, 20), "Old District first cover is unchanged")
	check(String((covers[58] as Dictionary)["kind"]) == "crates" and (covers[58] as Dictionary)["rect"] == Rect2(1700, 610, 48, 44), "Old District last cover is unchanged")
	check(not bool(md_d.get("road_speed", false)) and not CFMapKit.road_speed_enabled(md_d), "Old District road speed switch is off by default")
	var all_off: bool = true
	for mid in CFMaps.all_ids():
		if CFMapKit.road_speed_enabled(CFMaps.get_map(mid)):
			all_off = false
	check(all_off, "every map has road speed off by default")
	var roads_d: Array = CFMapKit.road_rects(md_d)
	check(roads_d.size() == 1 and (roads_d[0] as Rect2) == Rect2(0, 480, 1920, 120), "Old District still declares its one main road")
	check(CFMapKit.road_rects(CFMaps.get_map(CFMaps.CITADEL_ID)).size() == 4, "Citadel Quarter road list has the main road and three side roads")
	check(CFMapKit.road_rects(CFMaps.get_map(CFMaps.GRAND_ID)).size() == 6, "Grand Citadel road list has six roads")

	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)
	var wd: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, loadout)
	wd.ai_enabled = false
	check(wd.road_rects.is_empty(), "Old District world has no active road speed by default")
	check(wd.covers.size() == 59 and int(wd.covers[0].get("prop_id", -1)) == 0 and int(wd.covers[58].get("prop_id", -1)) == 58, "Old District world loads 59 prop-owned covers with their prop index")
	check(absf(wd._soldier_terrain_slow(Vector2(1000, 540)) - 1.0) < 0.0001, "infantry on the road keeps base speed while the switch is off", str(wd._soldier_terrain_slow(Vector2(1000, 540))))
	check(absf(wd._soldier_terrain_slow(Vector2(1000, 120)) - 1.0) < 0.0001, "infantry off the road keeps base speed", str(wd._soldier_terrain_slow(Vector2(1000, 120))))
	var tank: CFVehicle = wd.vehicles[0] if wd.vehicles.size() > 0 else null
	check(tank != null, "Old District world has a vehicle for the road check")
	if tank != null:
		tank.pos = Vector2(1000, 540)
		check(absf(wd._tank_terrain_slow(tank) - 1.0) < 0.0001, "vehicle on the road keeps base speed while the switch is off", str(wd._tank_terrain_slow(tank)))

	# Prove the built switch and both multipliers still work when a map opts in.
	# The map cache is changed for this one world, then restored before the test ends.
	md_d["road_speed"] = true
	var w_on: SimWorld = SimWorld.new(7713, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, loadout)
	md_d["road_speed"] = false
	check(w_on.road_rects.size() == 1, "opting in gives the world its road list")
	check(absf(w_on._soldier_terrain_slow(Vector2(1000, 540)) - CFMapKit.ROAD_INFANTRY_MULT) < 0.0001, "infantry on an opted-in road gets +10%", str(w_on._soldier_terrain_slow(Vector2(1000, 540))))
	check(absf(w_on._soldier_terrain_slow(Vector2(1000, 120)) - 1.0) < 0.0001, "infantry off an opted-in road keeps base speed", str(w_on._soldier_terrain_slow(Vector2(1000, 120))))
	var tank_on: CFVehicle = w_on.vehicles[0] if w_on.vehicles.size() > 0 else null
	if tank_on != null:
		tank_on.pos = Vector2(1000, 540)
		check(absf(w_on._tank_terrain_slow(tank_on) - CFMapKit.ROAD_VEHICLE_MULT) < 0.0001, "vehicle on an opted-in road gets +18%", str(w_on._tank_terrain_slow(tank_on)))
		tank_on.pos = Vector2(1000, 120)
		check(absf(w_on._tank_terrain_slow(tank_on) - 1.0) < 0.0001, "vehicle off an opted-in road keeps base speed", str(w_on._tank_terrain_slow(tank_on)))
	check(not CFMapKit.road_speed_enabled(CFMaps.get_map(CFMaps.DISTRICT_ID)), "road speed switch is restored off after the opt-in check")

	var wt: SimWorld = SimWorld.new(7712, true, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH)
	check(wt.road_rects.is_empty(), "Test Map builds no road speed list")
	check(absf(wt._soldier_terrain_slow(Vector2(640, 370)) - 1.0) < 0.0001, "Test Map road keeps base speed", str(wt._soldier_terrain_slow(Vector2(640, 370))))
	print("CHECKS: %d   FAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
