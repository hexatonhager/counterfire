extends SceneTree
## Civilian rules suite: zones, acting, doorways, counting, the mission limit,
## indirect fire, CIVILIANS SAFE and the HUD line.
## Run: godot --headless --path . -s tests/run_cf_civ_rules_tests.gd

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
	print("=== Counterfire civilian rules tests ===")
	test_mission_limits()
	test_mission_table_limits()
	test_zones()
	test_spawn_from_zones()
	test_kinds()
	test_state_rules()
	test_flee_direction()
	test_flee_in_sim()
	test_hands_up_in_sim()
	test_no_doorway_block()
	test_count_per_side()
	test_limit_pass_and_fail()
	test_indirect_and_blast_count()
	test_safe_case()
	test_hud_text()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _mission_world(mission_id: String = "first_contact", map_id: String = "test") -> SimWorld:
	var w: SimWorld = SimWorld.new(20261222, false, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, mission_id, CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	return w

func _civ(w: SimWorld, i: int = 0) -> Dictionary:
	return w.civilians[i]

func test_mission_limits() -> void:
	check(CFCivilians.mission_limit("first_contact") == 3, "the Test map mission allows 3 civilian deaths", str(CFCivilians.mission_limit("first_contact")))
	check(CFCivilians.mission_count("first_contact") == 6, "the Test map mission has 6 civilians")
	check(CFCivilians.mission_limit("") == 0, "a custom game has no civilian limit")

## Walk the whole mission table, not just the Test map: every mission that puts
## civilians on the map must carry a real limit, and that limit must sit under
## the civilian count, so a mission never fails on its first loss.
func test_mission_table_limits() -> void:
	var with_civ: int = 0
	for m in CFMissions.all():
		var id: String = String((m as Dictionary).get("id", ""))
		var count: int = CFCivilians.mission_count(id)
		var limit: int = CFCivilians.mission_limit(id)
		if count <= 0:
			check(limit == 0, "%s: a mission with no civilians has no limit" % id, str(limit))
			continue
		with_civ += 1
		check(limit > 0, "%s: a mission with civilians carries a limit" % id, str(limit))
		check(limit < count, "%s: the limit sits under the civilian count" % id, "%d of %d" % [limit, count])
		check(CFCivRules.lost_label(0, limit) == "CIVILIANS LOST 0 OF %d" % limit, "%s: the HUD line reads the limit" % id)
	check(with_civ >= 4, "the walk covers every mission that carries civilians", str(with_civ))

func test_zones() -> void:
	for mid in CFMaps.all_ids():
		var zs: Array = CFCivRules.zones(mid)
		var m: Dictionary = CFMaps.get_map(mid)
		var box: Rect2 = Rect2(0.0, 0.0, float(m["width"]), float(m["height"]))
		var ok: bool = not zs.is_empty()
		var named: bool = true
		for z in zs:
			if not box.encloses(z["rect"]):
				ok = false
			if String(z["name"]) == "":
				named = false
		check(ok, "every zone of %s sits inside the map" % mid)
		check(named, "every zone of %s has a name" % mid)
	check(CFCivRules.zones("test").size() == 3, "the Test map has three civilian zones", str(CFCivRules.zones("test").size()))

func test_spawn_from_zones() -> void:
	var w: SimWorld = _mission_world()
	check(w.civilians.size() == 6, "six civilians spawn on the Test map", str(w.civilians.size()))
	var zones: Array = CFCivRules.zones("test")
	var in_zone: bool = true
	var clear_of_walls: bool = true
	var zone_names: Array = []
	for z in zones:
		zone_names.append(String(z["name"]))
	for c in w.civilians:
		var p: Vector2 = c["pos"]
		var found: bool = false
		for z in zones:
			if (z["rect"] as Rect2).grow(6.0).has_point(p):
				found = true
		if not found or not zone_names.has(String(c.get("zone", ""))):
			in_zone = false
		for b in w.buildings:
			if (b as CFBuilding).rect.grow(1.0).has_point(p):
				clear_of_walls = false
	check(in_zone, "every civilian stands in a named civilian zone")
	check(clear_of_walls, "no civilian spawns inside a building")
	# Groups: at least one pair of civilians stands together.
	var paired: bool = false
	for i in range(w.civilians.size()):
		for j in range(i + 1, w.civilians.size()):
			if (w.civilians[i]["pos"] as Vector2).distance_to(w.civilians[j]["pos"]) <= 60.0:
				paired = true
	check(paired, "civilians stand in groups, not one by one")

func test_kinds() -> void:
	var w: SimWorld = _mission_world()
	var seen: Dictionary = {}
	for c in w.civilians:
		seen[String(c["kind"])] = true
	check(seen.has(CFCivRules.KIND_MAN), "the zone spawns men")
	check(seen.has(CFCivRules.KIND_WOMAN), "the zone spawns women")
	check(seen.has(CFCivRules.KIND_ELDER), "the zone spawns elders")
	var unarmed: bool = true
	for c in w.civilians:
		if c.has("weapon") or c.has("gun"):
			unarmed = false
	check(unarmed, "civilians carry no weapon")

func test_state_rules() -> void:
	var p: Vector2 = Vector2(400.0, 400.0)
	var near: Array = [{"pos": p + Vector2(60.0, 0.0), "time": 10.0}]
	var far: Array = [{"pos": p + Vector2(200.0, 0.0), "time": 10.0}]
	check(CFCivRules.state_for(p, near, 10.0, []) == CFCivRules.FLEE, "gunfire within 120 px makes the civilian flee")
	check(CFCivRules.state_for(p, far, 10.0, []) == CFCivRules.IDLE, "gunfire far away leaves the civilian idle")
	check(CFCivRules.state_for(p, near, 30.0, []) == CFCivRules.IDLE, "old gunfire is forgotten")
	check(CFCivRules.state_for(p, [], 10.0, [p + Vector2(20.0, 0.0)]) == CFCivRules.HANDS_UP, "a soldier within 40 px brings hands up")
	check(CFCivRules.state_for(p, [], 10.0, [p + Vector2(120.0, 0.0)]) == CFCivRules.IDLE, "a soldier far away leaves the civilian idle")
	check(CFCivRules.state_for(p, near, 10.0, [p + Vector2(10.0, 0.0)]) == CFCivRules.HANDS_UP, "hands up beats fleeing at close range")

func test_flee_direction() -> void:
	var p: Vector2 = Vector2(400.0, 400.0)
	var threat: Vector2 = p + Vector2(-80.0, 0.0)
	var dir: Vector2 = CFCivRules.flee_dir(p, threat)
	check(dir.dot((p - threat).normalized()) > 0.99, "the civilian runs away from the gunfire")
	var threat2: Vector2 = p + Vector2(0.0, 50.0)
	check(CFCivRules.flee_dir(p, threat2).dot(Vector2.DOWN) < -0.99, "the way out turns with the gunfire")
	check(CFCivRules.flee_dir(p, p).length() > 0.0, "a blast at the feet still gives a way out")

func test_flee_in_sim() -> void:
	var w: SimWorld = _mission_world()
	var c: Dictionary = _civ(w, 0)
	var start: Vector2 = c["pos"]
	var shot: Vector2 = start + Vector2(50.0, 0.0)
	w._note_civ_gunfire(shot)
	for i in range(20):
		w._update_civilians(CF.DT)
	var moved: Vector2 = c["pos"]
	check(String(c["state"]) == CFCivRules.FLEE or moved.distance_to(shot) > 50.0, "a civilian runs from gunfire nearby", str(c["state"]))
	check(moved.distance_to(shot) > start.distance_to(shot), "the run moves the civilian away from the shot")

func test_hands_up_in_sim() -> void:
	var w: SimWorld = _mission_world()
	var c: Dictionary = _civ(w, 1)
	var p: Vector2 = c["pos"]
	var soldier: CFSoldier = null
	for s in w.soldiers:
		if s != null and s.alive and s.team == CF.Team.US:
			soldier = s
			break
	if soldier == null:
		check(false, "the mission has a US soldier to stand near")
		return
	soldier.pos = p + Vector2(18.0, 0.0)
	w._update_civilians(CF.DT)
	check(String(c["state"]) == CFCivRules.HANDS_UP, "hands up when a soldier stands close", str(c["state"]))
	check((c["pos"] as Vector2).distance_to(p) < 0.01, "hands up holds the civilian still")

func test_no_doorway_block() -> void:
	var w: SimWorld = _mission_world()
	var doors: Array = w._civ_doors()
	check(doors.size() > 0, "the Test map has doorways to keep clear")
	for i in range(400):
		w._update_civilians(CF.DT)
	var blocked: bool = false
	for c in w.civilians:
		if not bool(c["alive"]):
			continue
		if CFCivRules.in_doorway(c["pos"], doors):
			blocked = true
	check(not blocked, "no civilian stands in a doorway after 400 idle ticks")
	check(CFCivRules.step_blocks_door(Vector2(0, 0), Vector2(100, 0), [{"pos": Vector2(104, 0)}]), "a step into a doorway is refused")
	check(not CFCivRules.step_blocks_door(Vector2(100, 0), Vector2(140, 0), [{"pos": Vector2(104, 0)}]), "a step out of a doorway is allowed")
	var turned: Vector2 = CFCivRules.safe_step(Vector2(60.0, 0.0), Vector2(100.0, 0.0), [{"pos": Vector2(104.0, 0.0)}])
	check(not CFCivRules.in_doorway(turned, [{"pos": Vector2(104.0, 0.0)}]), "the step turns aside from the doorway")

func test_count_per_side() -> void:
	var w: SimWorld = _mission_world()
	var c1: Dictionary = _civ(w, 0)
	var p1: Vector2 = c1["pos"]
	w._check_civilian_bullet_path(p1 - Vector2(60.0, 0.0), p1 + Vector2(40.0, 0.0), CF.Team.US)
	check(w.civilian_dead == 1 and w.civilian_dead_us == 1 and w.civilian_dead_ins == 0, "a player kill counts one", "%d / %d" % [w.civilian_dead_us, w.civilian_dead_ins])
	var c2: Dictionary = _civ(w, 1)
	var p2: Vector2 = c2["pos"]
	w._check_civilian_bullet_path(p2 - Vector2(60.0, 0.0), p2 + Vector2(40.0, 0.0), CF.Team.INS)
	check(w.civilian_dead == 2 and w.civilian_dead_ins == 1, "an enemy kill counts one too", "%d / %d" % [w.civilian_dead_us, w.civilian_dead_ins])
	check(w.civilian_dead_us + w.civilian_dead_ins == w.civilian_dead, "both sides add up to the whole count")

func test_limit_pass_and_fail() -> void:
	var w: SimWorld = _mission_world()
	var limit: int = w.civilian_limit
	check(limit == 3, "the Test map mission limit is 3", str(limit))
	for i in range(limit):
		w._kill_civilian(_civ(w, i), "shot", CF.Team.US)
	w._check_end()
	check(not w.civilian_failed and w.result == "", "at the limit the mission goes on", str(w.result))
	w._kill_civilian(_civ(w, limit), "shot", CF.Team.US)
	w._check_end()
	check(w.civilian_failed, "past the limit the mission fails at once")
	check(w.result == "ins", "the player loses past the limit", str(w.result))
	check(w.result_reason.contains("TOO MANY CIVILIANS LOST"), "the fail reason says TOO MANY CIVILIANS LOST", w.result_reason)
	check(CFCivFail.REASON == "TOO MANY CIVILIANS LOST", "the fail plate carries the same reason", CFCivFail.REASON)

func test_indirect_and_blast_count() -> void:
	var w: SimWorld = _mission_world()
	var c: Dictionary = _civ(w, 2)
	w._support_blast(c["pos"], CF.Team.US, "arty", 8.0, 140.0)
	check(w.civilian_dead == 1, "indirect fire kills a civilian in its blast")
	check(w.civilian_dead_us == 1, "indirect fire counts against the side that fired it")
	var c2: Dictionary = _civ(w, 3)
	w._kill_civilians_in_blast(c2["pos"], 8.0, CF.Team.INS)
	check(w.civilian_dead == 2 and w.civilian_dead_ins == 1, "a blast from the other side counts the same")
	var c3: Dictionary = _civ(w, 4)
	var p3: Vector2 = c3["pos"]
	w._check_civilian_bullet_path(p3 - Vector2(40.0, 0.0), p3 + Vector2(40.0, 0.0), CF.Team.US)
	check(w.civilian_dead == 3, "a bullet counts exactly like a blast")

func test_safe_case() -> void:
	var w: SimWorld = _mission_world()
	check(w.civilian_result_line() == "CIVILIANS SAFE", "no kills reads CIVILIANS SAFE", w.civilian_result_line())
	check(CFCivRules.result_line(6, 0, 3) == "CIVILIANS SAFE", "the rule line reads CIVILIANS SAFE at zero losses")
	check(CFCivRules.result_line(6, 1, 3) == "CIVILIANS LOST 1 OF 3", "one loss reads the lost count against the limit")
	var custom: SimWorld = _mission_world("")
	check(custom.civilian_result_line() == "", "a mission with no civilians shows no civilian line")

func test_hud_text() -> void:
	check(CFCivRules.lost_label(1, 3) == "CIVILIANS LOST 1 OF 3", "the HUD lost line reads the count of the limit", CFCivRules.lost_label(1, 3))
	check(CFCivHud.chip_text(6, 1, 3) == "CIVILIANS LOST 1 OF 3", "the chip shows the lost line when a limit is set")
	check(CFCivHud.chip_text(6, 0, 0) == "CIVILIANS 6", "the chip keeps the live count with no limit")
	var wide: Rect2 = CFCivHud.chip_rect_limited(Vector2(1280.0, 720.0), 6, 1, 3, 1.0)
	var narrow: Rect2 = CFCivHud.chip_rect(Vector2(1280.0, 720.0), 6, 1, 1.0)
	check(wide.size.x > narrow.size.x, "the lost chip is wider than the count chip")
	check(is_equal_approx(wide.end.x, narrow.end.x), "both chips end at the same place, left of MAP")
	check(is_equal_approx(wide.size.y, narrow.size.y), "both chips keep the same height")
	var hud: CFCivHud = CFCivHud.new()
	hud.update(6, 0, 0.2, 3)
	hud.update(6, 1, 0.2, 3)
	check(hud.limit == 3 and hud.text() == "CIVILIANS LOST 1 OF 3", "the tracker carries the limit and the lost text")
	check(hud.state == CFCivHud.STATE_LOST, "a death turns the chip to the lost state")
