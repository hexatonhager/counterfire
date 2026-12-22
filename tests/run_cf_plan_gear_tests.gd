extends SceneTree
## Plan gear: scopes and attachments chosen in mission planning, before the
## first tick. Three scopes (iron, red dot, 4x) and three attachments (none,
## suppressor, extended mag) for each squad that can carry them.
## Checks the model, the save with the plan, the planning screen step, and the
## three sim effects: 4x sees further, a suppressor hides the shot from the
## alarm rule, an extended mag gives more rounds.
## Run: godot --headless --path . -s tests/run_cf_plan_gear_tests.gd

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
	print("=== Counterfire plan gear tests ===")
	test_options()
	test_picks_and_plan()
	test_sim_extended_mag()
	test_sim_suppressor()
	test_sim_x4_sight()
	test_player_side_only()
	test_screen_step_follows_deploy()
	test_screen_step_follows_defense()
	test_screen_picks_and_save()
	test_missions_have_no_gear_step()
	test_source_wiring()
	test_docs()
	print("PLAN GEAR CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _ids(list: Array) -> Array:
	var out: Array = []
	for op in list:
		out.append(String((op as Dictionary)["id"]))
	return out

func test_options() -> void:
	var sc: Array = CFPlanGear.scope_options()
	var at: Array = CFPlanGear.attachment_options()
	check(sc.size() == 3, "three scopes are offered", str(sc.size()))
	check(at.size() == 3, "three attachments are offered", str(at.size()))
	check(_ids(sc) == ["iron", "red_dot", "x4"], "the scopes are iron, red dot and 4x", str(_ids(sc)))
	check(_ids(at) == ["none", "suppressor", "ext_mag"], "the attachments are none, suppressor and extended mag", str(_ids(at)))
	for op in sc:
		check(String((op as Dictionary).get("desc", "")) != "", "scope %s has a desc line" % String((op as Dictionary)["id"]))
	for op in at:
		check(String((op as Dictionary).get("desc", "")) != "", "attachment %s has a desc line" % String((op as Dictionary)["id"]))

func test_picks_and_plan() -> void:
	var g: CFPlanGear = CFPlanGear.new(2)
	check(g.slot_count == 2, "the plan has two squad slots")
	check(g.scope_of(0) == "iron" and g.attachment_of(0) == "none", "a slot starts on iron and none")
	check(g.scope_of(1) == "iron" and g.attachment_of(1) == "none", "the second slot starts on iron and none")
	check(g.set_scope(0, "x4"), "a legal scope pick is taken")
	check(not g.set_scope(0, "laser"), "an unknown scope is refused")
	check(not g.set_scope(5, "x4"), "a slot out of range is refused")
	check(g.scope_of(0) == "x4", "the refused pick leaves the scope as it was")
	check(g.set_attachment(1, "suppressor"), "a legal attachment pick is taken")
	check(not g.set_attachment(1, "bayonet"), "an unknown attachment is refused")
	check(g.cycle_scope(0, 1) == "iron", "the scope arrow wraps from the last scope to the first")
	check(g.cycle_scope(0, -1) == "x4", "the scope arrow steps back to the last scope")
	check(g.cycle_attachment(1, 1) == "ext_mag", "the attachment arrow steps suppressor to extended mag")
	check(g.cycle_attachment(1, 1) == "none", "the attachment arrow wraps to none")
	g.set_scope(0, "x4")
	g.set_attachment(0, "ext_mag")
	var plan: Array = g.plan()
	check(plan.size() == 2 and plan[0] == ["x4", "ext_mag"] and plan[1] == ["iron", "none"], "the plan lists scope and attachment per slot", str(plan))
	check(g.slot_line(0).contains("4X SCOPE") and g.slot_line(0).contains("EXTENDED MAG"), "the slot line names both picks", g.slot_line(0))
	var g2: CFPlanGear = CFPlanGear.new(2)
	check(g2.apply_plan(plan) == 2, "a saved plan goes back into a fresh step")
	check(g2.scope_of(0) == "x4" and g2.attachment_of(0) == "ext_mag" and g2.attachment_of(1) == "none", "the saved picks are restored")
	check(g2.apply_plan([["laser", "none"], ["iron", "none"]]) == 1, "a bad entry is skipped, the good one is taken")

func _prep_duel(w: SimWorld) -> CFSoldier:
	w.ai_enabled = false
	w.set_meta("no_end", true)
	var keep: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and keep == null:
			keep = s
		else:
			s.alive = false
			s.downed = false
	if not w.vehicles.is_empty():
		for v in w.vehicles:
			v.alive = false
	keep.pos = Vector2(400.0, 300.0)
	keep.facing = 0.0
	keep.floor_level = 0
	keep.has_move_target = false
	keep.moving = false
	keep.assigned_spot = -1
	keep.stance = CF.Stance.STAND
	keep.force_prone = false
	keep.in_cover = false
	w.units[CF.UNIT_ALPHA]["hold_fire"] = false
	w.units[CF.UNIT_RED_CELL]["hold_fire"] = false
	return keep

func _spawn_enemy(w: SimWorld, pos: Vector2) -> CFSoldier:
	var s: CFSoldier = w._spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Nabil", "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, pos, PI)
	w.units[CF.UNIT_RED_CELL]["member_ids"].append(s.id)
	return s

func test_sim_extended_mag() -> void:
	var w: SimWorld = SimWorld.new(9130, false)
	w.ai_enabled = false
	var before: Dictionary = {}
	var ins_before: Dictionary = {}
	for s in w.soldiers:
		if s.team == CF.Team.US:
			before[s.id] = [s.mag_size, s.reserve_max]
		elif ins_before.is_empty():
			ins_before = {"id": s.id, "mag": s.mag_size, "res": s.reserve_max}
	var g: CFPlanGear = CFPlanGear.new(CFPlanGear.slot_count_for(w.units, w.player_side))
	check(g.slot_count == 1, "a skirmish has one squad slot", str(g.slot_count))
	check(g.set_scope(0, "iron") and g.set_attachment(0, "ext_mag"), "the squad takes an extended mag")
	var touched: int = g.apply_to_world(w)
	check(touched > 0, "the plan touches the squad's men", str(touched))
	var carbine: CFSoldier = null
	for s in w.soldiers:
		if s.team != CF.Team.US:
			continue
		var was: Array = before[s.id]
		if int(was[0]) == 30 and s.weapon_id in ["carbine", "mp5", "ak"]:
			check(s.mag_size == 45, "a 30-round magazine becomes 45 rounds", "%s %s -> %d" % [s.role, s.weapon_id, s.mag_size])
			check(s.ammo_in_mag == 45, "the man starts with the larger magazine full", str(s.ammo_in_mag))
			if int(was[1]) > 0:
				check(s.reserve_max == int(round(float(int(was[1])) * 1.5)), "the reserve also grows by half", "%d -> %d" % [int(was[1]), s.reserve_max])
			carbine = s
		else:
			check(s.mag_size == int(was[0]) or s.weapon_id in ["saw", "m14", "rpg", "atgm", "recoilless"], "a weapon with a box or belt keeps its mag or is a launcher", "%s %s" % [s.role, s.weapon_id])
	check(carbine != null, "the squad has a rifleman with a 30-round magazine")
	var ins: CFSoldier = w.soldiers[int(ins_before["id"])]
	check(ins.mag_size == int(ins_before["mag"]) and ins.reserve_max == int(ins_before["res"]), "the enemy keeps his normal rounds")

func test_sim_suppressor() -> void:
	# Without a suppressor the shot is noted in the alarm rule.
	var w0: SimWorld = SimWorld.new(9131, false)
	w0.stealth.reset()
	var keep0: CFSoldier = _prep_duel(w0)
	var t0: CFSoldier = _spawn_enemy(w0, keep0.pos + Vector2(50.0, 0.0))
	t0.set_spot_timer(CF.Team.US, 1.0)
	keep0.aim_target_id = t0.id
	check(w0.has_los(keep0.pos, t0.pos, 0, 0), "the shooter sees the target")
	w0._soldier_fire_one_shot(keep0, CFWeapons.get_weapon(keep0.weapon_id))
	check(keep0.shots_fired == 1, "the bare rifle fired one shot", str(keep0.shots_fired))
	check(w0.stealth.shots.size() == 1, "a bare shot goes into the alarm rule", str(w0.stealth.shots.size()))
	# With a suppressor the same shot stays out of it.
	var w1: SimWorld = SimWorld.new(9131, false)
	w1.ai_enabled = false
	w1.stealth.reset()
	var keep1: CFSoldier = _prep_duel(w1)
	var g: CFPlanGear = CFPlanGear.new(CFPlanGear.slot_count_for(w1.units, w1.player_side))
	g.set_attachment(0, "suppressor")
	g.apply_to_world(w1)
	check(keep1.silenced, "the squad's man carries a suppressor")
	check(keep1.sight_factor == 1.0, "a suppressor does not change his sight")
	var t1: CFSoldier = _spawn_enemy(w1, keep1.pos + Vector2(50.0, 0.0))
	t1.set_spot_timer(CF.Team.US, 1.0)
	keep1.aim_target_id = t1.id
	w1._soldier_fire_one_shot(keep1, CFWeapons.get_weapon(keep1.weapon_id))
	check(keep1.shots_fired == 1, "the suppressed rifle fired one shot", str(keep1.shots_fired))
	check(keep1.ammo_in_mag == float(keep1.mag_size) - 1.0, "the shot still uses a round")
	check(w1.stealth.shots.is_empty(), "a suppressed shot stays out of the alarm rule", str(w1.stealth.shots.size()))
	# End to end: a body near the suppressed fire is never found.
	w1.stealth.note_body(keep1.pos + Vector2(6.0, 0.0), CF.Team.US, w1.time, 77)
	var enemies: Array = [{"pos": t1.pos, "team": CF.Team.INS, "squad": int(t1.unit_id), "id": t1.id}]
	var raised: Array = []
	for _i in 200:
		raised.append_array(w1.stealth.update(CF.DT, w1.time, enemies))
	check(not w1.stealth.near_gunfire(keep1.pos + Vector2(6.0, 0.0)), "no gunfire is remembered at the suppressed shot")
	check(raised.is_empty() and not w1.stealth.is_loud(CF.Team.INS), "the enemy near the body raises no alarm from a suppressed shot", str(raised))
	# The same body near a bare shot is found in the control world.
	w0.stealth.note_body(keep0.pos + Vector2(6.0, 0.0), CF.Team.US, w0.time, 78)
	var enemies0: Array = [{"pos": t0.pos, "team": CF.Team.INS, "squad": int(t0.unit_id), "id": t0.id}]
	var raised0: Array = []
	for _i in 200:
		raised0.append_array(w0.stealth.update(CF.DT, w0.time, enemies0))
	check(raised0.size() == 1 and w0.stealth.is_loud(CF.Team.INS), "the same body near a bare shot raises the alarm", str(raised0))
	# A launcher is not made quiet by the suppressor.
	var w2: SimWorld = SimWorld.new(9132, false)
	w2.ai_enabled = false
	w2.stealth.reset()
	var keep2: CFSoldier = _prep_duel(w2)
	keep2.weapon_id = "rpg"
	var g2: CFPlanGear = CFPlanGear.new(1)
	g2.set_attachment(0, "suppressor")
	g2.apply_to_world(w2)
	var t2: CFSoldier = _spawn_enemy(w2, keep2.pos + Vector2(50.0, 0.0))
	t2.set_spot_timer(CF.Team.US, 1.0)
	keep2.aim_target_id = t2.id
	w2._soldier_fire_one_shot(keep2, CFWeapons.get_weapon("rpg"))
	check(w2.stealth.shots.size() == 1, "a rocket is still loud, a suppressor does not hide it", str(w2.stealth.shots.size()))

## An open spot pair at a set distance, where line of sight is clear.
func _open_pair(w: SimWorld, dist: float) -> Array:
	for y in range(40, 690, 10):
		for x in range(40, int(1240.0 - dist), 10):
			var a: Vector2 = Vector2(float(x), float(y))
			var b: Vector2 = Vector2(float(x) + dist, float(y))
			if w.nav_inf.is_blocked_point(a) or w.nav_inf.is_blocked_point(b):
				continue
			if w.has_los(a, b, 0, 0):
				return [a, b]
	return []

func _spotted_with(scope: String, dist: float) -> Dictionary:
	var w: SimWorld = SimWorld.new(9133, false)
	w.ai_enabled = false
	w.set_meta("no_end", true)
	var obs: CFSoldier = _prep_duel(w)
	var pair: Array = _open_pair(w, dist)
	if pair.is_empty():
		return {"ok": false}
	var a: Vector2 = pair[0]
	var b: Vector2 = pair[1]
	obs.pos = a
	obs.facing = (b - a).angle()
	obs.stance = CF.Stance.STAND
	var g: CFPlanGear = CFPlanGear.new(CFPlanGear.slot_count_for(w.units, w.player_side))
	g.set_scope(0, scope)
	g.apply_to_world(w)
	var t: CFSoldier = _spawn_enemy(w, b)
	t.stance = CF.Stance.STAND
	t.in_cover = false
	t.moving = false
	t.set_spot_timer(CF.Team.US, 0.0)
	obs.set_spot_timer(CF.Team.INS, 0.0)
	w._refresh_spotting()
	return {"ok": true, "spot": t.spot_timer(CF.Team.US), "factor": obs.sight_factor, "pos": [a, b]}

func test_sim_x4_sight() -> void:
	# Iron sight at 550 px is the edge: 620 px is past it, 500 px is inside it.
	var far_iron: Dictionary = _spotted_with("iron", 620.0)
	check(bool(far_iron.get("ok", false)), "an open line of 620 px exists on the test map")
	if not bool(far_iron.get("ok", false)):
		return
	check(bool(far_iron["factor"] == 1.0), "iron sight keeps the normal sight", str(far_iron["factor"]))
	check(float(far_iron["spot"]) <= 0.0, "iron sight does not spot an enemy at 620 px", str(far_iron["spot"]))
	var far_x4: Dictionary = _spotted_with("x4", 620.0)
	check(bool(far_x4.get("ok", false)), "the same open line exists for the 4x run")
	check(bool(far_x4["factor"] == CFPlanGear.X4_SIGHT_MULT), "the 4x scope raises the sight factor to 1.25", str(far_x4["factor"]))
	check(float(far_x4["spot"]) > 0.0, "the 4x scope spots the same enemy at 620 px", str(far_x4["spot"]))
	var near_iron: Dictionary = _spotted_with("iron", 500.0)
	check(bool(near_iron.get("ok", false)) and float(near_iron["spot"]) > 0.0, "iron sight still spots an enemy at 500 px", str(near_iron.get("spot", -1.0)))
	var far_red: Dictionary = _spotted_with("red_dot", 620.0)
	check(bool(far_red.get("ok", false)) and float(far_red["spot"]) <= 0.0, "the red dot keeps iron range", str(far_red.get("spot", -1.0)))

func test_player_side_only() -> void:
	var w: SimWorld = SimWorld.new(9134, false)
	var g: CFPlanGear = CFPlanGear.new(CFPlanGear.slot_count_for(w.units, w.player_side))
	g.set_scope(0, "x4")
	g.set_attachment(0, "suppressor")
	g.apply_to_world(w)
	var ins_clean: bool = true
	for s in w.soldiers:
		if s.team == CF.Team.INS and (s.sight_factor != 1.0 or s.silenced):
			ins_clean = false
	check(ins_clean, "the enemy squad gets no gear from the player's plan")
	# One plan per match setup: a different seed and unchanged world give the same result.
	var w2: SimWorld = SimWorld.new(9135, false)
	var g2: CFPlanGear = CFPlanGear.new(CFPlanGear.slot_count_for(w2.units, w2.player_side))
	check(g2.scope_of(0) == "iron" and g2.attachment_of(0) == "none", "a new plan starts bare")
	g2.apply_to_world(w2)
	var untouched: bool = true
	for s in w2.soldiers:
		if s.sight_factor != 1.0 or s.silenced:
			untouched = false
		if s.team == CF.Team.US and s.weapon_id == "carbine" and s.mag_size != 30:
			untouched = false
	check(untouched, "a bare plan changes no man and no weapon")

func _main() -> Node:
	return load("res://main.gd").new()

func _custom(m: Node, mode: String) -> void:
	m._to_menu()
	m.custom_map_id = CFMaps.TEST_ID
	m.custom_mode = mode
	m.custom_side = CF.Team.US
	m.custom_battle_size = CF.SIZE_SKIRMISH
	m._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)

func test_screen_step_follows_deploy() -> void:
	var m: Node = _main()
	_custom(m, "firefight")
	check(bool(m.deploy_active), "a custom game opens the deploy step first")
	check(not bool(m.plan_gear_active), "the gear step does not open beside the deploy step")
	check(m.plan_gear == null, "no gear plan exists before the deploy step ends")
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.deploy_active), "START closes the deploy step")
	check(bool(m.plan_gear_active) and m.plan_gear != null, "the gear step opens after the deploy step")
	check(int(m.plan_gear.slot_count) == 1, "a skirmish shows one squad slot", str(m.plan_gear.slot_count))
	check(m.world.time == 0.0, "no tick runs while the gear step is open")
	# The battle does not tick on its own while the gear step is open.
	m._process(0.5)
	check(m.world.time == 0.0 and m.world.tick == 0, "the sim waits for the gear step START", str(m.world.tick))
	var before_mag: int = 0
	for s in m.world.soldiers:
		if s.team == CF.Team.US and s.weapon_id == "carbine":
			before_mag = s.mag_size
			break
	m._handle_ui({"action": "gear_scope", "data": {"slot": 0, "step": 1}, "rect": Rect2()}, Vector2.ZERO)
	check(m.plan_gear.scope_of(0) == "red_dot", "a scope tap steps the pick to the next scope", m.plan_gear.scope_of(0))
	m._handle_ui({"action": "gear_attach", "data": {"slot": 0, "step": 1}, "rect": Rect2()}, Vector2.ZERO)
	m._handle_ui({"action": "gear_attach", "data": {"slot": 0, "step": 1}, "rect": Rect2()}, Vector2.ZERO)
	check(m.plan_gear.attachment_of(0) == "ext_mag", "two attachment taps reach the extended mag", m.plan_gear.attachment_of(0))
	m._handle_ui({"action": "gear_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.plan_gear_active), "START closes the gear step")
	check(m.plan_gear_saved_key != "" and m.plan_gear_saved_plan.size() == 1, "the picks are saved with the match setup", str(m.plan_gear_saved_plan))
	var after_mag: int = 0
	for s in m.world.soldiers:
		if s.team == CF.Team.US and s.weapon_id == "carbine":
			after_mag = s.mag_size
			break
	check(before_mag == 30 and after_mag == 45, "the pick reaches the battle world on START", "%d -> %d" % [before_mag, after_mag])
	# A second START does nothing.
	m._handle_ui({"action": "gear_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.plan_gear_active), "a second gear START opens nothing")
	m.free()

func test_screen_step_follows_defense() -> void:
	var m: Node = _main()
	m._start_mission("hold_the_line")
	check(bool(m.defense_deploy_active), "the defense mission opens its placement step")
	check(not bool(m.plan_gear_active), "the gear step does not open beside the defense step")
	m._handle_ui({"action": "defense_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.defense_deploy_active), "START closes the defense step")
	check(bool(m.plan_gear_active), "the gear step follows the defense step")
	check(m.world.time == 0.0, "the defense battle waits for the gear step")
	m._handle_ui({"action": "gear_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not bool(m.plan_gear_active), "gear START closes the gear step in defense mode")
	m.free()
	# A defense skirmish: defense placement, then gear, no deploy step.
	var d: Node = _main()
	_custom(d, "attack")
	check(bool(d.defense_deploy_active) and not bool(d.deploy_active), "a defense skirmish opens the defense step only")
	d._handle_ui({"action": "defense_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(bool(d.plan_gear_active) and not bool(d.deploy_active), "the gear step follows the defense skirmish step")
	d.free()

func test_screen_picks_and_save() -> void:
	var m: Node = _main()
	_custom(m, "firefight")
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	m._handle_ui({"action": "gear_scope", "data": {"slot": 0, "step": 1}, "rect": Rect2()}, Vector2.ZERO)
	m._handle_ui({"action": "gear_scope", "data": {"slot": 0, "step": 1}, "rect": Rect2()}, Vector2.ZERO)
	m._handle_ui({"action": "gear_attach", "data": {"slot": 0, "step": 1}, "rect": Rect2()}, Vector2.ZERO)
	check(m.plan_gear.scope_of(0) == "x4" and m.plan_gear.attachment_of(0) == "suppressor", "the screen picks reach the plan model")
	m._handle_ui({"action": "gear_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	var kept: bool = true
	for s in m.world.soldiers:
		if s.team == CF.Team.US and s.unit_id == CF.UNIT_ALPHA and (s.sight_factor != 1.25 or not s.silenced):
			kept = false
	check(kept, "the screen's picks reach the squad in the world")
	# The same setup again: the deploy step comes back, then the saved picks.
	m._to_menu()
	_custom(m, "firefight")
	m._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(bool(m.plan_gear_active), "the same setup opens the gear step again")
	check(m.plan_gear.scope_of(0) == "x4" and m.plan_gear.attachment_of(0) == "suppressor", "the saved picks are back in the step", str(m.plan_gear.plan()))
	m.free()
	# A different setup starts bare.
	var m2: Node = _main()
	_custom(m2, "firefight")
	m2.custom_battle_size = CF.SIZE_DUEL
	m2._handle_ui({"action": "deploy_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(bool(m2.plan_gear_active), "a duel opens the gear step")
	check(m2.plan_gear.scope_of(0) == "iron" and m2.plan_gear.attachment_of(0) == "none", "another setup starts bare", str(m2.plan_gear.plan()))
	m2.free()

func test_missions_have_no_gear_step() -> void:
	var m: Node = _main()
	m._start_mission("first_contact")
	check(m.screen == "battle", "a mission starts in the battle screen")
	check(not bool(m.plan_gear_active), "missions keep their briefing and have no gear step")
	m.free()

func test_source_wiring() -> void:
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(main_src.contains("_begin_plan_gear()"), "the battle start opens the gear step")
	check(main_src.contains("not plan_gear_active"), "the sim does not tick during the gear step")
	check(main_src.contains("\"gear_scope\"") and main_src.contains("\"gear_attach\"") and main_src.contains("\"gear_start\""), "the screen actions are wired")
	check(main_src.contains("plan_gear_saved_plan") and main_src.contains("plan_gear_saved_key"), "the picks are kept with the match setup")
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("_draw_plan_gear"), "the HUD draws the gear step")
	check(ui_src.contains("SCOPES AND ATTACHMENTS"), "the gear panel has its title")
	var sim_src: String = FileAccess.open("res://sim/sim_world.gd", FileAccess.READ).get_as_text()
	check(sim_src.contains("base *= o.sight_factor"), "the 4x scope feeds spotting")
	check(sim_src.contains("_note_shot_for_stealth(s)") and sim_src.contains("stealth.note_shot(s.pos, s.team, time, s.silenced, s.weapon_id)"), "the suppressor feeds the alarm rule")

func test_docs() -> void:
	var path: String = "res://docs/cf-plan-gear.md"
	check(FileAccess.file_exists(path), "the plan gear doc exists")
	if FileAccess.file_exists(path):
		var src: String = FileAccess.open(path, FileAccess.READ).get_as_text()
		check(src.contains("4X") and src.contains("SUPPRESSOR") and src.contains("EXTENDED MAG"), "the doc names the three scopes and attachments")
		check(src.contains("1.5") and src.contains("25 percent"), "the doc gives the numbers")
