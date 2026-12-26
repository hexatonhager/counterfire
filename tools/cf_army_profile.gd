extends SceneTree
## 384 v 384 match profile. One world, the game's own path: the Test map at
## field army size resolves to Old District, both sides on AI, default force.
## Prints the 240-tick window (same shape as frame_budget) with every phase,
## then runs a full match to its result and prints the total sim cost.
## Run: godot --headless --path . -s res://tools/cf_army_profile.gd [-- map_id] [-- window_ticks] [-- full 1]

func _world(map_id: String, seed_v: int) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	w.us_ai_enabled = true
	return w

func _print_rows(stats: Dictionary, total_ms: float, ticks: int) -> void:
	var rows: Array = []
	for k in stats.keys():
		var r: Array = stats[k]
		rows.append([float(int(r[0])) / 1000.0 / float(ticks), String(k), float(int(r[1])) / 1000.0, int(r[2])])
	rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	var rank: int = 0
	for r in rows:
		rank += 1
		var pct: float = 100.0 * (float(r[0]) * float(ticks)) / maxf(total_ms, 0.0001)
		print("  %2d. %-22s mean %6.2f ms  worst %7.2f ms  tick %4d  %4.0f%%" % [rank, String(r[1]), float(r[0]), float(r[2]), int(r[3]), pct])

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var map_arg: String = "test"
	var window: int = 240
	var full: bool = true
	var seed_v: int = 7711
	for i in range(args.size()):
		if String(args[i]) == "--map" and i + 1 < args.size():
			map_arg = String(args[i + 1])
		elif String(args[i]) == "--window" and i + 1 < args.size():
			window = int(args[i + 1])
		elif String(args[i]) == "--seed" and i + 1 < args.size():
			seed_v = int(args[i + 1])
		elif String(args[i]) == "--full" and i + 1 < args.size():
			full = int(args[i + 1]) != 0
	# Warm up on the resolved map without logging the world construction.
	var w: SimWorld = _world(map_arg, seed_v)
	print("=== 384 v 384 profile: pick map %s -> battle map %s, field %d men, step_dt %.3f s, both sides AI ===" % [map_arg, w.map_id, w.soldiers.size(), w.step_dt])
	for i in range(6):
		w.step()
	# Window: every phase measured, same 240 ticks as frame_budget.
	SimWorld.step_prof = {}
	SimWorld.step_prof_on = true
	var total_ms: float = 0.0
	var worst_ms: float = 0.0
	var worst_tick: int = -1
	var over33: int = 0
	var over16: int = 0
	for i in range(window):
		var t0: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		total_ms += ms
		if ms > 33.333:
			over33 += 1
		if ms > 16.667:
			over16 += 1
		if ms > worst_ms:
			worst_ms = ms
			worst_tick = i
	SimWorld.step_prof_on = false
	var mean_ms: float = total_ms / float(window)
	print("--- window %d ticks: mean %.2f ms, worst %.2f ms at tick %d, %d over 33.3 ms, %d over 16.7 ms ---" % [window, mean_ms, worst_ms, worst_tick, over33, over16])
	_print_rows(SimWorld.step_prof, total_ms, window)
	print("--- window total %.1f ms sim CPU, %.0f ms sim CPU per battle second, battle time %.1f s ---" % [total_ms, mean_ms / (1000.0 * w.step_dt) * 1000.0, w.time])
	if not full:
		quit(0)
		return
	# Full match: continue this world to the result (or 120 battle seconds), timing every step.
	var match_ms: float = total_ms
	var match_ticks: int = window
	var match_worst: float = worst_ms
	var cap_ticks: int = int(120.0 / w.step_dt)
	while w.result == "" and match_ticks < cap_ticks:
		var t0b: int = Time.get_ticks_usec()
		w.step()
		var msb: float = float(Time.get_ticks_usec() - t0b) / 1000.0
		match_ms += msb
		match_ticks += 1
		if msb > match_worst:
			match_worst = msb
	print("--- match: result '%s' after %d ticks (%.1f battle s), total sim CPU %.0f ms, mean %.2f ms a step, worst %.2f ms ---" % [w.result, match_ticks, w.time, match_ms, match_ms / float(maxi(match_ticks, 1)), match_worst])
	print("--- match sim CPU per battle second: %.0f ms of 1000 ---" % (match_ms / maxf(w.time, 0.001)))
	quit(0)
