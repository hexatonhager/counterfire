class_name CFDefenseDeploy
extends RefCounted
## Defense mode placement rules for the player's defenders.
## A defender may be put on the player's own half of the map, on ground a man
## can stand on, clear of the enemy deployment area and clear of the other men.
## The same rules feed the placement preview and the sim, so both agree.

const EDGE_MARGIN: float = 24.0
const MIN_SPACING_M: float = 2.0
const ENEMY_ZONE_M: float = 40.0

## The Test map is 8 px/m, the big maps are 16 px/m.
static func px_per_m(world: SimWorld) -> float:
	if world == null:
		return 8.0
	return 16.0 if world.map_id != CFMaps.TEST_ID else 8.0

static func own_anchor(world: SimWorld) -> Vector2:
	if world == null:
		return Vector2.ZERO
	return world.map_us_hold() if world.player_side == CF.Team.US else world.map_ins_hold()

static func enemy_anchor(world: SimWorld) -> Vector2:
	if world == null:
		return Vector2.ZERO
	return world.map_ins_hold() if world.player_side == CF.Team.US else world.map_us_hold()

## The ground the player may deploy on: his own half, less the enemy area.
static func zone_rect(world: SimWorld) -> Rect2:
	if world == null:
		return Rect2()
	var half: float = float(world.world_w) * 0.5
	if world.player_side == CF.Team.US:
		return Rect2(EDGE_MARGIN, EDGE_MARGIN, half - EDGE_MARGIN, float(world.world_h) - EDGE_MARGIN * 2.0)
	return Rect2(half, EDGE_MARGIN, half - EDGE_MARGIN, float(world.world_h) - EDGE_MARGIN * 2.0)

static func enemy_zone_radius(world: SimWorld) -> float:
	return ENEMY_ZONE_M * px_per_m(world)

## How many men of the player's side may be placed.
static func defender_count(world: SimWorld) -> int:
	if world == null:
		return 0
	var n: int = 0
	for s in world.soldiers:
		if s.is_effective() and s.team == world.player_side:
			n += 1
	return n

## One rule check. Returns {"ok": bool, "reason": String}. Reason is a short
## player-facing line: "ENEMY GROUND", "BLOCKED", "TOO CLOSE", "OUT OF AREA".
static func check(world: SimWorld, pos: Vector2, others: Array = [], ignore_id: int = -1) -> Dictionary:
	if world == null:
		return {"ok": false, "reason": "NO MAP"}
	if pos.distance_to(enemy_anchor(world)) <= enemy_zone_radius(world):
		return {"ok": false, "reason": "ENEMY GROUND"}
	var zone: Rect2 = zone_rect(world)
	if not zone.has_point(pos):
		return {"ok": false, "reason": "OUT OF AREA"}
	if world.nav_inf.is_blocked_point(pos):
		return {"ok": false, "reason": "BLOCKED"}
	var spacing: float = MIN_SPACING_M * px_per_m(world)
	for o in others:
		var s: CFSoldier = o
		if s == null or s.id == ignore_id:
			continue
		if s.pos.distance_to(pos) < spacing:
			return {"ok": false, "reason": "TOO CLOSE"}
	return {"ok": true, "reason": ""}

static func can_place(world: SimWorld, pos: Vector2, others: Array = [], ignore_id: int = -1) -> bool:
	return bool(check(world, pos, others, ignore_id)["ok"])
