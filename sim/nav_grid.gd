class_name CFNavGrid
extends RefCounted
## Fine grid A* navigation (10 px cells). The grid size follows the active map:
## 128x72 on the Test map, 192x108 on Old District, 256x144 on Twin Valley and
## 410x308 on Citadel Quarter. Each search resets only the cells it touched.
## Infantry paths route through doors and breaches and around intact walls, windows,
## furniture and covers. The tank grid ignores building walls so the tank can ram them.

const CELL: float = 10.0
## Default fine cell size. Grand Citadel uses 20 px cells so the 8192 px grid
## stays 410 x 410, the same cell count as Citadel Quarter.
var cell_size: float = CELL
## Every full grid search goes through find_path, so a test can count them.
var find_calls: int = 0
## Order burst gate. While gate_on is true, squad order work may start at most
## tick_search_left grid searches on this tick, shared by every squad that gets
## an order on it. A search past that is refused and counted in gate_refused,
## and the man who needed it is served on a later tick.
var gate_on: bool = false
var tick_search_left: int = 0
var tick_search_time: float = -1.0
var gate_refused: int = 0
## Cell scan budget. Every grid search a squad order starts, fresh or a
## correction, takes its expanded cells from one budget per tick, so a tick
## cannot stack searches without end. A search that cannot start because the
## budget is spent is refused and counted in cells_refused, exactly like a
## search over the order cap: the man is asked again on a later tick and gets no
## route until then. A search that does start always runs to its end, so no man
## is ever handed half a route. The first man of an order is always served: his
## searches pass the budget check and are charged to it.
## The budget counts cells, never wall clock, so a run is the same on any machine.
var budget_on: bool = false
var cell_budget: int = 8000
var cells_left: int = 0
var cells_spent: int = 0
var cells_refused: int = 0
var budget_tick: float = -1.0
## True only while the first man of an order is routed: his searches are always
## served, so no order is left without a single man on its way.
var serve_always: bool = false
## How often a man's last leg had to fall back to a search. Should be rare.
var last_leg_searches: int = 0
## One row per fallback search: who he was and why the route could not end at
## his spot without one. The gate prints it so a red count names the men.
var last_leg_log: Array = []
## Fallbacks whose search still did not end within 1.0 m of the spot.
var last_leg_fails: int = 0
## Searches spent once per spot working out its own last leg. Not battle cost.
var spot_prep_searches: int = 0
## Order counters, for the room gate that a route was never cut down to a stub.
## They count what a squad order hands each man at the moment it is given.
var order_squads: int = 0
var order_routes_short: int = 0
var order_men: int = 0
var order_men_noroute: int = 0
var order_men_stub: int = 0
## Stub routes that one search from where the man stood turned into a real route.
var order_men_stub_fixed: int = 0
## Men who took their own slot instead of a cover spot further from the point.
var order_men_slot_fallback: int = 0
## Stand points pushed past the cover distance band to stay on the right side.
var stand_point_relaxed: int = 0
## Stand points where nothing free sat on the cover's side at all, so the cell
## centre answer was used after all.
var stand_point_fallback: int = 0
var order_squads_one_point: int = 0
const COLS: int = 128
const ROWS: int = 72
## Slight greedy bias trims A* expansions on the large maps; paths still route
## through doors and around every blocked cell.
const ASTAR_WEIGHT: float = 2.0
## The eight grid steps, east, west, south, north, then the four diagonals in
## the same order the search has always taken them. Tables keep the inner loop
## free of a match on every cell it expands.
const DIR_COUNT = 8
const DIR_X = [1, -1, 0, 0, 1, 1, -1, -1]
const DIR_Y = [0, 0, 1, -1, 1, -1, 1, -1]
const DIR_DIAG = [0, 0, 0, 0, 1, 1, 1, 1]
const DIR_COST = [1.0, 1.0, 1.0, 1.0, 1.41421356, 1.41421356, 1.41421356, 1.41421356]

var cols: int = COLS
var rows: int = ROWS
var world_w: float = CF.WORLD_W
var world_h: float = CF.WORLD_H
var blocked: PackedByteArray = PackedByteArray()
var for_tank: bool = false
var _heap_i: Array[int] = []
var _heap_f: Array[float] = []
var _hpos: PackedInt32Array = PackedInt32Array()
var _g: PackedFloat32Array = PackedFloat32Array()
var _f: PackedFloat32Array = PackedFloat32Array()
var _came: PackedInt32Array = PackedInt32Array()
var _closed: PackedByteArray = PackedByteArray()
var _open_flag: PackedByteArray = PackedByteArray()
var _touched: Array[int] = []
## Grand battles opt in to the faster grid line check and weighted A*. Small
## battles keep the original search so their deterministic outcomes do not move.
var fast_mode: bool = false
## Tunable for very large grids (Grand Citadel is 820 x 820 cells). Small and
## medium maps keep the original values.
var fast_weight: float = ASTAR_WEIGHT
var fast_guard: int = 1800
var last_found: bool = false
## Paths found here, kept by start cell and end cell. Dropped whole on any grid change.
var path_cache: Dictionary = {}
var path_cache_hits: int = 0
## Crossings open to this class on a river map. The 100 px coarse guide grid
## cannot see a 30 px gap by its cell centres, so long routes between the two
## banks are joined through these portal points on the fine grid.
var river_portals: Array = []
const PATH_CACHE_MAX: int = 512
var last_expanded: int = 0
var last_reset_us: int = 0
var last_astar_us: int = 0
var last_tail_us: int = 0

func build(world: RefCounted, p_for_tank: bool) -> void:
	path_cache.clear()
	path_cache_hits = 0
	river_portals.clear()
	for_tank = p_for_tank
	var ww_v: Variant = world.get("world_w")
	var wh_v: Variant = world.get("world_h")
	world_w = float(ww_v) if ww_v != null else CF.WORLD_W
	world_h = float(wh_v) if wh_v != null else CF.WORLD_H
	cols = maxi(1, int(ceil(world_w / cell_size)))
	rows = maxi(1, int(ceil(world_h / cell_size)))
	blocked.resize(cols * rows)
	blocked.fill(0)
	var obstacles: Array[Rect2] = []
	for c in world.covers:
		if bool(c["crushed"]):
			continue
		if not bool(c["blocks_move"]):
			continue
		if for_tank and bool(c["tank_crush"]):
			continue
		obstacles.append((c["rect"] as Rect2).grow(16.0 if for_tank else 7.0))
	var ridge_b: Variant = world.get("ridge_barriers")
	if ridge_b is Array:
		for rb in (ridge_b as Array):
			obstacles.append((rb as Rect2).grow(16.0 if for_tank else 7.0))
	var river_b: Variant = world.get("river_nav_tank" if for_tank else "river_nav_inf")
	if river_b is Array:
		for wb in (river_b as Array):
			obstacles.append((wb as Rect2).grow(16.0 if for_tank else 7.0))
	if not for_tank:
		var blds_v: Variant = world.get("buildings")
		var buildings: Array = blds_v if blds_v is Array else [world.get("building")]
		for b in buildings:
			if b == null:
				continue
			for r in b.movement_blockers(0):
				obstacles.append((r as Rect2).grow(4.0))
			# Upper-floor objects share XY footprint only when walls are also intact;
			# adding floor-1 furniture would wrongly block ground-floor rooms.
	for r in obstacles:
		_mark_rect(r)
	var cross_v: Variant = world.get("crossings")
	if cross_v is Array:
		for cv in (cross_v as Array):
			var cd: Dictionary = cv as Dictionary
			var ckind: String = String(cd.get("kind", ""))
			if for_tank and ckind != "road_bridge" and ckind != "ford":
				continue
			river_portals.append({"name": String(cd.get("name", "")), "gap": cd.get("gap", Rect2()), "west": cd.get("start", Vector2.ZERO), "east": cd.get("target", Vector2.ZERO)})
	if cols >= 600:
		_build_coarse()
		# Allocate the search arrays once at load, not during the first path.
		var ncell_pre: int = cols * rows
		_g.resize(ncell_pre); _f.resize(ncell_pre); _came.resize(ncell_pre)
		_closed.resize(ncell_pre); _open_flag.resize(ncell_pre)
		_g.fill(1.0e20); _f.fill(1.0e20); _came.fill(-1)
		_closed.fill(0); _open_flag.fill(0)
		_hpos.resize(ncell_pre); _hpos.fill(-1)

func _mark_rect(r: Rect2) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var x0: int = clampi(int(floor(r.position.x / cell_size)), 0, cols - 1)
	var x1: int = clampi(int(floor((r.end.x - 0.001) / cell_size)), 0, cols - 1)
	var y0: int = clampi(int(floor(r.position.y / cell_size)), 0, rows - 1)
	var y1: int = clampi(int(floor((r.end.y - 0.001) / cell_size)), 0, rows - 1)
	for cy in range(y0, y1 + 1):
		var row: int = cy * cols
		for cx in range(x0, x1 + 1):
			blocked[row + cx] = 1

func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x / cell_size)), 0, cols - 1), clampi(int(floor(p.y / cell_size)), 0, rows - 1))

func _idx(c: Vector2i) -> int:
	return c.y * cols + c.x

func _center(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * cell_size, (float(c.y) + 0.5) * cell_size)

func _clamp_world(p: Vector2, margin: float) -> Vector2:
	return Vector2(clampf(p.x, margin, world_w - margin), clampf(p.y, margin, world_h - margin))

func is_cell_blocked(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows:
		return true
	return blocked[_idx(c)] != 0

func is_blocked_point(p: Vector2) -> bool:
	if p.x < 0.0 or p.y < 0.0 or p.x >= world_w or p.y >= world_h:
		return true
	return is_cell_blocked(_cell_of(p))

func nearest_free_cell(c: Vector2i, max_ring: int = 12) -> Vector2i:
	c = Vector2i(clampi(c.x, 0, cols - 1), clampi(c.y, 0, rows - 1))
	if not is_cell_blocked(c):
		return c
	for ring in range(1, max_ring + 1):
		var best: Vector2i = c
		var best_d: float = 999999.0
		var found: bool = false
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var n: Vector2i = Vector2i(c.x + dx, c.y + dy)
				if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows:
					continue
				if blocked[_idx(n)] == 0:
					found = true
					var d: float = float(dx * dx + dy * dy)
					if d < best_d:
						best_d = d
						best = n
		if found:
			return best
	return c

func nearest_free_world(p: Vector2) -> Vector2:
	return _center(nearest_free_cell(_cell_of(p)))

## Nearest free cell centre to p whose centre stays inside the world margin a
## moving man is clamped to. A cell centre outside that margin is pulled into
## the margin on the first move step and can land in a blocked cell.
func nearest_free_world_inside(p: Vector2, margin: float) -> Vector2:
	var c: Vector2i = _cell_of(p)
	c = Vector2i(clampi(c.x, 0, cols - 1), clampi(c.y, 0, rows - 1))
	for ring in range(0, 24):
		var best: Vector2i = Vector2i(-1, -1)
		var best_d: float = 999999.0
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var n: Vector2i = Vector2i(c.x + dx, c.y + dy)
				if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows:
					continue
				if blocked[_idx(n)] != 0:
					continue
				var ctr: Vector2 = _center(n)
				if ctr.x < margin or ctr.y < margin or ctr.x > world_w - margin or ctr.y > world_h - margin:
					continue
				var d: float = float(dx * dx + dy * dy)
				if d < best_d:
					best_d = d
					best = n
		if best.x >= 0:
			return _center(best)
	return nearest_free_world(p)

## True when a man can walk the straight line from a to b.
## A man standing inside a blocked cell cannot start a walk at all. The line
## test below begins at the cell he stands in and never judges it, so a search
## started from inside a wall used to return one point straight across the
## buildings between him and his target. That straight line was then given to
## every man of his squad. A blocked start now goes to the grid search, which
## leaves from the nearest free cell.
func _straight_walkable(a: Vector2, b: Vector2) -> bool:
	if is_blocked_point(a):
		return false
	return _line_clear(a, b)

## Grid traversal line check (Amanatides and Woo). Visits only the cells the
## segment crosses, so long checks stay fast on the 256 x 144 Twin Valley grid.
func _line_clear(a: Vector2, b: Vector2) -> bool:
	if not fast_mode:
		var d0: Vector2 = b - a
		var len0: float = d0.length()
		if len0 < 0.001:
			return true
		var steps0: int = maxi(1, int(ceil(len0 / 4.5)))
		for i in range(1, steps0):
			var p0: Vector2 = a + d0 * (float(i) / float(steps0))
			if is_blocked_point(p0):
				return false
		return true
	var d: Vector2 = b - a
	if absf(d.x) < 0.001 and absf(d.y) < 0.001:
		return true
	# Locals for the inner loop: this runs for every line check the order and
	# sight code makes, so keep member reads out of it.
	var cs: float = cell_size
	var cn: int = cols
	var rn: int = rows
	var blk: PackedByteArray = blocked
	var cx: int = clampi(int(floor(a.x / cs)), 0, cn - 1)
	var cy: int = clampi(int(floor(a.y / cs)), 0, rn - 1)
	var ex: int = clampi(int(floor(b.x / cs)), 0, cn - 1)
	var ey: int = clampi(int(floor(b.y / cs)), 0, rn - 1)
	var sx: int = 0
	var sy: int = 0
	var tmaxx: float = INF
	var tmaxy: float = INF
	var tdelx: float = INF
	var tdely: float = INF
	if d.x > 0.0:
		sx = 1
		tmaxx = (float(cx + 1) * cs - a.x) / d.x
		tdelx = cs / d.x
	elif d.x < 0.0:
		sx = -1
		tmaxx = (float(cx) * cs - a.x) / d.x
		tdelx = -cs / d.x
	if d.y > 0.0:
		sy = 1
		tmaxy = (float(cy + 1) * cs - a.y) / d.y
		tdely = cs / d.y
	elif d.y < 0.0:
		sy = -1
		tmaxy = (float(cy) * cs - a.y) / d.y
		tdely = -cs / d.y
	var guard: int = 0
	var max_guard: int = cn + rn + 8
	while (cx != ex or cy != ey) and guard < max_guard:
		guard += 1
		if tmaxx < tmaxy:
			cx += sx
			tmaxx += tdelx
			if cx < 0 or cx >= cn:
				return false
			if (cx != ex or cy != ey) and blk[cy * cn + cx] != 0:
				return false
		elif tmaxy < tmaxx:
			cy += sy
			tmaxy += tdely
			if cy < 0 or cy >= rn:
				return false
			if (cx != ex or cy != ey) and blk[cy * cn + cx] != 0:
				return false
		else:
			var nx: int = cx + sx
			var ny: int = cy + sy
			if nx < 0 or nx >= cn or ny < 0 or ny >= rn:
				return false
			if blk[cy * cn + nx] != 0 or blk[ny * cn + cx] != 0:
				return false
			cx = nx
			cy = ny
			tmaxx += tdelx
			tmaxy += tdely
			if (cx != ex or cy != ey) and blk[cy * cn + cx] != 0:
				return false
	return cx == ex and cy == ey

func is_clear_path(a: Vector2, b: Vector2) -> bool:
	return _line_clear(a, b)

func _heap_push(idx: int, fval: float) -> void:
	_heap_i.append(idx)
	_heap_f.append(fval)
	var ci: int = _heap_i.size() - 1
	while ci > 0:
		var pi: int = (ci - 1) / 2
		if _heap_f[pi] <= _heap_f[ci]:
			break
		var ti: int = _heap_i[pi]
		var tf: float = _heap_f[pi]
		_heap_i[pi] = _heap_i[ci]
		_heap_f[pi] = _heap_f[ci]
		_heap_i[ci] = ti
		_heap_f[ci] = tf
		ci = pi

func _heap_pop() -> int:
	var top: int = _heap_i[0]
	var last_i: int = _heap_i.size() - 1
	_heap_i[0] = _heap_i[last_i]
	_heap_f[0] = _heap_f[last_i]
	_heap_i.pop_back()
	_heap_f.pop_back()
	var n: int = _heap_i.size()
	var pi: int = 0
	while true:
		var l: int = pi * 2 + 1
		var r: int = l + 1
		var sm: int = pi
		if l < n and _heap_f[l] < _heap_f[sm]:
			sm = l
		if r < n and _heap_f[r] < _heap_f[sm]:
			sm = r
		if sm == pi:
			break
		var ti: int = _heap_i[pi]
		var tf: float = _heap_f[pi]
		_heap_i[pi] = _heap_i[sm]
		_heap_f[pi] = _heap_f[sm]
		_heap_i[sm] = ti
		_heap_f[sm] = tf
		pi = sm
	return top

## Very large grids (Grand Citadel) use a 100 px coarse guide grid for the
## long part of a trip, then join short legs with the fine grid. This keeps
## cross-map pathfinding fast while doors and streets still use 10 px cells.
const HUGE_CELL: float = 100.0
var coarse_cols: int = 0
var coarse_rows: int = 0
var coarse_blocked: PackedByteArray = PackedByteArray()
var coarse_main: PackedByteArray = PackedByteArray()
var coarse_edge_mask: PackedByteArray = PackedByteArray()
## Landmass id per coarse cell, from one 4-direction flood over the coarse grid.
## River water cells are blocked, so that flood cannot cross the river: two
## cells with the same id are on the same bank, and a route between them never
## needs a river portal. 0 is a blocked or unlabelled cell, and COARSE_BANK_MAX
## means "id not known", which falls back to the portal search.
const COARSE_BANK_MAX: int = 250
var coarse_bank: PackedByteArray = PackedByteArray()
const _NDX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
const _NDY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]
const _NCST: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.41421356, 1.41421356, 1.41421356, 1.41421356]

func _coarse_center(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * HUGE_CELL, (float(c.y) + 0.5) * HUGE_CELL)

## Sample a 100 px grid on top of the fine grid. A coarse node is open when
## its centre fine cell is free. The main network is the 4-directional coarse
## component connected to the central road; it leaves out isolated building
## interiors, so coarse endpoints always snap to a street the fine grid can
## reach. Edge validity is checked with the fine line test during A*.
func _coarse_flood_from(p_seed: Vector2i) -> void:
	var stack: Array[Vector2i] = [p_seed]
	coarse_main[p_seed.y * coarse_cols + p_seed.x] = 1
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		var cc: Vector2 = _coarse_center(c)
		for dd in dirs:
			var n: Vector2i = c + dd
			if n.x < 0 or n.y < 0 or n.x >= coarse_cols or n.y >= coarse_rows:
				continue
			var ni: int = n.y * coarse_cols + n.x
			if coarse_blocked[ni] != 0 or coarse_main[ni] != 0:
				continue
			if _line_clear(cc, _coarse_center(n)):
				coarse_main[ni] = 1
				stack.append(n)

## Label every coarse cell with the bank it stands on. The cells along each
## river crossing are masked out first, so the flood cannot step over a bridge
## and call both sides one bank. The flood never hops water either, so equal
## ids always mean one bank you can reach without a crossing. A blocked cell
## inside a building then takes the id of the land around it, which is where
## the men in that building stand.
func _coarse_label_banks() -> void:
	var count: int = coarse_cols * coarse_rows
	coarse_bank.resize(count)
	coarse_bank.fill(0)
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(count)
	for i in range(count):
		mask[i] = coarse_blocked[i]
	for pv in river_portals:
		var pv_w: Vector2 = pv["west"]
		var pv_e: Vector2 = pv["east"]
		var steps: int = maxi(1, int(pv_w.distance_to(pv_e) / 20.0))
		for si in range(steps + 1):
			var pt: Vector2 = pv_w.lerp(pv_e, float(si) / float(steps))
			var pc: Vector2i = _coarse_cell_of(pt)
			mask[pc.y * coarse_cols + pc.x] = 1
	var label: int = 1
	var stack: Array[int] = []
	for i in range(count):
		if mask[i] != 0 or coarse_bank[i] != 0:
			continue
		if label > COARSE_BANK_MAX:
			label = COARSE_BANK_MAX
		coarse_bank[i] = label
		stack.clear()
		stack.append(i)
		while not stack.is_empty():
			var cur: int = stack.pop_back()
			var ccy: int = cur / coarse_cols
			var ccx: int = cur % coarse_cols
			var cc: Vector2 = _coarse_center(Vector2i(ccx, ccy))
			for di in range(4):
				var nx: int = ccx + _NDX[di]
				var ny: int = ccy + _NDY[di]
				if nx < 0 or ny < 0 or nx >= coarse_cols or ny >= coarse_rows:
					continue
				var ni: int = ny * coarse_cols + nx
				if mask[ni] != 0 or coarse_bank[ni] != 0:
					continue
				if not _line_clear(cc, _coarse_center(Vector2i(nx, ny))):
					continue
				coarse_bank[ni] = label
				stack.append(ni)
		label += 1
	# A room, a doorway or a courtyard is a blocked coarse cell inside one bank,
	# so it takes the id most of its open neighbours carry. Repeat, so a cell
	# deep inside a big building reaches the land around the building.
	var changed: bool = true
	var passes: int = 0
	while changed and passes < 40:
		changed = false
		passes += 1
		for cy in range(coarse_rows):
			for cx in range(coarse_cols):
				var ci: int = cy * coarse_cols + cx
				if coarse_bank[ci] != 0 or mask[ci] != 0:
					continue
				var best_lab: int = 0
				var best_n: int = 0
				for di in range(8):
					var nx3: int = cx + _NDX[di]
					var ny3: int = cy + _NDY[di]
					if nx3 < 0 or ny3 < 0 or nx3 >= coarse_cols or ny3 >= coarse_rows:
						continue
					var l3: int = coarse_bank[ny3 * coarse_cols + nx3]
					if l3 <= 0 or l3 >= COARSE_BANK_MAX:
						continue
					var n3: int = 0
					for dj in range(8):
						var mx: int = cx + _NDX[dj]
						var my: int = cy + _NDY[dj]
						if mx < 0 or my < 0 or mx >= coarse_cols or my >= coarse_rows:
							continue
						if coarse_bank[my * coarse_cols + mx] == l3:
							n3 += 1
					if n3 > best_n:
						best_n = n3
						best_lab = l3
				if best_lab != 0:
					coarse_bank[ci] = best_lab
					changed = true

func _coarse_bank_of(p: Vector2) -> int:
	if coarse_cols <= 0 or coarse_bank.size() != coarse_cols * coarse_rows:
		return 0
	var c: Vector2i = _coarse_cell_of(p)
	var own: int = coarse_bank[c.y * coarse_cols + c.x]
	if own > 0 and own < COARSE_BANK_MAX:
		return own
	for ring in range(1, 5):
		var best: int = 0
		var best_d: float = 1.0e20
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var n: Vector2i = Vector2i(c.x + dx, c.y + dy)
				if n.x < 0 or n.y < 0 or n.x >= coarse_cols or n.y >= coarse_rows:
					continue
				var lab: int = coarse_bank[n.y * coarse_cols + n.x]
				if lab <= 0 or lab >= COARSE_BANK_MAX:
					continue
				var nctr: Vector2 = _coarse_center(n)
				var d: float = p.distance_squared_to(nctr)
				if d < best_d and _line_clear(p, nctr):
					best_d = d
					best = lab
		if best != 0:
			return best
	return 0

func _build_coarse() -> void:
	coarse_cols = maxi(1, int(ceil(world_w / HUGE_CELL)))
	coarse_rows = maxi(1, int(ceil(world_h / HUGE_CELL)))
	var count: int = coarse_cols * coarse_rows
	coarse_blocked.resize(count)
	coarse_main.resize(count)
	coarse_main.fill(0)
	for cy in range(coarse_rows):
		for cx in range(coarse_cols):
			var fc: Vector2i = _cell_of(_coarse_center(Vector2i(cx, cy)))
			var ci_b: int = cy * coarse_cols + cx
			coarse_blocked[ci_b] = 1 if blocked[_idx(fc)] != 0 else 0
			# A wall or cover change can join or split two banks, so drop the
			# label here and let the portal search cover this area.
			if coarse_bank.size() == coarse_cols * coarse_rows:
				coarse_bank[ci_b] = 0
	var seed: Vector2i = _coarse_cell_of(Vector2(world_w * 0.5, world_h * 0.5))
	if coarse_blocked[seed.y * coarse_cols + seed.x] != 0:
		seed = _coarse_nearest_free(seed, 4)
	if seed.x < 0:
		return
	var prev_fast: bool = fast_mode
	fast_mode = true
	_coarse_flood_from(seed)
	# On a river map the coarse flood from the map centre cannot cross the water
	# at a 30 px gap, so every other open coarse component (the far bank and
	# every street on it) is marked as a main component too. Cross-bank trips
	# are joined through river_portals above.
	if not river_portals.is_empty():
		for cy in range(coarse_rows):
			for cx in range(coarse_cols):
				var ci0: int = cy * coarse_cols + cx
				if coarse_blocked[ci0] == 0 and coarse_main[ci0] == 0:
					_coarse_flood_from(Vector2i(cx, cy))
	coarse_edge_mask.resize(count)
	coarse_edge_mask.fill(0)
	for cy in range(coarse_rows):
		for cx in range(coarse_cols):
			var ci: int = cy * coarse_cols + cx
			if coarse_main[ci] == 0:
				continue
			var cc2: Vector2 = _coarse_center(Vector2i(cx, cy))
			var mask: int = 0
			for di in range(8):
				var nx2: int = cx + _NDX[di]
				var ny2: int = cy + _NDY[di]
				if nx2 < 0 or ny2 < 0 or nx2 >= coarse_cols or ny2 >= coarse_rows:
					continue
				var ni2: int = ny2 * coarse_cols + nx2
				if coarse_blocked[ni2] != 0 or coarse_main[ni2] == 0:
					continue
				if di >= 4 and (coarse_blocked[cy * coarse_cols + nx2] != 0 or coarse_blocked[ny2 * coarse_cols + cx] != 0):
					continue
				if _line_clear(cc2, _coarse_center(Vector2i(nx2, ny2))):
					mask |= (1 << di)
			coarse_edge_mask[ci] = mask
	_coarse_label_banks()
	fast_mode = prev_fast

## Rebuild the blocked cells and coarse links near a changed wall or cover.
## Used on Grand Citadel so a breach or collapse never triggers a full 600 ms
## rebuild during a battle.
func update_region(world: RefCounted, region: Rect2, p_for_tank: bool) -> void:
	if blocked.size() != cols * rows or not region.has_area():
		return
	# Any change of a blocked cell makes every kept path suspect.
	path_cache.clear()
	var grow: float = 16.0 if p_for_tank else 7.0
	var clear: Rect2 = region.grow(42.0).intersection(Rect2(0.0, 0.0, world_w, world_h))
	if not clear.has_area():
		return
	var x0: int = clampi(int(floor(clear.position.x / cell_size)), 0, cols - 1)
	var x1: int = clampi(int(floor((clear.end.x - 0.001) / cell_size)), 0, cols - 1)
	var y0: int = clampi(int(floor(clear.position.y / cell_size)), 0, rows - 1)
	var y1: int = clampi(int(floor((clear.end.y - 0.001) / cell_size)), 0, rows - 1)
	for cy in range(y0, y1 + 1):
		var row: int = cy * cols
		for cx in range(x0, x1 + 1):
			blocked[row + cx] = 0
	var obstacles: Array[Rect2] = []
	for c in world.covers:
		if bool(c["crushed"]) or not bool(c["blocks_move"]):
			continue
		if p_for_tank and bool(c["tank_crush"]):
			continue
		var gr: Rect2 = (c["rect"] as Rect2).grow(grow)
		if gr.intersects(clear):
			obstacles.append(gr)
	if not p_for_tank:
		var blds_v: Variant = world.get("buildings")
		var buildings: Array = blds_v if blds_v is Array else [world.get("building")]
		for b in buildings:
			if b == null or not (b.rect as Rect2).grow(40.0).intersects(clear):
				continue
			for r in b.movement_blockers(0):
				var rg: Rect2 = (r as Rect2).grow(4.0)
				if rg.intersects(clear):
					obstacles.append(rg)
	for r in obstacles:
		_mark_rect(r)
	if coarse_cols > 0:
		var ex: float = 160.0
		var cx0: int = clampi(int(floor((clear.position.x - ex) / HUGE_CELL)), 0, coarse_cols - 1)
		var cx1: int = clampi(int(floor((clear.end.x + ex) / HUGE_CELL)), 0, coarse_cols - 1)
		var cy0: int = clampi(int(floor((clear.position.y - ex) / HUGE_CELL)), 0, coarse_rows - 1)
		var cy1: int = clampi(int(floor((clear.end.y + ex) / HUGE_CELL)), 0, coarse_rows - 1)
		for cy in range(cy0, cy1 + 1):
			for cx in range(cx0, cx1 + 1):
				var fc: Vector2i = _cell_of(_coarse_center(Vector2i(cx, cy)))
				coarse_blocked[cy * coarse_cols + cx] = 1 if blocked[_idx(fc)] != 0 else 0
		var prev_fast: bool = fast_mode
		fast_mode = true
		for cy in range(cy0, cy1 + 1):
			for cx in range(cx0, cx1 + 1):
				var ci: int = cy * coarse_cols + cx
				if coarse_main[ci] == 0:
					continue
				var cc2: Vector2 = _coarse_center(Vector2i(cx, cy))
				var mask: int = 0
				for di in range(8):
					var nx2: int = cx + _NDX[di]
					var ny2: int = cy + _NDY[di]
					if nx2 < 0 or ny2 < 0 or nx2 >= coarse_cols or ny2 >= coarse_rows:
						continue
					var ni2: int = ny2 * coarse_cols + nx2
					if coarse_blocked[ni2] != 0 or coarse_main[ni2] == 0:
						continue
					if di >= 4 and (coarse_blocked[cy * coarse_cols + nx2] != 0 or coarse_blocked[ny2 * coarse_cols + cx] != 0):
						continue
					if _line_clear(cc2, _coarse_center(Vector2i(nx2, ny2))):
						mask |= (1 << di)
				coarse_edge_mask[ci] = mask
		fast_mode = prev_fast

func _coarse_cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x / HUGE_CELL)), 0, coarse_cols - 1), clampi(int(floor(p.y / HUGE_CELL)), 0, coarse_rows - 1))

func _coarse_nearest_free(c: Vector2i, max_ring: int = 7) -> Vector2i:
	c = Vector2i(clampi(c.x, 0, coarse_cols - 1), clampi(c.y, 0, coarse_rows - 1))
	if coarse_blocked[c.y * coarse_cols + c.x] == 0:
		return c
	for ring in range(1, max_ring + 1):
		var best: Vector2i = Vector2i(-1, -1)
		var best_d: float = 999999.0
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var n: Vector2i = Vector2i(c.x + dx, c.y + dy)
				if n.x < 0 or n.y < 0 or n.x >= coarse_cols or n.y >= coarse_rows:
					continue
				if coarse_blocked[n.y * coarse_cols + n.x] == 0:
					var d: float = float(dx * dx + dy * dy)
					if d < best_d:
						best_d = d
						best = n
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

func _coarse_nearest_main(c: Vector2i, max_ring: int = 14) -> Vector2i:
	c = Vector2i(clampi(c.x, 0, coarse_cols - 1), clampi(c.y, 0, coarse_rows - 1))
	for ring in range(0, max_ring + 1):
		var best: Vector2i = Vector2i(-1, -1)
		var best_d: float = 999999.0
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var n: Vector2i = Vector2i(c.x + dx, c.y + dy)
				if n.x < 0 or n.y < 0 or n.x >= coarse_cols or n.y >= coarse_rows:
					continue
				if coarse_main[n.y * coarse_cols + n.x] != 0 and coarse_blocked[n.y * coarse_cols + n.x] == 0:
					var d: float = float(dx * dx + dy * dy)
					if d < best_d:
						best_d = d
						best = n
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

func _huge_leg(from_p: Vector2, to_p: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	if from_p.distance_to(to_p) <= 1.0:
		out.append(to_p)
		return out
	var leg: PackedVector2Array = _find_path_huge_direct(from_p, to_p)
	if not last_found or leg.size() == 0 or leg[leg.size() - 1].distance_to(to_p) > 28.0:
		return PackedVector2Array()
	return leg

func _find_path_huge(start: Vector2, end: Vector2) -> PackedVector2Array:
	var direct: PackedVector2Array = _find_path_huge_direct(start, end)
	if last_found and direct.size() > 0 and direct[direct.size() - 1].distance_to(end) <= 28.0:
		return direct
	if river_portals.is_empty():
		return direct
	# A man on the same bank as his target never needed a crossing, so every
	# portal leg below would lose on distance. Answer as if there were none.
	var start_bank: int = _coarse_bank_of(start)
	if start_bank != 0 and start_bank == _coarse_bank_of(end):
		return direct
	var best: PackedVector2Array = PackedVector2Array()
	var best_cost: float = 1.0e20
	for pv in river_portals:
		var pw: Vector2 = pv["west"]
		var pe: Vector2 = pv["east"]
		for orient in range(2):
			var a: Vector2 = pw if orient == 0 else pe
			var b: Vector2 = pe if orient == 0 else pw
			if not _line_clear(a, b):
				continue
			var leg1: PackedVector2Array = _huge_leg(start, a)
			if leg1.size() == 0:
				continue
			var leg2: PackedVector2Array = _huge_leg(b, end)
			if leg2.size() == 0:
				continue
			var cand: PackedVector2Array = PackedVector2Array()
			var prev: Vector2 = start
			var cost: float = 0.0
			for q in leg1:
				cand.append(q)
				cost += prev.distance_to(q)
				prev = q
			if prev.distance_to(b) > 1.0:
				cand.append(b)
				cost += prev.distance_to(b)
				prev = b
			for q in leg2:
				if prev.distance_to(q) > 0.5:
					cand.append(q)
					cost += prev.distance_to(q)
					prev = q
			if prev.distance_to(end) > 1.0:
				cand.append(end)
				cost += prev.distance_to(end)
			if cost < best_cost:
				best_cost = cost
				best = cand
	if best.size() > 0:
		last_found = true
		return best
	last_found = false
	return PackedVector2Array()

func _find_path_huge_direct(start: Vector2, end: Vector2) -> PackedVector2Array:
	if start.distance_to(end) <= 450.0:
		return _astar_fine_large(start, end, 4.0 if fast_mode else fast_weight, 2400)
	if coarse_cols <= 0:
		return _astar_fine_large(start, end, fast_weight, fast_guard)
	var sc: Vector2i = _coarse_nearest_main(_coarse_cell_of(start))
	var ec: Vector2i = _coarse_nearest_main(_coarse_cell_of(end))
	if sc.x < 0 or ec.x < 0:
		return _astar_fine_large(start, end, fast_weight, fast_guard)
	var _ct0: int = Time.get_ticks_usec()
	var count: int = coarse_cols * coarse_rows
	var cg: PackedFloat32Array = PackedFloat32Array()
	var cf: PackedFloat32Array = PackedFloat32Array()
	var ccame: PackedInt32Array = PackedInt32Array()
	var cclosed: PackedByteArray = PackedByteArray()
	cg.resize(count); cg.fill(1.0e20)
	cf.resize(count); cf.fill(1.0e20)
	ccame.resize(count); ccame.fill(-1)
	cclosed.resize(count); cclosed.fill(0)
	var sidx: int = sc.y * coarse_cols + sc.x
	var eidx: int = ec.y * coarse_cols + ec.x
	_heap_i.clear()
	_heap_f.clear()
	var hweight: float = 2.0
	cg[sidx] = 0.0
	cf[sidx] = _heuristic(sc, ec) * hweight
	_heap_push(sidx, cf[sidx])
	var found: bool = false
	var guard: int = 0
	var max_guard: int = 2400
	while _heap_i.size() > 0 and guard < max_guard:
		guard += 1
		var cur: int = _heap_pop()
		if cclosed[cur] != 0:
			continue
		cclosed[cur] = 1
		if cur == eidx:
			found = true
			break
		var cx: int = cur % coarse_cols
		var cy: int = cur / coarse_cols
		var emask: int = coarse_edge_mask[cur]
		for dir_i in range(8):
			if (emask & (1 << dir_i)) == 0:
				continue
			var nx: int = cx + _NDX[dir_i]
			var ny: int = cy + _NDY[dir_i]
			var ni: int = ny * coarse_cols + nx
			if cclosed[ni] != 0:
				continue
			var tentative: float = cg[cur] + _NCST[dir_i]
			if tentative >= cg[ni]:
				continue
			var hx_c: int = nx - ec.x
			if hx_c < 0:
				hx_c = -hx_c
			var hy_c: int = ny - ec.y
			if hy_c < 0:
				hy_c = -hy_c
			var hc: float = float(maxi(hx_c, hy_c)) + 0.41421356 * float(mini(hx_c, hy_c))
			ccame[ni] = cur
			cg[ni] = tentative
			cf[ni] = tentative + hc * hweight
			_heap_push(ni, cf[ni])
	last_astar_us = Time.get_ticks_usec() - _ct0
	if not found:
		return _astar_fine_large(start, end, fast_weight, fast_guard)
	var cells_rev: Array[Vector2i] = []
	var n: int = eidx
	var safety: int = 0
	while n != -1 and safety < 12000:
		safety += 1
		cells_rev.append(Vector2i(n % coarse_cols, n / coarse_cols))
		if n == sidx:
			break
		n = ccame[n]
	cells_rev.reverse()
	var cpts: Array[Vector2] = []
	cpts.append(_coarse_center(cells_rev[0]))
	for ci in range(1, cells_rev.size()):
		var dir: Vector2i = cells_rev[ci] - cells_rev[ci - 1]
		if ci == cells_rev.size() - 1 or (cells_rev[ci + 1] - cells_rev[ci]) != dir:
			cpts.append(_coarse_center(cells_rev[ci]))
	var out: PackedVector2Array = PackedVector2Array()
	var p0: Vector2 = cpts[0]
	if _line_clear(start, p0):
		out.append(p0)
	else:
		var leg: PackedVector2Array = _astar_fine_large(start, p0, 2.0, 1800)
		if not last_found:
			return _astar_fine_large(start, end, fast_weight, fast_guard)
		for lp in leg:
			out.append(lp)
	for ci in range(1, cpts.size()):
		out.append(cpts[ci])
	var from2: Vector2 = out[out.size() - 1]
	if from2.distance_to(end) > 1.0:
		if _line_clear(from2, end):
			out.append(end)
		else:
			var leg2: PackedVector2Array = _astar_fine_large(from2, end, 2.0, 2600)
			if not last_found:
				return _astar_fine_large(start, end, fast_weight, fast_guard)
			for lp in leg2:
				if out[out.size() - 1].distance_to(lp) > 0.5:
					out.append(lp)
	last_found = true
	return out

## Returns waypoints after start, ending at end (or the nearest free point to the goal).
## A found path is kept under the start cell and the end cell, so a squad that
## asks for the same trip again does not search the grid again. The cache is
## dropped whole when any blocked cell changes.
## from_cap is true only for a search that starts a fresh squad order, so only
## that search takes from the order cap of searches per tick. The cell budget is
## different: every search spends it, fresh or correction, because a correction
## costs the same to scan as a fresh route.
## While serve_always is true every search passes the budget check: it is set
## only while the first man of an order is routed, because he is always served.
## His searches still charge their cells to the budget.
## A refused or failed search returns empty and the caller is expected to ask
## again later.
func find_path(start: Vector2, end: Vector2, from_cap: bool = false) -> PackedVector2Array:
	if from_cap and gate_on:
		if tick_search_left <= 0:
			gate_refused += 1
			return PackedVector2Array()
		tick_search_left -= 1
	if budget_on and not serve_always:
		if cells_left <= 0:
			cells_refused += 1
			return PackedVector2Array()
	find_calls += 1
	var out: PackedVector2Array = PackedVector2Array()
	start = _clamp_world(start, 12.0)
	end = _clamp_world(end, 12.0)
	if _straight_walkable(start, end):
		out.append(end)
		last_found = true
		return out
	var sc: Vector2i = nearest_free_cell(_cell_of(start))
	var ec: Vector2i = nearest_free_cell(_cell_of(end))
	var fast_bit: int = 1 if fast_mode else 0
	var key: int = (((sc.y * cols + sc.x) << 20) | (ec.y * cols + ec.x)) | (fast_bit << 40)
	if path_cache.has(key):
		var hit: PackedVector2Array = _cached_for(path_cache[key], start, end)
		if hit.size() > 0:
			path_cache_hits += 1
			last_found = true
			return hit
		path_cache.erase(key)
	var found: PackedVector2Array = PackedVector2Array()
	if fast_mode and cols >= 600:
		found = _find_path_huge(start, end)
	else:
		var hweight_now: float = fast_weight if fast_mode else 1.0
		var guard_now: int = fast_guard if fast_mode else maxi(30000, cols * rows * 2)
		found = _astar_fine(start, end, hweight_now, guard_now)
	if budget_on:
		cells_spent += last_expanded
		cells_left -= last_expanded
	if found.size() > 1 and last_found:
		if path_cache.size() >= PATH_CACHE_MAX:
			path_cache.clear()
		path_cache[key] = found
	return found

## A cached path is only used when the man can still walk to its first point
## and its last point still reaches the place he was sent to.
func _cached_for(cached: PackedVector2Array, start: Vector2, end: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	if cached.size() == 0:
		return out
	if not _line_clear(start, cached[0]):
		return out
	out.append(cached[0])
	for i in range(1, cached.size()):
		out.append(cached[i])
	if out[out.size() - 1].distance_to(end) > 1.0:
		if not _line_clear(out[out.size() - 1], end):
			return PackedVector2Array()
		out.append(end)
	return out

func _astar_fine(start: Vector2, end: Vector2, hweight: float, max_guard: int) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	if _straight_walkable(start, end):
		out.append(end)
		last_found = true
		return out
	var sc: Vector2i = nearest_free_cell(_cell_of(start))
	var ec: Vector2i = nearest_free_cell(_cell_of(end))
	if sc == ec:
		out.append(_center(ec))
		last_found = true
		return out
	var start_i: int = _idx(sc)
	var end_i: int = _idx(ec)
	var _t0: int = Time.get_ticks_usec()
	var count: int = cols * rows
	if _g.size() != count:
		_g.resize(count)
		_f.resize(count)
		_came.resize(count)
		_closed.resize(count)
		_open_flag.resize(count)
		_g.fill(1.0e20)
		_f.fill(1.0e20)
		_came.fill(-1)
		_closed.fill(0)
		_open_flag.fill(0)
		_touched.clear()
	else:
		# Reset only the cells the previous search touched, not the whole grid.
		for ti in _touched:
			_g[ti] = 1.0e20
			_f[ti] = 1.0e20
			_came[ti] = -1
			_closed[ti] = 0
			_open_flag[ti] = 0
		_touched.clear()
	_heap_i.clear()
	_heap_f.clear()
	var _t1: int = Time.get_ticks_usec()
	last_reset_us = _t1 - _t0
	_g[start_i] = 0.0
	_f[start_i] = _heuristic(sc, ec) * hweight
	_open_flag[start_i] = 1
	_touched.append(start_i)
	_heap_push(start_i, _f[start_i])
	var found: bool = false
	last_expanded = 0
	var guard: int = 0
	# Read only alias for the blocked cells, so the inner loop does not look the
	# member up again for every step it tests.
	var blk: PackedByteArray = blocked
	while _heap_i.size() > 0 and guard < max_guard:
		guard += 1
		var cur: int = _heap_i[0]
		var _hl: int = _heap_i.size() - 1
		_heap_i[0] = _heap_i[_hl]
		_heap_f[0] = _heap_f[_hl]
		_heap_i.pop_back()
		_heap_f.pop_back()
		var _hn: int = _heap_i.size()
		var _pi: int = 0
		while true:
			var _l: int = _pi * 2 + 1
			var _r: int = _l + 1
			var _sm: int = _pi
			if _l < _hn and _heap_f[_l] < _heap_f[_sm]:
				_sm = _l
			if _r < _hn and _heap_f[_r] < _heap_f[_sm]:
				_sm = _r
			if _sm == _pi:
				break
			var _ti: int = _heap_i[_pi]
			var _tf: float = _heap_f[_pi]
			_heap_i[_pi] = _heap_i[_sm]
			_heap_f[_pi] = _heap_f[_sm]
			_heap_i[_sm] = _ti
			_heap_f[_sm] = _tf
			_pi = _sm
		last_expanded += 1
		if _closed[cur] != 0:
			continue
		_closed[cur] = 1
		if cur == end_i:
			found = true
			break
		var cx: int = cur % cols
		var cy: int = cur / cols
		# The eight steps are read from tables, in the same order as before, so
		# every search expands and settles its cells in exactly the same order.
		var row_base: int = cy * cols
		for dir_i in DIR_COUNT:
			var nx: int = cx + DIR_X[dir_i]
			var ny: int = cy + DIR_Y[dir_i]
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			var ni: int = ny * cols + nx
			if blk[ni] != 0 or _closed[ni] != 0:
				continue
			if DIR_DIAG[dir_i] != 0:
				if blk[row_base + nx] != 0 or blk[ny * cols + cx] != 0:
					continue
			var tentative: float = _g[cur] + DIR_COST[dir_i]
			if tentative >= _g[ni]:
				continue
			if _g[ni] >= 1.0e19:
				_touched.append(ni)
			_came[ni] = cur
			_g[ni] = tentative
			# The heuristic is worked out here, not in a call, because this line runs
			# for every cell the search improves. Same arithmetic as _heuristic.
			var hx: int = absi(nx - ec.x)
			var hy: int = absi(ny - ec.y)
			_f[ni] = tentative + (float(maxi(hx, hy)) + 0.41421356 * float(mini(hx, hy))) * hweight
			if _open_flag[ni] == 0:
				_open_flag[ni] = 1
			_heap_i.append(ni)
			_heap_f.append(_f[ni])
			var _ci: int = _heap_i.size() - 1
			while _ci > 0:
				var _pj: int = (_ci - 1) / 2
				if _heap_f[_pj] <= _heap_f[_ci]:
					break
				var _qi: int = _heap_i[_pj]
				var _qf: float = _heap_f[_pj]
				_heap_i[_pj] = _heap_i[_ci]
				_heap_f[_pj] = _heap_f[_ci]
				_heap_i[_ci] = _qi
				_heap_f[_ci] = _qf
				_ci = _pj
	var _t2: int = Time.get_ticks_usec()
	last_astar_us = _t2 - _t1
	last_found = found
	if not found:
		return out
	var cells: Array[Vector2i] = []
	var n: int = end_i
	var safety: int = 0
	while n != -1 and safety < 12000:
		safety += 1
		cells.append(Vector2i(n % cols, n / cols))
		if n == start_i:
			break
		n = _came[n]
	cells.reverse()
	var pts: Array[Vector2] = [start]
	for c in cells:
		pts.append(_center(c))
	if not is_cell_blocked(_cell_of(end)):
		pts.append(end)
	# String pull using grid line clearance. Huge maps cap the look-ahead window
	# so smoothing a long cross-map path stays cheap.
	var anchor: Vector2 = start
	var i: int = 1
	var jump_window: int = 48 if cols >= 600 else 100000
	while i < pts.size():
		var far: int = i
		var jlim: int = mini(pts.size() - 1, i + jump_window - 1)
		for j in range(jlim, i - 1, -1):
			if _line_clear(anchor, pts[j]):
				far = j
				break
		if out.size() == 0 or out[out.size() - 1].distance_to(pts[far]) > 0.5:
			out.append(pts[far])
		anchor = pts[far]
		i = far + 1
	last_tail_us = Time.get_ticks_usec() - _t2
	return out

func _heuristic(a: Vector2i, b: Vector2i) -> float:
	var dx: int = absi(a.x - b.x)
	var dy: int = absi(a.y - b.y)
	return float(maxi(dx, dy)) + 0.41421356 * float(mini(dx, dy))

## Same search as _astar_fine, with an unrolled inner loop for the 820 x 820
## Grand Citadel grid. Small and medium maps keep _astar_fine unchanged.
func _astar_fine_large(start: Vector2, end: Vector2, hweight: float, max_guard: int) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	if _straight_walkable(start, end):
		out.append(end)
		last_found = true
		return out
	var sc: Vector2i = nearest_free_cell(_cell_of(start))
	var ec: Vector2i = nearest_free_cell(_cell_of(end))
	if sc == ec:
		out.append(_center(ec))
		last_found = true
		return out
	var start_i: int = _idx(sc)
	var end_i: int = _idx(ec)
	var ncell: int = cols * rows
	if _g.size() != ncell:
		_g.resize(ncell)
		_f.resize(ncell)
		_came.resize(ncell)
		_closed.resize(ncell)
		_open_flag.resize(ncell)
		_g.fill(1.0e20)
		_f.fill(1.0e20)
		_came.fill(-1)
		_closed.fill(0)
		_open_flag.fill(0)
	else:
		for ti in _touched:
			_g[ti] = 1.0e20
			_f[ti] = 1.0e20
			_came[ti] = -1
			_closed[ti] = 0
			_open_flag[ti] = 0
	if _hpos.size() != ncell:
		_hpos.resize(ncell)
		_hpos.fill(-1)
	else:
		for ti in _touched:
			_hpos[ti] = -1
	_touched.clear()
	_heap_i.clear()
	_heap_f.clear()
	var _t1: int = Time.get_ticks_usec()
	last_reset_us = 0
	_g[start_i] = 0.0
	var hsx: int = sc.x - ec.x
	if hsx < 0:
		hsx = -hsx
	var hsy: int = sc.y - ec.y
	if hsy < 0:
		hsy = -hsy
	var hs: float = float(maxi(hsx, hsy)) + 0.41421356 * float(mini(hsx, hsy))
	_f[start_i] = hs * hweight
	_touched.append(start_i)
	_hpos[start_i] = 0
	_heap_i.append(start_i)
	_heap_f.append(_f[start_i])
	var found: bool = false
	last_expanded = 0
	var guard: int = 0
	var cols_l: int = cols
	var rows_l: int = rows
	var hw: float = hweight
	var hi: Array = _heap_i
	var hf: Array = _heap_f
	while hi.size() > 0 and guard < max_guard:
		guard += 1
		var cur: int = hi[0]
		_hpos[cur] = -1
		var hlen: int = hi.size() - 1
		if hlen > 0:
			var li: int = hi[hlen]
			var lf: float = hf[hlen]
			hi[0] = li
			hf[0] = lf
			_hpos[li] = 0
			hi.pop_back()
			hf.pop_back()
			var pi2: int = 0
			while true:
				var lc: int = pi2 * 2 + 1
				if lc >= hlen:
					break
				var rc: int = lc + 1
				var sm: int = pi2
				if hf[lc] < hf[sm]:
					sm = lc
				if rc < hlen and hf[rc] < hf[sm]:
					sm = rc
				if sm == pi2:
					break
				var ti_i: int = hi[pi2]
				var tf_i: float = hf[pi2]
				hi[pi2] = hi[sm]
				hf[pi2] = hf[sm]
				_hpos[hi[pi2]] = pi2
				hi[sm] = ti_i
				hf[sm] = tf_i
				_hpos[ti_i] = sm
				pi2 = sm
		else:
			hi.pop_back()
			hf.pop_back()
		last_expanded += 1
		if _closed[cur] != 0:
			continue
		_closed[cur] = 1
		if cur == end_i:
			found = true
			break
		var cx: int = cur % cols_l
		var cy: int = cur / cols_l
		var base_cy: int = cy * cols_l
		var gcur: float = _g[cur]
		for dir_i in range(8):
			var nx: int = cx + _NDX[dir_i]
			var ny: int = cy + _NDY[dir_i]
			if nx < 0 or ny < 0 or nx >= cols_l or ny >= rows_l:
				continue
			var ni: int = ny * cols_l + nx
			if blocked[ni] != 0 or _closed[ni] != 0:
				continue
			if dir_i >= 4 and (blocked[base_cy + nx] != 0 or blocked[ni - nx + cx] != 0):
				continue
			var tentative: float = gcur + _NCST[dir_i]
			if tentative >= _g[ni]:
				continue
			if _g[ni] >= 1.0e19:
				_touched.append(ni)
			var hx: int = nx - ec.x
			if hx < 0:
				hx = -hx
			var hy: int = ny - ec.y
			if hy < 0:
				hy = -hy
			var hv: float = float(maxi(hx, hy)) + 0.41421356 * float(mini(hx, hy))
			var nf: float = tentative + hv * hw
			_came[ni] = cur
			_g[ni] = tentative
			_f[ni] = nf
			var hp_i: int = _hpos[ni]
			if hp_i < 0:
				var new_pos: int = hi.size()
				_hpos[ni] = new_pos
				hi.append(ni)
				hf.append(nf)
				var ci2: int = new_pos
				while ci2 > 0:
					var pj: int = (ci2 - 1) / 2
					if hf[pj] <= hf[ci2]:
						break
					var t2i: int = hi[pj]
					var t2f: float = hf[pj]
					hi[pj] = hi[ci2]
					hf[pj] = hf[ci2]
					_hpos[hi[pj]] = pj
					hi[ci2] = t2i
					hf[ci2] = t2f
					_hpos[t2i] = ci2
					ci2 = pj
			else:
				hf[hp_i] = nf
				var cj2: int = hp_i
				while cj2 > 0:
					var pj2: int = (cj2 - 1) / 2
					if hf[pj2] <= hf[cj2]:
						break
					var t3i: int = hi[pj2]
					var t3f: float = hf[pj2]
					hi[pj2] = hi[cj2]
					hf[pj2] = hf[cj2]
					_hpos[hi[pj2]] = pj2
					hi[cj2] = t3i
					hf[cj2] = t3f
					_hpos[t3i] = cj2
					cj2 = pj2
	var _t2: int = Time.get_ticks_usec()
	last_astar_us = _t2 - _t1
	last_found = found
	if not found:
		return out
	var cells: Array[Vector2i] = []
	var n: int = end_i
	var safety: int = 0
	while n != -1 and safety < 12000:
		safety += 1
		cells.append(Vector2i(n % cols_l, n / cols_l))
		if n == start_i:
			break
		n = _came[n]
	cells.reverse()
	var pts: Array[Vector2] = [start]
	for c in cells:
		pts.append(_center(c))
	if not is_cell_blocked(_cell_of(end)):
		pts.append(end)
	var anchor: Vector2 = start
	var i: int = 1
	var jump_window: int = 48
	while i < pts.size():
		var far: int = i
		var jlim: int = mini(pts.size() - 1, i + jump_window - 1)
		for j in range(jlim, i - 1, -1):
			if _line_clear(anchor, pts[j]):
				far = j
				break
		if out.size() == 0 or out[out.size() - 1].distance_to(pts[far]) > 0.5:
			out.append(pts[far])
		anchor = pts[far]
		i = far + 1
	last_tail_us = Time.get_ticks_usec() - _t2
	return out
