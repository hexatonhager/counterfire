extends SceneTree
## Gap 4, the size cost. What one step of the battle costs at 1, 6, 32 and 384 men
## a side on one map and one seed, and the guard for the one cut made for it: the
## movement blocker list is built once per building change and not once per man.
## Run: godot --headless --path . -s res://tests/run_cf_size_cost_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

const WARMUP: int = 6
const TICKS: int = 240
const FRAME_30: float = 1000.0 / 30.0

func _world(size: int) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	return SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)

## The list the building must return, built from scratch here: intact walls, core
## and every window, in part order, nothing at ruin.
func _fresh_blockers(b: CFBuilding) -> Array:
	var out: Array = []
	if b.state >= CF.BuildingState.RUINED:
		return out
	for p in b.parts:
		var k: String = String(p["kind"])
		if k == "wall" or k == "core":
			if not bool(p["breached"]):
				out.append(p["rect"])
		elif k == "window":
			out.append(p["rect"])
	return out

func _same_rects(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if (a[i] as Rect2) != (b[i] as Rect2):
			return false
	return true

func _fingerprint(w: SimWorld) -> String:
	var px: int = 0
	var py: int = 0
	var alive: int = 0
	for s in w.soldiers:
		if s.alive:
			alive += 1
			px += int(round(s.pos.x * 100.0))
			py += int(round(s.pos.y * 100.0))
	return "%d:%d:%d:%d:%d:%d" % [alive, px, py, int(w.stats[CF.Team.US]["shots"]), int(w.stats[CF.Team.INS]["shots"]), int(w.tick)]

func _initialize() -> void:
	# The blocker list cache: one build per building change, same list every time.
	var wc: SimWorld = _world(32)
	check(wc.buildings.size() > 0, "district has buildings to measure", str(wc.buildings.size()))
	var b: CFBuilding = wc.buildings[0]
	var first: Array = b.movement_blockers(0)
	check(first.size() > 0, "an intact building blocks movement", str(first.size()))
	check(_same_rects(first, _fresh_blockers(b)), "the cached list is the list a fresh build gives")
	var second: Array = b.movement_blockers(0)
	check(is_same(first, second), "a second call returns the same list, so the list was not built again")
	check(_same_rects(b.movement_blockers(1), first), "floor 0 and floor 1 get the same list, as the parts block both")

	# A wall breach must reach the cached list on the next call.
	var wall_part: Dictionary = {}
	for p in b.parts:
		if String(p["kind"]) == "wall" and not bool(p["breached"]):
			wall_part = p
			break
	check(not wall_part.is_empty(), "the building has an intact wall to breach")
	var before: int = b.movement_blockers(0).size()
	b._breach_wall_part(wall_part, (wall_part["rect"] as Rect2).position + Vector2(4, 4))
	var after: Array = b.movement_blockers(0)
	check(after.size() == before - 1, "a breach drops one rect from the list", "%d -> %d" % [before, after.size()])
	check(_same_rects(after, _fresh_blockers(b)), "after the breach the cached list is the fresh list")
	check(is_same(after, b.movement_blockers(0)), "the rebuilt list is kept too")

	# A broken window stays in the list: windows block movement either way.
	var win_part: Dictionary = {}
	for p in b.parts:
		if String(p["kind"]) == "window" and not bool(p["broken"]):
			win_part = p
			break
	if not win_part.is_empty():
		var pre: Array = b.movement_blockers(0)
		var n_before: int = pre.size()
		win_part["broken"] = true
		win_part["breached"] = true
		b.window_dirty()
		var post: Array = b.movement_blockers(0)
		check(post.size() == n_before, "a broken window keeps its rect in the list", "%d -> %d" % [n_before, post.size()])
		check(_same_rects(post, _fresh_blockers(b)), "after the window break the cached list is the fresh list")

	# Collapse: no blockers once the building is ruined.
	b._apply_ruin()
	check(_same_rects(b.movement_blockers(0), _fresh_blockers(b)), "after ruin the cached list is the fresh list")
	b.apply_direct_ground_cleared()
	check(b.movement_blockers(0).is_empty(), "a ground cleared building blocks nothing", str(b.movement_blockers(0).size()))
	check(_same_rects(b.movement_blockers(0), _fresh_blockers(b)), "the cleared building still matches a fresh build")

	# One cache per building, not one shared list.
	var b2: CFBuilding = wc.buildings[1]
	check(not is_same(b.movement_blockers(0), b2.movement_blockers(0)), "two buildings keep their own lists")

	# The cost of one step at every battle size, on one map and one seed.
	var sizes: Array = [1, 6, 32, 384]
	var men_want: Dictionary = {1: 2, 6: 12, 32: 64, 384: 768}
	var means: Dictionary = {}
	for size_v in sizes:
		var size: int = int(size_v)
		var w: SimWorld = _world(size)
		check(w.soldiers.size() == int(men_want[size]), "size %d puts %d men on the field" % [size, int(men_want[size])], str(w.soldiers.size()))
		for i in range(WARMUP):
			w.step()
		SimWorld.step_prof = {}
		SimWorld.step_prof_on = true
		var total_ms: float = 0.0
		var worst_ms: float = 0.0
		var over: int = 0
		for i in range(TICKS):
			SimWorld._sp_t0 = Time.get_ticks_usec()
			var t0: int = Time.get_ticks_usec()
			w.step()
			var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
			total_ms += ms
			if ms > FRAME_30:
				over += 1
			worst_ms = maxf(worst_ms, ms)
		SimWorld.step_prof_on = false
		var mean_ms: float = total_ms / float(TICKS)
		means[size] = mean_ms
		print("SIZE %d: mean %.2f ms, worst %.2f ms, %d of %d ticks over 33.3 ms, frame %.2f ms" % [size, mean_ms, worst_ms, over, TICKS, FRAME_30])
		var top: Array = []
		for k in SimWorld.step_prof.keys():
			var r: Array = SimWorld.step_prof[k]
			top.append([float(int(r[0])) / 1000.0 / float(TICKS), String(k)])
		top.sort_custom(func(a, c): return float(a[0]) > float(c[0]))
		for i in range(mini(4, top.size())):
			print("   cost %d: %s %.2f ms a step" % [i + 1, String(top[i][1]), float(top[i][0])])
		check(mean_ms <= FRAME_30, "size %d steps inside a 33.3 ms frame" % size, "%.2f ms" % mean_ms)
		check(mean_ms * 3.0 <= total_ms + 0.001, "size %d keeps its numbers (sanity)" % size, "")

	# Cost grows with the size, as it must.
	check(float(means[384]) > float(means[32]) and float(means[32]) > float(means[6]), "the step costs more at each bigger size", "%.2f / %.2f / %.2f / %.2f ms" % [float(means[1]), float(means[6]), float(means[32]), float(means[384])])

	# Two runs of the same 384 battle read the same: the cache changes no count.
	var wa: SimWorld = _world(384)
	var wb: SimWorld = _world(384)
	for i in range(120):
		wa.step()
		wb.step()
	check(_fingerprint(wa) == _fingerprint(wb), "two 384 battles read the same after 120 steps", _fingerprint(wa) + " vs " + _fingerprint(wb))

	print("")
	if failed == 0:
		print("CHECKS: %d   FAILURES: 0" % passed)
	else:
		print("CHECKS: %d   FAILURES: %d" % [passed, failed])
		for f in failures:
			print("  failed: ", f)
	quit(0 if failed == 0 else 1)
