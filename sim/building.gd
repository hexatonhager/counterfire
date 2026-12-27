class_name CFBuilding
extends RefCounted
## Phase 2 building: a footprint of rooms, doors, windows, stairs and large objects.
## Every wall, floor, roof, window and object is a part with a material and hit points.
## Heavy hits lower structural integrity, breach the wall at the impact point and add
## local holes, broken glass and collapse traps. Fires and occupancy live here too.

## Bumped the moment any part's breached flag flips or a building changes state.
## A wall that comes down changes what can be seen through it, and grand keeps one
## static block index that filters breaches per query, so a sight answer cached
## before the wall fell would otherwise outlive the wall. The sight cache key
## carries this counter, so that stale answer can never be served.
static var sight_rev: int = 0

const WALL_N: int = 0
const WALL_E: int = 1
const WALL_S: int = 2
const WALL_W: int = 3
const FIRE_LIFE: float = 14.0
const FIRE_SPREAD_INTERVAL: float = 4.5
const FIRE_MAX_NODES: int = 5
const FIRE_STRUCT_DPS: float = 0.62

## Six global states, reached in order. Thresholds are structural integrity ceilings.
const T_SCARRED: float = 92.0
const T_DAMAGED: float = 78.0
const T_PARTIAL: float = 55.0
const T_RUINED: float = 24.0

const HARD_HIT_SHELL: float = 34.0
const HARD_HIT_RPG: float = 28.0
const VERY_HEAVY_DAMAGE: float = 55.0

const MATERIALS: Dictionary = {
	"brick": {"name": "BRICK", "hp": 120.0},
	"concrete": {"name": "CONCRETE", "hp": 160.0},
	"timber": {"name": "TIMBER", "hp": 70.0},
	"plaster": {"name": "PLASTER", "hp": 55.0},
	"corrugated": {"name": "CORRUGATED METAL", "hp": 65.0},
	"glass": {"name": "GLASS", "hp": 24.0}
}

## Local damage per bullet hit on a wall part. Sustained MG fire chews thin walls.
const SMALL_PART_DMG: Dictionary = {"rifle": 1.0, "smg": 0.6, "dmr": 1.3, "lmg": 2.2, "coax": 2.0, "launcher": 0.0}
const SMALL_STRUCT_DMG: Dictionary = {"rifle": 0.10, "smg": 0.06, "dmr": 0.14, "lmg": 0.30, "coax": 0.26, "launcher": 0.0}
const THIN_MULT: Dictionary = {"timber": 1.6, "plaster": 1.6, "corrugated": 1.3, "brick": 1.0, "concrete": 0.55, "glass": 1.5}

var rect: Rect2
var house_id: String = "house_01"
var plan_id: String = "standard"
var display_name: String = "AL-SALAM BAKERY"
var short_name: String = "BAKERY"
var state: int = CF.BuildingState.INTACT
var max_integrity: float = 100.0
var integrity: float = 100.0
var initial_integrity: float = 100.0
var serial: int = 0
var state_serial: int = 0
var wall_serial: int = 0
# One movement_blockers list per key: wall_serial * 8 + state.
var _blockers_key: int = -1
var _blockers_cache: Array = []
var last_hit_pos: Vector2 = Vector2.ZERO
var heavy_hits: int = 0
var part_hits: int = 0
var collapse_count: int = 0
var fire_starts: int = 0
var ground_cleared: bool = false
var core_hit_count: int = 0

var rooms: Array = []            # 5 ground rooms (0..4) + 5 upper rooms (5..9)
var parts: Array = []            # every wall/window/core/floor/roof/stairs part
var doors: Array = []            # passable door openings
var windows: Array = []          # glass parts (transparent LOS/bullets, block movement)
var objects: Array = []          # large furniture objects
var stairs: Dictionary = {}      # kind "stairs" part, floor 0
var core: Dictionary = {}        # load-bearing core part
var breaches: Array = []         # [{wall, pos, half_width, part_id, inner, rect}]
var scars: Array = []
var roof_holes: Array = []       # [{pos, radius}]
var broken_windows: int = 0
var destroyed_objects: int = 0
var fires: Array = []            # [{id, pos, room, floor, life, max_life, spread_timer, age}]
var burned_rooms: Dictionary = {}  # ground room ids that already caught fire
var occupants_floor: Array = [0, 0]
var occupied_rooms: Dictionary = {}
var reveal_serial: int = 0
var _blockers: Array[Rect2] = []
var _dirty: bool = true
var _next_part_id: int = 0
var _next_object_id: int = 0

func _init(p_rect: Rect2, p_house_id: String = "house_01", p_name: String = "AL-SALAM BAKERY", p_short: String = "BAKERY", p_plan: String = "standard") -> void:
	rect = p_rect
	house_id = p_house_id
	plan_id = p_plan
	display_name = p_name
	short_name = p_short
	_build_layout()

static func material_hp(material: String) -> float:
	if MATERIALS.has(material):
		return float(MATERIALS[material]["hp"])
	return 80.0

static func material_name(material: String) -> String:
	if MATERIALS.has(material):
		return String(MATERIALS[material]["name"])
	return material.to_upper()

# ---------------------------------------------------------------------------
# Layout: footprint -> rooms, wall segments, doors, windows, stairs, objects
# ---------------------------------------------------------------------------

func _next_part(part: Dictionary) -> Dictionary:
	part["id"] = _next_part_id
	_next_part_id += 1
	parts.append(part)
	return part

func _wall_part(kind: String, outer: bool, side: int, material: String, part_rect: Rect2, room_a: int, room_b: int, floor: int = 0, hp_mult: float = 1.0) -> Dictionary:
	var hp: float = material_hp(material) * hp_mult
	var p: Dictionary = _next_part({
		"kind": kind, "outer": outer, "wall_side": side, "material": material,
		"hp": hp, "max_hp": hp, "rect": part_rect, "room_a": room_a, "room_b": room_b,
		"floor": floor, "breached": false, "broken": false,
		"pos": part_rect.position + part_rect.size * 0.5
	})
	return p

func _split_spans(a: float, b: float, openings: Array, max_len: float = 66.0) -> Array:
	# openings: Array of [o0, o1] in the same axis coordinates. Returns solid [s0, s1] spans.
	var sorted_ops: Array = openings.duplicate()
	sorted_ops.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	var spans: Array = []
	var cur: float = a
	for op in sorted_ops:
		var o0: float = clampf(float(op[0]), a, b)
		var o1: float = clampf(float(op[1]), a, b)
		if o0 > cur + 1.0:
			spans.append([cur, o0])
		cur = maxf(cur, o1)
	if b > cur + 1.0:
		spans.append([cur, b])
	var out: Array = []
	for sp in spans:
		var s0: float = float(sp[0])
		var s1: float = float(sp[1])
		var length: float = s1 - s0
		var n: int = maxi(1, int(ceil(length / max_len)))
		for i in range(n):
			out.append([s0 + length * float(i) / float(n), s0 + length * float(i + 1) / float(n)])
	return out

func _build_layout() -> void:
	match plan_id:
		"street_row_house", "corner_shop_yard", "two_storey_block", "courtyard_house", "command_block":
			_build_layout_planned(plan_id)
			return
	_build_layout_standard()

func _build_layout_standard() -> void:
	var px: float = rect.position.x
	var py: float = rect.position.y
	var w: float = rect.size.x
	var h: float = rect.size.y
	var t: float = CF.BUILDING_WALL
	var ti: float = 8.0
	var inner_x0: float = t
	var inner_x1: float = w - t
	var inner_y0: float = t
	var inner_y1: float = h - t
	# Interior partition positions (fractions keep the plan readable on smaller houses).
	var west_x0: float = w * 0.375
	var west_x1: float = west_x0 + ti
	var east_x0: float = w * 0.575
	var east_x1: float = east_x0 + ti
	var yh: float = h * 0.46
	var yh0: float = yh - ti * 0.5
	var yh1: float = yh + ti * 0.5
	var hall_x0: float = west_x1
	var hall_x1: float = east_x0
	var hx: float = (hall_x0 + hall_x1) * 0.5
	var wc1: float = (inner_x0 + west_x0) * 0.5
	var wc2: float = (east_x1 + inner_x1) * 0.5
	var cy_top: float = (inner_y0 + yh0) * 0.5
	var cy_bot: float = (yh1 + inner_y1) * 0.5

	# Rooms: 0..4 ground floor, 5..9 upper floor.
	var room_defs: Array = [
		["West Room", "west_room", Rect2(px + inner_x0, py + inner_y0, west_x0 - inner_x0, yh0 - inner_y0)],
		["Shop Floor", "shop_floor", Rect2(px + inner_x0, py + yh1, west_x0 - inner_x0, inner_y1 - yh1)],
		["Hall", "hall", Rect2(px + hall_x0, py + inner_y0, hall_x1 - hall_x0, inner_y1 - inner_y0)],
		["Kitchen", "kitchen", Rect2(px + east_x0 + 0.0, py + inner_y0, inner_x1 - east_x0, yh0 - inner_y0)],
		["East Room", "east_room", Rect2(px + east_x0 + 0.0, py + yh1, inner_x1 - east_x0, inner_y1 - yh1)]
	]
	# Fix kitchen/east room to start at the east face of the east partition.
	var east_face: float = east_x0 + ti
	room_defs[3][2] = Rect2(px + east_face, py + inner_y0, inner_x1 - east_face, yh0 - inner_y0)
	room_defs[4][2] = Rect2(px + east_face, py + yh1, inner_x1 - east_face, inner_y1 - yh1)
	for fl in range(2):
		for i in range(room_defs.size()):
			var rd: Array = room_defs[i]
			rooms.append({"id": fl * 5 + i, "name": String(rd[0]), "key": String(rd[1]), "rect": rd[2], "floor": fl})
	# Floor parts, one per room per floor.
	for fl in range(2):
		for i in range(5):
			var rr: Rect2 = rooms[fl * 5 + i]["rect"]
			var fm: String = "concrete" if fl == 0 else "timber"
			_next_part({"kind": "floor", "outer": false, "wall_side": -1, "material": fm, "hp": 200.0 if fl == 0 else 110.0, "max_hp": 200.0 if fl == 0 else 110.0, "rect": rr, "room_a": fl * 5 + i, "room_b": fl * 5 + i, "floor": fl, "breached": false, "broken": false, "pos": rr.position + rr.size * 0.5})
	# Outer openings (local coordinates along each side).
	var door_w: float = 30.0
	var win_w: float = 30.0
	var outer_open: Dictionary = {
		WALL_N: [[wc1 - win_w * 0.5, wc1 + win_w * 0.5, "window"], [hx - door_w * 0.5, hx + door_w * 0.5, "door"], [wc2 - win_w * 0.5, wc2 + win_w * 0.5, "window"]],
		WALL_S: [[wc1 - win_w * 0.5, wc1 + win_w * 0.5, "window"], [hx - door_w * 0.5, hx + door_w * 0.5, "door"], [wc2 - win_w * 0.5, wc2 + win_w * 0.5, "window"]],
		WALL_W: [[cy_top - win_w * 0.5, cy_top + win_w * 0.5, "window"], [cy_bot - win_w * 0.5, cy_bot + win_w * 0.5, "window"]],
		WALL_E: [[cy_top - win_w * 0.5, cy_top + win_w * 0.5, "window"], [cy_bot - win_w * 0.5, cy_bot + win_w * 0.5, "window"]]
	}
	var room_for_side_pos: Dictionary = {
		WALL_N: [[wc1, 0], [hx, 2], [wc2, 3]],
		WALL_S: [[wc1, 1], [hx, 2], [wc2, 4]],
		WALL_W: [[cy_top, 0], [cy_bot, 1]],
		WALL_E: [[cy_top, 3], [cy_bot, 4]]
	}
	for side in [WALL_N, WALL_E, WALL_S, WALL_W]:
		var horiz: bool = side == WALL_N or side == WALL_S
		var span_a: float = inner_x0 if horiz else inner_y0
		var span_b: float = inner_x1 if horiz else inner_y1
		var ops: Array = outer_open[side]
		var spans: Array = _split_spans(span_a, span_b, ops, 68.0)
		var idx: int = 0
		for sp in spans:
			var s0: float = float(sp[0])
			var s1: float = float(sp[1])
			var part_rect: Rect2
			if side == WALL_N:
				part_rect = Rect2(px + s0, py, s1 - s0, t)
			elif side == WALL_S:
				part_rect = Rect2(px + s0, py + h - t, s1 - s0, t)
			elif side == WALL_W:
				part_rect = Rect2(px, py + s0, t, s1 - s0)
			else:
				part_rect = Rect2(px + w - t, py + s0, t, s1 - s0)
			var mat: String = "brick"
			if side == WALL_S:
				mat = "plaster"
			elif side == WALL_E:
				mat = "concrete" if house_id == "house_01" else "corrugated"
			elif side == WALL_W and idx == spans.size() - 1 and spans.size() > 1:
				mat = "corrugated"
			# Find the room for this wall segment from the nearest opening association.
			var room_id: int = _side_room_for(side, s0, s1, room_for_side_pos[side])
			_wall_part("wall", true, side, mat, part_rect, room_id, -1, 0, 1.0)
			idx += 1
		for op in ops:
			var o0: float = float(op[0])
			var o1: float = float(op[1])
			var kind: String = String(op[2])
			var r0: int = _side_room_for(side, o0, o1, room_for_side_pos[side])
			var orect: Rect2
			if side == WALL_N:
				orect = Rect2(px + o0, py, o1 - o0, t)
			elif side == WALL_S:
				orect = Rect2(px + o0, py + h - t, o1 - o0, t)
			elif side == WALL_W:
				orect = Rect2(px, py + o0, t, o1 - o0)
			else:
				orect = Rect2(px + w - t, py + o0, t, o1 - o0)
			if kind == "door":
				var d: Dictionary = {"id": _next_part_id, "kind": "door", "outer": true, "wall_side": side, "material": "timber", "hp": 60.0, "max_hp": 60.0, "rect": orect, "room_a": r0, "room_b": -1, "floor": 0, "breached": false, "broken": false, "pos": orect.position + orect.size * 0.5, "open": true}
				_next_part_id += 1
				parts.append(d)
				doors.append(d)
			else:
				var wpart: Dictionary = _wall_part("window", true, side, "glass", orect, r0, -1, 0, 1.0)
				windows.append(wpart)

	# Interior partitions with door openings.
	# West partition (between west rooms and hall).
	var w_doors: Array = [[cy_top - door_w * 0.5, cy_top + door_w * 0.5, "door", 0, 2], [cy_bot - door_w * 0.5, cy_bot + door_w * 0.5, "door", 1, 2]]
	var west_spans: Array = _split_spans(inner_y0, inner_y1, w_doors, 74.0)
	for sp in west_spans:
		var s0: float = float(sp[0])
		var s1: float = float(sp[1])
		var ra: int = 0 if (s0 + s1) * 0.5 < yh else 1
		_wall_part("wall", false, -1, "timber", Rect2(px + west_x0, py + s0, ti, s1 - s0), ra, 2, 0, 0.55)
	for op in w_doors:
		var orect2: Rect2 = Rect2(px + west_x0, py + float(op[0]), ti, float(op[1]) - float(op[0]))
		var d2: Dictionary = {"id": _next_part_id, "kind": "door", "outer": false, "wall_side": -1, "material": "timber", "hp": 50.0, "max_hp": 50.0, "rect": orect2, "room_a": int(op[3]), "room_b": int(op[4]), "floor": 0, "breached": false, "broken": false, "pos": orect2.position + orect2.size * 0.5, "open": true}
		_next_part_id += 1
		parts.append(d2)
		doors.append(d2)
	# East partition (between kitchen/east room and hall).
	var e_doors: Array = [[cy_top - door_w * 0.5, cy_top + door_w * 0.5, "door", 2, 3], [cy_bot - door_w * 0.5, cy_bot + door_w * 0.5, "door", 2, 4]]
	var east_spans: Array = _split_spans(inner_y0, inner_y1, e_doors, 74.0)
	for sp in east_spans:
		var s0: float = float(sp[0])
		var s1: float = float(sp[1])
		var ra: int = 3 if (s0 + s1) * 0.5 < yh else 4
		_wall_part("wall", false, -1, "timber", Rect2(px + east_face, py + s0, ti, s1 - s0), ra, 2, 0, 0.55)
	for op in e_doors:
		var orect3: Rect2 = Rect2(px + east_face, py + float(op[0]), ti, float(op[1]) - float(op[0]))
		var d3: Dictionary = {"id": _next_part_id, "kind": "door", "outer": false, "wall_side": -1, "material": "timber", "hp": 50.0, "max_hp": 50.0, "rect": orect3, "room_a": int(op[3]), "room_b": int(op[4]), "floor": 0, "breached": false, "broken": false, "pos": orect3.position + orect3.size * 0.5, "open": true}
		_next_part_id += 1
		parts.append(d3)
		doors.append(d3)
	# Horizontal west partition (west room / shop floor).
	var hw_door_x: float = (inner_x0 + west_x0) * 0.5
	var hw_ops: Array = [[hw_door_x - door_w * 0.5, hw_door_x + door_w * 0.5, "door", 0, 1]]
	for sp in _split_spans(inner_x0, west_x0, hw_ops, 70.0):
		_wall_part("wall", false, -1, "plaster", Rect2(px + float(sp[0]), py + yh0, float(sp[1]) - float(sp[0]), ti), 0, 1, 0, 0.55)
	doors.append(_make_inner_door(Rect2(px + hw_door_x - door_w * 0.5, py + yh0, door_w, ti), 0, 1))
	# Horizontal east partition (kitchen / east room).
	var he_door_x: float = (east_face + inner_x1) * 0.5
	var he_ops: Array = [[he_door_x - door_w * 0.5, he_door_x + door_w * 0.5, "door", 3, 4]]
	for sp in _split_spans(east_face, inner_x1, he_ops, 70.0):
		_wall_part("wall", false, -1, "timber", Rect2(px + float(sp[0]), py + yh0, float(sp[1]) - float(sp[0]), ti), 3, 4, 0, 0.55)
	doors.append(_make_inner_door(Rect2(px + he_door_x - door_w * 0.5, py + yh0, door_w, ti), 3, 4))

	# Stairs in the hall (ground -> upper floor).
	var stair_r: Rect2 = Rect2(px + hall_x1 - 20.0, py + inner_y0 + 4.0, 16.0, 44.0)
	stairs = _next_part({"kind": "stairs", "outer": false, "wall_side": -1, "material": "timber", "hp": 120.0, "max_hp": 120.0, "rect": stair_r, "room_a": 2, "room_b": 7, "floor": 0, "breached": false, "broken": false, "pos": stair_r.position + stair_r.size * 0.5})
	# Load-bearing concrete column at the inner-wall junction corner (clear of doorways).
	var core_r: Rect2 = Rect2(px + west_x0 - 14.0, py + yh0 - 14.0, 14.0, 14.0)
	core = _wall_part("core", false, -1, "concrete", core_r, 0, 1, 0, 1.5)
	# Roof.
	_next_part({"kind": "roof", "outer": true, "wall_side": -1, "material": "corrugated", "hp": 180.0, "max_hp": 180.0, "rect": rect.grow(-2.0), "room_a": -1, "room_b": -1, "floor": 2, "breached": false, "broken": false, "pos": rect.position + rect.size * 0.5})

	# Large objects / furniture on both floors.
	_build_objects(px, py, w, h)

func _plan_outer_openings(pid: String, w: float, h: float) -> Dictionary:
	# Each side gets [o0, o1, "door"/"window"] spans in local axis coordinates.
	var ops: Dictionary = {WALL_N: [], WALL_E: [], WALL_S: [], WALL_W: []}
	match pid:
		"street_row_house":
			ops[WALL_S] = [[w * 0.18 - 10.0, w * 0.18 + 10.0, "window"], [w * 0.5 - 15.0, w * 0.5 + 15.0, "door"], [w * 0.82 - 10.0, w * 0.82 + 10.0, "window"]]
			ops[WALL_N] = [[w * 0.18 - 10.0, w * 0.18 + 10.0, "window"], [w * 0.5 - 15.0, w * 0.5 + 15.0, "door"], [w * 0.82 - 10.0, w * 0.82 + 10.0, "window"]]
			ops[WALL_E] = [[h * 0.35 - 10.0, h * 0.35 + 10.0, "window"], [h * 0.65 - 10.0, h * 0.65 + 10.0, "window"]]
			ops[WALL_W] = [[h * 0.35 - 10.0, h * 0.35 + 10.0, "window"], [h * 0.65 - 10.0, h * 0.65 + 10.0, "window"]]
		"corner_shop_yard":
			ops[WALL_N] = [[w * 0.3 - 15.0, w * 0.3 + 15.0, "door"], [w * 0.72 - 10.0, w * 0.72 + 10.0, "window"]]
			ops[WALL_S] = [[w * 0.22 - 10.0, w * 0.22 + 10.0, "window"], [w * 0.5 - 15.0, w * 0.5 + 15.0, "door"], [w * 0.78 - 10.0, w * 0.78 + 10.0, "window"]]
			ops[WALL_E] = [[h * 0.18 - 10.0, h * 0.18 + 10.0, "window"], [h * 0.68 - 15.0, h * 0.68 + 15.0, "door"]]
			ops[WALL_W] = [[h * 0.25 - 10.0, h * 0.25 + 10.0, "window"], [h * 0.75 - 10.0, h * 0.75 + 10.0, "window"]]
		"two_storey_block":
			var hall_x: float = w * 0.48
			ops[WALL_N] = [[w * 0.17 - 10.0, w * 0.17 + 10.0, "window"], [hall_x - 15.0, hall_x + 15.0, "door"], [w * 0.81 - 10.0, w * 0.81 + 10.0, "window"]]
			ops[WALL_S] = [[w * 0.17 - 10.0, w * 0.17 + 10.0, "window"], [hall_x - 15.0, hall_x + 15.0, "door"], [w * 0.81 - 10.0, w * 0.81 + 10.0, "window"]]
			ops[WALL_E] = [[h * 0.25 - 10.0, h * 0.25 + 10.0, "window"], [h * 0.75 - 10.0, h * 0.75 + 10.0, "window"]]
			ops[WALL_W] = [[h * 0.3 - 10.0, h * 0.3 + 10.0, "window"], [h * 0.7 - 10.0, h * 0.7 + 10.0, "window"]]
		"courtyard_house":
			ops[WALL_N] = [[w * 0.5 - 15.0, w * 0.5 + 15.0, "door"], [w * 0.18 - 10.0, w * 0.18 + 10.0, "window"], [w * 0.82 - 10.0, w * 0.82 + 10.0, "window"]]
			ops[WALL_S] = [[w * 0.5 - 15.0, w * 0.5 + 15.0, "door"], [w * 0.18 - 10.0, w * 0.18 + 10.0, "window"], [w * 0.82 - 10.0, w * 0.82 + 10.0, "window"]]
			ops[WALL_E] = [[h * 0.5 - 15.0, h * 0.5 + 15.0, "door"], [h * 0.2 - 10.0, h * 0.2 + 10.0, "window"], [h * 0.8 - 10.0, h * 0.8 + 10.0, "window"]]
			ops[WALL_W] = [[h * 0.2 - 10.0, h * 0.2 + 10.0, "window"], [h * 0.8 - 10.0, h * 0.8 + 10.0, "window"]]
		"command_block":
			var cx: float = w * 0.5
			var cwin_a: float = cx - minf(55.0, w * 0.18)
			var cwin_b: float = cx + minf(55.0, w * 0.18)
			var swin_a: float = w * 0.14
			var swin_b: float = w * 0.86
			ops[WALL_N] = [[swin_a - 10.0, swin_a + 10.0, "window"], [cwin_a - 10.0, cwin_a + 10.0, "window"], [cx - 16.0, cx + 16.0, "door"], [cwin_b - 10.0, cwin_b + 10.0, "window"], [swin_b - 10.0, swin_b + 10.0, "window"]]
			ops[WALL_S] = [[swin_a - 10.0, swin_a + 10.0, "window"], [cwin_a - 10.0, cwin_a + 10.0, "window"], [cx - 16.0, cx + 16.0, "door"], [cwin_b - 10.0, cwin_b + 10.0, "window"], [swin_b - 10.0, swin_b + 10.0, "window"]]
			ops[WALL_E] = [[h * 0.25 - 10.0, h * 0.25 + 10.0, "window"], [h * 0.5 - 15.0, h * 0.5 + 15.0, "door"], [h * 0.75 - 10.0, h * 0.75 + 10.0, "window"]]
			ops[WALL_W] = [[h * 0.25 - 10.0, h * 0.25 + 10.0, "window"], [h * 0.75 - 10.0, h * 0.75 + 10.0, "window"]]
	return ops

func _room_id_at(rooms_list: Array, p: Vector2, floor: int = 0) -> int:
	var best: int = -1
	var best_d: float = 1.0e9
	for r in rooms_list:
		if int(r["floor"]) != floor:
			continue
		var rr: Rect2 = r["rect"]
		if rr.has_point(p):
			return int(r["id"])
		var d: float = rr.get_center().distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = int(r["id"])
	return best

func _wall_rooms_at(wall_rect: Rect2, horizontal: bool, rooms_list: Array, floor: int = 0) -> Array:
	var mid: Vector2 = wall_rect.get_center()
	var ra: int = 0
	var rb: int = 0
	if horizontal:
		ra = _room_id_at(rooms_list, mid + Vector2(0.0, -10.0), floor)
		rb = _room_id_at(rooms_list, mid + Vector2(0.0, 10.0), floor)
	else:
		ra = _room_id_at(rooms_list, mid + Vector2(-10.0, 0.0), floor)
		rb = _room_id_at(rooms_list, mid + Vector2(10.0, 0.0), floor)
	return [ra, rb]

func _add_planned_wall_h(px: float, py: float, rooms_list: Array, x0: float, x1: float, y: float, thick: float, material: String, door_centers: Array, max_len: float = 68.0) -> void:
	var ops: Array = []
	for dc in door_centers:
		ops.append([float(dc) - 15.0, float(dc) + 15.0, "door"])
	for sp in _split_spans(x0, x1, ops, max_len):
		var s0: float = float(sp[0])
		var s1: float = float(sp[1])
		var r: Rect2 = Rect2(px + s0, py + y - thick * 0.5, s1 - s0, thick)
		var rr: Array = _wall_rooms_at(r, true, rooms_list, 0)
		_wall_part("wall", false, -1, material, r, int(rr[0]), int(rr[1]), 0, 0.55)
	for dc in door_centers:
		var dr: Rect2 = Rect2(px + float(dc) - 15.0, py + y - thick * 0.5, 30.0, thick)
		var rr2: Array = _wall_rooms_at(dr, true, rooms_list, 0)
		doors.append(_make_inner_door(dr, int(rr2[0]), int(rr2[1])))

func _add_planned_wall_v(px: float, py: float, rooms_list: Array, x: float, y0: float, y1: float, thick: float, material: String, door_centers: Array, max_len: float = 68.0) -> void:
	var ops: Array = []
	for dc in door_centers:
		ops.append([float(dc) - 15.0, float(dc) + 15.0, "door"])
	for sp in _split_spans(y0, y1, ops, max_len):
		var s0: float = float(sp[0])
		var s1: float = float(sp[1])
		var r: Rect2 = Rect2(px + x - thick * 0.5, py + s0, thick, s1 - s0)
		var rr: Array = _wall_rooms_at(r, false, rooms_list, 0)
		_wall_part("wall", false, -1, material, r, int(rr[0]), int(rr[1]), 0, 0.55)
	for dc in door_centers:
		var dr: Rect2 = Rect2(px + x - thick * 0.5, py + float(dc) - 15.0, thick, 30.0)
		var rr2: Array = _wall_rooms_at(dr, false, rooms_list, 0)
		doors.append(_make_inner_door(dr, int(rr2[0]), int(rr2[1])))

func _build_layout_planned(pid: String) -> void:
	var px: float = rect.position.x
	var py: float = rect.position.y
	var w: float = rect.size.x
	var h: float = rect.size.y
	var t: float = CF.BUILDING_WALL
	var ti: float = 8.0
	var iw: float = w - 2.0 * t
	var ih: float = h - 2.0 * t
	var defs: Array = []
	var stair_key: String = "stair_hall"
	var stair_g_ids: Array = []
	match pid:
		"street_row_house":
			var y1: float = t + ih * 0.35
			var y2: float = t + ih * 0.65
			defs = [
				["Back Kitchen", "back_kitchen", Rect2(t, t, iw, y1 - ti * 0.5 - t)],
				["Stair Hall", "stair_hall", Rect2(t, y1 + ti * 0.5, iw, y2 - ti * 0.5 - (y1 + ti * 0.5))],
				["Front Room", "front_room", Rect2(t, y2 + ti * 0.5, iw, h - t - (y2 + ti * 0.5))]
			]
			stair_key = "stair_hall"
		"corner_shop_yard":
			var ys: float = t + ih * 0.40
			defs = [
				["Stock Room", "stock_room", Rect2(t, t, iw, ys - ti * 0.5 - t)],
				["Shop Floor", "shop_floor", Rect2(t, ys + ti * 0.5, iw, h - t - (ys + ti * 0.5))]
			]
			stair_key = "stock_room"
		"two_storey_block":
			var cx1: float = w * 0.34
			var cx2: float = w * 0.62
			var ymid: float = t + ih * 0.5
			defs = [
				["West Room", "west_room", Rect2(t, t, cx1 - ti * 0.5 - t, ih)],
				["Stair Hall", "stair_hall", Rect2(cx1 + ti * 0.5, t, cx2 - ti * 0.5 - (cx1 + ti * 0.5), ih)],
				["East North Room", "east_north", Rect2(cx2 + ti * 0.5, t, w - t - (cx2 + ti * 0.5), ymid - ti * 0.5 - t)],
				["East South Room", "east_south", Rect2(cx2 + ti * 0.5, ymid + ti * 0.5, w - t - (cx2 + ti * 0.5), h - t - (ymid + ti * 0.5))]
			]
			stair_key = "stair_hall"
		"courtyard_house":
			var cx0: float = w * 0.30
			var cx1b: float = w * 0.70
			var cy0: float = h * 0.30
			var cy1: float = h * 0.70
			defs = [
				["North Room", "north_room", Rect2(t, t, iw, cy0 - ti * 0.5 - t)],
				["Courtyard", "courtyard", Rect2(cx0 + ti * 0.5, cy0 + ti * 0.5, cx1b - cx0 - ti, cy1 - cy0 - ti)],
				["South Room", "south_room", Rect2(t, cy1 + ti * 0.5, iw, h - t - (cy1 + ti * 0.5))],
				["West Room", "west_room", Rect2(t, cy0 + ti * 0.5, cx0 - ti * 0.5 - t, cy1 - cy0 - ti)],
				["East Room", "east_room", Rect2(cx1b + ti * 0.5, cy0 + ti * 0.5, w - t - (cx1b + ti * 0.5), cy1 - cy0 - ti)]
			]
			stair_key = "west_room"
		"command_block":
			var sx: float = minf(64.0, w * 0.24)
			var xw: float = t + sx
			var xe: float = w - t - sx
			var hall_b: float = t + ih * 0.55
			defs = [
				["West Stair Well", "west_stair", Rect2(t, t, xw - ti * 0.5 - t, ih)],
				["Command Hall", "command_hall", Rect2(xw + ti * 0.5, t, xe - ti * 0.5 - (xw + ti * 0.5), hall_b - ti * 0.5 - t)],
				["Operations Room", "operations", Rect2(xw + ti * 0.5, hall_b + ti * 0.5, xe - ti * 0.5 - (xw + ti * 0.5), h - t - (hall_b + ti * 0.5))],
				["East Stair Well", "east_stair", Rect2(xe + ti * 0.5, t, w - t - (xe + ti * 0.5), ih)]
			]
			stair_key = "west_stair"
	# Create both floors of rooms first so walls and doors can reference their ids.
	var ng: int = defs.size()
	var grounds: Array = []
	var uppers: Array = []
	var stair_g_id: int = 0
	for i in range(ng):
		var d: Array = defs[i]
		var rloc: Rect2 = d[2]
		var rw: Rect2 = Rect2(px + rloc.position.x, py + rloc.position.y, rloc.size.x, rloc.size.y)
		var key: String = String(d[1])
		if key == stair_key:
			stair_g_id = i
		if key == "west_stair" or key == "east_stair":
			stair_g_ids.append(i)
		var floor_mat: String = "concrete"
		var g: Dictionary = {"id": i, "name": String(d[0]), "key": key, "rect": rw, "floor": 0, "building": -1, "objects": [], "occupants": [], "stair": false}
		var u: Dictionary = {"id": ng + i, "name": "Upper " + String(d[0]), "key": key, "rect": rw, "floor": 1, "building": -1, "objects": [], "occupants": [], "stair": false}
		rooms.append(g)
		grounds.append(g)
		rooms.append(u)
		uppers.append(u)
		var pr: Dictionary = _next_part({"kind": "floor", "outer": false, "wall_side": -1, "material": floor_mat, "hp": 140.0 * (1.25 if key == "courtyard" else 1.0), "max_hp": 140.0 * (1.25 if key == "courtyard" else 1.0), "rect": rw, "room_a": i, "room_b": i, "floor": 0, "breached": false, "broken": false, "pos": rw.position + rw.size * 0.5})
		if key == "courtyard":
			pr["material"] = "concrete"
		var upper_mat: String = "concrete" if pid == "command_block" else "timber"
		var upper_hp: float = 140.0 if pid == "command_block" else 110.0
		var pu: Dictionary = _next_part({"kind": "floor", "outer": false, "wall_side": -1, "material": upper_mat, "hp": upper_hp, "max_hp": upper_hp, "rect": rw, "room_a": ng + i, "room_b": ng + i, "floor": 1, "breached": false, "broken": false, "pos": rw.position + rw.size * 0.5})
		pu["floor"] = 1

	# Outer walls, windows and outer doors.
	var ops: Dictionary = _plan_outer_openings(pid, w, h)
	for side in [WALL_N, WALL_E, WALL_S, WALL_W]:
		var horiz: bool = side == WALL_N or side == WALL_S
		var a0: float = 0.0
		var a1: float = w if horiz else h
		var side_ops: Array = []
		for op in ops[side]:
			if float(op[1]) > float(op[0]) + 1.0:
				side_ops.append([clampf(float(op[0]), 0.0, a1), clampf(float(op[1]), 0.0, a1), String(op[2])])
		var spans: Array = _split_spans(a0, a1, side_ops, 68.0)
		var mat: String = "brick"
		match side:
			WALL_S: mat = "plaster"
			WALL_E: mat = "concrete" if house_id == "house_01" else "corrugated"
			WALL_W: mat = "corrugated" if house_id == "house_02" else "brick"
			WALL_N: mat = "brick"
		for si in range(spans.size()):
			var s0: float = float(spans[si][0])
			var s1: float = float(spans[si][1])
			var wp_rect: Rect2
			var inside_p: Vector2
			match side:
				WALL_N: wp_rect = Rect2(px + s0, py, s1 - s0, t)
				WALL_E: wp_rect = Rect2(px + w - t, py + s0, t, s1 - s0)
				WALL_S: wp_rect = Rect2(px + s0, py + h - t, s1 - s0, t)
				WALL_W: wp_rect = Rect2(px, py + s0, t, s1 - s0)
			match side:
				WALL_N: inside_p = Vector2(wp_rect.get_center().x, py + t + 4.0)
				WALL_E: inside_p = Vector2(px + w - t - 4.0, wp_rect.get_center().y)
				WALL_S: inside_p = Vector2(wp_rect.get_center().x, py + h - t - 4.0)
				WALL_W: inside_p = Vector2(px + t + 4.0, wp_rect.get_center().y)
			var r0: int = _room_id_at(rooms, inside_p, 0)
			var wpart: Dictionary = _wall_part("wall", true, side, mat, wp_rect, r0, -1, 0, 1.0)
			wpart["building"] = -1
		for op in side_ops:
			var o0: float = float(op[0])
			var o1: float = float(op[1])
			var kind: String = String(op[2])
			var orect: Rect2
			var inside_o: Vector2
			match side:
				WALL_N: orect = Rect2(px + o0, py, o1 - o0, t); inside_o = Vector2(px + (o0 + o1) * 0.5, py + t + 4.0)
				WALL_E: orect = Rect2(px + w - t, py + o0, t, o1 - o0); inside_o = Vector2(px + w - t - 4.0, py + (o0 + o1) * 0.5)
				WALL_S: orect = Rect2(px + o0, py + h - t, o1 - o0, t); inside_o = Vector2(px + (o0 + o1) * 0.5, py + h - t - 4.0)
				WALL_W: orect = Rect2(px, py + o0, t, o1 - o0); inside_o = Vector2(px + t + 4.0, py + (o0 + o1) * 0.5)
			var r_o: int = _room_id_at(rooms, inside_o, 0)
			if kind == "door":
				var dd: Dictionary = {"id": _next_part_id, "kind": "door", "outer": true, "wall_side": side, "material": "timber", "hp": 60.0, "max_hp": 60.0, "rect": orect, "room_a": r_o, "room_b": -1, "floor": 0, "breached": false, "broken": false, "pos": orect.position + orect.size * 0.5, "open": true}
				_next_part_id += 1
				parts.append(dd)
				doors.append(dd)
			else:
				windows.append(_wall_part("window", true, side, "glass", orect, r_o, -1, 0, 1.0))

	# Interior partitions, stairs and load-bearing core.
	var stair_r: Rect2 = Rect2(0.0, 0.0, 0.0, 0.0)
	var core_r: Rect2 = Rect2(0.0, 0.0, 0.0, 0.0)
	match pid:
		"street_row_house":
			var y1b: float = t + ih * 0.35
			var y2b: float = t + ih * 0.65
			_add_planned_wall_h(px, py, rooms, t, w - t, y1b, ti, "plaster", [w * 0.5])
			_add_planned_wall_h(px, py, rooms, t, w - t, y2b, ti, "plaster", [w * 0.5])
			var hgt: float = maxf(10.0, y2b - y1b - 14.0)
			stair_r = Rect2(px + w - t - 22.0, py + y1b + 7.0, 16.0, minf(42.0, hgt))
			core_r = Rect2(px + t + 4.0, py + y1b - 6.0, 12.0, 12.0)
		"corner_shop_yard":
			var ysb: float = t + ih * 0.40
			_add_planned_wall_h(px, py, rooms, t, w - t, ysb, ti, "timber", [w * 0.5], 70.0)
			var hgt2: float = maxf(10.0, ysb - t - 12.0)
			stair_r = Rect2(px + w - t - 22.0, py + t + 6.0, 16.0, minf(42.0, hgt2))
			core_r = Rect2(px + t + 6.0, py + ysb - 4.0, 12.0, 12.0)
		"two_storey_block":
			var cx1b: float = w * 0.34
			var cx2b: float = w * 0.62
			var ymidb: float = t + ih * 0.5
			_add_planned_wall_v(px, py, rooms, cx1b, t, h - t, ti, "plaster", [h * 0.5])
			_add_planned_wall_v(px, py, rooms, cx2b, t, h - t, ti, "plaster", [t + ih * 0.25, t + ih * 0.75])
			_add_planned_wall_h(px, py, rooms, cx2b, w - t, ymidb, ti, "timber", [])
			var hall_w: float = (cx2b - ti * 0.5) - (cx1b + ti * 0.5)
			var st_w: float = minf(16.0, maxf(8.0, hall_w - 4.0))
			stair_r = Rect2(px + cx1b + ti * 0.5 + 4.0, py + t + 6.0, st_w, minf(42.0, ih - 12.0))
			core_r = Rect2(px + cx2b - 6.0, py + ymidb - 6.0, 12.0, 12.0)
		"courtyard_house":
			var cx0b: float = w * 0.30
			var cx1c: float = w * 0.70
			var cy0b: float = h * 0.30
			var cy1b: float = h * 0.70
			_add_planned_wall_h(px, py, rooms, cx0b, cx1c, cy0b, ti, "plaster", [w * 0.5], 46.0)
			_add_planned_wall_h(px, py, rooms, cx0b, cx1c, cy1b, ti, "plaster", [w * 0.5], 46.0)
			_add_planned_wall_v(px, py, rooms, cx0b, cy0b, cy1b, ti, "plaster", [h * 0.5], 46.0)
			_add_planned_wall_v(px, py, rooms, cx1c, cy0b, cy1b, ti, "plaster", [h * 0.5], 46.0)
			var ww: float = maxf(8.0, cx0b - ti * 0.5 - t - 4.0)
			var st_w2: float = minf(16.0, ww)
			stair_r = Rect2(px + t + 2.0, py + cy0b + ti * 0.5 + 4.0, st_w2, minf(42.0, (cy1b - cy0b) - ti - 8.0))
			core_r = Rect2(px + cx1c - 6.0, py + cy1b - 6.0, 12.0, 12.0)
		"command_block":
			var cb_sx: float = minf(64.0, w * 0.24)
			var cb_xw: float = t + cb_sx
			var cb_xe: float = w - t - cb_sx
			var cb_hall_b: float = t + ih * 0.55
			_add_planned_wall_v(px, py, rooms, cb_xw, t, h - t, ti, "concrete", [t + ih * 0.28, t + ih * 0.78])
			_add_planned_wall_v(px, py, rooms, cb_xe, t, h - t, ti, "concrete", [t + ih * 0.28, t + ih * 0.78])
			_add_planned_wall_h(px, py, rooms, cb_xw, cb_xe, cb_hall_b, ti, "concrete", [w * 0.5])
			var wr0: Rect2 = (grounds[int(stair_g_ids[0])] as Dictionary)["rect"]
			var er0: Rect2 = (grounds[int(stair_g_ids[1])] as Dictionary)["rect"]
			var cb_st_h: float = minf(46.0, minf(wr0.size.y, er0.size.y) - 24.0)
			stair_r = Rect2(wr0.position.x + (wr0.size.x - 16.0) * 0.5, wr0.position.y + 10.0, 16.0, cb_st_h)
			core_r = Rect2(px + cb_xw + 4.0, py + cb_hall_b - 14.0, 12.0, 12.0)

	if pid == "command_block" and stair_g_ids.size() >= 2:
		var wg_id: int = int(stair_g_ids[0])
		var eg_id: int = int(stair_g_ids[1])
		var wr: Rect2 = (grounds[wg_id] as Dictionary)["rect"]
		var er: Rect2 = (grounds[eg_id] as Dictionary)["rect"]
		var cb_h: float = minf(46.0, minf(wr.size.y, er.size.y) - 24.0)
		var w_stair_r: Rect2 = Rect2(wr.position.x + (wr.size.x - 16.0) * 0.5, wr.position.y + 10.0, 16.0, cb_h)
		var e_stair_r: Rect2 = Rect2(er.position.x + (er.size.x - 16.0) * 0.5, er.position.y + 10.0, 16.0, cb_h)
		stairs = _next_part({"kind": "stairs", "outer": false, "wall_side": -1, "material": "concrete", "hp": 160.0, "max_hp": 160.0, "rect": w_stair_r, "room_a": wg_id, "room_b": ng + wg_id, "floor": 0, "breached": false, "broken": false, "pos": w_stair_r.position + w_stair_r.size * 0.5})
		_next_part({"kind": "stairs", "outer": false, "wall_side": -1, "material": "concrete", "hp": 160.0, "max_hp": 160.0, "rect": e_stair_r, "room_a": eg_id, "room_b": ng + eg_id, "floor": 0, "breached": false, "broken": false, "pos": e_stair_r.position + e_stair_r.size * 0.5})
		(grounds[wg_id] as Dictionary)["stair"] = true
		(uppers[wg_id] as Dictionary)["stair"] = true
		(grounds[eg_id] as Dictionary)["stair"] = true
		(uppers[eg_id] as Dictionary)["stair"] = true
	else:
		stairs = _next_part({"kind": "stairs", "outer": false, "wall_side": -1, "material": "timber", "hp": 120.0, "max_hp": 120.0, "rect": stair_r, "room_a": stair_g_id, "room_b": ng + stair_g_id, "floor": 0, "breached": false, "broken": false, "pos": stair_r.position + stair_r.size * 0.5})
		(grounds[stair_g_id] as Dictionary)["stair"] = true
		(uppers[stair_g_id] as Dictionary)["stair"] = true
	core = _wall_part("core", false, -1, "concrete", core_r, stair_g_id, stair_g_id, 0, 1.5)
	# Roof. The command block has a flat concrete roof; other plans keep corrugated roof.
	var roof_mat: String = "concrete" if pid == "command_block" else "corrugated"
	var roof_hp: float = 240.0 if pid == "command_block" else 180.0
	var roof_part: Dictionary = {"kind": "roof", "outer": true, "wall_side": -1, "material": roof_mat, "hp": roof_hp, "max_hp": roof_hp, "rect": rect.grow(-2.0), "room_a": -1, "room_b": -1, "floor": 2, "breached": false, "broken": false, "pos": rect.position + rect.size * 0.5}
	if pid == "command_block":
		roof_part["flat"] = true
	_next_part(roof_part)

	# One solid furniture piece per room on both floors; courtyard gets a supply stack.
	for r in rooms:
		var rr: Rect2 = r["rect"]
		if rr.size.x < 12.0 or rr.size.y < 12.0:
			continue
		var key2: String = String(r["key"])
		var fl: int = int(r["floor"])
		var otype: String = "crate_stack"
		match key2:
			"back_kitchen": otype = "kitchen_counter"
			"stock_room": otype = "shelf_wood"
			"shop_floor": otype = "table_wood"
			"front_room", "south_room": otype = "sofa"
			"west_room", "east_room": otype = "bed"
			"east_north", "east_south", "north_room": otype = "table_wood" if fl == 0 else "bed"
			"stair_hall", "west_stair", "east_stair": otype = "crate_stack"
			"command_hall": otype = "table_wood"
			"operations": otype = "shelf_wood" if fl == 0 else "table_wood"
			"courtyard": otype = "crate_stack"
		if fl == 1 and key2 in ["front_room", "south_room", "north_room"]:
			otype = "bed"
		var sz: Vector2 = Vector2(minf(34.0, rr.size.x * 0.42), minf(24.0, rr.size.y * 0.42))
		var off: Vector2 = Vector2(3.0, 3.0)
		if key2 == "courtyard" or key2 == "west_stair" or key2 == "east_stair":
			off = Vector2(rr.size.x - sz.x - 4.0, rr.size.y - sz.y - 4.0)
		elif key2 == "stair_hall" or key2 == "west_room":
			off = Vector2(3.0, rr.size.y - sz.y - 3.0)
		_add_object(otype, "timber", rr, off, sz, fl, int(r["id"]), true, 35.0)

func _make_inner_door(dr: Rect2, ra: int, rb: int) -> Dictionary:
	var d: Dictionary = {"id": _next_part_id, "kind": "door", "outer": false, "wall_side": -1, "material": "timber", "hp": 50.0, "max_hp": 50.0, "rect": dr, "room_a": ra, "room_b": rb, "floor": 0, "breached": false, "broken": false, "pos": dr.position + dr.size * 0.5, "open": true}
	_next_part_id += 1
	parts.append(d)
	return d

func _side_room_for(side: int, s0: float, s1: float, table: Array) -> int:
	var mid: float = (s0 + s1) * 0.5
	var best: int = 0
	var best_d: float = 1.0e9
	for entry in table:
		var d: float = absf(float(entry[0]) - mid)
		if d < best_d:
			best_d = d
			best = int(entry[1])
	return best

func _add_object(type: String, material: String, room_rect: Rect2, off: Vector2, size: Vector2, floor: int, room_id: int, solid: bool = true, hp: float = 35.0) -> void:
	var r: Rect2 = Rect2(room_rect.position + off, size)
	var o: Dictionary = {"id": _next_object_id, "type": type, "material": material, "hp": hp, "max_hp": hp, "rect": r, "pos": r.position + r.size * 0.5, "floor": floor, "room": room_id, "solid": solid, "destroyed": false}
	_next_object_id += 1
	objects.append(o)
	parts.append({"id": _next_part_id, "kind": "object", "outer": false, "wall_side": -1, "material": material, "hp": hp, "max_hp": hp, "rect": r, "room_a": room_id, "room_b": room_id, "floor": floor, "breached": false, "broken": false, "pos": r.position + r.size * 0.5, "object_id": int(o["id"])})
	_next_part_id += 1

func _build_objects(px: float, py: float, w: float, h: float) -> void:
	for fl in range(2):
		var r0: Rect2 = rooms[fl * 5 + 0]["rect"]
		var r1: Rect2 = rooms[fl * 5 + 1]["rect"]
		var r2: Rect2 = rooms[fl * 5 + 2]["rect"]
		var r3: Rect2 = rooms[fl * 5 + 3]["rect"]
		var r4: Rect2 = rooms[fl * 5 + 4]["rect"]
		if fl == 0:
			_add_object("bed", "timber", r0, Vector2(3, 4), Vector2(22, 30), fl, fl * 5 + 0, true, 30.0)
			_add_object("rug", "timber", r0, Vector2(r0.size.x * 0.5 - 4, r0.size.y - 28), Vector2(34, 22), fl, fl * 5 + 0, false, 10.0)
			_add_object("table_wood", "timber", r1, Vector2(r1.size.x * 0.5 - 14, 16), Vector2(30, 22), fl, fl * 5 + 1, true, 28.0)
			_add_object("shelf_wood", "timber", r1, Vector2(4, r1.size.y - 15), Vector2(36, 12), fl, fl * 5 + 1, true, 24.0)
			_add_object("rug", "timber", r1, Vector2(r1.size.x * 0.5 + 8, r1.size.y - 32), Vector2(26, 18), fl, fl * 5 + 1, false, 10.0)
			_add_object("kitchen_counter", "concrete", r3, Vector2(24, 4), Vector2(42, 14), fl, fl * 5 + 3, true, 34.0)
			_add_object("cabinet_metal", "corrugated", r3, Vector2(r3.size.x - 16, 6), Vector2(14, 24), fl, fl * 5 + 3, true, 32.0)
			_add_object("crate_stack", "timber", r3, Vector2(r3.size.x - 26, r3.size.y - 26), Vector2(22, 22), fl, fl * 5 + 3, true, 26.0)
			_add_object("sofa", "timber", r4, Vector2(4, r4.size.y - 24), Vector2(44, 18), fl, fl * 5 + 4, true, 28.0)
			_add_object("bed", "timber", r4, Vector2(r4.size.x - 26, r4.size.y - 34), Vector2(22, 30), fl, fl * 5 + 4, true, 30.0)
		else:
			_add_object("bed", "timber", r0, Vector2(r0.size.x - 26, 4), Vector2(22, 30), fl, fl * 5 + 0, true, 30.0)
			_add_object("rug", "timber", r0, Vector2(4, 4), Vector2(28, 20), fl, fl * 5 + 0, false, 10.0)
			_add_object("table_wood", "timber", r1, Vector2(8, 8), Vector2(28, 22), fl, fl * 5 + 1, true, 28.0)
			_add_object("crate_stack", "timber", r1, Vector2(r1.size.x - 26, r1.size.y - 26), Vector2(22, 22), fl, fl * 5 + 1, true, 26.0)
			_add_object("cabinet_metal", "corrugated", r3, Vector2(4, r3.size.y - 28), Vector2(14, 24), fl, fl * 5 + 3, true, 32.0)
			_add_object("shelf_wood", "timber", r3, Vector2(r3.size.x - 38, 4), Vector2(34, 12), fl, fl * 5 + 3, true, 24.0)
			_add_object("sofa", "timber", r4, Vector2(4, r4.size.y - 24), Vector2(42, 18), fl, fl * 5 + 4, true, 28.0)
			_add_object("rug", "timber", r4, Vector2(r4.size.x * 0.5 - 14, 6), Vector2(30, 20), fl, fl * 5 + 4, false, 10.0)

# ---------------------------------------------------------------------------
# Queries
# ---------------------------------------------------------------------------

func state_label() -> String:
	return CF.building_state_name(state)

func art_state_name() -> String:
	match state:
		CF.BuildingState.INTACT:
			return "intact"
		CF.BuildingState.SCARRED:
			return "scarred"
		CF.BuildingState.DAMAGED:
			return "damaged"
		CF.BuildingState.PARTIALLY_COLLAPSED:
			return "partially_collapsed"
		_:
			return "ruined"

func _state_for_integrity(v: float) -> int:
	if v > T_SCARRED:
		return CF.BuildingState.INTACT
	if v > T_DAMAGED:
		return CF.BuildingState.SCARRED
	if v > T_PARTIAL:
		return CF.BuildingState.DAMAGED
	if v > T_RUINED:
		return CF.BuildingState.PARTIALLY_COLLAPSED
	return CF.BuildingState.RUINED

func _recompute_state() -> int:
	var old: int = state
	if state == CF.BuildingState.GROUND_CLEARED:
		return old
	state = _state_for_integrity(integrity)
	if state == CF.BuildingState.RUINED and old < CF.BuildingState.RUINED:
		_apply_ruin()
	if state != old:
		state_serial += 1
		serial += 1
		_dirty = true
		CFBuilding.sight_rev += 1
	return old

func _apply_ruin() -> void:
	# Roof and walls collapse: no intact sight blockers remain, the tank can cross.
	for p in parts:
		if String(p["kind"]) == "wall" or String(p["kind"]) == "core":
			if not bool(p["breached"]):
				p["breached"] = true
				p["hp"] = 0.0
				CFBuilding.sight_rev += 1
		elif String(p["kind"]) == "window":
			if not bool(p["broken"]):
				p["broken"] = true
				broken_windows += 1
		elif String(p["kind"]) == "object":
			p["hp"] = 0.0
	for o in objects:
		if bool(o["solid"]) and not bool(o["destroyed"]):
			o["destroyed"] = true
			destroyed_objects += 1
	if state != CF.BuildingState.GROUND_CLEARED:
		integrity = clampf(integrity, 6.0, T_RUINED)
	wall_serial += 1
	collapse_count += 1
	_dirty = true

func core_rect() -> Rect2:
	return core["rect"] if not core.is_empty() else Rect2(rect.position + rect.size * 0.5 - Vector2(8, 8), Vector2(16, 16))

func get_wall_rect(wall: int) -> Rect2:
	if wall < 0 or wall > 3:
		return Rect2()
	var t: float = CF.BUILDING_WALL
	match wall:
		WALL_N:
			return Rect2(rect.position.x, rect.position.y, rect.size.x, t)
		WALL_E:
			return Rect2(rect.end.x - t, rect.position.y, t, rect.size.y)
		WALL_S:
			return Rect2(rect.position.x, rect.end.y - t, rect.size.x, t)
		WALL_W:
			return Rect2(rect.position.x, rect.position.y, t, rect.size.y)
	return Rect2()

func wall_parts() -> Array:
	var out: Array = []
	for p in parts:
		if String(p["kind"]) == "wall":
			out.append(p)
	return out

func nearest_wall(p: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	for part in parts:
		if String(part["kind"]) != "wall" or not bool(part["outer"]):
			continue
		var d: float = CFGeo.dist_to_rect(p, part["rect"])
		if d < best_d:
			best_d = d
			best = {"wall": int(part["wall_side"]), "pos": _nearest_on_part(p, part)}
	return best

func _nearest_on_part(p: Vector2, part: Dictionary) -> Vector2:
	var r: Rect2 = part["rect"]
	var q: Vector2 = Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	if r.size.x >= r.size.y:
		return Vector2(q.x, r.position.y + r.size.y * 0.5)
	return Vector2(r.position.x + r.size.x * 0.5, q.y)

func has_breach_on(wall: int) -> bool:
	for b in breaches:
		if int(b["wall"]) == wall:
			return true
	return false

func breach_at(wall: int) -> Dictionary:
	for b in breaches:
		if int(b["wall"]) == wall:
			return b
	return {}

func depth_state_label() -> String:
	return state_label()

func room_at(p: Vector2, floor: int = 0) -> int:
	for rm in rooms:
		if int(rm["floor"]) == floor and (rm["rect"] as Rect2).has_point(p):
			return int(rm["id"])
	return -1

func room_of_point(p: Vector2) -> int:
	var ri: int = room_at(p, 0)
	if ri >= 0:
		return ri
	# Fallback: nearest ground room centre.
	var best: int = 0
	var best_d: float = 1.0e20
	for rm in rooms:
		if int(rm["floor"]) != 0:
			continue
		var c: Vector2 = (rm["rect"] as Rect2).position + (rm["rect"] as Rect2).size * 0.5
		var d: float = c.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = int(rm["id"])
	return best

func is_inside(p: Vector2, floor: int = -1) -> bool:
	if not rect.grow(-2.0).has_point(p):
		return false
	if floor >= 0:
		return room_at(p, floor) >= 0
	return room_at(p, 0) >= 0 or room_at(p, 1) >= 0

func floor_revealed(floor: int) -> bool:
	return int(occupants_floor[clampi(floor, 0, 1)]) > 0

func set_occupancy(count0: int, count1: int, rooms_dict: Dictionary) -> void:
	if int(occupants_floor[0]) != count0 or int(occupants_floor[1]) != count1 or occupied_rooms != rooms_dict:
		occupants_floor[0] = count0
		occupants_floor[1] = count1
		occupied_rooms = rooms_dict.duplicate()
		reveal_serial += 1

## All solid rects that block soldier movement and bullets/LOS (intact walls + core).
func get_blockers() -> Array[Rect2]:
	if _dirty:
		_rebuild_blockers()
	return _blockers

func _rebuild_blockers() -> void:
	_blockers.clear()
	_dirty = false
	if state >= CF.BuildingState.RUINED:
		return
	for p in parts:
		var k: String = String(p["kind"])
		if (k == "wall" or k == "core") and not bool(p["breached"]):
			_blockers.append(p["rect"])
		elif k == "window" and not bool(p["broken"]):
			# Glass does not block sight or bullets; the opening is transparent.
			pass

## Rects that block movement (intact walls, core, windows whether intact or broken, furniture).
func movement_blockers(floor: int = 0) -> Array:
	# The list reads only the state and which walls, core and windows are intact,
	# so one build serves every call until one of those changes. wall_serial moves
	# on every wall, core, ruin and ground-cleared change and state moves on every
	# stage change, so the pair is the whole key. floor is not read: every wall,
	# core and window blocks on both floors. Callers only read the list.
	var key: int = wall_serial * 8 + state
	if key == _blockers_key:
		return _blockers_cache
	var out: Array = []
	if state >= CF.BuildingState.RUINED:
		_blockers_key = key
		_blockers_cache = out
		return out
	for p in parts:
		var k: String = String(p["kind"])
		if k == "wall" or k == "core":
			if not bool(p["breached"]):
				out.append(p["rect"])
		elif k == "window":
			out.append(p["rect"])
	# Large furniture objects are cover and destructible parts, but men can step around/over
	# them, so they do not block movement or seal narrow doorways.
	_blockers_key = key
	_blockers_cache = out
	return out

func tank_wall_blockers() -> Array:
	var out: Array = []
	if state >= CF.BuildingState.RUINED or ground_cleared:
		return out
	for p in parts:
		var k: String = String(p["kind"])
		if (k == "wall" or k == "core") and not bool(p["breached"]):
			out.append(p)
	return out

func wall_between(a: Vector2, b: Vector2, include_cover: bool = false) -> bool:
	if state >= CF.BuildingState.RUINED:
		return false
	for p in parts:
		var k: String = String(p["kind"])
		if k == "wall" or k == "core":
			if bool(p["breached"]):
				continue
			if CFGeo.seg_rect_intersects(a, b, (p["rect"] as Rect2).grow(0.5)):
				return true
	for o in objects:
		if include_cover and bool(o["solid"]) and not bool(o["destroyed"]) and int(o["floor"]) == 0:
			if CFGeo.seg_rect_intersects(a, b, o["rect"]):
				return true
	return false

## Blast/fragment protection from a hit position. 1.0 = full blast + fragments (hit room),
## lower values when a wall blocks fragments on the far side.
func blast_factor_at(hit_pos: Vector2, target_pos: Vector2, target_floor: int = 0) -> float:
	if not rect.grow(8.0).has_point(target_pos):
		return 0.72
	if state >= CF.BuildingState.RUINED:
		return 0.85
	var hit_room: int = room_of_point(hit_pos)
	var tgt_room: int = room_at(target_pos, target_floor)
	if tgt_room >= 0 and hit_room >= 0 and tgt_room == hit_room:
		return 1.0
	if wall_between(hit_pos, target_pos, false):
		return 0.26
	return 0.55

func window_by_id(part_id: int) -> Dictionary:
	for w in windows:
		if int(w["id"]) == part_id:
			return w
	return {}

func breach_count_by_part() -> int:
	return breaches.size()

# ---------------------------------------------------------------------------
# Damage: small arms, heavy hits, breaches, windows, objects, core
# ---------------------------------------------------------------------------

func add_scar(p: Vector2) -> void:
	scars.append({"pos": p, "r": 1.8})
	if scars.size() > 36:
		scars.pop_front()
	serial += 1

func nearest_hit_part(hit_pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	for p in parts:
		var k: String = String(p["kind"])
		if k != "wall" and k != "window" and k != "core":
			continue
		if bool(p["breached"]) and k != "window":
			continue
		var d: float = CFGeo.dist_to_rect(hit_pos, p["rect"])
		if k == "core":
			d *= 0.85
		if not bool(p["outer"]) and k == "window":
			d += 10.0
		if d < best_d:
			best_d = d
			best = p
	return best

func _find_breach_wall_part(hit_pos: Vector2) -> Dictionary:
	# Prefer an intact wall segment nearest the impact. Windows/doors are openings,
        # so a hit on the glass breaks the glass and picks the closest wall segment.
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	for p in parts:
		if String(p["kind"]) != "wall" or bool(p["breached"]):
			continue
		var d: float = CFGeo.dist_to_rect(hit_pos, p["rect"])
		if not bool(p["outer"]):
			d += 3.0
		if d < best_d:
			best_d = d
			best = p
	return best

func _breach_wall_part(part: Dictionary, hit_pos: Vector2) -> Dictionary:
	if part.is_empty():
		return {}
	part["breached"] = true
	part["hp"] = 0.0
	CFBuilding.sight_rev += 1
	var r: Rect2 = part["rect"]
	var outer: bool = bool(part["outer"])
	var wall_side: int = int(part["wall_side"])
	var horiz: bool = r.size.x >= r.size.y
	var pos: Vector2
	if outer:
		pos = _nearest_on_part(hit_pos, part)
		pos = Vector2(clampf(pos.x, r.position.x + 8.0, r.end.x - 8.0), clampf(pos.y, r.position.y + 8.0, r.end.y - 8.0))
	else:
		pos = r.position + r.size * 0.5
	var half_w: float = maxf(15.0, (r.size.x if horiz else r.size.y) * 0.5)
	var br: Dictionary = {"wall": wall_side if outer else -1, "pos": pos, "half_width": half_w, "part_id": int(part["id"]), "inner": not outer, "rect": r}
	# Replace an old breach on the same part, or merge near-duplicates on outer walls.
	var merged: bool = false
	for i in range(breaches.size()):
		var old: Dictionary = breaches[i]
		if int(old.get("part_id", -1)) == int(part["id"]):
			breaches[i] = br
			merged = true
			break
	if not merged:
		breaches.append(br)
	wall_serial += 1
	serial += 1
	_dirty = true
	return br

func apply_small_arms_hit(hit_pos: Vector2, weapon_class: String, opts: Dictionary = {}) -> Dictionary:
	part_hits += 1
	var result: Dictionary = {"hit_part": false, "breached": false, "window_broken": false, "part": null, "breach": null, "old_state": state, "new_state": state, "changed": false}
	if state == CF.BuildingState.GROUND_CLEARED:
		return result
	var wclass: String = weapon_class if SMALL_PART_DMG.has(weapon_class) else "rifle"
	# opts: {"damage_factor": float} lets a shooter hit harder on the same wall.
	var factor: float = maxf(0.1, float(opts.get("damage_factor", 1.0)))
	var base_dmg: float = float(SMALL_PART_DMG.get(wclass, 1.0)) * factor
	var struct_dmg: float = float(SMALL_STRUCT_DMG.get(wclass, 0.1)) * factor
	# Find what was hit: wall/window/core at or near the impact.
	var part: Dictionary = nearest_hit_part(hit_pos)
	var touched: bool = false
	if not part.is_empty():
		var drect: float = CFGeo.dist_to_rect(hit_pos, part["rect"])
		if drect <= 4.5:
			touched = true
	if not touched:
		add_scar(hit_pos)
		return result
	result["hit_part"] = true
	result["part"] = part
	var k: String = String(part["kind"])
	if k == "window":
		part["hp"] = maxf(0.0, float(part["hp"]) - base_dmg * 1.5)
		if not bool(part["broken"]) and float(part["hp"]) <= 0.0:
			part["broken"] = true
			broken_windows += 1
			part["breached"] = true
			window_dirty()
			result["window_broken"] = true
		add_scar(hit_pos)
		return result
	var material: String = String(part["material"])
	var mult: float = float(THIN_MULT.get(material, 1.0))
	var dmg: float = base_dmg * mult
	# Rifle/SMG/DMR rounds often chip thin outer walls but only sustained MG fire reliably chews them.
	var outer: bool = bool(part["outer"])
	if outer and wclass in ["rifle", "smg", "dmr"]:
		dmg *= 0.55
	elif outer and wclass == "lmg":
		dmg *= 1.0
	part["hp"] = maxf(0.0, float(part["hp"]) - dmg)
	integrity = maxf(6.0, integrity - struct_dmg)
	add_scar(hit_pos)
	if float(part["hp"]) <= 0.0 and not bool(part["breached"]):
		if k == "core":
			# Sustained fire destroys the core: collapse.
			part["breached"] = true
			CFBuilding.sight_rev += 1
			wall_serial += 1
			integrity = minf(integrity, 18.0)
			core_hit_count += 1
			var old_s: int = state
			_recompute_state()
			result["breached"] = true
			result["old_state"] = old_s
			result["new_state"] = state
			result["changed"] = state != old_s
			return result
		var old_s2: int = state
		var br: Dictionary = _breach_wall_part(part, hit_pos)
		integrity = maxf(6.0, integrity - (2.2 if outer else 1.0))
		_recompute_state()
		result["breached"] = true
		result["breach"] = br
		result["old_state"] = old_s2
		result["new_state"] = state
		result["changed"] = state != old_s2
	else:
		var old_s3: int = state
		_recompute_state()
		result["old_state"] = old_s3
		result["new_state"] = state
		result["changed"] = state != old_s3
	return result

func window_dirty() -> void:
	wall_serial += 1
	serial += 1
	_dirty = true

## Apply a heavy hit (RPG, tank shell, very heavy bomb). Returns what changed locally and globally.
## opts: {"structural_damage": float, "kind": String, "skip_stage": bool}
func take_heavy_hit(hit_pos: Vector2, opts: Dictionary = {}) -> Dictionary:
	heavy_hits += 1
	last_hit_pos = hit_pos
	var old_state: int = state
	var result: Dictionary = {
		"hit": true, "changed": false, "old_state": old_state, "new_state": old_state,
		"breach": null, "breaches": [], "core_hit": false, "structural_dmg": 0.0,
		"local_windows": 0, "local_objects": 0, "roof_hole": null, "ruined": false, "ground_cleared": false
	}
	if state == CF.BuildingState.GROUND_CLEARED:
		return result
	var kind: String = String(opts.get("kind", "shell"))
	var sdamage: float = float(opts.get("structural_damage", HARD_HIT_SHELL if kind in ["shell", "tank", "cannon"] else HARD_HIT_RPG))
	if bool(opts.get("skip_stage", false)):
		sdamage = maxf(sdamage, VERY_HEAVY_DAMAGE)
	result["structural_dmg"] = sdamage

	# 1. Local wall breach at the impact point.
	var target_part: Dictionary = _find_breach_wall_part(hit_pos)
	var chosen: Dictionary = target_part
	if not target_part.is_empty():
		var td: float = CFGeo.dist_to_rect(hit_pos, target_part["rect"])
		# If the impact hit a non-outer wall with reasonable proximity, keep it; otherwise use outer.
		if not bool(target_part["outer"]) and td > 22.0:
			var best_outer: Dictionary = {}
			var bd: float = 1.0e9
			for p in parts:
				if String(p["kind"]) == "wall" and bool(p["outer"]) and not bool(p["breached"]):
					var d: float = CFGeo.dist_to_rect(hit_pos, p["rect"])
					if d < bd:
						bd = d
						best_outer = p
			if not best_outer.is_empty():
				chosen = best_outer
	var br: Dictionary = {}
	if not chosen.is_empty():
		br = _breach_wall_part(chosen, hit_pos)
		result["breach"] = br
		(result["breaches"] as Array).append(br)
	# Secondary breach: a direct hit on/near the shell impact can also open the nearest outer wall
	# when the primary was an interior wall (blast punches through).
	if not chosen.is_empty() and not bool(chosen["outer"]) and CFGeo.dist_to_rect(hit_pos, rect) <= 30.0:
		for p in parts:
			if String(p["kind"]) == "wall" and bool(p["outer"]) and not bool(p["breached"]):
				if CFGeo.dist_to_rect(hit_pos, p["rect"]) <= 30.0:
					var br2: Dictionary = _breach_wall_part(p, hit_pos)
					(result["breaches"] as Array).append(br2)
					if br.is_empty():
						br = br2
						result["breach"] = br
					break

	# 2. Local chipping: nearby parts, windows, objects and a roof hole.
	for p in parts:
		if int(p["id"]) == int(chosen.get("id", -999)):
			continue
		var pk: String = String(p["kind"])
		var pr: Rect2 = p["rect"]
		if pk == "wall" and not bool(p["breached"]):
			var dist: float = CFGeo.dist_to_rect(hit_pos, pr)
			if dist <= 34.0 and not bool(p["outer"]):
				p["hp"] = maxf(0.0, float(p["hp"]) - 22.0)
				if float(p["hp"]) <= 0.0:
					var b3: Dictionary = _breach_wall_part(p, hit_pos)
					(result["breaches"] as Array).append(b3)
			elif dist <= 24.0:
				p["hp"] = maxf(0.0, float(p["hp"]) - 16.0)
		elif pk == "window" and not bool(p["broken"]):
			if CFGeo.dist_to_rect(hit_pos, pr) <= 36.0:
				p["broken"] = true
				p["hp"] = 0.0
				p["breached"] = true
				broken_windows += 1
				result["local_windows"] = int(result["local_windows"]) + 1
		elif pk == "object":
			var ob: Dictionary = {}
			var oid: int = int(p.get("object_id", -1))
			for o in objects:
				if int(o["id"]) == oid:
					ob = o
					break
			if not ob.is_empty() and not bool(ob["destroyed"]) and CFGeo.dist_to_rect(hit_pos, pr) <= 38.0:
				ob["hp"] = float(ob["hp"]) - 45.0
				if float(ob["hp"]) <= 0.0:
					ob["destroyed"] = true
					p["hp"] = 0.0
					destroyed_objects += 1
					result["local_objects"] = int(result["local_objects"]) + 1
		elif pk == "floor":
			if (pr.grow(3.0)).has_point(hit_pos):
				p["hp"] = maxf(0.0, float(p["hp"]) - 30.0)
	# Roof hole at the impact (clamped inside the roof).
	var rh_pos: Vector2 = Vector2(clampf(hit_pos.x, rect.position.x + 12.0, rect.end.x - 12.0), clampf(hit_pos.y, rect.position.y + 12.0, rect.end.y - 12.0))
	var hole: Dictionary = {"pos": rh_pos, "radius": 18.0 + minf(12.0, sdamage * 0.18)}
	roof_holes.append(hole)
	if roof_holes.size() > 10:
		roof_holes.pop_front()
	result["roof_hole"] = hole
	# A hit close to the load-bearing core damages or ruins it.
	if CFGeo.dist_to_rect(hit_pos, core_rect()) <= 10.0 or (core_rect() as Rect2).grow(6.0).has_point(hit_pos):
		result["core_hit"] = true
		core_hit_count += 1
		core["hp"] = maxf(0.0, float(core["hp"]) - sdamage * 2.2)
		if float(core["hp"]) <= 0.0:
			core["breached"] = true
			wall_serial += 1
			# The core is a block rect like a wall, so this breach has to move the
			# same revision and drop the same cached sight answers.
			CFBuilding.sight_rev += 1

	# 3. Structural integrity + state progression.
	integrity = maxf(6.0, integrity - sdamage)
	if bool(result["core_hit"]):
		integrity = minf(integrity, 18.0)
	_recompute_state()
	result["old_state"] = old_state
	result["new_state"] = state
	result["changed"] = state != old_state
	result["ruined"] = state == CF.BuildingState.RUINED and old_state < CF.BuildingState.RUINED
	# A very heavy hit skips a stage; handled by structural math (>=55 damage).
	serial += 1
	_dirty = true
	return result

func ignite_fire(pos: Vector2, floor: int = 0) -> Dictionary:
	if state == CF.BuildingState.GROUND_CLEARED:
		return {}
	if fires.size() >= FIRE_MAX_NODES:
		return {}
	var ridx: int = room_of_point(pos)
	if floor == 0 and ridx >= 0:
		if burned_rooms.has(ridx):
			return {}
		burned_rooms[ridx] = true
	var f: Dictionary = {"id": fire_starts, "pos": pos, "floor": floor, "room": ridx, "life": FIRE_LIFE, "max_life": FIRE_LIFE, "spread_timer": FIRE_SPREAD_INTERVAL, "age": 0.0}
	fire_starts += 1
	fires.append(f)
	serial += 1
	return f

func nearest_fire(p: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	for f in fires:
		var d: float = (f["pos"] as Vector2).distance_to(p)
		if d < best_d:
			best_d = d
			best = f
	return best

func apply_direct_ground_cleared() -> void:
	if state == CF.BuildingState.GROUND_CLEARED:
		return
	state = CF.BuildingState.GROUND_CLEARED
	integrity = 0.0
	ground_cleared = true
	fires.clear()
	for p in parts:
		if String(p["kind"]) in ["wall", "window", "core", "object"]:
			p["breached"] = true
			if String(p["kind"]) == "window":
				p["broken"] = true
			p["hp"] = 0.0
	for o in objects:
		o["destroyed"] = true
	state_serial += 1
	serial += 1
	wall_serial += 1
	_dirty = true

func count_breached_walls() -> int:
	var n: int = 0
	for p in parts:
		if String(p["kind"]) == "wall" and bool(p["breached"]):
			n += 1
	return n

func part_summary() -> Dictionary:
	var counts: Dictionary = {"outer_wall": 0, "inner_wall": 0, "window": 0, "door": 0, "floor": 0, "roof": 0, "stairs": 0, "object": 0, "core": 0}
	var materials: Dictionary = {}
	for p in parts:
		var k: String = String(p["kind"])
		if k == "wall":
			k = "outer_wall" if bool(p["outer"]) else "inner_wall"
		counts[k] = int(counts.get(k, 0)) + 1
		var m: String = String(p["material"])
		materials[m] = int(materials.get(m, 0)) + 1
	return {"counts": counts, "materials": materials}
