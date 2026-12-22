extends SceneTree
## Deploy phase tests: a placement step before Start in skirmish and custom
## games, the placement rules, one move back, and the plan kept with the match
## setup.
## Run: godot --headless --path . -s tests/run_cf_deploy_phase_tests.gd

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
	print("=== Counterfire deploy phase tests ===")
	test_rules()
	test_place_and_undo()
	test_plan_round_trip()
	test_custom_game_step()
	test_skirmish_step()
	test_missions_have_no_step()
	test_source_wiring()
	test_docs()
	print("CHECKS: %d   FAILURES: %d" % [passed + failed, failed])
	for f in failures:
		print("FAILED: ", f)
	quit(0 if failed == 0 else 1)

func test_rules() -> void:
	var w: SimWorld = SimWorld.new(9101, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	var dp: CFDeployPhase = CFDeployPhase.new(w)
	check(dp.soldier_ids().size() >= 6, "every player unit can be placed", str(dp.soldier_ids().size()))
	var zone: Rect2 = CFDeployPhase.zone_rect(w)
	check(zone.size.x > 0.0 and zone.size.y > 0.0, "there is a placement area")
	check(zone.position.x + zone.size.x <= float(w.world_w) * 0.5 + 0.1, "the area is the player's own half")
	var own: Vector2 = w.nav_inf.nearest_free_world(CFDeployPhase.own_anchor(w) + Vector2(40.0, 40.0))
	check(dp.can_place(own), "a free spot in the own area is allowed")
	check(String(dp.check(own)["reason"]) == "", "an allowed spot has no reason")
	check(String(dp.check(w.map_ins_hold())["reason"]) == "ENEMY GROUND", "enemy ground is blocked")
	check(String(dp.check(Vector2(w.map_ins_hold()) + Vector2(-230.0, 0.0))["reason"]) == "ENEMY GROUND", "the enemy area reaches back into the map")
	check(String(dp.check(Vector2(-40.0, -40.0))["reason"]) == "OUT OF AREA", "ground off the map is blocked")
	var wall: Vector2 = Vector2(588.0, 197.0)
	var blocked_reason: String = ""
	var found: bool = false
	for dx in [-20.0, 0.0, 20.0]:
		for dy in [-20.0, 0.0, 20.0]:
			var p: Vector2 = wall + Vector2(dx, dy)
			if w.nav_inf.is_blocked_point(p) and zone.has_point(p):
				blocked_reason = String(dp.check(p)["reason"])
				found = true
				break
		if found:
			break
	check(found and blocked_reason == "BLOCKED", "a building blocks placement", blocked_reason)
	var man: CFSoldier = null
	for s in w.soldiers:
		if s.is_effective() and s.team == CF.Team.US:
			man = s
			break
	check(man != null, "found a unit to measure spacing from")
	var too_close: String = String(dp.check(w.nav_inf.nearest_free_world(man.pos + Vector2(2.0, 0.0)))["reason"])
	check(too_close == "TOO CLOSE" or too_close == "BLOCKED", "two units may not share a spot", too_close)
	var far: Vector2 = w.nav_inf.nearest_free_world(man.pos + Vector2(80.0, 0.0))
	check(bool(dp.check(far, man.id)["ok"]) or String(dp.check(far, man.id)["reason"]) != "TOO CLOSE", "a placed unit does not block his own move")

func test_place_and_undo() -> void:
	var w: SimWorld = SimWorld.new(9102, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	var dp: CFDeployPhase = CFDeployPhase.new(w)
	var sid: int = dp.soldier_ids()[0]
	var s: CFSoldier = w.soldiers[sid]
	var start: Vector2 = s.pos
	var spot: Vector2 = w.nav_inf.nearest_free_world(Vector2(320.0, 520.0))
	check(dp.place(sid, spot) == "", "a legal spot is accepted")
	check(s.pos.distance_to(spot) < 1.0, "the unit stands on the chosen spot")
	check(s.has_move_target == false and s.moving == false, "the unit waits on the spot")
	check(dp.is_placed(sid), "the spot is kept in the plan")
	var bad: String = dp.place(sid, w.map_ins_hold())
	check(bad == "ENEMY GROUND", "the step refuses enemy ground", bad)
	check(dp.undo(), "one move back works")
	check(s.pos.distance_to(start) < 1.0, "the move back puts the unit where it was")
	check(not dp.is_placed(sid), "the move back clears the spot")
	check(not dp.undo(), "only one move back is allowed")

func test_plan_round_trip() -> void:
	var w: SimWorld = SimWorld.new(9103, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	var dp: CFDeployPhase = CFDeployPhase.new(w)
	var ids: Array[int] = dp.soldier_ids()
	var spot: Vector2 = w.nav_inf.nearest_free_world(Vector2(300.0, 500.0))
	dp.place(ids[0], spot)
	var plan: Array = dp.plan()
	check(plan.size() == 1 and (plan[0] as Array).size() == 3, "the plan holds the chosen spots", str(plan))
	var w2: SimWorld = SimWorld.new(9104, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w2.ai_enabled = false
	var dp2: CFDeployPhase = CFDeployPhase.new(w2)
	check(dp2.apply_plan(plan) == 1, "a saved plan goes back onto the map")
	check(w2.soldiers[ids[0]].pos.distance_to(spot) < 1.0, "the saved spot is restored")

func test_custom_game_step() -> void:
	var m: Node = load("res://main.gd").new()
	m._to_menu()
	m.custom_map_id = CFMaps.TEST_ID
	m.custom_mode = "firefight"
	m.custom_side = CF.Team.US
	m.custom_battle_size = CF.SIZE_SKIRMISH
	m._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(m.screen == "battle", "a custom game starts in the battle screen")
	check(bool(m.deploy_active) and m.deploy_phase != null, "a custom game opens the placement step")
	check(m.world.time == 0.0, "no tick runs before Start")
	check(int(m.deploy_man) >= 0, "a unit is selected for placement")
	var sid: int = int(m.deploy_man)
	var spot: Vector2 = m.world.nav_inf.nearest_free_world(Vector2(280.0, 520.0))
	var reason: String = m.deploy_place_at(sid, spot)
	check(reason == "", "the step takes a legal spot", reason)
	check(m.world.soldiers[sid].pos.distance_to(spot) < 1.0, "the unit moves in the step")
	check(bool(m.deploy_undo_ready()), "one move back is offered")
	check(m.deploy_undo_move(), "the move back works")
	check(not m.deploy_undo_move(), "a second move back is refused")
	m.deploy_place_at(sid, m.world.nav_inf.nearest_free_world(Vector2(300.0, 540.0)))
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.deploy_active), "START leaves the placement step")
	check(m.deploy_saved_plan.size() >= 1, "the placement is saved with the match setup", str(m.deploy_saved_plan))
	check(m.deploy_saved_key != "", "the saved placement has a match key")
	# The same setup again reuses the saved placement.
	m._to_menu()
	m._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(bool(m.deploy_active), "the next custom game opens the placement step again")
	check(m.deploy_phase.placed.size() >= 1, "the saved placement is back on the map", str(m.deploy_phase.placed.size()))
	m.free()

func test_skirmish_step() -> void:
	var m: Node = load("res://main.gd").new()
	m._to_menu()
	m._handle_ui({"action": "start_existing_mode", "data": "classic", "rect": Rect2()}, Vector2.ZERO)
	check(m.menu_page == "custom_loadout", "the skirmish opens its force picker first")
	m._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(m.screen == "battle", "a skirmish starts in the battle screen")
	check(bool(m.deploy_active) and m.deploy_phase != null, "a skirmish opens the placement step")
	check(m.world.time == 0.0, "the skirmish waits for Start")
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.deploy_active), "the skirmish starts after Start")
	m.free()

func test_missions_have_no_step() -> void:
	var m: Node = load("res://main.gd").new()
	m._start_mission("first_contact")
	check(m.screen == "battle", "a mission starts in the battle screen")
	check(not bool(m.deploy_active), "missions keep their briefing and have no placement step")
	m.free()

func test_source_wiring() -> void:
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(main_src.contains("not deploy_active and world.result"), "the sim does not tick during the placement step")
	check(main_src.contains("_begin_deploy_phase()"), "the battle start opens the step")
	check(main_src.contains("deploy_saved_plan") and main_src.contains("deploy_saved_key"), "the plan is kept with the match setup")
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("_draw_deploy_phase") and ui_src.contains("CFDeployPhase.zone_rect"), "the HUD draws the placement area")
	check(ui_src.contains("\"deploy_undo\"") and ui_src.contains("\"deploy_start\""), "the HUD offers UNDO and START")

func test_docs() -> void:
	var path: String = "res://docs/cf-deploy-phase.md"
	check(FileAccess.file_exists(path), "the deploy phase doc exists")
	if FileAccess.file_exists(path):
		var src: String = FileAccess.open(path, FileAccess.READ).get_as_text()
		check(src.contains("placement") and src.contains("ENEMY GROUND") and src.contains("UNDO"), "the doc covers the rules and the controls")
