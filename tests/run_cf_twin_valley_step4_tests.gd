extends SceneTree
## Step 4 Twin Valley hills gate.
## Proves three infantry ways and two vehicle ways break the two ridges with no
## solid ridge barrier crossed, that dead-end yards still walk to a way round,
## that each ridge sees the valley while the valley cannot see a far ridge line,
## that hills slow vehicles, and that the higher spawn side has less near cover.
## Run: godot --headless --path . -s res://tests/run_cf_twin_valley_step4_tests.gd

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

func _gaps_hit(path: PackedVector2Array, start: Vector2, ways: Array) -> Array:
	var out: Array = []
	for wv in ways:
		var wd: Dictionary = wv as Dictionary
		if _path_hits(path, start, wd["gap"] as Rect2):
			out.append(String(wd["name"]))
	return out

func _covers_near(md: Dictionary, p: Vector2, radius: float) -> int:
	var n: int = 0
	for cv in (md["covers"] as Array):
		var c: Dictionary = cv as Dictionary
		var r: Rect2 = c["rect"] as Rect2
		if CFGeo.dist_to_rect(p, r) <= radius:
			n += 1
	return n

func _initialize() -> void:
	var md: Dictionary = CFMaps.get_map(CFMaps.VALLEY_ID)
	var w: SimWorld = SimWorld.new(9401, true, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	w.ai_enabled = false
	var nav: CFNavGrid = w.nav_inf
	var tank: CFNavGrid = w.nav_tank
	var barriers: Array = md["ridge_barriers"] as Array
	var ways: Array = md["valley_ways"] as Array
	var hills: Array = w.hills as Array
	check(w.world_w == 2560.0 and w.world_h == 1440.0 and w.map_name == "TWIN VALLEY", "Twin Valley stays 2560 x 1440 on map id valley")
	check(hills.size() == 4 and barriers.size() == 7, "Twin Valley carries hills and seven ridge barrier segments", "hills=%d barriers=%d" % [hills.size(), barriers.size()])
	check((md["road_rect"] as Rect2) == Rect2(0, 680, 2560, 120), "valley road stays a 120 px full-length road")

	# Road must stay open: no cover on the road band.
	var road_covers: int = 0
	for cv in (md["covers"] as Array):
		var c: Dictionary = cv as Dictionary
		if (c["rect"] as Rect2).intersects(md["road_rect"] as Rect2):
			road_covers += 1
	print("VALLEY ROAD CLEAR: %s  cover_on_road=%d  length=%.0f" % ["PASS" if road_covers == 0 else "FAIL", road_covers, (md["road_rect"] as Rect2).size.x])
	check(road_covers == 0, "valley road is open ground with no cover sitting on it")

	# Off-centre saddle and spawn elevation / cover asymmetry.
	var us_spawn: Vector2 = md["us_spawn"]
	var ins_spawn: Vector2 = md["ins_spawn"]
	var saddle_rect: Rect2 = (hills[3] as Dictionary)["rect"]
	var saddle_c: Vector2 = saddle_rect.get_center()
	var mid_x: float = 2560.0 * 0.5
	var off_centre: float = absf(saddle_c.x - mid_x)
	var line_off: float = CFGeo.seg_point_dist(us_spawn, ins_spawn, saddle_c)
	var us_h: float = CFWorldSight._hill_height_at(w, us_spawn)
	var ins_h: float = CFWorldSight._hill_height_at(w, ins_spawn)
	var us_near: int = _covers_near(md, us_spawn, 240.0)
	var ins_near: int = _covers_near(md, ins_spawn, 240.0)
	print("SADDLE: centre=(%.0f,%.0f) off_map_centre=%.0fpx off_spawn_line=%.0fpx" % [saddle_c.x, saddle_c.y, off_centre, line_off])
	check(off_centre >= 200.0 and line_off >= 20.0, "saddle sits off the map centre and off the straight spawn line")
	print("SPAWN GROUND: US=(%.0f,%.0f) height=%.2f covers_near=%.0fpx=%d | INS=(%.0f,%.0f) height=%.2f covers_near=%d" % [
		us_spawn.x, us_spawn.y, us_h, 240.0, us_near, ins_spawn.x, ins_spawn.y, ins_h, ins_near])
	check(us_h > ins_h, "US spawn is on the higher ground")
	check(us_near >= 1 and ins_near > us_near, "higher US spawn has fewer near covers than the low INS spawn; both have a start pocket")
	var spawn_free: bool = true
	for p in (md["us_spawn_points"] as Array):
		if nav.is_blocked_point(p as Vector2):
			spawn_free = false
	for p2 in (md["ins_spawn_points"] as Array):
		if nav.is_blocked_point(p2 as Vector2):
			spawn_free = false
	print("SPAWN POINTS FREE: %s  us=%d ins=%d" % ["PASS" if spawn_free else "FAIL", (md["us_spawn_points"] as Array).size(), (md["ins_spawn_points"] as Array).size()])
	check(spawn_free, "every spawn point of both start pockets is free on the infantry grid")

	# Ways over the ridges: 3 infantry, 2 vehicle.
	for way_v in ways:
		var way: Dictionary = way_v as Dictionary
		var kind: String = String(way["kind"])
		var start: Vector2 = way["start"]
		var target: Vector2 = way["target"]
		var gap: Rect2 = way["gap"]
		var grid: CFNavGrid = tank if kind == "vehicle" else nav
		var free_ok: bool = not grid.is_blocked_point(start) and not grid.is_blocked_point(target)
		var path: PackedVector2Array = grid.find_path(start, target)
		var path_ok: bool = path.size() > 0 and path[path.size() - 1].distance_to(target) < 60.0
		var hits_gap: bool = _path_hits(path, start, gap)
		var hits_barrier: bool = _path_crosses_any(path, start, barriers)
		var end_dist: float = path[path.size() - 1].distance_to(target) if path.size() > 0 else -1.0
		var ok: bool = free_ok and path_ok and hits_gap and not hits_barrier
		print("WAY %s [%s]: %s  path_nodes=%d  end_dist=%.1f  gap=%s  gap_crossed=%s  solid_wall_cross=%s" % [
			String(way["name"]), kind.to_upper(), "PASS" if ok else "FAIL", path.size(), end_dist,
			str(gap), "yes" if hits_gap else "no", "yes" if hits_barrier else "no"])
		check(ok, "%s %s path crosses its gap and no solid ridge barrier" % [kind, String(way["name"])])

	# Narrow infantry gaps must stop vehicles; wide vehicle passes must also pass infantry.
	var narrow_inf_ok: bool = true
	var narrow_tank_blocked: bool = true
	var wide_both_ok: bool = true
	for way2_v in ways:
		var way2: Dictionary = way2_v as Dictionary
		var gc: Vector2 = (way2["gap"] as Rect2).get_center()
		var inf_line: bool = not nav.is_blocked_point(gc) and nav._line_clear(gc - Vector2(2.0, 0), gc + Vector2(2.0, 0))
		var tank_line: bool = not tank.is_blocked_point(gc) and tank._line_clear(gc - Vector2(2.0, 0), gc + Vector2(2.0, 0))
		if String(way2["kind"]) == "infantry":
			if not inf_line:
				narrow_inf_ok = false
			if tank_line:
				narrow_tank_blocked = false
		else:
			if not inf_line or not tank_line:
				wide_both_ok = false
	print("GAP CLASSES: narrow_inf_open=%s narrow_tank_blocked=%s wide_both_open=%s" % [
		"yes" if narrow_inf_ok else "no", "yes" if narrow_tank_blocked else "no", "yes" if wide_both_ok else "no"])
	check(narrow_inf_ok and narrow_tank_blocked, "the three 30 px infantry ramps pass men only")
	check(wide_both_ok, "the two 100 px vehicle passes pass both vehicles and men")

	# Dead ends: direct line is blocked, path walks out and round through a way gap.
	for de_v in (md["valley_dead_ends"] as Array):
		var de: Dictionary = de_v as Dictionary
		var dstart: Vector2 = de["start"]
		var dtarget: Vector2 = de["target"]
		var line_ok: bool = nav._line_clear(dstart, dtarget)
		var dpath: PackedVector2Array = nav.find_path(dstart, dtarget)
		var dend: float = dpath[dpath.size() - 1].distance_to(dtarget) if dpath.size() > 0 else -1.0
		var d_ok: bool = dpath.size() > 0 and dend < 60.0 and not _path_crosses_any(dpath, dstart, barriers)
		var gaps: Array = _gaps_hit(dpath, dstart, ways)
		var via: String = "none" if gaps.is_empty() else ",".join(gaps)
		var de_ok: bool = d_ok and not line_ok and gaps.size() > 0
		print("DEAD END %s: %s  path_nodes=%d  end_dist=%.1f  direct_line_clear=%s  way_round_via=%s  solid_wall_cross=%s" % [
			String(de["name"]), "PASS" if de_ok else "FAIL", dpath.size(), dend,
			"yes" if line_ok else "no", via, "yes" if _path_crosses_any(dpath, dstart, barriers) else "no"])
		check(de_ok, "%s walks to a way round through a ridge gap" % String(de["name"]))

	# Sight proof.
	var sg: Dictionary = md["valley_sight"] as Dictionary
	var nr: Vector2 = sg["north_ridge"]
	var sr: Vector2 = sg["south_ridge"]
	var vf: Vector2 = sg["valley_floor"]
	var nrl: Vector2 = sg["north_ridge_line"]
	var srl: Vector2 = sg["south_ridge_line"]
	var nr_see: bool = w.has_los(nr, vf)
	var sr_see: bool = w.has_los(sr, vf)
	var v_to_n: bool = w.has_los(vf, nrl)
	var v_to_s: bool = w.has_los(vf, srl)
	var d_nr: float = nr.distance_to(vf)
	var d_sr: float = sr.distance_to(vf)
	var d_nl: float = vf.distance_to(nrl)
	var d_sl: float = vf.distance_to(srl)
	print("SIGHT NORTH RIDGE -> VALLEY FLOOR: %s  dist=%.1f  from=%s to=%s" % ["PASS" if nr_see else "FAIL", d_nr, str(nr), str(vf)])
	print("SIGHT SOUTH RIDGE -> VALLEY FLOOR: %s  dist=%.1f  from=%s to=%s" % ["PASS" if sr_see else "FAIL", d_sr, str(sr), str(vf)])
	print("SIGHT VALLEY FLOOR -> NORTH RIDGE LINE: %s  dist=%.1f  seen=%s" % ["PASS" if not v_to_n else "FAIL", d_nl, "yes" if v_to_n else "no"])
	print("SIGHT VALLEY FLOOR -> SOUTH RIDGE LINE: %s  dist=%.1f  seen=%s" % ["PASS" if not v_to_s else "FAIL", d_sl, "yes" if v_to_s else "no"])
	check(nr_see, "man on the north ridge sees the valley floor")
	check(sr_see, "man on the south ridge sees the valley floor")
	check(not v_to_n and not v_to_s, "man in the valley floor cannot see either far ridge line")

	# Vehicle slow on hills vs flat valley road.
	var v: CFVehicle = w.vehicles[0]
	v.pos = Vector2(1400, 740)
	var slow_valley: float = w._tank_terrain_slow(v)
	v.pos = Vector2(1200, 200)
	var slow_ridge: float = w._tank_terrain_slow(v)
	print("VEHICLE SLOW: valley_road=%.3f  north_ridge=%.3f  ratio=%.3f" % [slow_valley, slow_ridge, slow_ridge / maxf(slow_valley, 0.001)])
	check(slow_valley >= 0.99 and slow_ridge < slow_valley, "hills slow vehicles while the valley road stays fast")

	print("CHECKS: %d   FAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
