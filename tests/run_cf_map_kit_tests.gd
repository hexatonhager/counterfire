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
	var md_c: Dictionary = CFMaps.get_map(CFMaps.CITADEL_ID)
	check(CFMapKit.road_rects(md_c).size() == 10, "Citadel Quarter road list has the main road, side roads, gate access and service ring", str(CFMapKit.road_rects(md_c).size()))
	check(CFMapKit.road_rects(CFMaps.get_map(CFMaps.GRAND_ID)).size() == 6, "Grand Citadel road list has six roads")

	# Step 3 Citadel compound: thick perimeter wall, inner ring, two breaches, gatehouse,
	# covered yard, compound buildings with the four plans plus the command block, approach
	# cover, service ring road, one gate access road and guard posts on wall/gate/stairs.
	var comp: Dictionary = md_c.get("compound", {}) as Dictionary
	var covers_c: Array = md_c.get("covers", []) as Array
	var blds_c: Array = md_c.get("buildings", []) as Array
	check(not comp.is_empty(), "Citadel Quarter has compound metadata")
	var outer_b: Rect2 = comp.get("outer_bounds", Rect2())
	var outer_t: float = float(comp.get("outer_thickness", 0.0))
	var inner_b: Rect2 = comp.get("inner_bounds", Rect2())
	var inner_t: float = float(comp.get("inner_thickness", 0.0))
	check(outer_b == Rect2(1620, 1600, 860, 880) and outer_t >= 30.0 and inner_b == Rect2(1850, 1830, 400, 420) and inner_t >= 20.0 and inner_b.encloses(outer_b.grow(-outer_t)) == false, "Citadel compound has a thick outer wall and an inner wall ring inside it", "outer_t=%.0f inner_t=%.0f" % [outer_t, inner_t])
	var outer_walls: Array = comp.get("outer_walls", []) as Array
	var inner_walls: Array = comp.get("inner_walls", []) as Array
	check(outer_walls.size() == 7 and inner_walls.size() == 7, "Citadel compound wall records cover the outer perimeter and inner ring segments", "outer=%d inner=%d" % [outer_walls.size(), inner_walls.size()])
	var breaches: Array = comp.get("breaches", []) as Array
	var breach_ok: bool = breaches.size() == 2
	var breach_detail: String = ""
	for be in breaches:
		var bd: Dictionary = be as Dictionary
		var og: Rect2 = bd["outer_gap"]
		var ig: Rect2 = bd["inner_gap"]
		var gap_w: float = float(bd.get("gap_width", 0.0))
		if gap_w != 30.0 or og.size.y != 30.0 or ig.size.y != 30.0:
			breach_ok = false
			breach_detail += "gap width "
		for ow in outer_walls:
			if (ow as Rect2).intersects(og.grow(-0.5)):
				breach_ok = false
				breach_detail += "outer wall blocks gap "
		for iw in inner_walls:
			if (iw as Rect2).intersects(ig.grow(-0.5)):
				breach_ok = false
				breach_detail += "inner wall blocks gap "
	check(breach_ok, "Citadel compound has two 30 px breach points cut through both outer wall and inner ring", breach_detail)
	var outer_wall_cover_ok: bool = true
	var inner_wall_cover_ok: bool = true
	for ow2 in outer_walls:
		var found_o: bool = false
		for c in covers_c:
			if String((c as Dictionary)["kind"]) == "low_wall" and bool((c as Dictionary)["blocks_move"]) and ((c as Dictionary)["rect"] as Rect2) == (ow2 as Rect2):
				found_o = true
				break
		if not found_o:
			outer_wall_cover_ok = false
	for iw2 in inner_walls:
		var found_i: bool = false
		for c in covers_c:
			if String((c as Dictionary)["kind"]) == "low_wall" and bool((c as Dictionary)["blocks_move"]) and ((c as Dictionary)["rect"] as Rect2) == (iw2 as Rect2):
				found_i = true
				break
		if not found_i:
			inner_wall_cover_ok = false
	check(outer_wall_cover_ok and inner_wall_cover_ok, "every outer wall and inner ring segment is solid blocking cover in the map cover list")
	var gh: Dictionary = comp.get("gatehouse", {}) as Dictionary
	var gh_towers: Array = gh.get("towers", []) as Array
	var gate_r: Rect2 = gh.get("gate_rect", Rect2())
	var yard_r: Rect2 = gh.get("yard_rect", Rect2())
	var gate_clear: bool = gate_r.size.x >= 90.0 and yard_r.size.x >= 200.0 and outer_b.encloses(yard_r)
	for tw in gh_towers:
		if (tw as Rect2).intersects(gate_r.grow(-0.5)):
			gate_clear = false
	check(gh_towers.size() == 2 and gate_clear, "Citadel gatehouse has two towers framing a passable gate and a walled covered yard behind it", "gate=%.0f yard=%.0f" % [gate_r.size.x, yard_r.size.x])
	var comp_blds: Array = []
	var comp_plans: Dictionary = {}
	var cb_entry: Dictionary = {}
	for be2 in blds_c:
		var con: Dictionary = be2 as Dictionary
		var cr: Rect2 = con["rect"]
		if outer_b.has_point(cr.get_center()):
			comp_blds.append(con)
			var pl_c: String = String(con.get("plan", "standard"))
			comp_plans[pl_c] = int(comp_plans.get(pl_c, 0)) + 1
			if pl_c == "command_block":
				cb_entry = con
	var plans_ok: bool = comp_plans.has("street_row_house") and comp_plans.has("corner_shop_yard") and comp_plans.has("two_storey_block") and comp_plans.has("courtyard_house") and comp_plans.has("command_block")
	check(comp_blds.size() == 6 and plans_ok, "compound has six buildings using the four named plans plus the command block", str(comp_plans))
	check(not cb_entry.is_empty() and (cb_entry["rect"] as Rect2) == Rect2(1900, 2044, 300, 180), "command block sits inside the inner ring")
	if not cb_entry.is_empty():
		var cb_b: CFBuilding = CFBuilding.new(cb_entry["rect"], cb_entry["house_id"], cb_entry["name"], cb_entry["short"], "command_block")
		var cb_stairs: int = 0
		var cb_floors: int = 0
		var cb_roofs: int = 0
		var cb_flat: bool = false
		var cb_roof_mat: String = ""
		for p in cb_b.parts:
			var pk: String = String(p["kind"])
			if pk == "stairs":
				cb_stairs += 1
			elif pk == "floor":
				cb_floors += 1
			elif pk == "roof":
				cb_roofs += 1
				cb_roof_mat = String(p["material"])
				cb_flat = bool(p.get("flat", false))
		var cb_outer_doors: int = 0
		for dd in cb_b.doors:
			if bool(dd["outer"]):
				cb_outer_doors += 1
		check(cb_b.plan_id == "command_block" and cb_b.rooms.size() == 8 and cb_stairs == 2 and cb_floors == 8 and cb_roofs == 1 and cb_flat and cb_roof_mat == "concrete" and cb_outer_doors == 3, "command block is two-storey with a flat concrete roof and two stair wells", "rooms=%d stairs=%d floors=%d roof=%s flat=%s doors=%d" % [cb_b.rooms.size(), cb_stairs, cb_floors, cb_roof_mat, str(cb_flat), cb_outer_doors])
		var cb_ys: Dictionary = {}
		for sp in cb_b.parts:
			if String(sp["kind"]) == "stairs":
				cb_ys[int(round((sp["pos"] as Vector2).y))] = true
		check(cb_ys.size() == 1, "command block two stair wells sit side by side on the roof stair line", str(cb_ys.keys()))
	var extra_c: Array = md_c["extra_roads"] as Array
	var gate_access: Rect2 = comp.get("access_road", Rect2())
	var ring_roads: Array = comp.get("service_road", []) as Array
	check(gate_access == Rect2(2000, 1580, 100, 170) and extra_c.has(gate_access), "Citadel gate access road is declared from the main road through the gate")
	var ring_ok: bool = ring_roads.size() == 4
	for rr2 in ring_roads:
		if not outer_b.encloses(rr2 as Rect2) or not extra_c.has(rr2):
			ring_ok = false
	check(ring_ok, "Citadel service road forms a loop round the inner ring in map roads", str(ring_roads.size()))
	var outer_roads_blocked: bool = true
	for ex in extra_c:
		var er: Rect2 = ex as Rect2
		if er == gate_access or ring_roads.has(er):
			continue
		if er.intersects(outer_b):
			outer_roads_blocked = false
	check(outer_roads_blocked, "no side road enters the compound; only the gate access road reaches it")
	var approach_covers: int = 0
	for c2 in covers_c:
		var cd: Dictionary = c2 as Dictionary
		var cr2: Rect2 = cd["rect"]
		if (String(cd["kind"]) == "sandbags" or String(cd["kind"]) == "crates" or String(cd["kind"]) == "barrier" or String(cd["kind"]) == "drums") and bool(cd["blocks_move"]) and not cr2.intersects(outer_b) and outer_b.grow(260.0).intersects(cr2):
			approach_covers += 1
	check(approach_covers >= 8, "Citadel compound approaches have outside staging cover on west, east and gate sides", str(approach_covers))
	var cgps: Array = md_c.get("guard_posts", []) as Array
	var gp_names: Dictionary = {}
	var cgp_ok: bool = cgps.size() == 9
	for gp_c in cgps:
		var gpc: Dictionary = gp_c as Dictionary
		gp_names[String(gpc.get("name", ""))] = gpc.get("pos", Vector2.ZERO)
		var oi_c: int = int(gpc.get("objective", -1))
		if not (gpc.get("pos") is Vector2) or oi_c < 0 or oi_c >= 4 or float(gpc.get("radius", 0.0)) <= 0.0 or not outer_b.grow(120.0).has_point(gpc["pos"]):
			cgp_ok = false
	var stairs_meta: Array = (comp.get("command_block", {}) as Dictionary).get("stairs", []) as Array
	var stair_posts: int = 0
	for gp_n in gp_names.keys():
		if String(gp_n).contains("WALL"):
			continue
		if String(gp_n) == "GATEHOUSE" and (gp_names[gp_n] as Vector2).distance_to(gate_r.get_center()) <= 80.0:
			continue
		stair_posts += 1
	check(cgp_ok and gp_names.has("GATEHOUSE") and stair_posts == 2 and stairs_meta.size() == 2, "Citadel guard posts sit on the wall line, at the gatehouse and on both command roof stairs", str(gp_names.keys()))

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
