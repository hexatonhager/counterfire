extends SceneTree
## Last leg gate. A man's own last leg to his spot used to be a full grid search,
## which is the expensive part of a squad order in this terrain. He is now sent
## to the free cell nearest his spot, or to a cell that sees his spot, using
## straight-line tests only, and to the stored last leg for a spot behind a wall.
## Buffy's ruling at room 2700: a man whose spot the route cannot see gets one
## search, and only one. This gate holds five things:
##   1. no man's path ends in a blocked cell;
##   2. no planned leg of any man's path crosses a blocked cell;
##   3. every ordered man's path ends within 1.0 m of his own spot;
##   4. at most one fallback search per man, and every fallback is printed with
##      his name and the reason the route could not see his spot;
##   5. the full search count for one squad order is printed for the room.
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
	w.nav_inf.last_leg_log.clear()
	w.nav_inf.last_leg_searches = 0
	w.nav_inf.last_leg_fails = 0
	w.issue_move_order(CF.UNIT_ALPHA, Vector2(640.0, 560.0), 0.0, 1.0)
	var calls: int = w.nav_inf.find_calls
	print("  one squad move order on Old District cost %d full grid searches" % calls)
	print("  last leg fallbacks that needed a search: %d, of which %d still missed the spot" % [w.nav_inf.last_leg_searches, w.nav_inf.last_leg_fails])
	for row in w.nav_inf.last_leg_log:
		print("  fallback: %s" % String(row))
	# Buffy's ruling: a man whose spot the route cannot see gets one search, and
	# only one. The log holds one row per fallback, so no man can appear twice.
	var men_logged: Dictionary = {}
	var twice: int = 0
	for row in w.nav_inf.last_leg_log:
		var who: String = String(row).split(" spot ")[0]
		if men_logged.has(who):
			twice += 1
		men_logged[who] = true
	var fallbacks: int = w.nav_inf.last_leg_searches
	_check(w.nav_inf.last_leg_fails == 0, "every fallback search ends within 1.0 m of the spot (%d misses)" % w.nav_inf.last_leg_fails)
	var ordered: int = 0
	var end_blocked: int = 0
	var illegal: int = 0
	var far: int = 0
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
		var gap: float = end_pt.distance_to(s.move_target)
		worst_gap = maxf(worst_gap, gap)
		if gap > 1.0:
			far += 1
			print("  FAR   man %s spot %d ends %.2f m from his spot" % [s.name, s.assigned_spot, gap])
	_check(ordered > 0, "the ordered squad has men with a path (%d)" % ordered)
	_check(end_blocked == 0, "no man's path ends in a blocked cell (%d)" % end_blocked)
	_check(illegal == 0, "no planned leg crosses a blocked cell (%d men)" % illegal)
	_check(far == 0, "every ordered man ends within 1.0 m of his own spot (%d over, worst %.2f m)" % [far, worst_gap])
	_check(fallbacks <= ordered and twice == 0, "at most one per-man last leg search each (%d fallbacks, %d men twice)" % [fallbacks, twice])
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


## Option 2 gate: a man leaves the shared route at the point nearest his spot.
## The route is cut there, so his last leg is as short as the route allows. A
## point that can also see the spot may be taken instead, but only within 15 m of
## the nearest one.
func test_cut_at_nearest_point() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	var nav: CFNavGrid = w.nav_inf
	var route: PackedVector2Array = nav.find_path(Vector2(700.0, 700.0), Vector2(900.0, 300.0))
	_check(route.size() > 3, "the test route has more than three points (%d)" % route.size())
	var cuts: int = 0
	var worse: int = 0
	var longer_than_nearest: int = 0
	for sp in w.cover_spots:
		var stand: Vector2 = sp["pos"]
		if nav.is_blocked_point(stand):
			stand = nav.nearest_free_world(stand)
		var nearest: float = 1e18
		for i in range(route.size()):
			nearest = minf(nearest, route[i].distance_to(stand))
		if nearest > 120.0:
			continue
		var fp: PackedVector2Array = route.duplicate()
		CFWorldOrders._take_route_to(fp, stand, nav)
		var end_d: float = fp[fp.size() - 1].distance_to(stand)
		cuts += 1
		if end_d > nearest + 15.01:
			longer_than_nearest += 1
		if nearest + 15.0 < route[route.size() - 1].distance_to(stand) and end_d >= route[route.size() - 1].distance_to(stand):
			worse += 1
	print("  nearest point cut tried on %d spots near the route" % cuts)
	_check(cuts >= 10, "the gate tries at least ten spots near the route (%d)" % cuts)
	_check(longer_than_nearest == 0, "every cut ends within 15 m of the nearest route point (%d over)" % longer_than_nearest)
	_check(worse == 0, "no cut leaves a man further from his spot than the route end (%d)" % worse)


func _initialize() -> void:
	test_cut_at_nearest_point()
	test_one_order_one_search()
	test_seed_battle_last_legs(992)
	test_seed_battle_last_legs(7711)
	print("last leg: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
