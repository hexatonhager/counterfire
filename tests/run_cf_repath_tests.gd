extends SceneTree
## Stale path gate. A path made before the blocked cells changed can send a man
## into a wall that was not there when he set off, and live play does that every
## time a wall is breached or a building comes down. The gate has two parts:
##   1. the breach case, built on purpose: a man walking through a building that
##      then takes three shell hits and collapses must be re-pathed and his new
##      path must be legal;
##   2. the seed case: a 900 tick AI battle on Old District, seeds 992 and 7711,
##      must end with every ordered man holding a legal remaining path, and the
##      count of men re-pathed is printed for the room.
##
## Run: godot --headless --path . -s res://tests/run_cf_repath_tests.gd

var checks: int = 0
var fails: int = 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  %s" % what)
	else:
		print("PASS  %s" % what)


## A path is legal when every step of it is a step the nav grid allows. The test
## is nav_inf._line_clear, the same test find_path uses to accept a straight run,
## so a path that passes here is a path the search itself would have produced. A
## cover spot sits against a wall and the grid blocks a margin around every wall,
## so a man may stand in a blocked cell: the first step out of it is not judged.
func _path_legal(w: SimWorld, s: CFSoldier) -> bool:
	# The legs the path still plans, judged from the waypoint he last passed. The
	# leg under way is walked by the movement resolver, which slides him past a
	# corner, so judging it from where he stands reports corners as faults.
	var start_from: Vector2 = s.path_origin if s.path_origin != Vector2.ZERO else s.pos
	var cur: Vector2 = s.path[s.path_index - 1] if s.path_index > 0 else start_from
	var skip_first: bool = w.nav_inf.is_blocked_point(cur)
	for pi in range(s.path_index, s.path.size()):
		var wp: Vector2 = s.path[pi]
		if not (pi == s.path_index and skip_first) and not w.nav_inf._line_clear(cur, wp):
			return false
		cur = wp
	return true


func test_breach_repaths_a_stale_path() -> void:
	var w: SimWorld = SimWorld.new(11, false)
	w.ai_enabled = false
	var s: CFSoldier = w.soldiers[0]
	# A path made while the building was still open: straight through it.
	s.pos = Vector2(495.0, 60.0)
	s.move_target = Vector2(495.0, 200.0)
	s.has_move_target = true
	s.moving = true
	s.path_index = 0
	var stale: PackedVector2Array = PackedVector2Array()
	stale.append(Vector2(495.0, 200.0))
	s.path = stale
	s.path_origin = s.pos
	w.repath_count = 0
	var before: PackedVector2Array = s.path.duplicate()
	w._damage_building(Vector2(550.0, 122.0), w.building, null, {"kind": "shell", "force_fire": false})
	_check(w.building.state == CF.BuildingState.DAMAGED, "breach case: the north wall is breached")
	_check(w.repath_count >= 1, "breach case: the man with a stale path is re-pathed (%d men)" % w.repath_count)
	_check(s.path != before or s.path.size() != before.size(), "breach case: his path was replaced")
	_check(_path_legal(w, s), "breach case: his new path crosses no blocked cell")
	_check(s.path.size() > 0 and s.path[s.path.size() - 1].distance_to(s.move_target) <= 2.0, "breach case: his new path still ends at his spot")
	# A man whose path is still good must not be touched.
	var other: CFSoldier = w.soldiers[1]
	other.pos = Vector2(120.0, 620.0)
	other.move_target = Vector2(200.0, 620.0)
	other.has_move_target = true
	other.moving = true
	other.path_index = 0
	var good: PackedVector2Array = PackedVector2Array()
	good.append(Vector2(200.0, 620.0))
	other.path = good
	other.path_origin = other.pos
	var good_before: PackedVector2Array = other.path.duplicate()
	var count_before: int = w.repath_count
	w._damage_building(Vector2(550.0, 122.0), w.building, null, {"kind": "shell", "force_fire": false})
	_check(w.repath_count == count_before, "breach case: a man with a legal path is left alone")
	_check(other.path == good_before, "breach case: his path is unchanged")


func test_seed_battle_paths_stay_legal(seed_value: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	w.us_ai_enabled = true
	for i in range(900):
		w.step()
	var ordered: int = 0
	var legal: int = 0
	for s in w.soldiers:
		if not s.alive or not s.has_move_target or s.path.size() == 0:
			continue
		ordered += 1
		if _path_legal(w, s):
			legal += 1
		else:
			print("  man %d: pos (%.1f, %.1f), spot %d, %d waypoints from %d, pos blocked %s" % [s.id, s.pos.x, s.pos.y, s.assigned_spot, s.path.size(), s.path_index, str(w.nav_inf.is_blocked_point(s.pos))])
	print("  seed %d: %d men still hold an order, %d of them legal, %d men were re-pathed over 900 ticks" % [seed_value, ordered, legal, w.repath_count])
	_check(ordered > 0, "seed %d: the battle still has men under orders" % seed_value)
	_check(legal == ordered, "seed %d: every ordered man holds a legal remaining path" % seed_value)


func _initialize() -> void:
	test_breach_repaths_a_stale_path()
	test_seed_battle_paths_stay_legal(992)
	test_seed_battle_paths_stay_legal(7711)
	print("stale path: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
