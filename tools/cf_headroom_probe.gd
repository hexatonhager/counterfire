extends SceneTree
## Frame headroom probe for 32 squads x 12 men a side at 30 Hz.
## Runs 240 steps for each scenario and prints mean, worst, steps over the
## 33.33 ms frame, plus the contact the battle actually reached.
## Run: godot --headless --path . -s res://tools/cf_headroom_probe.gd
## Env CF_PROF=1 also prints the per-pass cost of the worst tick.

func _run(map_id: String, seed_value: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	for i in range(6):
		w.step()
	SimWorld.step_prof = {}
	SimWorld.step_prof_on = true
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else 240
	var total_ms: float = 0.0
	var over: int = 0
	var worst_ms: float = 0.0
	for i in range(ticks):
		SimWorld._sp_t0 = Time.get_ticks_usec()
		var t0: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		total_ms += ms
		if ms > 33.333:
			over += 1
		if ms > worst_ms:
			worst_ms = ms
	SimWorld.step_prof_on = false
	var us_down: int = 0
	var ins_down: int = 0
	for s in w.soldiers:
		if not s.is_effective():
			if s.team == CF.Team.US:
				us_down += 1
			else:
				ins_down += 1
	print("%s seed %d: mean %.2f ms, worst %.2f ms, over %d of %d, us down %d, ins down %d, first contact %s" % [map_id, seed_value, total_ms / float(ticks), worst_ms, over, ticks, us_down, ins_down, "none" if w.first_contact_time < 0.0 else "%.2f s" % w.first_contact_time])
	if OS.get_environment("CF_PROF") == "1":
		var rows: Array = []
		for k in SimWorld.step_prof.keys():
			var r: Array = SimWorld.step_prof[k]
			rows.append([float(r[1]) / 1000.0, String(k), float(int(r[0])) / 1000.0 / float(ticks)])
		rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
		for r in rows.slice(0, 6):
			print("    %s worst %.2f ms, mean %.2f ms" % [String(r[1]), float(r[0]), float(r[2])])

func _initialize() -> void:
	var only: String = OS.get_environment("CF_ONLY")
	if only != "":
		var parts: PackedStringArray = only.split(":")
		_run(parts[0], int(parts[1]))
		quit()
		return
	for map_id in [CFMaps.DISTRICT_ID, CFMaps.VALLEY_ID, CFMaps.CITADEL_ID]:
		for seed_value in [7711, 4242, 17, 903]:
			_run(map_id, seed_value)
	quit()
