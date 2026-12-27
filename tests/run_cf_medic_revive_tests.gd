extends SceneTree
## Drag and revive suite: a CF medic takes a man down to cover at walking speed
## and revives him by standing on him for 3 s. Revive leaves the GF-1 wounded
## state, not full health (buffy, 3086).
## Run: godot --headless --path . -s res://tests/run_cf_medic_revive_tests.gd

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

func _world() -> SimWorld:
	var w: SimWorld = SimWorld.new(9113, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH)
	return w

## A US medic and one US rifleman standing in the open, clear of the fight: the
## rifleman is down 12 m from the medic and 10 m from the nearest cover spot.
func _pair(w: SimWorld, cover_gap: float) -> Array:
	var medic: CFSoldier = null
	var man: CFSoldier = null
	for s in w.soldiers:
		if s.team != CF.Team.US:
			continue
		if s.is_medic and medic == null:
			medic = s
		elif not s.is_medic and man == null:
			man = s
	# Everything else stands far away so nothing else touches the pair.
	for s in w.soldiers:
		if s != medic and s != man:
			s.pos = Vector2(60.0, 60.0)
			s.downed = false
	var base: Vector2 = _open_ground(w, medic, cover_gap)
	man.pos = base
	man.downed = true
	man.bleed_timer = w.BLEED_TIME
	man.bleed_total = w.BLEED_TIME
	man.health = 20.0
	man.medic_moving = false
	man.moving = false
	medic.pos = man.pos + Vector2(0.0, 12.0)
	medic.medkits_left = 3
	medic.medic_patient_id = -1
	medic.aiding_target_id = -1
	medic.dragging_id = -1
	medic.drag_tried_id = -1
	medic.medic_blacklist_id = -1
	medic.medic_blacklist_timer = 0.0
	CFWorldWounds._medic_reset_motion(w, medic)
	CFWorldDrag._drag_reset(w, medic)
	return [medic, man]

## A point cover_gap metres from the nearest cover spot, on open ground by the
## cover pass, so a medic has somewhere to take a man to.
func _open_ground(w: SimWorld, probe: CFSoldier, cover_gap: float) -> Vector2:
	var dirs: Array = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(), Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]
	for sp in w.cover_spots:
		for d in dirs:
			var p: Vector2 = sp["pos"] + (d as Vector2) * cover_gap
			var old: Vector2 = probe.pos
			probe.pos = p
			var open: bool = not CFWorldDrag._man_has_cover(w, probe)
			probe.pos = old
			if open:
				return p
	return probe.pos

func _steps(w: SimWorld, n: int) -> void:
	for i in range(n):
		w.step()

func _initialize() -> void:
	print("=== Counterfire drag and revive tests ===")
	var w0: SimWorld = _world()
	check(is_equal_approx(w0.REVIVE_TIME, 3.0), "revive takes 3 s", str(w0.REVIVE_TIME))
	check(is_equal_approx(w0.REVIVE_RANGE, 2.5), "revive needs the medic standing on the man", str(w0.REVIVE_RANGE))
	check(CFWorldDrag.DRAG_SPEED < 84.0, "a dragged man moves slower than a walking man", str(CFWorldDrag.DRAG_SPEED))

	# 1. Drag to cover, then revive there. 22 m from the nearest spot is open
	# ground by the cover pass, so the medic takes him in.
	var w: SimWorld = _world()
	var pair: Array = _pair(w, 22.0)
	var medic: CFSoldier = pair[0]
	var man: CFSoldier = pair[1]
	var start_pos: Vector2 = man.pos
	var ever_dragged: bool = false
	var ever_aided_far: bool = false
	var moved: float = 0.0
	var gap_start: float = 0.0
	for i in range(420):
		w.step()
		if man.being_dragged_by == medic.id and medic.dragging_id == man.id:
			ever_dragged = true
			moved = maxf(moved, man.pos.distance_to(start_pos))
			gap_start = man.pos.distance_to(medic.pos)
		if medic.aiding_target_id == man.id and medic.pos.distance_to(man.pos) > w.REVIVE_RANGE:
			ever_aided_far = true
		if not man.downed:
			break
	check(ever_dragged, "the medic picks the man up when he lies in the open", "drag=%d aid=%d" % [man.being_dragged_by, medic.aiding_target_id])
	check(moved > 4.0, "the man is dragged away from where he fell", "moved %.1f m" % moved)
	check(gap_start <= CFWorldDrag.DRAG_GAP + 0.5, "the man trails behind the medic", "gap %.1f m" % gap_start)
	check(not ever_aided_far, "the medic never revives him from outside arm reach", "range %.1f" % w.REVIVE_RANGE)
	check(not man.downed and man.patched, "the man is back on his feet and patched", "downed=%s patched=%s" % [str(man.downed), str(man.patched)])
	check(is_equal_approx(man.health, w.PATCHED_HEALTH), "revive leaves the GF-1 wounded state, not full health", "hp %.1f" % man.health)
	check(man.health < man.max_health, "a revived man is under his full health", "%.1f / %.1f" % [man.health, man.max_health])
	check(medic.medkits_left == 2, "the revive spends one medkit", str(medic.medkits_left))
	check(medic.dragging_id == -1 and man.being_dragged_by == -1, "the drag lets go after the revive", "%d / %d" % [medic.dragging_id, man.being_dragged_by])

	# 2. A man already in cover is revived where he lies, with no drag.
	var w2: SimWorld = _world()
	var pair2: Array = _pair(w2, 0.5)
	var medic2: CFSoldier = pair2[0]
	var man2: CFSoldier = pair2[1]
	check(CFWorldDrag._man_has_cover(w2, man2), "a man beside a spot counts as covered", str(man2.pos))
	var no_drag: bool = true
	for i in range(60):
		w2.step()
		if medic2.dragging_id != -1:
			no_drag = false
			break
	check(no_drag, "a man in cover is not dragged", str(medic2.dragging_id))

	# 3. Revive needs the medic on the man: 12 m away is not enough.
	var w3: SimWorld = _world()
	var pair3: Array = _pair(w3, 0.5)
	var medic3: CFSoldier = pair3[0]
	var man3: CFSoldier = pair3[1]
	man3.downed = true
	man3.medkits_left = 0
	medic3.medic_patient_id = man3.id
	medic3.aiding_target_id = -1
	man3.being_aided_by = -1
	var far_aid: bool = false
	for i in range(30):
		w3.step()
		if medic3.aiding_target_id == man3.id and medic3.pos.distance_to(man3.pos) > w3.REVIVE_RANGE:
			far_aid = true
			break
	check(not far_aid, "a medic does not revive a man from 12 m away", "d %.1f" % medic3.pos.distance_to(man3.pos))

	# 4. A man who bleeds out mid-drag frees the medic.
	var w4: SimWorld = _world()
	var pair4: Array = _pair(w4, 22.0)
	var medic4: CFSoldier = pair4[0]
	var man4: CFSoldier = pair4[1]
	man4.bleed_timer = 1.0
	man4.bleed_total = w4.BLEED_TIME
	for i in range(240):
		w4.step()
		if not man4.alive:
			break
	for i in range(30):
		w4.step()
	check(not man4.alive, "the man bleeds out on the way", str(man4.alive))
	check(medic4.dragging_id == -1 and man4.being_dragged_by == -1, "the medic drops a man who dies in his hands", "%d / %d" % [medic4.dragging_id, man4.being_dragged_by])

	# 5. A man down just past a low wall is patched across it, same 3 s ring.
	var w5: SimWorld = _world()
	var pair5: Array = _pair(w5, 22.0)
	var medic5: CFSoldier = pair5[0]
	var man5: CFSoldier = pair5[1]
	var wall: Rect2 = Rect2()
	var have_wall: bool = false
	for c in w5.covers:
		if String(c["kind"]) == "low_wall" and bool(c["low"]):
			wall = c["rect"]
			have_wall = true
			break
	check(have_wall, "the map has a low wall to reach over")
	if have_wall:
		var mid: Vector2 = wall.get_center()
		man5.pos = Vector2(mid.x, wall.position.y - 1.2)
		medic5.pos = Vector2(mid.x, wall.end.y + 1.2)
		medic5.medic_patient_id = man5.id
		man5.being_aided_by = -1
		man5.bleed_timer = w5.BLEED_TIME
		man5.bleed_total = w5.BLEED_TIME
		medic5.drag_tried_id = man5.id
		check(w5._reach_over_low_wall(medic5, man5), "a medic reaches a man across a low wall", "d %.1f" % medic5.pos.distance_to(man5.pos))
		var far_man: Vector2 = man5.pos
		man5.pos = far_man + Vector2(0.0, -6.0)
		check(not w5._reach_over_low_wall(medic5, man5), "a man 6 m past the wall is out of reach over it", "d %.1f" % medic5.pos.distance_to(man5.pos))
		man5.pos = far_man
		var patched_across: bool = false
		for i in range(400):
			w5.step()
			if man5.patched:
				patched_across = true
				break
		check(patched_across, "the man past the low wall is patched over it", "downed=%s" % str(man5.downed))
		check(medic5.pos.distance_to(man5.pos) > w5.REVIVE_RANGE, "the patch over the wall is not arm's length", "d %.1f" % medic5.pos.distance_to(man5.pos))

	# 6. The drag path stays covered: a man down in the open with no cover is
	# picked up, and the drag-tried mark the wall case sets holds the pick up off.
	var w6: SimWorld = _world()
	var pair6: Array = _pair(w6, 22.0)
	var medic6: CFSoldier = pair6[0]
	var man6: CFSoldier = pair6[1]
	check(not CFWorldDrag._man_has_cover(w6, man6), "a man down in the open has no cover", str(man6.pos))
	var grabbed: bool = false
	for i in range(60):
		w6.step()
		if medic6.dragging_id == man6.id and man6.being_dragged_by == medic6.id:
			grabbed = true
			break
	check(grabbed, "a man down in the open with no cover is dragged", "drag=%d aid=%d" % [man6.being_dragged_by, medic6.aiding_target_id])
	if grabbed:
		var grab_pos: Vector2 = man6.pos
		for i in range(180):
			w6.step()
		check(man6.pos.distance_to(grab_pos) > 0.5, "the dragged man moves off the spot he fell on", "moved %.1f m" % man6.pos.distance_to(grab_pos))

	var w7: SimWorld = _world()
	var pair7: Array = _pair(w7, 22.0)
	var medic7: CFSoldier = pair7[0]
	var man7: CFSoldier = pair7[1]
	medic7.drag_tried_id = man7.id
	var held_off: bool = true
	for i in range(60):
		w7.step()
		if medic7.dragging_id != -1:
			held_off = false
			break
	check(held_off, "a man marked drag-tried is not picked up", str(medic7.dragging_id))

	print("=== RESULT: %d passed, %d failed ===" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
