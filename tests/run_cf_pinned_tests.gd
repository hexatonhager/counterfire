extends SceneTree
## PINNED suite: the word now names a real state. A squad enters PINNED when its
## effective men average 55 or more suppress and no man is pressing on, and it
## leaves when the average falls under 45. A pinned squad refuses a new advance
## order and holds the ground it has. A second player order pushes it through
## at crouch pace, and such a squad reads PRESSING, never PINNED.
## Run: godot --headless --path . -s res://tests/run_cf_pinned_tests.gd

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
	print("=== Counterfire pinned tests ===")
	test_fresh_squad()
	test_enter_stops_advance()
	test_no_flap_band()
	test_release_at_45()
	test_first_player_order_refused()
	test_second_player_order_pushes_through()
	test_press_on_never_pins()
	test_pressing_needs_heavy_fire()
	test_ai_order_refused_while_pinned()
	test_dead_squad_clears()
	test_pinned_survives_a_save()
	test_lines_are_55_and_45()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _world() -> SimWorld:
	var w: SimWorld = SimWorld.new(20261226, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	return w

func _squad(w: SimWorld) -> Dictionary:
	for i in w.units.size():
		var u: Dictionary = w.units[i]
		if String(u.get("kind", "")) == "infantry" and w.unit_effective_count(i) > 0:
			return u
	return {}

func _set_suppress(w: SimWorld, unit: Dictionary, value: float) -> void:
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if s.is_effective():
			s.suppress = value

func test_fresh_squad() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	check(not bool(u.get("pinned", false)), "a fresh squad is not pinned")
	var st: String = w.unit_status_text(uid)
	check(st != "PINNED" and st != "PRESSING", "a fresh squad reads neither PINNED nor PRESSING", st)

func test_enter_stops_advance() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	var start: Vector2 = w.unit_center_pos(uid)
	w.issue_move_order(uid, start + Vector2(60.0, 0.0), 0.0, 1.0, false)
	check(bool(u["has_order"]) and not bool(u["holding"]), "the squad starts on an advance order")
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	check(bool(u["pinned"]), "mean suppress 60 puts the squad in PINNED")
	check(bool(u["holding"]), "a pinned squad that was advancing now holds")
	check((u["order_pos"] as Vector2).distance_to(start) < 30.0, "the hold sits on the squad, not on the old target", str(u["order_pos"]))
	check(w.unit_status_text(uid) == "PINNED", "the HUD word is PINNED", w.unit_status_text(uid))

func test_no_flap_band() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	check(bool(u["pinned"]), "pinned at 60")
	_set_suppress(w, u, 50.0)
	for i in range(30):
		CFWorldOrders.update_pinned_units(w)
	check(bool(u["pinned"]), "a pinned squad stays pinned at mean suppress 50")
	var w2: SimWorld = _world()
	var u2: Dictionary = _squad(w2)
	_set_suppress(w2, u2, 50.0)
	for i in range(30):
		CFWorldOrders.update_pinned_units(w2)
	check(not bool(u2["pinned"]), "a squad at mean suppress 50 does not enter PINNED")

func test_release_at_45() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	_set_suppress(w, u, 46.0)
	CFWorldOrders.update_pinned_units(w)
	check(bool(u["pinned"]), "still pinned at 46")
	_set_suppress(w, u, 44.0)
	CFWorldOrders.update_pinned_units(w)
	check(not bool(u["pinned"]), "released under 45")
	check(w.unit_status_text(uid) != "PINNED", "the word leaves with the state", w.unit_status_text(uid))

func test_first_player_order_refused() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	var start: Vector2 = w.unit_center_pos(uid)
	w.issue_move_order(uid, start + Vector2(60.0, 0.0), 0.0, 1.0, false)
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	var held_pos: Vector2 = u["order_pos"] as Vector2
	w.issue_move_order(uid, start + Vector2(-80.0, 30.0), 0.0, 1.0, true)
	check((u["order_pos"] as Vector2) == held_pos, "a pinned squad refuses the first player advance order")
	check(bool(u["pin_denied"]), "the refusal is noted on the squad")
	check(bool(u["pinned"]), "the squad stays pinned after the refusal")

func test_second_player_order_pushes_through() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	var start: Vector2 = w.unit_center_pos(uid)
	w.issue_move_order(uid, start + Vector2(60.0, 0.0), 0.0, 1.0, false)
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	var dest: Vector2 = start + Vector2(-80.0, 30.0)
	w.issue_move_order(uid, dest, 0.0, 1.0, true)
	w.issue_move_order(uid, dest, 0.0, 1.0, true)
	check((u["order_pos"] as Vector2).distance_to(dest) < 1.0, "the second player order is taken", str(u["order_pos"]))
	check(not bool(u["pinned"]), "the push through clears the pinned state")
	var pressing: bool = false
	for mid in u["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if s.is_effective() and s.is_pressing_on():
			pressing = true
			break
	check(pressing, "the men are pressing on")
	check(w.unit_status_text(uid) == "PRESSING", "the word is PRESSING under fire", w.unit_status_text(uid))

func test_press_on_never_pins() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	var start: Vector2 = w.unit_center_pos(uid)
	w.issue_move_order(uid, start + Vector2(60.0, 0.0), 0.0, 1.0, true)
	_set_suppress(w, u, 70.0)
	for i in range(20):
		CFWorldOrders.update_pinned_units(w)
	check(not bool(u["pinned"]), "a squad the player has sent forward never pins")
	check(w.unit_status_text(uid) == "PRESSING", "it reads PRESSING", w.unit_status_text(uid))

func test_pressing_needs_heavy_fire() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	var start: Vector2 = w.unit_center_pos(uid)
	w.issue_move_order(uid, start + Vector2(60.0, 0.0), 0.0, 1.0, true)
	_set_suppress(w, u, 0.0)
	CFWorldOrders.update_pinned_units(w)
	check(w.unit_status_text(uid) != "PRESSING", "a pressing squad in light fire keeps its normal word", w.unit_status_text(uid))

func test_ai_order_refused_while_pinned() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	var start: Vector2 = w.unit_center_pos(uid)
	w.issue_move_order(uid, start + Vector2(60.0, 0.0), 0.0, 1.0, false)
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	var held_pos: Vector2 = u["order_pos"] as Vector2
	for i in range(5):
		w.issue_move_order(uid, start + Vector2(-90.0, 40.0), 0.0, 1.0, false)
	check((u["order_pos"] as Vector2) == held_pos, "an AI advance stays refused while the squad is pinned")
	check(bool(u["pinned"]), "the squad stays pinned")
	check(w.unit_status_text(uid) == "PINNED", "the word stays PINNED", w.unit_status_text(uid))

func test_dead_squad_clears() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	check(bool(u["pinned"]), "pinned before the squad is lost")
	for mid in u["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		s.alive = false
		s.suppress = 0.0
	CFWorldOrders.update_pinned_units(w)
	check(not bool(u["pinned"]), "a squad with no effective men is not pinned")

func test_pinned_survives_a_save() -> void:
	var w: SimWorld = _world()
	var u: Dictionary = _squad(w)
	var uid: int = int(u["id"])
	_set_suppress(w, u, 60.0)
	CFWorldOrders.update_pinned_units(w)
	check(bool(u["pinned"]), "pinned before the save")
	var path: String = "user://cf_pinned.save"
	check(CFFightSave.write(w, path), "the fight is written")
	var rec: Dictionary = CFFightSave.read(path)
	check(String(rec.get("status", "")) == "ok", "the record reads back", str(rec.get("status", "")))
	var b: SimWorld = _world()
	var res: Dictionary = CFFightSave.restore(b, rec.get("state", {}))
	check(bool(res.get("ok", false)), "the record goes back into a fight", str(res.get("reason", "")))
	check(bool(b.units[uid].get("pinned", false)), "the pinned state survives the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_lines_are_55_and_45() -> void:
	check(is_equal_approx(CFWorldOrders.PIN_ENTER, 55.0), "the enter line is 55")
	check(is_equal_approx(CFWorldOrders.PIN_RELEASE, 45.0), "the release line is 45")
	check(CFWorldOrders.PIN_ENTER > CFWorldOrders.PIN_RELEASE, "the enter line sits above the release line")
