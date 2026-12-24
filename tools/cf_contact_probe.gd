extends SceneTree
## Post-contact step cost probe for 32 squads x 12 men a side at 30 Hz.
## Runs a whole fight, then reports the ticks after first contact on their own:
## mean, worst, how many went over the 33.33 ms frame, and which pass costs the
## most in that window. The window matters because the opening march is cheap.
## Run: godot --headless --path . -s res://tools/cf_contact_probe.gd
## Env CF_TICKS (default 1800), CF_ONLY=map:seed, CF_PROF=1 prints every pass.

func _run(map_id: String, seed_value: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	for i in range(6):
		w.step()
	SimWorld.step_prof = {}
	SimWorld.step_prof_on = true
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else 1800
	var total_ms: float = 0.0
	var over_all: int = 0
	var worst_all: float = 0.0
	var post_ms: float = 0.0
	var post_ticks: int = 0
	var post_over: int = 0
	var post_worst: float = 0.0
	var post_worst_tick: int = -1
	var post_worst_snap: Dictionary = {}
	var contact_tick: int = -1
	var prev_totals: Dictionary = {}
	var over_sums: Dictionary = {}
	var under_sums: Dictionary = {}
	var under_ticks: int = 0
	for i in range(ticks):
		SimWorld._sp_t0 = Time.get_ticks_usec()
		var t0: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		total_ms += ms
		if ms > 33.333:
			over_all += 1
		if ms > worst_all:
			worst_all = ms
		if w.first_contact_time >= 0.0:
			if contact_tick < 0:
				contact_tick = i
				# Everything before contact is dropped, so the pass figures
				# below are the fight only.
				SimWorld.step_prof = {}
				prev_totals = {}
			post_ms += ms
			post_ticks += 1
			var this_tick: Dictionary = {}
			for k in SimWorld.step_prof.keys():
				this_tick[String(k)] = float(int((SimWorld.step_prof[k] as Array)[0])) - float(int(prev_totals.get(String(k), 0)))
			if ms > 33.333:
				post_over += 1
				for k in this_tick.keys():
					over_sums[k] = float(over_sums.get(k, 0.0)) + float(this_tick[k])
			else:
				under_ticks += 1
				for k in this_tick.keys():
					under_sums[k] = float(under_sums.get(k, 0.0)) + float(this_tick[k])
			if ms > post_worst:
				post_worst = ms
				post_worst_tick = i
				post_worst_snap = {}
				for k in SimWorld.step_prof.keys():
					var r: Array = SimWorld.step_prof[k]
					var pt: float = float(int(prev_totals.get(String(k), 0)))
					post_worst_snap[String(k)] = [float(int(r[0])) - pt, float(int(r[1]))]
		prev_totals = {}
		for k in SimWorld.step_prof.keys():
			prev_totals[String(k)] = int((SimWorld.step_prof[k] as Array)[0])
	SimWorld.step_prof_on = false
	var us_down: int = 0
	var ins_down: int = 0
	for s in w.soldiers:
		if not s.is_effective():
			if s.team == CF.Team.US:
				us_down += 1
			else:
				ins_down += 1
	print("%s seed %d whole run: mean %.2f ms, worst %.2f ms, over %d of %d" % [map_id, seed_value, total_ms / float(ticks), worst_all, over_all, ticks])
	if post_ticks == 0:
		print("    no contact in %d ticks" % ticks)
		return
	print("    line of sight cache: %s, queries %d, hits %d (%.1f%%), misses %d, clears %d" % ["on" if w.los_cell_cache else "off", w.los_q, w.los_cell_hit, 100.0 * float(w.los_cell_hit) / float(maxi(1, w.los_q)), w.los_cell_miss, w.los_cell_clears])
	print("    after contact: %d ticks, mean %.2f ms, worst %.2f ms, over %d of %d (%.0f%%)" % [post_ticks, post_ms / float(post_ticks), post_worst, post_over, post_ticks, 100.0 * float(post_over) / float(post_ticks)])
	print("    first contact %.2f s at tick %d, us down %d, ins down %d" % [w.first_contact_time, contact_tick, us_down, ins_down])
	print("    where the over-33.33 ms ticks go (mean ms per pass on over ticks, and on the rest):")
	var orows: Array = []
	for k in over_sums.keys():
		var om: float = float(over_sums[k]) / 1000.0 / float(maxi(1, post_over))
		var um: float = float(under_sums.get(k, 0.0)) / 1000.0 / float(maxi(1, under_ticks))
		orows.append([om, String(k), um])
	orows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	for r in orows.slice(0, 8):
		print("      %-22s over ticks %6.2f ms, other ticks %6.2f ms" % [String(r[1]), float(r[0]), float(r[2])])
	if OS.get_environment("CF_PROF") == "1":
		print("    passes over the whole fight window (worst tick, mean per tick):")
		var rows: Array = []
		for k in SimWorld.step_prof.keys():
			var r: Array = SimWorld.step_prof[k]
			rows.append([float(int(r[1])) / 1000.0, String(k), float(int(r[0])) / 1000.0 / float(post_ticks)])
		rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
		for r in rows.slice(0, 10):
			print("      %-22s worst %8.2f ms, mean %6.2f ms" % [String(r[1]), float(r[0]), float(r[2])])
		print("    the worst tick (%d) spent, by pass:" % post_worst_tick)
		var srows: Array = []
		for k in post_worst_snap.keys():
			var rr: Array = post_worst_snap[k]
			srows.append([float(rr[0]) / 1000.0, String(k), float(rr[1]) / 1000.0])
		srows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
		for r in srows.slice(0, 10):
			print("      %-22s %8.2f ms this tick, its worst %8.2f ms" % [String(r[1]), float(r[0]), float(r[2])])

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
