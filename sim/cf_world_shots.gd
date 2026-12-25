class_name CFWorldShots
extends RefCounted
## Bullets, shells and throws: the shooting path a fired round takes from the
## muzzle to the damage it does, one area of sim_world.gd moved here by C3 step
## 3 with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same. Round
## order, damage order and the world's own random number generator do not move,
## so a battle runs the same frames and the same numbers.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

# Projectiles
# ---------------------------------------------------------------------------

## A round only cares about the men near the line it flies on. The whole field
## army is 768 men, and scanning all of them for every round was the biggest
## cost in the step. One cell index of the living men is built per projectile
## pass and each round asks only for the cells its path can reach.
## The candidate list is sorted by soldier index, so a round considers the same
## men in the same order it always did and the battle runs the same frames.
const GRID_CELL: float = 96.0

static func _cell_key(p: Vector2) -> int:
	var cx: int = int(floorf(p.x / GRID_CELL))
	var cy: int = int(floorf(p.y / GRID_CELL))
	return cx * 1048576 + cy

static func build_grid(w: SimWorld) -> Dictionary:
	var g: Dictionary = {}
	for i in range(w.soldiers.size()):
		var s: CFSoldier = w.soldiers[i]
		if not s.is_effective():
			continue
		var k: int = _cell_key(s.pos)
		var arr: Array = g.get(k, [])
		if arr.is_empty() and not g.has(k):
			g[k] = arr
		arr.append(i)
	return g

## Soldier indices in every cell that touches the box around the two points,
## sorted, so a caller walks the same men in the same order as a full scan.
static func grid_ids(g: Dictionary, a: Vector2, b: Vector2, r: float) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var x0: int = int(floorf((minf(a.x, b.x) - r) / GRID_CELL))
	var x1: int = int(floorf((maxf(a.x, b.x) + r) / GRID_CELL))
	var y0: int = int(floorf((minf(a.y, b.y) - r) / GRID_CELL))
	var y1: int = int(floorf((maxf(a.y, b.y) + r) / GRID_CELL))
	for cx in range(x0, x1 + 1):
		for cy in range(y0, y1 + 1):
			var arr: Array = g.get(cx * 1048576 + cy, [])
			for i in arr:
				out.append(int(i))
	out.sort()
	return out

static func _make_projectile(w: SimWorld, kind: String, team: int, pos: Vector2, angle: float, speed: float, max_range: float, dmin: float, dmax: float, weapon_id: String, owner_soldier_id: int, owner_unit_id: int, owner_vehicle_id: int, manual_fire: bool, suppress_power: float = 0.0) -> CFProjectile:
	var p: CFProjectile = CFProjectile.new()
	p.id = w._next_proj_id
	w._next_proj_id += 1
	p.path_id = p.id
	p.kind = kind
	p.team = team
	p.owner_soldier_id = owner_soldier_id
	p.owner_unit_id = owner_unit_id
	p.owner_vehicle_id = owner_vehicle_id
	p.weapon_id = weapon_id
	p.pos = pos
	p.prev_pos = pos
	p.dir = Vector2.from_angle(angle)
	p.speed = speed
	p.remaining = max_range
	p.total_range = max_range
	p.damage_min = dmin
	p.damage_max = dmax
	p.manual_fire = manual_fire
	p.supp_power = suppress_power
	w.projectiles.append(p)
	return p

static func _update_projectiles(w: SimWorld, dt: float) -> void:
	var grid: Dictionary = {} if w.projectiles.is_empty() else build_grid(w)
	var i: int = 0
	while i < w.projectiles.size():
		var p: CFProjectile = w.projectiles[i]
		if not p.alive:
			w.projectiles.remove_at(i)
			continue
		if p.kind == "bullet" or p.kind == "coax":
			w._update_bullet(p, dt, grid)
		else:
			w._update_explosive(p, dt, grid)
		if p.alive:
			i += 1
		else:
			w.projectiles.remove_at(i)

static func _update_bullet(w: SimWorld, p: CFProjectile, dt: float, grid: Variant = null) -> void:
	var g: Dictionary = grid if grid != null else build_grid(w)
	var step_len: float = minf(p.speed * dt, p.remaining)
	if step_len <= 0.0:
		p.alive = false
		return
	var prev: Vector2 = p.pos
	var np: Vector2 = prev + p.dir * step_len
	w._check_civilian_bullet_path(prev, np, p.team)
	var best_t: float = 2.0
	var hit_kind: String = ""
	var hit_soldier: CFSoldier = null
	var hit_bld: CFBuilding = null
	var hit_vehicle: CFVehicle = null
	var hit_part: Dictionary = {}
	# Intact walls, the load-bearing core and tall covers stop bullets. Doors,
	# breaches and window openings (glass) are transparent.
	w._ensure_block_index()
	for bi in w._block_candidates(prev, np):
		if w.battle_size >= CF.SIZE_GRAND:
			if w._block_blds[bi] != null:
				var gb_b: CFBuilding = w._block_blds[bi]
				if gb_b.state >= CF.BuildingState.RUINED or bool((w._block_parts[bi] as Dictionary).get("breached", false)):
					continue
			else:
				var gc_b: Dictionary = w._block_parts[bi]
				if bool(gc_b.get("crushed", false)) or not bool(gc_b.get("tall", false)):
					continue
		var t: float = CFGeo.seg_rect_t(prev, np, w._block_rects[bi])
		if t >= 0.0 and t <= 1.0 and t < best_t:
			best_t = t
			var bref: Variant = w._block_blds[bi]
			if bref != null:
				hit_kind = "building"
				hit_bld = bref as CFBuilding
				hit_part = w._block_parts[bi]
			else:
				hit_kind = "cover"
	# Vehicle hulls stop small arms. Bullets that beat the side armor hurt the hull.
	for v in w.vehicles:
		if not v.alive or v.team == p.team or v.id == p.owner_vehicle_id:
			continue
		var vr: float = v.radius * 0.96
		var tv: float = CFGeo.seg_rect_t(prev, np, Rect2(v.pos - Vector2(vr, vr), Vector2(vr * 2.0, vr * 2.0)))
		if tv >= 0.0 and tv <= 1.0 and tv < best_t:
			best_t = tv
			hit_kind = "armor"
			hit_vehicle = v
	# Enemy bodies near the path.
	var near: PackedInt32Array = grid_ids(g, prev, np, step_len + 40.0)
	for ni in near:
		var e: CFSoldier = w.soldiers[ni]
		if not e.is_effective() or e.team == p.team:
			continue
		if e.pos.distance_squared_to(prev) > (step_len + 40.0) * (step_len + 40.0):
			continue
		var te: float = CFGeo.seg_point_t(prev, np, e.pos)
		var cp: Vector2 = prev + (np - prev) * te
		var ray_d2: float = cp.distance_squared_to(e.pos)
		# Exposure is at least 0.24, so the hit radius is at most 6.4 px.
		# Skip the exposure lookup for bullets that cannot hit this man.
		if ray_d2 > 40.96:
			continue
		var hit_radius: float = 6.4 * w.get_exposure(e, prev)
		if sqrt(ray_d2) <= hit_radius:
			if te < best_t:
				best_t = te
				hit_kind = "soldier"
				hit_soldier = e
	# Near misses suppress enemy soldiers. Heavier weapons suppress more.
	var spow: float = p.supp_power if p.supp_power > 0.0 else 0.9
	for ni in grid_ids(g, prev, np, 38.0):
		var ns: CFSoldier = w.soldiers[ni]
		if not ns.is_effective() or ns.team == p.team:
			continue
		if ns == hit_soldier:
			continue
		var dn: float = CFGeo.seg_point_dist(prev, np, ns.pos)
		if dn <= 38.0:
			w.apply_suppression(ns, (2.4 if p.kind == "bullet" else 3.2) * spow)
	if hit_kind != "":
		var hp: Vector2 = prev.lerp(np, clampf(best_t, 0.0, 1.0))
		p.pos = hp
		p.alive = false
		match hit_kind:
			"soldier":
				if hit_soldier != null:
					var dmg: float = w.rng.randf_range(p.damage_min, p.damage_max)
					if p.owner_vehicle_id >= 0:
						# Vehicle MG fire suppresses; hard cover and crouching men soak most of it.
						var expo: float = w.get_exposure(hit_soldier, prev)
						dmg *= clampf(expo, 0.32, 1.0)
						if hit_soldier.in_cover and hit_soldier.stance == CF.Stance.CROUCH:
							dmg *= 0.35
					w.apply_damage_to_soldier(hit_soldier, dmg, p.owner_soldier_id, p.team, p.owner_unit_id, p.weapon_id, p.owner_vehicle_id)
					w._add_effect({"type": "impact", "pos": hp, "vel": Vector2(-p.dir.x * 14.0, -p.dir.y * 14.0), "life": 0.2, "max_life": 0.2, "radius": 4.0, "seed": w._next_seed()})
			"building":
				w._add_effect({"type": "impact", "pos": hp, "vel": Vector2(-p.dir.x * 16.0, -p.dir.y * 16.0), "life": 0.22, "max_life": 0.22, "radius": 4.0, "seed": w._next_seed()})
				if hit_bld != null and not hit_part.is_empty() and hit_bld.state < CF.BuildingState.RUINED:
					# Special forces shoot a building apart faster than a line squad.
					var bfac: float = 1.0
					if p.owner_soldier_id >= 0 and p.owner_soldier_id < w.soldiers.size():
						bfac = CFSpecialSquads.building_damage_factor(w.soldiers[p.owner_soldier_id].is_special_forces)
					var sres: Dictionary = hit_bld.apply_small_arms_hit(hp, p.weapon_id, {"damage_factor": bfac})
					w._on_local_damage(hit_bld, sres, hp, p.team)
				if w.rng.randf() < 0.45:
					w._emit_event({"type": "ricochet", "pos": hp, "surface": "wall", "team": p.team})
			"cover":
				w._add_effect({"type": "impact", "pos": hp, "vel": Vector2(-p.dir.x * 16.0, -p.dir.y * 16.0), "life": 0.22, "max_life": 0.22, "radius": 4.0, "seed": w._next_seed()})
				if w.rng.randf() < 0.45:
					w._emit_event({"type": "ricochet", "pos": hp, "surface": "cover", "team": p.team})
			"armor":
				w._add_effect({"type": "spark", "pos": hp, "vel": Vector2(-p.dir.x * 26.0, -p.dir.y * 26.0), "life": 0.22, "max_life": 0.22, "radius": 4.0, "seed": w._next_seed()})
				if hit_vehicle != null:
					var aside: String = hit_vehicle.armor_side(p.dir)
					var pen: float = CFWeapons.bullet_penetration(p.weapon_id)
					if pen > hit_vehicle.armor_threshold(aside):
						var bdmg: float = w.rng.randf_range(p.damage_min, p.damage_max) * CFDamageTable.vehicle_damage(1.0, p.kind, hit_vehicle.kind) * hit_vehicle.armor_mult(aside) * 0.16
						hit_vehicle.hp = maxf(0.0, hit_vehicle.hp - bdmg)
						hit_vehicle.last_hit_side = aside
						hit_vehicle.hit_flash = 0.1
						w.stats[p.team]["hits"] += 1
						w._emit_event({"type": "vehicle_penetrated", "vehicle": hit_vehicle.id, "pos": hp, "side": aside, "damage": bdmg, "team": hit_vehicle.team})
						if hit_vehicle.hp <= 0.0:
							w._destroy_vehicle(hit_vehicle, p, "small_arms")
					else:
						w._emit_event({"type": "ricochet", "pos": hp, "surface": "armor", "team": p.team})
		return
	p.prev_pos = prev
	p.pos = np
	p.remaining -= step_len
	if p.remaining <= 0.0:
		p.alive = false

static func _update_explosive(w: SimWorld, p: CFProjectile, dt: float, grid: Variant = null) -> void:
	var g: Dictionary = grid if grid != null else build_grid(w)
	# Smoke grenades lob to the target point and pop into a smoke cloud. They do no harm.
	if p.kind == "smoke_grenade":
		var sstep: float = minf(p.speed * dt, p.remaining)
		p.prev_pos = p.pos
		p.pos += p.dir * sstep
		p.remaining -= sstep
		if p.remaining <= 0.0:
			w._detonate(p, p.pos, g)
		return
	# ATGM is fire-and-forget: it steers toward the locked vehicle and attacks its top.
	if p.kind == "atgm" and p.homing:
		var tv_tgt: CFVehicle = null
		if p.target_vehicle_id >= 0 and p.target_vehicle_id < w.vehicles.size():
			tv_tgt = w.vehicles[p.target_vehicle_id]
		var aim_pos: Vector2 = p.target_pos
		if tv_tgt != null and tv_tgt.alive:
			aim_pos = tv_tgt.pos
			p.target_pos = aim_pos
		var want_a: float = (aim_pos - p.pos).angle()
		var cur_a: float = p.dir.angle()
		var turn_max: float = 2.6 * dt
		p.dir = Vector2.from_angle(wrapf(cur_a + clampf(CF.angle_diff(want_a, cur_a), -turn_max, turn_max), -PI, PI))
		if (tv_tgt == null or not tv_tgt.alive) and p.pos.distance_to(aim_pos) <= 18.0:
			w._detonate(p, p.pos, g)
			return
	var step_len: float = minf(p.speed * dt, p.remaining)
	if step_len <= 0.0:
		w._detonate(p, p.pos, g)
		return
	var prev: Vector2 = p.pos
	var np: Vector2 = prev + p.dir * step_len
	var best_t: float = 2.0
	# Intact building footprints stop rockets and shells.
	for bld in w.buildings:
		if bld.state >= CF.BuildingState.RUINED:
			continue
		var tb: float = CFGeo.seg_rect_t(prev, np, (bld.rect as Rect2).grow(5.0))
		if tb >= 0.0 and tb <= 1.0 and tb < best_t:
			best_t = tb
	# Tall covers stop rockets and shells.
	for c in w.covers:
		if bool(c["crushed"]) or not bool(c["tall"]):
			continue
		var tc: float = CFGeo.seg_rect_t(prev, np, c["rect"])
		if tc >= 0.0 and tc <= 1.0 and tc < best_t:
			best_t = tc
	# Enemy armor.
	for v in w.vehicles:
		if not v.alive or v.team == p.team:
			continue
		var tv: float = CFGeo.seg_point_t(prev, np, v.pos)
		var cv: Vector2 = prev + (np - prev) * tv
		if cv.distance_to(v.pos) <= v.radius + 3.0 and tv < best_t:
			best_t = tv
	# Enemy bodies near the path can take a direct hit.
	for ni in grid_ids(g, prev, np, step_len + 40.0):
		var e: CFSoldier = w.soldiers[ni]
		if not e.is_effective() or e.team == p.team:
			continue
		if e.pos.distance_squared_to(prev) > (step_len + 30.0) * (step_len + 30.0):
			continue
		var te: float = CFGeo.seg_point_t(prev, np, e.pos)
		var ce: Vector2 = prev + (np - prev) * te
		if ce.distance_to(e.pos) <= 10.0 and te < best_t:
			best_t = te
	if best_t <= 1.0:
		var hp: Vector2 = prev.lerp(np, clampf(best_t, 0.0, 1.0))
		p.pos = hp
		# A rocket that hits inside its arming distance is a dud: no blast, no damage.
		if p.arming_px > 0.0 and p.traveled + best_t * step_len < p.arming_px:
			w._dud(p, hp)
			return
		w._detonate(p, hp, g)
		return
	p.prev_pos = prev
	p.pos = np
	p.remaining -= step_len
	p.traveled += step_len
	if p.remaining <= 0.0:
		w._detonate(p, np, g)

static func _on_local_damage(w: SimWorld, b: CFBuilding, res: Dictionary, pos: Vector2, team: int = -1) -> void:
	if not bool(res.get("hit_part", false)):
		return
	if bool(res.get("window_broken", false)):
		b.window_dirty()
		w._los_changed(b.rect)
		for i in range(4):
			w._add_effect({"type": "spark", "pos": pos + Vector2(w.rng.randf_range(-5.0, 5.0), w.rng.randf_range(-5.0, 5.0)), "vel": Vector2(w.rng.randf_range(-22.0, 22.0), w.rng.randf_range(-22.0, 22.0)), "life": w.rng.randf_range(0.2, 0.4), "max_life": 0.4, "radius": 2.2, "seed": w._next_seed()})
		w._emit_event({"type": "window_break", "pos": pos, "building": w._building_index(b), "team": team})
	return
	if bool(res.get("changed", false)):
		w._on_state_changed(b, int(res.get("old_state", b.state)), pos)
	elif bool(res.get("breached", false)) and res.get("breach", null) != null:
		var br: Dictionary = res["breach"]
		w._add_rubble_for_breach(b, br, b.state)
		for i in range(5):
			w._add_effect({"type": "dust", "pos": br["pos"] + Vector2(w.rng.randf_range(-16.0, 16.0), w.rng.randf_range(-10.0, 10.0)), "vel": Vector2(w.rng.randf_range(-8.0, 8.0), w.rng.randf_range(-14.0, -3.0)), "life": w.rng.randf_range(1.4, 2.6), "max_life": 2.6, "radius": w.rng.randf_range(8.0, 14.0), "seed": w._next_seed()})
		w._apply_dust_to_occupants(b, 2.0, pos)
		w._emit_event({"type": "breach", "pos": br["pos"], "building": w._building_index(b), "inner": bool(br.get("inner", false)), "small_arms": true})
		w._rebuild_nav(Rect2((br["pos"] as Vector2) - Vector2(80.0, 80.0), Vector2(160.0, 160.0)), false)
		w._los_changed(Rect2((br["pos"] as Vector2) - Vector2(40.0, 40.0), Vector2(80.0, 80.0)))

## A rocket that has not armed yet: it falls to the ground and does nothing.
static func _dud(w: SimWorld, p: CFProjectile, pos: Vector2) -> void:
	p.alive = false
	p.pos = pos
	w._add_effect({"type": "dust", "pos": pos, "vel": Vector2(0.0, -6.0), "life": 0.5, "max_life": 0.5, "radius": 8.0, "seed": w._next_seed()})
	w._emit_event({"type": "dud", "pos": pos, "team": p.team, "weapon": p.weapon_id})

static func _detonate(w: SimWorld, p: CFProjectile, pos: Vector2, grid: Variant = null) -> void:
	if not p.alive:
		return
	p.alive = false
	p.pos = pos
	if p.kind == "smoke_grenade":
		w._spawn_smoke_cloud(pos, CFSupport.SMOKE_GRENADE_RADIUS, CFSupport.SMOKE_GRENADE_LIFE, p.team, "smoke_grenade")
		w._add_effect({"type": "smoke", "pos": pos, "vel": Vector2(0.0, -8.0), "life": 2.2, "max_life": 2.2, "radius": 26.0, "seed": w._next_seed()})
		w._add_effect({"type": "dust", "pos": pos, "vel": Vector2.ZERO, "life": 0.9, "max_life": 0.9, "radius": 20.0, "seed": w._next_seed()})
		return
	var is_shell: bool = p.kind == "shell"
	var is_throw: bool = p.kind in ["grenade", "molotov"]
	w._kill_civilians_in_blast(pos, 70.0 if is_shell else (46.0 if not is_throw else 34.0), p.team)
	var is_armor_hit: bool = p.kind in ["rocket", "shell", "atgm", "rocket_pod"]
	var radius: float = 70.0 if is_shell else 46.0
	var base_dmg: float = 84.0 if is_shell else 74.0
	if p.kind == "atgm":
		radius = 58.0
		base_dmg = 76.0
	elif p.kind == "rocket_pod":
		radius = 42.0
		base_dmg = 40.0
	elif p.kind == "grenade":
		radius = 42.0
		base_dmg = 48.0
	elif p.kind == "molotov":
		radius = 34.0
		base_dmg = 22.0
	if is_throw:
		w._add_effect({"type": "fire", "pos": pos, "vel": Vector2(0, -14.0), "life": 0.5, "max_life": 0.5, "radius": 12.0 if p.kind == "molotov" else 7.0, "seed": w._next_seed()})
		w._add_effect({"type": "smoke", "pos": pos, "vel": Vector2(0, -10.0), "life": 1.4, "max_life": 1.4, "radius": 10.0, "seed": w._next_seed()})
	else:
		w._spawn_explosion_effects(pos, radius)
		w._add_decal({"type": "crater", "pos": pos, "life": 999.0, "radius": radius * 0.34})
	w._emit_event({"type": "explosion", "pos": pos, "radius": radius, "shell": is_shell, "weapon": p.weapon_id, "throwable": is_throw})
	# Armor hit: rockets, shells, ATGMs and thrown weapons against vehicles.
	for v in w.vehicles:
		if not v.alive or v.team == p.team:
			continue
		if v.pos.distance_to(pos) > maxf(32.0, v.radius + 6.0):
			continue
		if is_throw:
			w._hit_vehicle_with_throwable(v, p, pos)
		elif is_armor_hit:
			w._hit_tank_with_rocket(v, p, pos, "top" if (p.kind == "atgm" or p.top_attack) else "")
	# Cache each man's pre-blast wall protection so a fresh breach does not erase it.
	# The building damage: any intact building near the impact takes a heavy hit.
	var hit_b: CFBuilding = null
	if is_armor_hit:
		hit_b = w._building_at_point(pos, 16.0)
		if hit_b != null and hit_b.state >= CF.BuildingState.GROUND_CLEARED:
			hit_b = null
	# Only a hit building needs the per-man wall protection, so the 768 man scan
	# is skipped for a blast in the open.
	var blast_factors: Dictionary = {}
	if hit_b != null:
		for s0 in w.soldiers:
			var bf0: float = 1.0
			for bld0 in w.buildings:
				if (bld0.rect as Rect2).grow(4.0).has_point(s0.pos):
					bf0 = (bld0 as CFBuilding).blast_factor_at(pos, s0.pos, s0.floor_level)
					break
			blast_factors[s0.id] = bf0
	if hit_b != null:
		w._damage_building(pos, hit_b, p, {})
	# Blast and fragments against exposed soldiers. Men on the far side of a wall in the
	# hit building take much less harm; men in the hit room take full blast and fragments.
	var g: Dictionary = grid if grid != null else build_grid(w)
	for si in grid_ids(g, pos, pos, radius + 70.0):
		var s: CFSoldier = w.soldiers[si]
		if not s.is_effective() or s.team == p.team:
			continue
		var d: float = s.pos.distance_to(pos)
		if d <= radius + 70.0:
			var falloff: float = clampf(1.0 - d / (radius + 70.0), 0.0, 1.0)
			var bf_sup: float = float(blast_factors.get(s.id, 1.0)) if hit_b != null else 1.0
			w.apply_suppression(s, (58.0 if is_shell else 42.0) * (0.4 + 0.6 * falloff) * (0.5 + 0.5 * bf_sup))
		if d <= radius:
			var raw: float = base_dmg * (1.0 - 0.72 * pow(d / radius, 1.2))
			var exposure: float = w.get_exposure(s, pos)
			var bf: float = float(blast_factors.get(s.id, 1.0))
			var dmg: float = raw * maxf(0.24, exposure) * bf
			w.apply_damage_to_soldier(s, dmg, p.owner_soldier_id, p.team, p.owner_unit_id, p.kind, p.owner_vehicle_id)

static func _damage_building(w: SimWorld, hit_pos: Vector2, b: CFBuilding = null, proj: CFProjectile = null, opts: Dictionary = {}) -> Dictionary:
	w.building_hits += 1
	var hit_b: CFBuilding = b
	if hit_b == null:
		hit_b = w._building_at_point(hit_pos, 16.0)
	if hit_b == null:
		return {}
	if hit_b.state == CF.BuildingState.GROUND_CLEARED:
		return {}
	var bi: int = w._building_index(hit_b)
	var kind: String = String(opts.get("kind", "rpg" if (proj != null and proj.kind in ["rocket", "atgm", "rocket_pod", "grenade", "molotov"]) else "shell"))
	var sdamage: float = float(opts.get("structural_damage", CFBuilding.HARD_HIT_SHELL if kind in ["shell", "tank", "cannon"] else CFBuilding.HARD_HIT_RPG))
	var old_state: int = hit_b.state
	var res: Dictionary = hit_b.take_heavy_hit(hit_pos, {"kind": kind, "structural_damage": sdamage, "skip_stage": bool(opts.get("skip_stage", false))})
	res["building"] = hit_b
	var new_state: int = hit_b.state
	var bp: Vector2 = hit_pos
	for br0 in res["breaches"]:
		var br: Dictionary = br0
		w._add_rubble_for_breach(hit_b, br, new_state)
		w._emit_event({"type": "breach", "pos": br["pos"], "building": bi, "inner": bool(br.get("inner", false))})
	if res["breach"] != null:
		bp = (res["breach"] as Dictionary)["pos"]
	# Dust and debris thrown out for several seconds.
	for i in range(12):
		var off: Vector2 = Vector2(w.rng.randf_range(-55.0, 55.0), w.rng.randf_range(-30.0, 30.0))
		w._add_effect({"type": "dust", "pos": bp + off, "vel": Vector2(w.rng.randf_range(-9.0, 9.0), w.rng.randf_range(-16.0, -3.0)), "life": w.rng.randf_range(2.4, 4.6), "max_life": 4.6, "radius": w.rng.randf_range(14.0, 26.0), "seed": w._next_seed()})
	for i in range(10):
		var ang: float = w.rng.randf_range(-PI, 0.0)
		w._add_effect({"type": "debris", "pos": bp, "vel": Vector2(cos(ang), sin(ang)) * w.rng.randf_range(30.0, 95.0), "life": w.rng.randf_range(0.5, 1.1), "max_life": 1.1, "radius": w.rng.randf_range(3.0, 6.0), "seed": w._next_seed()})
	w._apply_dust_to_occupants(hit_b, float(opts.get("dust", 3.5)), hit_pos)
	if new_state == CF.BuildingState.PARTIALLY_COLLAPSED and old_state < CF.BuildingState.PARTIALLY_COLLAPSED:
		w._collapse_occupants(hit_b, hit_pos, res)
	if new_state != old_state:
		w._on_state_changed(hit_b, old_state, hit_pos)
	else:
		w._rebuild_nav(Rect2(hit_pos - Vector2(140.0, 140.0), Vector2(280.0, 280.0)), false)
		w._los_changed(hit_b.rect)
	# A hit can start a fire inside; it spreads slowly, burns out and can clear the ground.
	if new_state < CF.BuildingState.GROUND_CLEARED:
		var fire_opt = opts.get("force_fire", null)
		var chance: float = 0.55 if new_state >= CF.BuildingState.DAMAGED else 0.28
		var do_fire: bool = bool(fire_opt) if fire_opt != null else w.rng.randf() < chance
		if do_fire and hit_b.fires.size() < CFBuilding.FIRE_MAX_NODES:
			var fp: Vector2 = Vector2(clampf(hit_pos.x, hit_b.rect.position.x + 14.0, hit_b.rect.end.x - 14.0), clampf(hit_pos.y, hit_b.rect.position.y + 14.0, hit_b.rect.end.y - 14.0))
			var nf: Dictionary = hit_b.ignite_fire(fp, 0)
			if not nf.is_empty():
				w._fire_epoch += 1
				w._los_changed(Rect2(fp - Vector2(60.0, 60.0), Vector2(120.0, 120.0)))
				w._emit_event({"type": "fire_started", "pos": fp, "building": bi})
	res["fire_count"] = hit_b.fires.size()
	return res

static func _spawn_explosion_effects(w: SimWorld, pos: Vector2, radius: float) -> void:
	w._add_effect({"type": "explosion", "pos": pos, "vel": Vector2.ZERO, "life": 0.55, "max_life": 0.55, "radius": radius, "seed": w._next_seed()})
	for i in range(9):
		var ang: float = w.rng.randf_range(0.0, TAU)
		var dist: float = w.rng.randf_range(radius * 0.15, radius * 0.7)
		var off: Vector2 = Vector2(cos(ang), sin(ang)) * dist
		w._add_effect({"type": "smoke", "pos": pos + off * 0.4, "vel": off * 0.35 + Vector2(0, -8.0), "life": w.rng.randf_range(1.6, 3.2), "max_life": 3.2, "radius": w.rng.randf_range(12.0, 24.0), "seed": w._next_seed()})
	for i in range(8):
		var ang2: float = w.rng.randf_range(0.0, TAU)
		w._add_effect({"type": "debris", "pos": pos, "vel": Vector2(cos(ang2), sin(ang2)) * w.rng.randf_range(40.0, 110.0), "life": w.rng.randf_range(0.4, 0.9), "max_life": 0.9, "radius": w.rng.randf_range(2.5, 5.0), "seed": w._next_seed()})
	for i in range(6):
		var ang3: float = w.rng.randf_range(-PI, 0.0)
		w._add_effect({"type": "spark", "pos": pos, "vel": Vector2(cos(ang3), sin(ang3)) * w.rng.randf_range(50.0, 140.0), "life": w.rng.randf_range(0.2, 0.45), "max_life": 0.45, "radius": 3.0, "seed": w._next_seed()})
