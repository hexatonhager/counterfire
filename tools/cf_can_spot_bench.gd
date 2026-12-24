extends SceneTree
## Time the can-spot change against the plain pass, alternating the two in one
## process so machine noise hits both runs the same way.
##
## Each pair is one run with can_spot_reuse off and one with it on. The fight is
## the same seed every time, so both runs do the same work. The time printed is
## the mean over the ticks after first contact, which is when spotting happens.
##
## Run: godot --headless --path . -s res://tools/cf_can_spot_bench.gd
## Env CF_ONLY=map:seed for one seed, CF_TICKS (default 1800), CF_PAIRS (default 2).

const TICKS_DEFAULT: int = 1800


func _loadout() -> Array:
	return CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)


func _run_once(map_id: String, seed_value: int, ticks: int, reuse: bool) -> Dictionary:
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, _loadout())
	w.can_spot_reuse_checked = true
	w.can_spot_reuse = reuse
	var post_ticks: int = 0
	var post_us: int = 0
	var h: int = 0
	for i in range(ticks):
		var t0: int = Time.get_ticks_usec()
		w.step()
		if w.first_contact_time >= 0.0:
			post_ticks += 1
			post_us += Time.get_ticks_usec() - t0
	for s in w.soldiers:
		h = (h * 31 + s.id * 7 + (1 if s.alive else 0) + int(s.pos.x * 10.0) + int(s.pos.y * 10.0)) & 0x7fffffff
	return {"mean": float(post_us) / 1000.0 / float(maxi(1, post_ticks)), "fingerprint": h}


func _run(map_id: String, seed_value: int) -> void:
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else TICKS_DEFAULT
	var pairs: int = int(OS.get_environment("CF_PAIRS")) if OS.get_environment("CF_PAIRS") != "" else 2
	var off_sum: float = 0.0
	var on_sum: float = 0.0
	print("%s seed %d, %d ticks, %d pairs" % [map_id, seed_value, ticks, pairs])
	for p in range(pairs):
		var a: Dictionary = _run_once(map_id, seed_value, ticks, false)
		var b: Dictionary = _run_once(map_id, seed_value, ticks, true)
		off_sum += float(a["mean"])
		on_sum += float(b["mean"])
		print("    pair %d: off %.2f ms a tick, on %.2f ms a tick, fingerprints %d and %d" % [p + 1, float(a["mean"]), float(b["mean"]), int(a["fingerprint"]), int(b["fingerprint"])])
	var off_mean: float = off_sum / float(pairs)
	var on_mean: float = on_sum / float(pairs)
	var cut: float = off_mean - on_mean
	print("    mean off %.2f ms, on %.2f ms, change %+.2f ms a tick (%.1f per cent of the tick)" % [off_mean, on_mean, -cut, 100.0 * cut / maxf(0.01, off_mean)])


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
