extends SceneTree
## Jump bar cache suite: the grand battle jump bar asks main for the squad list
## on every frame it draws, and a frame can draw many times between two sim
## ticks. Main builds the list once a tick and hands out the same array, so the
## bar costs one walk of the squads a tick, not one a frame.
## Run: godot --headless --path . -s tests/run_cf_jump_cache_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

## A battle on the District at grand size, with main's own UI, so main is the
## node that draws the jump bar.
func _grand_battle() -> void:
	main._to_menu()
	main.custom_map_id = CFMaps.DISTRICT_ID
	main.custom_mode = "firefight"
	main.custom_side = CF.Team.US
	main.custom_battle_size = CF.SIZE_GRAND
	main._open_loadout("custom")
	main._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	await process_frame
	main.world.ai_enabled = false

func _ids() -> String:
	return str(CFMarkerOrders.player_jump_squads_cached(main))

# --- the cache itself -------------------------------------------------------

func test_one_build_per_tick() -> void:
	await _grand_battle()
	check(main.screen == "battle", "the grand battle starts", String(main.screen))
	check(int(main.world.battle_size) >= CF.SIZE_GRAND, "the battle is at grand size", str(main.world.battle_size))
	var first: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	check(first.size() > 1, "a grand battle has more than one squad to jump to", str(first.size()))
	main.jump_cache_builds = 0
	main._jump_cache_tick = -1
	var a: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	var b: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	var c: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	check(main.jump_cache_builds == 1, "three reads in one tick build the list once", str(main.jump_cache_builds))
	check(a == b and b == c, "every read in the tick gives the same list")
	check(is_same(a, c), "the reads hand out the same array, not a copy a frame", "different arrays")
	var tick: int = main.world.tick
	main.world.tick = tick + 1
	CFMarkerOrders.player_jump_squads_cached(main)
	check(main.jump_cache_builds == 2, "a new tick builds the list again", str(main.jump_cache_builds))
	main.world.tick = tick
	main._jump_cache = a
	check(CFMarkerOrders.player_jump_squads_cached(main).size() == first.size(), "going back to the old tick still gives a full list")

func test_new_world_is_not_the_old_list() -> void:
	# A second battle in the same main node has its own world and its own list,
	# even when the tick number happens to match.
	var before: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	var old_id: int = int(main.world.get_instance_id())
	main.jump_cache_builds = 0
	var w: SimWorld = SimWorld.new(9901, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, [])
	w.ai_enabled = false
	main.world = w
	main.screen = "battle"
	var after: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	check(main.jump_cache_builds == 1, "a new world builds its own list", str(main.jump_cache_builds))
	check(int(main.world.get_instance_id()) != old_id, "the world really changed")
	check(after.size() > 0, "the new battle has squads to jump to", str(after.size()))

func test_no_world() -> void:
	# No world at all, then put one back so the node shuts down with a battle
	# in hand rather than drawing nothing on the way out.
	var held: SimWorld = main.world
	main.world = null
	var n: int = main.jump_cache_builds
	check(CFMarkerOrders.player_jump_squads_cached(main).is_empty(), "no world gives an empty list")
	check(main.jump_cache_builds == n, "no world builds nothing", str(main.jump_cache_builds))
	main.world = held
	check(CFMarkerOrders.player_jump_squads_cached(main).size() > 0, "a world put back builds its list again")

# --- what the bar draws -----------------------------------------------------

## The bar reads the cache, and a paused battle that draws five frames builds the
## list once, so the cost is a tick, not a frame.
func test_bar_reads_the_cache() -> void:
	await _grand_battle()
	var ui_src: String = CFUiSource.text()
	var bar_at: int = ui_src.find("func _draw_jump_bar(")
	check(bar_at >= 0, "the jump bar is where the suite expects it")
	var bar_src: String = ui_src.substr(bar_at, 700) if bar_at >= 0 else ""
	check(bar_src.contains("player_jump_squads_cached"), "the jump bar reads the cached list")
	# Hold the sim still for a few drawn frames: main keeps drawing, the tick
	# does not move, and the bar must not rebuild the list on each frame.
	main.set_process(false)
	main.jump_cache_builds = 0
	var tick_before: int = main.world.tick
	main.ui.queue_redraw()
	for i in range(5):
		await process_frame
	main.set_process(true)
	check(main.world.tick == tick_before, "a still battle holds its tick", str(main.world.tick - tick_before))
	check(main.jump_cache_builds <= 1, "five drawn frames on one tick build the list once", str(main.jump_cache_builds))

# --- the list still follows the battle -------------------------------------

func test_dead_squad_leaves_the_bar() -> void:
	await _grand_battle()
	var squads: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	check(squads.size() > 2, "there are squads to drop", str(squads.size()))
	var uid: int = int(squads[squads.size() - 1])
	for mid in main.world.units[uid]["member_ids"]:
		(main.world.soldiers[int(mid)] as CFSoldier).alive = false
	main.world.tick += 1
	var after: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	check(not after.has(uid), "a squad with no men left leaves the jump bar", str(after))
	check(after.size() == squads.size() - 1 or after.size() == 1, "the bar loses exactly that squad", "%d then %d" % [squads.size(), after.size()])

func test_group_toggle_still_works() -> void:
	await _grand_battle()
	var squads: Array[int] = CFMarkerOrders.player_jump_squads_cached(main)
	main.group_units.clear()
	CFMarkerOrders._toggle_group_all(main)
	check(main.group_units.size() == squads.size(), "the group takes every squad on the bar", "%d vs %d" % [main.group_units.size(), squads.size()])
	CFMarkerOrders._toggle_group_all(main)
	check(main.group_units.is_empty(), "a second press clears the group")

func _initialize() -> void:
	print("=== Counterfire jump cache tests ===")
	main = load("res://main.gd").new()
	main.shot_mode = false
	get_root().add_child(main)
	await process_frame
	await test_one_build_per_tick()
	await test_bar_reads_the_cache()
	await test_dead_squad_leaves_the_bar()
	await test_group_toggle_still_works()
	await test_new_world_is_not_the_old_list()
	await test_no_world()
	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
