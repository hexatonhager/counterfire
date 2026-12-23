class_name CFCivilians
extends RefCounted
## Civilians on the map for chosen missions. They are not soldiers and belong to
## no side. Any fire from either side can kill them: a bullet that passes close
## kills, and any heavy blast kills in its radius. The mission tracks the dead
## and fails when the count goes past the mission limit.

const COUNT: int = 0
const RADIUS: float = 5.5
const WANDER_SPEED: float = 20.0
const WANDER_RADIUS: float = 52.0
const WANDER_MIN_S: float = 2.2
const WANDER_MAX_S: float = 5.0
## A bullet whose path passes this close to a civilian kills them.
const BULLET_KILL_M: float = 11.0
const BODY_SPACING: float = 46.0

## Every mission entry may set "civilians" (how many) and "civilian_limit"
## (how many may die before the mission fails). Missing or 0 means no civilians.
static func mission_count(mission_id: String) -> int:
	var m: Dictionary = CFMissions.get_mission(mission_id)
	return int(m.get("civilians", 0))

static func mission_limit(mission_id: String) -> int:
	var m: Dictionary = CFMissions.get_mission(mission_id)
	if int(m.get("civilians", 0)) <= 0:
		return 0
	return int(m.get("civilian_limit", 0))

static func has_civilians(mission_id: String) -> bool:
	return mission_count(mission_id) > 0

## Spawn points go around the buildings of the map, clear of walls.
static func spawn_points(map_id: String, count: int, buildings: Array, clamp_fn: Callable) -> Array:
	var out: Array = []
	if buildings.is_empty() or count <= 0:
		return out
	for i in range(count):
		var b: CFBuilding = buildings[i % buildings.size()]
		var r: Rect2 = b.rect
		var side: int = (i / buildings.size()) % 4
		var off: float = BODY_SPACING + float((i / (buildings.size() * 4))) * 18.0
		var p: Vector2 = r.get_center()
		match side:
			0:
				p = Vector2(r.get_center().x, r.position.y - off)
			1:
				p = Vector2(r.end.x + off, r.get_center().y)
			2:
				p = Vector2(r.get_center().x, r.end.y + off)
			_:
				p = Vector2(r.position.x - off, r.get_center().y)
		out.append(clamp_fn.call(p, 20.0))
	return out

## True when some part of the bullet path this tick passes close to the civilian.
static func bullet_passes(civ_pos: Vector2, from: Vector2, to: Vector2) -> bool:
	var seg: Vector2 = to - from
	var len2: float = seg.length_squared()
	if len2 < 0.0001:
		return civ_pos.distance_to(to) <= BULLET_KILL_M
	var t: float = clampf((civ_pos - from).dot(seg) / len2, 0.0, 1.0)
	var closest: Vector2 = from + seg * t
	return civ_pos.distance_to(closest) <= BULLET_KILL_M

static func fail_text(dead: int, limit: int) -> String:
	return "%s  ·  %d OF %d  ·  MISSION FAILED" % [CFCivFail.REASON, dead, limit]
