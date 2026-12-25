extends SceneTree
## AI hold point suite: the squad that faces the enemy stands on its hard order
## point, and the sim never puts a position through a float conversion.
## This was a live fault on cf-next 71fb79a: sim_world.gd called
## float(unit["order_pos"]) and the order point is a Vector2, so every squad in
## that branch threw and skipped the rest of the AI update.
## Run: godot --headless --path . -s res://tests/run_cf_ai_hold_pos_tests.gd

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
	print("=== Counterfire AI hold point tests ===")
	test_helper_no_order()
	test_helper_with_order()
	test_helper_bad_values()
	test_world_after_move_order()
	test_world_without_order()
	test_source_uses_helper()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _world() -> SimWorld:
	var w: SimWorld = SimWorld.new(20261222, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	return w

func _first_unit_id(w: SimWorld) -> int:
	for i in w.units.size():
		if int(w.units[i].get("team", -1)) == CF.Team.US and bool(w.units[i].get("alive", true)):
			return i
	return -1

func test_helper_no_order() -> void:
	var centroid: Vector2 = Vector2(300.0, 220.0)
	var unit: Dictionary = {"has_order": false, "order_pos": Vector2(10.0, 10.0)}
	var p: Vector2 = CFWorldOrders.hold_pos(unit, centroid)
	check(p == centroid, "a squad with no order holds at its centre", str(p))
	check(typeof(p) == TYPE_VECTOR2, "the hold point is a Vector2")

func test_helper_with_order() -> void:
	var order: Vector2 = Vector2(412.5, 88.0)
	var unit: Dictionary = {"has_order": true, "order_pos": order}
	var p: Vector2 = CFWorldOrders.hold_pos(unit, Vector2(300.0, 220.0))
	check(p == order, "a squad with an order holds on the order point", str(p))
	check(typeof(p) == TYPE_VECTOR2, "an ordered hold point is a Vector2")

func test_helper_bad_values() -> void:
	var centroid: Vector2 = Vector2(300.0, 220.0)
	var missing: Dictionary = {"has_order": true}
	check(CFWorldOrders.hold_pos(missing, centroid) == centroid, "a missing order point falls back to the centre")
	var wrong: Dictionary = {"has_order": true, "order_pos": 12.0}
	check(CFWorldOrders.hold_pos(wrong, centroid) == centroid, "a wrong order point type falls back to the centre")

func test_world_after_move_order() -> void:
	var w: SimWorld = _world()
	var uid: int = _first_unit_id(w)
	check(uid >= 0, "the test world has a US squad")
	var target: Vector2 = Vector2(420.0, 360.0)
	CFWorldOrders.issue_move_order(w, uid, target, 0.0, 1.0)
	var p: Vector2 = CFWorldOrders.hold_pos(w.units[uid], Vector2(1.0, 1.0))
	check(p.distance_to(w.units[uid]["order_pos"]) < 0.01, "the hold point is the issued order point", str(p))

func test_world_without_order() -> void:
	var w: SimWorld = _world()
	var uid: int = _first_unit_id(w)
	w.units[uid]["has_order"] = false
	var centroid: Vector2 = Vector2(200.0, 240.0)
	check(CFWorldOrders.hold_pos(w.units[uid], centroid) == centroid, "a squad with no order holds at the centre it is given")

## The fault itself: the sim must ask the helper, and must not put a position
## through a float conversion.
func test_source_uses_helper() -> void:
	var f: FileAccess = FileAccess.open("res://sim/sim_world.gd", FileAccess.READ)
	check(f != null, "sim_world.gd opens")
	if f == null:
		return
	var text: String = f.get_as_text()
	f.close()
	check(text.find("CFWorldOrders.hold_pos(unit, centroid)") >= 0, "the AI hold branch asks the hold point helper")
	check(text.find("float(unit[\"order_pos\"])") < 0, "no position goes through a float conversion")
