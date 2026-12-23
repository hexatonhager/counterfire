class_name CFWorldSpecial
extends RefCounted
## The special squads on the field: the suicide bomber's walk to his target and
## the heavy blast at his feet, one area of sim_world.gd moved here by C3 step 4
## with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same, main.gd
## included. The bomber's own fields stay on the soldier. Walk order, blast
## numbers and the world's own random number generator do not move.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

## A bomber walks to the last path node and stops about half a step short of
## it, so his picked spot counts as reached inside this many px.
const BOMBER_SPOT_REACH_M: float = 40.0

## Walk every live bomber to his target and blow him up on contact.
static func _update_bombers(w: SimWorld, dt: float) -> void:
	for s in w.soldiers:
		if not s.alive or not s.is_bomber or not s.bomber_armed or not s.is_effective():
			continue
		# A player bomber waits where he started until the player picks the
		# spot he will blow up. No pick, no walk, no order.
		if CFBomberTarget.REQUIRES_PICK and s.team == w.player_side and not s.bomber_has_order:
			s.moving = false
			s.has_move_target = false
			s.path = PackedVector2Array()
			continue
		# Contact with any enemy squad or building ends the walk.
		if w._bomber_in_contact(s):
			w._detonate_bomber(s)
			continue
		s.bomber_retarget -= dt
		if s.bomber_retarget <= 0.0 or s.path.is_empty():
			s.bomber_retarget = CFSpecialSquads.BOMBER_RETARGET_S
			var target: Vector2 = w._bomber_target(s)
			s.bomber_target = target
			s.move_target = target
			s.has_move_target = true
			s.path = w.nav_inf.find_path(s.pos, target)
			if s.path.is_empty():
				s.path = PackedVector2Array([target])
			s.path_index = 0
		s.moving = true

## The player picked spot wins over the AI pick.
static func _bomber_target(w: SimWorld, s: CFSoldier) -> Vector2:
	if s.bomber_has_order:
		return s.bomber_order
	return w._ai_bomber_target(s)

## Where the AI bomber walks to: an enemy cell, picked with the same rules the
## player has, so the charge goes off on a cell centre and never through a wall.
static func _ai_bomber_target(w: SimWorld, s: CFSoldier) -> Vector2:
	var friends: Array = []
	for t in w.soldiers:
		if t == s or not t.is_effective() or t.team != s.team:
			continue
		friends.append(t.pos)
	var bomber_pos: Vector2 = s.pos
	var pick: Dictionary = CFBomberAiPick.choose(bomber_pos, w._bomber_candidates(s),
		Vector2(w.world_w, w.world_h),
		func(cell: Vector2) -> bool: return w._bomber_cell_reachable(bomber_pos, cell),
		friends, CFSpecialSquads.BOMBER_BLAST_RADIUS_PX)
	w.bomber_ai_pick = pick
	return pick.get("cell", Vector2.ZERO)

## True when a walk from the bomber to this cell exists and ends on the cell.
static func _bomber_cell_reachable(w: SimWorld, from: Vector2, cell: Vector2) -> bool:
	var path: PackedVector2Array = w.nav_inf.find_path(from, cell)
	if path.is_empty():
		return false
	return path[path.size() - 1].distance_to(cell) <= BOMBER_SPOT_REACH_M

## Every enemy point the AI bomber may pick: squad centres, vehicles, buildings.
static func _bomber_candidates(w: SimWorld, s: CFSoldier) -> Array:
	var enemy_team: int = CF.Team.INS if s.team == CF.Team.US else CF.Team.US
	var out: Array = []
	for uid in w.team_squad_ids(enemy_team):
		out.append(w.unit_center_pos(int(uid)))
	for v in w.vehicles:
		if not v.alive or v.team == s.team:
			continue
		out.append(v.pos)
	for b in w.buildings:
		if b.state >= CF.BuildingState.RUINED:
			continue
		out.append((b.rect as Rect2).get_center())
	return out

## Nearest enemy squad centre or enemy vehicle, else the nearest standing building.
## Kept as the plain distance rule, for reads that do not run a path search.
static func _nearest_bomber_target(w: SimWorld, s: CFSoldier) -> Vector2:
	var enemy_team: int = CF.Team.INS if s.team == CF.Team.US else CF.Team.US
	var best: Vector2 = Vector2.ZERO
	var best_d: float = INF
	# Armour is a target too: a tank beside the bomber is closer than any squad.
	for v in w.vehicles:
		if not v.alive or v.team == s.team:
			continue
		var dv: float = s.pos.distance_to(v.pos)
		if dv < best_d:
			best_d = dv
			best = v.pos
	for uid in w.team_squad_ids(enemy_team):
		var cen: Vector2 = w.unit_center_pos(int(uid))
		var d: float = s.pos.distance_to(cen)
		if d < best_d:
			best_d = d
			best = cen
	if best_d < INF:
		return best
	for b in w.buildings:
		if b.state >= CF.BuildingState.RUINED:
			continue
		var bc: Vector2 = (b.rect as Rect2).get_center()
		var bd: float = s.pos.distance_to(bc)
		if bd < best_d:
			best_d = bd
			best = bc
	return best

## True when the bomber touches an enemy soldier, an enemy squad centre, or a building.
static func _bomber_in_contact(w: SimWorld, s: CFSoldier) -> bool:
	var reach: float = CFSpecialSquads.BOMBER_REACH_PX
	for t in w.soldiers:
		if not t.is_effective() or t.team == s.team:
			continue
		if s.pos.distance_to(t.pos) <= reach:
			return true
	# He stops a half step short of the last path node, so a picked cell counts
	# as reached at his body width: the charge goes off on the cell either way.
	var spot_reach: float = maxf(reach, CFSpecialSquads.BOMBER_REACH_PX)
	if s.bomber_target != Vector2.ZERO and s.pos.distance_to(s.bomber_target) <= spot_reach:
		return true
	# A charge goes off against the hull of an enemy vehicle as well.
	for v in w.vehicles:
		if not v.alive or v.team == s.team:
			continue
		if s.pos.distance_to(v.pos) <= reach + v.radius * 0.6:
			return true
	for b in w.buildings:
		if b.state >= CF.BuildingState.RUINED:
			continue
		if (b.rect as Rect2).grow(6.0).has_point(s.pos):
			return true
	return false

## True while this squad still has a live, armed bomber to send.
static func unit_bomber_ready(w: SimWorld, unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= w.units.size():
		return false
	if String(w.units[unit_id]["kind"]) != "infantry":
		return false
	for mid in w.units[unit_id]["member_ids"]:
		var s: CFSoldier = w.soldiers[int(mid)]
		if s != null and s.alive and s.is_bomber and s.bomber_armed:
			return true
	return false

## True while a player bomber has no picked target, so he stands and waits.
## Only the player side takes a pick; the AI side walks on its own.
static func unit_bomber_waiting(w: SimWorld, unit_id: int) -> bool:
	if not CFBomberTarget.REQUIRES_PICK or not CFWorldSpecial.unit_bomber_ready(w, unit_id):
		return false
	if int(w.units[unit_id]["team"]) != w.player_side:
		return false
	for mid in w.units[unit_id]["member_ids"]:
		var s: CFSoldier = w.soldiers[int(mid)]
		if s != null and s.alive and s.is_bomber and s.bomber_armed and s.bomber_has_order:
			return false
	return true

## The spot a player bomber walks to. The pick is clamped inside the map, and
## the bomber drops the path he had so he turns at once.
static func order_bomber_target(w: SimWorld, unit_id: int, target_pos: Vector2) -> Dictionary:
	if not CFWorldSpecial.unit_bomber_ready(w, unit_id):
		return {"ok": false, "reason": "NO BOMBER IN THIS SQUAD", "pos": Vector2.ZERO}
	var pos: Vector2 = w.clamp_world(target_pos, 12.0)
	for mid in w.units[unit_id]["member_ids"]:
		var s: CFSoldier = w.soldiers[int(mid)]
		if s == null or not s.alive or not s.is_bomber or not s.bomber_armed:
			continue
		s.bomber_order = pos
		s.bomber_has_order = true
		s.bomber_target = pos
		s.bomber_retarget = 0.0
		s.path = PackedVector2Array()
		s.path_index = 0
	return {"ok": true, "reason": "", "pos": pos}

## Heavy blast at the bomber's feet. He dies in it; both sides take damage.
static func _detonate_bomber(w: SimWorld, s: CFSoldier) -> void:
	s.bomber_armed = false
	s.moving = false
	s.has_move_target = false
	s.path = PackedVector2Array()
	var blast_pos: Vector2 = s.pos
	var team: int = s.team
	w._support_blast(blast_pos, team, "bomber", CFSpecialSquads.BOMBER_BLAST_RADIUS_PX, CFSpecialSquads.BOMBER_BLAST_DAMAGE)
	if s.alive:
		w.apply_damage_to_soldier(s, 999.0, -1, -1, -1, "blast")
	w._emit_event({"type": "bomber_detonation", "team": team, "pos": blast_pos, "unit": s.unit_id})
