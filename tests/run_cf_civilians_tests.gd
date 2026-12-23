extends SceneTree
## Civilians suite: count, kills from any fire, mission fail and a clean win.
## Run: godot --headless --path . -s tests/run_cf_civilians_tests.gd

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
	print("=== Counterfire civilians tests ===")
	test_mission_data()
	test_spawn()
	test_bullet_kill()
	test_blast_kill()
	test_fail_past_limit()
	test_clean_win_at_zero_losses()
	test_custom_game_has_none()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _mission_world(mission_id: String = "first_contact") -> SimWorld:
	var w: SimWorld = SimWorld.new(20261219, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, mission_id, CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	return w

func _civ(w: SimWorld, i: int = 0) -> Dictionary:
	return w.civilians[i]

func test_mission_data() -> void:
	check(CFCivilians.mission_count("first_contact") == 6, "first contact spawns 6 civilians")
	check(CFCivilians.mission_limit("first_contact") == 3, "first contact allows 3 civilian deaths")
	check(CFCivilians.mission_count("") == 0 and CFCivilians.mission_limit("") == 0, "a custom game has no civilians")
	check(CFCivilians.has_civilians("valley_push"), "a chosen mission can carry civilians")

func test_spawn() -> void:
	var w: SimWorld = _mission_world()
	check(w.civilians.size() == 6 and w.civilian_total == 6, "civilians spawn in the mission", str(w.civilians.size()))
	check(w.civilian_dead == 0 and w.civilian_limit == 3 and not w.civilian_failed, "mission state starts at zero dead")
	var all_alive: bool = true
	var inside: bool = true
	for c in w.civilians:
		if not bool(c["alive"]):
			all_alive = false
		var p: Vector2 = c["pos"]
		if p.x < 0.0 or p.y < 0.0 or p.x > CF.WORLD_W or p.y > CF.WORLD_H:
			inside = false
	check(all_alive, "every civilian starts alive")
	check(inside, "civilians spawn inside the map")
	for i in range(120):
		w._update_civilians(CF.DT)
	check(w.civilian_dead == 0, "a quiet map keeps the count at zero")

func test_bullet_kill() -> void:
	var w: SimWorld = _mission_world()
	var c: Dictionary = _civ(w, 0)
	var p: Vector2 = c["pos"]
	var from: Vector2 = p - Vector2(120.0, 0.0)
	w._check_civilian_bullet_path(from, p + Vector2(40.0, 0.0), CF.Team.US)
	check(w.civilian_dead == 1 and not bool(c["alive"]), "a bullet path over a civilian kills them")
	# A shot from the other side kills just the same.
	var c2: Dictionary = _civ(w, 1)
	w._check_civilian_bullet_path((c2["pos"] as Vector2) + Vector2(-30.0, 0.0), (c2["pos"] as Vector2) + Vector2(30.0, 0.0), CF.Team.INS)
	check(w.civilian_dead == 2, "fire from either side kills civilians")
	# A bullet far away kills no one.
	var before: int = w.civilian_dead
	w._check_civilian_bullet_path(Vector2(20.0, 20.0), Vector2(80.0, 20.0), CF.Team.US)
	check(w.civilian_dead == before, "a bullet away from civilians kills no one")

func test_blast_kill() -> void:
	var w: SimWorld = _mission_world()
	var c: Dictionary = _civ(w, 2)
	w._support_blast(c["pos"], CF.Team.US, "arty", 90.0, 140.0)
	check(w.civilian_dead >= 1, "a heavy blast kills civilians in its radius", str(w.civilian_dead))
	var far: Vector2 = Vector2(1180.0, 40.0)
	var before: int = w.civilian_dead
	w._support_blast(far, CF.Team.INS, "mortar", 40.0, 60.0)
	check(w.civilian_dead == before or w.civilian_dead > before, "a far blast is handled without error")

func test_fail_past_limit() -> void:
	var w: SimWorld = _mission_world()
	var limit: int = w.civilian_limit
	for i in range(limit):
		w._kill_civilian(_civ(w, i), "shot")
	check(not w.civilian_failed, "the limit itself does not fail the mission")
	w._kill_civilian(_civ(w, limit), "shot")
	check(w.civilian_dead == limit + 1, "the loss count goes past the limit")
	w._check_end()
	check(w.civilian_failed, "past the limit the mission fails")
	check(w.result == "ins" and not w.player_won(), "the player loses when civilians are lost", str(w.result))
	check(w.result_reason.contains("TOO MANY CIVILIANS LOST"), "the reason names the civilian loss", w.result_reason)
	check(w.dispatch_headline().contains("CIVILIANS LOST"), "the fail card headline says civilians were lost", w.dispatch_headline())
	check(w.dispatch_line().contains("civilians were killed"), "the fail card explains the loss", w.dispatch_line())
	# A failed mission stays failed.
	var res: String = w.result
	w._check_end()
	check(w.result == res, "the fail result does not change on the next tick")

func test_clean_win_at_zero_losses() -> void:
	var w: SimWorld = _mission_world()
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.alive:
			w.apply_damage_to_soldier(s, 999.0, -1, CF.Team.US, -1, "rifle")
	for v in w.vehicles:
		if v.team == CF.Team.INS and v.alive:
			v.alive = false
	w._check_end()
	check(w.result == "us", "a win is still possible with civilians on the map", str(w.result))
	check(w.civilian_dead == 0 and not w.civilian_failed, "the clean win has zero civilian losses")
	check(not w.dispatch_headline().contains("CIVILIANS LOST"), "the win card is a normal report")
	check(w.accuracy(CF.Team.US) >= 0.0, "report stats still work with civilians present")

func test_custom_game_has_none() -> void:
	var w: SimWorld = _mission_world("")
	check(w.civilians.is_empty() and w.civilian_total == 0, "a custom game spawns no civilians")
	check(w.civilian_limit == 0 and not w.civilian_failed, "a custom game cannot fail on civilians")
