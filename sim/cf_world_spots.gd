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

## A cover spot whose stand cell is walled off from the main walk area can never
## be used: no path reaches it, so the man sent there is refused or stranded.
## A pocket spot moves to the nearest cell a man can walk to that still lies
## within POCKET_COVER_CAP of its own cover, and is dropped when no such cell
## exists. A room no man can enter keeps no spots. Runs once per world, after
## the nav grid is built, so the walk area is the one the men actually use.
const POCKET_COVER_CAP: float = 30.0
## Outer-wall spots have no cover of their own, so their cap is on the move.
## A spot with a cover keeps the cover cap only: the move may be longer than the
## cap as long as the new point still covers its own prop.
const POCKET_SHIFT_CAP: float = 30.0

## A cell the flood has not reached yet. Labels are one byte per cell, so the
## walk area costs a quarter of the memory an int label would and stays in cache.
const LABEL_NONE: int = 255

## The component a man can reach most of the map from. The flood from the map
## centre either covers more than half of all cells, which makes it the largest
## one by itself, or the centre sits in a small room and every component is
## counted and the largest one labelled. The fast path touches only the walk
## area, so the grand grid costs one flood of its open ground, not a walk of
## every cell.
static func _largest_component(nav: CFNavGrid) -> Dictionary:
	var comp: PackedByteArray = PackedByteArray()
	if nav == null:
		return {"comp": comp, "big_i": -1, "big_n": 0}
	var cols: int = nav.cols
	var rows: int = nav.rows
	var n: int = cols * rows
	var blocked: PackedByteArray = nav.blocked
	comp.resize(n)
	comp.fill(CFWorldSpots.LABEL_NONE)
	if cols <= 0 or rows <= 0 or blocked.size() != n:
		return {"comp": comp, "big_i": -1, "big_n": 0}
	var mw: Vector2 = nav.nearest_free_world(Vector2(nav.world_w * 0.5, nav.world_h * 0.5))
	var mc: Vector2i = nav._cell_of(mw)
	var seed_i: int = clampi(mc.y, 0, rows - 1) * cols + clampi(mc.x, 0, cols - 1)
	var big_n: int = CFWorldSpots._flood_component(comp, blocked, cols, rows, mc.x, mc.y, 0)
	if big_n * 2 > n:
		return {"comp": comp, "big_i": 0, "big_n": big_n}
	# The centre may sit in a small room. Count every other component and keep
	# the largest seed, then mark that one: any component left unlabelled after
	# this is smaller than it.
	big_n = 0
	for i in range(n):
		if blocked[i] != 0 or comp[i] != CFWorldSpots.LABEL_NONE:
			continue
		var count: int = CFWorldSpots._flood_component(comp, blocked, cols, rows, i % cols, int(i / cols), 1)
		if count > big_n:
			big_n = count
			seed_i = i
	if big_n <= 0:
		return {"comp": comp, "big_i": -1, "big_n": 0}
	comp.fill(CFWorldSpots.LABEL_NONE)
	big_n = CFWorldSpots._flood_component(comp, blocked, cols, rows, seed_i % cols, int(seed_i / cols), 1)
	return {"comp": comp, "big_i": 1, "big_n": big_n}

## Label one free component of the nav grid with cid and return its cell count.
## It walks a whole row span at a time, the same 8 moves the path finder takes:
## the span is found once, written in the same pass, and only the runs that
## touch it on the rows above and below are pushed. The partition is the same
## one a per cell walk gives, for a fraction of the work on a big grid.
static func _flood_component(comp: PackedByteArray, blocked: PackedByteArray, cols: int, rows: int, sx: int, sy: int, cid: int) -> int:
	var xmax: int = cols - 1
	var start: int = clampi(sy, 0, rows - 1) * cols + clampi(sx, 0, xmax)
	if blocked[start] != 0 or comp[start] != CFWorldSpots.LABEL_NONE:
		return 0
	var st: PackedInt32Array = PackedInt32Array()
	st.resize(1024)
	st[0] = clampi(sx, 0, xmax)
	st[1] = clampi(sy, 0, rows - 1)
	var top: int = 2
	var count: int = 0
	while top > 0:
		top -= 2
		var x: int = st[top]
		var y: int = st[top + 1]
		var row: int = y * cols
		if blocked[row + x] != 0 or comp[row + x] != CFWorldSpots.LABEL_NONE:
			continue
		# Back to the first cell of the run, then right through the run, writing
		# the label as the run is walked.
		var x1: int = x
		while x1 > 0 and blocked[row + x1 - 1] == 0 and comp[row + x1 - 1] == CFWorldSpots.LABEL_NONE:
			x1 -= 1
		var x2: int = x1
		while x2 <= xmax:
			var kk: int = row + x2
			if blocked[kk] != 0 or comp[kk] != CFWorldSpots.LABEL_NONE:
				break
			comp[kk] = cid
			x2 += 1
		x2 -= 1
		count += x2 - x1 + 1
		# A run on the row above or below joins when it touches this span or one
		# cell past either end, and those are the two diagonal moves. One seed per
		# run is enough: the span walk then covers the whole run.
		var lo: int = maxi(0, x1 - 1)
		var hi: int = mini(xmax, x2 + 1)
		var ny: int = y - 1
		for side in range(2):
			if ny >= 0 and ny < rows:
				var nrow: int = ny * cols
				var xs: int = lo
				while xs <= hi:
					# Only the wall is read here. A run already labelled is pushed
					# again and dropped on the pop for one test, which is cheaper
					# than a label read on every cell of the row.
					if blocked[nrow + xs] != 0:
						xs += 1
						continue
					if top + 2 > st.size():
						st.resize(st.size() * 2)
					st[top] = xs
					st[top + 1] = ny
					top += 2
					while xs <= hi and blocked[nrow + xs] == 0:
						xs += 1
			ny = y + 1
	return count

## The grid cell a point falls in, kept inside the grid. This runs once for
## every cover spot on every map build, so it stays a plain integer step.
static func _cell_clamped(p: Vector2, cell: float, cols: int, rows: int) -> Vector2i:
	var cx: int = int(p.x / cell)
	var cy: int = int(p.y / cell)
	if cx < 0:
		cx = 0
	elif cx >= cols:
		cx = cols - 1
	if cy < 0:
		cy = 0
	elif cy >= rows:
		cy = rows - 1
	return Vector2i(cx, cy)

static func snap_pocket_spots(w: SimWorld) -> Array:
	var out: Array = []
	var nav: CFNavGrid = w.nav_inf
	if nav == null or nav.cols <= 0 or nav.rows <= 0:
		return out
	var cols: int = nav.cols
	var rows: int = nav.rows
	var n: int = cols * rows
	if nav.blocked.size() != n:
		return out
	var lab: Dictionary = CFWorldSpots._largest_component(nav)
	var comp: PackedByteArray = lab["comp"]
	var big_i: int = int(lab["big_i"])
	var big_n: int = int(lab["big_n"])
	if big_n <= 0:
		return out
	var cell: float = CFNavGrid.CELL
	# One flag per cell, 1 when a spot already stands there, so two spots never
	# share a stand cell. A byte array beats a dictionary key on the big maps.
	var used: PackedByteArray = PackedByteArray()
	used.resize(n)
	var kept: Array = []
	for sp in w.cover_spots:
		var pos0: Vector2 = sp["pos"]
		# The stand cell a man uses: his own point when its cell is free, else the
		# nearest free cell, the same rule CFWorldOrders applies to a spot.
		# The cell a man uses: his own point's cell when it is free, else the
		# nearest free cell, the same rule CFWorldOrders applies to a spot.
		var c0: Vector2i = CFWorldSpots._cell_clamped(pos0, cell, cols, rows)
		var k0: int = c0.y * cols + c0.x
		var stand0: Vector2 = pos0
		if nav.blocked[k0] != 0:
			stand0 = nav.nearest_free_world(pos0)
			c0 = CFWorldSpots._cell_clamped(stand0, cell, cols, rows)
			k0 = c0.y * cols + c0.x
		if comp[k0] == big_i:
			used[k0] = 1
			kept.append(sp)
			continue
		# An interior spot's cover_id names a building object, not a cover, so its
		# distance to a cover means nothing: its room holds it, and its cap is the move.
		var is_interior: bool = bool(sp.get("interior", false))
		var cid_sp: int = int(sp.get("cover_id", -1))
		var has_cover: bool = cid_sp >= 0 and not is_interior
		var cov: Rect2 = CFWorldSpots.cover_rect_of(w, cid_sp)
		var box: Rect2
		if has_cover:
			box = cov.grow(POCKET_COVER_CAP)
		else:
			box = Rect2(stand0 - Vector2(POCKET_SHIFT_CAP, POCKET_SHIFT_CAP), Vector2(POCKET_SHIFT_CAP, POCKET_SHIFT_CAP) * 2.0)
		var bx0: int = maxi(0, int(floor(box.position.x / cell)))
		var bx1: int = mini(cols - 1, int(floor(box.end.x / cell)))
		var by0: int = maxi(0, int(floor(box.position.y / cell)))
		var by1: int = mini(rows - 1, int(floor(box.end.y / cell)))
		var best_p: Vector2 = Vector2.ZERO
		var best_i: int = -1
		var best_d: float = 1e18
		for cy2 in range(by0, by1 + 1):
			for cx2 in range(bx0, bx1 + 1):
				var i2: int = cy2 * cols + cx2
				if comp[i2] != big_i or used[i2] != 0:
					continue
				var p3: Vector2 = Vector2((float(cx2) + 0.5) * cell, (float(cy2) + 0.5) * cell)
				if has_cover and CFGeo.dist_to_rect(p3, cov) > POCKET_COVER_CAP:
					continue
				if not has_cover and p3.distance_to(stand0) > POCKET_SHIFT_CAP:
					continue
				if is_interior:
					# An interior spot belongs to its own room. A room no man can walk
					# into keeps no spots, so a spot that cannot stay in its room goes.
					var bi0: int = int(sp.get("building_id", -1))
					if bi0 < 0 or bi0 >= w.buildings.size():
						continue
					if (w.buildings[bi0] as CFBuilding).room_at(p3, int(sp.get("floor", 0))) != int(sp.get("room", -1)):
						continue
				if not CFWorldSpots.spot_valid(w, p3, cid_sp):
					continue
				var d3: float = p3.distance_to(pos0)
				if d3 < best_d:
					best_d = d3
					best_i = i2
					best_p = p3
		var rec: Dictionary = {
			"id": int(sp.get("id", -1)), "cover_id": cid_sp, "kind": String(sp.get("kind", "")),
			"interior": bool(sp.get("interior", false)), "old": pos0
		}
		if best_i < 0:
			rec["new"] = null
			out.append(rec)
			continue
		used[best_i] = 1
		var sp2: Dictionary = (sp as Dictionary).duplicate()
		sp2["pos"] = best_p
		# A cached stand point from an order belongs to the old point.
		if sp2.has("stand"):
			sp2.erase("stand")
		if bool(sp2.get("interior", false)):
			# A moved interior spot that leaves its building is a plain cover spot.
			var bi_sp: int = int(sp2.get("building_id", -1))
			var in_room: int = -1
			if bi_sp >= 0 and bi_sp < w.buildings.size():
				in_room = (w.buildings[bi_sp] as CFBuilding).room_at(best_p, int(sp2.get("floor", 0)))
			if in_room < 0:
				sp2["interior"] = false
				sp2["building_id"] = -1
				sp2["room"] = -1
				sp2["floor"] = 0
				sp2["window_id"] = -1
				sp2["kind"] = "cover"
			rec["interior_after"] = bool(sp2.get("interior", false))
		rec["new"] = best_p
		rec["shift"] = pos0.distance_to(best_p)
		out.append(rec)
		kept.append(sp2)
	if out.is_empty():
		return out
	w.cover_spots.clear()
	for i in range(kept.size()):
		var sp3: Dictionary = kept[i]
		sp3["id"] = i
		sp3["occupant"] = -1
		w.cover_spots.append(sp3)
	w._next_spot_id = w.cover_spots.size()
	w._cover_rev += 1
	CFWorldSpots.rebuild_spot_grid(w)
	return out

static func cover_rect_of(w: SimWorld, cover_id: int) -> Rect2:
	for c in w.covers:
		if int(c["id"]) == cover_id:
			return c["rect"]
	return Rect2()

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
