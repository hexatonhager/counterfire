extends SceneTree
## Step 1/2 map kit gate: prop-owned cover, Old District block layout, named
## building plans, guard posts and road speed built but off by default.
## No nav grid or map spot data is changed.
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
	check(props.size() == 58, "Old District has 58 prop records", str(props.size()))
	check(covers.size() == props.size(), "Old District cover list is built from its props", str(covers.size()))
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
	check(String((covers[0] as Dictionary)["kind"]) == "stall" and (covers[0] as Dictionary)["rect"] == Rect2(1048, 620, 64, 40), "Old District first cover is the lane stall")
	check(String((covers[57] as Dictionary)["kind"]) == "barrier" and (covers[57] as Dictionary)["rect"] == Rect2(1420, 838, 90, 20), "Old District last cover is the bypass barrier")

	# Step 2 layout: four tight blocks, four named plans, target coverage.
	var blds: Array = md_d.get("buildings", []) as Array
	check(blds.size() == 31, "Old District has 31 buildings in block rows", str(blds.size()))
	var plans: Dictionary = {}
	var plan_ok: bool = true
	var b_area: float = 0.0
	for be in blds:
		var e: Dictionary = be as Dictionary
		var pl: String = String(e.get("plan", "standard"))
		plans[pl] = int(plans.get(pl, 0)) + 1
		if not pl in ["street_row_house", "corner_shop_yard", "two_storey_block", "courtyard_house"]:
			plan_ok = false
		b_area += (e["rect"] as Rect2).get_area()
	check(plan_ok and plans.size() == 4, "every Old District building uses one of four named plans", str(plans))
	check(int(plans.get("street_row_house", 0)) >= 10 and int(plans.get("corner_shop_yard", 0)) >= 1 and int(plans.get("two_storey_block", 0)) >= 2 and int(plans.get("courtyard_house", 0)) >= 1, "all four plans are present in the rows", str(plans))
	var wall_area: float = 0.0
	var stalls: int = 0
	var low_walls: int = 0
	for p in props:
		var kind: String = String((p as Dictionary)["kind"])
		var pr: Rect2 = (p as Dictionary)["rect"]
		if kind == "low_wall":
			wall_area += pr.get_area()
			low_walls += 1
		elif kind == "stall":
			stalls += 1
	var map_area: float = float(md_d["width"]) * float(md_d["height"])
	var cover_pct: float = 100.0 * (b_area + wall_area) / map_area
	check(cover_pct >= 35.0 and cover_pct <= 40.0, "buildings and walls cover 35 to 40 percent of Old District", "%.2f%% (%d walls)" % [cover_pct, low_walls])
	check(stalls == 3, "market lane has three stall records", str(stalls))

	# Each plan has its own room structure, stair and outer doors.
	var plan_seen: Dictionary = {}
	for be in blds:
		var e2: Dictionary = be as Dictionary
		var pl2: String = String(e2["plan"])
		if plan_seen.has(pl2):
			continue
		plan_seen[pl2] = true
		var pbd: CFBuilding = CFBuilding.new(e2["rect"], e2["house_id"], e2["name"], e2["short"], pl2)
		var outer_doors: int = 0
		for d in pbd.doors:
			if bool(d["outer"]):
				outer_doors += 1
		match pl2:
			"street_row_house":
				check(pbd.rooms.size() == 6 and outer_doors == 2 and pbd.stairs.has("kind"), "row house plan has three ground rooms, two outer doors and a stair")
			"corner_shop_yard":
				check(pbd.rooms.size() == 4 and outer_doors == 3, "corner shop plan has two ground rooms and three outer doors", str(outer_doors))
			"two_storey_block":
				check(pbd.rooms.size() == 8 and outer_doors == 2 and pbd.stairs.has("kind"), "two storey block plan has four ground rooms, front and back doors and a stair")
			"courtyard_house":
				var has_court: bool = false
				for rm in pbd.rooms:
					if String(rm.get("key", "")) == "courtyard":
						has_court = true
						break
				check(pbd.rooms.size() == 10 and outer_doors == 3 and has_court and pbd.stairs.has("kind"), "courtyard house plan has five ground rooms around a courtyard, three outer doors and a stair")

	# Guard posts live in map data and sit at the three objective sectors.
	var gps: Array = md_d.get("guard_posts", []) as Array
	check(gps.size() == 8, "Old District has eight guard posts in map data", str(gps.size()))
	var gp_ok: bool = true
	for gp0 in gps:
		var gp: Dictionary = gp0 as Dictionary
		var oi: int = int(gp.get("objective", -1))
		if not (gp.get("pos") is Vector2) or oi < 0 or oi >= 3 or float(gp.get("radius", 0.0)) <= 0.0:
			gp_ok = false
		elif (gp["pos"] as Vector2).distance_to(md_d["objectives"][oi]["pos"]) > 260.0:
			gp_ok = false
	check(gp_ok, "every guard post has a position, radius and valid objective sector")

	check(not bool(md_d.get("road_speed", false)) and not CFMapKit.road_speed_enabled(md_d), "Old District road speed switch is off by default")
	var all_off: bool = true
	for mid in CFMaps.all_ids():
		if CFMapKit.road_speed_enabled(CFMaps.get_map(mid)):
			all_off = false
	check(all_off, "every map has road speed off by default")
	var roads_d: Array = CFMapKit.road_rects(md_d)
	check(roads_d.size() == 3 and (roads_d[0] as Rect2) == Rect2(0, 480, 1920, 120), "Old District declares main road, market lane and south bypass", str(roads_d))
	check((roads_d[1] as Rect2) == Rect2(1040, 600, 140, 260) and (roads_d[2] as Rect2) == Rect2(200, 860, 1520, 72), "Old District extra roads are the market lane and south bypass")
	check(CFMapKit.road_rects(CFMaps.get_map(CFMaps.CITADEL_ID)).size() == 4, "Citadel Quarter road list has the main road and three side roads")
	check(CFMapKit.road_rects(CFMaps.get_map(CFMaps.GRAND_ID)).size() == 6, "Grand Citadel road list has six roads")

	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)
	var wd: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, loadout)
	wd.ai_enabled = false
	check(wd.road_rects.is_empty(), "Old District world has no active road speed by default")
	check(wd.covers.size() == 58 and int(wd.covers[0].get("prop_id", -1)) == 0 and int(wd.covers[57].get("prop_id", -1)) == 57, "Old District world loads 58 prop-owned covers with their prop index")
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
	check(w_on.road_rects.size() == 3, "opting in gives the world its three road rectangles", str(w_on.road_rects.size()))
	check(absf(w_on._soldier_terrain_slow(Vector2(1000, 540)) - CFMapKit.ROAD_INFANTRY_MULT) < 0.0001, "infantry on an opted-in main road gets +10%", str(w_on._soldier_terrain_slow(Vector2(1000, 540))))
	check(absf(w_on._soldier_terrain_slow(Vector2(1110, 830)) - CFMapKit.ROAD_INFANTRY_MULT) < 0.0001, "infantry on the opted-in market lane gets +10%", str(w_on._soldier_terrain_slow(Vector2(1110, 830))))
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
	print("COVERAGE: %.2f%%  BUILDINGS: %d  WALLS: %d  STALLS: %d" % [cover_pct, blds.size(), low_walls, stalls])
	print("CHECKS: %d   FAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
