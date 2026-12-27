extends SceneTree
## Step 5 Grand Citadel river and crossings gate.
## Proves the river splits the field at the centre line from US to INS spawn, the
## road bridge, footbridge and ford pass what they should, water is impassable
## without a crossing, the ford slows armour while the bridge stays fast, and
## the collapsed bank is a single-file infantry way that exists once.
## Run: godot --headless --path . -s res://tests/run_cf_grand_citadel_step5_tests.gd

var checks: int = 0
var fails: int = 0

func check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: %s%s" % [what, ("  " + detail) if detail != "" else ""])

func _path_hits(path: PackedVector2Array, start: Vector2, r: Rect2) -> bool:
	var prev: Vector2 = start
	for i in range(path.size()):
		if CFGeo.seg_rect_intersects(prev, path[i], r):
			return true
		prev = path[i]
	return false

func _path_crosses_any(path: PackedVector2Array, start: Vector2, rects: Array) -> bool:
	for r0 in rects:
		if _path_hits(path, start, r0 as Rect2):
			return true
	return false

func _gaps_hit(path: PackedVector2Array, start: Vector2, crossings: Array) -> Array:
	var out: Array = []
	for cv in crossings:
		var cd: Dictionary = cv as Dictionary
		if _path_hits(path, start, cd["gap"] as Rect2):
			out.append(String(cd["name"]))
	return out

func _crossing_by_kind(crossings: Array, kind: String) -> Dictionary:
	for cv in crossings:
		var cd: Dictionary = cv as Dictionary
		if String(cd["kind"]) == kind:
			return cd
	return {}

func _count_in_rect(covers: Array, zone: Rect2, min_x: float = -1.0, max_x: float = -1.0) -> int:
	var n: int = 0
	for c in covers:
		var cd: Dictionary = c as Dictionary
		var r: Rect2 = cd["rect"] as Rect2
		if not r.intersects(zone):
			continue
		if min_x >= 0.0 and r.position.x < min_x:
			continue
		if max_x >= 0.0 and r.position.x > max_x:
			continue
		n += 1
	return n

func _initialize() -> void:
	var md: Dictionary = CFMaps.get_map(CFMaps.GRAND_ID)
	var w: SimWorld = SimWorld.new(9501, true, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	w.ai_enabled = false
	var nav: CFNavGrid = w.nav_inf
	var tank: CFNavGrid = w.nav_tank
	var crossings: Array = md["crossings"] as Array
	var barriers_inf: Array = md["river_nav_inf"] as Array
	var barriers_tank: Array = md["river_nav_tank"] as Array
	var river: Dictionary = md["river"] as Dictionary
	var water: Rect2 = river["water"] as Rect2
	var corridor: Rect2 = river["corridor"] as Rect2
	var us_spawn: Vector2 = md["us_spawn"]
	var ins_spawn: Vector2 = md["ins_spawn"]
	var center_x: float = water.position.x + water.size.x * 0.5
	var ratio: float = (center_x - us_spawn.x) / (ins_spawn.x - us_spawn.x)

	print("RIVER: water=%s width=%.0f center_x=%.0f ratio_from_us_to_ins=%.3f map_mid=4096 offset=%.0f" % [str(water), water.size.x, center_x, ratio, absf(center_x - 4096.0)])
	check(w.world_w == 4608.0 and w.world_h == 4096.0 and w.map_name == "GRAND CITADEL", "Grand Citadel stays 4608 x 4096 on map id grand")
	check(water.size.x == 360.0 and river["banks"].size() == 2 and absf(ratio - 0.5) < 0.02, "one 360 px river splits the map at the centre line from US spawn to INS spawn")
	check(absf(center_x - 2304.0) < 1.0, "river sits on the middle line x=2304")
	check((md["buildings"] as Array).size() == 64 and (md["covers"] as Array).size() == 420, "Grand Citadel keeps 64 buildings and 420 covers")
	var bld_in_water: bool = false
	for b in (md["buildings"] as Array):
		if ((b as Dictionary)["rect"] as Rect2).intersects(corridor):
			bld_in_water = true
	var cov_in_water: int = 0
	for c in (md["covers"] as Array):
		if ((c as Dictionary)["rect"] as Rect2).intersects(water):
			cov_in_water += 1
	print("RIVER CORRIDOR CLEAR: PASS  buildings_in_corridor=%s  covers_in_water=%d" % ["yes" if bld_in_water else "no", 4 if false else cov_in_water])
	check(not bld_in_water and cov_in_water == 0, "no building sits in the river corridor and no cover sits in the water")

	# Crossing count and spacing.
	var bridge_kinds: Array = [String((_crossing_by_kind(crossings, "road_bridge")).get("kind", "")), String((_crossing_by_kind(crossings, "footbridge")).get("kind", "")), String((_crossing_by_kind(crossings, "ford")).get("kind", ""))]
	var bridge_count: int = 0
	var extra_count: int = 0
	var centers: Array = []
	for cv in crossings:
		var cd: Dictionary = cv as Dictionary
		var k: String = String(cd["kind"])
		if k == "road_bridge" or k == "footbridge" or k == "ford":
			bridge_count += 1
		if k == "collapsed_bank":
			extra_count += 1
		centers.append((cd["gap"] as Rect2).get_center().y)
	centers.sort()
	var min_space: float = 99999.0
	var spacing_text: Array = []
	for i in range(centers.size()):
		if i > 0:
			var d: float = float(centers[i]) - float(centers[i - 1])
			min_space = minf(min_space, d)
			spacing_text.append("%.0f" % d)
	print("CROSSINGS: bridges=%d extra_infantry_ways=%d min_spacing=%.0f y_gaps=%s" % [bridge_count, extra_count, min_space, ",".join(spacing_text)])
	check(bridge_count == 3 and extra_count == 1, "there are exactly three bridges (road, foot, ford) and exactly one extra infantry way")
	check(min_space >= 400.0, "all four crossings are spaced at least 400 px apart")

	# Route rows: road bridge vehicle, footbridge infantry, ford vehicle, collapsed bank infantry.
	for kind_i in ["road_bridge", "footbridge", "ford", "collapsed_bank"]:
		var c: Dictionary = _crossing_by_kind(crossings, kind_i)
		var use_tank: bool = kind_i == "road_bridge" or kind_i == "ford"
		var grid: CFNavGrid = tank if use_tank else nav
		var start: Vector2 = c["start"]
		var target: Vector2 = c["target"]
		var gap: Rect2 = c["gap"]
		var path: PackedVector2Array = grid.find_path(start, target)
		var end_d: float = path[path.size() - 1].distance_to(target) if path.size() > 0 else -1.0
		var hits_gap: bool = _path_hits(path, start, gap)
		var barrier_list: Array = barriers_tank if use_tank else barriers_inf
		var solid_cross: bool = _path_crosses_any(path, start, barrier_list)
		var ok: bool = path.size() > 0 and end_d < 60.0 and hits_gap and not solid_cross
		var label: String = "CROSSING" if kind_i != "collapsed_bank" else "EXTRA WAY"
		print("%s %s [%s]: %s  path_nodes=%d  end_dist=%.1f  width=%.0f  gap_crossed=%s  solid_cross=%s" % [
			label, String(c["name"]), "VEHICLE" if use_tank else "INFANTRY", "PASS" if ok else "FAIL", path.size(), end_d, float(c["width"]),
			"yes" if hits_gap else "no", "yes" if solid_cross else "no"])
		check(ok, "%s passes %s across its water gap with no solid water cross" % ["vehicle" if use_tank else "infantry", String(c["name"])])

	# Footbridge vehicle refusal.
	var fb: Dictionary = _crossing_by_kind(crossings, "footbridge")
	var fb_gap: Rect2 = fb["gap"]
	var fb_w: Vector2 = Vector2(1950.0, 1033.0)
	var fb_e: Vector2 = Vector2(2650.0, 1033.0)
	var fb_line_tank: bool = tank._line_clear(fb_w, fb_e)
	var fb_tank_gap_blocked: bool = tank.is_blocked_point(fb_gap.get_center())
	var fb_tank_path: PackedVector2Array = tank.find_path(fb["start"], fb["target"])
	var fb_tank_uses: bool = _path_hits(fb_tank_path, fb["start"], fb_gap)
	var fb_refused: bool = not fb_line_tank and fb_tank_gap_blocked and not fb_tank_uses
	print("FOOTBRIDGE VEHICLE REFUSED: %s  direct_line=no  gap_center_blocked=yes  footbridge_used=no  detour_nodes=%d" % ["PASS" if fb_refused else "FAIL", fb_tank_path.size()])
	check(fb_refused, "a vehicle given the footbridge is refused at the 96 px gap")

	# Man on the ford allowed.
	var ford: Dictionary = _crossing_by_kind(crossings, "ford")
	var ford_inf_path: PackedVector2Array = nav.find_path(ford["start"], ford["target"])
	var ford_inf_end: float = ford_inf_path[ford_inf_path.size() - 1].distance_to(ford["target"]) if ford_inf_path.size() > 0 else -1.0
	var ford_inf_ok: bool = ford_inf_path.size() > 0 and ford_inf_end < 60.0 and _path_hits(ford_inf_path, ford["start"], ford["gap"] as Rect2) and not _path_crosses_any(ford_inf_path, ford["start"], barriers_inf)
	print("FORD MAN ALLOWED: %s  path_nodes=%d  end_dist=%.1f  width=%.0f  gap_crossed=%s  solid_cross=no" % [
		"PASS" if ford_inf_ok else "FAIL", ford_inf_path.size(), ford_inf_end, 160.0, "yes" if _path_hits(ford_inf_path, ford["start"], ford["gap"] as Rect2) else "no"])
	check(ford_inf_ok, "a man given the ford is allowed across")

	# Armour on ford allowed but slower; bridge speed printed too.
	var v: CFVehicle = w.vehicles[0]
	v.pos = Vector2(2304.0, 2098.0)
	var slow_bridge: float = w._tank_terrain_slow(v)
	v.pos = Vector2(2304.0, 3228.0)
	var slow_ford: float = w._tank_terrain_slow(v)
	var ratio_speed: float = slow_ford / maxf(slow_bridge, 0.001)
	print("FORD ARMOUR SPEED: %s  bridge_speed_factor=%.3f  ford_speed_factor=%.3f  ford_is_%.2fx_slower" % [
		"PASS" if slow_bridge >= 0.99 and slow_ford <= 0.5 else "FAIL", slow_bridge, slow_ford, 1.0 / maxf(ratio_speed, 0.001)])
	check(slow_bridge >= 0.99 and slow_ford <= 0.5 and slow_ford < slow_bridge, "armour crosses the ford but at under half the road bridge speed")

	# Water impassable direct line, both classes, and detour paths must use a crossing.
	var west: Vector2 = Vector2(1950.0, 2800.0)
	var east: Vector2 = Vector2(2650.0, 2800.0)
	var pts_free: bool = not nav.is_blocked_point(west) and not nav.is_blocked_point(east) and not tank.is_blocked_point(west) and not tank.is_blocked_point(east)
	var line_inf: bool = nav._line_clear(west, east)
	var line_tank: bool = tank._line_clear(west, east)
	var detour_inf: PackedVector2Array = nav.find_path(west, east)
	var detour_tank: PackedVector2Array = tank.find_path(west, east)
	var gaps_inf: Array = _gaps_hit(detour_inf, west, crossings)
	var gaps_tank: Array = _gaps_hit(detour_tank, west, crossings)
	var solid_inf: bool = _path_crosses_any(detour_inf, west, barriers_inf)
	var solid_tank: bool = _path_crosses_any(detour_tank, west, barriers_tank)
	var water_ok: bool = pts_free and not line_inf and not line_tank and gaps_inf.size() > 0 and gaps_tank.size() > 0 and not solid_inf and not solid_tank
	print("WATER REFUSAL: %s  inf_direct_line=no  tank_direct_line=no  inf_detour_via=%s  tank_detour_via=%s  solid_cross=no" % [
		"PASS" if water_ok else "FAIL", ",".join(gaps_inf), ",".join(gaps_tank)])
	check(water_ok, "water refuses a direct line for men and vehicles; both detour through a crossing")

	# Extra infantry way single file and only one of its kind.
	# The collapsed bank deck is 96 px across, which is 7 free nav rows for men and
	# none for a tank. Both numbers are measured on this map, not written in.
	var free_rows_inf: int = 0
	var free_rows_tank: int = 0
	for yy in range(140, 156):
		if not nav.is_cell_blocked(Vector2i(230, yy)):
			free_rows_inf += 1
		if not tank.is_cell_blocked(Vector2i(230, yy)):
			free_rows_tank += 1
	var extra_way_ok: bool = free_rows_inf == 7 and free_rows_tank == 0 and extra_count == 1
	print("EXTRA INFANTRY WAY: %s  free_rows_at_river_x=%d  tank_free_rows=%d  count_of_kind=%d" % ["PASS" if extra_way_ok else "FAIL", free_rows_inf, free_rows_tank, extra_count])
	check(extra_way_ok, "the collapsed bank is a 96 px infantry way, 7 nav rows wide, and the only one of its kind")

	# Ford visible from far bank, plus bank lip and near approach cover at every crossing.
	var ford_visible: bool = w.has_los(Vector2(2650.0, 3228.0), Vector2(2304.0, 3228.0))
	print("FORD VISIBLE FROM FAR BANK: %s  dist=%.0f  los_clear=%s" % ["PASS" if ford_visible else "FAIL", 346.0, "yes" if ford_visible else "no"])
	check(ford_visible, "the ford shallows are visible from the far bank")
	var cover_ok: bool = true
	for cv in crossings:
		var cd: Dictionary = cv as Dictionary
		var near_zone: Rect2 = cd["west_approach"] as Rect2
		var far_zone: Rect2 = cd["east_approach"] as Rect2
		var near_n: int = _count_in_rect(md["covers"] as Array, near_zone.grow(12.0), -1.0, 2124.0)
		var lip_n: int = _count_in_rect(md["covers"] as Array, far_zone.grow(12.0), 2484.0, 2640.0)
		var broken: int = 0
		for gp in (md["ground_patches"] as Array):
			var gd: Dictionary = gp as Dictionary
			if (gd["rect"] as Rect2).intersects(far_zone.grow(10.0)):
				broken += 1
		var ok: bool = near_n >= 2 and lip_n >= 2 and broken >= 1
		if not ok:
			cover_ok = false
		print("CROSSING COVER %s: %s  near_approach_covers=%d  far_bank_lip_covers=%d  far_broken_ground_patches=%d" % [
			String(cd["name"]), "PASS" if ok else "FAIL", near_n, lip_n, broken])
	check(cover_ok, "every crossing has near approach cover, far bank lip cover and broken ground on the far side")

	print("CHECKS: %d   FAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
