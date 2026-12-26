extends SceneTree
## The gate for the sight cache. Three cases, all of them written as tests so a
## later cache change fails here instead of moving a pin:
##
##  1. A wall that a round breaks must change the sight answer. A pair that the
##     wall blocks is asked once (cached false), the wall is then breached, and
##     the same pair must read true. Grand keeps one static block index and
##     filters breaches per query, so this is the case the index cannot notice
##     by itself.
##  2. The same for a building that ruins: the pair it blocked must read true
##     after the ruin, with no other change.
##  3. The verify flag: a live battle with CF_LOS_VERIFY on, every cache hit
##     re-checked against the direct answer, must report 0 stale reads.
##  4. The probe: every tick of a battle asks random pairs both ways and the
##     two answers must agree, at the shipped ceiling and at a high one.
##
## Run: godot --headless --path . -s res://tests/run_cf_los_cache_tests.gd
## CF_LOS_TEST_TICKS overrides the probe ticks (default 240).

var checks: int = 0
var fails: int = 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: %s" % what)


func _grand_world(seed_value: int) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)
	return SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, loadout)


## A pair that one intact wall blocks, and that reads clear once that wall is
## breached. Returned as {a, b, bld, part} or {} when the map has no such spot.
func _find_wall_pair(w: SimWorld) -> Dictionary:
	for bld in w.buildings:
		var bb: CFBuilding = bld
		if bb.state >= CF.BuildingState.RUINED:
			continue
		for p in bb.parts:
			if String(p["kind"]) != "wall" or bool(p["breached"]):
				continue
			var r: Rect2 = p["rect"]
			if r.size.x < 1.0 or r.size.y < 1.0:
				continue
			var m: Vector2 = r.position + r.size * 0.5
			var off: float = (r.size.y if r.size.x >= r.size.y else r.size.x) * 0.5 + 2.5
			var a: Vector2 = m + (Vector2(0.0, -off) if r.size.x >= r.size.y else Vector2(-off, 0.0))
			var b: Vector2 = m + (Vector2(0.0, off) if r.size.x >= r.size.y else Vector2(off, 0.0))
			if CFWorldSight._has_los_uncached(w, a, b, 0, 0):
				continue
			# The pair must be clear once this one wall is down, or the test
			# would be measuring some other blocker.
			# The poke stands in for a real breach. Every real breach path moves
			# CFBuilding.sight_rev, so the poke moves it too.
			var saved: bool = bool(p["breached"])
			p["breached"] = true
			CFBuilding.sight_rev += 1
			var clear_after: bool = CFWorldSight._has_los_uncached(w, a, b, 0, 0)
			p["breached"] = saved
			CFBuilding.sight_rev += 1
			if not clear_after:
				continue
			return {"a": a, "b": b, "bld": bb, "part": p}
	return {}


func _test_wall_breach_invalidates() -> void:
	var w: SimWorld = _grand_world(7711)
	var spot: Dictionary = _find_wall_pair(w)
	_check(not spot.is_empty(), "wall breach case: found a pair that one wall blocks")
	if spot.is_empty():
		return
	var a: Vector2 = spot["a"]
	var b: Vector2 = spot["b"]
	var bld: CFBuilding = spot["bld"]
	var part: Dictionary = spot["part"]
	_check(not w.has_los(a, b, 0, 0), "wall breach case: cached answer is blocked while the wall stands")
	_check(not w.has_los(a, b, 0, 0), "wall breach case: the blocked answer is served again from the cache")
	# The real breach path, the one a rifle and a tank ram both go through.
	var br: Dictionary = bld._breach_wall_part(part, (a + b) * 0.5)
	_check(not br.is_empty(), "wall breach case: the breach returns a hole")
	var after: bool = w.has_los(a, b, 0, 0)
	_check(after, "wall breach case: the same pair reads clear once the wall is breached")


func _test_ruin_invalidates() -> void:
	var w: SimWorld = _grand_world(992)
	var spot: Dictionary = _find_wall_pair(w)
	_check(not spot.is_empty(), "ruin case: found a pair that one wall blocks")
	if spot.is_empty():
		return
	var a: Vector2 = spot["a"]
	var b: Vector2 = spot["b"]
	var bld: CFBuilding = spot["bld"]
	_check(not w.has_los(a, b, 0, 0), "ruin case: cached answer is blocked while the building stands")
	bld.integrity = 0.0
	bld._recompute_state()
	_check(bld.state >= CF.BuildingState.RUINED, "ruin case: the building is RUINED after the collapse")
	var after: bool = w.has_los(a, b, 0, 0)
	_check(after, "ruin case: the same pair reads clear once the building ruins")


## Runs a battle with the verify flag on: every cache hit is re-checked against
## the direct answer, so w._los_bad counts every stale read the cache serves.
func _test_verify_flag() -> void:
	var w: SimWorld = _grand_world(4242)
	w._los_verify = true
	w._los_verify_checked = true
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 991
	var ticks: int = int(_env("CF_LOS_TEST_TICKS", "240"))
	for i in range(ticks):
		w.step()
		var n: int = w.soldiers.size()
		for k in range(200):
			var ia: int = rng.randi_range(0, n - 1)
			var ib: int = rng.randi_range(0, n - 1)
			if ia == ib:
				continue
			var sa: CFSoldier = w.soldiers[ia]
			var sb: CFSoldier = w.soldiers[ib]
			if not sa.is_effective() or not sb.is_effective():
				continue
			w.has_los(sa.pos, sb.pos, sa.floor_level, sb.floor_level)
	_check(w._los_bad == 0, "verify flag: 0 stale reads over %d ticks with every hit re-checked, got %d" % [ticks, w._los_bad])


## The probe: each tick asks random pairs and compares the cached answer with the
## direct one, at the shipped ceiling and at a high ceiling.
func _probe(ceiling: int, seed_value: int, ticks: int) -> Dictionary:
	var w: SimWorld = _grand_world(seed_value)
	w._los_cache_max = ceiling
	w._los_cache_max_checked = true
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	var checked: int = 0
	var stale: int = 0
	for i in range(ticks):
		w.step()
		var n: int = w.soldiers.size()
		for k in range(300):
			var ia: int = rng.randi_range(0, n - 1)
			var ib: int = rng.randi_range(0, n - 1)
			if ia == ib:
				continue
			var sa: CFSoldier = w.soldiers[ia]
			var sb: CFSoldier = w.soldiers[ib]
			if not sa.is_effective() or not sb.is_effective():
				continue
			var cached: bool = w.has_los(sa.pos, sb.pos, sa.floor_level, sb.floor_level)
			var direct: bool = CFWorldSight._has_los_uncached(w, sa.pos, sb.pos, sa.floor_level, sb.floor_level)
			checked += 1
			if cached != direct:
				stale += 1
	return {"checked": checked, "stale": stale}


func _test_probe() -> void:
	var ticks: int = int(_env("CF_LOS_TEST_TICKS", "240"))
	for ceiling in [4500, 60000]:
		var got: Dictionary = _probe(ceiling, 7711, ticks)
		_check(int(got["checked"]) > 1000, "probe at ceiling %d: checked %d pairs" % [ceiling, int(got["checked"])])
		_check(int(got["stale"]) == 0, "probe at ceiling %d: 0 stale reads, got %d" % [ceiling, int(got["stale"])])


func _env(name: String, fallback: String) -> String:
	var v: String = OS.get_environment(name)
	return fallback if v == "" else v


func _initialize() -> void:
	print("=== Counterfire sight cache tests ===")
	_test_wall_breach_invalidates()
	_test_ruin_invalidates()
	_test_verify_flag()
	_test_probe()
	print("sight cache: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
