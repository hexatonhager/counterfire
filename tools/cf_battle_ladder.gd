extends SceneTree
## One rung of the battle ladder: whole-tick cost of a real AI against AI battle
## at a given size, map and seed. Both sides are on AI. Prints one line.
## Run: godot --headless --path . -s res://tools/cf_battle_ladder.gd -- [size] [map] [seed] [ticks]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var size: int = int(args[0]) if args.size() > 0 else CF.SIZE_SKIRMISH
	var map_id: String = String(args[1]) if args.size() > 1 else CFMaps.DISTRICT_ID
	var seed_v: int = int(args[2]) if args.size() > 2 else 992
	var ticks: int = int(args[3]) if args.size() > 3 else 900
	var battle_map: String = CFMaps.battle_map_id(map_id, size)
	var budget: int = CFSquadBudget.battle_budget(battle_map, size, "firefight")
	var slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", size)
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var spend: int = CFSquadBudget.spend(slots, loadout)
	if spend > budget:
		loadout = CFSquadBudget.ai_choices(slots, budget, loadout)
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	for i in range(6):
		w.step()
	var total_us: int = 0
	var worst_us: int = 0
	var worst_tick: int = -1
	var worst_phase: Dictionary = {}
	var samples: Array = []
	for i in range(ticks):
		SimWorld.step_prof = {}
		SimWorld.step_prof_on = true
		var t0: int = Time.get_ticks_usec()
		w.step()
		var dt: int = Time.get_ticks_usec() - t0
		SimWorld.step_prof_on = false
		total_us += dt
		samples.append(dt)
		if dt > worst_us:
			worst_us = dt
			worst_tick = w.tick
			worst_phase = SimWorld.step_prof.duplicate()
	samples.sort()
	var p95: int = int(samples[int(float(samples.size()) * 0.95)])
	var med: int = int(samples[int(float(samples.size()) * 0.5)])
	print("LADDER size %d map %s seed %d ticks %d men %d: mean %.2f ms, median %.2f ms, p95 %.2f ms, worst %.2f ms at tick %d" % [size, battle_map, seed_v, ticks, w.soldiers.size(), float(total_us) / 1000.0 / float(ticks), float(med) / 1000.0, float(p95) / 1000.0, float(worst_us) / 1000.0, worst_tick])
	var rows: Array = []
	for key in worst_phase.keys():
		var r: Array = worst_phase[key]
		rows.append([int(r[0]), String(key)])
	rows.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	var parts: PackedStringArray = PackedStringArray()
	for i in range(mini(4, rows.size())):
		parts.append("%s %.2f ms" % [String(rows[i][1]), float(int(rows[i][0])) / 1000.0])
	print("    worst tick phases: " + ", ".join(parts))
	quit()
