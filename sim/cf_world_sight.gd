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

## Statement profile for the tank optics pass (spot_tanks). Off unless a tool
## turns it on; when on it times the statements the pass spends its time in.
static var sp_on: bool = false
static var sp: Dictionary = {}
static var sp_in_tank: bool = false

static func sp_add(k: String, us: int) -> void:
	sp[k] = int(sp.get(k, 0)) + us

static func sp_count(k: String, n: int) -> void:
	sp[k] = int(sp.get(k, 0)) + n

static func _invalidate_los(w: SimWorld) -> void:
	w._los_epoch += 1
	if w._los_cache.size() > 3500:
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

static func has_los(w: SimWorld, a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	if a.distance_squared_to(b) < 1.0:
		return true
	var tank_code: int = CFWorldSight._current_tank_code(w)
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
	var kb: int = bx | (by << 12) | ((floor_a & 3) << 24) | ((floor_b & 3) << 26)
	var kc: int = (w.cover_serial & 2047) | ((w._fire_epoch & 1023) << 11) | ((w._smoke_epoch & 1023) << 21)
	var kd: int = w._los_epoch ^ (tank_code * 7919)
	var key: Vector4i = Vector4i(ka, kb, kc, kd)
	if w._los_cache.has(key):
		return bool(w._los_cache[key])
	var res: bool = w._has_los_uncached(a, b, floor_a, floor_b)
	if w._los_cache.size() > 4500:
		w._los_cache.clear()
	w._los_cache[key] = res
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
	w._block_cells.clear()
	w._block_rects.clear()
	w._block_blds.clear()
	w._block_parts.clear()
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

static func _add_block_rect(w: SimWorld, r: Rect2, bld: Variant, part: Dictionary) -> void:
	var idx: int = w._block_rects.size()
	w._block_rects.append(r)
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

static func _block_candidates(w: SimWorld, a: Vector2, b: Vector2) -> Array[int]:
	var out: Array[int] = []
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
			return cand
		cand.sort()
		var prev: int = -1
		for idx in cand:
			if idx != prev:
				out.append(idx)
				prev = idx
		return out
	# Walk the block cells the segment crosses instead of its whole bounding box.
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
		return out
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
	return out

static func _has_los_uncached(w: SimWorld, a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	var _lst: bool = CFWorldSight.sp_on and CFWorldSight.sp_in_tank
	var _t0: int = Time.get_ticks_usec() if _lst else 0
	if _lst:
		CFWorldSight.sp_count("los_n", 1)
	# Smoke clouds block sight both ways. They grow quickly and thin at the end.
	for c in w.smoke_clouds:
		if float(c["life"]) <= 0.15:
			continue
		var grow: float = clampf(float(c["age"]) / 0.55, 0.45, 1.0)
		var thin: float = clampf(float(c["life"]) / 2.5, 0.35, 1.0)
		if CFGeo.seg_point_dist(a, b, c["pos"]) <= float(c["radius"]) * grow * (0.72 + 0.28 * thin):
			return false
	if _lst:
		CFWorldSight.sp_add("los_smoke", Time.get_ticks_usec() - _t0)
		_t0 = Time.get_ticks_usec()
	if floor_a != floor_b:
		for bld in w.buildings:
			if bld.room_at(a, floor_a) >= 0 and bld.room_at(b, floor_b) >= 0:
				return false
	if _lst:
		CFWorldSight.sp_add("los_floor", Time.get_ticks_usec() - _t0)
		_t0 = Time.get_ticks_usec()
	for bld in w.buildings:
		var bb: CFBuilding = bld
		# Active fire smoke blocks line of sight.
		for f in bb.fires:
			if float(f["life"]) > 0.0 and CFGeo.seg_point_dist(a, b, f["pos"]) <= 50.0:
				return false
	if _lst:
		CFWorldSight.sp_add("los_fires", Time.get_ticks_usec() - _t0)
		_t0 = Time.get_ticks_usec()
	CFWorldSight._ensure_block_index(w)
	if _lst:
		CFWorldSight.sp_add("los_idx", Time.get_ticks_usec() - _t0)
		_t0 = Time.get_ticks_usec()
	var _cands: Array[int] = CFWorldSight._block_candidates(w, a, b)
	if _lst:
		CFWorldSight.sp_add("los_cand", Time.get_ticks_usec() - _t0)
		CFWorldSight.sp_count("los_ncand", _cands.size())
		_t0 = Time.get_ticks_usec()
	for bi in _cands:
		if w._block_blds[bi] != null:
			if w.battle_size >= CF.SIZE_GRAND:
				var gb_l: CFBuilding = w._block_blds[bi]
				if gb_l.state >= CF.BuildingState.RUINED or bool((w._block_parts[bi] as Dictionary).get("breached", false)):
					continue
			if CFGeo.seg_rect_intersects(a, b, w._block_rects[bi].grow(0.3)):
				if _lst:
					CFWorldSight.sp_add("los_rects", Time.get_ticks_usec() - _t0)
				return false
		else:
			if w.battle_size >= CF.SIZE_GRAND:
				var gc_l: Dictionary = w._block_parts[bi]
				if bool(gc_l.get("crushed", false)) or not bool(gc_l.get("tall", false)):
					continue
			if CFGeo.seg_rect_intersects(a, b, w._block_rects[bi]):
				if _lst:
					CFWorldSight.sp_add("los_rects", Time.get_ticks_usec() - _t0)
				return false
	if _lst:
		CFWorldSight.sp_add("los_rects", Time.get_ticks_usec() - _t0)
		_t0 = Time.get_ticks_usec()
	for v in w.vehicles:
		if v.alive and a.distance_to(v.pos) > 34.0 and b.distance_to(v.pos) > 34.0:
			var vr: float = maxf(16.0, v.radius - 2.0)
			if CFGeo.seg_rect_intersects(a, b, Rect2(v.pos - Vector2(vr, vr), Vector2(vr * 2.0, vr * 2.0))):
				return false
	if _lst:
		CFWorldSight.sp_add("los_veh", Time.get_ticks_usec() - _t0)
	return true

static func _refresh_spotting(w: SimWorld) -> void:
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
			if w._can_soldier_spot_target(o, t, base, fwd):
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
			if w._can_soldier_spot_tank(o, v, base, fwd):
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
			if w._tank_can_spot_soldier(v, t):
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
static func _refresh_spotting_grand(w: SimWorld) -> void:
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
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_entries")
	var _osp: bool = CFWorldSight.sp_on
	for o in w.soldiers:
		if not o.is_effective():
			continue
		var _o0: int = Time.get_ticks_usec() if _osp else 0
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
		if _osp:
			CFWorldSight.sp_add("obs_setup", Time.get_ticks_usec() - _o0)
			CFWorldSight.sp_count("n_obs", 1)
			_o0 = Time.get_ticks_usec()
		for ei in range(n_ent):
			if team_v[ei] == o.team:
				if _osp:
					CFWorldSight.sp_add("obs_cull", Time.get_ticks_usec() - _o0)
					CFWorldSight.sp_count("n_obs_squads", 1)
					_o0 = Time.get_ticks_usec()
				continue
			var ec: Vector2 = cen_v[ei]
			var reach: float = max_r + rad_v[ei]
			var edx: float = ec.x - op.x
			var edy: float = ec.y - op.y
			var _ofar: bool = edx * edx + edy * edy > reach * reach
			if _osp:
				CFWorldSight.sp_add("obs_cull", Time.get_ticks_usec() - _o0)
				CFWorldSight.sp_count("n_obs_squads", 1)
				_o0 = Time.get_ticks_usec()
			if _ofar:
				continue
			for tsi in (sols_v[ei] as Array):
				var t: CFSoldier = tsi
				var ddx: float = t.pos.x - op.x
				var ddy: float = t.pos.y - op.y
				var _onear: bool = ddx * ddx + ddy * ddy <= max_r2
				if _osp:
					CFWorldSight.sp_add("obs_man_dist", Time.get_ticks_usec() - _o0)
					CFWorldSight.sp_count("n_obs_men", 1)
					_o0 = Time.get_ticks_usec()
				if not _onear:
					continue
				if _osp:
					CFWorldSight.sp_in_tank = true
				var _ohit: bool = w._can_soldier_spot_target(o, t, base, fwd)
				if _osp:
					CFWorldSight.sp_in_tank = false
					CFWorldSight.sp_add("obs_can_spot", Time.get_ticks_usec() - _o0)
					CFWorldSight.sp_count("n_obs_spot_calls", 1)
					_o0 = Time.get_ticks_usec()
				if _ohit:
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
			if w._can_soldier_spot_tank(o, v, base, fwd):
				v.set_spot_timer(o.team, 0.42)
				if o.team == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				w._note_contact(o.team, v.unit_id)
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_obs")
	for v in w.vehicles:
		if not v.alive:
			continue
		var tmax: float = maxf(135.0, w.TANK_SPOT_RANGE * 1.4 * v.optics_spot_factor())
		var tmax2: float = tmax * tmax
		var vp: Vector2 = v.pos
		var _psp: bool = CFWorldSight.sp_on
		var _t0: int = Time.get_ticks_usec() if _psp else 0
		if _psp:
			CFWorldSight.sp_count("n_tanks", 1)
		for ei in range(n_ent):
			if team_v[ei] == v.team:
				if _psp:
					CFWorldSight.sp_add("squad_cull", Time.get_ticks_usec() - _t0)
					CFWorldSight.sp_count("n_squads", 1)
					_t0 = Time.get_ticks_usec()
				continue
			var ec2: Vector2 = cen_v[ei]
			var reach2: float = tmax + rad_v[ei]
			var edx2: float = ec2.x - vp.x
			var edy2: float = ec2.y - vp.y
			var _far: bool = edx2 * edx2 + edy2 * edy2 > reach2 * reach2
			if _psp:
				CFWorldSight.sp_add("squad_cull", Time.get_ticks_usec() - _t0)
				CFWorldSight.sp_count("n_squads", 1)
				_t0 = Time.get_ticks_usec()
			if _far:
				continue
			for tsi in (sols_v[ei] as Array):
				var t: CFSoldier = tsi
				var tdx: float = t.pos.x - vp.x
				var tdy: float = t.pos.y - vp.y
				var _near: bool = tdx * tdx + tdy * tdy <= tmax2
				if _psp:
					CFWorldSight.sp_add("man_dist", Time.get_ticks_usec() - _t0)
					CFWorldSight.sp_count("n_men", 1)
					_t0 = Time.get_ticks_usec()
				if not _near:
					continue
				if _psp:
					CFWorldSight.sp_in_tank = true
				var _hit: bool = w._tank_can_spot_soldier(v, t)
				if _psp:
					CFWorldSight.sp_in_tank = false
				if _psp:
					CFWorldSight.sp_add("can_spot", Time.get_ticks_usec() - _t0)
					CFWorldSight.sp_count("n_spot_calls", 1)
					_t0 = Time.get_ticks_usec()
				if _hit:
					t.set_spot_timer(v.team, 0.42)
					t.last_seen_us = t.pos
					w._note_contact(v.team, t.unit_id)
					if _psp:
						CFWorldSight.sp_add("hit_book", Time.get_ticks_usec() - _t0)
						CFWorldSight.sp_count("n_hits", 1)
						_t0 = Time.get_ticks_usec()
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_tanks")
	var _dt0: int = Time.get_ticks_usec() if CFWorldSight.sp_on else 0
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
	if CFWorldSight.sp_on:
		CFWorldSight.sp_add("drones", Time.get_ticks_usec() - _dt0)
		CFWorldSight.sp_count("n_dromes", w.drone_list.size())
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_drones")
	var _ct0: int = Time.get_ticks_usec() if CFWorldSight.sp_on else 0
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
	if CFWorldSight.sp_on:
		CFWorldSight.sp_add("vehcrew", Time.get_ticks_usec() - _ct0)
		CFWorldSight.sp_count("n_crew_tanks", w.vehicles.size())
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_vehcrew")
	var _mt0: int = Time.get_ticks_usec() if CFWorldSight.sp_on else 0
	w._update_mine_detection()
	if CFWorldSight.sp_on:
		CFWorldSight.sp_add("mines", Time.get_ticks_usec() - _mt0)
	if SimWorld.step_prof_on:
		SimWorld.sp_mark("spot_mines")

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
	var _psp: bool = CFWorldSight.sp_on
	var _t0: int = Time.get_ticks_usec() if _psp else 0
	var _res: bool = CFWorldSight.has_los(w, v.pos, t.pos, 0, t.floor_level)
	if _psp:
		CFWorldSight.sp_add("tank_los", Time.get_ticks_usec() - _t0)
		CFWorldSight.sp_count("n_los", 1)
	return _res

static func _update_spot_timers(w: SimWorld, dt: float) -> void:
	for s in w.soldiers:
		s.spot_us = maxf(0.0, s.spot_us - dt)
		s.spot_ins = maxf(0.0, s.spot_ins - dt)
	for v in w.vehicles:
		v.spot_us = maxf(0.0, v.spot_us - dt)
		v.spot_ins = maxf(0.0, v.spot_ins - dt)

static func _refresh_unit_spot_state(w: SimWorld, dt: float) -> void:
	for unit_id in range(w.units.size()):
		var unit: Dictionary = w.units[unit_id]
		for team in [CF.Team.US, CF.Team.INS]:
			var vis: bool = w.unit_is_spotted_by(team, unit_id)
			var suffix: String = "us" if team == CF.Team.US else "ins"
			if vis:
				unit["spotted_" + suffix] = true
				if not bool(unit["ever_" + suffix]):
					unit["ever_" + suffix] = true
				unit["last_" + suffix] = w.unit_center_pos(unit_id)
				unit["lost_" + suffix] = 0.0
			else:
				unit["spotted_" + suffix] = false
				unit["lost_" + suffix] = float(unit["lost_" + suffix]) + dt
