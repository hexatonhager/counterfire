class_name CFDeployPhase
extends RefCounted
## Placement step before the Start of a skirmish or custom game. The player puts
## his units on the map before the first tick. The step is a small model so the
## rules can be tested without a screen: it reads and moves the soldiers of the
## world it is given, keeps one move back, and hands the finished plan back to
## the match setup.

const EDGE_MARGIN: float = 24.0
const MIN_SPACING_M: float = 2.0
const ENEMY_ZONE_M: float = 40.0

var world: SimWorld = null
## One saved position per soldier id, kept for the match setup.
var placed: Dictionary = {}
var undo_entry: Dictionary = {}
var undo_used: bool = false

func _init(p_world: SimWorld = null) -> void:
	world = p_world

## The Test map is 8 px/m, the big maps are 16 px/m.
static func px_per_m(w: SimWorld) -> float:
	if w == null:
		return 8.0
	return 16.0 if w.map_id != CFMaps.TEST_ID else 8.0

static func own_anchor(w: SimWorld) -> Vector2:
	if w == null:
		return Vector2.ZERO
	return w.map_us_hold() if w.player_side == CF.Team.US else w.map_ins_hold()

static func enemy_anchor(w: SimWorld) -> Vector2:
	if w == null:
		return Vector2.ZERO
	return w.map_ins_hold() if w.player_side == CF.Team.US else w.map_us_hold()

static func enemy_zone_radius(w: SimWorld) -> float:
	return ENEMY_ZONE_M * px_per_m(w)

## Where units may be placed: the player's own half of the map, less the enemy
## deployment area. The HUD draws this rectangle over the battlefield.
static func zone_rect(w: SimWorld) -> Rect2:
	if w == null:
		return Rect2()
	var half: float = float(w.world_w) * 0.5
	if w.player_side == CF.Team.US:
		return Rect2(EDGE_MARGIN, EDGE_MARGIN, half - EDGE_MARGIN, float(w.world_h) - EDGE_MARGIN * 2.0)
	return Rect2(half, EDGE_MARGIN, half - EDGE_MARGIN, float(w.world_h) - EDGE_MARGIN * 2.0)

## The player's men who can be placed, in soldier id order.
func soldiers() -> Array:
	var out: Array = []
	if world == null:
		return out
	for s in world.soldiers:
		if s.is_effective() and s.team == world.player_side:
			out.append(s)
	return out

func soldier_ids() -> Array[int]:
	var out: Array[int] = []
	for s in soldiers():
		out.append((s as CFSoldier).id)
	return out

## Rule check for one spot. Returns {"ok": bool, "reason": String}.
func check(pos: Vector2, ignore_sid: int = -1) -> Dictionary:
	if world == null:
		return {"ok": false, "reason": "NO MAP"}
	if pos.distance_to(enemy_anchor(world)) <= enemy_zone_radius(world):
		return {"ok": false, "reason": "ENEMY GROUND"}
	if not zone_rect(world).has_point(pos):
		return {"ok": false, "reason": "OUT OF AREA"}
	if world.nav_inf.is_blocked_point(pos):
		return {"ok": false, "reason": "BLOCKED"}
	var spacing: float = MIN_SPACING_M * px_per_m(world)
	for s in soldiers():
		var man: CFSoldier = s
		if man.id == ignore_sid:
			continue
		if man.pos.distance_to(pos) < spacing:
			return {"ok": false, "reason": "TOO CLOSE"}
	return {"ok": true, "reason": ""}

func can_place(pos: Vector2, ignore_sid: int = -1) -> bool:
	return bool(check(pos, ignore_sid)["ok"])

## Move one unit to a spot. Returns "" or the reason the spot was refused.
func place(sid: int, pos: Vector2) -> String:
	if world == null or sid < 0 or sid >= world.soldiers.size():
		return "NO MAN"
	var s: CFSoldier = world.soldiers[sid]
	if s.team != world.player_side or not s.is_effective():
		return "NOT YOUR MAN"
	var res: Dictionary = check(pos, sid)
	if not bool(res["ok"]):
		return String(res["reason"])
	if not undo_used:
		undo_entry = {"sid": sid, "pos": s.pos}
	s.pos = pos
	s.has_move_target = false
	s.moving = false
	s.path = PackedVector2Array()
	s.path_index = 0
	s.stuck_time = 0.0
	s.assigned_spot = -1
	s.in_cover = false
	placed[sid] = pos
	return ""

## One move back before the start. Returns true when the step was undone.
func undo() -> bool:
	if undo_used or undo_entry.is_empty() or world == null:
		return false
	var sid: int = int(undo_entry["sid"])
	if sid < 0 or sid >= world.soldiers.size():
		return false
	var s: CFSoldier = world.soldiers[sid]
	s.pos = undo_entry["pos"]
	s.has_move_target = false
	s.moving = false
	s.path = PackedVector2Array()
	s.path_index = 0
	placed.erase(sid)
	undo_used = true
	return true

## Ready to start: the plan belongs to the match setup from here.
func plan() -> Array:
	var out: Array = []
	var ids: Array = placed.keys()
	ids.sort()
	for sid in ids:
		var p: Vector2 = placed[sid]
		out.append([int(sid), p.x, p.y])
	return out

## Put the men of a saved plan back on the map.
func apply_plan(saved: Array) -> int:
	var n: int = 0
	for entry in saved:
		if not (entry is Array) or (entry as Array).size() < 3:
			continue
		var sid: int = int((entry as Array)[0])
		var p: Vector2 = Vector2(float((entry as Array)[1]), float((entry as Array)[2]))
		if world == null or sid < 0 or sid >= world.soldiers.size():
			continue
		var s: CFSoldier = world.soldiers[sid]
		if s.team != world.player_side:
			continue
		s.pos = p
		placed[sid] = p
		n += 1
	return n

## Does a soldier stand on a spot the player chose at spawn?
func is_placed(sid: int) -> bool:
	return placed.has(sid)
