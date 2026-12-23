extends SceneTree
## Find the worst step of the frame budget battle and name the part of the step
## that causes it. Same world, same warmup and same 240 ticks as
## tests/run_cf_frame_budget_tests.gd. Measurement only.
## Run: godot --headless --path . -s res://tools/cf_step_spike.gd

func _initialize() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	for i in range(6):
		w.step()
	SimWorld.step_prof = {}
	SimWorld.step_prof_on = true
	var ticks: int = 240
	var total_ms: float = 0.0
	var over: int = 0
	var worst_ms: float = 0.0
	var worst_tick: int = -1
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
			worst_tick = SimWorld.step_prof_tick
	SimWorld.step_prof_on = false
	print("--- mean %.2f ms, ticks over 33.3 ms: %d of %d, worst %.2f ms at tick %d ---" % [total_ms / float(ticks), over, ticks, worst_ms, worst_tick])
	var rows: Array = []
	for k in SimWorld.step_prof.keys():
		var r: Array = SimWorld.step_prof[k]
		rows.append([float(r[1]) / 1000.0, String(k), float(int(r[0])) / 1000.0 / float(ticks), int(r[2])])
	rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	for r in rows:
		print("  %s worst %.2f ms at tick %d, mean %.2f ms" % [String(r[1]), float(r[0]), int(r[3]), float(r[2])])
	quit()
