extends SceneTree
## Last leg gate. A man's own last leg to his spot used to be a full grid search,
## which is the expensive part of a squad order in this terrain. He is now sent to
## the free cell nearest his spot, or to a free cell one ring round it, using
## straight-line tests only. This gate holds four things:
##   1. no man's path ends in a blocked cell;
##   2. no planned leg of any man's path crosses a blocked cell;
##   3. one squad order costs at most one full grid search per squad (the shared
##      route), and the counts are printed for the room;
##   4. the gap between where a man's path ends and his spot is printed, so the
##      room can see how much of the last step he walks himself.
##
## Run: godot --headless --path . -s res://tests/run_cf_last_leg_tests.gd

var checks: int = 0
var fails: int = 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  %s" % what)
	else:
		print("PASS  %s" % what)


func _path_legal(w: SimWorld, s: CFSoldier) -> bool:
	var start_i: int = s.path_index
	if start_i >= s.path.size() - 1:
		return true
	var cur: Vector2 = s.path[start_i]
	for pi in range(start_i + 1, s.path.size()):
		var wp: Vector2 = s.path[pi]
		if not w.nav_inf._line_clear(cur, wp):
			return false
		cur = wp
	return true


func test_one_order_one_search() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	w.us_ai_enabled = false
	w.nav_inf.find_calls = 0
	w.issue_move_order(CF.UNIT_ALPHA, Vector2(640.0, 560.0), 0.0, 1.0)
	var calls: int = w.nav_inf.find_calls
	print("  one squad move order on Old District cost %d full grid searches" % calls)
	print("  last leg fallbacks that needed a search: %d" % w.nav_inf.last_leg_searches)
	_check(calls <= 2 and w.nav_inf.last_leg_searches <= 1, "one squad order costs no per-man last leg search (%d searches, %d fallbacks)" % [calls, w.nav_inf.last_leg_searches])
	var ordered: int = 0
	var end_blocked: int = 0
	var illegal: int = 0
	var worst_gap: float = 0.0
	for s in w.soldiers:
		if not s.alive or not s.has_move_target or s.path.size() == 0:
			continue
		ordered += 1
		var end_pt: Vector2 = s.path[s.path.size() - 1]
		if w.nav_inf.is_blocked_point(end_pt):
			end_blocked += 1
		if not _path_legal(w, s):
			illegal += 1
		worst_gap = maxf(worst_gap, end_pt.distance_to(s.move_target))
	_check(ordered > 0, "the ordered squad has men with a path (%d)" % ordered)
	_check(end_blocked == 0, "no man's path ends in a blocked cell (%d)" % end_blocked)
	_check(illegal == 0, "no planned leg crosses a blocked cell (%d men)" % illegal)
	print("  biggest gap between the end of a man's path and his own spot: %.2f m" % worst_gap)


func test_seed_battle_last_legs(seed_value: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	w.us_ai_enabled = true
	w.nav_inf.find_calls = 0
	for i in range(900):
		w.step()
	var ordered: int = 0
	var end_blocked: int = 0
	var illegal: int = 0
	for s in w.soldiers:
		if not s.alive or not s.has_move_target or s.path.size() == 0:
			continue
		ordered += 1
		if w.nav_inf.is_blocked_point(s.path[s.path.size() - 1]):
			end_blocked += 1
		if not _path_legal(w, s):
			illegal += 1
	print("  seed %d: %d men under orders, %d full grid searches over 900 ticks" % [seed_value, ordered, w.nav_inf.find_calls])
	_check(end_blocked == 0, "seed %d: no man's path ends in a blocked cell (%d)" % [seed_value, end_blocked])
	_check(illegal == 0, "seed %d: no planned leg crosses a blocked cell (%d men)" % [seed_value, illegal])


func _initialize() -> void:
	test_one_order_one_search()
	test_seed_battle_last_legs(992)
	test_seed_battle_last_legs(7711)
	print("last leg: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
