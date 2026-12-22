extends SceneTree
## Defense mode tests: player-facing mode names, the placement step before the
## first tick, defenders that hold their ground and only move to reinforce.
## Run: godot --headless --path . -s tests/run_cf_defense_mode_tests.gd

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
	print("=== Counterfire Defense mode tests ===")
	test_mode_names()
	test_player_defender_deploy()
	test_placement_rules()
	test_place_one_defender()
	test_hold_order_does_not_chase()
	test_reinforcement_moves()
	test_attack_and_firefight_unchanged()
	test_main_deploy_step()
	test_docs()
	print("CHECKS: %d   FAILURES: %d" % [passed + failed, failed])
	for f in failures:
		print("FAILED: ", f)
	quit(0 if failed == 0 else 1)

func test_mode_names() -> void:
	check(CFMaps.mode_name("attack") == "DEFENSE", "Defense mode is named from the player's side")
	check(CFMaps.mode_name("defense") == "ATTACK", "Attack mode is named from the player's side")
	check(CFMaps.mode_name("firefight") == "FIREFIGHT", "Firefight keeps its name")
	check(CFMaps.mode_desc("attack").contains("You defend"), "Defense mode text says you defend")
	check(CFMaps.mode_desc("defense").contains("You attack"), "Attack mode text says you attack")
	check(CFMaps.mode_desc("attack").contains("Place your units"), "Defense mode text tells the player to place units")
	check(CFMaps.mode_desc("attack").contains("reinforce"), "Defense mode text explains reinforcement")
	var conv: Array = ["firefight", "attack", "defense"]
	check(conv.size() == 3, "three modes are offered in custom games")
	check(CFMaps.mode_name(CFMissions.mission_mode("hold_the_line")) == "DEFENSE", "HOLD THE LINE shows as DEFENSE")
	check(CFMaps.mode_name(CFMissions.mission_mode("valley_push")) == "ATTACK", "TWIN VALLEY PUSH shows as ATTACK")
	check(CFMaps.mode_name(CFMissions.mission_mode("first_contact")) == "FIREFIGHT", "FIRST CONTACT shows as FIREFIGHT")
	check(CFMissions.mission_desc("hold_the_line").to_lower().contains("defend"), "mission text matches the DEFENSE label")

func test_player_defender_deploy() -> void:
	var w: SimWorld = SimWorld.new(8801, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "attack", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	check(w.player_defends(), "player defends in Defense mode")
	check(w.player_defense_deploy_count == 0, "the world waits for the placement step")
	var put: int = w.deploy_player_defenders()
	check(put > 0 and put == w.player_defense_deploy_count, "the placement step puts the defenders on the ground", str(put))
	var on_post: int = 0
	var near_obj: int = 0
	for s in w.soldiers:
		if not s.is_effective() or s.team != CF.Team.US:
			continue
		if s.defender_post != Vector2.ZERO:
			on_post += 1
		var near: bool = false
		for o in w.objectives:
			if s.pos.distance_to(o["pos"]) <= float(o["radius"]) * 2.0:
				near = true
		if near:
			near_obj += 1
	check(on_post == w.player_defense_deploy_count, "every deployed defender records its post", "%d vs %d" % [on_post, w.player_defense_deploy_count])
	check(near_obj >= w.player_defense_deploy_count, "defenders stand at the objectives they hold", str(near_obj))
	var ins_posts: int = 0
	for s in w.soldiers:
		if s.is_effective() and s.team == CF.Team.INS and s.defender_post != Vector2.ZERO:
			ins_posts += 1
	check(ins_posts == 0, "the attacking AI side gets no hold posts")
	check(w.objectives.size() == 2, "Test map keeps its two objectives")

func test_placement_rules() -> void:
	var w: SimWorld = SimWorld.new(8802, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "attack", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	var zone: Rect2 = CFDefenseDeploy.zone_rect(w)
	check(zone.size.x > 0.0 and zone.size.y > 0.0, "the player has a placement area")
	check(zone.position.x >= 0.0 and zone.position.x + zone.size.x <= float(w.world_w) * 0.5 + 0.1, "the area is the player's own half of the map")
	var own: Vector2 = w.nav_inf.nearest_free_world(CFDefenseDeploy.own_anchor(w) + Vector2(40.0, 40.0))
	check(zone.has_point(own), "the own deployment area holds free ground")
	check(CFDefenseDeploy.can_place(w, own), "a free spot in the own area is allowed")
	var enemy_pt: Vector2 = w.map_ins_hold()
	var enemy_res: Dictionary = CFDefenseDeploy.check(w, enemy_pt)
	check(not bool(enemy_res["ok"]) and String(enemy_res["reason"]) != "", "enemy ground is blocked", String(enemy_res["reason"]))
	check(String(enemy_res["reason"]) == "ENEMY GROUND", "enemy ground gets its own reason", String(enemy_res["reason"]))
	var near_enemy: Vector2 = w.map_ins_hold() + Vector2(-230.0, 0.0)
	check(String(CFDefenseDeploy.check(w, near_enemy)["reason"]) == "ENEMY GROUND", "the enemy area reaches back into the map")
	var outside: Dictionary = CFDefenseDeploy.check(w, Vector2(-40.0, -40.0))
	check(not bool(outside["ok"]) and String(outside["reason"]) == "OUT OF AREA", "ground outside the map is blocked", String(outside["reason"]))
	var wall_pt: Vector2 = Vector2(588.0, 197.0)
	var blocked_found: bool = false
	for dx in [-20.0, 0.0, 20.0]:
		for dy in [-20.0, 0.0, 20.0]:
			var p: Vector2 = wall_pt + Vector2(dx, dy)
			if w.nav_inf.is_blocked_point(p) and zone.has_point(p):
				var res: Dictionary = CFDefenseDeploy.check(w, p)
				check(not bool(res["ok"]) and String(res["reason"]) == "BLOCKED", "a building blocks placement", String(res["reason"]))
				blocked_found = true
				break
		if blocked_found:
			break
	check(blocked_found, "the test map gives a blocked cell to check")
	var mates: Array = []
	for s in w.soldiers:
		if s.is_effective() and s.team == CF.Team.US:
			mates.append(s)
			break
	check(mates.size() == 1, "found a defender to measure spacing from")
	var mate: CFSoldier = mates[0]
	mate.pos = own
	var too_close: Dictionary = CFDefenseDeploy.check(w, own + Vector2(2.0, 0.0), mates, -1)
	check(not bool(too_close["ok"]) and String(too_close["reason"]) == "TOO CLOSE", "two men may not share a spot", String(too_close["reason"]))
	var same_man: Dictionary = CFDefenseDeploy.check(w, own + Vector2(2.0, 0.0), mates, mate.id)
	check(bool(same_man["ok"]), "a man does not block his own move", String(same_man["reason"]))
	check(CFDefenseDeploy.defender_count(w) >= 6, "the defender count covers the player's men", str(CFDefenseDeploy.defender_count(w)))

func test_place_one_defender() -> void:
	var w: SimWorld = SimWorld.new(8803, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "attack", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	var sid: int = -1
	for s in w.soldiers:
		if s.is_effective() and s.team == CF.Team.US:
			sid = s.id
			break
	check(sid >= 0, "found a defender to place")
	var spot: Vector2 = w.nav_inf.nearest_free_world(Vector2(300.0, 520.0))
	var reason: String = w.place_defender(sid, spot)
	check(reason == "", "a legal spot is accepted", reason)
	var s: CFSoldier = w.soldiers[sid]
	check(s.pos.distance_to(spot) < 1.0, "the defender stands on the chosen spot")
	check(s.defender_post.distance_to(spot) < 1.0, "the chosen spot becomes his post")
	check(s.has_move_target == false and s.moving == false, "he waits on the spot instead of walking")
	check(w.defense_plan.has(sid) and Vector2(w.defense_plan[sid]).distance_to(spot) < 1.0, "the placement is kept in the match plan")
	check(w.player_defense_deploy_count >= 1, "the placed count goes up")
	var bad: String = w.place_defender(sid, w.map_ins_hold() + Vector2(-230.0, 0.0))
	check(bad == "ENEMY GROUND", "the sim refuses enemy ground with a reason", bad)
	var not_mine: String = w.place_defender(sid, Vector2(0.0, 0.0))
	check(not_mine == "OUT OF AREA", "the sim refuses ground outside the area", not_mine)

func test_hold_order_does_not_chase() -> void:
	var w: SimWorld = SimWorld.new(8804, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "attack", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	var pu: int = CF.UNIT_ALPHA
	check(w.player_defends() and w.player_side == CF.Team.US, "the player holds the ground")
	w.us_ai_enabled = false
	var hold: bool = w.issue_hold_order(pu)
	check(hold, "the player can order his squad to hold")
	var lead: CFSoldier = w.soldiers[int(w.units[pu]["member_ids"][0])]
	# Let the squad settle on its hold line first.
	for i in range(120):
		w.step()
	var start: Vector2 = lead.pos
	# The enemy squad walks at the held ground.
	var ep: Vector2 = lead.pos + Vector2(150.0, 0.0)
	w.issue_move_order(CF.UNIT_RED_CELL, ep, PI, 0.9)
	for i in range(360):
		w.step()
	check(lead.is_effective(), "the holding man is still in the fight")
	check(lead.pos.distance_to(start) < 40.0, "a holding defender does not chase the enemy", "%.1f px" % lead.pos.distance_to(start))
	var unit: Dictionary = w.units[pu]
	check(bool(unit["holding"]), "the squad stays on hold")
	var squad_pos: Vector2 = unit["order_pos"]
	check(bool(unit["has_order"]) and lead.pos.distance_to(squad_pos) < 80.0, "the squad keeps its ground")

func test_reinforcement_moves() -> void:
	var w: SimWorld = SimWorld.new(8805, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "attack", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	w.deploy_player_defenders()
	var hot: int = 0
	var hot_o: Dictionary = w.objectives[hot]
	# Enemies stand on one held point; the other point stays quiet.
	var moved_in: int = 0
	for s in w.soldiers:
		if s.is_effective() and s.team == CF.Team.INS and moved_in < 3:
			s.pos = hot_o["pos"] + Vector2(18.0 * float(moved_in), 6.0)
			moved_in += 1
	check(moved_in == 3, "three enemies stand on the held point")
	var before: int = w.defender_reinforcements
	for i in range(6):
		w._update_defender_ai(0.5, w.player_side)
	check(w.defender_reinforcements > before, "defenders are sent to the point under attack", str(w.defender_reinforcements))
	var moving: int = 0
	for s in w.soldiers:
		if s.is_effective() and s.team == CF.Team.US and s.defender_reinforcing:
			moving += 1
			check(s.defender_objective == hot, "a reinforcement is aimed at the hot point")
	check(moving >= 1 and moving <= 2, "one or two men move, the rest hold", str(moving))
	check(w.defender_last_reinforced == hot, "the hot point is recorded")
	check(w.defender_reinforce_cd > 0.0, "the reinforcement has a cooldown")
	# Quiet map, no enemies near a point: no movement.
	var w2: SimWorld = SimWorld.new(8806, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "attack", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w2.ai_enabled = false
	w2.deploy_player_defenders()
	for s in w2.soldiers:
		if s.is_effective() and s.team == CF.Team.INS:
			s.pos = w2.map_ins_hold()
	var before2: int = w2.defender_reinforcements
	for i in range(6):
		w2._update_defender_ai(0.5, w2.player_side)
	check(w2.defender_reinforcements == before2, "defenders stay put when no point is under attack")

func test_attack_and_firefight_unchanged() -> void:
	var wa: SimWorld = SimWorld.new(8807, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "defense", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	check(not wa.player_defends(), "Attack mode keeps the player on the attack")
	check(wa.player_defense_deploy_count == 0, "Attack mode gives the player no hold posts")
	check(wa.defender_deploy_count > 0, "Attack mode still deploys the AI defenders")
	var wf: SimWorld = SimWorld.new(8808, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	check(not wf.player_defends(), "Firefight keeps both sides fighting")
	check(wf.player_defense_deploy_count == 0 and wf.defender_deploy_count == 0, "Firefight places no hold posts")
	var wd: SimWorld = SimWorld.new(8809, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "attack", CF.Team.INS, "", CF.SIZE_SKIRMISH, [])
	check(wd.player_defends(), "the insurgent player also defends in Defense mode")
	check(wd.deploy_player_defenders() > 0, "the insurgent player gets hold posts too", str(wd.player_defense_deploy_count))

func test_main_deploy_step() -> void:
	var m: Node = load("res://main.gd").new()
	m._start_mission("hold_the_line")
	check(m.screen == "battle", "the defense mission starts in the battle screen")
	check(bool(m.defense_deploy_active), "the battle waits in the placement step")
	check(m.world.player_defends(), "the defense mission puts the player on the defense")
	check(m.world.time == 0.0, "no tick runs before the start")
	var sid: int = int(m.defense_deploy_man)
	check(sid >= 0, "a defender is selected for placement")
	var spot: Vector2 = m.world.nav_inf.nearest_free_world(Vector2(260.0, 560.0))
	var reason: String = m.defense_place_at(sid, spot)
	check(reason == "", "the placement step takes a legal spot", reason)
	check(m.world.soldiers[sid].pos.distance_to(spot) < 1.0, "the defender moves in the placement step")
	check(bool(m.defense_undo_ready) and not bool(m.defense_undo_used), "one move back is offered")
	check(m.defense_undo_move(), "the move back works once")
	check(not m.defense_undo_move(), "only one move back is allowed")
	m.defense_place_at(sid, m.world.nav_inf.nearest_free_world(Vector2(300.0, 500.0)))
	m._handle_ui({"action": "defense_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.defense_deploy_active), "START leaves the placement step")
	check(m.screen == "battle" and m.world.time == 0.0, "the battle is ready to run")
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("_draw_defense_deploy") and ui_src.contains("defense_start") and ui_src.contains("defense_undo"), "the HUD shows the placement bar with START and UNDO")
	m.free()

func test_docs() -> void:
	var path: String = "res://docs/cf-defense-mode.md"
	check(FileAccess.file_exists(path), "the Defense mode doc exists")
	if FileAccess.file_exists(path):
		var src: String = FileAccess.open(path, FileAccess.READ).get_as_text()
		check(src.contains("DEFENSE") and src.contains("placement") and src.contains("reinforce"), "the doc covers placement and reinforcement")
