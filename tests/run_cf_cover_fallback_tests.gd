extends SceneTree
## Cover fallback suite: the stage filter cannot reach a squad that is far from
## its line, so the advance must never stand still when the filter comes back
## empty. Pins three things:
##
## 1. The fallback step is 300 px, aimed at the line, and clamped at the line.
## 2. The fallback gives nothing when the squad is already within 45 px of it.
## 3. The second pass picks a spot near the line when every spot outside the
##    40 to 300 px band would otherwise be thrown away.
##
## The reach: the stage filter drives the advance only on the Test map below the
## grand size. The grand firefight and the field army advance through
## _ai_grand_firefight, which has its own 150 px bound and does not call it.
##
## Run: godot --headless --path . -s res://tests/run_cf_cover_fallback_tests.gd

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

func _world(size: int, map_id: String) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(4101, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	return w

func _initialize() -> void:
	print("=== Counterfire cover fallback tests ===")

	var w: SimWorld = _world(6, "district")
	var stage_us: Vector2 = w.map_us_stage()
	var stage_ins: Vector2 = w.map_ins_stage()

	# 1: 900 px out gives one 300 px step aimed at the line.
	for pair in [[stage_us, "US"], [stage_ins, "INS"]]:
		var staging: Vector2 = pair[0]
		var label: String = pair[1]
		var away: Vector2 = Vector2(-1.0, 0.0) if label == "US" else Vector2(1.0, 0.0)
		var far: Vector2 = staging + away * 900.0
		var step: Vector2 = w._ai_stage_fallback_target(staging, far)
		check(step != Vector2.INF, label + ": a squad 900 px from its line gets a fallback step")
		if step != Vector2.INF:
			check(absf(far.distance_to(step) - 300.0) <= 1.0, label + ": the fallback step is 300 px", "%.1f" % far.distance_to(step))
			check(step.distance_to(staging) < far.distance_to(staging) - 250.0, label + ": the fallback step closes on the line", "%.1f" % step.distance_to(staging))
			check(absf(step.y - far.y) <= 1.0, label + ": the fallback step keeps the line's heading", "%.1f" % step.y)
		# 2: 120 px out lands on the line and does not pass it.
		var near: Vector2 = staging + away * 120.0
		var step2: Vector2 = w._ai_stage_fallback_target(staging, near)
		check(step2 != Vector2.INF, label + ": a squad 120 px from its line gets a fallback step")
		if step2 != Vector2.INF:
			check(step2.distance_to(staging) <= 2.0, label + ": the fallback step is clamped at the line", "%.1f" % step2.distance_to(staging))
			var past: bool = (label == "US" and step2.x > staging.x + 1.0) or (label == "INS" and step2.x < staging.x - 1.0)
			check(not past, label + ": the fallback step does not cross the line")
		# 2b: 40 px out gives nothing.
		var on_top: Vector2 = staging + away * 40.0
		check(w._ai_stage_fallback_target(staging, on_top) == Vector2.INF, label + ": no fallback step within 45 px of the line")

	# 3: the second pass. Take a real spot near the line and stand the centroid
	# on the far side of it, past the 300 px band but inside 300 px of the line.
	if not w.cover_spots.is_empty():
		var found: bool = false
		var uid: int = 0
		for sp in w.cover_spots:
			if found:
				break
			if int(sp.get("floor", 0)) != 0 or not w._spot_usable(sp):
				continue
			if int(sp["occupant"]) != -1:
				continue
			var p: Vector2 = sp["pos"]
			var d_stage: float = p.distance_to(stage_us)
			if d_stage < 60.0 or d_stage > 200.0:
				continue
			var out_dir: Vector2 = (p - stage_us).normalized()
			var centroid: Vector2 = p - out_dir * 340.0
			if centroid.distance_to(stage_us) > 300.0:
				continue
			if centroid.distance_to(p) < 320.0:
				continue
			var goal: Vector2 = w._ai_stage_target(uid, stage_us, centroid)
			found = true
			check(goal != Vector2.INF, "second pass: a ringed squad near the line still gets a spot", str(goal))
			if goal != Vector2.INF:
				check(goal.distance_to(stage_us) <= 260.0, "second pass: the spot is inside the 260 px window", "%.1f" % goal.distance_to(stage_us))
		check(found, "a spot near the US line was available to test the second pass")
	else:
		failed += 1
		failures.append("district has no cover spots")
		print("FAIL  district has no cover spots")

	print("=== cover fallback: %d passed, %d failed ===" % [passed, failed])
	if failed > 0:
		print("FAILURES: ", ", ".join(failures))
	quit(1 if failed > 0 else 0)
