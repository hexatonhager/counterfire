extends SceneTree
## Stealth alarm rules rebased onto the placement branch.
## Checks: one alarm per detection, a second body near the same gunfire does not
## double it, the alarm clears when the squad that called it is wiped, and the
## one-placement-step-per-battle rule is still in place.
## Run: godot --headless --path . -s tests/run_cf_stealth_alarms2_tests.gd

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
	print("=== Counterfire stealth alarms on the placement branch ===")
	test_one_alarm_per_detection()
	test_second_body_no_double()
	test_alarm_clears_when_squad_wiped()
	test_placement_rule_kept()
	test_hud_and_rules_still_there()
	print("STEALTH2 CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _alarm_events(w: SimWorld) -> int:
	var n: int = 0
	for e in w.events:
		if String((e as Dictionary).get("type", "")) == "alarm":
			n += 1
	return n

func _clear_events(w: SimWorld) -> int:
	var n: int = 0
	for e in w.events:
		if String((e as Dictionary).get("type", "")) == "alarm_clear":
			n += 1
	return n

## The rule at its lowest level: two bodies found on the same tick, one alarm.
func test_one_alarm_per_detection() -> void:
	var sa: CFStealthAlarms = CFStealthAlarms.new()
	sa.note_shot(Vector2(400, 300), CF.Team.US, 0.0)
	sa.note_body(Vector2(400, 300), CF.Team.US, 0.0, 10)
	sa.note_body(Vector2(404, 302), CF.Team.US, 0.0, 11)
	var enemies: Array = [{"pos": Vector2(420, 300), "team": CF.Team.INS, "squad": 7, "id": 1}]
	var raised: Array = []
	for _i in 181:
		raised.append_array(sa.update(CF.DT, 0.0, enemies))
	check(sa.found_count() == 2, "both bodies are found", str(sa.found_count()))
	check(raised.count(CF.Team.INS) == 1, "the alarm is raised once for the two finds", str(raised))
	check(sa.is_loud(CF.Team.INS), "the enemy side is loud")
	# A third body found later in the same alarm adds nothing.
	sa.note_body(Vector2(402, 306), CF.Team.US, 0.0, 12)
	var raised2: Array = []
	for _i in 200:
		raised2.append_array(sa.update(CF.DT, 0.0, enemies))
	check(raised2.is_empty(), "a third find under a raised alarm raises nothing", str(raised2))
	check(sa.alarm_squad.get(CF.Team.INS, -1) == 7, "the alarm remembers the squad that called it", str(sa.alarm_squad))

## The same in a live battle: two dead near one burst, one alarm and one count.
func test_second_body_no_double() -> void:
	var w: SimWorld = SimWorld.new(20261216, false)
	w.stealth.reset()
	var shooter: CFSoldier = null
	var mate: CFSoldier = null
	var finder: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and shooter == null:
			shooter = s
		elif s.team == CF.Team.US and mate == null:
			mate = s
		elif s.team == CF.Team.INS and finder == null:
			finder = s
	check(shooter != null and mate != null and finder != null, "the world has two US men and one enemy")
	if shooter == null or mate == null or finder == null:
		return
	shooter.pos = Vector2(400, 300)
	mate.pos = Vector2(404, 302)
	finder.pos = Vector2(450, 300)
	for s in w.soldiers:
		if s.id != shooter.id and s.id != mate.id and s.id != finder.id:
			s.pos = Vector2(20.0 + float(s.id % 20) * 3.0, 20.0)
	w.stealth.note_shot(shooter.pos, CF.Team.US, w.time)
	w.apply_damage_to_soldier(shooter, 999.0, finder.id, CF.Team.INS, finder.unit_id, "rifle")
	w.apply_damage_to_soldier(mate, 999.0, finder.id, CF.Team.INS, finder.unit_id, "rifle")
	check(w.stealth.bodies.size() == 2, "both deaths are bodies near the gunfire", str(w.stealth.bodies.size()))
	for _i in 179:
		w._update_stealth(CF.DT)
	check(not w.team_is_loud(CF.Team.INS), "the enemy side is still quiet at 2.98 s")
	w._update_stealth(CF.DT)
	check(w.team_is_loud(CF.Team.INS), "the enemy side is loud at 3 s")
	check(int(w.stats[CF.Team.INS]["alarms_called"]) == 1, "the two bodies count as one alarm", str(w.stats[CF.Team.INS]["alarms_called"]))
	check(_alarm_events(w) == 1, "the world sends one alarm event", str(_alarm_events(w)))
	for _i in 60:
		w._update_stealth(CF.DT)
	check(int(w.stats[CF.Team.INS]["alarms_called"]) == 1, "later ticks do not count it again", str(w.stats[CF.Team.INS]["alarms_called"]))
	check(_alarm_events(w) == 1, "later ticks send no second alarm", str(_alarm_events(w)))

## The alarm falls when every man of the squad that called it is gone.
func test_alarm_clears_when_squad_wiped() -> void:
	var w: SimWorld = SimWorld.new(20261216, false)
	w.stealth.reset()
	var shooter: CFSoldier = null
	var finder: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and shooter == null:
			shooter = s
		elif s.team == CF.Team.INS and finder == null:
			finder = s
	if shooter == null or finder == null:
		check(false, "the world has a soldier on each side")
		return
	shooter.pos = Vector2(400, 300)
	finder.pos = Vector2(455, 300)
	for s in w.soldiers:
		if s.id != shooter.id and s.id != finder.id:
			s.pos = Vector2(20.0 + float(s.id % 20) * 3.0, 20.0)
	w.stealth.note_shot(shooter.pos, CF.Team.US, w.time)
	w.apply_damage_to_soldier(shooter, 999.0, finder.id, CF.Team.INS, finder.unit_id, "rifle")
	for _i in 180:
		w._update_stealth(CF.DT)
	check(w.team_is_loud(CF.Team.INS), "the enemy side calls the alarm")
	var squad: int = finder.unit_id
	# Another squad of the same side still stands: the alarm holds.
	var other: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.unit_id != squad and s.alive:
			other = s
			break
	w._update_stealth(CF.DT)
	check(w.team_is_loud(CF.Team.INS), "the alarm holds while another squad of that side stands")
	# Wipe the squad that called it.
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.unit_id == squad and s.alive:
			w.apply_damage_to_soldier(s, 999.0, -1, CF.Team.US, -1, "rifle")
	var alive_in_squad: int = 0
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.unit_id == squad and s.alive:
			alive_in_squad += 1
	check(alive_in_squad == 0, "the alarm squad has no man left")
	w._update_stealth(CF.DT)
	check(not w.team_is_loud(CF.Team.INS), "the alarm clears when its squad is wiped")
	check(_clear_events(w) == 1, "the world sends one alarm clear event", str(_clear_events(w)))
	w._update_stealth(CF.DT)
	check(_clear_events(w) == 1, "a cleared alarm is not cleared again", str(_clear_events(w)))
	check(int(w.stats[CF.Team.INS]["alarms_called"]) == 1, "the count keeps the alarm that happened", str(w.stats[CF.Team.INS]["alarms_called"]))
	# A later loud act can raise the alarm again.
	var again: bool = w.call_alarm(CF.Team.INS, -1)
	check(again, "a later loud act can raise the alarm again")
	check(w.team_is_loud(CF.Team.INS), "the side is loud again after the new alarm")
	w._update_stealth(CF.DT)
	check(_clear_events(w) == 1, "an alarm with no known squad is not cleared by the wipe rule", str(_clear_events(w)))

## The placement rule from the branch this sits on: one step opens per battle.
func test_placement_rule_kept() -> void:
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(main_src.contains("_begin_defense_deploy()") and main_src.contains("_begin_deploy_phase()"), "both placement openers are still called")
	check(main_src.contains("not defense_deploy_active and not deploy_active and world.result"), "the sim still waits for both steps")
	check(main_src.contains("if world.player_defends():\n\t\treturn"), "the deploy phase still stands down in defense mode")
	check(main_src.contains("func _defense_click") and main_src.contains("func _deploy_click"), "the two tap handlers keep separate names")

func test_hud_and_rules_still_there() -> void:
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("_draw_defense_deploy") and ui_src.contains("_draw_deploy_phase"), "the HUD draws both step bars")
	check(ui_src.contains("\"wall_impact\"") or FileAccess.open("res://main.gd", FileAccess.READ).get_as_text().contains("\"wall_impact\""), "a round through a wall still lands quiet")
	var sa: CFStealthAlarms = CFStealthAlarms.new()
	check(is_equal_approx(sa.wall_damage(40.0), 26.0), "one thin wall still costs 35 percent of the damage")
	sa.note_shot(Vector2(10, 10), CF.Team.US, 0.0)
	check(sa.near_gunfire(Vector2(10 + 90, 10)) and not sa.near_gunfire(Vector2(10 + 110, 10)), "gunfire memory still reaches 12 m")
