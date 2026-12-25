extends SceneTree
## A search that starts inside a blocked cell must not answer with a straight
## line across the buildings.
##
## Why this gate. The line test in the nav grid starts at the cell a man stands
## in and never judges it, so a search started from inside a wall used to return
## one point straight to the target. A squad order did exactly that when the mean
## position of its men fell inside a building, and every man of the squad then
## paid a full search to repair the route he was given.
##
## What is checked here, on Old District:
## 1. A route from a blocked start is not one straight point to the target.
## 2. Every leg of the route the search does return is one the grid allows.
## 3. A route searched from the mean of two blocked points is legal, because the
##    squad route now snaps that mean to a free point first.
##
## Run: godot --headless --path . -s res://tests/run_cf_nav_blocked_start_tests.gd

const MAP_ID: String = CFMaps.DISTRICT_ID

var checks: int = 0
var fails: int = 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  %s" % what)
	else:
		print("PASS  %s" % what)


## First leg of a route the grid refuses, or an empty string when every leg is
## walkable. The first step off a blocked start is not judged, because a man may
## stand inside the wall margin and walk out of it.
func _first_blocked(nav: CFNavGrid, path: PackedVector2Array) -> String:
	for pi in range(0, maxi(0, path.size() - 1)):
		if not nav._line_clear(path[pi], path[pi + 1]):
			return "leg %d (%.1f, %.1f) to (%.1f, %.1f)" % [pi, path[pi].x, path[pi].y, path[pi + 1].x, path[pi + 1].y]
	return ""


func _init() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_DUEL)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, MAP_ID, "firefight", CF.Team.US, "", CF.SIZE_DUEL, loadout)
	var nav: CFNavGrid = w.nav_inf
	# The squad order runs in fast mode from 32 a side up, and that is where the
	# straight line out of a wall was read. The whole gate runs that way.
	nav.fast_mode = true
	var target: Vector2 = Vector2(nav.world_w * 0.72, nav.world_h * 0.30)

	# Blocked starts are taken from the grid itself, spread over the map.
	var starts: Array = []
	var step_c: int = maxi(1, int(floor(float(nav.cols) / 18.0)))
	var cy: int = 2
	while cy < nav.rows - 2 and starts.size() < 18:
		var cx: int = 2
		while cx < nav.cols - 2 and starts.size() < 18:
			var c: Vector2i = Vector2i(cx, cy)
			if nav.is_cell_blocked(c):
				starts.append(c)
			cx += step_c
		cy += maxi(1, int(floor(float(nav.rows) / 6.0)))
	_check(starts.size() >= 6, "found %d blocked cells to start from" % starts.size())

	var bad_straight: int = 0
	var bad_legs: int = 0
	var empty_routes: int = 0
	for c in starts:
		var start: Vector2 = nav._center(c)
		var path: PackedVector2Array = nav.find_path(start, target)
		if path.size() == 0:
			empty_routes += 1
			continue
		# One point that is not the target is a straight line the search made up.
		if path.size() == 1 and path[0].distance_to(target) > 1.0:
			bad_straight += 1
			print("  straight line from (%.1f, %.1f) at cell %s" % [start.x, start.y, str(c)])
		if _first_blocked(nav, path) != "":
			bad_legs += 1
			print("  illegal leg from (%.1f, %.1f), %s" % [start.x, start.y, _first_blocked(nav, path)])
	_check(bad_straight == 0, "no route from a blocked start is a straight line (%d of %d)" % [bad_straight, starts.size()])
	_check(bad_legs == 0, "every route from a blocked start is walkable leg by leg (%d bad)" % bad_legs)
	print("  blocked starts: %d, empty routes: %d" % [starts.size(), empty_routes])

	# The fault needs a start inside a wall and a target the line test accepts,
	# because the line test never judges the cell the start sits in. Such a pair
	# is looked for on the map itself, so the gate fails when it cannot find one.
	var bug_start: Vector2 = Vector2.ZERO
	var bug_target: Vector2 = Vector2.ZERO
	var found_bug: bool = false
	var dirs: Array = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]
	for c in starts:
		if found_bug:
			break
		var start: Vector2 = nav._center(c)
		for dv in dirs:
			var dir: Vector2 = (dv as Vector2).normalized()
			for dist in [12.0, 20.0, 30.0, 40.0]:
				var t: Vector2 = start + dir * dist
				if t.x < 4.0 or t.y < 4.0 or t.x > nav.world_w - 4.0 or t.y > nav.world_h - 4.0:
					continue
				if nav.is_blocked_point(t):
					continue
				if nav._line_clear(start, t):
					bug_start = start
					bug_target = t
					found_bug = true
					break
			if found_bug:
				break
	_check(found_bug, "found a blocked start whose straight line the grid accepts")
	if found_bug:
		var bug_path: PackedVector2Array = nav.find_path(bug_start, bug_target)
		var is_straight: bool = bug_path.size() == 1 and bug_path[0].distance_to(bug_target) <= 1.0
		_check(not is_straight, "a search from inside a wall does not answer with one straight point")
		_check(bug_path.size() > 0, "the search from inside a wall still returns a route")
		_check(_first_blocked(nav, bug_path) == "", "the route from inside a wall is walkable leg by leg")

	# The squad mean of men round a building can land in a blocked cell. The order
	# snaps it before it searches, so the route starts and ends where it must.
	var b0: Vector2 = nav._center(starts[0]) if starts.size() > 0 else Vector2.ZERO
	var b1: Vector2 = nav._center(starts[mini(1, starts.size() - 1)]) if starts.size() > 1 else b0 + Vector2(6.0, 0.0)
	var mean: Vector2 = (b0 + b1) * 0.5
	var snapped: Vector2 = mean if not nav.is_blocked_point(mean) else nav.nearest_free_world(mean)
	_check(not nav.is_blocked_point(snapped), "the squad mean is snapped to a point a man can stand on")
	var squad_path: PackedVector2Array = nav.find_path(snapped, target)
	_check(squad_path.size() > 0, "the squad route from the snapped mean is found")
	_check(squad_path.size() > 0 and squad_path[squad_path.size() - 1].distance_to(nav.nearest_free_world(target)) <= nav.cell_size, "the squad route reaches the target")
	_check(_first_blocked(nav, squad_path) == "", "the squad route is walkable leg by leg")

	print("nav blocked start: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
