## Cover spots live here: the spot layout a map builds, the two grids that
## keep spot checks cheap, and the validity test every new spot goes through.
##
## Every function takes the world first, so nothing is hidden: the spots, the
## covers, the buildings, the spot counter and both grids stay on the world.
class_name CFWorldSpots

# ---------------------------------------------------------------------------
# Cover spots
# ---------------------------------------------------------------------------

static func generate(w: SimWorld) -> void:
	w.cover_spots.clear()
	w._cover_rev += 1
	w._next_spot_id = 0
	if w.map_id == CFMaps.GRAND_ID:
		w._build_occ_grid()
		CFWorldSpots.build_spot_valid_grid(w)
		w._ensure_block_index()
		w._ensure_move_cache()
	for c in w.covers:
		CFWorldSpots.add_spots_for_rect(w, int(c["id"]), c["rect"], 15.0, 32.0, false)
	# Cover spots around the outer walls of every building, skipping doorways.
	for bi in range(w.buildings.size()):
		var b: CFBuilding = w.buildings[bi]
		var r: Rect2 = b.rect
		var off: float = 16.0
		var x0: float = r.position.x + 30.0
		var x1: float = r.end.x - 30.0
		var nx: int = maxi(1, int(round((x1 - x0) / 42.0)))
		for i in range(nx + 1):
			var x: float = lerpf(x0, x1, float(i) / float(maxi(1, nx)))
			if not CFWorldSpots.near_outer_door(w, b, Vector2(x, r.position.y - off)):
				CFWorldSpots.try_add_spot(w, -1, Vector2(x, r.position.y - off), Vector2(0, -1))
			if not CFWorldSpots.near_outer_door(w, b, Vector2(x, r.end.y + off)):
				CFWorldSpots.try_add_spot(w, -1, Vector2(x, r.end.y + off), Vector2(0, 1))
		var y0: float = r.position.y + 30.0
		var y1: float = r.end.y - 30.0
		var ny: int = maxi(1, int(round((y1 - y0) / 42.0)))
		for i in range(ny + 1):
			var y: float = lerpf(y0, y1, float(i) / float(maxi(1, ny)))
			if not CFWorldSpots.near_outer_door(w, b, Vector2(r.position.x - off, y)):
				CFWorldSpots.try_add_spot(w, -1, Vector2(r.position.x - off, y), Vector2(-1, 0))
			if not CFWorldSpots.near_outer_door(w, b, Vector2(r.end.x + off, y)):
				CFWorldSpots.try_add_spot(w, -1, Vector2(r.end.x + off, y), Vector2(1, 0))
		CFWorldSpots.generate_interior_spots(w, b, bi)
	CFWorldSpots.rebuild_spot_grid(w)

## Spatial hash of cover spots so per-tick cover checks stay fast on big maps.
const SPOT_GRID_CELL: float = 64.0

static func spot_cell(w: SimWorld, pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / SPOT_GRID_CELL)), int(floor(pos.y / SPOT_GRID_CELL)))

static func rebuild_spot_grid(w: SimWorld) -> void:
	w._spot_grid.clear()
	for i in range(w.cover_spots.size()):
		var sp: Dictionary = w.cover_spots[i]
		var c: Vector2i = CFWorldSpots.spot_cell(w, sp["pos"])
		if not w._spot_grid.has(c):
			w._spot_grid[c] = []
		(w._spot_grid[c] as Array).append(i)

static func near_outer_door(w: SimWorld, b: CFBuilding, pos: Vector2) -> bool:
	for d in b.doors:
		if bool(d["outer"]) and (d["pos"] as Vector2).distance_to(pos) <= 30.0:
			return true
	return false

static func generate_interior_spots(w: SimWorld, b: CFBuilding, bi: int) -> void:
	# Window firing positions on both floors: intact windows give good cover,
	# broken windows leave less cover but a clean firing arc.
	for win in b.windows:
		var side: int = int(win["wall_side"])
		var inward: Vector2 = Vector2.ZERO
		match side:
			CFBuilding.WALL_N: inward = Vector2(0, 1)
			CFBuilding.WALL_E: inward = Vector2(-1, 0)
			CFBuilding.WALL_S: inward = Vector2(0, -1)
			CFBuilding.WALL_W: inward = Vector2(1, 0)
		var pos: Vector2 = (win["pos"] as Vector2) + inward * 14.0
		if CFWorldSpots.interior_spot_clear(w, b, pos, 0, win["rect"]):
			for fl in range(2):
				CFWorldSpots.append_interior_spot(w, -1, pos, inward, bi, int(win["room_a"]), fl, "window", int(win["id"]))
	# Furniture cover spots inside each ground room.
	for o in b.objects:
		if not bool(o["solid"]) or int(o["floor"]) != 0:
			continue
		var r: Rect2 = o["rect"]
		var candidates: Array[Vector2] = [
			Vector2(r.position.x - 11.0, r.position.y + r.size.y * 0.5),
			Vector2(r.end.x + 11.0, r.position.y + r.size.y * 0.5),
			Vector2(r.position.x + r.size.x * 0.5, r.position.y - 12.0),
			Vector2(r.position.x + r.size.x * 0.5, r.end.y + 12.0)
		]
		var added: int = 0
		for cp in candidates:
			if added >= 2:
				break
			if CFWorldSpots.interior_spot_clear(w, b, cp, 0, r):
				var out_dir: Vector2 = (cp - (r.position + r.size * 0.5)).normalized()
				CFWorldSpots.append_interior_spot(w, int(o["id"]), cp, out_dir, bi, int(o["room"]), 0, "furniture", -1)
				added += 1

static func interior_spot_clear(w: SimWorld, b: CFBuilding, pos: Vector2, floor: int, ignore_rect: Rect2) -> bool:
	if b.room_at(pos, floor) < 0:
		return false
	for p in b.parts:
		var k: String = String(p["kind"])
		if k in ["wall", "window", "core", "door", "stairs"]:
			if (p["rect"] as Rect2).grow(4.0).has_point(pos):
				return false
	for o in b.objects:
		if not bool(o["solid"]) or int(o["floor"]) != floor:
			continue
		if (o["rect"] as Rect2) == ignore_rect:
			continue
		if (o["rect"] as Rect2).grow(5.0).has_point(pos):
			return false
	return true

static func append_interior_spot(w: SimWorld, cover_id: int, pos: Vector2, out_dir: Vector2, bi: int, room: int, floor: int, kind: String, window_id: int) -> void:
	w.cover_spots.append({
		"id": w._next_spot_id, "cover_id": cover_id, "pos": pos, "out_dir": out_dir.normalized(),
		"occupant": -1, "interior": true, "building_id": bi, "room": room, "floor": floor,
		"kind": kind, "window_id": window_id
	})
	w._next_spot_id += 1

static func add_spots_for_rect(w: SimWorld, cover_id: int, r: Rect2, offset: float, spacing: float, ignore_building: bool) -> void:
	var h_count: int = maxi(1, int(round(r.size.x / spacing)))
	for i in range(h_count):
		var x: float = r.position.x + (float(i) + 0.5) * r.size.x / float(h_count)
		CFWorldSpots.try_add_spot(w, cover_id, Vector2(x, r.position.y - offset), Vector2(0, -1), ignore_building)
		CFWorldSpots.try_add_spot(w, cover_id, Vector2(x, r.end.y + offset), Vector2(0, 1), ignore_building)
	var v_count: int = maxi(1, int(round(r.size.y / spacing)))
	for i in range(v_count):
		var y: float = r.position.y + (float(i) + 0.5) * r.size.y / float(v_count)
		CFWorldSpots.try_add_spot(w, cover_id, Vector2(r.position.x - offset, y), Vector2(-1, 0), ignore_building)
		CFWorldSpots.try_add_spot(w, cover_id, Vector2(r.end.x + offset, y), Vector2(1, 0), ignore_building)

static func try_add_spot(w: SimWorld, cover_id: int, pos: Vector2, out_dir: Vector2, ignore_building: bool = false) -> void:
	if not CFWorldSpots.spot_valid(w, pos, cover_id, ignore_building):
		return
	w.cover_spots.append({
		"id": w._next_spot_id, "cover_id": cover_id, "pos": pos, "out_dir": out_dir.normalized(),
		"occupant": -1, "interior": false, "building_id": -1, "room": -1, "floor": 0,
		"kind": "cover", "window_id": -1
	})
	w._next_spot_id += 1

const SPOT_VALID_CELL: float = 128.0

## Grand Citadel validates about 15000 cover spots against 900 covers and 140
## buildings. A coarse hash keeps each test to the local buckets.
static func build_spot_valid_grid(w: SimWorld) -> void:
	w._sv_covers.clear()
	w._sv_blds.clear()
	for ci in range(w.covers.size()):
		var r: Rect2 = (w.covers[ci] as Dictionary)["rect"]
		var gr: Rect2 = r.grow(10.0)
		var x0: int = int(floor(gr.position.x / SPOT_VALID_CELL))
		var x1: int = int(floor(gr.end.x / SPOT_VALID_CELL))
		var y0: int = int(floor(gr.position.y / SPOT_VALID_CELL))
		var y1: int = int(floor(gr.end.y / SPOT_VALID_CELL))
		for cy in range(y0, y1 + 1):
			for cx in range(x0, x1 + 1):
				var key: Vector2i = Vector2i(cx, cy)
				if not w._sv_covers.has(key):
					w._sv_covers[key] = []
				(w._sv_covers[key] as Array).append(ci)
	for bi in range(w.buildings.size()):
		var b: CFBuilding = w.buildings[bi]
		var gr2: Rect2 = (b.rect as Rect2).grow(6.0)
		var bx0: int = int(floor(gr2.position.x / SPOT_VALID_CELL))
		var bx1: int = int(floor(gr2.end.x / SPOT_VALID_CELL))
		var by0: int = int(floor(gr2.position.y / SPOT_VALID_CELL))
		var by1: int = int(floor(gr2.end.y / SPOT_VALID_CELL))
		for cy in range(by0, by1 + 1):
			for cx in range(bx0, bx1 + 1):
				var key2: Vector2i = Vector2i(cx, cy)
				if not w._sv_blds.has(key2):
					w._sv_blds[key2] = []
				(w._sv_blds[key2] as Array).append(bi)

static func spot_valid(w: SimWorld, pos: Vector2, ignore_cover_id: int, ignore_building: bool = false) -> bool:
	if pos.x < 14.0 or pos.x > w.world_w - 14.0 or pos.y < 16.0 or pos.y > w.world_h - 14.0:
		return false
	if not w._sv_covers.is_empty():
		var key: Vector2i = Vector2i(int(floor(pos.x / SPOT_VALID_CELL)), int(floor(pos.y / SPOT_VALID_CELL)))
		if not ignore_building:
			var bb: Variant = w._sv_blds.get(key)
			if bb is Array:
				for bi in (bb as Array):
					if ((w.buildings[int(bi)] as CFBuilding).rect as Rect2).grow(5.0).has_point(pos):
						return false
		var cb: Variant = w._sv_covers.get(key)
		if cb is Array:
			for ci in (cb as Array):
				if int(w.covers[int(ci)]["id"]) == ignore_cover_id:
					continue
				if CFGeo.dist_to_rect(pos, w.covers[int(ci)]["rect"]) < 6.0:
					return false
		return true
	if not ignore_building:
		for b in w.buildings:
			if (b.rect as Rect2).grow(5.0).has_point(pos):
				return false
	for c in w.covers:
		if int(c["id"]) == ignore_cover_id:
			continue
		if CFGeo.dist_to_rect(pos, c["rect"]) < 6.0:
			return false
	return true
