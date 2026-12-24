extends SceneTree
## LOS cache soundness probe. Runs one district battle and, every tick, compares
## the cached answer against the uncached answer on the same pair. A cached answer
## that differs from the uncached one is a stale read, and each is printed with
## enough detail to name the cause.
##
##   CF_LOS_PROBE_TICKS   ticks to run (default 900)
##   CF_LOS_PROBE_PAIRS   pairs per tick (default 400)
##   CF_LOS_PROBE_SEED    battle seed (default 7711)
##   CF_LOS_CACHE_MAX     cache ceiling (default 4500, the shipped one)
##
## Exit code 1 when any stale read is found, 0 when none is.

var stale: int = 0
var checked: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var reported: int = 0


func _initialize() -> void:
	var ticks: int = int(_env("CF_LOS_PROBE_TICKS", "900"))
	var pairs: int = int(_env("CF_LOS_PROBE_PAIRS", "400"))
	var seed_value: int = int(_env("CF_LOS_PROBE_SEED", "7711"))
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	rng.seed = seed_value * 31 + 7
	for i in range(ticks):
		w.step()
		var n: int = w.soldiers.size()
		if n < 2:
			continue
		for k in range(pairs):
			var a: int = rng.randi_range(0, n - 1)
			var b: int = rng.randi_range(0, n - 1)
			if a == b:
				continue
			var sa: CFSoldier = w.soldiers[a]
			var sb: CFSoldier = w.soldiers[b]
			if not sa.is_effective() or not sb.is_effective():
				continue
			var pa: Vector2 = sa.pos
			var pb: Vector2 = sb.pos
			var fa: int = sa.floor_level if sa.has_method("floor_level") else 0
			var fb: int = sb.floor_level if sb.has_method("floor_level") else 0
			var cached: bool = w.has_los(pa, pb, fa, fb)
			var direct: bool = CFWorldSight._has_los_uncached(w, pa, pb, fa, fb)
			checked += 1
			if cached != direct:
				stale += 1
				if reported < 20:
					reported += 1
					var near_veh: bool = false
					for v in w.vehicles:
						if v.alive and pa.distance_to(v.pos) <= 40.0 and pb.distance_to(v.pos) <= 40.0:
							near_veh = true
					var near_fire: bool = false
					for bld in w.buildings:
						for f in bld.fires:
							if float(f["life"]) > 0.0 and pa.distance_to(f["pos"]) <= 110.0 and pb.distance_to(f["pos"]) <= 110.0:
								near_fire = true
					print("STALE tick %d cached %s direct %s a %s b %s floor %d/%d cache %d seg %.1f veh %s fire %s" % [w.tick, str(cached), str(direct), str(pa), str(pb), fa, fb, w._los_cache.size(), pa.distance_to(pb), str(near_veh), str(near_fire)])
	print("los cache probe: seed %d ticks %d, %d pairs checked, %d stale reads, ceiling %d" % [seed_value, ticks, checked, stale, CFWorldSight._los_cache_max(w)])
	quit(1 if stale > 0 else 0)


func _env(name: String, fallback: String) -> String:
	var v: String = OS.get_environment(name)
	return fallback if v == "" else v
