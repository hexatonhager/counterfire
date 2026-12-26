class_name CFWorldTankCombat
extends RefCounted
## # Tank combat: one area of sim_world.gd, moved here by
## the C3 sim_world split with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same. The world
## argument is called wd where a function already uses w.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

static func _vehicle_hold_fire(w: SimWorld, v: CFVehicle) -> bool:
	if v.unit_id >= 0 and v.unit_id < w.units.size():
		return bool(w.units[v.unit_id].get("hold_fire", false))
	return false

## Main-gun dispersion in degrees. Moving vehicles and lost optics are less accurate.
static func vehicle_shot_spread_deg(w: SimWorld, v: CFVehicle) -> float:
	var spread: float = float(v.main_weapon_def()["spread"])
	if absf(v.speed) > 18.0:
		spread += 2.8
	if v.optics_lost():
		spread += 3.5
	return spread

static func _update_vehicle_combat(w: SimWorld, v: CFVehicle, dt: float) -> void:
	if not v.alive:
		v.hit_flash = maxf(0.0, v.hit_flash - dt)
		return
	if v.main_weapon_id == "cannon":
		w._update_tank_combat(v, dt)
	else:
		w._update_light_vehicle_combat(v, dt)

static func _update_tank_combat(w: SimWorld, v: CFVehicle, dt: float) -> void:
	v.hit_flash = maxf(0.0, v.hit_flash - dt)
	if not v.alive:
		return
	v.cannon_cooldown = maxf(0.0, v.cannon_cooldown - dt)
	v.coax_cooldown = maxf(0.0, v.coax_cooldown - dt)
	var hold: bool = CFWorldTankCombat._vehicle_hold_fire(w, v)
	var w_cannon: Dictionary = CFWeapons.get_weapon("cannon")
	var w_coax: Dictionary = CFWeapons.get_weapon("coax")
	# Manual fire order takes priority.
	if v.manual_fire_active:
		if v.gun_lost() or v.cannon_ammo <= 0:
			v.manual_fire_active = false
			v.has_aim_target = false
			return
		var aim: Vector2 = v.manual_fire_target
		var ang: float = (aim - v.pos).angle()
		v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
		v.aim_point = aim
		v.has_aim_target = true
		if absf(CF.angle_diff(ang, v.turret_facing)) < 0.03 and v.cannon_cooldown <= 0.0:
			var dist_to_target: float = v.pos.distance_to(aim)
			var fire_ang: float = v.turret_facing + deg_to_rad(w.rng.randf_range(-0.35, 0.35))
			w._tank_fire_shell(v, fire_ang, dist_to_target + 8.0, w_cannon, true)
			v.manual_fire_active = false
			v.has_aim_target = false
		return
	# Automatic target selection.
	v.target_retarget_timer -= dt
	if v.target_retarget_timer <= 0.0:
		v.target_retarget_timer = 0.20
		v.auto_target_id = w._pick_tank_target(v)
		v.coax_target_id = w._pick_coax_target(v)
		v.main_target_vehicle_id = w._pick_vehicle_main_target(v, w_cannon)
	# Main gun engages enemy armor first, then infantry clusters.
	var want_cannon_ang: float = v.turret_facing
	var has_cannon_target: bool = false
	var cannon_aim_pos: Vector2 = Vector2.ZERO
	if not hold and not v.gun_lost() and v.cannon_ammo > 0:
		if v.main_target_vehicle_id >= 0 and v.main_target_vehicle_id < w.vehicles.size():
			var tv: CFVehicle = w.vehicles[v.main_target_vehicle_id]
			if tv.alive and tv.spot_timer(v.team) > 0.001 and v.pos.distance_to(tv.pos) <= float(w_cannon["range"]) and w.has_los(v.pos, tv.pos, 0, 0):
				cannon_aim_pos = tv.pos
				if not w._friendly_near(v.team, cannon_aim_pos, 56.0):
					has_cannon_target = true
					want_cannon_ang = (cannon_aim_pos - v.pos).angle()
		if not has_cannon_target and v.auto_target_id >= 0 and v.auto_target_id < w.soldiers.size():
			var tgt: CFSoldier = w.soldiers[v.auto_target_id]
			if tgt.alive:
				cannon_aim_pos = w._tank_cluster_aim(v, tgt)
				if not w._friendly_near(v.team, cannon_aim_pos, 64.0):
					has_cannon_target = true
					want_cannon_ang = (cannon_aim_pos - v.pos).angle()
	if has_cannon_target:
		v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(want_cannon_ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
		if absf(CF.angle_diff(want_cannon_ang, v.turret_facing)) < 0.055:
			v.cannon_align_timer += dt
		else:
			v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt * 2.0)
		v.aim_point = cannon_aim_pos
		v.has_aim_target = true
		var aim_need_c: float = float(w_cannon["aim_time"])
		if v.speed > 20.0:
			aim_need_c += 0.55
		if v.optics_lost():
			aim_need_c += 1.0
		if v.cannon_align_timer >= aim_need_c and v.cannon_cooldown <= 0.0:
			var dist_c: float = v.pos.distance_to(cannon_aim_pos)
			# Moving vehicles are less accurate; damaged optics add more scatter.
			var spread_c: float = CFWorldTankCombat.vehicle_shot_spread_deg(w, v)
			var fire_ang: float = want_cannon_ang + deg_to_rad(w.rng.randf_range(-spread_c, spread_c))
			w._tank_fire_shell(v, fire_ang, dist_c + 58.0, w_cannon, false)
			v.cannon_align_timer = 0.0
	else:
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt)
		if v.coax_target_id >= 0 and v.coax_target_id < w.soldiers.size():
			var ct: CFSoldier = w.soldiers[v.coax_target_id]
			if ct.alive and not hold:
				want_cannon_ang = (ct.pos - v.pos).angle()
				if not v.has_aim_target:
					v.aim_point = ct.pos
				# Turn the turret toward the coax target when no cannon target.
				v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(want_cannon_ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
	# Coaxial machine gun bursts.
	if v.coax_burst_left > 0:
		v.coax_burst_timer -= dt
		if v.coax_burst_timer <= 0.0:
			var cok: bool = w._tank_fire_coax_shot(v, w_coax)
			if cok:
				v.coax_burst_left -= 1
				if v.coax_burst_left > 0:
					v.coax_burst_timer = float(w_coax["burst_gap"])
				else:
					v.coax_cooldown = float(w_coax["cooldown"])
			else:
				v.coax_burst_left = 0
				v.coax_cooldown = float(w_coax["cooldown"])
		return
	if not hold and v.coax_cooldown <= 0.0 and v.coax_target_id >= 0 and v.coax_target_id < w.soldiers.size():
		var ct2: CFSoldier = w.soldiers[v.coax_target_id]
		if ct2.alive and ct2.spot_timer(v.team) > 0.001 and v.pos.distance_to(ct2.pos) <= float(w_coax["range"]) and w.has_los(v.pos, ct2.pos, 0, ct2.floor_level):
			var ang2: float = (ct2.pos - v.pos).angle()
			if absf(CF.angle_diff(ang2, v.turret_facing)) < 0.28:
				if w._tank_fire_coax_shot(v, w_coax):
					v.coax_burst_left = int(w_coax["burst"]) - 1
					v.coax_burst_timer = float(w_coax["burst_gap"])
				else:
					v.coax_cooldown = float(w_coax["cooldown"])

static func _pick_tank_target(w: SimWorld, v: CFVehicle) -> int:
	var best_id: int = -1
	var best_score: float = -1.0e20
	var spot_cap: float = 160.0 if v.optics_lost() else 780.0
	for e in w.soldiers:
		if not e.is_effective() or e.team == v.team:
			continue
		if e.spot_timer(v.team) <= 0.001:
			continue
		var dist: float = v.pos.distance_to(e.pos)
		if dist > spot_cap:
			continue
		if not w.has_los(v.pos, e.pos, 0, e.floor_level):
			continue
		var cluster: int = 0
		for o in w.soldiers:
			if o.is_effective() and o.team == e.team and o.spot_timer(v.team) > 0.001 and o.pos.distance_to(e.pos) <= 68.0:
				cluster += 1
		var score: float = float(cluster) * 90.0 - dist * 0.16
		if score > best_score:
			best_score = score
			best_id = e.id
	return best_id

static func _pick_coax_target(w: SimWorld, v: CFVehicle) -> int:
	var best_id: int = -1
	var best_d: float = 1.0e20
	var coax_cap: float = 150.0 if v.optics_lost() else 430.0
	for e in w.soldiers:
		if not e.is_effective() or e.team == v.team:
			continue
		if e.spot_timer(v.team) <= 0.001:
			continue
		var d: float = v.pos.distance_to(e.pos)
		if d > coax_cap:
			continue
		if not w.has_los(v.pos, e.pos, 0, e.floor_level):
			continue
		if d < best_d:
			best_d = d
			best_id = e.id
	return best_id

static func _tank_cluster_aim(w: SimWorld, v: CFVehicle, target: CFSoldier) -> Vector2:
	var sum: Vector2 = target.pos
	var n: float = 1.0
	for o in w.soldiers:
		if o.id == target.id or not o.is_effective() or o.team != target.team:
			continue
		if o.spot_timer(v.team) <= 0.001:
			continue
		if o.pos.distance_to(target.pos) <= 68.0:
			sum += o.pos
			n += 1.0
	return sum / n

static func _friendly_near(w: SimWorld, team: int, pos: Vector2, radius: float) -> bool:
	for s in w.soldiers:
		if s.alive and s.team == team and s.pos.distance_to(pos) <= radius:
			return true
	return false

static func _tank_fire_shell(wd: SimWorld, v: CFVehicle, ang: float, max_range: float, w: Dictionary, manual: bool) -> void:
	if v.cannon_ammo <= 0 or v.gun_lost():
		return
	var dir: Vector2 = Vector2.from_angle(ang)
	var origin: Vector2 = v.pos + dir * 38.0
	v.cannon_ammo -= 1
	v.main_ammo = v.cannon_ammo
	wd._make_projectile("shell", v.team, origin, ang, float(w["speed"]), max_range, float(w["damage_min"]), float(w["damage_max"]), "cannon", -1, v.unit_id, v.id, manual)
	v.cannon_cooldown = float(w["cooldown"])
	v.cannon_align_timer = 0.0
	v.muzzle_timer = 0.11
	v.fire_serial += 1
	v.fires_fired += 1
	wd.stats[v.team]["shots"] += 1
	wd._add_effect({"type": "muzzle", "pos": origin + dir * 4.0, "vel": Vector2.ZERO, "life": 0.13, "max_life": 0.13, "radius": 19.0, "angle": ang, "seed": wd._next_seed()})
	wd._add_effect({"type": "backblast", "pos": v.pos - dir * 30.0, "vel": Vector2(-dir.x * 28.0, -dir.y * 28.0), "life": 0.45, "max_life": 0.45, "radius": 9.0, "seed": wd._next_seed()})
	wd._emit_event({"type": "shot", "sound": "cannon", "pos": v.pos, "team": v.team})

static func _tank_fire_coax_shot(wd: SimWorld, v: CFVehicle, w: Dictionary) -> bool:
	if v.coax_ammo <= 0:
		return false
	if v.coax_target_id < 0 or v.coax_target_id >= wd.soldiers.size():
		return false
	var tgt: CFSoldier = wd.soldiers[v.coax_target_id]
	if not tgt.is_effective() or tgt.spot_timer(v.team) <= 0.001 or not wd.has_los(v.pos, tgt.pos, 0, tgt.floor_level):
		return false
	var to: Vector2 = tgt.pos - v.pos
	if to.length() > float(w["range"]):
		return false
	var base_ang: float = to.angle()
	var spread: float = float(w["spread"])
	if v.optics_lost():
		spread += 4.0
	if absf(v.speed) > 18.0:
		spread += 1.2
	if v.speed > 20.0:
		spread += 0.8
	var ang: float = base_ang + deg_to_rad(wd.rng.randf_range(-spread, spread))
	var dir: Vector2 = Vector2.from_angle(base_ang)
	var origin: Vector2 = v.pos + dir * 30.0 + Vector2(-dir.y, dir.x) * 4.0
	v.coax_ammo -= 1
	v.fires_fired += 1
	wd.stats[v.team]["shots"] += 1
	wd._make_projectile("coax", v.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), "coax", -1, v.unit_id, v.id, false)
	wd._add_effect({"type": "muzzle", "pos": origin + dir * 3.0, "vel": Vector2.ZERO, "life": 0.05, "max_life": 0.05, "radius": 8.0, "angle": base_ang, "seed": wd._next_seed()})
	wd._emit_event({"type": "shot", "sound": "coax", "pos": v.pos, "team": v.team})
	return true

static func _pick_vehicle_main_target(wd: SimWorld, v: CFVehicle, w: Dictionary) -> int:
	var best_id: int = -1
	var best_d: float = 1.0e20
	var cap: float = float(w["range"])
	if v.optics_lost():
		cap = minf(cap, 160.0)
	for o in wd.vehicles:
		if not o.alive or o.team == v.team or o.id == v.id:
			continue
		if o.spot_timer(v.team) <= 0.001:
			continue
		var d: float = v.pos.distance_to(o.pos)
		if d > cap:
			continue
		if not wd.has_los(v.pos, o.pos, 0, 0):
			continue
		if d < best_d:
			best_d = d
			best_id = o.id
	return best_id

static func _update_light_vehicle_combat(wd: SimWorld, v: CFVehicle, dt: float) -> void:
	v.hit_flash = maxf(0.0, v.hit_flash - dt)
	v.cannon_cooldown = maxf(0.0, v.cannon_cooldown - dt)
	v.coax_cooldown = maxf(0.0, v.coax_cooldown - dt)
	var hold: bool = CFWorldTankCombat._vehicle_hold_fire(wd, v)
	var w: Dictionary = v.main_weapon_def()
	var wclass: String = String(w["class"])
	v.target_retarget_timer -= dt
	if v.target_retarget_timer <= 0.0:
		v.target_retarget_timer = 0.20
		v.auto_target_id = CFWorldTankCombat._pick_tank_target(wd, v)
		v.main_target_vehicle_id = CFWorldTankCombat._pick_vehicle_main_target(wd, v, w)
	# Continue a burst already in progress.
	if v.burst_left > 0:
		v.burst_timer -= dt
		if v.burst_timer <= 0.0:
			if wd._fire_light_main(v, w):
				v.burst_left -= 1
				if v.burst_left > 0:
					v.burst_timer = float(w["burst_gap"])
				else:
					v.cannon_cooldown = float(w["cooldown"])
					v.cannon_align_timer = 0.0
			else:
				v.burst_left = 0
				v.cannon_cooldown = float(w["cooldown"])
				v.cannon_align_timer = 0.0
		return
	if v.gun_lost() or v.main_ammo <= 0:
		v.has_aim_target = false
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt)
		return
	# Pick a target: rocket pods prefer armor; guns prefer infantry.
	var target_pos: Vector2 = Vector2.INF
	var target_ok: bool = false
	if v.main_target_vehicle_id >= 0 and v.main_target_vehicle_id < wd.vehicles.size():
		var tv: CFVehicle = wd.vehicles[v.main_target_vehicle_id]
		if tv.alive and tv.spot_timer(v.team) > 0.001 and v.pos.distance_to(tv.pos) <= float(w["range"]) and wd.has_los(v.pos, tv.pos, 0, 0):
			if wclass == "launcher" or v.auto_target_id < 0:
				target_pos = tv.pos
				target_ok = true
	if not target_ok and v.auto_target_id >= 0 and v.auto_target_id < wd.soldiers.size():
		var ts: CFSoldier = wd.soldiers[v.auto_target_id]
		if ts.is_effective() and ts.spot_timer(v.team) > 0.001 and v.pos.distance_to(ts.pos) <= float(w["range"]) and wd.has_los(v.pos, ts.pos, 0, ts.floor_level):
			if wclass == "launcher":
				target_pos = CFWorldTankCombat._tank_cluster_aim(wd, v, ts)
				if CFWorldTankCombat._friendly_near(wd, v.team, target_pos, 56.0):
					target_pos = Vector2.INF
				else:
					target_ok = true
			else:
				target_pos = ts.pos
				target_ok = true
	if hold or not target_ok:
		v.has_aim_target = false
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt)
		return
	var want_ang: float = (target_pos - v.pos).angle()
	v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(want_ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
	v.aim_point = target_pos
	v.has_aim_target = true
	if absf(CF.angle_diff(want_ang, v.turret_facing)) < 0.07:
		v.cannon_align_timer += dt
	else:
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt * 2.0)
	var aim_need: float = float(w["aim_time"])
	if absf(v.speed) > 18.0:
		aim_need += 0.35
	if v.optics_lost():
		aim_need += 0.9
	if v.cannon_align_timer >= aim_need and v.cannon_cooldown <= 0.0:
		var burst: int = int(w["burst"])
		if wd._fire_light_main(v, w):
			v.cannon_align_timer = 0.0
			if burst > 1:
				v.burst_left = burst - 1
				v.burst_timer = float(w["burst_gap"])
			else:
				v.cannon_cooldown = float(w["cooldown"])
		else:
			v.cannon_cooldown = float(w["cooldown"])

static func _fire_light_main(wd: SimWorld, v: CFVehicle, w: Dictionary) -> bool:
	if v.main_ammo <= 0 or v.gun_lost():
		return false
	var tpos: Vector2 = v.aim_point
	var to: Vector2 = tpos - v.pos
	if to.length() > float(w["range"]) + 20.0:
		return false
	var base_ang: float = to.angle()
	v.turret_facing = base_ang
	var spread: float = CFWorldTankCombat.vehicle_shot_spread_deg(wd, v)
	if int(w["burst"]) > 1:
		spread += 0.6
	var ang: float = base_ang + deg_to_rad(wd.rng.randf_range(-spread, spread))
	var dir: Vector2 = Vector2.from_angle(ang)
	var origin: Vector2 = v.pos + Vector2.from_angle(base_ang) * (v.radius + 7.0)
	v.main_ammo -= 1
	v.cannon_ammo = v.main_ammo
	v.fires_fired += 1
	wd.stats[v.team]["shots"] += 1
	var wkind: String = String(w["kind"])
	if wkind == "rocket_pod":
		var pod: CFProjectile = wd._make_projectile("rocket", v.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), "rocket_pod", -1, v.unit_id, v.id, false, float(w["suppress"]))
		pod.arming_px = CFCtLauncherStats.arming_px("rocket_pod")
		wd._add_effect({"type": "muzzle", "pos": origin + dir * 4.0, "vel": Vector2.ZERO, "life": 0.12, "max_life": 0.12, "radius": 13.0, "angle": ang, "seed": wd._next_seed()})
		wd._add_effect({"type": "backblast", "pos": v.pos - Vector2.from_angle(base_ang) * (v.radius + 4.0), "vel": Vector2(-dir.x * 26.0, -dir.y * 26.0), "life": 0.4, "max_life": 0.4, "radius": 7.0, "seed": wd._next_seed()})
		wd._emit_event({"type": "shot", "sound": "rpg", "pos": v.pos, "team": v.team, "low": true})
	else:
		wd._make_projectile("coax", v.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), String(w.get("id", v.main_weapon_id)), -1, v.unit_id, v.id, false, float(w["suppress"]))
		wd._add_effect({"type": "muzzle", "pos": origin + dir * 3.0, "vel": Vector2.ZERO, "life": 0.05, "max_life": 0.05, "radius": 8.0, "angle": base_ang, "seed": wd._next_seed()})
		wd._emit_event({"type": "shot", "sound": String(w["sound"]), "pos": v.pos, "team": v.team})
	return true

## Apply a module damage roll from an explosive hit on a given armor side.
static func _apply_vehicle_module_hit(w: SimWorld, v: CFVehicle, side: String, base_dmg: float, roll: float) -> void:
	if not v.alive:
		return
	var mod: String = ""
	match side:
		"front":
			if roll < 0.35: mod = "engine"
			elif roll < 0.60: mod = "tracks"
			elif roll < 0.80: mod = "gun"
			elif roll < 0.95: mod = "optics"
		"rear":
			if roll < 0.40: mod = "engine"
			elif roll < 0.70: mod = "ammo_rack"
			elif roll < 0.90: mod = "tracks"
			elif roll < 0.95: mod = "optics"
			else: mod = "gun"
		"top":
			if roll < 0.35: mod = "ammo_rack"
			elif roll < 0.60: mod = "gun"
			elif roll < 0.80: mod = "optics"
			elif roll < 0.92: mod = "engine"
			elif roll < 1.02: mod = "tracks"
		_:
			if roll < 0.55: mod = "tracks"
			elif roll < 0.65: mod = "engine"
			elif roll < 0.77: mod = "optics"
			elif roll < 0.85: mod = "gun"
			else: mod = "ammo_rack"
	if mod == "":
		return
	w.damage_vehicle_module(v, mod, base_dmg * 0.35, side)

## Damage one module directly. Returns true when the module is newly destroyed.
static func damage_vehicle_module(w: SimWorld, v: CFVehicle, mod: String, amount: float, source_side: String = "") -> bool:
	if v == null or not v.alive or not v.mod_hp.has(mod):
		return false
	var before: float = float(v.mod_hp[mod])
	if before <= 0.0:
		return false
	var after: float = maxf(0.0, before - maxf(0.0, amount))
	v.mod_hp[mod] = after
	if after < before:
		w.note_damage(v.unit_id)
	v.module_flash = mod
	v.module_flash_timer = 1.6
	var was_dead: bool = before <= 0.0
	var now_dead: bool = after <= 0.0
	match mod:
		"tracks":
			if now_dead:
				v.one_track_stopped = false
				v.has_move_target = false
				v.speed = 0.0
				w._emit_event({"type": "vehicle_immobilized", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "reason": "tracks"})
			elif after <= float(v.mod_max["tracks"]) * 0.5:
				v.one_track_stopped = true
		"engine":
			if now_dead:
				v.has_move_target = false
				v.speed = 0.0
				w._emit_event({"type": "vehicle_immobilized", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "reason": "engine"})
		"gun":
			if now_dead:
				v.manual_fire_active = false
				v.cannon_align_timer = 0.0
				v.burst_left = 0
				v.has_aim_target = false
		"optics":
			if now_dead:
				w._emit_event({"type": "vehicle_optics_lost", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team})
		"ammo_rack":
			if now_dead:
				v.brew_timer = v.brew_time_max
				v.burning = true
				w._emit_event({"type": "vehicle_brew", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "timer": v.brew_timer})
	if not was_dead:
		w._emit_event({"type": "vehicle_module", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "module": mod, "dead": now_dead, "health": after, "max": float(v.mod_max[mod]), "side": source_side})
	return now_dead and not was_dead

static func brew_up_vehicle(w: SimWorld, v: CFVehicle) -> void:
	if v == null or not v.alive:
		return
	v.brew_timer = -1.0
	v.burning = true
	w._emit_event({"type": "vehicle_brew_up", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team})
	w._destroy_vehicle(v, null, "ammo_rack")

static func _hit_tank_with_rocket(w: SimWorld, v: CFVehicle, proj: CFProjectile, hit_pos: Vector2, side_override: String = "") -> void:
	if not v.alive:
		return
	var side: String = side_override
	if side == "":
		if proj.top_attack or proj.kind == "atgm":
			side = "top"
		else:
			side = v.armor_side(proj.dir)
	var base: float = w.rng.randf_range(proj.damage_min, proj.damage_max)
	# The table reads this cause against the armour class of the vehicle. The
	# directional armour of the hull stays right after it.
	var dmg: float = base * CFDamageTable.vehicle_damage(1.0, proj.kind, v.kind) * v.armor_mult(side)
	# Tank shells overmatch thin vehicle armor.
	if proj.kind == "shell" and v.kind != "mbt":
		dmg *= 1.8
	# A wall between the blast and the hull shields a vehicle inside a building.
	for b in w.buildings:
		if (b.rect as Rect2).grow(4.0).has_point(v.pos):
			dmg *= clampf(b.blast_factor_at(hit_pos, v.pos, 0), 0.50, 1.0)
			break
	v.last_hit_side = side
	v.hp = maxf(0.0, v.hp - dmg)
	w.note_damage(v.unit_id)
	v.hit_flash = 0.16
	w.stats[proj.team]["hits"] += 1
	v.fires_hit += 1
	if proj.owner_soldier_id >= 0 and proj.owner_soldier_id < w.soldiers.size():
		w.soldiers[proj.owner_soldier_id].shots_hit += 1
	w._add_decal({"type": "scorch", "pos": hit_pos, "life": 999.0, "radius": 22.0})
	w._emit_event({"type": "tank_hit", "pos": hit_pos, "side": side, "team": v.team})
	if v.hp <= 0.0:
		w._destroy_vehicle(v, proj, "destroyed")
		return
	if proj.kind in ["rocket", "shell", "atgm"]:
		if proj.module_override != "":
			CFWorldTankCombat.damage_vehicle_module(w, v, proj.module_override, base * 0.35, side)
		else:
			CFWorldTankCombat._apply_vehicle_module_hit(w, v, side, base, w.rng.randf())

## Grenades and molotovs only hurt light or open-top vehicles. Enclosed armor shrugs them off.
static func _hit_vehicle_with_throwable(w: SimWorld, v: CFVehicle, p: CFProjectile, hit_pos: Vector2) -> void:
	if not v.alive:
		return
	if not (v.light or v.open_top):
		w._add_effect({"type": "spark", "pos": hit_pos, "vel": Vector2.ZERO, "life": 0.2, "max_life": 0.2, "radius": 3.0, "seed": w._next_seed()})
		w._emit_event({"type": "vehicle_throw_deflect", "vehicle": v.id, "pos": hit_pos, "kind": v.kind, "team": v.team})
		return
	var dmg: float = 0.0
	if p.kind == "molotov":
		dmg = w.rng.randf_range(p.damage_min, p.damage_max) * CFDamageTable.vehicle_damage(1.0, p.kind, v.kind) * (1.2 if v.open_top else 1.0)
		v.burning = true
		v.burn_dps = maxf(v.burn_dps, 7.0)
		w._add_effect({"type": "fire", "pos": hit_pos, "vel": Vector2(0, -14.0), "life": 0.5, "max_life": 0.5, "radius": 12.0, "seed": w._next_seed()})
		w._emit_event({"type": "vehicle_fire", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team})
	else:
		dmg = w.rng.randf_range(p.damage_min, p.damage_max) * CFDamageTable.vehicle_damage(1.0, p.kind, v.kind) * (1.2 if v.open_top else 1.0)
	v.last_hit_side = "top"
	v.hp = maxf(0.0, v.hp - dmg)
	w.note_damage(v.unit_id)
	v.hit_flash = 0.16
	w.stats[p.team]["hits"] += 1
	v.fires_hit += 1
	if p.owner_soldier_id >= 0 and p.owner_soldier_id < w.soldiers.size():
		w.soldiers[p.owner_soldier_id].shots_hit += 1
	w._emit_event({"type": "tank_hit", "pos": hit_pos, "side": "top", "team": v.team, "throwable": true})
	# A close blast can wreck an open-top engine or ammo rack.
	if p.kind == "grenade" and w.rng.randf() < 0.45:
		CFWorldTankCombat.damage_vehicle_module(w, v, "engine" if w.rng.randf() < 0.5 else "ammo_rack", dmg * 0.5, "top")
	if v.hp <= 0.0:
		w._destroy_vehicle(v, p, "throwable")

static func _destroy_tank(w: SimWorld, v: CFVehicle, proj: CFProjectile) -> void:
	w._destroy_vehicle(v, proj, "destroyed")

static func _destroy_vehicle(w: SimWorld, v: CFVehicle, proj: CFProjectile, cause: String = "destroyed") -> void:
	if v == null or not v.alive:
		return
	var attacker_team: int = 1 - v.team
	var owner_sid: int = -1
	var owner_vid: int = -1
	if proj != null:
		attacker_team = proj.team
		owner_sid = proj.owner_soldier_id
		owner_vid = proj.owner_vehicle_id
	v.alive = false
	w._tank_code_tick = -1
	v.hp = 0.0
	v.speed = 0.0
	v.has_move_target = false
	v.reverse_mode = false
	v.manual_fire_active = false
	v.coax_burst_left = 0
	v.burst_left = 0
	v.pivoting = false
	v.brew_timer = -1.0
	v.burning = false
	v.crew_alive = 0
	v.engine_sound_running = false
	if v.team >= 0 and v.team < w.stats.size():
		w.stats[v.team]["tank_lost"] += 1
	if attacker_team >= 0 and attacker_team < w.stats.size():
		w.stats[attacker_team]["kills"] += 1
	if owner_sid >= 0 and owner_sid < w.soldiers.size():
		w.soldiers[owner_sid].kills += 1
	if owner_vid >= 0 and owner_vid < w.vehicles.size():
		w.vehicles[owner_vid].kills += 1
	w._add_decal({"type": "scorch", "pos": v.pos, "life": 999.0, "radius": 46.0})
	w._spawn_explosion_effects(v.pos, 84.0 if v.kind == "mbt" else 64.0)
	# A wreck stays on the map as hard cover.
	var half: float = v.radius * 0.82
	var wrect: Rect2 = Rect2(v.pos - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
	var wc: Dictionary = {
		"id": w._next_cover_id, "kind": "wreck", "rect": wrect, "low": false, "tall": true,
		"blocks_move": true, "tank_crush": false, "crushed": false, "dynamic": true,
		"wreck": true, "vehicle_kind": v.kind, "vehicle_id": v.id, "facing": v.hull_facing
	}
	w._next_cover_id += 1
	w.covers.append(wc)
	if w.battle_size >= CF.SIZE_GRAND and w._block_sig >= 0:
		w._add_block_rect(wrect, null, wc)
	w._add_spots_for_rect(int(wc["id"]), wrect, 16.0, 30.0, false)
	w.cover_serial += 1
	w._invalidate_los()
	w._rebuild_nav(Rect2(v.pos - Vector2(100.0, 100.0), Vector2(200.0, 200.0)))
	w._emit_event({"type": "tank_destroyed", "pos": v.pos, "team": v.team, "kind": v.kind, "vehicle": v.id, "cause": cause})
	w._emit_event({"type": "vehicle_destroyed", "pos": v.pos, "team": v.team, "kind": v.kind, "vehicle": v.id, "cause": cause})

static func _damage_tank(w: SimWorld, amount: float, attacker_team: int, cause: String) -> void:
	if w.vehicles.is_empty():
		return
	var v: CFVehicle = w.vehicles[0]
	if not v.alive:
		return
	v.hp = maxf(0.0, v.hp - amount)
	w.note_damage(v.unit_id)
	v.hit_flash = 0.14
	w.stats[attacker_team]["hits"] += 1
	if v.hp <= 0.0:
		CFWorldTankCombat._destroy_vehicle(w, v, null, cause)
