class_name CFWorldOrders
extends RefCounted
## Orders: what the player and the AI can tell a unit to do. Move, hold, fire,
## suppress, rally and resupply, the per-unit timers that carry them out, and
## the small helpers they lean on. One area of sim_world.gd, moved here by C3
## step 6 with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same. The move
## order keeps its own path and cover calls on the world, in the same order, so
## a unit walks the same route it walked before the cut.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

## Most grid searches one squad order phase may start on one tick, below the
## ARMY tier. Men whose route needs a search past this are served on the ticks
## after it. The ARMY tier has no cap: see _open_gate.
const ORDER_SEARCH_CAP: int = 6
## Cells the searches of one tick may expand, fresh and correction alike. A
## search that would start with none left waits for a later tick.
const ORDER_CELL_BUDGET: int = 8000
## How many men may wait for a route at once. A squad order fills far less.
const PENDING_MAN_CAP: int = 256
## A man whose search found no route at all waits this many ticks before he is
## searched again. A search refused by the cap or budget still retries next tick.
const PENDING_RETRY_TICKS: int = 60

static func set_unit_hold_fire(w: SimWorld, unit_id: int, hold: bool) -> void:
	w.units[unit_id]["hold_fire"] = hold

static func set_unit_prone(w: SimWorld, unit_id: int, prone: bool) -> void:
	var unit: Dictionary = w.units[unit_id]
	unit["force_prone"] = prone
	if unit["kind"] != "infantry":
		return
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		s.force_prone = prone
		if prone and s.alive:
			s.stance = CF.Stance.PRONE
			s.auto_prone_timer = 0.0

static func release_cover_for_unit(w: SimWorld, unit_id: int) -> void:
	var unit: Dictionary = w.units[unit_id]
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if s.assigned_spot != -1:
			if s.assigned_spot < w.cover_spots.size():
				var sp: Dictionary = w.cover_spots[s.assigned_spot]
				if int(sp["occupant"]) == s.id:
					sp["occupant"] = -1
			s.assigned_spot = -1

## Where a squad stands while it faces the enemy: the hard order point when it
## has one, the squad centre when it does not. Typed Vector2 so a caller can
## never put the order point through a float conversion.
static func hold_pos(unit: Dictionary, centroid: Vector2) -> Vector2:
	if not bool(unit.get("has_order", false)):
		return centroid
	var p: Variant = unit.get("order_pos", centroid)
	if p is Vector2:
		return p
	return centroid

## A squad reads PINNED while heavy fire has stopped its advance. The line to
## enter is higher than the line to leave, so the word cannot flap, and an
## advance order is refused inside that band. The player can push the squad
## through with a second order, which marks the men as pressing on.
const PIN_ENTER: float = 55.0
const PIN_RELEASE: float = 45.0

## At least one effective man is on a live move order from the player.
static func unit_is_pressed_on(w: SimWorld, unit_id: int) -> bool:
	var unit: Dictionary = w.units[unit_id]
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if s.is_effective() and s.is_pressing_on():
			return true
	return false

## Once a tick: a squad enters PINNED when its effective men average PIN_ENTER
## or more suppress and no man is pressing on, and leaves it when the average
## falls under PIN_RELEASE. Entering the state stops the advance where the
## squad stands, and that hold is issued once, so a pinned squad costs nothing
## to keep.
static func update_pinned_units(w: SimWorld) -> void:
	for unit_id in range(w.units.size()):
		var unit: Dictionary = w.units[unit_id]
		if String(unit["kind"]) != "infantry":
			continue
		if w.unit_effective_count(unit_id) <= 0 or unit_is_pressed_on(w, unit_id):
			unit["pinned"] = false
			unit["pin_denied"] = false
			continue
		var sup: float = w.unit_suppress_avg(unit_id)
		if bool(unit.get("pinned", false)):
			if sup < PIN_RELEASE:
				unit["pinned"] = false
				unit["pin_denied"] = false
			continue
		if sup < PIN_ENTER:
			continue
		# Stop the advance first: the hold order is an order, and a pinned squad
		# refuses those.
		if bool(unit.get("has_order", false)) and not bool(unit.get("holding", false)):
			w.issue_hold_order(unit_id)
		unit["pinned"] = true
		unit["pin_denied"] = false

## Where a man really stands for one spot. A spot against a wall sits inside the
## blocked margin the grid keeps round it, so his post can be a cell no man can
## stand in. The old answer was the centre of the nearest free nav cell, and a
## cell centre can sit 30 to 49 px from the cover, which leaves the man holding
## a wall he is not behind. This walks the cover face in 2 px steps and pushes
## 0 to 14 px outward, taking the nearest free POINT, so he stays on the cover's
## own side and 15.0 to 29.2 px from the cover face. Nothing free inside that
## band keeps the old cell centre answer, and the counter records it.
const STAND_STEP_PX: float = 2.0
const STAND_PUSH_PX: int = 7
const STAND_SLIDE_STEPS: int = 30
const COVER_DIST_MIN: float = 15.0
const COVER_DIST_MAX: float = 29.2
## The world margin a moving man is clamped to in _resolve_soldier_position.
## A stand point outside it is pulled inside the margin on the first step, and
## near an edge that pulled point can sit in a blocked cell, so no stand point
## is taken outside this margin.
const STAND_WORLD_MARGIN: float = 14.0

static func free_stand_point(w: SimWorld, sp: Dictionary) -> Vector2:
	var post: Vector2 = sp["pos"]
	if not w.nav_inf.is_blocked_point(post):
		return post
	var out_dir: Vector2 = sp.get("out_dir", Vector2.ZERO)
	if out_dir.length() < 0.01:
		out_dir = Vector2.RIGHT
	out_dir = out_dir.normalized()
	# An interior spot's cover_id names a building object, not a map cover, so
	# there is no cover face to measure against and the room decides where a man
	# can stand. Those keep the cell centre answer this fix was not asked about.
	if bool(sp.get("interior", false)):
		w.nav_inf.stand_point_fallback += 1
		return w.nav_inf.nearest_free_world(post)
	var rect: Rect2 = CFWorldSpots.cover_rect_of(w, int(sp.get("cover_id", -1)))
	var has_rect: bool = rect.size.x > 0.0 and rect.size.y > 0.0
	# The push runs along the cover face first, a step at a time, because a point
	# beside the post on the same face is still behind the same cover at the same
	# distance, while pushing straight out only walks into the wall margin. Each
	# lateral step is tried at every small outward step, nearest answer first.
	var perp: Vector2 = Vector2(-out_dir.y, out_dir.x)
	for lat_step in range(0, STAND_SLIDE_STEPS + 1):
		var lat: float = float(lat_step) * STAND_STEP_PX
		for sgn in [1.0, -1.0]:
			if lat <= 0.0 and sgn < 0.0:
				continue
			for out_step in range(0, STAND_PUSH_PX + 1):
				var out: float = float(out_step) * STAND_STEP_PX
				var p: Vector2 = post + perp * (lat * sgn) + out_dir * out
				if w.nav_inf.is_blocked_point(p):
					continue
				if p.x < STAND_WORLD_MARGIN or p.y < STAND_WORLD_MARGIN or p.x > w.world_w - STAND_WORLD_MARGIN or p.y > w.world_h - STAND_WORLD_MARGIN:
					continue
				if has_rect:
					var d: float = CFGeo.dist_to_rect(p, rect)
					if d < COVER_DIST_MIN - 0.01 or d > COVER_DIST_MAX:
						continue
				return p
	# Band only: a wall margin thicker than the band, or a face with no free
	# ground inside it, keeps the old cell centre answer, and the counter says
	# how often that happened.
	w.nav_inf.stand_point_fallback += 1
	return w.nav_inf.nearest_free_world_inside(post, STAND_WORLD_MARGIN)

static func issue_move_order(w: SimWorld, unit_id: int, target_pos: Vector2, facing: float, frontage: float, from_player: bool = false) -> void:
	if unit_id < 0 or unit_id >= w.units.size():
		return
	var unit: Dictionary = w.units[unit_id]
	if String(unit["kind"]) == "infantry" and bool(unit.get("pinned", false)):
		if not from_player:
			# An AI advance stays refused until the fire lets up.
			return
		if not bool(unit.get("pin_denied", false)):
			# First player order: refused. The squad holds where it stands.
			unit["pin_denied"] = true
			return
		# Ordered again: the player pushes the squad through at crouch pace.
		unit["pin_denied"] = false
		unit["pinned"] = false
	target_pos = w.clamp_world(target_pos, 26.0)
	var f: float = clampf(frontage, 0.70, 1.40)
	unit["order_pos"] = target_pos
	unit["order_facing"] = facing
	unit["order_frontage"] = f
	unit["has_order"] = true
	unit["holding"] = false
	unit["resupplying"] = false
	unit["suppress_timer"] = 0.0
	unit["suppress_target"] = Vector2.INF
	w._clear_area_fire(unit_id)
	if unit["kind"] == "tank":
		if w.vehicles.is_empty():
			return
		w.issue_vehicle_move_order(int(unit["vehicle_id"]), target_pos, facing)
		return
	if unit["kind"] != "infantry" and unit["kind"] != "mortar":
		return
	var _tp: int = Time.get_ticks_usec()
	if unit["kind"] == "mortar":
		unit["mortar_setup"] = 0.0
		unit["mortar_ready"] = false
	CFWorldOrders.release_cover_for_unit(w, unit_id)
	var living: Array = []
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if s.is_effective():
			living.append(s)
	var n: int = living.size()
	if n == 0:
		return
	# Pick a likely threat direction for cover alignment.
	var threat_pos: Vector2 = target_pos + Vector2.from_angle(facing) * 300.0
	var spotted_pos: Vector2 = w._nearest_spotted_enemy_pos(unit["team"], target_pos)
	if spotted_pos != Vector2.INF:
		threat_pos = spotted_pos
	var spacing: float = 27.0 * f
	var perp: Vector2 = Vector2(-sin(facing), cos(facing))
	var slots: Array[Vector2] = []
	for i in range(n):
		var offset: float = (float(i) - float(n - 1) * 0.5) * spacing
		slots.append(w.clamp_world(target_pos + perp * offset, 26.0))
	# Candidate cover spots near the formation (the squad stays on its current floor).
	var unit_floor: int = 0
	for mid in unit["member_ids"]:
		var mu: CFSoldier = w.soldiers[mid]
		if mu.is_effective():
			unit_floor = mu.floor_level
			break
	var available: Array = []
	if w.battle_size >= CF.SIZE_GRAND and not w._spot_grid.is_empty():
		var sc0: Vector2i = w._spot_cell(target_pos - Vector2(165.0, 165.0))
		var sc1: Vector2i = w._spot_cell(target_pos + Vector2(165.0, 165.0))
		for scy in range(sc0.y, sc1.y + 1):
			for scx in range(sc0.x, sc1.x + 1):
				var sbt: Variant = w._spot_grid.get(Vector2i(scx, scy))
				if not (sbt is Array):
					continue
				for si in (sbt as Array):
					var spg: Dictionary = w.cover_spots[int(si)]
					if int(spg.get("floor", 0)) != unit_floor:
						continue
					if (spg["pos"] as Vector2).distance_to(target_pos) > 165.0:
						continue
					if bool(spg.get("interior", false)) and not w.nav_inf._line_clear(target_pos, spg["pos"]):
						continue
					if not bool(spg.get("interior", false)):
						var cid: int = int(spg["cover_id"])
						if cid >= 0 and bool(w.covers[cid]["crushed"]):
							continue
					var occ: int = int(spg["occupant"])
					if occ != -1:
						var os: CFSoldier = w.soldiers[occ]
						if os.is_effective() and os.unit_id != unit_id:
							continue
					available.append(spg)
	else:
		for sp in w.cover_spots:
			if int(sp.get("floor", 0)) != unit_floor:
				continue
			if (sp["pos"] as Vector2).distance_to(target_pos) > 165.0:
				continue
			if w.battle_size >= CF.SIZE_GRAND and bool(sp.get("interior", false)) and not w.nav_inf._line_clear(target_pos, sp["pos"]):
				continue
			if not bool(sp.get("interior", false)):
				var cid: int = int(sp["cover_id"])
				if cid >= 0 and bool(w.covers[cid]["crushed"]):
					continue
			var occ: int = int(sp["occupant"])
			if occ != -1:
				var os: CFSoldier = w.soldiers[occ]
				if os.is_effective() and os.unit_id != unit_id:
					continue
			available.append(sp)
	if w.step_prof_on:
		w.ai_sub_add("order/cover_scan", Time.get_ticks_usec() - _tp)
	# Assign cover greedily, leaders and specialists first, then the rest.
	var priority: Array[int] = []
	for i in range(n):
		if living[i].is_leader:
			priority.append(i)
	for i in range(n):
		if not living[i].is_leader:
			priority.append(i)
	var man_spot: Dictionary = {}
	var used_spots: Dictionary = {}
	for i in priority:
		var slot: Vector2 = slots[i]
		var best_sp: Dictionary = {}
		var best_score: float = 133.0
		for sp in available:
			if used_spots.has(int(sp["id"])):
				continue
			var spos: Vector2 = sp["pos"]
			var d: float = slot.distance_to(spos)
			if d > 98.0:
				continue
			if spos.distance_to(target_pos) > 165.0:
				continue
			var to_threat: Vector2 = (threat_pos - spos)
			var align: float = 0.0
			if to_threat.length() > 1.0:
				align = to_threat.normalized().dot(sp["out_dir"])
			var score: float = d + (align + 1.0) * 19.0
			if score < best_score:
				best_score = score
				best_sp = sp
		if not best_sp.is_empty():
			man_spot[i] = best_sp
			used_spots[int(best_sp["id"])] = true
	# Every battle size shares one route per squad order, so 12 men do not each
	# search the grid. A man leaves the shared route at the point nearest his
	# own spot and walks the rest of the way himself.
	var shared_path: PackedVector2Array = PackedVector2Array()
	var shared_ok: bool = false
	var cen: Vector2 = Vector2.ZERO
	for s_l in living:
		cen += (s_l as CFSoldier).pos
	cen /= float(n)
	# Men spread round a building average into a cell no man can stand in. A
	# search started from there is refused at the door, so the shared route is
	# searched from the nearest point a man could stand on instead.
	if w.nav_inf.is_blocked_point(cen):
		cen = w.nav_inf.nearest_free_world(cen)
	# One squad order phase may start only a few grid searches on its tick. The
	# rest of the men are served on the ticks after it, worst first, so a phone
	# never eats a 50 ms tick from one order. A new order for this squad drops
	# whatever was still waiting for it.
	_drop_pending_for_unit(w, unit_id)
	_open_gate(w)
	var _ts: int = Time.get_ticks_usec()
	shared_path = w.nav_inf.find_path(cen, target_pos, true)
	shared_ok = shared_path.size() > 0
	# Room gate counters: what this order hands each man, counted as it is given.
	var routed_men: int = 0
	w.nav_inf.order_squads += 1
	if shared_ok and shared_path.size() <= 1:
		w.nav_inf.order_routes_short += 1
	if w.step_prof_on:
		w.ai_sub_add("order/shared_path", Time.get_ticks_usec() - _ts)
	var _tm: int = Time.get_ticks_usec()
	var shared_start: Vector2 = shared_path[0] if shared_ok else Vector2.ZERO
	var shared_end: Vector2 = shared_path[shared_path.size() - 1] if shared_ok else Vector2.ZERO
	# The first man of the order is always served, whatever the cell budget
	# holds: his searches pass the budget check while he is routed.
	var first_served: bool = false
	for i in range(n):
		var s: CFSoldier = living[i]
		if s.engineer_ai_control:
			# AI engineers keep their own clear/place task while the squad moves.
			continue
		if s.clearing_mine_id != -1:
			w.cancel_clear_mine(s.id, "move_order")
		var dest: Vector2 = slots[i]
		var slot: Vector2 = slots[i]
		if man_spot.has(i):
			var sp: Dictionary = man_spot[i]
			# Where he stands for this spot, worked out once per spot and kept on
			# it. A spot against a wall sits inside the blocked margin the grid
			# keeps round every wall, and no man can stand there.
			if not sp.has("stand"):
				sp["stand"] = CFWorldOrders.free_stand_point(w, sp)
			var stand: Vector2 = sp["stand"]
			# A spot that does not take him any closer to the order point than
			# he already stands is a settle back: on a small squad it is the
			# spot he is standing in, and the squad would stop short of where
			# the player sent it. He walks to his slot instead. A spot that
			# gains ground works exactly as it always has, so cover is kept.
			# It is the player's own order this is for. An order the AI or the
			# scenario issues keeps the old spot choice, so no AI battle moves
			# by this line.
			if stand.distance_to(target_pos) >= s.pos.distance_to(target_pos) - 0.5 and from_player:
				w.nav_inf.order_men_slot_fallback += 1
				man_spot.erase(i)
				s.assigned_spot = -1
				if w.nav_inf.is_blocked_point(slot):
					slot = w.nav_inf.nearest_free_world(slot)
				dest = slot
				s.facing = facing
			else:
				dest = stand
				s.assigned_spot = int(sp["id"])
				sp["occupant"] = s.id
				s.facing = (threat_pos - dest).angle() if dest.distance_to(threat_pos) > 1.0 else facing
		else:
			s.assigned_spot = -1
			if w.nav_inf.is_blocked_point(dest):
				dest = w.nav_inf.nearest_free_world(dest)
			s.facing = facing
		s.move_target = dest
		s.has_move_target = true
		s.order_from_player = from_player
		s.stuck_time = 0.0
		w.nav_inf.serve_always = not first_served
		var gate_before_man: int = w.nav_inf.gate_refused
		var cells_before_man: int = w.nav_inf.cells_refused
		var routed: bool = _route_man(w, s, dest, man_spot.get(i, {}), shared_path, shared_ok, shared_start, cen)
		w.nav_inf.serve_always = false
		if routed:
			first_served = true
		if not routed:
			# A search this man needed was refused, over the tick cap, or found no
			# route at all. He keeps no half route and asks again later, worst first.
			s.path = PackedVector2Array()
			s.path_index = 0
			s.moving = false
			var retry_at: int = w.tick
			if gate_before_man == w.nav_inf.gate_refused and cells_before_man == w.nav_inf.cells_refused:
				retry_at = w.tick + PENDING_RETRY_TICKS
			_pend_man(w, unit_id, s, dest, man_spot.get(i, {}), shared_path, shared_ok, shared_start, cen, retry_at)
			continue
		if s.path.size() > 1:
			routed_men += 1
	w.nav_inf.gate_on = false
	w.nav_inf.budget_on = false
	if routed_men == 0 and target_pos.distance_to(cen) > 15.0:
		w.nav_inf.order_squads_one_point += 1

	if w.step_prof_on:
		w.ai_sub_add("order/men_loop", Time.get_ticks_usec() - _tm)
		w.ai_sub_add("order/total", Time.get_ticks_usec() - _tp)

## A path made before the blocked cells changed can send a man into a wall or a
## pile of rubble that was not there when he set off. Every man whose remaining
## path is no longer one the grid allows gets a fresh search from where he
## stands. Returns how many men were re-pathed.
static func repath_after_nav_change(w: SimWorld, region: Rect2) -> int:
	var n: int = 0
	for s in w.soldiers:
		if not s.alive or not s.has_move_target or s.path.size() == 0:
			continue
		if s.path_index >= s.path.size():
			continue
		if region.has_area() and not _path_nears(s, region):
			continue
		# Judge the legs the path still plans. The leg under way is judged from the
		# waypoint he last passed, not from where he stands: a man who has walked
		# round a corner can have a clear line to nothing, and that is not a fault.
		var start_from: Vector2 = s.path_origin if s.path_origin != Vector2.ZERO else s.pos
		var cur: Vector2 = s.path[s.path_index - 1] if s.path_index > 0 else start_from
		# A man can stand, or start his walk, inside a blocked cell: a cover spot
		# sits against a wall and the grid blocks a margin round every wall. That
		# first leg is not a fault, so it is not judged.
		var skip_first: bool = w.nav_inf.is_blocked_point(cur)
		var bad: bool = false
		for pi in range(s.path_index, s.path.size()):
			var wp: Vector2 = s.path[pi]
			if pi == s.path_index and skip_first:
				cur = wp
				continue
			if not w.nav_inf._line_clear(cur, wp):
				bad = true
				break
			cur = wp
		if not bad:
			continue
		s.path = w.nav_inf.find_path(s.pos, s.move_target)
		s.path_index = 0
		s.path_origin = s.pos
		n += 1
	w.repath_count += n
	return n

## True when the rest of a man's path passes through or near a changed region.
## Cheap filter, so a grid change on a big map only looks at the men it can hit.
static func _path_nears(s: CFSoldier, region: Rect2) -> bool:
	var r: Rect2 = region.grow(16.0)
	if r.has_point(s.pos):
		return true
	var cur: Vector2 = s.pos
	for pi in range(s.path_index, s.path.size()):
		var wp: Vector2 = s.path[pi]
		if r.has_point(wp):
			return true
		var box: Rect2 = Rect2(cur, Vector2.ZERO).expand(wp)
		if box.intersects(r):
			var steps: int = maxi(2, int(ceil(cur.distance_to(wp) / 8.0)))
			for i in range(steps + 1):
				if r.has_point(cur.lerp(wp, float(i) / float(steps))):
					return true
		cur = wp
	return false

## The longest run of points from the man's feet that the grid lets him walk.
## A route built before a wall came down or a cover was crushed can hold one
## segment the grid now refuses. Cutting at it keeps the part he can walk, and
## the route is joined to his spot again from that point.
static func _trim_to_legal(nav: CFNavGrid, from_pt: Vector2, fp: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var cur: Vector2 = from_pt
	for pi in range(fp.size()):
		var to: Vector2 = fp[pi]
		if not nav._line_clear(cur, to):
			break
		out.append(to)
		cur = to
	return out

## Work out one man's route for a squad order. Every grid search goes through
## the order gate, so a phase that would start many searches in one tick stops
## here and the man is asked again on a later tick. Returns false in that case,
## and then the man keeps no route at all until he is served.
static func _route_man(w: SimWorld, s: CFSoldier, dest: Vector2, sp: Dictionary, shared_path: PackedVector2Array, shared_ok: bool, shared_start: Vector2, cen: Vector2) -> bool:
	var refused_before: int = w.nav_inf.gate_refused
	var cells_refused_before: int = w.nav_inf.cells_refused
	var start_ok: bool = false
	if w.nav_inf._line_clear(s.pos, dest):
		# He can walk straight there. This is the same path find_path would
		# return, so no grid search is needed at all.
		var straight: PackedVector2Array = PackedVector2Array()
		straight.append(dest)
		s.path = straight
		s.path_origin = s.pos
		start_ok = true
	if not start_ok and shared_ok:
		var fp: PackedVector2Array = PackedVector2Array()
		start_ok = w.nav_inf._line_clear(s.pos, shared_start)
		if start_ok:
			fp = shared_path.duplicate()
		elif w.nav_inf._line_clear(s.pos, cen):
			fp.append(cen)
			fp.append_array(shared_path)
			start_ok = true
		elif s.pos.distance_to(cen) < 120.0:
			var to_cen: PackedVector2Array = w.nav_inf.find_path(s.pos, cen, true)
			if not to_cen.is_empty():
				for p in to_cen:
					fp.append(p)
				fp.append_array(shared_path)
				start_ok = true
			elif w.nav_inf.gate_refused > refused_before or w.nav_inf.cells_refused > cells_refused_before:
				return false
		if start_ok:
			_take_route_to(fp, dest, w.nav_inf)
			if not sp.is_empty():
				if not _join_spot_route(w, fp, sp, dest, w.nav_inf, _man_label(s)):
					return false
			else:
				_join_route_to(fp, dest, w.nav_inf)
			# A route that still has one segment the nav grid refuses is not
			# sent to the man. The refused part is cut off and the route is
			# joined to his spot again with straight-line tests only, which is
			# cheap. Only when that cannot end the route at his spot does he
			# get one searched path of his own, as before.
			if not _route_is_legal(w.nav_inf, s.pos, fp):
				var cut: PackedVector2Array = _trim_to_legal(w.nav_inf, s.pos, fp)
				var joined: bool = false
				if not sp.is_empty():
					joined = _join_spot_route_cheap(w, cut, sp, dest, w.nav_inf)
				else:
					joined = _join_route_to(cut, dest, w.nav_inf)
				if joined and cut.size() > 0 and cut[cut.size() - 1].distance_to(dest) <= 1.0 and _route_is_legal(w.nav_inf, s.pos, cut):
					fp = cut
				else:
					fp = w.nav_inf.find_path(s.pos, dest)
			s.path = fp
	if not start_ok:
		if w.battle_size >= CF.SIZE_GRAND:
			# Grand battles use the shared squad route plus a short local step.
			# No per-soldier full-map A* search, so an unreachable cover spot
			# cannot stall the tick.
			var fallback_fp: PackedVector2Array = PackedVector2Array()
			if shared_ok:
				fallback_fp = shared_path.duplicate()
			if not sp.is_empty():
				if not _join_spot_route(w, fallback_fp, sp, dest, w.nav_inf, _man_label(s)):
					return false
			else:
				_join_route_to(fallback_fp, dest, w.nav_inf)
			# The shared path starts at the squad centroid, not at his feet, so
			# the first leg is checked with the rest of the route.
			if not _route_is_legal(w.nav_inf, s.pos, fallback_fp):
				var cut_fp: PackedVector2Array = _trim_to_legal(w.nav_inf, s.pos, fallback_fp)
				var joined_fp: bool = false
				if not sp.is_empty():
					joined_fp = _join_spot_route_cheap(w, cut_fp, sp, dest, w.nav_inf)
				else:
					joined_fp = _join_route_to(cut_fp, dest, w.nav_inf)
				if joined_fp and cut_fp.size() > 0 and cut_fp[cut_fp.size() - 1].distance_to(dest) <= 1.0 and _route_is_legal(w.nav_inf, s.pos, cut_fp):
					fallback_fp = cut_fp
				else:
					fallback_fp = w.nav_inf.find_path(s.pos, dest)
			s.path = fallback_fp
			s.path_origin = s.pos
		else:
			s.path = w.nav_inf.find_path(s.pos, dest, true)
			s.path_origin = s.pos
	# A route the shared leg leaves as one point far from where the man was
	# told to stand is a stub: he walks to that point and stops short. One
	# search from where he stands ends the route at his spot. It is spent only
	# on a stub order, so a squad whose shared route already reaches its spots
	# costs nothing extra.
	if s.path.size() == 1 and s.path[0].distance_to(dest) > 1.0 and s.pos.distance_to(dest) > 1.0:
		var fixed_fp: PackedVector2Array = w.nav_inf.find_path(s.pos, dest)
		if fixed_fp.is_empty():
			return false
		if fixed_fp.size() > 1 and fixed_fp[fixed_fp.size() - 1].distance_to(dest) < s.path[0].distance_to(dest):
			s.path = fixed_fp
			w.nav_inf.order_men_stub_fixed += 1
	# A man whose route needed a search the tick cap or the cell budget refused
	# is not counted as routed and gets no counters at all: he is counted when he
	# is served, and he keeps no half route until then.
	if w.nav_inf.gate_refused > refused_before or w.nav_inf.cells_refused > cells_refused_before:
		return false
	if s.path.is_empty():
		return false
	s.path_index = 0
	s.moving = s.path.size() > 0 and s.pos.distance_to(dest) > 3.0
	w.nav_inf.order_men += 1
	if s.path.size() == 0:
		w.nav_inf.order_men_noroute += 1
	elif s.path.size() == 1:
		if s.path[0].distance_to(dest) > 1.0:
			w.nav_inf.order_men_stub += 1
	return true


## End a route at the man's spot with straight-line tests only, no grid search.
## This is the cheap half of _join_spot_route, used when a route had to be cut.
## Returns true when the route now ends within 1.0 m of the spot.
static func _join_spot_route_cheap(w: SimWorld, fp: PackedVector2Array, sp: Dictionary, dest: Vector2, nav: CFNavGrid) -> bool:
	if _join_route_to(fp, dest, nav):
		return true
	if fp.size() == 0:
		return false
	var keep: int = fp.size()
	if not sp.has("leg") and not bool(sp.get("leg_none", false)):
		_prepare_spot_leg(w, sp, dest, nav)
	if sp.has("leg"):
		var gate: Vector2 = sp["gate"]
		if nav._line_clear(fp[fp.size() - 1], gate):
			if fp[fp.size() - 1].distance_to(gate) > 0.6:
				fp.append(gate)
			for p in sp["leg"]:
				fp.append(p)
			if fp[fp.size() - 1].distance_to(dest) <= 1.0:
				return true
		fp.resize(keep)
	return false

## True when every segment of a route is one the nav grid lets a man walk.
static func _route_is_legal(nav: CFNavGrid, from_pt: Vector2, fp: PackedVector2Array) -> bool:
	var cur: Vector2 = from_pt
	for pi in range(fp.size()):
		var to: Vector2 = fp[pi]
		if not nav._line_clear(cur, to):
			return false
		cur = to
	return true

## A short label for the fallback log: the man's name and his id.
static func _man_label(s: CFSoldier) -> String:
	var nm: String = s.name if s.name != "" else "man"
	return "%s (id %d)" % [nm, s.id]

## End a route at the man's own spot with no grid search at all, if a straight
## line can do it. A cell is accepted only when the man can see it from the
## route end and it can see his spot, so he always ends on a point that is next
## to the spot and not behind a wall. Only straight-line tests are used here.
## The circles go round the route end, not the spot: the cell must be reachable
## in a straight line, and a far cell that cannot see the spot is never taken.
## Returns true when the route now ends at the spot.
static func _join_route_to(fp: PackedVector2Array, dest: Vector2, nav: CFNavGrid) -> bool:
	var aim: Vector2 = dest
	if nav.is_blocked_point(aim):
		aim = nav.nearest_free_world(aim)
	if fp.size() > 0 and fp[fp.size() - 1].distance_to(aim) <= 1.0:
		return true
	var from_pt: Vector2 = fp[fp.size() - 1] if fp.size() > 0 else aim
	if fp.size() == 0 or nav._line_clear(from_pt, aim):
		fp.append(aim)
		return true
	var c: Vector2i = nav._cell_of(dest)
	for ring in range(0, 5):
		var best: Vector2 = Vector2(INF, INF)
		var best_d: float = 1e18
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var cc: Vector2i = c + Vector2i(dx, dy)
				if nav.is_cell_blocked(cc):
					continue
				var pt: Vector2 = nav._center(cc)
				if not nav._line_clear(from_pt, pt):
					continue
				if not nav._line_clear(pt, aim):
					continue
				var d: float = pt.distance_to(dest)
				if d < best_d:
					best_d = d
					best = pt
		if best.x != INF:
			fp.append(best)
			fp.append(aim)
			return true
	return false


## Work out the stored last leg for every cover spot, once, when the map and its
## grid are built. A man never searches at order time after this, so the cost of
## finding a way round a wall is paid here and not in a tick.
static func prepare_spot_legs(w: SimWorld) -> void:
	if w.nav_inf == null:
		return
	for sp in w.cover_spots:
		if sp.has("leg") or bool(sp.get("leg_none", false)):
			continue
		var spot_pos: Vector2 = sp["pos"]
		var stand: Vector2 = CFWorldOrders.free_stand_point(w, sp)
		sp["stand"] = stand
		_prepare_spot_leg(w, sp, stand, w.nav_inf)

## End a man's route at his spot, still with no search at order time. The cheap
## attempts go first. A spot the squad route cannot see, such as one behind a
## barrier or inside a building, needs the door in its last leg, so that leg is
## worked out once for the spot and then just copied onto the man's path. The
## search for it is counted apart from battle cost.
## End a man's route at his spot. Two cheap ways go first, both with no search:
## a straight line or a nearby cell that sees the spot, then the stored last leg
## from the point of the route nearest its start. A man whose spot the route
## cannot see either way gets one search, and only one, logged with his name and
## the reason. The gate holds the count to one per man and the end to 1.0 m.
static func _join_spot_route(w: SimWorld, fp: PackedVector2Array, sp: Dictionary, dest: Vector2, nav: CFNavGrid, who: String = "") -> bool:
	var before: int = fp.size()
	if _join_route_to(fp, dest, nav):
		return true
	if not sp.has("leg") and not bool(sp.get("leg_none", false)):
		_prepare_spot_leg(w, sp, dest, nav)
	var why: String = "route end cannot see the spot"
	if sp.has("leg") and fp.size() > 0:
		var gate: Vector2 = sp["gate"]
		fp.resize(before)
		_take_route_to(fp, gate, nav)
		if fp.size() > 0 and nav._line_clear(fp[fp.size() - 1], gate):
			if fp[fp.size() - 1].distance_to(gate) > 0.6:
				fp.append(gate)
			for p in sp["leg"]:
				fp.append(p)
			if fp.size() > 0 and fp[fp.size() - 1].distance_to(dest) <= 1.0:
				return true
		else:
			why = "route end cannot see the spot or the start of its stored last leg"
	elif bool(sp.get("leg_none", false)):
		why = "the spot has no stored last leg"
	# The one search this man is allowed: from the route end, which walks round
	# the wall through the door. The search aims at the start of the stored last
	# leg when there is one, so its end is a free cell with a known way to the
	# spot, and then the leg is walked.
	fp.resize(before)
	var from_pt: Vector2 = fp[fp.size() - 1] if fp.size() > 0 else dest
	if fp.size() > 0 and nav._line_clear(from_pt, dest):
		fp.append(dest)
		return true
	var aim: Vector2 = dest
	if sp.has("leg"):
		aim = sp["gate"]
	nav.last_leg_searches += 1
	nav.last_leg_log.append("%s spot %d: %s" % [who if who != "" else "man", int(sp.get("id", -1)), why])
	# A search the cell budget refused is not a last leg. The man is served on a
	# later tick under the same counters, so nothing is counted twice.
	var refused_before: int = nav.cells_refused
	var found: PackedVector2Array = nav.find_path(from_pt, aim)
	if nav.cells_refused > refused_before or found.is_empty():
		nav.last_leg_searches -= 1
		nav.last_leg_log.pop_back()
		return false
	for p in found:
		fp.append(p)
	if sp.has("leg") and fp.size() > 0 and fp[fp.size() - 1].distance_to(aim) <= 1.0:
		for p in sp["leg"]:
			if fp[fp.size() - 1].distance_to(p) > 0.5:
				fp.append(p)
	if fp.size() == 0 or fp[fp.size() - 1].distance_to(dest) > 1.0:
		nav.last_leg_fails += 1
	return true


## The last leg for one spot, worked out once and kept on the spot: from a free
## point its man can reach in a straight line to the point he stands at, through
## the door if the spot is inside a building. Bounded to the free cells round the
## spot, nearest first, so it is cheap and it never grows with the battle size.
static func _prepare_spot_leg(w: SimWorld, sp: Dictionary, dest: Vector2, nav: CFNavGrid) -> void:
	# The leg a spot itself needs is worked out once and kept, not battle cost,
	# so its searches do not take from the cell budget and cannot be refused.
	var budget_was: bool = nav.budget_on
	nav.budget_on = false
	_prepare_spot_leg_inner(w, sp, dest, nav)
	nav.budget_on = budget_was

static func _prepare_spot_leg_inner(w: SimWorld, sp: Dictionary, dest: Vector2, nav: CFNavGrid) -> void:
	# A region rebuild makes the cover spots again, so the legs are kept on the
	# world and found by where a man stands, not by the spot's id.
	var key: Vector2i = Vector2i(roundi(dest.x * 2.0), roundi(dest.y * 2.0))
	if w._spot_leg_cache.has(key):
		var cached: Dictionary = w._spot_leg_cache[key]
		if bool(cached.get("none", false)):
			sp["leg_none"] = true
		else:
			sp["gate"] = cached["gate"]
			sp["leg"] = cached["leg"]
		return
	var before: int = nav.find_calls
	var c: Vector2i = nav._cell_of(dest)
	var found: bool = false
	var gate_pt: Vector2 = Vector2.ZERO
	var gate_path: PackedVector2Array = PackedVector2Array()
	for ring in range(0, 5):
		var best_d: float = 1e18
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var cc: Vector2i = c + Vector2i(dx, dy)
				if nav.is_cell_blocked(cc):
					continue
				var pt: Vector2 = nav._center(cc)
				var d: float = pt.distance_to(dest)
				if d < 1.0 or d >= best_d:
					continue
				# A cell that can walk straight to the spot needs no search: find_path
				# would clamp both ends, see the straight line, and return just the end.
				var pth: PackedVector2Array
				var cl_a: Vector2 = nav._clamp_world(pt, 12.0)
				var cl_b: Vector2 = nav._clamp_world(dest, 12.0)
				if nav._straight_walkable(cl_a, cl_b):
					pth = PackedVector2Array([cl_b])
				else:
					pth = nav.find_path(pt, dest)
				if pth.size() == 0:
					continue
				if pth[pth.size() - 1].distance_to(dest) > 0.6:
					continue
				best_d = d
				gate_pt = pt
				gate_path = pth
				found = true
		if found:
			break
	if found:
		sp["gate"] = gate_pt
		sp["leg"] = gate_path
		w._spot_leg_cache[key] = {"none": false, "gate": gate_pt, "leg": gate_path}
	else:
		sp["leg_none"] = true
		w._spot_leg_cache[key] = {"none": true}
	nav.spot_prep_searches += nav.find_calls - before


## Cut the shared route at the point closest to his own spot, so he leaves the
## squad line there and his last leg is as short as the route allows. A point
## that can also see the spot is preferred when it sits within 15 m of the
## closest point, because then the last leg is one straight line with no search.
## The nearest point is used when no point near it can see the spot, and the
## stored last leg carries him from there.
static func _take_route_to(fp: PackedVector2Array, dest: Vector2, nav: CFNavGrid) -> void:
	if fp.size() < 2:
		return
	var cut: int = -1
	var best_d: float = 1e18
	for i in range(fp.size()):
		var d: float = fp[i].distance_to(dest)
		if d < best_d:
			best_d = d
			cut = i
	if cut < 0 or cut >= fp.size() - 1:
		return
	var seen: int = -1
	var seen_d: float = 1e18
	for i in range(cut + 1):
		var d2: float = fp[i].distance_to(dest)
		if d2 > best_d + 15.0 or d2 >= seen_d:
			continue
		if nav._line_clear(fp[i], dest):
			seen = i
			seen_d = d2
	if seen >= 0:
		cut = seen
	if cut >= fp.size() - 1:
		return
	fp.resize(cut + 1)

static func _clear_area_fire(w: SimWorld, unit_id: int) -> void:
	var unit: Dictionary = w.units[unit_id]
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		s.area_fire_active = false
		if s.aim_target_id == -3:
			s.aim_target_id = -1
			s.aim_timer = 0.0
			s.burst_left = 0

## Hold the current ground. Men take nearby cover and face the nearest known threat.
static func issue_hold_order(w: SimWorld, unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= w.units.size():
		return false
	var unit: Dictionary = w.units[unit_id]
	if (unit["kind"] != "infantry" and unit["kind"] != "mortar") or not w.unit_is_alive(unit_id):
		return false
	var pos: Vector2 = w.unit_effective_centroid(unit_id)
	var facing: float = float(unit["order_facing"])
	var threat: Vector2 = w._nearest_spotted_enemy_pos(int(unit["team"]), pos)
	if threat != Vector2.INF and threat.distance_to(pos) > 4.0:
		facing = (threat - pos).angle()
	elif bool(unit["has_order"]) and float(unit["order_facing"]) != 0.0:
		facing = float(unit["order_facing"])
	CFWorldOrders.issue_move_order(w, unit_id, pos, facing, float(unit["order_frontage"]))
	unit["holding"] = true
	unit["has_order"] = true
	return true

## Suppression order: machine gunners put bursts on an area so the enemy keeps their heads down.
static func order_suppress(w: SimWorld, unit_id: int, target_pos: Vector2) -> bool:
	if unit_id < 0 or unit_id >= w.units.size():
		return false
	var unit: Dictionary = w.units[unit_id]
	if unit["kind"] != "infantry" or not w.unit_is_alive(unit_id):
		return false
	target_pos = w.clamp_world(target_pos, 10.0)
	var gunners: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if not s.is_effective():
			continue
		if s.weapon_class() != "lmg" or s.total_ammo() <= 0:
			continue
		s.area_fire_active = true
		s.area_fire_base = target_pos
		s.area_fire_pos = target_pos
		s.aim_target_id = -3
		s.aim_timer = 0.0
		s.retarget_timer = 0.0
		s.burst_left = 0
		gunners += 1
	if gunners == 0:
		return false
	unit["suppress_target"] = target_pos
	unit["suppress_timer"] = 6.0
	unit["hold_fire"] = false
	unit["holding"] = true
	unit["resupplying"] = false
	# Everyone else keeps fighting normally.
	return true

## Squad leader rallies nearby men: steadier morale and less suppression. Has a cooldown.
static func order_rally(w: SimWorld, unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= w.units.size():
		return false
	var unit: Dictionary = w.units[unit_id]
	if unit["kind"] != "infantry" or not w.unit_is_alive(unit_id):
		return false
	if float(unit["rally_cd"]) > 0.0:
		return false
	var leader: CFSoldier = w.unit_leader(unit_id)
	if leader == null or not leader.is_effective():
		return false
	var affected: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if not s.is_effective():
			continue
		if s.pos.distance_to(leader.pos) <= 260.0:
			s.morale = minf(100.0, s.morale + 24.0)
			s.suppress = maxf(0.0, s.suppress - 26.0)
			if s.suppress < w.AUTO_PRONE_AT:
				s.auto_prone_timer = minf(s.auto_prone_timer, 0.2)
			affected += 1
	if affected == 0:
		return false
	unit["rally_cd"] = 16.0
	leader.shoot_anim_timer = 0.35
	w._emit_event({"type": "rally", "pos": leader.pos, "team": leader.team, "unit": unit_id})
	return true

static func supply_point_for_team(w: SimWorld, team: int) -> Dictionary:
	for sp in w.supply_points:
		if int(sp["team"]) == team:
			return sp
	return {}

## Send an infantry squad to its team supply point to refill reserve ammunition.
static func order_resupply(w: SimWorld, unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= w.units.size():
		return false
	var unit: Dictionary = w.units[unit_id]
	if unit["kind"] != "infantry" or not w.unit_is_alive(unit_id):
		return false
	var sp: Dictionary = CFWorldOrders.supply_point_for_team(w, int(unit["team"]))
	if sp.is_empty() or int(sp["pool"]) <= 0:
		return false
	var target: Vector2 = sp["pos"]
	var facing: float = float(unit["order_facing"])
	var threat: Vector2 = w._nearest_spotted_enemy_pos(int(unit["team"]), target)
	if threat != Vector2.INF and threat.distance_to(target) > 4.0:
		facing = (threat - target).angle()
	CFWorldOrders.issue_move_order(w, unit_id, target, facing, 0.90)
	unit["resupplying"] = true
	return true

static func _update_unit_timers(w: SimWorld, dt: float) -> void:
	for unit_id in range(w.units.size()):
		var unit: Dictionary = w.units[unit_id]
		if unit["kind"] != "infantry":
			continue
		unit["rally_cd"] = maxf(0.0, float(unit["rally_cd"]) - dt)
		unit["ai_think"] = maxf(0.0, float(unit["ai_think"]) - dt)
		unit["ai_mg_cd"] = maxf(0.0, float(unit["ai_mg_cd"]) - dt)
		if float(unit["suppress_timer"]) > 0.0:
			unit["suppress_timer"] = maxf(0.0, float(unit["suppress_timer"]) - dt)
			if float(unit["suppress_timer"]) <= 0.0:
				CFWorldOrders._clear_area_fire(w, unit_id)
				unit["suppress_target"] = Vector2.INF
		if bool(unit["resupplying"]):
			var sp: Dictionary = CFWorldOrders.supply_point_for_team(w, int(unit["team"]))
			if sp.is_empty() or int(sp["pool"]) <= 0 or not w.unit_is_alive(unit_id):
				unit["resupplying"] = false
			elif w.unit_effective_centroid(unit_id).distance_to(sp["pos"]) <= 74.0:
				unit["resupplying"] = false

static func issue_fire_order(w: SimWorld, unit_id: int, target_pos: Vector2) -> bool:
	if unit_id < 0 or unit_id >= w.units.size():
		return false
	var unit: Dictionary = w.units[unit_id]
	if unit["kind"] != "tank":
		return false
	var v: CFVehicle = w.vehicle_by_id(int(unit.get("vehicle_id", -1)))
	if v == null or not v.alive:
		return false
	v.manual_fire_target = w.clamp_world(target_pos, 8.0)
	v.manual_fire_active = true
	return true

static func _nearest_spotted_enemy_pos(w: SimWorld, team: int, origin: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_d: float = 1.0e20
	for uid in range(w.units.size()):
		var u: Dictionary = w.units[uid]
		if int(u["team"]) == team:
			continue
		if not w.unit_is_spotted_by(team, uid):
			continue
		var p: Vector2 = w.unit_center_pos(uid)
		var d: float = origin.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best


## Open the order gate for this tick. The budget is per tick and per world, so
## four squads ordered on one tick share the same six searches between them.
static func _open_gate(w: SimWorld) -> void:
	# The cell budget stays off at the ARMY tier for the same reason the search
	# cap does: the ARMY spike is not search driven (a census read on 60a9ad1 at
	# 384 a side found the budget spent under 30k cells on its worst tick and
	# the tick unchanged), and holding men back there changes the battle
	# outcome. It holds at every tier below ARMY, where the spike is searches.
	if w.battle_size >= CF.SIZE_ARMY:
		w.nav_inf.budget_on = false
	else:
		if w.nav_inf.budget_tick != w.time:
			w.nav_inf.budget_tick = w.time
			w.nav_inf.cells_left = w.nav_inf.cell_budget
			w.nav_inf.cells_spent = 0
		w.nav_inf.budget_on = true
	# At the ARMY tier one order phase starts far more searches than a tick cap
	# can take, the 1.1 s spike there is not search driven, and holding men back
	# changes the battle outcome, so the cap stays off at that tier.
	if w.battle_size >= CF.SIZE_ARMY:
		w.nav_inf.gate_on = false
		return
	if w.nav_inf.tick_search_time != w.time:
		w.nav_inf.tick_search_time = w.time
		w.nav_inf.tick_search_left = ORDER_SEARCH_CAP
	w.nav_inf.gate_on = true

## Hold one man back for a later tick. He keeps his target and his spot, and no
## route at all until he is served, so he never walks a half route.
static func _pend_man(w: SimWorld, unit_id: int, s: CFSoldier, dest: Vector2, sp: Dictionary, shared_path: PackedVector2Array, shared_ok: bool, shared_start: Vector2, cen: Vector2, retry_tick: int = 0) -> void:
	if w._pending_man_orders.size() >= PENDING_MAN_CAP:
		return
	w._pending_man_orders.append({
		"unit": unit_id, "man": s.id, "dest": dest, "spot": sp,
		"shared": shared_path, "shared_ok": shared_ok, "shared_start": shared_start,
		"cen": cen, "retry_tick": retry_tick,
	})

## A new order for this squad makes every waiting man of it out of date.
static func _drop_pending_for_unit(w: SimWorld, unit_id: int) -> void:
	if w._pending_man_orders.is_empty():
		return
	var kept: Array = []
	for e in w._pending_man_orders:
		if int(e["unit"]) != unit_id:
			kept.append(e)
	w._pending_man_orders = kept

## Serve men still waiting for a route, worst first: the man furthest from his
## spot goes first, because his route is the one that would cost the most to
## search. Runs every tick and stops when the tick cap is used up.
static func serve_pending_man_orders(w: SimWorld) -> void:
	if w._pending_man_orders.is_empty() or w.nav_inf == null:
		return
	w._pending_man_orders.sort_custom(func(a, b):
		var sa: CFSoldier = w.soldiers[int(a["man"])] if int(a["man"]) < w.soldiers.size() else null
		var sb: CFSoldier = w.soldiers[int(b["man"])] if int(b["man"]) < w.soldiers.size() else null
		if sa == null or sb == null:
			return false
		return sa.pos.distance_to(a["dest"]) > sb.pos.distance_to(b["dest"]))
	_open_gate(w)
	var still: Array = []
	# The first man served on this tick is always served, so a full budget from
	# another order cannot leave every waiting man of a squad waiting again.
	var first_served: bool = false
	for e in w._pending_man_orders:
		if int(e.get("retry_tick", 0)) > w.tick:
			still.append(e)
			continue
		if w.nav_inf.gate_on and w.nav_inf.tick_search_left <= 0:
			still.append(e)
			continue
		if w.nav_inf.cells_left <= 0 and first_served:
			still.append(e)
			continue
		var mid: int = int(e["man"])
		if mid < 0 or mid >= w.soldiers.size():
			continue
		var s: CFSoldier = w.soldiers[mid]
		var uid: int = int(e["unit"])
		if not s.is_effective() or uid < 0 or uid >= w.units.size() or not w.unit_is_alive(uid):
			continue
		if not s.has_move_target or s.move_target.distance_to(e["dest"]) > 0.5:
			continue
		w.nav_inf.serve_always = not first_served
		var gate_before_e: int = w.nav_inf.gate_refused
		var cells_before_e: int = w.nav_inf.cells_refused
		var ok: bool = _route_man(w, s, e["dest"], e["spot"], e["shared"], bool(e["shared_ok"]), e["shared_start"], e["cen"])
		w.nav_inf.serve_always = false
		if ok:
			first_served = true
		if not ok:
			s.path = PackedVector2Array()
			s.path_index = 0
			s.moving = false
			if gate_before_e == w.nav_inf.gate_refused and cells_before_e == w.nav_inf.cells_refused:
				e["retry_tick"] = w.tick + PENDING_RETRY_TICKS
			else:
				e["retry_tick"] = w.tick
			still.append(e)
	w.nav_inf.gate_on = false
	w.nav_inf.budget_on = false
	w._pending_man_orders = still
