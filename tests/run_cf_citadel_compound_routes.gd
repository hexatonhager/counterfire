extends SceneTree
## Step 3 Citadel compound walk/path gate.
## Proves a squad path reaches the centre through each breach point and through
## the gatehouse + covered yard, that solid wall cannot be crossed, and that the
## 30 px breaches pass infantry in single file but stop vehicles.
## Run: godot --headless --path . -s res://tests/run_cf_citadel_compound_routes.gd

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

func _point_free(nav: CFNavGrid, p: Vector2) -> bool:
	return not nav.is_blocked_point(p)

func _initialize() -> void:
	var md: Dictionary = CFMaps.get_map(CFMaps.CITADEL_ID)
	var comp: Dictionary = md["compound"] as Dictionary
	var center: Vector2 = comp["center"]
	var w: SimWorld = SimWorld.new(9901, true, "us_army", "insurgents", false, false, 1, CFMaps.CITADEL_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	w.ai_enabled = false
	var nav: CFNavGrid = w.nav_inf
	var tank: CFNavGrid = w.nav_tank
	var outer_walls: Array = comp["outer_walls"] as Array
	var inner_walls: Array = comp["inner_walls"] as Array
	var solid_walls: Array = []
	for r0 in outer_walls:
		solid_walls.append(r0)
	for r1 in inner_walls:
		solid_walls.append(r1)

	# Breach routes: outer approach -> outer breach gap -> service road -> inner ring gap -> centre.
	for b_v in (comp["breaches"] as Array):
		var b: Dictionary = b_v as Dictionary
		var start: Vector2 = b["approach"]
		var name: String = String(b["name"])
		check(_point_free(nav, start), name + " outer approach point is free", str(start))
		var path: PackedVector2Array = nav.find_path(start, center)
		var path_ok: bool = path.size() > 0 and path[path.size() - 1].distance_to(center) < 60.0
		var hits_outer: bool = _path_hits(path, start, b["outer_gap"] as Rect2)
		var hits_inner: bool = _path_hits(path, start, b["inner_gap"] as Rect2)
		var hits_solid: bool = _path_crosses_any(path, start, solid_walls)
		var ok: bool = path_ok and hits_outer and hits_inner and not hits_solid
		print("ROUTE %s: %s  path_nodes=%d  end_dist=%.1f  outer_gap=%s  inner_gap=%s  solid_wall_cross=%s" % [
			name, "PASS" if ok else "FAIL", path.size(),
			(path[path.size() - 1].distance_to(center) if path.size() > 0 else -1.0),
			"yes" if hits_outer else "no", "yes" if hits_inner else "no", "yes" if hits_solid else "no"])
		check(ok, name + " squad path reaches the centre through outer and inner breach gaps without crossing solid wall")

	# Gatehouse route: main road -> gate opening -> covered yard -> inner north gate -> centre.
	var gh: Dictionary = comp["gatehouse"] as Dictionary
	var gate_start: Vector2 = gh["approach"]
	check(_point_free(nav, gate_start), "gatehouse main-road approach point is free", str(gate_start))
	var gate_path: PackedVector2Array = nav.find_path(gate_start, center)
	var gate_path_ok: bool = gate_path.size() > 0 and gate_path[gate_path.size() - 1].distance_to(center) < 60.0
	var hits_gate: bool = _path_hits(gate_path, gate_start, gh["gate_rect"] as Rect2)
	var hits_yard: bool = _path_hits(gate_path, gate_start, gh["yard_rect"] as Rect2)
	var hits_inner_gate: bool = _path_hits(gate_path, gate_start, gh["inner_gate"] as Rect2)
	var gate_solid: bool = _path_crosses_any(gate_path, gate_start, solid_walls)
	var gate_ok: bool = gate_path_ok and hits_gate and hits_yard and hits_inner_gate and not gate_solid
	print("ROUTE GATEHOUSE: %s  path_nodes=%d  end_dist=%.1f  gate=%s  covered_yard=%s  inner_gate=%s  solid_wall_cross=%s" % [
		"PASS" if gate_ok else "FAIL", gate_path.size(),
		(gate_path[gate_path.size() - 1].distance_to(center) if gate_path.size() > 0 else -1.0),
		"yes" if hits_gate else "no", "yes" if hits_yard else "no", "yes" if hits_inner_gate else "no", "yes" if gate_solid else "no"])
	check(gate_ok, "gatehouse squad path reaches the centre through gate opening, covered yard and inner north gate")

	# Solid wall cannot be crossed: direct line through the west solid wall is rejected and
	# the only route detours through a breach/gate without crossing any solid wall segment.
	var wall_out: Vector2 = Vector2(1560, 1900)
	var wall_in: Vector2 = Vector2(1700, 1900)
	check(_point_free(nav, wall_out) and _point_free(nav, wall_in), "solid wall test points are free on both sides", "%s %s" % [str(wall_out), str(wall_in)])
	var line_ok: bool = nav._line_clear(wall_out, wall_in)
	var wall_path: PackedVector2Array = nav.find_path(wall_out, center)
	var wall_path_ok: bool = wall_path.size() > 0 and wall_path[wall_path.size() - 1].distance_to(center) < 60.0
	var wall_cross: bool = _path_crosses_any(wall_path, wall_out, solid_walls)
	var solid_ok: bool = not line_ok and wall_path_ok and not wall_cross
	print("ROUTE SOLID WALL: %s  direct_line_clear=%s  detour_path_nodes=%d  solid_wall_cross=%s" % [
		"PASS" if solid_ok else "FAIL", "yes" if line_ok else "no", wall_path.size(), "yes" if wall_cross else "no"])
	check(solid_ok, "solid wall blocks direct path; path to centre must detour through a breach or gate and crosses no solid wall")

	# Wall thickness/breach infantry single-file vs vehicle stop checks.
	var breach_inf_ok: bool = true
	var breach_tank_blocked: bool = true
	var breach_inner_inf_ok: bool = true
	var breach_inner_tank_blocked: bool = true
	var detail: String = ""
	for b2_v in (comp["breaches"] as Array):
		var b2: Dictionary = b2_v as Dictionary
		var og: Rect2 = b2["outer_gap"]
		var ig: Rect2 = b2["inner_gap"]
		var oc: Vector2 = og.get_center()
		var ic: Vector2 = ig.get_center()
		if nav.is_blocked_point(oc) or not nav._line_clear(oc - Vector2(60, 0), oc + Vector2(60, 0)):
			breach_inf_ok = false
			detail += "%s outer inf blocked; " % String(b2["id"])
		if not tank.is_blocked_point(oc) or tank._line_clear(oc - Vector2(60, 0), oc + Vector2(60, 0)):
			breach_tank_blocked = false
			detail += "%s outer tank passes; " % String(b2["id"])
		if nav.is_blocked_point(ic) or not nav._line_clear(ic - Vector2(60, 0), ic + Vector2(60, 0)):
			breach_inner_inf_ok = false
			detail += "%s inner inf blocked; " % String(b2["id"])
		if not tank.is_blocked_point(ic) or tank._line_clear(ic - Vector2(60, 0), ic + Vector2(60, 0)):
			breach_inner_tank_blocked = false
			detail += "%s inner tank passes; " % String(b2["id"])
	check(breach_inf_ok and breach_inner_inf_ok, "infantry grid has a single-file opening through every outer and inner breach gap", detail)
	check(breach_tank_blocked and breach_inner_tank_blocked, "vehicle grid is blocked at every outer and inner breach gap", detail)
	print("VEHICLE BREACH CHECK: inf_open=%s tank_blocked=%s" % [
		"yes" if (breach_inf_ok and breach_inner_inf_ok) else "no",
		"yes" if (breach_tank_blocked and breach_inner_tank_blocked) else "no"])

	# The gate itself must still pass a vehicle: 100 px opening clear of towers/yard walls.
	var tank_gate: PackedVector2Array = tank.find_path(gate_start, center)
	var tank_gate_ok: bool = tank_gate.size() > 0 and tank_gate[tank_gate.size() - 1].distance_to(center) < 80.0 and _path_hits(tank_gate, gate_start, gh["gate_rect"] as Rect2)
	print("VEHICLE GATE CHECK: %s  path_nodes=%d  gate=%s" % ["PASS" if tank_gate_ok else "FAIL", tank_gate.size(), "yes" if _path_hits(tank_gate, gate_start, gh["gate_rect"] as Rect2) else "no"])
	check(tank_gate_ok, "vehicle can path through the gatehouse opening to the centre, so the gate is the vehicle entrance")

	# Defender deployment holds guard posts rather than drifting to the centre.
	var wd: SimWorld = SimWorld.new(9902, true, "us_army", "insurgents", false, false, 1, CFMaps.CITADEL_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND)
	var ai_t: int = wd.ai_team()
	var on_post: int = 0
	var post_ids: Dictionary = {}
	for s in wd.soldiers:
		if s.team == ai_t and s.is_effective() and s.guard_post_id >= 0:
			on_post += 1
			post_ids[s.guard_post_id] = true
			check(s.pos.distance_to(s.guard_post_pos) <= s.guard_radius * 2.2 + 20.0, "guard post defender starts near the post", "%s dist=%.1f" % [String(md["guard_posts"][s.guard_post_id]["name"]), s.pos.distance_to(s.guard_post_pos)])
	print("GUARD POSTS: %d defenders on %d distinct posts of %d" % [on_post, post_ids.size(), (md["guard_posts"] as Array).size()])
	check(on_post == 9 and post_ids.size() == 9, "all nine Citadel guard posts (wall, gatehouse, command stairs) are filled in 32 vs 32 defense")

	print("ROUTES PASSED: %d/%d" % [checks - fails, checks])
	print("CHECKS: %d   FAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
