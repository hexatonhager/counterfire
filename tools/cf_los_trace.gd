extends SceneTree
## Exact behaviour proof for the line of sight cell cache (docs/cf-los-cache.md
## section 8, point 2). Runs the same battle twice on one seed, once with the
## cache off and once with it on, and compares the spotting state of every
## soldier and every vehicle on every tick.
##
## The proof is zero differing ticks plus the same end state. A differing tick is
## printed with the units that differ first, so the cause is visible.
##
## Run: godot --headless --path . -s res://tools/cf_los_trace.gd
## Env CF_ONLY=map:seed for one seed, CF_TICKS (default 1800).

const TICKS_DEFAULT: int = 1800


func _loadout() -> Array:
	return CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)


func _snap(w: SimWorld) -> PackedInt64Array:
	# One number per unit: alive, spotted timers at 1e-5 s, and floor level.
	var out: PackedInt64Array = PackedInt64Array()
	out.resize(w.soldiers.size() + w.vehicles.size())
	for i in range(w.soldiers.size()):
		var s: CFSoldier = w.soldiers[i]
		var v: int = (1 if s.alive else 0) + (1 if s.is_effective() else 0) * 2
		v = v * 100000 + int(round(s.spot_us * 100000.0))
		v = v * 100000 + int(round(s.spot_ins * 100000.0))
		v = v * 8 + (s.floor_level & 7)
		out[i] = v
	var base: int = w.soldiers.size()
	for j in range(w.vehicles.size()):
		var veh: CFVehicle = w.vehicles[j]
		var vv: int = (1 if veh.alive else 0)
		vv = vv * 100000 + int(round(veh.spot_us * 100000.0))
		vv = vv * 100000 + int(round(veh.spot_ins * 100000.0))
		out[base + j] = vv
	return out


func _end_state(w: SimWorld) -> String:
	var us_down: int = 0
	var ins_down: int = 0
	var h: int = 0
	for s in w.soldiers:
		if not s.is_effective():
			if s.team == CF.Team.US:
				us_down += 1
			else:
				ins_down += 1
		h = (h * 31 + s.id * 7 + (1 if s.alive else 0) + int(s.pos.x * 10.0) + int(s.pos.y * 10.0)) & 0x7fffffff
	return "us down %d, ins down %d, fingerprint %d, contact %.2f s" % [us_down, ins_down, h, w.first_contact_time]


func _run_once(map_id: String, seed_value: int, ticks: int, cache_on: bool) -> Dictionary:
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, _loadout())
	w.los_cell_cache = cache_on
	var snaps: Array = []
	snaps.resize(ticks)
	for i in range(ticks):
		w.step()
		snaps[i] = _snap(w)
	return {
		"snaps": snaps,
		"end": _end_state(w),
		"q": w.los_q,
		"hit": w.los_cell_hit,
		"miss": w.los_cell_miss,
		"clears": w.los_cell_clears,
		"w": w,
	}


func _diff(a: PackedInt64Array, b: PackedInt64Array, w: SimWorld) -> int:
	var n: int = 0
	for i in range(a.size()):
		if a[i] != b[i]:
			n += 1
	return n


func _run(map_id: String, seed_value: int) -> void:
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else TICKS_DEFAULT
	var off: Dictionary = _run_once(map_id, seed_value, ticks, false)
	var on: Dictionary = _run_once(map_id, seed_value, ticks, true)
	var w: SimWorld = on["w"]
	var snaps_off: Array = off["snaps"]
	var snaps_on: Array = on["snaps"]
	var first: int = -1
	var bad_ticks: int = 0
	var bad_total: int = 0
	for i in range(ticks):
		var n: int = _diff(snaps_off[i], snaps_on[i], w)
		if n > 0:
			bad_ticks += 1
			bad_total += n
			if first < 0:
				first = i
	print("%s seed %d, %d ticks" % [map_id, seed_value, ticks])
	print("    end off: %s" % String(off["end"]))
	print("    end on : %s" % String(on["end"]))
	print("    cache on: queries %d, cell hits %d (%.1f%%), misses %d, clears %d" % [int(on["q"]), int(on["hit"]), 100.0 * float(int(on["hit"])) / float(maxi(1, int(on["q"]))), int(on["miss"]), int(on["clears"])])
	if bad_ticks == 0:
		print("    RESULT: no differing tick, spotting state identical on every tick")
		return
	print("    RESULT: DIFFERS on %d of %d ticks, %d unit-ticks" % [bad_ticks, ticks, bad_total])
	var a: PackedInt64Array = snaps_off[first]
	var b: PackedInt64Array = snaps_on[first]
	var shown: int = 0
	print("    first differing tick %d:" % first)
	for i in range(a.size()):
		if a[i] != b[i] and shown < 6:
			shown += 1
			if i < w.soldiers.size():
				var s: CFSoldier = w.soldiers[i]
				print("      soldier %d team %d off %d on %d pos %s" % [s.id, s.team, a[i], b[i], str(s.pos)])
			else:
				print("      vehicle slot %d off %d on %d" % [i - w.soldiers.size(), a[i], b[i]])


func _initialize() -> void:
	var only: String = OS.get_environment("CF_ONLY")
	if only != "":
		var parts: PackedStringArray = only.split(":")
		_run(parts[0], int(parts[1]))
		quit()
		return
	for seed_value in [7711, 992, 4242]:
		_run(CFMaps.DISTRICT_ID, seed_value)
	quit()
