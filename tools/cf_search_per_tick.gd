extends SceneTree
## Searches in any one tick, for the room 2810 condition that option 2 may raise
## the total search count but no single tick may hold more than 60 searches.
## Same setup as tools/cf_nav_cost.gd: 32 a side, Old District, seed 992,
## 1400 ticks, both sides on AI. One row printed for the worst tick.
## Run: godot --headless --path . -s res://tools/cf_search_per_tick.gd -- [size] [ticks] [map] [seed]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var size: int = int(args[0]) if args.size() > 0 else 32
	var ticks: int = int(args[1]) if args.size() > 1 else 1400
	var map_id: String = String(args[2]) if args.size() > 2 else CFMaps.DISTRICT_ID
	var seed_v: int = int(args[3]) if args.size() > 3 else 992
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
	var worst_tick: int = -1
	var worst_searches: int = 0
	var total: int = 0
	var ticks_over_60: int = 0
	var ticks_over_30: int = 0
	for i in range(ticks):
		var before: int = w.nav_inf.find_calls
		w.step()
		var used: int = w.nav_inf.find_calls - before
		total += used
		if used > 60:
			ticks_over_60 += 1
		if used > 30:
			ticks_over_30 += 1
		if used > worst_searches:
			worst_searches = used
			worst_tick = i + 6
	print("searches per tick, size %d, %s, %d ticks, seed %d" % [size, map_id, ticks, seed_v])
	print("worst tick %d with %d searches" % [worst_tick, worst_searches])
	print("ticks over 60 searches: %d, over 30 searches: %d" % [ticks_over_60, ticks_over_30])
	print("total searches: %d" % total)
	quit(0)
