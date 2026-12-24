extends SceneTree
## What one AI job costs at the army size, and how much of it is the enemy scan
## over every soldier. Measurement only.
## Run: godot --headless --path . -s res://tools/cf_ai_cost.gd -- [size] [warmup]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var size: int = int(args[0]) if args.size() > 0 else CF.SIZE_ARMY
	var warm: int = int(args[1]) if args.size() > 1 else 90
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	for i in range(warm):
		w.step()
	print("=== ai cost, size %d, %d men, %d units ===" % [size, w.soldiers.size(), w.units.size()])
	# Every AI-controlled infantry unit, twice over.
	var uids: Array = []
	for uid_i in range(w.units.size()):
		var uu: Dictionary = w.units[uid_i]
		if String(uu["kind"]) == "infantry" and not (uu["member_ids"] as Array).is_empty() and w.unit_is_alive(uid_i) and w.ai_controls_team(int(uu["team"])):
			uids.append(uid_i)
	var total_us: int = 0
	var worst_us: int = 0
	var scan_us: int = 0
	var per: Array = []
	for uid_i in uids:
		var team: int = int((w.units[uid_i] as Dictionary)["team"])
		# The enemy scan alone, exactly as _ai_update_unit does it.
		var t: int = Time.get_ticks_usec()
		var hits: int = 0
		for e in w.soldiers:
			if e.is_effective() and e.team != team and e.spot_timer(team) > 0.001:
				hits += 1
		var su: int = Time.get_ticks_usec() - t
		scan_us += su
		t = Time.get_ticks_usec()
		w._ai_update_unit(uid_i)
		var ju: int = Time.get_ticks_usec() - t
		total_us += ju
		if ju > worst_us:
			worst_us = ju
		per.append([ju, uid_i, hits])
	per.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	print("--- %d AI jobs: total %.2f ms, mean %.2f ms a job, worst %.2f ms" % [uids.size(), float(total_us) / 1000.0, float(total_us) / 1000.0 / float(maxi(1, uids.size())), float(worst_us) / 1000.0])
	print("--- enemy scan over all %d men: %.2f ms for all jobs, %.2f ms a job, %.1f%% of the job cost" % [w.soldiers.size(), float(scan_us) / 1000.0, float(scan_us) / 1000.0 / float(maxi(1, uids.size())), 100.0 * float(scan_us) / float(maxi(1, total_us))])
	print("--- is_effective alone: %.4f ms a call; spot_timer alone follows" % [0.0])
	var t2: int = Time.get_ticks_usec()
	var reps: int = 20
	for r in range(reps):
		for e in w.soldiers:
			var _x: bool = e.is_effective()
	print("    is_effective  %.4f ms a call" % (float(Time.get_ticks_usec() - t2) / 1000.0 / float(reps * w.soldiers.size())))
	t2 = Time.get_ticks_usec()
	for r in range(reps):
		for e in w.soldiers:
			var _y: float = e.spot_timer(1)
	print("    spot_timer    %.4f ms a call" % (float(Time.get_ticks_usec() - t2) / 1000.0 / float(reps * w.soldiers.size())))
	for i in range(mini(8, per.size())):
		print("  worst job %d: unit %d, %.2f ms, %d spotted enemies" % [i + 1, int(per[i][1]), float(per[i][0]) / 1000.0, int(per[i][2])])
	quit()
