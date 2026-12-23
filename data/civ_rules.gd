class_name CFCivRules
extends RefCounted
## Rules for the civilians of a mission: where they come from, what they do and
## what counts against the mission limit.
##
## Spawning: every map has civilian zones. A zone is a named open area of the
## map, given here as a fraction of the map size so it fits every map scale.
## Civilians stand in small groups inside a zone, near its buildings: men,
## women and elders, all unarmed. A spawn point never lands inside a building
## or a solid cover.
##
## Acting: a civilian is idle, fleeing or hands up.
##   idle      walks slowly around the spot where they started
##   flee      runs away from the nearest gunfire or blast within
##             FLEE_RANGE_PX of the last GUNFIRE_MEMORY_S seconds
##   hands up  stands still with both arms up when a soldier of either side is
##             within HANDS_UP_PX
## A civilian never stands in a doorway or blocks a lane: every step that would
## put them within DOOR_CLEAR_PX of a door opening is turned aside.
##
## Counting: a civilian killed by a player squad and a civilian killed by enemy
## fire both count one against the mission limit. Bullets, indirect fire and
## blasts all count the same. No civilian kills at all means CIVILIANS SAFE.

const IDLE: String = "idle"
const FLEE: String = "flee"
const HANDS_UP: String = "hands_up"

const KIND_MAN: String = "man"
const KIND_WOMAN: String = "woman"
const KIND_ELDER: String = "elder"
const KINDS: Array[String] = [KIND_MAN, KIND_WOMAN, KIND_ELDER]

## A gunshot or blast this close makes the civilian run.
const FLEE_RANGE_PX: float = 120.0
## A soldier of either side this close makes the civilian stand with hands up.
const HANDS_UP_PX: float = 40.0
## How long a shot or blast stays in a civilian's mind.
const GUNFIRE_MEMORY_S: float = 3.0
## How many gunfire points the sim remembers at once.
const GUNFIRE_MAX: int = 48

const FLEE_SPEED: float = 58.0
const IDLE_SPEED: float = 20.0
const WANDER_RADIUS: float = 52.0
const WANDER_MIN_S: float = 2.2
const WANDER_MAX_S: float = 5.0
## A step that lands this close to a door opening is turned aside.
const DOOR_CLEAR_PX: float = 26.0
## How far apart two civilians of one group stand.
const GROUP_SPACING_PX: float = 24.0
## Grid step used to find a clear spot inside a zone.
const SCAN_STEP_PX: float = 8.0

## Civilian zones as fractions of the map size: x from, y from, x to, y to.
## The Test map carries the market lane, the bakery corner and the well square.
const ZONE_FRACTIONS: Dictionary = {
	"test": [
		{"name": "MARKET LANE", "box": Vector4(0.08, 0.50, 0.30, 0.82)},
		{"name": "BAKERY CORNER", "box": Vector4(0.52, 0.06, 0.74, 0.30)},
		{"name": "WELL SQUARE", "box": Vector4(0.42, 0.44, 0.62, 0.66)},
	],
	"district": [
		{"name": "MAIN ROAD", "box": Vector4(0.40, 0.10, 0.60, 0.60)},
		{"name": "CLINIC YARD", "box": Vector4(0.10, 0.60, 0.34, 0.86)},
		{"name": "MARKET LANES", "box": Vector4(0.66, 0.58, 0.90, 0.86)},
	],
	"valley": [
		{"name": "WEST HAMLET", "box": Vector4(0.08, 0.20, 0.32, 0.50)},
		{"name": "RIDGE ROAD", "box": Vector4(0.42, 0.42, 0.62, 0.68)},
		{"name": "EAST HAMLET", "box": Vector4(0.68, 0.52, 0.92, 0.82)},
	],
	"citadel": [
		{"name": "OLD SOUQ", "box": Vector4(0.30, 0.30, 0.50, 0.50)},
		{"name": "MOSQUE YARD", "box": Vector4(0.58, 0.18, 0.78, 0.40)},
		{"name": "HOUSE LANES", "box": Vector4(0.44, 0.62, 0.66, 0.84)},
	],
	"grand": [
		{"name": "NORTH MARKET", "box": Vector4(0.20, 0.18, 0.32, 0.30)},
		{"name": "SOUTH COURTYARD", "box": Vector4(0.58, 0.62, 0.72, 0.76)},
		{"name": "WEST STREET", "box": Vector4(0.34, 0.44, 0.46, 0.56)},
	],
}

## The zones of a map as world rects, in map pixels.
static func zones(map_id: String) -> Array:
	var out: Array = []
	var m: Dictionary = CFMaps.get_map(map_id)
	var w: float = float(m.get("width", 1280))
	var h: float = float(m.get("height", 720))
	var rows: Array = ZONE_FRACTIONS.get(map_id, ZONE_FRACTIONS["test"])
	for row in rows:
		var box: Vector4 = row["box"]
		var r: Rect2 = Rect2(box.x * w, box.y * h, (box.z - box.x) * w, (box.w - box.y) * h)
		out.append({"name": String(row["name"]), "rect": r})
	if out.is_empty():
		out.append({"name": "STREETS", "rect": Rect2(w * 0.2, h * 0.2, w * 0.6, h * 0.6)})
	return out

static func zone_rect(map_id: String, index: int) -> Rect2:
	var zs: Array = zones(map_id)
	if zs.is_empty():
		return Rect2()
	return zs[clampi(index, 0, zs.size() - 1)]["rect"]

## The kind of the civilian at this place in a group: men, women and elders in
## turn, so every group carries all three.
static func kind_for(index: int) -> String:
	return KINDS[posmod(index, KINDS.size())]

## One clear spot inside a zone: scan the zone on a grid and take the first
## point the map calls free. The scan starts a little way inside the zone so a
## group never stands on its own edge, and it walks the zone in a fixed order so
## a seed always gives the same spots.
static func clear_point(zone: Rect2, blocked: Callable, clamp_fn: Callable, skip: int = 0) -> Vector2:
	if zone.size.x <= 0.0 or zone.size.y <= 0.0:
		return clamp_fn.call(zone.get_center(), 20.0)
	var inner: Rect2 = zone.grow(-18.0)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		inner = zone
	var cols: int = maxi(1, int(inner.size.x / SCAN_STEP_PX))
	var rows: int = maxi(1, int(inner.size.y / SCAN_STEP_PX))
	var found: int = 0
	for cy in range(rows):
		for cx in range(cols):
			var p: Vector2 = Vector2(inner.position.x + (float(cx) + 0.5) * inner.size.x / float(cols), inner.position.y + (float(cy) + 0.5) * inner.size.y / float(rows))
			if bool(blocked.call(p)):
				continue
			if found < skip:
				found += 1
				continue
			return clamp_fn.call(p, 20.0)
	return clamp_fn.call(inner.get_center(), 20.0)

## The spawn list for a mission: each entry carries the spot, the kind and the
## zone name. Civilians come in groups, so one clear anchor is found per group
## and the group stands around it at GROUP_SPACING_PX.
static func spawn_list(map_id: String, count: int, blocked: Callable, clamp_fn: Callable) -> Array:
	var out: Array = []
	if count <= 0:
		return out
	var zs: Array = zones(map_id)
	# Groups are two or three people, so a group never looks like a crowd.
	var groups: int = maxi(1, int(ceil(float(count) / 3.0)))
	var made: int = 0
	for g in range(groups):
		if made >= count:
			break
		var zone: Dictionary = zs[g % zs.size()]
		var anchor: Vector2 = clear_point(zone["rect"], blocked, clamp_fn, g / zs.size() * 3)
		var in_group: int = mini(3, count - made)
		for k in range(in_group):
			var off: Vector2 = Vector2.ZERO
			if k > 0:
				var ang: float = TAU * float(k) / float(in_group)
				off = Vector2.from_angle(ang) * GROUP_SPACING_PX
			var p: Vector2 = clamp_fn.call(anchor + off, 20.0)
			if bool(blocked.call(p)):
				p = anchor
			out.append({"pos": p, "kind": kind_for(made), "zone": String(zone["name"])})
			made += 1
	return out

# ---------------------------------------------------------------------------
# What a civilian does
# ---------------------------------------------------------------------------

## The nearest gunfire or blast still in mind, or Vector2.INF when none is.
static func nearest_threat(pos: Vector2, gunfire: Array, now: float) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_d: float = INF
	for row in gunfire:
		var gp: Vector2 = row["pos"]
		var gt: float = float(row["time"])
		if now - gt > GUNFIRE_MEMORY_S or now - gt < -GUNFIRE_MEMORY_S:
			continue
		var d: float = pos.distance_to(gp)
		if d <= FLEE_RANGE_PX and d < best_d:
			best_d = d
			best = gp
	return best

## True when a soldier of either side stands within HANDS_UP_PX.
static func soldier_near(pos: Vector2, soldier_positions: Array) -> bool:
	for sp in soldier_positions:
		if pos.distance_to(sp as Vector2) <= HANDS_UP_PX:
			return true
	return false

## Hands up beats fleeing: a soldier right there stops the civilian dead.
static func state_for(pos: Vector2, gunfire: Array, now: float, soldier_positions: Array) -> String:
	if soldier_near(pos, soldier_positions):
		return HANDS_UP
	var threat: Vector2 = nearest_threat(pos, gunfire, now)
	if threat != Vector2.INF:
		return FLEE
	return IDLE

## The way away from a threat, as a unit vector.
static func flee_dir(pos: Vector2, threat: Vector2) -> Vector2:
	if threat == Vector2.INF:
		return Vector2.ZERO
	var away: Vector2 = pos - threat
	if away.length() < 0.001:
		# Standing on the blast: any way out will do, and it stays stable.
		return Vector2.RIGHT
	return away.normalized()

# ---------------------------------------------------------------------------
# Doorways and lanes
# ---------------------------------------------------------------------------

## True when this spot stands in a door opening.
static func in_doorway(pos: Vector2, doors: Array, clear_px: float = DOOR_CLEAR_PX) -> bool:
	for d in doors:
		var dp: Vector2 = d["pos"] if d is Dictionary else d as Vector2
		if dp.distance_to(pos) <= clear_px:
			return true
	return false

## True when a step from one spot to another would put the civilian in a
## doorway. A step that starts already in one is allowed out.
static func step_blocks_door(from: Vector2, to: Vector2, doors: Array) -> bool:
	if not in_doorway(to, doors):
		return false
	return not in_doorway(from, doors)

## The step to take: the one asked for when it keeps clear of every doorway,
## else a turned one, else no step at all.
static func safe_step(from: Vector2, want: Vector2, doors: Array) -> Vector2:
	if not step_blocks_door(from, want, doors):
		return want
	var dir: Vector2 = want - from
	if dir.length() < 0.001:
		return from
	dir = dir.normalized()
	for deg in [50.0, -50.0, 90.0, -90.0, 130.0, -130.0]:
		var alt: Vector2 = from + dir.rotated(deg_to_rad(deg)) * want.distance_to(from)
		if not step_blocks_door(from, alt, doors):
			return alt
	return from

# ---------------------------------------------------------------------------
# Words
# ---------------------------------------------------------------------------

## The mission-limit line the HUD carries: dead against the allowed limit.
static func lost_label(dead: int, limit: int) -> String:
	return "CIVILIANS LOST %d OF %d" % [maxi(0, dead), maxi(0, limit)]

## The result line of a finished mission with civilians.
static func result_line(total: int, dead: int, limit: int) -> String:
	if total <= 0:
		return ""
	if dead <= 0:
		return "CIVILIANS SAFE"
	if limit > 0 and dead > limit:
		return "TOO MANY CIVILIANS LOST  ·  %d OF %d" % [dead, limit]
	return lost_label(dead, limit)
