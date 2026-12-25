extends SceneTree
## How many men the stale path pass re-paths on a real AI battle, seed by seed.
## Prints one line a run: size, map, seed, men on the field, men re-pathed.
## Run: godot --headless --path . -s res://tools/cf_repath_count.gd -- [size] [map] [seed] [ticks]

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
	if CFSquadBudget.spend(slots, loadout) > budget:
		loadout = CFSquadBudget.ai_choices(slots, budget, loadout)
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	var first_tick: int = -1
	for i in range(ticks):
		var before: int = w.repath_count
		w.step()
		if w.repath_count > before and first_tick < 0:
			first_tick = w.tick
	print("REPATH size %d map %s seed %d ticks %d men %d: re-pathed %d, first at tick %d" % [size, battle_map, seed_v, ticks, w.soldiers.size(), w.repath_count, first_tick])
	quit()
