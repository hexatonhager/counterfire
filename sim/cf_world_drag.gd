class_name CFWorldDrag
extends RefCounted
## # Dragging a man down out of the open, and putting him back on his feet.
##
## A CF medic that reaches a downed man in the open grabs him and walks him to
## the nearest cover spot on his floor, then works on him there. A downed man
## cannot walk, so the medic moves and the man is placed behind him every step,
## on ground the world resolves like any other man. Both are slow while it runs.
##
## Revive needs the medic standing on the man for REVIVE_TIME with a progress
## ring. The wounded state it leaves is the GF-1 one: patched, at
## PATCHED_HEALTH, with the partial regen cap and the bandage rule untouched.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers. Save and load state are not here.

const DRAG_RANGE: float = 60.0
const DRAG_GAP: float = 4.0
const DRAG_SPEED: float = 40.0
const DRAG_REACH: float = 6.0
## The gap either side of a low wall a medic can reach across, in metres.
const REACH_WALL_GAP: float = 1.5
const DRAG_STUCK_LIMIT: float = 1.2

static func _drag_reset(w: SimWorld, s: CFSoldier) -> void:
	if s.dragging_id != -1:
		var p: CFSoldier = w.soldiers[s.dragging_id]
		if p.being_dragged_by == s.id:
			p.being_dragged_by = -1
			p.drag_to = -1
	s.dragging_id = -1
	s.drag_path = PackedVector2Array()
	s.drag_path_index = 0
	s.drag_target = Vector2.ZERO
	s.drag_repath_timer = 0.0
	s.drag_stuck_total = 0.0

## The cover spot a medic will take a man to: nearest usable spot on his floor
## within DRAG_RANGE, or an empty dictionary when there is none.
static func _drag_cover_target(w: SimWorld, s: CFSoldier, patient: CFSoldier) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = DRAG_RANGE * DRAG_RANGE
	var checked: int = 0
	if not w._spot_grid.is_empty():
		var cc: Vector2i = w._spot_cell(patient.pos)
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var bucket: Variant = w._spot_grid.get(Vector2i(cc.x + dx, cc.y + dy))
				if not (bucket is Array):
					continue
				for si in (bucket as Array):
					var sp: Dictionary = w.cover_spots[int(si)]
					checked += 1
					if not CFWorldWounds._spot_floor_ok(w, patient, sp) or not CFWorldWounds._spot_usable(w, sp):
						continue
					var d: float = patient.pos.distance_squared_to(sp["pos"])
					if d < best_d:
						best_d = d
						best = sp
	if best.is_empty() and checked < w.cover_spots.size():
		for sp2 in w.cover_spots:
			if not CFWorldWounds._spot_floor_ok(w, patient, sp2) or not CFWorldWounds._spot_usable(w, sp2):
				continue
			var d2: float = patient.pos.distance_squared_to(sp2["pos"])
			if d2 < best_d:
				best_d = d2
				best = sp2
	return best

## A man counts as covered when a usable spot on his floor is within 20 m of
## him, the same range the cover pass uses. That pass does not run for a downed
## man, so read the spots instead of his own flag.
static func _man_has_cover(w: SimWorld, patient: CFSoldier) -> bool:
	var limit: float = 20.0 * 20.0
	if not w._spot_grid.is_empty():
		var cc: Vector2i = w._spot_cell(patient.pos)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var bucket: Variant = w._spot_grid.get(Vector2i(cc.x + dx, cc.y + dy))
				if not (bucket is Array):
					continue
				for si in (bucket as Array):
					var sp: Dictionary = w.cover_spots[int(si)]
					if not CFWorldWounds._spot_floor_ok(w, patient, sp) or not CFWorldWounds._spot_usable(w, sp):
						continue
					if patient.pos.distance_squared_to(sp["pos"]) <= limit:
						return true
		return false
	for sp2 in w.cover_spots:
		if not CFWorldWounds._spot_floor_ok(w, patient, sp2) or not CFWorldWounds._spot_usable(w, sp2):
			continue
		if patient.pos.distance_squared_to(sp2["pos"]) <= limit:
			return true
	return false

## Buffy's low wall rule: a man down within 1.5 m of the far side of a wall
## below chest height can be patched by a medic within 1.5 m of it on his side,
## with the same 3 s ring. Anything taller, or further, still needs the medic
## standing on him.
static func _reach_over_low_wall(w: SimWorld, s: CFSoldier, patient: CFSoldier) -> bool:
	if s.pos.distance_to(patient.pos) > REACH_WALL_GAP * 2.0 + 24.0:
		return false
	for c in w.covers:
		if String(c["kind"]) != "low_wall" or bool(c["tall"]) or not bool(c["low"]):
			continue
		if bool(c.get("crushed", false)):
			continue
		var r: Rect2 = c["rect"]
		if CFGeo.dist_to_rect(s.pos, r) > REACH_WALL_GAP or CFGeo.dist_to_rect(patient.pos, r) > REACH_WALL_GAP:
			continue
		# The two must be on opposite sides of the wall, so the line between them
		# crosses it.
		if CFGeo.seg_rect_intersects(s.pos, patient.pos, r):
			return true
	return false

## Grab the man and head for cover. False when there is nothing to gain: he is
## already in cover, cover is too far, or the medic already tried for him.
static func _drag_start(w: SimWorld, s: CFSoldier, patient: CFSoldier) -> bool:
	if patient.being_dragged_by != -1 or CFWorldDrag._man_has_cover(w, patient) or patient.drag_to == s.id:
		return false
	if s.drag_tried_id == patient.id:
		return false
	s.drag_tried_id = patient.id
	var spot: Dictionary = CFWorldDrag._drag_cover_target(w, s, patient)
	if spot.is_empty():
		return false
	var target: Vector2 = spot["pos"]
	var path: PackedVector2Array = w.nav_inf.find_path(s.pos, target)
	if path.is_empty():
		return false
	s.dragging_id = patient.id
	s.drag_target = target
	s.drag_path = path
	s.drag_path_index = 0
	s.drag_repath_timer = 0.9
	s.drag_stuck_total = 0.0
	s.medic_moving = true
	s.medic_path = PackedVector2Array()
	s.medic_patient_id = patient.id
	patient.being_dragged_by = s.id
	patient.drag_to = s.id
	patient.stance = CF.Stance.PRONE
	patient.medic_moving = false
	w._emit_event({"type": "drag_start", "pos": patient.pos, "team": patient.team, "medic": s.id, "patient": patient.id})
	return true

## Let go: the man stays where he lies and the medic works on him from there.
static func _drag_stop(w: SimWorld, s: CFSoldier) -> void:
	if s.dragging_id == -1:
		return
	var p: CFSoldier = w.soldiers[s.dragging_id]
	var pid: int = p.id
	if p.being_dragged_by == s.id:
		p.being_dragged_by = -1
		p.drag_to = -1
	s.dragging_id = -1
	s.drag_path = PackedVector2Array()
	s.drag_path_index = 0
	s.drag_repath_timer = 0.0
	s.drag_stuck_total = 0.0
	s.medic_moving = false
	if p.alive and p.downed:
		w._emit_event({"type": "drag_stop", "pos": p.pos, "team": p.team, "medic": s.id, "patient": pid})
	else:
		# The man died on the way, so the medic is free for the next one.
		CFWorldWounds._medic_clear_task(w, s)

## One step of the drag. The medic moves at walking speed, the man trails
## behind him on resolved ground, and both are out of the fight while it runs.
static func _drag_update(w: SimWorld, s: CFSoldier, dt: float) -> void:
	var p: CFSoldier = w.soldiers[s.dragging_id]
	if not p.alive or not p.downed or not s.is_effective() or p.being_dragged_by != s.id:
		CFWorldDrag._drag_stop(w, s)
		return
	s.aiding_target_id = -1
	s.treat_timer = 0.0
	s.drag_repath_timer -= dt
	if s.drag_path.is_empty() or s.drag_path_index >= s.drag_path.size() or s.drag_repath_timer <= 0.0:
		s.drag_path = w.nav_inf.find_path(s.pos, s.drag_target)
		if s.drag_path.is_empty():
			s.drag_path = PackedVector2Array([s.drag_target])
		s.drag_path_index = 0
		s.drag_repath_timer = 0.9
	while s.drag_path_index < s.drag_path.size() and s.pos.distance_to(s.drag_path[s.drag_path_index]) < DRAG_REACH:
		s.drag_path_index += 1
	if s.drag_path_index >= s.drag_path.size():
		# There: the man lies at the cover spot and the medic can work on him.
		p.pos = w._resolve_soldier_position(s.pos, p)
		p.stance = CF.Stance.PRONE
		CFWorldDrag._drag_stop(w, s)
		s.medic_patient_id = p.id
		return
	var wp: Vector2 = s.drag_path[s.drag_path_index]
	var to: Vector2 = wp - s.pos
	var dist: float = to.length()
	var dir: Vector2 = to / maxf(dist, 0.001)
	var spd: float = DRAG_SPEED
	if s.patched:
		spd *= 0.82
	if s.suppress > 50.0:
		spd *= 0.86
	if s.morale < 24.0 and not w.unit_leader_effective(s.unit_id):
		spd *= 0.86
	spd *= w._soldier_terrain_slow(s.pos)
	var step: float = minf(dist, spd * dt)
	var np: Vector2 = w._resolve_soldier_position(s.pos + dir * step, s)
	var moved: float = np.distance_to(s.pos)
	s.pos = np
	p.pos = w._resolve_soldier_position(np - dir * DRAG_GAP, p)
	p.stance = CF.Stance.PRONE
	p.facing = dir.angle()
	s.facing = dir.angle()
	s.medic_moving = true
	s.walk_phase += dt * (spd / 9.5)
	if moved < 0.15:
		s.drag_stuck_total += dt
		if s.drag_stuck_total >= DRAG_STUCK_LIMIT:
			# Wall or crowd: give up on the spot and work on him where he lies.
			CFWorldDrag._drag_stop(w, s)
			s.medic_patient_id = p.id
			s.stuck_time = 0.0
	else:
		s.drag_stuck_total = maxf(0.0, s.drag_stuck_total - dt * 0.5)
