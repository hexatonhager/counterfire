class_name CFWorldSoldierCombat
extends RefCounted
## Soldier combat: reloads, bursts, single shots, throwing a grenade back,
## picking a target and keeping it valid, damage, downing and death. One area of
## sim_world.gd, moved here by C3 step 7 with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same. Shot
## spread, suppression, the event stream, decals and the world's random number
## generator are still the world's, in the same order, so a burst lands where it
## landed before the cut. The world argument is called wd where a function
## already uses w, for the weapon dictionary.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

## Measurement only. Off by default, so a normal run never pays for a clock read.
## tools/cf_combat_profile.gd turns it on to split the per-man combat pass.
static var prof_on: bool = false
static var prof: Dictionary = {}

static func _p(name: String, t0: int) -> void:
	prof[name] = int(prof.get(name, 0)) + (Time.get_ticks_usec() - t0)
	prof["n_" + name] = int(prof.get("n_" + name, 0)) + 1

## Target pick grid. One bucket per team, one cell of CELL px a bucket, rebuilt
## once a combat pass, so a pick looks at the men near it instead of every man on
## the map. A pick still walks the candidates in soldiers array order after the
## sort, so the man it chose before is the man it chooses now.
const TARGET_CELL: float = 500.0
static var _grid_world: int = 0
static var _grid_tick: int = -1
static var _grid: Array = [{}, {}]
static var _grid_n: int = -1

## How many of a man's own side stand within 70 px of him and are spotted by
## one side. It does not change inside a tick and many observers ask for the
## same enemy, so it is worked out once a tick for each enemy and side.
static var _cluster_world: int = 0
static var _cluster_tick: int = -1
static var _cluster_cache: Dictionary = {}

## The reach of the cluster count, the same 70 px the count has always used.
const CLUSTER_REACH: float = 70.0

static func _cluster_count(wd: SimWorld, e: CFSoldier, team: int) -> int:
	var key: int = e.id * 2 + team
	if _cluster_world == wd.get_instance_id() and _cluster_tick == wd.tick:
		var hit: int = int(_cluster_cache.get(key, -1))
		if hit >= 0:
			return hit
	else:
		_cluster_world = wd.get_instance_id()
		_cluster_tick = wd.tick
		_cluster_cache = {}
	var n: int = 0
	if e.team >= 0 and e.team <= 1:
		# Any man within CLUSTER_REACH of e sits in a grid cell that the box of
		# that reach touches, so the buckets hold every man the count can add.
		# The same test runs on each man, and a count does not read order, so the
		# number is the one the full walk gave.
		if _grid_world != wd.get_instance_id() or _grid_tick != wd.tick or _grid_n != wd.soldiers.size():
			_grid_tick = -1
			_build_target_grid(wd)
		# Walk the buckets the reach box touches, in bucket order. No list is built
		# and no sort is run, because a count does not read order.
		var buckets: Dictionary = _grid[e.team]
		var c0x: int = int(floor((e.pos.x - CLUSTER_REACH) / TARGET_CELL))
		var c1x: int = int(floor((e.pos.x + CLUSTER_REACH) / TARGET_CELL))
		var c0y: int = int(floor((e.pos.y - CLUSTER_REACH) / TARGET_CELL))
		var c1y: int = int(floor((e.pos.y + CLUSTER_REACH) / TARGET_CELL))
		for cx in range(c0x, c1x + 1):
			for cy in range(c0y, c1y + 1):
				var bucket: Variant = buckets.get(Vector2i(cx, cy))
				if not (bucket is Array):
					continue
				for i in (bucket as Array):
					var o: CFSoldier = wd.soldiers[int(i)]
					if o.is_effective() and o.team == e.team and o.spot_timer(team) > 0.001 and o.pos.distance_to(e.pos) <= CLUSTER_REACH:
						n += 1
	else:
		# A side outside the two grid buckets has no cell to search, so it keeps
		# the full walk and its answer cannot change.
		for o2 in wd.soldiers:
			if o2.is_effective() and o2.team == e.team and o2.spot_timer(team) > 0.001 and o2.pos.distance_to(e.pos) <= CLUSTER_REACH:
				n += 1
	_cluster_cache[key] = n
	return n

static func _build_target_grid(wd: SimWorld) -> void:
	if _grid_world == wd.get_instance_id() and _grid_tick == wd.tick:
		return
	_grid_world = wd.get_instance_id()
	_grid_tick = wd.tick
	_grid = [{}, {}]
	_grid_n = wd.soldiers.size()
	for i in range(wd.soldiers.size()):
		var e: CFSoldier = wd.soldiers[i]
		if e == null:
			continue
		if e.team < 0 or e.team > 1:
			continue
		var key: Vector2i = Vector2i(int(floor(e.pos.x / TARGET_CELL)), int(floor(e.pos.y / TARGET_CELL)))
		var team_buckets: Dictionary = _grid[e.team]
		if not team_buckets.has(key):
			team_buckets[key] = []
		(team_buckets[key] as Array).append(i)

static func _grid_ids(wd: SimWorld, team: int, from: Vector2, reach: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	if team < 0 or team > 1:
		return out
	var buckets: Dictionary = _grid[team]
	if buckets.is_empty():
		return out
	var c0x: int = int(floor((from.x - reach) / TARGET_CELL))
	var c1x: int = int(floor((from.x + reach) / TARGET_CELL))
	var c0y: int = int(floor((from.y - reach) / TARGET_CELL))
	var c1y: int = int(floor((from.y + reach) / TARGET_CELL))
	for cx in range(c0x, c1x + 1):
		for cy in range(c0y, c1y + 1):
			var key: Vector2i = Vector2i(cx, cy)
			if buckets.has(key):
				for i in (buckets[key] as Array):
					out.append(int(i))
	out.sort()
	return out

static func _start_reload(wd: SimWorld, s: CFSoldier, w: Dictionary) -> void:
	s.reload_total = maxf(0.4, float(w.get("reload_time", 2.0)))
	s.reload_timer = s.reload_total
	s.aim_target_id = -1 if not s.area_fire_active else -3
	s.aim_timer = 0.0
	s.burst_left = 0
	wd._emit_event({"type": "reload", "pos": s.pos, "team": s.team, "weapon": s.weapon_id, "weapon_class": s.weapon_class(), "duration": s.reload_total})

static func _try_close_throw(wd: SimWorld, s: CFSoldier, unit: Dictionary, dt: float) -> void:
	s.throw_cooldown = maxf(0.0, s.throw_cooldown - dt)
	if CFWeapons.is_throwable(s.weapon_id) or not s.has_throwables():
		return
	if not s.in_cover or bool(unit.get("hold_fire", false)):
		return
	if s.throw_cooldown > 0.0:
		return
	var best_v: CFVehicle = null
	var best_d: float = 122.0
	for v in wd.vehicles:
		if not v.alive or v.team == s.team:
			continue
		if not (v.light or v.open_top):
			continue
		if v.spot_timer(s.team) <= 0.001:
			continue
		var d: float = s.pos.distance_to(v.pos)
		if d > best_d:
			continue
		if not wd.has_los(s.pos, v.pos, s.floor_level, 0):
			continue
		best_d = d
		best_v = v
	if best_v == null:
		return
	var use_molotov: bool = s.molotovs_left > 0 and (s.grenades_left <= 0 or best_v.open_top)
	if use_molotov and s.molotovs_left <= 0:
		use_molotov = false
	if not use_molotov and s.grenades_left <= 0:
		use_molotov = true
	var wid: String = "molotov" if use_molotov else "grenade"
	if use_molotov:
		s.molotovs_left -= 1
	else:
		s.grenades_left -= 1
	var w: Dictionary = CFWeapons.get_weapon(wid)
	var to: Vector2 = best_v.pos - s.pos
	var ang: float = to.angle() + deg_to_rad(wd.rng.randf_range(-3.0, 3.0))
	var dir: Vector2 = Vector2.from_angle(ang)
	var proj: CFProjectile = wd._make_projectile(wid, s.team, s.pos + dir * 10.0, ang, float(w["speed"]), maxf(48.0, to.length() + 22.0), float(w["damage_min"]), float(w["damage_max"]), wid, s.id, s.unit_id, -1, false, 0.0)
	proj.target_pos = best_v.pos
	proj.has_target_pos = true
	s.throw_cooldown = 2.8
	s.throw_target_vehicle_id = best_v.id
	s.shots_fired += 1
	s.last_shot_time = wd.time
	s.shoot_anim_timer = 0.25
	wd.stats[s.team]["shots"] += 1
	wd._add_effect({"type": "muzzle", "pos": s.pos + dir * 12.0, "vel": Vector2.ZERO, "life": 0.1, "max_life": 0.1, "radius": 6.0, "angle": ang, "seed": wd._next_seed()})
	wd._emit_event({"type": "shot", "sound": "rpg", "low": true, "weapon": wid, "weapon_class": "throwable", "pos": s.pos, "team": s.team})

static func _update_soldier_combat(wd: SimWorld, s: CFSoldier, dt: float) -> void:
	_build_target_grid(wd)
	s.muzzle_timer = maxf(0.0, s.muzzle_timer - dt)
	s.hit_flash = maxf(0.0, s.hit_flash - dt)
	if not s.is_effective():
		s.burst_left = 0
		s.reload_timer = 0.0
		s.area_fire_active = false
		return
	if s.is_bomber:
		# A bomber carries no weapon. He only walks and detonates.
		s.aim_target_id = -1
		s.aim_vehicle_id = -1
		s.burst_left = 0
		s.area_fire_active = false
		return
	s.fire_cooldown = maxf(0.0, s.fire_cooldown - dt)
	s.retarget_timer = maxf(0.0, s.retarget_timer - dt)
	var w: Dictionary = CFWeapons.get_weapon(s.weapon_id)
	var unit: Dictionary = wd.units[s.unit_id]
	if s.reload_timer > 0.0:
		s.reload_timer -= dt
		if s.reload_timer <= 0.0:
			var need: int = s.mag_size - s.ammo_in_mag
			var take: int = mini(need, s.ammo_reserve)
			s.ammo_in_mag += take
			s.ammo_reserve -= take
			s.reload_timer = 0.0
			s.reload_total = 0.0
		return
	if s.aiding_target_id != -1:
		return
	# Moving resets a heavy weapon's setup. Standing still sets it up.
	if s.setup_needed > 0.0:
		if s.moving:
			s.setup_ready = false
			s.setup_timer = 0.0
			s.aim_timer = 0.0
			return
		if not s.setup_ready:
			s.setup_timer += dt
			s.aim_timer = 0.0
			if s.setup_timer < s.setup_needed:
				return
			s.setup_ready = true
			s.setup_timer = 0.0
	# Infantry in cover throw grenades or molotovs at close light vehicles.
	CFWorldSoldierCombat._try_close_throw(wd, s, unit, dt)
	# Machine gunners under a SUPPRESS order fire at the ordered area.
	if s.area_fire_active:
		if float(unit["suppress_timer"]) <= 0.0 or s.weapon_class() != "lmg" or s.total_ammo() <= 0:
			s.area_fire_active = false
			if s.aim_target_id == -3:
				s.aim_target_id = -1
		else:
			if (unit["suppress_target"] as Vector2) != Vector2.INF:
				s.area_fire_base = unit["suppress_target"]
			s.aim_target_id = -3
			if s.burst_left > 0:
				s.burst_timer -= dt
				if s.burst_timer <= 0.0:
					wd._soldier_fire_one_shot(s, w)
					s.burst_left -= 1
					if s.burst_left > 0:
						s.burst_timer = float(w["burst_gap"])
					else:
						s.fire_cooldown = float(w["cooldown"])
						s.aim_timer = 0.0
				return
			if s.ammo_in_mag <= 0:
				if s.ammo_reserve > 0:
					CFWorldSoldierCombat._start_reload(wd, s, w)
				return
			var jitter_pos: Vector2 = s.area_fire_base + Vector2(wd.rng.randf_range(-16.0, 16.0), wd.rng.randf_range(-16.0, 16.0))
			var ang0: float = (jitter_pos - s.pos).angle()
			s.facing = lerp_angle(s.facing, ang0, minf(1.0, dt * 8.0))
			s.aim_timer += dt
			var need0: float = float(w["aim_time"])
			if s.morale < 30.0:
				need0 *= 1.3
			if s.aim_timer >= need0 and s.fire_cooldown <= 0.0:
				s.aim_timer = 0.0
				s.area_fire_pos = s.area_fire_base + Vector2(wd.rng.randf_range(-24.0, 24.0), wd.rng.randf_range(-24.0, 24.0))
				wd._soldier_fire_one_shot(s, w)
				s.burst_left = int(w["burst"]) - 1
				if s.burst_left > 0:
					s.burst_timer = float(w["burst_gap"])
				else:
					s.fire_cooldown = float(w["cooldown"])
			return
	# Continue a burst already in progress.
	if s.burst_left > 0:
		s.burst_timer -= dt
		if s.burst_timer <= 0.0:
			if not wd._soldier_target_still_valid(s):
				s.burst_left = 0
				s.fire_cooldown = float(w["cooldown"])
				s.aim_timer = 0.0
				return
			wd._soldier_fire_one_shot(s, w)
			s.burst_left -= 1
			if s.burst_left > 0:
				s.burst_timer = float(w["burst_gap"])
			else:
				s.fire_cooldown = float(w["cooldown"])
				s.aim_timer = 0.0
		return
	if s.ammo_in_mag <= 0:
		if s.ammo_reserve > 0 and not bool(w["rockets"]):
			CFWorldSoldierCombat._start_reload(wd, s, w)
		return
	if s.retarget_timer <= 0.0 or (s.aim_target_id == -1 and wd.battle_size < CF.SIZE_GRAND):
		# A field army runs a man's combat on every second tick with double dt, so
		# the retarget wait doubles too and a man still looks for a target about
		# every 0.22 s of battle time.
		s.retarget_timer = 0.44 if dt > CF.DT * 1.5 else 0.22
		var new_target: int = wd._pick_soldier_target(s, w)
		if new_target != s.aim_target_id:
			s.aim_target_id = new_target
			s.aim_timer = 0.0
	if s.aim_target_id == -1:
		s.aim_vehicle_id = -1
		s.aim_timer = maxf(0.0, s.aim_timer - dt * 1.5)
		return
	if bool(unit["hold_fire"]):
		s.aim_timer = maxf(0.0, s.aim_timer - dt)
		return
	var tpos: Vector2 = wd._soldier_target_pos(s)
	if tpos == Vector2.INF:
		s.aim_target_id = -1
		return
	var ang: float = (tpos - s.pos).angle()
	s.facing = lerp_angle(s.facing, ang, minf(1.0, dt * 11.0))
	if s.stance == CF.Stance.PRONE and s.assigned_spot >= 0:
		pass
	if absf(CF.angle_diff(ang, s.facing)) > 0.35 and s.weapon_id != "rpg":
		s.aim_timer = minf(s.aim_timer, float(w["aim_time"]) * 0.4)
	s.aim_timer += dt
	var aim_need: float = float(w["aim_time"])
	if s.morale < 30.0:
		aim_need *= 1.3
	if s.patched:
		aim_need *= 1.15
	if s.aim_timer >= aim_need and s.fire_cooldown <= 0.0:
		s.aim_timer = aim_need
		wd._soldier_fire_one_shot(s, w)
		s.burst_left = int(w["burst"]) - 1
		if s.burst_left > 0:
			s.burst_timer = float(w["burst_gap"])
		else:
			s.fire_cooldown = float(w["cooldown"])
			s.aim_timer = 0.0

static func _pick_soldier_target(wd: SimWorld, s: CFSoldier, w: Dictionary) -> int:
	if not prof_on:
		return _pick_soldier_target_impl(wd, s, w)
	var t0: int = Time.get_ticks_usec()
	var out: int = _pick_soldier_target_impl(wd, s, w)
	_p("target_pick", t0)
	return out

static func _pick_soldier_target_impl(wd: SimWorld, s: CFSoldier, w: Dictionary) -> int:
	var wclass: String = String(w["class"])
	var is_at: bool = CFWeapons.is_anti_vehicle(s.weapon_id)
	var is_throw: bool = CFWeapons.is_throwable(s.weapon_id)
	if is_at or is_throw:
		var best_v: int = -1
		var best_d: float = 1.0e20
		for v in wd.vehicles:
			if not v.alive or v.team == s.team:
				continue
			if is_throw and not (v.light or v.open_top):
				continue
			if v.spot_timer(s.team) <= 0.001:
				continue
			var d: float = s.pos.distance_to(v.pos)
			if d > float(w["range"]) or d < 30.0:
				continue
			if not wd.has_los(s.pos, v.pos, s.floor_level, 0):
				continue
			# Hidden, patient gunners wait until the target is in range and visible.
			if d < best_d:
				best_d = d
				best_v = v.id
		if best_v >= 0:
			s.aim_vehicle_id = best_v
			return -2
		if is_throw or s.weapon_id == "atgm":
			return -1
	var best_id: int = -1
	var best_score: float = 1.0e20
	var wrange: float = float(w["range"])
	# Hoisted out of the candidate loop: they do not change inside one pick.
	var closes_in: bool = wclass == "launcher" or wclass == "atgm"
	var counts_cluster: bool = wclass == "lmg" or wclass == "launcher"
	var is_dmr: bool = s.weapon_class() == "dmr"
	for ci in _grid_ids(wd, 1 - s.team, s.pos, wrange):
		var e: CFSoldier = wd.soldiers[ci]
		if prof_on:
			prof["scanned"] = int(prof.get("scanned", 0)) + 1
		if not e.is_effective() or e.team == s.team:
			continue
		if e.spot_timer(s.team) <= 0.001:
			continue
		var dist: float = s.pos.distance_to(e.pos)
		if dist > wrange:
			continue
		if closes_in and dist < 55.0:
			continue
		if prof_on:
			prof["los"] = int(prof.get("los", 0)) + 1
		if not wd.has_los(s.pos, e.pos, s.floor_level, e.floor_level):
			continue
		var score: float = dist
		if e.aim_target_id == s.id:
			score -= 25.0
		if e.is_leader:
			score -= 28.0
		elif e.is_medic:
			score -= 8.0
		if e.weapon_class() == "lmg":
			score -= 18.0
		if e.moving:
			score += 12.0
		if e.patched:
			score += 16.0
		if counts_cluster:
			score -= float(CFWorldSoldierCombat._cluster_count(wd, e, s.team)) * 15.0
		if is_dmr and (e.is_leader or e.weapon_class() == "lmg"):
			score -= 22.0
		if score < best_score:
			best_score = score
			best_id = e.id
	return best_id

static func _soldier_target_still_valid(w: SimWorld, s: CFSoldier) -> bool:
	if s.aim_target_id == -3:
		return s.area_fire_active
	if s.aim_target_id == -2:
		if w.vehicles.is_empty():
			return false
		var tank: CFVehicle = w.vehicles[clampi(s.aim_vehicle_id, 0, w.vehicles.size() - 1)]
		if s.aim_vehicle_id < 0 or s.aim_vehicle_id >= w.vehicles.size():
			tank = w.vehicles[0]
		if not tank.alive or tank.spot_timer(s.team) <= 0.001:
			return false
		return w.has_los(s.pos, tank.pos, s.floor_level, 0)
	if s.aim_target_id < 0 or s.aim_target_id >= w.soldiers.size():
		return false
	var e: CFSoldier = w.soldiers[s.aim_target_id]
	if not e.is_effective() or e.spot_timer(s.team) <= 0.001:
		return false
	return w.has_los(s.pos, e.pos, s.floor_level, e.floor_level)

static func _soldier_target_pos(w: SimWorld, s: CFSoldier) -> Vector2:
	if s.aim_target_id == -3:
		return s.area_fire_pos
	if s.aim_target_id == -2:
		if w.vehicles.is_empty():
			return Vector2.INF
		var av: CFVehicle = w.vehicles[0]
		if s.aim_vehicle_id >= 0 and s.aim_vehicle_id < w.vehicles.size():
			av = w.vehicles[s.aim_vehicle_id]
		if not av.alive:
			return Vector2.INF
		return av.pos
	if s.aim_target_id < 0 or s.aim_target_id >= w.soldiers.size():
		return Vector2.INF
	var e: CFSoldier = w.soldiers[s.aim_target_id]
	if not e.is_effective():
		return Vector2.INF
	return e.pos

static func _soldier_fire_one_shot(wd: SimWorld, s: CFSoldier, w: Dictionary) -> void:
	if not prof_on:
		_fire_one_shot_impl(wd, s, w)
		return
	var t0: int = Time.get_ticks_usec()
	_fire_one_shot_impl(wd, s, w)
	_p("fire_one_shot", t0)

static func _fire_one_shot_impl(wd: SimWorld, s: CFSoldier, w: Dictionary) -> void:
	if s.ammo_in_mag <= 0:
		s.burst_left = 0
		return
	var tpos: Vector2 = CFWorldSoldierCombat._soldier_target_pos(wd, s)
	if tpos == Vector2.INF:
		s.burst_left = 0
		return
	var to: Vector2 = tpos - s.pos
	var base_ang: float = to.angle()
	s.facing = base_ang
	var spread: float = float(w["spread"])
	if s.moving or s.medic_moving:
		spread += 2.0
	if s.suppress > 30.0:
		spread += 1.6
	if s.morale < 30.0:
		spread += 1.4
	if s.patched:
		spread += 0.8
	if s.stance == CF.Stance.PRONE:
		spread -= 0.5
	elif s.stance == CF.Stance.CROUCH:
		spread -= 0.25
	var at_shot: bool = CFWeapons.is_anti_vehicle(s.weapon_id) or CFWeapons.is_throwable(s.weapon_id)
	if s.weapon_id == "rpg":
		spread += clampf(to.length() / 320.0, 0.0, 0.8)
	elif at_shot:
		var tv_moving: bool = false
		if s.aim_vehicle_id >= 0 and s.aim_vehicle_id < wd.vehicles.size():
			tv_moving = absf(wd.vehicles[s.aim_vehicle_id].speed) > 15.0
		spread += (1.0 - CFWeapons.hit_chance(s.weapon_id, to.length(), s.moving or s.medic_moving, tv_moving)) * 8.0
	else:
		# Range error: small-arms fire gets much less accurate past close quarters.
		spread += clampf((to.length() - 110.0) / 70.0, 0.0, 4.0)
	if s.aim_target_id == -3:
		spread += 1.2
	spread = maxf(0.5, spread)
	var ang: float = base_ang + deg_to_rad(wd.rng.randf_range(-spread, spread))
	# Aim quality: only some shots are well aimed. The rest scatter wide.
	# This keeps close fights from ending in the first few seconds.
	if not at_shot and s.weapon_id != "rpg":
		var acc: float = 0.52
		match String(w["class"]):
			"dmr": acc = 0.85
			"rifle": acc = 0.52
			"smg": acc = 0.48
			"lmg": acc = 0.42
		if s.moving or s.medic_moving:
			acc *= 0.55
		if s.suppress > 25.0:
			acc *= 0.60
		if s.morale < 35.0:
			acc *= 0.75
		if s.patched:
			acc *= 0.80
		if s.stance == CF.Stance.PRONE:
			acc *= 1.15
		elif s.stance == CF.Stance.CROUCH:
			acc *= 1.08
		if to.length() > 240.0:
			acc *= 0.80
		if s.aim_target_id == -3:
			acc *= 0.35
		acc = minf(0.98, acc * s.accuracy_factor)
		if wd.rng.randf() > acc:
			ang += deg_to_rad(wd.rng.randf_range(14.0, 36.0) * (1.0 if wd.rng.randf() < 0.5 else -1.0))
	var dir: Vector2 = Vector2.from_angle(ang)
	s.ammo_in_mag -= 1
	s.shots_fired += 1
	s.last_shot_time = wd.time
	s.muzzle_timer = 0.07
	s.shoot_anim_timer = 0.16
	wd.stats[s.team]["shots"] += 1
	var sound: String = String(w["sound"])
	if at_shot:
		var wkind: String = String(w["kind"])
		var throw_shot: bool = CFWeapons.is_throwable(s.weapon_id)
		var origin_at: Vector2 = s.pos + dir * 12.0
		var proj: CFProjectile = wd._make_projectile(wkind, s.team, origin_at, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), s.weapon_id, s.id, s.unit_id, -1, false, 0.0)
		proj.arming_px = CFCtLauncherStats.arming_px(s.weapon_id)
		if wkind == "atgm":
			proj.target_vehicle_id = s.aim_vehicle_id if s.aim_vehicle_id >= 0 else 0
			proj.target_pos = tpos
			proj.has_target_pos = true
			proj.homing = true
			proj.top_attack = true
			proj.fire_and_forget = true
		elif throw_shot:
			proj.target_pos = tpos
			proj.has_target_pos = true
		if throw_shot:
			wd._add_effect({"type": "muzzle", "pos": origin_at, "vel": Vector2.ZERO, "life": 0.1, "max_life": 0.1, "radius": 6.0, "angle": ang, "seed": wd._next_seed()})
		else:
			wd._add_effect({"type": "muzzle", "pos": s.pos + dir * 16.0, "vel": Vector2.ZERO, "life": 0.12, "max_life": 0.12, "radius": 10.0, "angle": ang, "seed": wd._next_seed()})
			wd._add_effect({"type": "backblast", "pos": s.pos - dir * 12.0, "vel": Vector2(-dir.x * 35.0, -dir.y * 35.0), "life": 0.5, "max_life": 0.5, "radius": 8.0, "seed": wd._next_seed()})
		wd._emit_event({"type": "shot", "sound": sound, "low": throw_shot, "weapon": s.weapon_id, "weapon_class": s.weapon_class(), "pos": s.pos, "team": s.team})
		# Heavy launchers need to set up again before the next shot.
		if s.setup_needed > 0.0:
			s.setup_ready = false
			s.setup_timer = 0.0
		return
	else:
		var origin: Vector2 = s.pos + dir * 11.0
		wd._make_projectile("bullet", s.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), s.weapon_id, s.id, s.unit_id, -1, false, float(w["suppress"]))
		wd._add_effect({"type": "muzzle", "pos": origin + dir * 3.0, "vel": Vector2.ZERO, "life": 0.05, "max_life": 0.05, "radius": 7.0, "angle": ang, "seed": wd._next_seed()})
		wd._emit_event({"type": "shot", "sound": sound, "weapon": s.weapon_id, "weapon_class": s.weapon_class(), "pos": s.pos, "team": s.team})

static func apply_damage_to_soldier(w: SimWorld, s: CFSoldier, amount: float, attacker_soldier_id: int, attacker_team: int, attacker_unit_id: int, cause: String, attacker_vehicle_id: int = -1) -> bool:
	if not s.alive or s.surrendered:
		return false
	# The damage and armour table scales the hit for this cause and this man.
	# Every cell is 1.0 today, so the numbers stay as they are, and a policy
	# change is a table edit. The 1.0 floor below still holds.
	var dmg: float = maxf(1.0, CFDamageTable.soldier_damage(amount, cause, s))
	w.note_damage(s.unit_id)
	if attacker_unit_id >= 0 and attacker_unit_id < w.units.size():
		w.note_damage(attacker_unit_id)
	if s.downed:
		# A second hit on a wounded man finishes him.
		if attacker_team >= 0 and attacker_team < 2:
			w.stats[attacker_team]["hits"] += 1
		w._kill_soldier(s, attacker_soldier_id, attacker_team, attacker_vehicle_id, cause)
		return true
	s.health -= dmg
	s.wounds += 1
	if w.mode == "defense" and s.team == w.ai_team() and not w.objectives.is_empty():
		var oi: int = w._nearest_objective_index(s.pos)
		if oi >= 0 and oi < w.defender_heat.size():
			w.defender_heat[oi] += dmg * 0.25
	if s.clearing_mine_id != -1:
		w.cancel_clear_mine(s.id, "hit")
		if s.engineer_ai_task == "clear":
			w._clear_engineer_ai_task(s)
	s.hit_flash = 0.14
	s.suppress = clampf(s.suppress + 10.0, 0.0, 100.0)
	s.morale = clampf(s.morale - 1.6, 0.0, 100.0)
	if s.auto_prone_timer <= 0.0:
		s.auto_prone_timer = 1.6 if s.in_cover else 2.8
	if attacker_team >= 0 and attacker_team < 2:
		w.stats[attacker_team]["hits"] += 1
	if attacker_soldier_id >= 0 and attacker_soldier_id < w.soldiers.size():
		w.soldiers[attacker_soldier_id].shots_hit += 1
	if attacker_vehicle_id >= 0 and attacker_vehicle_id < w.vehicles.size():
		w.vehicles[attacker_vehicle_id].fires_hit += 1
	w._add_decal({"type": "blood", "pos": s.pos + Vector2(w.rng.randf_range(-4.0, 4.0), w.rng.randf_range(-4.0, 4.0)), "life": 999.0, "radius": w.rng.randf_range(2.5, 4.5)})
	w._add_effect({"type": "hit", "pos": s.pos, "vel": Vector2(w.rng.randf_range(-15.0, 15.0), w.rng.randf_range(-25.0, -5.0)), "life": 0.28, "max_life": 0.28, "radius": 4.0, "seed": w._next_seed()})
	w._emit_event({"type": "hit", "pos": s.pos, "team": s.team, "cause": cause})
	if s.health <= 0.0:
		var heavy: bool = cause in ["rpg", "rocket", "shell", "cannon", "tracked", "blast", "bleedout", "explosion", "ied", "mine"]
		if heavy or dmg >= 55.0 or s.patched or s.health <= -35.0:
			w._kill_soldier(s, attacker_soldier_id, attacker_team, attacker_vehicle_id, cause)
		else:
			w._down_soldier(s, attacker_soldier_id, attacker_team, attacker_vehicle_id, cause)
	return true

static func _down_soldier(w: SimWorld, s: CFSoldier, _attacker_soldier_id: int, _attacker_team: int, _attacker_vehicle_id: int, cause: String) -> void:
	s.downed = true
	s.downed_at = w.time
	s.health = 0.0
	s.bleed_total = w.BLEED_TIME
	s.bleed_timer = w.BLEED_TIME
	s.cause_of_death = cause
	s.moving = false
	s.has_move_target = false
	s.burst_left = 0
	s.reload_timer = 0.0
	s.area_fire_active = false
	s.aim_target_id = -1
	s.auto_prone_timer = 0.0
	if s.clearing_mine_id != -1:
		w.cancel_clear_mine(s.id, "casualty")
	if s.engineer_ai_task != "":
		w._clear_engineer_ai_task(s)
	s.morale = clampf(s.morale - 22.0, 0.0, 100.0)
	w._release_soldier_cover(s)
	if s.being_aided_by != -1:
		var helper: CFSoldier = w.soldiers[s.being_aided_by]
		if helper.aiding_target_id == s.id:
			helper.aiding_target_id = -1
			helper.treat_timer = 0.0
			helper.treat_total = 0.0
			w._medic_reset_motion(helper)
		s.being_aided_by = -1
	if s.being_dragged_by != -1:
		var hauler: CFSoldier = w.soldiers[s.being_dragged_by]
		if hauler.dragging_id == s.id:
			w._drag_stop(hauler)
		s.being_dragged_by = -1
		s.drag_to = -1
	if s.is_medic:
		w._medic_clear_task(s)
	var team: int = s.team
	w.stats[team]["wounded"] += 1
	w.wounded_count += 1
	# The shock stays inside the squad. A loss in one squad must not drain the
	# morale of the neighbouring squads packed beside it.
	for o in w.soldiers:
		if o.is_effective() and o.team == team and o.id != s.id and o.unit_id == s.unit_id:
			if s.is_leader:
				o.morale = clampf(o.morale - 16.0, 0.0, 100.0)
			elif o.pos.distance_to(s.pos) <= 170.0:
				o.morale = clampf(o.morale - 5.0, 0.0, 100.0)
	w._add_decal({"type": "blood", "pos": s.pos, "life": 999.0, "radius": w.rng.randf_range(7.0, 10.0)})
	w._emit_event({"type": "wounded", "pos": s.pos, "team": team, "unit": s.unit_id, "name": s.display_name()})
	w._emit_event({"type": "radio", "pos": s.pos, "team": team, "kind": "man_down"})

static func _kill_soldier(w: SimWorld, s: CFSoldier, attacker_soldier_id: int, attacker_team: int, attacker_vehicle_id: int, cause: String) -> void:
	if not s.alive:
		return
	# A death inside the status loop makes its shared per-unit counts out of date.
	w.phase_status_tick = -1
	if s.being_aided_by != -1:
		var helper: CFSoldier = w.soldiers[s.being_aided_by]
		if helper.aiding_target_id == s.id:
			helper.aiding_target_id = -1
			helper.treat_timer = 0.0
			helper.treat_total = 0.0
			w._medic_reset_motion(helper)
	if s.being_dragged_by != -1:
		var hauler: CFSoldier = w.soldiers[s.being_dragged_by]
		if hauler.dragging_id == s.id:
			w._drag_stop(hauler)
		s.being_dragged_by = -1
		s.drag_to = -1
	if s.is_medic:
		w._medic_clear_task(s)
	if s.clearing_mine_id != -1:
		w.cancel_clear_mine(s.id, "casualty")
	if s.engineer_ai_task != "":
		w._clear_engineer_ai_task(s)
	s.alive = false
	s.health = 0.0
	s.downed = false
	s.being_aided_by = -1
	s.bleed_timer = 0.0
	s.aiding_target_id = -1
	s.treat_timer = 0.0
	s.moving = false
	s.has_move_target = false
	s.burst_left = 0
	s.reload_timer = 0.0
	s.area_fire_active = false
	s.aim_target_id = -1
	s.death_pos = s.pos
	s.death_facing = s.facing
	s.death_time = w.time
	s.cause_of_death = cause
	if s.team == CF.Team.INS and s.spot_us > 0.001:
		s.discovered_by_us = true
	w.stats[s.team]["casualties"] += 1
	if attacker_team >= 0 and attacker_team < 2:
		w.stats[attacker_team]["kills"] += 1
	if attacker_soldier_id >= 0 and attacker_soldier_id < w.soldiers.size():
		w.soldiers[attacker_soldier_id].kills += 1
	if attacker_vehicle_id >= 0 and attacker_vehicle_id < w.vehicles.size():
		w.vehicles[attacker_vehicle_id].kills += 1
	w._release_soldier_cover(s)
	# Other men react to a death beside them.
	# The shock stays inside the squad. A loss in one squad must not drain the
	# morale of the neighbouring squads packed beside it.
	for o in w.soldiers:
		if o.is_effective() and o.team == s.team and o.id != s.id and o.unit_id == s.unit_id:
			if s.is_leader:
				o.morale = clampf(o.morale - 14.0, 0.0, 100.0)
			elif o.pos.distance_to(s.pos) <= 170.0:
				o.morale = clampf(o.morale - 8.0, 0.0, 100.0)
	# If he was treating a wounded man, that man is alone again.
	if s.unit_id >= 0:
		for mid in w.units[s.unit_id]["member_ids"]:
			var p: CFSoldier = w.soldiers[mid]
			if p.alive and p.downed and p.being_aided_by == s.id:
				p.being_aided_by = -1
	w._add_decal({"type": "blood", "pos": s.pos, "life": 999.0, "radius": w.rng.randf_range(6.0, 9.0)})
	w._emit_event({"type": "death", "pos": s.pos, "team": s.team, "unit": s.unit_id, "name": s.display_name(), "cause": cause})
