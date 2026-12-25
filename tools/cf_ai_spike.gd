extends SceneTree
## Finds the tick where the AI pass costs the most and prints the AI sub timers
## for that tick only. The sub timers are reset every tick so the figures belong
## to one tick. Run: godot --headless --path . -s res://tools/cf_ai_spike.gd -- [size] [ticks] [map] [seed]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var size: int = int(args[0]) if args.size() > 0 else CF.SIZE_SKIRMISH
	var ticks: int = int(args[1]) if args.size() > 1 else 900
	var map_id: String = String(args[2]) if args.size() > 2 else CFMaps.DISTRICT_ID
	var seed_v: int = int(args[3]) if args.size() > 3 else 992
	var battle_map: String = CFMaps.battle_map_id(map_id, size)
	var budget: int = CFSquadBudget.battle_budget(battle_map, size, "firefight")
	var slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", size)
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var spend: int = CFSquadBudget.spend(slots, loadout)
	if spend > budget:
		loadout = CFSquadBudget.ai_choices(slots, budget, loadout)
		spend = CFSquadBudget.spend(slots, loadout)
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	for i in range(6):
		w.step()
	SimWorld.step_prof_on = true
	var worst_ms: float = 0.0
	var worst_tick: int = -1
	var worst_sub: Dictionary = {}
	var total_ai: float = 0.0
	for i in range(ticks):
		SimWorld.step_prof = {}
		SimWorld.ai_sub = {}
		w.step()
		var ai_us: int = 0
		if SimWorld.step_prof.has("ai"):
			ai_us = int(SimWorld.step_prof["ai"][0])
		total_ai += float(ai_us) / 1000.0
		if float(ai_us) > worst_ms * 1000.0:
			worst_ms = float(ai_us) / 1000.0
			worst_tick = w.tick
			var snap: Dictionary = {}
			for k in SimWorld.ai_sub.keys():
				var r: Array = SimWorld.ai_sub[k]
				snap[String(k)] = [int(r[0]), int(r[1])]
			worst_sub = snap
	SimWorld.step_prof_on = false
	print("=== ai spike, size %d, map %s, %d ticks, %d men on the field, seed %d ===" % [size, battle_map, ticks, w.soldiers.size(), seed_v])
	print("--- mean ai phase %.3f ms, worst %.2f ms at tick %d" % [total_ai / float(ticks), worst_ms, worst_tick])
	var rows: Array = []
	for k in worst_sub.keys():
		var r: Array = worst_sub[k]
		rows.append([int(r[1]), int(r[0]), String(k)])
	rows.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for i in range(mini(18, rows.size())):
		print("    %-34s max %8.3f ms  total %8.3f ms  calls %d" % [String(rows[i][2]), float(int(rows[i][0])) / 1000.0, float(int(rows[i][1])) / 1000.0, 0])
	quit()
