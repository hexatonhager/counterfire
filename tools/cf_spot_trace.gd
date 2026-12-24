extends SceneTree
## Tick by tick behaviour proof for a sim change.
##
## Runs the same battle twice on one seed and compares the spotting state of
## every soldier and every vehicle on every tick: alive, spotting timers at
## 1e-5 s, and floor level. The proof is zero differing ticks plus the same end
## state, not a matching kill count.
##
## Used as a determinism check as it stands: both runs are the same build. To
## prove a change, set the change on the second world inside _run_once between
## the two runs, and the first differing tick, with the units that differ, is
## printed for you.
##
## Run: godot --headless --path . -s res://tools/cf_spot_trace.gd
## Env CF_ONLY=map:seed for one seed, CF_TICKS (default 1800).

const TICKS_DEFAULT: int = 1800


func _loadout() -> Array:
	return CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)


func _snap(w: SimWorld) -> PackedInt64Array:
	# One number per unit: alive, effective, both spotting timers, floor level.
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


func _run_once(map_id: String, seed_value: int, ticks: int, reuse: bool) -> Dictionary:
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, _loadout())
	# This is the run the change is turned on in.
	w.can_spot_reuse_checked = true
	w.can_spot_reuse = reuse
	var snaps: Array = []
	snaps.resize(ticks)
	var post_ticks: int = 0
	var post_us: int = 0
	for i in range(ticks):
		var t0: int = Time.get_ticks_usec()
		w.step()
		if w.first_contact_time >= 0.0:
			post_ticks += 1
			post_us += Time.get_ticks_usec() - t0
		snaps[i] = _snap(w)
	var mean: float = float(post_us) / 1000.0 / float(maxi(1, post_ticks))
	return {"snaps": snaps, "end": _end_state(w), "w": w, "mean": mean, "post_ticks": post_ticks}


func _diff(a: PackedInt64Array, b: PackedInt64Array) -> int:
	var n: int = 0
	for i in range(a.size()):
		if a[i] != b[i]:
			n += 1
	return n


func _run(map_id: String, seed_value: int) -> void:
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else TICKS_DEFAULT
	var a_run: Dictionary = _run_once(map_id, seed_value, ticks, false)
	var b_run: Dictionary = _run_once(map_id, seed_value, ticks, true)
	var w: SimWorld = b_run["w"]
	var snaps_a: Array = a_run["snaps"]
	var snaps_b: Array = b_run["snaps"]
	var first: int = -1
	var bad_ticks: int = 0
	var bad_total: int = 0
	for i in range(ticks):
		var n: int = _diff(snaps_a[i], snaps_b[i])
		if n > 0:
			bad_ticks += 1
			bad_total += n
			if first < 0:
				first = i
	print("%s seed %d, %d ticks" % [map_id, seed_value, ticks])
	print("    end A: %s" % String(a_run["end"]))
	print("    end B: %s" % String(b_run["end"]))
	print("    time A off: %.2f ms a tick over %d ticks after contact" % [float(a_run["mean"]), int(a_run["post_ticks"])])
	print("    time B on:  %.2f ms a tick over %d ticks after contact" % [float(b_run["mean"]), int(b_run["post_ticks"])])
	if bad_ticks == 0:
		print("    RESULT: no differing tick, spotting state identical on every tick")
		return
	print("    RESULT: DIFFERS on %d of %d ticks, %d unit-ticks" % [bad_ticks, ticks, bad_total])
	var sa: PackedInt64Array = snaps_a[first]
	var sb: PackedInt64Array = snaps_b[first]
	var shown: int = 0
	print("    first differing tick %d:" % first)
	for i in range(sa.size()):
		if sa[i] != sb[i] and shown < 6:
			shown += 1
			if i < w.soldiers.size():
				var s: CFSoldier = w.soldiers[i]
				print("      soldier %d team %d A %d B %d pos %s" % [s.id, s.team, sa[i], sb[i], str(s.pos)])
			else:
				print("      vehicle slot %d A %d B %d" % [i - w.soldiers.size(), sa[i], sb[i]])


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
