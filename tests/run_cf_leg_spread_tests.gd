extends SceneTree
## Queued path gate. A man who can see neither the shared route start nor the
## squad centroid, and a man whose last leg to his own spot needs a search, both
## used to cost a full grid search in the tick the squad was ordered, so a whole
## squad paid at once and the tick spiked. Their searches now wait in a queue and
## run one a tick. This gate holds three things:
##   1. no tick ever serves more than one queued search;
##   2. a man who waits still holds a path, so he walks while the queue drains;
##   3. after the queue drains, every ordered man holds a legal path.
##
## Run: godot --headless --path . -s res://tests/run_cf_leg_spread_tests.gd

var checks: int = 0
var fails: int = 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  %s" % what)
	else:
		print("PASS  %s" % what)


## The legs a path still plans, from the waypoint the man is walking to. The leg
## under way belongs to the movement resolver and is not judged.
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


func test_queue_serves_one_a_tick() -> void:
	var w: SimWorld = SimWorld.new(31, false)
	w.ai_enabled = false
	var queued: int = 0
	for s in w.soldiers:
		if queued >= 5:
			break
		s.has_move_target = true
		s.move_target = Vector2(600.0, 600.0)
		s.path = PackedVector2Array([Vector2(600.0, 600.0)])
		s.path_index = 0
		s.deferred_wait = true
		s.deferred_dest = Vector2(600.0, 600.0)
		queued += 1
	var worst: int = 0
	for i in range(8):
		var before: int = w.deferred_count
		w.step()
		worst = maxi(worst, w.deferred_count - before)
	_check(queued == 5, "five men were queued")
	_check(worst == 1, "no tick serves more than one queued search (worst %d)" % worst)
	_check(w.deferred_count == 5, "all five queued men were served (%d)" % w.deferred_count)
	var still: int = 0
	for s in w.soldiers:
		if s.deferred_wait:
			still += 1
	_check(still == 0, "the queue is empty after the men were served (%d left)" % still)


func test_battle_never_spikes_on_the_queue() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	w.us_ai_enabled = true
	var worst: int = 0
	var waiting_without_path: int = 0
	for i in range(300):
		var before: int = w.deferred_count
		w.step()
		worst = maxi(worst, w.deferred_count - before)
		for s in w.soldiers:
			if s.deferred_wait and s.path.size() == 0:
				waiting_without_path += 1
	_check(worst <= 1, "Old District 6 a side, 300 ticks: no tick served more than one queued search (worst %d)" % worst)
	_check(waiting_without_path == 0, "a man who waits for his own path still holds a route (%d men had none)" % waiting_without_path)
	var ordered: int = 0
	var legal: int = 0
	for s in w.soldiers:
		if not s.alive or not s.has_move_target or s.path.size() == 0:
			continue
		ordered += 1
		if _path_legal(w, s):
			legal += 1
	_check(ordered > 0, "the battle still has men under orders")
	_check(legal == ordered, "every ordered man holds a legal remaining path (%d of %d)" % [legal, ordered])
	print("  queued searches served over 300 ticks: %d" % w.deferred_count)


func _initialize() -> void:
	test_queue_serves_one_a_tick()
	test_battle_never_spikes_on_the_queue()
	print("leg spread: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
