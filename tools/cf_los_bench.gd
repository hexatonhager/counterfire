extends SceneTree
## Cost of one line of sight answer inside a real fight, with the block cache off
## and on, so the change is judged per call and not only per tick.
## Run: godot --headless --path . -s res://tools/cf_los_bench.gd
## Env CF_ONLY=map:seed, CF_BENCH_TICKS (default 900, warm up into the fight).

func _pairs(w: SimWorld) -> Array:
	var out: Array = []
	for v in w.vehicles:
		if not v.alive:
			continue
		for s in w.soldiers:
			if not s.is_effective() or s.team == v.team:
				continue
			if v.pos.distance_to(s.pos) > 740.0:
				continue
			out.append([v.pos, s.pos, 0, s.floor_level])
	return out

func _time(w: SimWorld, pairs: Array) -> float:
	var n: int = pairs.size()
	var t0: int = Time.get_ticks_usec()
	var hits: int = 0
	for i in range(n):
		var p: Array = pairs[i]
		if CFWorldSight.has_los(w, p[0], p[1], int(p[2]), int(p[3])):
			hits += 1
	var us: int = Time.get_ticks_usec() - t0
	return float(us) / float(maxi(1, n))

func _initialize() -> void:
	var only: String = OS.get_environment("CF_ONLY")
	var map_id: String = CFMaps.DISTRICT_ID
	var seed_value: int = 7711
	if only != "":
		var parts: PackedStringArray = only.split(":")
		map_id = parts[0]
		seed_value = int(parts[1])
	var warm: int = int(OS.get_environment("CF_BENCH_TICKS")) if OS.get_environment("CF_BENCH_TICKS") != "" else 900
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	for cache_on in [false, true]:
		var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
		w.los_cell_cache = cache_on
		for i in range(warm):
			w.step()
		var pairs: Array = _pairs(w)
		var rounds: int = 40
		var best: float = 1e9
		var ravg: float = 0.0
		for r in range(rounds):
			var us: float = _time(w, pairs)
			ravg += us
			best = minf(best, us)
		print("%s seed %d, cache %s: %d pairs, %.2f us per answer (mean), %.2f us best" % [map_id, seed_value, "on" if cache_on else "off", pairs.size(), ravg / float(rounds), best])
	quit()
