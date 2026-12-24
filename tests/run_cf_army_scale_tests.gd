extends SceneTree
## Field army spawn suite: a real 32 squads a side battle of 12 men each, with
## the counts, the deploy, the AI side and a few steps of play.
## Run: godot --headless --path . -s res://tests/run_cf_army_scale_tests.gd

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

func _men(w: SimWorld, team: int) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s != null and s.team == team:
			n += 1
	return n

func _world(side: int) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(side, "firefight", CF.SIZE_ARMY)
	return SimWorld.new(7701, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", side, "", CF.SIZE_ARMY, loadout)

func _initialize() -> void:
	print("=== Counterfire field army spawn tests ===")

	var w: SimWorld = _world(CF.Team.US)
	check(w.battle_size == CF.SIZE_ARMY, "the world keeps the field army size", str(w.battle_size))
	check(is_equal_approx(w.step_dt, CF.DT * 2.0), "the field army steps at 30 Hz, twice a normal tick", str(w.step_dt))
	var wg: SimWorld = SimWorld.new(7701, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, [])
	check(is_equal_approx(wg.step_dt, CF.DT), "a grand battle still steps at 60 Hz", str(wg.step_dt))
	check(is_equal_approx(SimWorld.new(7701, true, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, []).step_dt, CF.DT), "skirmish still steps at 60 Hz")
	check(w.units.size() == CF.ARMY_UNIT_COUNT, "the world holds 68 units, no id gaps", str(w.units.size()))

	# Every squad is a unit with 12 men.
	var us_ids: Array = CF.army_squad_ids(CF.Team.US)
	var ins_ids: Array = CF.army_squad_ids(CF.Team.INS)
	check(us_ids.size() == 32 and ins_ids.size() == 32, "each side has 32 squad ids")
	check(int(us_ids[0]) == CF.UNIT_ALPHA and int(ins_ids[0]) == CF.UNIT_RED_CELL, "squad 0 keeps the ids the game already knows")
	var twelve: bool = true
	var holding: bool = true
	var placed: bool = true
	for i in range(32):
		var uu: Dictionary = w.units[int(us_ids[i])]
		var ui: Dictionary = w.units[int(ins_ids[i])]
		if (uu["member_ids"] as Array).size() != 12:
			twelve = false
		if (ui["member_ids"] as Array).size() != 12:
			twelve = false
		if not bool(uu.get("holding", false)) or not bool(ui.get("holding", false)):
			holding = false
		if (uu["order_pos"] as Vector2) == Vector2.ZERO or (ui["order_pos"] as Vector2) == Vector2.ZERO:
			placed = false
	check(twelve, "every one of the 64 squads holds 12 men")
	check(holding, "every squad is holding its deploy position")
	check(placed, "every squad has an order position")

	# Men, counts and the cap.
	check(_men(w, CF.Team.US) == 384, "the US side puts 384 men on the map", str(_men(w, CF.Team.US)))
	check(_men(w, CF.Team.INS) == 384, "the INS side puts 384 men on the map", str(_men(w, CF.Team.INS)))
	check(w.soldiers.size() == 768, "the whole battle is 768 men", str(w.soldiers.size()))
	var us_men: int = CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_ARMY, CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY))
	check(us_men == 384, "the loadout table also counts 384 men a side", str(us_men))
	check(CFSpecialSquads.cap_ok(CF.Team.US, CF.SIZE_ARMY, CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)), "the field army passes its own men cap")

	# Squad ids the rest of the game asks for.
	check(CFWorldScenario.player_squad_ids(w).size() == 32, "the player side reports 32 squads", str(CFWorldScenario.player_squad_ids(w).size()))
	check(CFWorldScenario.team_squad_ids(w, CF.Team.INS).size() == 32, "the AI side reports 32 squads", str(CFWorldScenario.team_squad_ids(w, CF.Team.INS).size()))

	# Every man stands inside the map and alive.
	var inside: bool = true
	var alive: int = 0
	for s in w.soldiers:
		if s.pos.x < 0.0 or s.pos.y < 0.0 or s.pos.x > w.world_w or s.pos.y > w.world_h:
			inside = false
		if s.alive:
			alive += 1
	check(inside, "every man spawns inside the map")
	check(alive == 768, "every man spawns alive", str(alive))

	# The names a player reads.
	check(String(w.units[int(us_ids[1])]["name"]) == "Bravo Squad", "the second US squad is Bravo Squad", String(w.units[int(us_ids[1])]["name"]))
	check(String(w.units[int(us_ids[31])]["name"]) == "Squad 32", "the last US squad is numbered", String(w.units[int(us_ids[31])]["name"]))
	check(String(w.units[int(ins_ids[1])]["name"]) == "Cell 2", "the second INS squad is Cell 2", String(w.units[int(ins_ids[1])]["name"]))

	# The AI side, when the player takes the other side.
	var wi: SimWorld = _world(CF.Team.INS)
	check(_men(wi, CF.Team.US) == 384, "with the player as INS the AI US side still fields 384", str(_men(wi, CF.Team.US)))
	check(CFWorldScenario.team_squad_ids(wi, CF.Team.US).size() == 32, "the AI US side reports 32 squads", str(CFWorldScenario.team_squad_ids(wi, CF.Team.US).size()))
	check(wi.ai_loadout.size() == 33, "the AI side has a pick for every slot", str(wi.ai_loadout.size()))

	# A few steps of real play.
	var t0: int = Time.get_ticks_usec()
	for i in range(10):
		w.step()
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0 / 10.0
	check(w.tick == 10, "the battle steps 10 ticks", str(w.tick))
	check(_men(w, CF.Team.US) > 300 and _men(w, CF.Team.INS) > 300, "both sides still hold most of their men after 10 ticks")
	print("STEP: %.2f ms per step with 768 men" % ms)

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	# The suite quits on its own, so a batch run does not wait on it after the
	# last check. It used to print its result and then keep running.
	quit(0 if failed == 0 else 1)
