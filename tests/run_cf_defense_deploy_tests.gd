extends SceneTree
## Combined suite: Defense mode placement and the skirmish/custom deploy phase on
## one branch. Both steps place units before the first tick, so only one of them
## may open for a given battle.
## Run: godot --headless --path . -s tests/run_cf_defense_deploy_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire defense and deploy phase tests ===")
	test_custom_game_opens_deploy_only()
	test_skirmish_opens_deploy_only()
	test_defense_mission_opens_defense_only()
	test_defense_skirmish_opens_defense_only()
	test_one_step_runs_the_battle()
	test_source_wiring()
	print("DEFENSE DEPLOY CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _main() -> Node:
	return load("res://main.gd").new()

func _custom(m: Node, mode: String) -> void:
	m._to_menu()
	m.custom_map_id = CFMaps.TEST_ID
	m.custom_mode = mode
	m.custom_side = CF.Team.US
	m.custom_battle_size = CF.SIZE_SKIRMISH
	m._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)

func test_custom_game_opens_deploy_only() -> void:
	var m: Node = _main()
	_custom(m, "firefight")
	check(m.screen == "battle", "a custom game starts in the battle screen")
	check(bool(m.deploy_active) and m.deploy_phase != null, "a custom game opens the deploy phase")
	check(not bool(m.defense_deploy_active), "a custom game does not also open the defense step")
	check(m.world.time == 0.0, "no tick runs while the deploy phase is open")
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.deploy_active), "START closes the deploy phase")
	check(m.world.time == 0.0, "the battle is still ready to run after START")
	m.free()

func test_skirmish_opens_deploy_only() -> void:
	var m: Node = _main()
	m._to_menu()
	m._handle_ui({"action": "start_existing_mode", "data": "classic", "rect": Rect2()}, Vector2.ZERO)
	m._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(bool(m.deploy_active), "a skirmish opens the deploy phase")
	check(not bool(m.defense_deploy_active), "a skirmish does not also open the defense step")
	check(bool(m.deploy_undo_ready()) == false, "a fresh deploy phase has nothing to undo")
	m.free()

func test_defense_mission_opens_defense_only() -> void:
	var m: Node = _main()
	m._start_mission("hold_the_line")
	check(m.screen == "battle", "the defense mission starts in the battle screen")
	check(bool(m.defense_deploy_active), "the defense mission opens the defense step")
	check(not bool(m.deploy_active) and m.deploy_phase == null, "the defense mission does not also open the deploy phase")
	check(m.world.time == 0.0, "no tick runs while the defense step is open")
	var sid: int = int(m.defense_deploy_man)
	check(sid >= 0, "a defender is selected in the defense step")
	var spot: Vector2 = m.world.nav_inf.nearest_free_world(Vector2(260.0, 560.0))
	check(m.defense_place_at(sid, spot) == "", "the defense step takes a legal spot")
	m._handle_ui({"action": "defense_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.defense_deploy_active), "START closes the defense step")
	m.free()

## Defense mode can also be played as a skirmish, so the mode decides the step,
## not the mission id.
func test_defense_skirmish_opens_defense_only() -> void:
	var m: Node = _main()
	_custom(m, "attack")
	check(m.screen == "battle", "a defense skirmish starts in the battle screen")
	check(m.world.player_defends(), "the player holds the ground in a defense skirmish")
	check(bool(m.defense_deploy_active), "a defense skirmish opens the defense step")
	check(not bool(m.deploy_active) and m.deploy_phase == null, "a defense skirmish does not also open the deploy phase")
	var sid: int = int(m.defense_deploy_man)
	if sid >= 0:
		var spot: Vector2 = m.world.nav_inf.nearest_free_world(Vector2(280.0, 540.0))
		check(m.defense_place_at(sid, spot) == "", "the defense skirmish takes a legal spot")
	m._handle_ui({"action": "defense_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.defense_deploy_active), "the defense skirmish starts after START")
	m.free()

## One step at a time: START closes the open step and a second START does
## nothing, so a closed step can never reopen by a stray tap.
func test_one_step_runs_the_battle() -> void:
	var m: Node = _main()
	_custom(m, "firefight")
	check(bool(m.deploy_active), "the deploy phase is open before START")
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.deploy_active), "START closes the deploy phase")
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.deploy_active) and not bool(m.defense_deploy_active), "a second START opens no step")
	check(m.world.tick == 0, "the deploy phase never stepped the world", str(m.world.tick))
	m.free()
	var d: Node = _main()
	d._start_mission("hold_the_line")
	check(bool(d.defense_deploy_active), "the defense step is open before START")
	d._handle_ui({"action": "defense_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(d.defense_deploy_active), "START closes the defense step")
	d._handle_ui({"action": "defense_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(d.defense_deploy_active) and not bool(d.deploy_active), "a second START opens no step in defense mode")
	check(d.world.tick == 0, "the defense step never stepped the world", str(d.world.tick))
	d.free()

func test_source_wiring() -> void:
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(main_src.contains("_begin_defense_deploy()") and main_src.contains("_begin_deploy_phase()"), "the battle start calls both step openers")
	check(main_src.contains("not defense_deploy_active and not deploy_active and world.result"), "the sim waits for both steps")
	check(main_src.contains("if world.player_defends():\n\t\treturn"), "the deploy phase stands down in defense mode")
	check(main_src.contains("\"defense_start\"") and main_src.contains("\"deploy_start\""), "both steps keep their own START action")
	check(main_src.contains("func _defense_click") and main_src.contains("func _deploy_click"), "the two tap handlers keep separate names")
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("_draw_defense_deploy") and ui_src.contains("_draw_deploy_phase"), "the HUD draws both step bars")
