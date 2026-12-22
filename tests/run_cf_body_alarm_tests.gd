extends SceneTree
## Body alarm suite: a soldier who walks within sight of a fresh body puts his
## squad on alert for 20 seconds and the squad moves to the kill spot.
## Rules checked here: fresh body alerts, an old body does nothing, a wall blocks
## the sight, one alert per squad per body, and the alert moves the squad.
## Run: godot --headless --path . -s res://tests/run_cf_body_alarm_tests.gd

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
	print("=== Counterfire body alarm tests ===")
	test_rule_numbers()
	test_sim_fresh_body_alerts()
	test_sim_old_body_is_quiet()
	test_sim_wall_blocks()
	test_sim_out_of_sight()
	test_sim_once_per_squad()
	test_sim_squad_moves_to_spot()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _world() -> SimWorld:
	var w: SimWorld = SimWorld.new(20261222, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	return w

## An INS soldier free to watch, and a US man to fell. Both placed, so the
## sight test is about the sim and not about the spawn points.
func _pair(w: SimWorld) -> Array:
	var watcher: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.is_effective():
			watcher = s
			break
	var body: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and s.is_effective() and s != watcher:
			body = s
			break
	return [watcher, body]

func _alerts(w: SimWorld) -> int:
	var n: int = 0
	for e in w.events:
		if String(e.get("type", "")) == "body_alert":
			n += 1
	return n

func _place(w: SimWorld, watcher: CFSoldier, body: CFSoldier, gap: Vector2) -> void:
	watcher.pos = Vector2(400.0, 400.0)
	body.pos = watcher.pos + gap
	body.death_pos = body.pos

func test_rule_numbers() -> void:
	check(absf(CFBodyAlarm.WINDOW_S - 30.0) < 0.001, "a body is fresh for 30 s", str(CFBodyAlarm.WINDOW_S))
	check(absf(CFBodyAlarm.ALERT_S - 20.0) < 0.001, "the squad stays alert 20 s", str(CFBodyAlarm.ALERT_S))
	check(absf(CFBodyAlarm.SIGHT_PX - 144.0) < 0.001, "a body is seen at 18 m, 144 px", str(CFBodyAlarm.SIGHT_PX))
	check(CFBodyAlarm.fresh(0.0) and CFBodyAlarm.fresh(30.0) and not CFBodyAlarm.fresh(30.1), "the 30 s window reads back")
	check(CFBodyAlarm.in_sight(144.0) and not CFBodyAlarm.in_sight(145.0), "the sight range reads back")
	check(CFBodyAlarm.is_alert(10.0, 20.0) and not CFBodyAlarm.is_alert(20.0, 20.0), "an alert ends on its time")
	check(not CFBodyAlarm.ALERT_PLAYER_SQUADS, "the player's own squads are not moved by the rule")

func test_sim_fresh_body_alerts() -> void:
	var w: SimWorld = _world()
	var pair: Array = _pair(w)
	var watcher: CFSoldier = pair[0]
	var body: CFSoldier = pair[1]
	check(watcher != null and body != null, "the test map gives a watcher and a man to fell")
	if watcher == null or body == null:
		return
	_place(w, watcher, body, Vector2(60.0, 0.0))
	check(w.has_los(watcher.pos, body.death_pos), "the watcher has sight of the spot")
	w._kill_soldier(body, -1, -1, -1, "test")
	check(absf(body.death_time - w.time) < 0.001, "the body records when the man fell", str(body.death_time))
	w._update_body_alarms()
	var unit: Dictionary = w.units[watcher.unit_id]
	check(float(unit["body_alert_until"]) > w.time, "a fresh body puts the squad on alert", str(unit["body_alert_until"]))
	check((unit["body_alert_pos"] as Vector2) == body.death_pos, "the alert points at the kill spot")
	check(_alerts(w) >= 1, "the alert is logged as an event", str(_alerts(w)))

func test_sim_old_body_is_quiet() -> void:
	var w: SimWorld = _world()
	var pair: Array = _pair(w)
	var watcher: CFSoldier = pair[0]
	var body: CFSoldier = pair[1]
	if watcher == null or body == null:
		check(false, "the test map gives a watcher and a man to fell")
		return
	_place(w, watcher, body, Vector2(60.0, 0.0))
	w._kill_soldier(body, -1, -1, -1, "test")
	body.death_time = w.time - 40.0
	w._update_body_alarms()
	var unit: Dictionary = w.units[watcher.unit_id]
	check(not CFBodyAlarm.is_alert(w.time, float(unit["body_alert_until"])), "a body 40 s old does nothing")
	check(_alerts(w) == 0, "no alert event for an old body", str(_alerts(w)))

func test_sim_wall_blocks() -> void:
	var w: SimWorld = _world()
	var pair: Array = _pair(w)
	var watcher: CFSoldier = pair[0]
	var body: CFSoldier = pair[1]
	if watcher == null or body == null:
		check(false, "the test map gives a watcher and a man to fell")
		return
	var r: Rect2 = w.building.rect
	var mid: Vector2 = r.get_center()
	watcher.pos = Vector2(r.position.x - 30.0, mid.y)
	body.pos = Vector2(r.position.x + 20.0, mid.y)
	body.death_pos = body.pos
	check(watcher.pos.distance_to(body.death_pos) <= CFBodyAlarm.SIGHT_PX, "the body is inside sight range across the building", str(watcher.pos.distance_to(body.death_pos)))
	check(not w.has_los(watcher.pos, body.death_pos), "the building blocks the sight of the body")
	w._kill_soldier(body, -1, -1, -1, "test")
	w._update_body_alarms()
	var unit: Dictionary = w.units[watcher.unit_id]
	check(not CFBodyAlarm.is_alert(w.time, float(unit["body_alert_until"])), "a body behind a wall raises no alarm")
	check(_alerts(w) == 0, "no alert event through the wall", str(_alerts(w)))

func test_sim_out_of_sight() -> void:
	var w: SimWorld = _world()
	var pair: Array = _pair(w)
	var watcher: CFSoldier = pair[0]
	var body: CFSoldier = pair[1]
	if watcher == null or body == null:
		check(false, "the test map gives a watcher and a man to fell")
		return
	_place(w, watcher, body, Vector2(220.0, 0.0))
	w._kill_soldier(body, -1, -1, -1, "test")
	w._update_body_alarms()
	var unit: Dictionary = w.units[watcher.unit_id]
	check(not CFBodyAlarm.is_alert(w.time, float(unit["body_alert_until"])), "a body past 18 m raises no alarm")

func test_sim_once_per_squad() -> void:
	var w: SimWorld = _world()
	var pair: Array = _pair(w)
	var watcher: CFSoldier = pair[0]
	var body: CFSoldier = pair[1]
	if watcher == null or body == null:
		check(false, "the test map gives a watcher and a man to fell")
		return
	_place(w, watcher, body, Vector2(60.0, 0.0))
	w._kill_soldier(body, -1, -1, -1, "test")
	w._update_body_alarms()
	var unit: Dictionary = w.units[watcher.unit_id]
	check(_alerts(w) == 1, "the first sight raises one alert", str(_alerts(w)))
	# The alert runs out. The same body must not raise it a second time.
	unit["body_alert_until"] = -1.0
	w._update_body_alarms()
	check(_alerts(w) == 1, "the same squad does not alert twice for one body", str(_alerts(w)))
	check((unit["body_seen_bodies"] as Array).size() == 1, "the squad remembers the body it saw", str((unit["body_seen_bodies"] as Array).size()))

func test_sim_squad_moves_to_spot() -> void:
	var w: SimWorld = _world()
	var pair: Array = _pair(w)
	var watcher: CFSoldier = pair[0]
	var body: CFSoldier = pair[1]
	if watcher == null or body == null:
		check(false, "the test map gives a watcher and a man to fell")
		return
	_place(w, watcher, body, Vector2(60.0, 0.0))
	w._kill_soldier(body, -1, -1, -1, "test")
	w._update_body_alarms()
	var unit: Dictionary = w.units[watcher.unit_id]
	var order_before: Vector2 = unit["order_pos"]
	unit["ai_think"] = 0.0
	unit["ai_order_time"] = -99.0
	w._ai_update_unit(watcher.unit_id)
	check((unit["order_pos"] as Vector2) != order_before, "the squad gets a new task at the body", str(unit["order_pos"]) + " was " + str(order_before))
	check((unit["order_pos"] as Vector2).distance_to(body.death_pos) < 240.0, "the new task is toward the kill spot", str((unit["order_pos"] as Vector2).distance_to(body.death_pos)))
