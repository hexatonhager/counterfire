class_name CFWorldSight
extends RefCounted
## Seeing the enemy: the line of sight test, the block index under it, and the
## spotting pass that turns a sighting into a unit's spotted state. One area of
## sim_world.gd, moved here by C3 step 5 with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same. The block
## index and its epoch counters stay on the world, so a cache warmed before the
## cut is warmed exactly the same after it, and the spotting pass keeps its
## order and its own random number generator use.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

static func _los_cache_max(w: SimWorld) -> int:
	if not w._los_verify_checked:
		w._los_verify_checked = true
		w._los_verify = OS.get_environment("CF_LOS_VERIFY") == "1"
	if not w._los_cache_max_checked:
		w._los_cache_max_checked = true
		var env: String = OS.get_environment("CF_LOS_CACHE_MAX")
		if env != "":
			w._los_cache_max = maxi(16, int(env))
	return w._los_cache_max

static func _invalidate_los(w: SimWorld) -> void:
	w._los_epoch += 1
	if w._los_cache.size() > CFWorldSight._los_cache_max(w) - 1000:
		w._los_cache.clear()

static func _current_tank_code(w: SimWorld) -> int:
	if w._tank_code_tick == w.tick:
		return w._tank_code_val
	var tc: int = 0
	for vv in w.vehicles:
		if vv.alive:
			tc += int(vv.pos.x * 0.125) + int(vv.pos.y * 0.125) * 200 + vv.id * 37
	w._tank_code_tick = w.tick
	w._tank_code_val = tc
	return tc

## The cached answer must equal the uncached answer every time, so the cache is
## keyed on the query and the sight state, and an entry is reused only when both
## match exactly. The endpoint grid below is a bucket only: it groups nearby
## queries so two men in one cell do not each pay the wall scan twice in a tick.
##
## Three things changed from the old key, each one a wrong answer removed:
##  - the two points were quantised and the answer was returned for any pair that
##    fell in the same 2 unit cell, so a man who moved under 2 units got the
##    answer from up to 20 ticks earlier. The exact points are compared now.
##  - cover, fire and smoke counters were masked to 11, 10 and 10 bits, so an
##    older entry could match a wrapped counter. The whole counters are compared.
##  - vehicles were folded in as one number quantised to 1/8 unit, so a tank
##    moving inside one cell kept stale answers near it. A pair near a live
##    vehicle is computed now and never cached.
static func _smoke_near(w: SimWorld, a: Vector2, b: Vector2) -> bool:
	for c in w.smoke_clouds:
		if float(c["life"]) <= 0.15:
			continue
		var grow: float = clampf(float(c["age"]) / 0.55, 0.45, 1.0)
		var thin: float = clampf(float(c["life"]) / 2.5, 0.35, 1.0)
		var reach: float = float(c["radius"]) * grow * (0.72 + 0.28 * thin) + 1.0
		if CFGeo.seg_point_dist(a, b, c["pos"]) <= reach:
			return true
	return false

static func _vehicle_near(w: SimWorld, a: Vector2, b: Vector2) -> bool:
	if w._veh_pos_tick != w.tick:
		w._veh_pos_tick = w.tick
		w._veh_pos.clear()
		for vv in w.vehicles:
			if vv.alive:
				w._veh_pos.append(vv.pos)
	var lim: float = 34.0 * 34.0
	for p in w._veh_pos:
		if a.distance_squared_to(p) <= lim or b.distance_squared_to(p) <= lim:
			return true
	return false

static func has_los(w: SimWorld, a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	if a.distance_squared_to(b) < 1.0:
		return true
	if CFWorldSight._vehicle_near(w, a, b) or CFWorldSight._smoke_near(w, a, b):
		return w._has_los_uncached(a, b, floor_a, floor_b)
	var ax: int = clampi(int(a.x * 0.5), 0, 4095)
	var ay: int = clampi(int(a.y * 0.5), 0, 4095)
	var bx: int = clampi(int(b.x * 0.5), 0, 4095)
	var by: int = clampi(int(b.y * 0.5), 0, 4095)
	var ord: int = int(a.x * 100000.0 + a.y * 10.0) <= int(b.x * 100000.0 + b.y * 10.0)
	if ord == 0:
		var tx: int = ax
		ax = bx
		bx = tx
		var ty: int = ay
		ay = by
		by = ty
		var tf: int = floor_a
		floor_a = floor_b
		floor_b = tf
	var ka: int = ax | (ay << 12)
	var kb: int = bx | (by << 12)
	var key: Vector4i = Vector4i(ka, kb, (floor_a & 3) | ((floor_b & 3) << 2), 0)
	# CFBuilding.sight_rev moves the moment any wall is breached, any core collapses
	# or any building changes state, and grand keeps one static block index that
	# cannot notice a breach by itself. Both counters only ever go up, so their sum
	# only ever goes up too, and an entry from before a wall came down never matches.
	var state: Vector4i = Vector4i(w.cover_serial, w._fire_epoch, w._los_epoch, w._block_epoch + CFBuilding.sight_rev)
	var pts: Vector4 = Vector4(a.x, a.y, b.x, b.y)
	var have: Variant = w._los_cache.get(key)
	if have != null:
		var rec: Array = have
		if rec[0] == state and rec[1] == pts:
			if w._los_verify:
				var direct: bool = w._has_los_uncached(a, b, floor_a, floor_b)
				if direct != bool(rec[2]):
					w._los_bad += 1
					if w._los_bad < 8:
						print("LOS STALE tick %d cached %s direct %s a %s b %s floor %d/%d state %s" % [w.tick, str(rec[2]), str(direct), str(a), str(b), floor_a, floor_b, str(state)])
			return bool(rec[2])
	var res: bool = w._has_los_uncached(a, b, floor_a, floor_b)
	if w._los_cache.size() > CFWorldSight._los_cache_max(w):
		w._los_cache.clear()
	w._los_cache[key] = [state, pts, res]
	return res

## Spatial index of bullet and sight blockers (intact wall/core parts and tall
## covers). Rebuilt only when a building wall or cover changes, so dense maps
## do not scan every wall for every bullet and sight pair.

static func _ensure_block_index(w: SimWorld) -> void:
	var grand_static: bool = w.battle_size >= CF.SIZE_GRAND
	if grand_static:
		# Grand Citadel keeps one static index of every wall, core and tall cover.
		# Breaches, crushed covers and wrecked states are filtered per query, so
		# combat never pays for a full 4,600-rect rebuild.
		if w._block_sig >= 0:
			# One byte a rect, so this pass is empty when the index has just grown
			# a wreck cover and 221 bytes when a wall or cover changes state. No
			# allocation and no walk of the rects again.
			if w._block_flags.size() != w._block_rects.size() or w._block_flags_sight_rev != CFBuilding.sight_rev or w._block_flags_cover_serial != w.cover_serial:
				CFWorldSight._refresh_block_flags(w)
			return
	else:
		var sig: int = 7
		for bi in range(w.buildings.size()):
			var b: CFBuilding = w.buildings[bi]
			sig = (sig * 131 + b.wall_serial * 17 + b.state * 3 + int(b.rect.size.x)) & 0x7fffffff
		if sig == w._block_sig and w.cover_serial == w._block_covers_serial:
			return
		w._block_sig = sig
	w._block_covers_serial = w.cover_serial
	w._block_epoch += 1
	w._block_cells.clear()
	w._block_rects.clear()
	w._block_blds.clear()
	w._block_parts.clear()
	w._block_grown.clear()
	for bld in w.buildings:
		var bb: CFBuilding = bld
		if not grand_static and bb.state >= CF.BuildingState.RUINED:
			continue
		for p in bb.parts:
			var k: String = String(p["kind"])
			if k != "wall" and k != "core":
				continue
			if grand_static or not bool(p["breached"]):
				w._add_block_rect(p["rect"], bb, p)
	for c in w.covers:
		if grand_static:
			if not bool(c["tall"]):
				continue
		else:
			if bool(c["crushed"]) or not bool(c["tall"]):
				continue
		w._add_block_rect(c["rect"], null, c)
	if grand_static:
		w._block_sig = 1
		w._block_seen.resize(w._block_rects.size())
		w._block_seen.fill(0)
		w._block_stamp = 0
		CFWorldSight._refresh_block_flags(w)

## Fill the one byte a rect flag array the grand block path reads, so a line of
## sight never asks a Dictionary for "breached", "crushed" or "tall".
static func _refresh_block_flags(w: SimWorld) -> void:
	var n: int = w._block_rects.size()
	var flags: PackedByteArray = w._block_flags
	if flags.size() != n:
		flags.resize(n)
	for i in range(n):
		var p: Dictionary = w._block_parts[i]
		var f: int = 0
		if w._block_blds[i] != null:
			if bool(p.get("breached", false)):
				f = 1
		else:
			if bool(p.get("crushed", false)):
				f |= 2
			if bool(p.get("tall", false)):
				f |= 4
		flags[i] = f
	w._block_flags = flags
	w._block_flags_sight_rev = CFBuilding.sight_rev
	w._block_flags_cover_serial = w.cover_serial

static func _add_block_rect(w: SimWorld, r: Rect2, bld: Variant, part: Dictionary) -> void:
	var idx: int = w._block_rects.size()
	w._block_rects.append(r)
	w._block_grown.append(r.grow(0.3) if bld != null else r)
	w._block_blds.append(bld)
	w._block_parts.append(part)
	var x0: int = int(floor(r.position.x / w.BLOCK_CELL))
	var x1: int = int(floor((r.end.x - 0.001) / w.BLOCK_CELL))
	var y0: int = int(floor(r.position.y / w.BLOCK_CELL))
	var y1: int = int(floor((r.end.y - 0.001) / w.BLOCK_CELL))
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var key: Vector2i = Vector2i(cx, cy)
			if not w._block_cells.has(key):
				w._block_cells[key] = []
			(w._block_cells[key] as Array).append(idx)

static func _collect_block_cell(w: SimWorld, cell: Vector2i, out: Array[int]) -> void:
	var bucket: Variant = w._block_cells.get(cell)
	if not (bucket is Array):
		return
	for idxv in (bucket as Array):
		var idx: int = int(idxv)
		if w._block_seen[idx] != w._block_stamp:
			w._block_seen[idx] = w._block_stamp
			out.append(idx)

## The same list as _block_candidates, written into the world's reused buffer:
## same indices, same order, no array built for every line of sight. A crowded
## tick asks about 26,000 lines, so this saves 26,000 arrays a tick.
static func _block_candidates_into(w: SimWorld, a: Vector2, b: Vector2) -> void:
	var out: Array[int] = w._cand_buf
	if not (w.battle_size >= CF.SIZE_GRAND):
		var x0: int = int(floor(minf(a.x, b.x) / w.BLOCK_CELL))
		var x1: int = int(floor(maxf(a.x, b.x) / w.BLOCK_CELL))
		var y0: int = int(floor(minf(a.y, b.y) / w.BLOCK_CELL))
		var y1: int = int(floor(maxf(a.y, b.y) / w.BLOCK_CELL))
		var cand: Array[int] = []
		for cy in range(y0, y1 + 1):
			for cx in range(x0, x1 + 1):
				var bucket: Variant = w._block_cells.get(Vector2i(cx, cy))
				if bucket is Array:
					for idx in (bucket as Array):
						cand.append(int(idx))
		if cand.size() <= 1:
			if cand.is_empty():
				w._cand_n = 0
			else:
				if out.is_empty():
					out.append(cand[0])
				else:
					out[0] = cand[0]
				w._cand_n = 1
			return
		cand.sort()
		var prev: int = -1
		var n: int = 0
		for idx in cand:
			if idx != prev:
				if n < out.size():
					out[n] = idx
				else:
					out.append(idx)
				n += 1
				prev = idx
		w._cand_n = n
		return
	# Walk the block cells the segment crosses instead of its whole bounding box.
	out.clear()
	w._block_stamp += 1
	var d: Vector2 = b - a
	var cx: int = int(floor(a.x / w.BLOCK_CELL))
	var cy: int = int(floor(a.y / w.BLOCK_CELL))
	var ex: int = int(floor(b.x / w.BLOCK_CELL))
	var ey: int = int(floor(b.y / w.BLOCK_CELL))
	if w._block_seen.size() <= w._block_rects.size() - 1:
		w._block_seen.resize(w._block_rects.size())
	CFWorldSight._collect_block_cell(w, Vector2i(cx, cy), out)
	if cx == ex and cy == ey:
		w._cand_n = out.size()
		return
	var sx: int = 0
	var sy: int = 0
	var tmaxx: float = INF
	var tmaxy: float = INF
	var tdelx: float = INF
	var tdely: float = INF
	if d.x > 0.0:
		sx = 1
		tmaxx = (float(cx + 1) * w.BLOCK_CELL - a.x) / d.x
		tdelx = w.BLOCK_CELL / d.x
	elif d.x < 0.0:
		sx = -1
		tmaxx = (float(cx) * w.BLOCK_CELL - a.x) / d.x
		tdelx = -w.BLOCK_CELL / d.x
	if d.y > 0.0:
		sy = 1
		tmaxy = (float(cy + 1) * w.BLOCK_CELL - a.y) / d.y
		tdely = w.BLOCK_CELL / d.y
	elif d.y < 0.0:
		sy = -1
		tmaxy = (float(cy) * w.BLOCK_CELL - a.y) / d.y
		tdely = -w.BLOCK_CELL / d.y
	var guard: int = 0
	while (cx != ex or cy != ey) and guard < 512:
		guard += 1
		if tmaxx < tmaxy:
			cx += sx
			tmaxx += tdelx
			CFWorldSight._collect_block_cell(w, Vector2i(cx, cy), out)
		elif tmaxy < tmaxx:
			cy += sy
			tmaxy += tdely
			CFWorldSight._collect_block_cell(w, Vector2i(cx, cy), out)
		else:
			CFWorldSight._collect_block_cell(w, Vector2i(cx + sx, cy), out)
			CFWorldSight._collect_block_cell(w, Vector2i(cx, cy + sy), out)
			cx += sx
			cy += sy
			tmaxx += tdelx
			tmaxy += tdely
			CFWorldSight._collect_block_cell(w, Vector2i(cx, cy), out)
		if absf(cx - ex) > 2 and (cx < mini(int(floor(a.x / w.BLOCK_CELL)), ex) or cx > maxi(int(floor(a.x / w.BLOCK_CELL)), ex)):
			break
	w._cand_n = out.size()

static func _hill_height_at(w: SimWorld, p: Vector2) -> float:
	var h: float = 0.0
	for hv in w.hills:
		var hd: Dictionary = hv as Dictionary
		if not bool(hd.get("blocks_sight", true)):
			continue
		if (hd["rect"] as Rect2).has_point(p):
			h = maxf(h, float(hd.get("height", 0.0)))
	return h

static func _seg_rect_interval(a: Vector2, b: Vector2, r: Rect2) -> Array:
	var t0: float = 0.0
	var t1: float = 1.0
	var d: Vector2 = b - a
	for axis in range(2):
		var o: float = a.x if axis == 0 else a.y
		var dd: float = d.x if axis == 0 else d.y
		var lo: float = r.position.x if axis == 0 else r.position.y
		var hi: float = r.end.x if axis == 0 else r.end.y
		if absf(dd) < 1.0e-6:
			if o < lo or o > hi:
				return []
		else:
			var ta: float = (lo - o) / dd
			var tb: float = (hi - o) / dd
			if ta > tb:
				var tmp: float = ta
				ta = tb
				tb = tmp
			t0 = maxf(t0, ta)
			t1 = minf(t1, tb)
			if t0 > t1:
				return []
	return [t0, t1]

## Terrain hills block sight: a ridge man looks out from the high ground and
## sees the valley, while a valley man looking up at a far ridge line is under
## the crest height and cannot see it. Maps without hills pay one empty test.
static func _terrain_blocks_los(w: SimWorld, a: Vector2, b: Vector2) -> bool:
	var ha: float = CFWorldSight._hill_height_at(w, a)
	var hb: float = CFWorldSight._hill_height_at(w, b)
	for hv in w.hills:
		var hd: Dictionary = hv as Dictionary
		if not bool(hd.get("blocks_sight", true)):
			continue
		var H: float = float(hd.get("height", 0.0))
		if H <= 0.0:
			continue
		var r: Rect2 = hd["rect"] as Rect2
		if r.has_point(a) and ha >= H - 0.01:
			continue
		var iv: Array = CFWorldSight._seg_rect_interval(a, b, r)
		if iv.is_empty():
			continue
		var t0: float = float(iv[0])
		var t1: float = float(iv[1])
		if t1 - t0 < 0.001:
			continue
		var lh0: float = lerpf(ha, hb, t0)
		var lh1: float = lerpf(ha, hb, t1)
		if H > minf(lh0, lh1) + 0.12:
			return true
	return false

static func _has_los_uncached(w: SimWorld, a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	# Smoke clouds block sight both ways. They grow quickly and thin at the end.
	for c in w.smoke_clouds:
		if float(c["life"]) <= 0.15:
			continue
		var grow: float = clampf(float(c["age"]) / 0.55, 0.45, 1.0)
		var thin: float = clampf(float(c["life"]) / 2.5, 0.35, 1.0)
		if CFGeo.seg_point_dist(a, b, c["pos"]) <= float(c["radius"]) * grow * (0.72 + 0.28 * thin):
			return false
	if floor_a != floor_b:
		for bld in w.buildings:
			if bld.room_at(a, floor_a) >= 0 and bld.room_at(b, floor_b) >= 0:
				return false
	# Active fire smoke blocks line of sight. The list is built once a tick and
	# again whenever a fire is lit, so this line does not walk every building.
	if w._fire_pts_tick != w.tick or w._fire_pts_epoch != w._fire_epoch:
		w._fire_pts_tick = w.tick
		w._fire_pts_epoch = w._fire_epoch
		w._fire_pts.clear()
		for bld in w.buildings:
			var bb: CFBuilding = bld
			for f in bb.fires:
				if float(f["life"]) > 0.0:
					w._fire_pts.append(f["pos"])
	for fp in w._fire_pts:
		if CFGeo.seg_point_dist(a, b, fp) <= 50.0:
			return false
	if not w.hills.is_empty() and CFWorldSight._terrain_blocks_los(w, a, b):
		return false
	CFWorldSight._ensure_block_index(w)
	CFWorldSight._block_candidates_into(w, a, b)
	var cands: Array[int] = w._cand_buf
	var n_cand: int = w._cand_n
	# The segment's own box, so a candidate whose grown rect cannot hold any point
	# of the line is rejected with four compares and no geometry call.
	var sminx: float = minf(a.x, b.x)
	var smaxx: float = maxf(a.x, b.x)
	var sminy: float = minf(a.y, b.y)
	var smaxy: float = maxf(a.y, b.y)
	var grand: bool = w.battle_size >= CF.SIZE_GRAND
	var grown: Array[Rect2] = w._block_grown
	var bf: PackedByteArray = PackedByteArray()
	if grand:
		bf = w._block_flags
	for ci in range(n_cand):
		var bi: int = cands[ci]
		if w._block_blds[bi] != null:
			if grand:
				var gb_l: CFBuilding = w._block_blds[bi]
				if gb_l.state >= CF.BuildingState.RUINED or (bf[bi] & 1) != 0:
					continue
			var wg: Rect2 = grown[bi]
			if wg.end.x < sminx or wg.position.x > smaxx or wg.end.y < sminy or wg.position.y > smaxy:
				continue
			if CFGeo.seg_rect_intersects(a, b, wg):
				return false
		else:
			if grand:
				var fb: int = bf[bi]
				if (fb & 2) != 0 or (fb & 4) == 0:
					continue
			var cg: Rect2 = grown[bi]
			if cg.end.x < sminx or cg.position.x > smaxx or cg.end.y < sminy or cg.position.y > smaxy:
				continue
			if CFGeo.seg_rect_intersects(a, b, cg):
				return false
	for v in w.vehicles:
		if v.alive and a.distance_to(v.pos) > 34.0 and b.distance_to(v.pos) > 34.0:
			var vr: float = maxf(16.0, v.radius - 2.0)
			if CFGeo.seg_rect_intersects(a, b, Rect2(v.pos - Vector2(vr, vr), Vector2(vr * 2.0, vr * 2.0))):
				return false
	return true

## Can-spot reuse, proved by branch freebuff/cf-can-spot. Off by default.
##
## The concealment multiplier and the special forces hide test read only the man
## being looked at: his cover, his stance, his movement, when he last fired. No
## observer state enters them and nothing in the spotting pass changes them. So
## one copy per man per tick gives the same numbers every observer would get on
## his own, and the answer is identical, not approximate.
static func _spot_reuse_on(w: SimWorld) -> bool:
	if not w.can_spot_reuse_checked:
		w.can_spot_reuse_checked = true
		w.can_spot_reuse = OS.get_environment("CF_CAN_SPOT_REUSE") == "1"
	return w.can_spot_reuse

static func _spot_target_inputs(w: SimWorld) -> void:
	if w._spot_inputs_tick == w.tick:
		return
	w._spot_inputs_tick = w.tick
	var n: int = w.soldiers.size()
	if w._spot_conceal.size() != n:
		w._spot_conceal.resize(n)
		w._spot_sf_hidden.resize(n)
	for i in range(n):
		var t: CFSoldier = w.soldiers[i]
		var conceal: float = 1.0
		if t.in_cover:
			conceal *= 0.78
		if t.stance == CF.Stance.CROUCH:
			conceal *= 0.90
		elif t.stance == CF.Stance.PRONE:
			conceal *= 0.68
		if t.moving:
			conceal *= 0.84
		if w.time - t.last_shot_time < 0.85:
			conceal *= 1.40
		w._spot_conceal[i] = conceal
		w._spot_sf_hidden[i] = 1 if (t.is_special_forces and w.time - t.last_shot_time > CFSpecialSquads.SPECIAL_REVEAL_S) else 0

static func _refresh_spotting(w: SimWorld) -> void:
	var reuse: bool = CFWorldSight._spot_reuse_on(w)
	if reuse:
		CFWorldSight._spot_target_inputs(w)
	if w.battle_size >= CF.SIZE_GRAND:
		w._refresh_spotting_grand()
		return
	# Soldiers observe. Wounded, surrendered and dead men take no part.
	for o in w.soldiers:
		if not o.is_effective():
			continue
		var base: float
		match o.stance:
			CF.Stance.CROUCH: base = w.BASE_SPOT_CROUCH
			CF.Stance.PRONE: base = w.BASE_SPOT_PRONE
			_: base = w.BASE_SPOT_STAND
		if o.moving:
			base *= 0.94
		var fwd: Vector2 = Vector2.from_angle(o.facing)
		if o.blind_timer > 0.0:
			base *= 0.48
		var max_r: float = base * 1.55
		var max_r2: float = max_r * max_r
		var tank_r: float = maxf(135.0, base * 0.95)
		var tank_r2: float = tank_r * tank_r
		for t in w.soldiers:
			if t.team == o.team:
				continue
			var ddx: float = t.pos.x - o.pos.x
			var ddy: float = t.pos.y - o.pos.y
			if ddx * ddx + ddy * ddy > max_r2:
				continue
			if not t.is_effective():
				continue
			var hit: bool = CFWorldSight._can_soldier_spot_target_reuse(w, o, t, base, fwd) if reuse else w._can_soldier_spot_target(o, t, base, fwd)
			if hit:
				t.set_spot_timer(o.team, 0.42)
				if o.team == CF.Team.US:
					t.last_seen_us = t.pos
				else:
					t.last_seen_ins = t.pos
				w._note_contact(o.team, t.unit_id)
		for v in w.vehicles:
			if not v.alive or v.team == o.team:
				continue
			var dvx: float = v.pos.x - o.pos.x
			var dvy: float = v.pos.y - o.pos.y
			if dvx * dvx + dvy * dvy > tank_r2:
				continue
			if CFWorldSight._can_soldier_spot_tank(w, o, v, base, fwd):
				v.set_spot_timer(o.team, 0.42)
				if o.team == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				w._note_contact(o.team, v.unit_id)
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_men")
	# The tank observes with its optics.
	for v in w.vehicles:
		if not v.alive:
			continue
		var tmax: float = maxf(135.0, w.TANK_SPOT_RANGE * 1.4 * v.optics_spot_factor())
		var tmax2: float = tmax * tmax
		for t in w.soldiers:
			if t.team == v.team:
				continue
			var tdx: float = t.pos.x - v.pos.x
			var tdy: float = t.pos.y - v.pos.y
			if tdx * tdx + tdy * tdy > tmax2:
				continue
			if not t.is_effective():
				continue
			var hit: bool = CFWorldSight._tank_can_spot_soldier_reuse(w, v, t) if reuse else w._tank_can_spot_soldier(v, t)
			if hit:
				t.set_spot_timer(v.team, 0.42)
				t.last_seen_us = t.pos
				w._note_contact(v.team, t.unit_id)
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_tanks")
	# Recon drones spot enemies inside their radius unless smoke or walls block sight.
	for dr in w.drone_list:
		if not bool(dr["alive"]):
			continue
		var dteam: int = int(dr["team"])
		var dpos: Vector2 = dr["pos"]
		var srad: float = float(dr["spot_radius"])
		for t in w.soldiers:
			if not t.is_effective() or t.team == dteam:
				continue
			if dpos.distance_to(t.pos) > srad:
				continue
			if CFWorldSight.has_los(w, dpos, t.pos, 0, t.floor_level):
				t.set_spot_timer(dteam, 0.42)
				if dteam == CF.Team.US:
					t.last_seen_us = t.pos
				else:
					t.last_seen_ins = t.pos
				w._note_contact(dteam, t.unit_id)
		for v in w.vehicles:
			if not v.alive or v.team == dteam:
				continue
			if dpos.distance_to(v.pos) > srad:
				continue
			if CFWorldSight.has_los(w, dpos, v.pos, 0, 0):
				v.set_spot_timer(dteam, 0.42)
				if dteam == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				w._note_contact(dteam, v.unit_id)
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_drones")
	# Vehicle crews also watch for other vehicles.
	for v in w.vehicles:
		if not v.alive:
			continue
		var vrange: float = 620.0 * v.optics_spot_factor()
		for o in w.vehicles:
			if not o.alive or o.team == v.team or o.id == v.id:
				continue
			if v.pos.distance_to(o.pos) > vrange:
				continue
			if CFWorldSight.has_los(w, v.pos, o.pos, 0, 0):
				o.set_spot_timer(v.team, 0.42)
				if v.team == CF.Team.US:
					o.last_seen_us = o.pos
				else:
					o.last_seen_ins = o.pos
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_vehcrew")
	# Phase 3C: engineers and recon drones spot hidden enemy mines.
	w._update_mine_detection()
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_mines")

## Battle-scale spotting: index whole squads into flat arrays first, then skip
## squads whose centre is out of the observer's reach. Flat arrays keep the
## per-observer loop off Dictionary lookups, which cost most of the pass.
## Width of one cell in the squad index. It must be at least one man's reach,
## so a squad is never skipped by the cell walk.
const SQUAD_CELL: float = 768.0
## Under this distance the sight test always runs with no bounds taken from the
## body direction.
const NEAR_SPOT_DIST: float = 115.0

static func _refresh_spotting_grand(w: SimWorld) -> void:
	var reuse: bool = w.can_spot_reuse
	var cen_v: PackedVector2Array = PackedVector2Array()
	var rad_v: PackedFloat32Array = PackedFloat32Array()
	var team_v: PackedInt32Array = PackedInt32Array()
	var sols_v: Array = []
	for uid in range(w.units.size()):
		var u: Dictionary = w.units[uid]
		var mids: Array = u["member_ids"]
		if mids.is_empty():
			continue
		var effs: Array = []
		var sum: Vector2 = Vector2.ZERO
		for mid in mids:
			var ms: CFSoldier = w.soldiers[int(mid)]
			if ms.is_effective():
				effs.append(ms)
				sum += ms.pos
		if effs.is_empty():
			continue
		var cen: Vector2 = sum / float(effs.size())
		var rad: float = 0.0
		for ms in effs:
			rad = maxf(rad, cen.distance_to((ms as CFSoldier).pos))
		cen_v.append(cen)
		rad_v.append(rad)
		team_v.append(int(u["team"]))
		sols_v.append(effs)
	var n_ent: int = cen_v.size()
	# Squads go in big cells once, so an observer only walks the squads near him.
	# A cell is wider than any man's reach, and a squad whose centre sits in a
	# cell the reach circle touches is still tested by the exact check below, so
	# no squad is lost.
	var cell_ent: Dictionary = {}
	var max_rad: float = 0.0
	for ei in range(n_ent):
		max_rad = maxf(max_rad, rad_v[ei])
		var ck: Vector2i = Vector2i(int(floor(cen_v[ei].x / SQUAD_CELL)), int(floor(cen_v[ei].y / SQUAD_CELL)))
		if not cell_ent.has(ck):
			cell_ent[ck] = []
		(cell_ent[ck] as Array).append(ei)
	# A man the other side has already spotted this pass needs no second test:
	# the spot timer, the last seen point and the contact are the same either way.
	var done: Dictionary = {}
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_entries")
	for o in w.soldiers:
		if not o.is_effective():
			continue
		var base: float
		match o.stance:
			CF.Stance.CROUCH: base = w.BASE_SPOT_CROUCH
			CF.Stance.PRONE: base = w.BASE_SPOT_PRONE
			_: base = w.BASE_SPOT_STAND
		if o.moving:
			base *= 0.94
		var fwd: Vector2 = Vector2.from_angle(o.facing)
		if o.blind_timer > 0.0:
			base *= 0.48
		var max_r: float = base * 1.55
		var max_r2: float = max_r * max_r
		var tank_r: float = maxf(135.0, base * 0.95)
		var tank_r2: float = tank_r * tank_r
		var op: Vector2 = o.pos
		# Exact bounds from the body direction, so a pair that cannot be seen is
		# dropped before the sight test: no conceal factor is above 1.40, and a
		# man more than -0.25 behind keeps at most 0.74 of it.
		var body2: float = 0.0
		var rear2: float = 0.0
		if not reuse:
			var body_max: float = base * 1.40
			body2 = body_max * body_max
			var rear_max: float = body_max * 0.74
			rear2 = rear_max * rear_max
		var near2: float = NEAR_SPOT_DIST * NEAR_SPOT_DIST
		var cell_pad: float = max_r + max_rad
		var q0x: int = int(floor((op.x - cell_pad) / SQUAD_CELL))
		var q0y: int = int(floor((op.y - cell_pad) / SQUAD_CELL))
		var q1x: int = int(floor((op.x + cell_pad) / SQUAD_CELL))
		var q1y: int = int(floor((op.y + cell_pad) / SQUAD_CELL))
		for qx in range(q0x, q1x + 1):
			for qy in range(q0y, q1y + 1):
				var bucket: Array = cell_ent.get(Vector2i(qx, qy), [])
				for ei in bucket:
					if team_v[ei] == o.team:
						continue
					var ec: Vector2 = cen_v[ei]
					var reach: float = max_r + rad_v[ei]
					var edx: float = ec.x - op.x
					var edy: float = ec.y - op.y
					if edx * edx + edy * edy > reach * reach:
						continue
					for tsi in (sols_v[ei] as Array):
						var t: CFSoldier = tsi
						var ddx: float = t.pos.x - op.x
						var ddy: float = t.pos.y - op.y
						var d2: float = ddx * ddx + ddy * ddy
						if d2 > max_r2:
							continue
						var dkey: int = t.get_instance_id() * 2 + o.team
						if done.has(dkey):
							continue
						if d2 > near2:
							if body2 > 0.0 and d2 > body2:
								continue
							if body2 > 0.0 and (ddx * fwd.x + ddy * fwd.y) < -0.25 * sqrt(d2) and d2 > rear2:
								continue
						var hit: bool = CFWorldSight._can_soldier_spot_target_reuse(w, o, t, base, fwd) if reuse else CFWorldSight._can_soldier_spot_target(w, o, t, base, fwd)
						if hit:
							done[dkey] = true
							t.set_spot_timer(o.team, 0.42)
							if o.team == CF.Team.US:
								t.last_seen_us = t.pos
							else:
								t.last_seen_ins = t.pos
							w._note_contact(o.team, t.unit_id)
		for v in w.vehicles:
			if not v.alive or v.team == o.team:
				continue
			var dvx: float = v.pos.x - op.x
			var dvy: float = v.pos.y - op.y
			if dvx * dvx + dvy * dvy > tank_r2:
				continue
			if CFWorldSight._can_soldier_spot_tank(w, o, v, base, fwd):
				v.set_spot_timer(o.team, 0.42)
				if o.team == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				w._note_contact(o.team, v.unit_id)
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_soldier_vs_tank")
	for v in w.vehicles:
		if not v.alive:
			continue
		var tmax: float = maxf(135.0, w.TANK_SPOT_RANGE * 1.4 * v.optics_spot_factor())
		var tmax2: float = tmax * tmax
		var vp: Vector2 = v.pos
		for ei in range(n_ent):
			if team_v[ei] == v.team:
				continue
			var ec2: Vector2 = cen_v[ei]
			var reach2: float = tmax + rad_v[ei]
			var edx2: float = ec2.x - vp.x
			var edy2: float = ec2.y - vp.y
			if edx2 * edx2 + edy2 * edy2 > reach2 * reach2:
				continue
			for tsi in (sols_v[ei] as Array):
				var t: CFSoldier = tsi
				var tdx: float = t.pos.x - vp.x
				var tdy: float = t.pos.y - vp.y
				if tdx * tdx + tdy * tdy > tmax2:
					continue
				var hit: bool = CFWorldSight._tank_can_spot_soldier_reuse(w, v, t) if reuse else CFWorldSight._tank_can_spot_soldier(w, v, t)
				if hit:
					t.set_spot_timer(v.team, 0.42)
					t.last_seen_us = t.pos
					w._note_contact(v.team, t.unit_id)
	for dr in w.drone_list:
		if not bool(dr["alive"]):
			continue
		var dteam: int = int(dr["team"])
		var dpos: Vector2 = dr["pos"]
		var srad: float = float(dr["spot_radius"])
		var srad2: float = srad * srad
		for ei in range(n_ent):
			if team_v[ei] == dteam:
				continue
			var ec3: Vector2 = cen_v[ei]
			var reach3: float = srad + rad_v[ei]
			var edx3: float = ec3.x - dpos.x
			var edy3: float = ec3.y - dpos.y
			if edx3 * edx3 + edy3 * edy3 > reach3 * reach3:
				continue
			for tsi in (sols_v[ei] as Array):
				var t: CFSoldier = tsi
				if t.pos.distance_squared_to(dpos) > srad2:
					continue
				if CFWorldSight.has_los(w, dpos, t.pos, 0, t.floor_level):
					t.set_spot_timer(dteam, 0.42)
					if dteam == CF.Team.US:
						t.last_seen_us = t.pos
					else:
						t.last_seen_ins = t.pos
					w._note_contact(dteam, t.unit_id)
		for v in w.vehicles:
			if not v.alive or v.team == dteam:
				continue
			if dpos.distance_to(v.pos) > srad:
				continue
			if CFWorldSight.has_los(w, dpos, v.pos, 0, 0):
				v.set_spot_timer(dteam, 0.42)
				if dteam == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				w._note_contact(dteam, v.unit_id)
	for v in w.vehicles:
		if not v.alive:
			continue
		var vrange: float = 620.0 * v.optics_spot_factor()
		var vrange2: float = vrange * vrange
		for o in w.vehicles:
			if not o.alive or o.team == v.team or o.id == v.id:
				continue
			var vdx: float = v.pos.x - o.pos.x
			var vdy: float = v.pos.y - o.pos.y
			if vdx * vdx + vdy * vdy > vrange2:
				continue
			if CFWorldSight.has_los(w, v.pos, o.pos, 0, 0):
				o.set_spot_timer(v.team, 0.42)
				if v.team == CF.Team.US:
					o.last_seen_us = o.pos
				else:
					o.last_seen_ins = o.pos
	w._update_mine_detection()

static func _note_contact(w: SimWorld, observer_team: int, enemy_unit_id: int) -> void:
	var key: String = "ever_us" if observer_team == CF.Team.US else "ever_ins"
	if not bool(w.units[enemy_unit_id][key]):
		w.units[enemy_unit_id][key] = true
		if w.first_contact_time < 0.0:
			w.first_contact_time = w.time
		w._emit_event({"type": "contact", "team": observer_team, "unit": enemy_unit_id, "pos": w.unit_center_pos(enemy_unit_id)})

static func _can_soldier_spot_target(w: SimWorld, o: CFSoldier, t: CFSoldier, base: float, fwd: Vector2) -> bool:
	var to: Vector2 = t.pos - o.pos
	var dist: float = to.length()
	if dist > base * 1.55:
		return false
	if t.is_special_forces and dist > CFSpecialSquads.SPECIAL_HIDE_RANGE_M and w.time - t.last_shot_time > CFSpecialSquads.SPECIAL_REVEAL_S:
		return false
	var conceal: float = 1.0
	if t.in_cover:
		conceal *= 0.78
	if t.stance == CF.Stance.CROUCH:
		conceal *= 0.90
	elif t.stance == CF.Stance.PRONE:
		conceal *= 0.68
	if t.moving:
		conceal *= 0.84
	if w.time - t.last_shot_time < 0.85:
		conceal *= 1.40
	var eff: float = base * conceal
	if dist > 115.0:
		# Observers notice movement behind them less easily.
		if to.normalized().dot(fwd) < -0.25:
			eff *= 0.74
		if dist > eff:
			return false
	if o.blind_timer > 0.0 and dist > 150.0:
		return false
	return CFWorldSight.has_los(w, o.pos, t.pos, o.floor_level, t.floor_level)

static func _can_soldier_spot_tank(w: SimWorld, o: CFSoldier, v: CFVehicle, base: float, fwd: Vector2) -> bool:
	var to: Vector2 = v.pos - o.pos
	var dist: float = to.length()
	var eff: float = base * 0.95
	if dist > 135.0:
		if to.normalized().dot(fwd) < -0.25:
			eff *= 0.78
		if dist > eff:
			return false
	return CFWorldSight.has_los(w, o.pos, v.pos, o.floor_level, 0)

## The list as a fresh array, for the caller outside sight.
static func _block_candidates(w: SimWorld, a: Vector2, b: Vector2) -> Array[int]:
	CFWorldSight._block_candidates_into(w, a, b)
	var out: Array[int] = []
	var n: int = w._cand_n
	for i in range(n):
		out.append(w._cand_buf[i])
	return out

## The same test as _can_soldier_spot_target, with the target numbers read from
## the tick's copy. The arithmetic and its order are the same, so it answers
## what the plain call answers.
static func _can_soldier_spot_target_reuse(w: SimWorld, o: CFSoldier, t: CFSoldier, base: float, fwd: Vector2) -> bool:
	var to: Vector2 = t.pos - o.pos
	var dist: float = to.length()
	if dist > base * 1.55:
		return false
	if w._spot_sf_hidden[t.id] == 1 and dist > CFSpecialSquads.SPECIAL_HIDE_RANGE_M:
		return false
	var eff: float = base * w._spot_conceal[t.id]
	if dist > 115.0:
		# Observers notice movement behind them less easily.
		if to.normalized().dot(fwd) < -0.25:
			eff *= 0.74
		if dist > eff:
			return false
	if o.blind_timer > 0.0 and dist > 150.0:
		return false
	return CFWorldSight.has_los(w, o.pos, t.pos, o.floor_level, t.floor_level)

static func _tank_can_spot_soldier(w: SimWorld, v: CFVehicle, t: CFSoldier) -> bool:
	var dist: float = v.pos.distance_to(t.pos)
	if t.is_special_forces and dist > CFSpecialSquads.SPECIAL_HIDE_RANGE_M and w.time - t.last_shot_time > CFSpecialSquads.SPECIAL_REVEAL_S:
		return false
	var conceal: float = 1.0
	if t.in_cover:
		conceal *= 0.78
	if t.stance == CF.Stance.CROUCH:
		conceal *= 0.90
	elif t.stance == CF.Stance.PRONE:
		conceal *= 0.68
	if t.moving:
		conceal *= 0.84
	if w.time - t.last_shot_time < 0.85:
		conceal *= 1.40
	if v.optics_lost() and dist > 110.0:
		return false
	if dist > 135.0 and dist > w.TANK_SPOT_RANGE * conceal * v.optics_spot_factor():
		return false
	return CFWorldSight.has_los(w, v.pos, t.pos, 0, t.floor_level)

static func _tank_can_spot_soldier_reuse(w: SimWorld, v: CFVehicle, t: CFSoldier) -> bool:
	var dist: float = v.pos.distance_to(t.pos)
	if w._spot_sf_hidden[t.id] == 1 and dist > CFSpecialSquads.SPECIAL_HIDE_RANGE_M:
		return false
	if v.optics_lost() and dist > 110.0:
		return false
	if dist > 135.0 and dist > w.TANK_SPOT_RANGE * w._spot_conceal[t.id] * v.optics_spot_factor():
		return false
	return CFWorldSight.has_los(w, v.pos, t.pos, 0, t.floor_level)

static func _update_spot_timers(w: SimWorld, dt: float) -> void:
	for s in w.soldiers:
		if s.spot_us > 0.0:
			s.spot_us = maxf(0.0, s.spot_us - dt)
		if s.spot_ins > 0.0:
			s.spot_ins = maxf(0.0, s.spot_ins - dt)
	for v in w.vehicles:
		if v.spot_us > 0.0:
			v.spot_us = maxf(0.0, v.spot_us - dt)
		if v.spot_ins > 0.0:
			v.spot_ins = maxf(0.0, v.spot_ins - dt)

static func _refresh_unit_spot_state(w: SimWorld, dt: float) -> void:
	# One pass over the men marks every unit seen by each side. A unit is seen
	# when any effective man in it is spotted, and a tank is seen by its vehicle.
	var n: int = w.units.size()
	var seen_us: PackedByteArray = PackedByteArray()
	var seen_ins: PackedByteArray = PackedByteArray()
	seen_us.resize(n)
	seen_ins.resize(n)
	seen_us.fill(0)
	seen_ins.fill(0)
	for s in w.soldiers:
		if not s.is_effective():
			continue
		var uid: int = s.unit_id
		if uid < 0 or uid >= n or String(w.units[uid]["kind"]) == "tank":
			continue
		if s.spot_us > 0.001:
			seen_us[uid] = 1
		if s.spot_ins > 0.001:
			seen_ins[uid] = 1
	for v in w.vehicles:
		if not v.alive:
			continue
		var vid_u: int = v.unit_id
		if vid_u < 0 or vid_u >= n or String(w.units[vid_u]["kind"]) != "tank":
			continue
		if v.spot_us > 0.001:
			seen_us[vid_u] = 1
		if v.spot_ins > 0.001:
			seen_ins[vid_u] = 1
	for unit_id in range(n):
		var unit: Dictionary = w.units[unit_id]
		if seen_us[unit_id] != 0:
			unit["spotted_us"] = true
			if not bool(unit["ever_us"]):
				unit["ever_us"] = true
			unit["last_us"] = w.unit_center_pos(unit_id)
			unit["lost_us"] = 0.0
		else:
			unit["spotted_us"] = false
			unit["lost_us"] = float(unit["lost_us"]) + dt
		if seen_ins[unit_id] != 0:
			unit["spotted_ins"] = true
			if not bool(unit["ever_ins"]):
				unit["ever_ins"] = true
			unit["last_ins"] = w.unit_center_pos(unit_id)
			unit["lost_ins"] = 0.0
		else:
			unit["spotted_ins"] = false
			unit["lost_ins"] = float(unit["lost_ins"]) + dt
