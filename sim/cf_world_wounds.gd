class_name CFWorldWounds
extends RefCounted
## # Wounds, medics, morale and resupply: one area of sim_world.gd, moved here by
## the C3 sim_world split with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same. The world
## argument is called wd where a function already uses w.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

static func _medic_reset_motion(w: SimWorld, s: CFSoldier) -> void:
	s.medic_path = PackedVector2Array()
	s.medic_path_index = 0
	s.medic_path_target = Vector2.ZERO
	s.medic_repath_timer = 0.0
	s.medic_sidestep_timer = 0.0
	s.medic_sidestep_dir = Vector2.ZERO
	s.medic_wait_timer = 0.0
	s.medic_wait_elapsed = 0.0
	s.medic_wait_cooldown = 0.0
	s.medic_waiting = false
	s.medic_stuck_total = 0.0
	s.stuck_time = 0.0
	s.medic_moving = false

static func _medic_clear_task(w: SimWorld, s: CFSoldier) -> void:
	if s.medic_patient_id != -1:
		var p: CFSoldier = w.soldiers[s.medic_patient_id]
		if p.being_aided_by == s.id and p.aiding_target_id == -1:
			p.being_aided_by = -1
		s.medic_patient_id = -1
	if s.aiding_target_id != -1:
		var p2: CFSoldier = w.soldiers[s.aiding_target_id]
		if p2.being_aided_by == s.id:
			p2.being_aided_by = -1
		s.aiding_target_id = -1
		s.treat_timer = 0.0
		s.treat_total = 0.0
	CFWorldDrag._drag_reset(w, s)
	CFWorldWounds._medic_reset_motion(w, s)

static func _medic_blacklist(w: SimWorld, s: CFSoldier, patient: CFSoldier) -> void:
	s.medic_blacklist_id = patient.id
	s.medic_blacklist_timer = w.MEDIC_BLACKLIST_TIME
	if patient.being_aided_by == s.id:
		patient.being_aided_by = -1
	s.medic_patient_id = -1
	CFWorldWounds._medic_reset_motion(w, s)

static func _medic_start_sidestep(w: SimWorld, s: CFSoldier, dir: Vector2, patient: CFSoldier) -> void:
	if dir.length() < 0.01:
		dir = patient.pos - s.pos
	if dir.length() < 0.01:
		dir = Vector2.RIGHT
	dir = dir.normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var best_dir: Vector2 = perp
	var best_score: float = -1.0e9
	for sign_v in [1.0, -1.0]:
		var cand: Vector2 = perp * sign_v
		var probe: Vector2 = w._resolve_soldier_position(s.pos + cand * 22.0, s)
		var moved: float = probe.distance_to(s.pos)
		var score: float = moved - probe.distance_to(patient.pos) * 0.05
		if score > best_score:
			best_score = score
			best_dir = cand
	s.medic_sidestep_dir = best_dir
	s.medic_sidestep_timer = 0.32
	s.medic_repath_timer = 0.0

## How much of a medic route is visible to effective enemy shooters (0 safe, 1 exposed).
static func _medic_route_danger(w: SimWorld, team: int, path: PackedVector2Array, target_pos: Vector2) -> float:
	var samples: Array[Vector2] = []
	var n: int = path.size()
	if n == 0:
		samples.append(target_pos)
	else:
		if n <= 4:
			for i in range(n):
				samples.append(path[i])
		else:
			samples.append(path[0])
			samples.append(path[n / 3])
			samples.append(path[(n * 2) / 3])
			samples.append(path[n - 1])
		if samples[samples.size() - 1].distance_to(target_pos) > 4.0:
			samples.append(target_pos)
	var exposed: int = 0
	for p in samples:
		var seen: bool = false
		for e in w.soldiers:
			if not e.is_effective() or e.team == team:
				continue
			if e.pos.distance_squared_to(p) > 320.0 * 320.0:
				continue
			if w.has_los(e.pos, p, e.floor_level, 0):
				seen = true
				break
		if not seen:
			for v in w.vehicles:
				if not v.alive or v.team == team:
					continue
				if v.pos.distance_squared_to(p) > 360.0 * 360.0:
					continue
				if w.has_los(v.pos, p, 0, 0):
					seen = true
					break
		if seen:
			exposed += 1
	return float(exposed) / float(maxi(1, samples.size()))

static func _medic_eval_casualty(w: SimWorld, s: CFSoldier, o: CFSoldier) -> Dictionary:
	var path: PackedVector2Array = w.nav_inf.find_path(s.pos, o.pos)
	if path.is_empty():
		return {}
	var plen: float = 0.0
	var prev: Vector2 = s.pos
	for wp in path:
		plen += prev.distance_to(wp)
		prev = wp
	if plen > w.MEDIC_SEARCH * 1.5:
		return {}
	if prev.distance_to(o.pos) > w.AID_RANGE + 8.0 and s.pos.distance_to(o.pos) > w.AID_RANGE:
		return {}
	var danger: float = CFWorldWounds._medic_route_danger(w, s.team, path, o.pos)
	return {"patient": o, "path": path, "len": plen, "danger": danger, "score": plen + danger * 360.0}

static func _assign_medics(w: SimWorld) -> void:
	# One pass builds the casualty list per team, so a medic no longer scans
	# every man on the field for every patient it weighs.
	var downed_us: Array = []
	var downed_ins: Array = []
	for o in w.soldiers:
		if not o.alive or not o.downed:
			continue
		if o.team == CF.Team.US:
			downed_us.append(o)
		else:
			downed_ins.append(o)
	var reach: float = w.MEDIC_SEARCH * 1.5
	var reach2: float = reach * reach
	for s in w.soldiers:
		if not s.is_medic:
			continue
		if s.medic_blacklist_timer <= 0.0 and s.medic_blacklist_id != -1:
			s.medic_blacklist_id = -1
		if not s.is_effective() or s.medkits_left <= 0:
			if s.medic_patient_id != -1 or s.aiding_target_id != -1:
				CFWorldWounds._medic_clear_task(w, s)
			continue
		if s.aiding_target_id != -1:
			var pt: CFSoldier = w.soldiers[s.aiding_target_id]
			if not pt.alive or not pt.downed:
				if pt.being_aided_by == s.id:
					pt.being_aided_by = -1
				s.aiding_target_id = -1
				s.treat_timer = 0.0
				s.treat_total = 0.0
			else:
				continue
		var cur: CFSoldier = null
		if s.medic_patient_id != -1:
			var cp: CFSoldier = w.soldiers[s.medic_patient_id]
			if cp.alive and cp.downed and cp.id != s.medic_blacklist_id and (cp.being_aided_by == -1 or cp.being_aided_by == s.id) and s.pos.distance_to(cp.pos) <= w.MEDIC_SEARCH * 1.5:
				cur = cp
			else:
				if cp.being_aided_by == s.id and cp.aiding_target_id == -1:
					cp.being_aided_by = -1
				s.medic_patient_id = -1
				CFWorldWounds._medic_reset_motion(w, s)
		var best: Dictionary = {}
		var best_score: float = INF
		var pool: Array = downed_us if s.team == CF.Team.US else downed_ins
		for o in pool:
			if o.id == s.medic_blacklist_id:
				continue
			if o.being_aided_by != -1 and o.being_aided_by != s.id:
				continue
			# The walked route is never shorter than the straight line, so a
			# casualty further out than the search reach is out of range.
			var d2: float = s.pos.distance_squared_to(o.pos)
			if d2 > reach2:
				continue
			# A route is never shorter than the straight line, so a casualty
			# further out than the best score so far cannot beat it.
			if d2 > best_score * best_score:
				continue
			var ev: Dictionary = CFWorldWounds._medic_eval_casualty(w, s, o)
			if ev.is_empty():
				continue
			if best.is_empty() or float(ev["score"]) < float(best["score"]):
				best = ev
				best_score = float(ev["score"])
		if best.is_empty():
			if cur != null:
				if cur.being_aided_by == s.id:
					cur.being_aided_by = -1
				s.medic_patient_id = -1
				CFWorldWounds._medic_reset_motion(w, s)
			continue
		var best_p: CFSoldier = best["patient"]
		if cur != null:
			if best_p.id == cur.id:
				cur.being_aided_by = s.id
				if not s.medic_waiting and s.in_cover and s.medic_wait_cooldown <= 0.0 and float(best["danger"]) >= w.MEDIC_WAIT_DANGER:
					s.medic_waiting = true
					s.medic_wait_timer = 0.5
					s.medic_wait_elapsed = 0.0
				continue
			# The current patient was just scored in the loop above, so take
			# that result instead of walking its route a second time.
			var cur_ev: Dictionary = best if best_p.id == cur.id else CFWorldWounds._medic_eval_casualty(w, s, cur)
			if cur_ev.is_empty() or float(best["score"]) + 35.0 >= float(cur_ev["score"]):
				cur.being_aided_by = s.id
				continue
			if cur.being_aided_by == s.id:
				cur.being_aided_by = -1
			s.medic_patient_id = -1
			CFWorldWounds._medic_reset_motion(w, s)
		s.medic_patient_id = best_p.id
		best_p.being_aided_by = s.id
		s.medic_path = best["path"]
		s.medic_path_index = 0
		s.medic_path_target = best_p.pos
		s.medic_repath_timer = 0.9
		s.medic_waiting = s.in_cover and s.medic_wait_cooldown <= 0.0 and float(best["danger"]) >= w.MEDIC_WAIT_DANGER
		s.medic_wait_timer = 0.5
		s.medic_wait_elapsed = 0.0
		s.medic_sidestep_timer = 0.0
		s.stuck_time = 0.0

static func _update_soldier_status(w: SimWorld, s: CFSoldier, dt: float) -> void:
	if s.medic_wait_cooldown > 0.0:
		s.medic_wait_cooldown = maxf(0.0, s.medic_wait_cooldown - dt)
	if s.medic_blacklist_timer > 0.0:
		s.medic_blacklist_timer = maxf(0.0, s.medic_blacklist_timer - dt)
		if s.medic_blacklist_timer <= 0.0:
			s.medic_blacklist_id = -1
	s.shoot_anim_timer = maxf(0.0, s.shoot_anim_timer - dt)
	s.resupply_timer = maxf(0.0, s.resupply_timer - dt)
	s.blind_timer = maxf(0.0, s.blind_timer - dt)
	s.stun_timer = maxf(0.0, s.stun_timer - dt)
	if s.trapped_timer > 0.0:
		s.trapped_timer -= dt
		if s.trapped_kind == "bad":
			s.health = maxf(0.0, s.health - 1.15 * dt)
			if s.health <= 0.0:
				w._kill_soldier(s, -1, 1 - s.team, -1, "collapse")
				return
		if s.trapped_timer <= 0.0:
			s.trapped_timer = 0.0
			s.trapped_kind = ""
			s.wounds += 1
			s.health = maxf(1.0, s.health - 2.0)
			s.stun_timer = minf(s.stun_timer, 0.6)
			s.suppress = maxf(0.0, s.suppress - 12.0)
			w._emit_event({"type": "trapped_release", "pos": s.pos, "team": s.team, "soldier": s.id})
	if s.downed:
		s.bleed_timer = maxf(0.0, s.bleed_timer - dt)
		if s.bleed_timer <= 0.0:
			w._kill_soldier(s, -1, 1 - s.team, -1, "bleedout")
		return
	if s.trapped_timer > 0.0 or s.stun_timer > 0.0:
		return
	if s.surrendered:
		return
	if s.aiding_target_id != -1:
		var p: CFSoldier = w.soldiers[s.aiding_target_id]
		if not p.alive or not p.downed or s.medkits_left <= 0:
			s.aiding_target_id = -1
			s.treat_timer = 0.0
		else:
			s.treat_timer -= dt
			if s.treat_timer <= 0.0:
				w._finish_aid(s, p)
			return
	s.suppress = maxf(0.0, s.suppress - w.SUPPRESS_DECAY * dt)
	var leader_eff: bool = w.unit_phase_leader(s.unit_id)
	if s.suppress >= 55.0:
		var fac: Dictionary = CFFactions.get_faction(s.faction)
		var drain: float = float(fac["morale_drain"]) * (1.0 if leader_eff else 1.3)
		s.morale -= drain * dt
	elif s.suppress < 22.0 and s.morale < s.base_morale:
		var gain: float = 0.45
		if leader_eff:
			var fac2: Dictionary = CFFactions.get_faction(s.faction)
			gain = 1.1 * float(fac2["leader_aura"])
		if s.patched:
			gain *= 0.8
		s.morale = minf(s.base_morale, s.morale + gain * dt)
	if s.suppress > 18.0:
		var low_eff: bool = false
		var enemy_count: int = 0
		if w.phase_status_tick == w.tick and s.unit_id >= 0 and s.unit_id < w.phase_unit_eff.size():
			low_eff = w.phase_unit_eff[s.unit_id] <= 2
			if low_eff:
				enemy_count = w.phase_enemy_spotted[s.team]
		else:
			low_eff = w.unit_effective_count(s.unit_id) <= 2
			if low_eff:
				for e in w.soldiers:
					if e.is_effective() and e.team != s.team and e.spot_timer(s.team) > 0.001:
						enemy_count += 1
		if low_eff and enemy_count >= 3:
			s.morale -= 0.8 * dt
	s.morale = clampf(s.morale, 0.0, 100.0)

static func _finish_aid(w: SimWorld, medic: CFSoldier, p: CFSoldier) -> void:
	# The patient is effective again; the status loop's shared counts must refresh.
	w.phase_status_tick = -1
	p.downed = false
	p.patched = true
	p.health = w.PATCHED_HEALTH
	p.bleed_timer = 0.0
	p.bleed_total = 0.0
	p.being_aided_by = -1
	p.being_dragged_by = -1
	p.drag_to = -1
	p.morale = minf(100.0, p.morale + 26.0)
	p.suppress = maxf(0.0, p.suppress - 40.0)
	p.auto_prone_timer = 0.0
	p.aim_target_id = -1
	p.aim_timer = 0.0
	p.burst_left = 0
	p.stance = CF.Stance.CROUCH
	medic.aiding_target_id = -1
	medic.treat_timer = 0.0
	medic.treat_total = 0.0
	medic.medic_patient_id = -1
	medic.medic_blacklist_id = -1
	medic.medic_blacklist_timer = 0.0
	CFWorldDrag._drag_reset(w, medic)
	CFWorldWounds._medic_reset_motion(w, medic)
	medic.medkits_left = maxi(0, medic.medkits_left - 1)
	medic.morale = minf(100.0, medic.morale + 6.0)
	medic.aim_target_id = -1
	medic.aim_timer = 0.0
	w.stats[medic.team]["aid"] += 1
	w.aid_count += 1
	w._emit_event({"type": "aid", "pos": p.pos, "team": p.team, "medic": medic.id, "patient": p.id, "name": p.display_name()})
	w._emit_event({"type": "radio_ack", "pos": p.pos, "team": p.team})

static func _update_supply_points(wd: SimWorld, _dt: float) -> void:
	var rad2: float = wd.SUPPLY_RADIUS * wd.SUPPLY_RADIUS
	for sp in wd.supply_points:
		if int(sp["pool"]) <= 0:
			continue
		var spos: Vector2 = sp["pos"]
		var steam: int = int(sp["team"])
		for s in wd.soldiers:
			if not s.is_effective() or s.team != steam:
				continue
			if s.resupply_timer > 0.0:
				continue
			var sdx: float = s.pos.x - spos.x
			var sdy: float = s.pos.y - spos.y
			if sdx * sdx + sdy * sdy > rad2:
				continue
			if not CFWeapons.has_weapon(s.weapon_id):
				continue
			var w: Dictionary = CFWeapons.get_weapon(s.weapon_id)
			if bool(w["rockets"]):
				continue
			if s.ammo_reserve >= s.reserve_max:
				continue
			var need: int = s.reserve_max - s.ammo_reserve
			var take: int = mini(need, maxi(1, int(round(float(s.mag_size) * wd.RESUPPLY_MAG_FRACTION))))
			take = mini(take, int(sp["pool"]))
			if take <= 0:
				break
			s.ammo_reserve += take
			sp["pool"] = int(sp["pool"]) - take
			s.resupply_timer = wd.RESUPPLY_INTERVAL
			wd.stats[s.team]["resupply"] += 1
			wd.resupply_count += 1
			wd._emit_event({"type": "resupply", "pos": s.pos, "team": s.team, "name": s.display_name(), "rounds": take})

## A body in sight raises the alarm for the squad that sees it. See CFBodyAlarm.
static func _update_body_alarms(w: SimWorld) -> void:
	# The one list of bodies on the ground for this pass. Without it every man
	# walked all 768 men to find no body at all, which is the 4 Hz spike.
	var bodies: Array = []
	for b in w.soldiers:
		if b.alive or b.death_time < 0.0:
			continue
		bodies.append(b)
	if bodies.is_empty():
		return
	for s in w.soldiers:
		if not s.is_effective():
			continue
		var unit: Dictionary = w.units[s.unit_id]
		if String(unit["kind"]) != "infantry":
			continue
		if not w.ai_controls_team(int(unit["team"])) and not CFBodyAlarm.ALERT_PLAYER_SQUADS:
			continue
		if CFBodyAlarm.is_alert(w.time, float(unit["body_alert_until"])):
			continue
		var seen: Array = unit["body_seen_bodies"]
		for b in bodies:
			if b.id in seen:
				continue
			if not CFBodyAlarm.fresh(w.time - b.death_time):
				continue
			if not CFBodyAlarm.in_sight(s.pos.distance_to(b.death_pos)):
				continue
			if not w.has_los(s.pos, b.death_pos):
				continue
			w._raise_body_alarm(int(unit["id"]), b)
			break

static func _raise_body_alarm(w: SimWorld, unit_id: int, body: CFSoldier) -> void:
	var unit: Dictionary = w.units[unit_id]
	(unit["body_seen_bodies"] as Array).append(body.id)
	unit["body_alert_until"] = CFBodyAlarm.alert_until(w.time)
	unit["body_alert_pos"] = body.death_pos
	unit["ai_last_seen"] = body.death_pos
	unit["ai_last_seen_time"] = w.time
	w._emit_event({"type": "body_alert", "pos": body.death_pos, "team": int(unit["team"]), "unit": unit_id, "body": body.id})

static func _check_surrenders(w: SimWorld) -> void:
	var uids: Array[int] = [CF.UNIT_ALPHA, CF.UNIT_RED_CELL, CF.UNIT_HORNET]
	if w.battle_size >= CF.SIZE_GRAND:
		uids = []
		for uid_i in range(w.units.size()):
			var uu: Dictionary = w.units[uid_i]
			if String(uu["kind"]) == "infantry" and not (uu["member_ids"] as Array).is_empty():
				uids.append(uid_i)
	for uid in uids:
		var unit: Dictionary = w.units[uid]
		if unit["kind"] != "infantry" or bool(unit["surrendered"]):
			continue
		var eff: int = w.unit_effective_count(uid)
		if eff <= 0:
			continue
		var fac: Dictionary = CFFactions.get_faction(String(unit["faction"]))
		var thr: float = float(fac["surrender_morale"])
		var need_sup: float = float(fac["surrender_suppress"])
		var avg_m: float = w.unit_morale_avg(uid)
		var avg_s: float = w.unit_suppress_avg(uid)
		var leader_eff: bool = w.unit_leader_effective(uid)
		var should: bool = false
		if not leader_eff and avg_m <= thr and avg_s >= need_sup:
			should = true
		elif avg_m <= thr * 0.45 and avg_s >= need_sup:
			# Low morale alone is not enough: the squad must also be under
			# surrender-level suppression before it breaks.
			should = true
		elif eff == 1 and not leader_eff and avg_m <= thr + 10.0 and avg_s >= need_sup - 8.0:
			should = true
		if should:
			w._surrender_unit(uid)
			if w.result != "":
				return

static func _surrender_unit(w: SimWorld, unit_id: int) -> void:
	var unit: Dictionary = w.units[unit_id]
	if bool(unit["surrendered"]):
		return
	unit["surrendered"] = true
	unit["holding"] = false
	unit["suppress_timer"] = 0.0
	unit["suppress_target"] = Vector2.INF
	unit["resupplying"] = false
	w._clear_area_fire(unit_id)
	var count: int = 0
	var center: Vector2 = Vector2.ZERO
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if not s.is_effective():
			continue
		w._release_soldier_cover(s)
		s.surrendered = true
		s.surrendered_at = w.time
		s.moving = false
		s.has_move_target = false
		s.burst_left = 0
		s.reload_timer = 0.0
		s.area_fire_active = false
		s.aim_target_id = -1
		s.aim_timer = 0.0
		if s.is_medic:
			CFWorldWounds._medic_clear_task(w, s)
		s.medic_patient_id = -1
		s.aiding_target_id = -1
		s.treat_timer = 0.0
		if s.being_aided_by != -1:
			var medic: CFSoldier = w.soldiers[s.being_aided_by]
			if medic.aiding_target_id == s.id:
				medic.aiding_target_id = -1
				medic.treat_timer = 0.0
				medic.treat_total = 0.0
			CFWorldWounds._medic_reset_motion(w, medic)
			s.being_aided_by = -1
		s.in_cover = false
		s.suppress = maxf(0.0, s.suppress - 20.0)
		count += 1
		center += s.pos
		w.stats[s.team]["surrendered"] += 1
		w.stats[s.team]["casualties"] += 1
	if count > 0:
		center /= float(count)
		w.surrender_count += count
		w._emit_event({"type": "surrender", "pos": center, "team": int(unit["team"]), "unit": unit_id, "count": count})
	# Surrender ends the battle at once, whatever other units or vehicles remain.
	w._check_end()

static func _release_soldier_cover(w: SimWorld, s: CFSoldier) -> void:
	if s.assigned_spot >= 0 and s.assigned_spot < w.cover_spots.size():
		var sp: Dictionary = w.cover_spots[s.assigned_spot]
		if int(sp["occupant"]) == s.id:
			sp["occupant"] = -1
	s.assigned_spot = -1
	s.in_cover = false

static func _ensure_move_cache(w: SimWorld) -> void:
	var n_cov: int = w.covers.size()
	if w._move_cache_count == n_cov and not w._move_cover_grid.is_empty():
		return
	if w._move_cover_grid.is_empty() or n_cov < w._move_cache_count:
		w._move_cover_grid.clear()
		w._cover_near_grid.clear()
		w._rubble_rects.clear()
		w._move_cache_count = 0
	w._move_cache_serial = w.cover_serial
	for i in range(w._move_cache_count, n_cov):
		var c: Dictionary = w.covers[i]
		if bool(c["crushed"]):
			continue
		var r: Rect2 = c["rect"]
		if String(c["kind"]) == "rubble":
			w._rubble_rects.append(r.grow(2.0))
		var nr: Rect2 = r.grow(20.0)
		var nx0: int = int(floor(nr.position.x / CFWorldSpots.SPOT_GRID_CELL))
		var nx1: int = int(floor(nr.end.x / CFWorldSpots.SPOT_GRID_CELL))
		var ny0: int = int(floor(nr.position.y / CFWorldSpots.SPOT_GRID_CELL))
		var ny1: int = int(floor(nr.end.y / CFWorldSpots.SPOT_GRID_CELL))
		for gy in range(ny0, ny1 + 1):
			for gx in range(nx0, nx1 + 1):
				var ngc: Vector2i = Vector2i(gx, gy)
				if not w._cover_near_grid.has(ngc):
					w._cover_near_grid[ngc] = []
				(w._cover_near_grid[ngc] as Array).append(c)
		if not bool(c["blocks_move"]):
			continue
		var gr: Rect2 = r.grow(12.0)
		var x0: int = int(floor(gr.position.x / CFWorldSpots.SPOT_GRID_CELL))
		var x1: int = int(floor(gr.end.x / CFWorldSpots.SPOT_GRID_CELL))
		var y0: int = int(floor(gr.position.y / CFWorldSpots.SPOT_GRID_CELL))
		var y1: int = int(floor(gr.end.y / CFWorldSpots.SPOT_GRID_CELL))
		for gy in range(y0, y1 + 1):
			for gx in range(x0, x1 + 1):
				var gc: Vector2i = Vector2i(gx, gy)
				if not w._move_cover_grid.has(gc):
					w._move_cover_grid[gc] = []
				(w._move_cover_grid[gc] as Array).append(c)
	w._move_cache_count = n_cov

## Clamp a man to the world margin. When the clamp actually moves him into a
## blocker cell, put him on the nearest free point inside the same margin, so
## the edge clamp cannot pin a free man inside a cover band.
static func _clamp_soldier_world(w: SimWorld, pos: Vector2, margin: float) -> Vector2:
	var clamped: Vector2 = w.clamp_world(pos, margin)
	if clamped == pos:
		return clamped
	if w.nav_inf != null and w.nav_inf.is_blocked_point(clamped):
		return w.nav_inf.nearest_free_world_inside(clamped, margin)
	return clamped

static func _resolve_soldier_position(w: SimWorld, pos: Vector2, s: CFSoldier) -> Vector2:
	pos = CFWorldWounds._clamp_soldier_world(w, pos, 14.0)
	if w.battle_size >= CF.SIZE_GRAND:
		if w._move_cache_count != w.covers.size() or w._move_cover_grid.is_empty():
			CFWorldWounds._ensure_move_cache(w)
		var mcg: Dictionary = w._move_cover_grid
		var cell_f: float = CFWorldSpots.SPOT_GRID_CELL
		for _mi in range(2):
			var bucket: Variant = mcg.get(Vector2i(int(floor(pos.x / cell_f)), int(floor(pos.y / cell_f))))
			if not (bucket is Array):
				break
			var moved_c: bool = false
			for c in (bucket as Array):
				if bool(c["crushed"]) or not bool(c["blocks_move"]):
					continue
				if CFGeo.rect_circle_overlap(c["rect"], pos, 12.0):
					pos = CFGeo.resolve_circle_rect(pos, 7.0, c["rect"])
					moved_c = true
			if not moved_c:
				break
	else:
		for c in w.covers:
			if bool(c["crushed"]) or not bool(c["blocks_move"]):
				continue
			if CFGeo.rect_circle_overlap(c["rect"], pos, 12.0):
				pos = CFGeo.resolve_circle_rect(pos, 7.0, c["rect"])
	# Intact walls, windows, the core and large objects block movement. Doors and
	# breaches are open gaps, so men enter there and never cross an intact wall.
	if w.battle_size >= CF.SIZE_GRAND and not w._occ_grid.is_empty():
		var occ_cell: float = w.OCC_CELL
		var occ_grid: Dictionary = w._occ_grid
		var blds: Array = w.buildings
		var fl: int = clampi(s.floor_level, 0, 1)
		for _iter in range(2):
			var bc: Vector2i = Vector2i(int(floor(pos.x / occ_cell)), int(floor(pos.y / occ_cell)))
			var bkt: Variant = occ_grid.get(bc)
			if bkt is Array:
				for bi in (bkt as Array):
					var gb: CFBuilding = blds[int(bi)]
					if (gb.rect as Rect2).grow(14.0).has_point(pos):
						for r in gb.movement_blockers(fl):
							if CFGeo.rect_circle_overlap(r, pos, 7.5):
								pos = CFGeo.resolve_circle_rect(pos, 7.0, r)
	else:
		var fl2: int = clampi(s.floor_level, 0, 1)
		for _iter in range(2):
			for b in w.buildings:
				if (b.rect as Rect2).grow(14.0).has_point(pos):
					for r in b.movement_blockers(fl2):
						if CFGeo.rect_circle_overlap(r, pos, 7.5):
							pos = CFGeo.resolve_circle_rect(pos, 7.0, r)
	# Do not walk through the tank.
	for v in w.vehicles:
		if not v.alive:
			continue
		var d: Vector2 = pos - v.pos
		var min_d: float = 14.0 + 7.0
		if d.length_squared() < min_d * min_d:
			var dl: float = d.length()
			if dl < 0.001:
				pos = v.pos + Vector2(min_d, 0)
			else:
				pos = v.pos + d / dl * min_d
	return CFWorldWounds._clamp_soldier_world(w, pos, 14.0)

static func _refresh_all_cover_and_stance(w: SimWorld, dt: float) -> void:
	for s in w.soldiers:
		if not s.alive:
			continue
		if s.auto_prone_timer > 0.0:
			s.auto_prone_timer = maxf(0.0, s.auto_prone_timer - dt)
		if not s.is_effective():
			continue
		CFWorldWounds._refresh_soldier_cover(w, s)
		var desired: int = CF.Stance.STAND
		if s.force_prone or s.auto_prone_timer > 0.0:
			desired = CF.Stance.PRONE
		elif s.is_pressing_on() and s.suppress >= w.AUTO_PRONE_AT:
			desired = CF.Stance.CROUCH
		elif s.in_cover and not s.moving:
			desired = CF.Stance.CROUCH
		s.stance = desired

static func _spot_floor_ok(w: SimWorld, s: CFSoldier, sp: Dictionary) -> bool:
	return int(sp.get("floor", 0)) == s.floor_level

static func _spot_usable(w: SimWorld, sp: Dictionary) -> bool:
	if bool(sp.get("interior", false)):
		return true
	var cid: int = int(sp["cover_id"])
	return cid < 0 or not bool(w.covers[cid]["crushed"])

static func _refresh_soldier_cover(w: SimWorld, s: CFSoldier) -> void:
	# The result depends only on the man's spot, his position, his floor, the
	# occupant of his spot and the spot layout. When none of those moved since
	# the last pass the answer is the same, so skip the scan and keep it.
	var own: int = s.assigned_spot
	var spots: Array = w.cover_spots
	var own_occ: int = -2
	if own >= 0 and own < spots.size():
		own_occ = int(spots[own]["occupant"])
	if s.cover_cache_ok and s.cover_cache_spot == own and s.cover_cache_occ == own_occ \
			and s.cover_cache_floor == s.floor_level and s.cover_cache_rev == w._cover_rev \
			and s.cover_cache_pos == s.pos:
		# Write the cached answer rather than leave what is there: other code
		# sets in_cover directly, and the pass always overwrites it.
		s.in_cover = s.cover_cache_found
		return
	var found: bool = false
	var floor_now: int = s.floor_level
	if own >= 0 and own < spots.size():
		var sp0: Dictionary = spots[own]
		if int(sp0["occupant"]) == s.id and int(sp0.get("floor", 0)) == floor_now:
			var ok0: bool = bool(sp0.get("interior", false))
			if not ok0:
				var cid0: int = int(sp0["cover_id"])
				ok0 = cid0 < 0 or not bool(w.covers[cid0]["crushed"])
			if ok0 and s.pos.distance_to(sp0["pos"]) <= 20.0:
				found = true
	if not found and not w._spot_grid.is_empty():
		# Only check cover spots in the 3x3 cells around the soldier (big-map speed).
		var sgrid: Dictionary = w._spot_grid
		var ccx: int = int(floor(s.pos.x / CFWorldSpots.SPOT_GRID_CELL))
		var ccy: int = int(floor(s.pos.y / CFWorldSpots.SPOT_GRID_CELL))
		var limit: float = 18.0 * 18.0
		var covers: Array = w.covers
		for dy in range(-1, 2):
			if found:
				break
			for dx in range(-1, 2):
				if found:
					break
				var bucket: Variant = sgrid.get(Vector2i(ccx + dx, ccy + dy))
				if not (bucket is Array):
					continue
				for si in (bucket as Array):
					var sp: Dictionary = spots[int(si)]
					if int(sp.get("floor", 0)) != floor_now:
						continue
					if not bool(sp.get("interior", false)):
						var cid: int = int(sp["cover_id"])
						if cid >= 0 and bool(covers[cid]["crushed"]):
							continue
					if s.pos.distance_squared_to(sp["pos"]) <= limit:
						found = true
						break
	s.in_cover = found
	s.cover_cache_ok = true
	s.cover_cache_found = found
	s.cover_cache_pos = s.pos
	s.cover_cache_spot = own
	s.cover_cache_occ = own_occ
	s.cover_cache_floor = s.floor_level
	s.cover_cache_rev = w._cover_rev

static func _nearest_spot_for_soldier(w: SimWorld, s: CFSoldier) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	for sp in w.cover_spots:
		if not CFWorldWounds._spot_floor_ok(w, s, sp) or not CFWorldWounds._spot_usable(w, sp):
			continue
		var d: float = s.pos.distance_squared_to(sp["pos"])
		if d < best_d:
			best_d = d
			best = sp
	return best

## Same result as _nearest_spot_for_soldier for a soldier marked in_cover: a
## usable spot is within 20 px, so only the 3x3 cells around the soldier can
## hold the nearest one. Falls back to the full scan if none is found.
static func _nearest_spot_for_covered_soldier(w: SimWorld, s: CFSoldier) -> Dictionary:
	if w._spot_grid.is_empty():
		return CFWorldWounds._nearest_spot_for_soldier(w, s)
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	var best_idx: int = 1 << 30
	var cc: Vector2i = w._spot_cell(s.pos)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var bucket: Variant = w._spot_grid.get(Vector2i(cc.x + dx, cc.y + dy))
			if not (bucket is Array):
				continue
			for si in (bucket as Array):
				var sp: Dictionary = w.cover_spots[int(si)]
				if not CFWorldWounds._spot_floor_ok(w, s, sp) or not CFWorldWounds._spot_usable(w, sp):
					continue
				var d: float = s.pos.distance_squared_to(sp["pos"])
				if d < best_d or (d == best_d and int(si) < best_idx):
					best_d = d
					best = sp
					best_idx = int(si)
	if best.is_empty():
		return CFWorldWounds._nearest_spot_for_soldier(w, s)
	return best

static func window_cover_factor(wd: SimWorld, w: Dictionary) -> float:
	# Intact glass gives cover; a broken window leaves less cover there.
	return 0.85 if bool(w.get("broken", false)) else 0.55

static func _has_cover_between(w: SimWorld, target_pos: Vector2, threat_pos: Vector2) -> bool:
	if w.battle_size >= CF.SIZE_GRAND:
		CFWorldWounds._ensure_move_cache(w)
		var seen_c: Dictionary = {}
		var seg: Vector2 = threat_pos - target_pos
		var seg_len: float = seg.length()
		var steps: int = maxi(1, int(ceil(seg_len / (CFWorldSpots.SPOT_GRID_CELL * 0.5))))
		for si in range(steps + 1):
			var pt: Vector2 = target_pos + seg * (float(si) / float(steps))
			var cc: Vector2i = w._spot_cell(pt)
			if not seen_c.has(cc):
				seen_c[cc] = true
				var bkt: Variant = w._cover_near_grid.get(cc)
				if bkt is Array:
					for c in (bkt as Array):
						if bool(c["crushed"]):
							continue
						if CFGeo.seg_rect_intersects(target_pos, threat_pos, (c["rect"] as Rect2).grow(4.0)):
							return true
		var seen_b: Dictionary = {}
		var bsteps: int = maxi(1, int(ceil(seg_len / (w.OCC_CELL * 0.5))))
		for si in range(bsteps + 1):
			var pt2: Vector2 = target_pos + seg * (float(si) / float(bsteps))
			var bc: Vector2i = Vector2i(int(floor(pt2.x / w.OCC_CELL)), int(floor(pt2.y / w.OCC_CELL)))
			if seen_b.has(bc):
				continue
			seen_b[bc] = true
			var bbkt: Variant = w._occ_grid.get(bc)
			if bbkt is Array:
				for bi in (bbkt as Array):
					if (w.buildings[int(bi)] as CFBuilding).wall_between(target_pos, threat_pos, false):
						return true
		return false
	for c in w.covers:
		if bool(c["crushed"]):
			continue
		if CFGeo.seg_rect_intersects(target_pos, threat_pos, (c["rect"] as Rect2).grow(4.0)):
			return true
	for b in w.buildings:
		if (b as CFBuilding).wall_between(target_pos, threat_pos, false):
			return true
	return false

## How exposed a soldier is to a shot or blast arriving from threat_pos. Lower is safer.
static func get_exposure(wd: SimWorld, s: CFSoldier, threat_pos: Vector2) -> float:
	var f: float = 1.0
	if s.stance == CF.Stance.CROUCH:
		f *= 0.86
	elif s.stance == CF.Stance.PRONE:
		f *= 0.64
	if s.in_cover:
		var sp: Dictionary = CFWorldWounds._nearest_spot_for_covered_soldier(wd, s)
		if String(sp.get("kind", "")) == "window" and int(sp.get("window_id", -1)) >= 0 and int(sp.get("building_id", -1)) >= 0:
			var w: Dictionary = (wd.buildings[int(sp["building_id"])] as CFBuilding).window_by_id(int(sp["window_id"]))
			f *= CFWorldWounds.window_cover_factor(wd, w)
		elif CFWorldWounds._has_cover_between(wd, s.pos, threat_pos):
			f *= 0.60
		else:
			f *= 0.84
	return clampf(f, 0.24, 1.0)

static func apply_suppression(w: SimWorld, s: CFSoldier, amount: float) -> void:
	if not s.is_effective():
		return
	s.suppress = clampf(s.suppress + amount, 0.0, 100.0)
	s.morale = clampf(s.morale - amount * 0.08, 0.0, 100.0)
	# A man the player has sent forward keeps his feet and goes crouched instead,
	# so fire slows him without pinning him to a crawl.
	if s.suppress >= w.AUTO_PRONE_AT and not s.is_pressing_on():
		s.auto_prone_timer = maxf(s.auto_prone_timer, 3.0)

static func _update_vehicle_movement(w: SimWorld, v: CFVehicle, dt: float) -> void:
	v.muzzle_timer = maxf(0.0, v.muzzle_timer - dt)
	v.jolt_timer = maxf(0.0, v.jolt_timer - dt)
	v.module_flash_timer = maxf(0.0, v.module_flash_timer - dt)
	v.mine_reroute_cd = maxf(0.0, v.mine_reroute_cd - dt)
	if not v.alive:
		v.speed = 0.0
		v.engine_sound_running = false
		return
	# Ammo rack brew-up and burning damage.
	if v.brewing():
		v.brew_timer -= dt
		if int(w.tick) % 6 == 0:
			w._add_effect({"type": "fire", "pos": v.pos + Vector2(w.rng.randf_range(-8.0, 8.0), w.rng.randf_range(-8.0, 8.0)), "vel": Vector2(0, -18.0), "life": 0.45, "max_life": 0.45, "radius": w.rng.randf_range(7.0, 12.0), "seed": w._next_seed()})
		if v.brew_timer <= 0.0:
			w.brew_up_vehicle(v)
			return
	if v.burning:
		v.hp = maxf(0.0, v.hp - v.burn_dps * dt)
		v.smoke_timer -= dt
		if v.smoke_timer <= 0.0:
			v.smoke_timer = 0.16
			w._add_effect({"type": "smoke", "pos": v.pos + Vector2(w.rng.randf_range(-9.0, 9.0), w.rng.randf_range(-9.0, 9.0)), "vel": Vector2(w.rng.randf_range(-5.0, 5.0), -16.0), "life": 1.8, "max_life": 1.8, "radius": w.rng.randf_range(9.0, 15.0), "seed": w._next_seed()})
			w._add_effect({"type": "fire", "pos": v.pos + Vector2(w.rng.randf_range(-6.0, 6.0), w.rng.randf_range(-6.0, 6.0)), "vel": Vector2(0, -20.0), "life": 0.4, "max_life": 0.4, "radius": w.rng.randf_range(6.0, 10.0), "seed": w._next_seed()})
		if v.hp <= 0.0:
			w._destroy_vehicle(v, null, "burned")
			return
	# Destroyed tracks or engine immobilize the hull. Turret can still fight.
	if v.is_immobilized():
		v.speed = move_toward(v.speed, 0.0, v.brake * 2.0 * dt)
		v.pivoting = false
		v.braking_turn = false
		v.steering = 0.0
		v.has_move_target = false
		v.engine_sound_running = false
		w._update_vehicle_engine(v, dt, false)
		return
	v.one_track_stopped = v.track_damaged()
	v.crushing_timer = maxf(0.0, v.crushing_timer - dt)
	var moved: bool = false
	if v.has_move_target:
		if not w.mines.is_empty() and int(w.tick) % 15 == 0:
			w._vehicle_avoid_known_mines(v)
		if v.path.is_empty() or v.path_index >= v.path.size():
			v.has_move_target = false
		else:
			var wp: Vector2 = v.path[v.path_index]
			var to: Vector2 = wp - v.pos
			var dist: float = to.length()
			if dist < 14.0:
				v.path_index += 1
				if v.path_index >= v.path.size():
					v.has_move_target = false
			else:
				var want_ang: float = to.angle()
				var slow_f: float = w._tank_terrain_slow(v)
				v.slow_terrain = slow_f < 0.95
				if v.reverse_mode:
					# Slow reverse: rear leads, hull does not spin around.
					var rev_ang: float = wrapf(want_ang + PI, -PI, PI)
					var rdiff: float = CF.angle_diff(rev_ang, v.hull_facing)
					v.hull_facing = wrapf(v.hull_facing + clampf(rdiff, -0.7 * dt, 0.7 * dt), -PI, PI)
					if absf(rdiff) < 0.6:
						var rev_target: float = -v.max_speed * v.reverse_factor * slow_f
						v.speed = move_toward(v.speed, rev_target, v.accel * 0.65 * dt)
					else:
						v.speed = move_toward(v.speed, 0.0, v.brake * dt)
					var rdir: Vector2 = Vector2.from_angle(v.hull_facing)
					if absf(v.speed) > 0.1:
						v.pos = w._resolve_tank_position(v.pos + rdir * v.speed * dt, v)
						moved = true
						w._vehicle_move_feedback(v, dt, rdir, true)
				else:
					var diff: float = CF.angle_diff(want_ang, v.hull_facing)
					v.steering = clampf(diff, -1.0, 1.0)
					if v.one_track_stopped:
						# One track stopped: pivot the hull in place on the live track.
						v.pivoting = true
						v.braking_turn = false
						v.hull_facing = wrapf(v.hull_facing + clampf(diff, -v.pivot_rate * dt, v.pivot_rate * dt), -PI, PI)
						v.speed = move_toward(v.speed, 0.0, v.brake * dt)
						if int(w.tick) % 8 == 0:
							w._add_decal({"type": "track", "pos": v.pos, "angle": v.hull_facing, "life": 999.0})
					else:
						v.pivoting = false
						v.hull_facing = wrapf(v.hull_facing + clampf(diff, -v.hull_turn_rate * dt, v.hull_turn_rate * dt), -PI, PI)
						v.braking_turn = absf(diff) > 0.6 and v.speed > 16.0
						if absf(diff) < 0.6:
							var target_speed: float = v.max_speed
							if v.crushing_timer > 0.0:
								target_speed *= 0.62
							target_speed *= slow_f
							v.speed = move_toward(v.speed, target_speed, v.accel * dt)
						else:
							v.speed = move_toward(v.speed, 16.0, v.brake * dt)
						var dir: Vector2 = Vector2.from_angle(v.hull_facing)
						if v.speed > 0.1:
							var new_pos: Vector2 = w._resolve_tank_position(v.pos + dir * v.speed * dt, v)
							if new_pos.distance_to(v.pos) < 0.05 and v.speed > 10.0:
								v.stuck_time += dt
								if v.stuck_time > 1.5:
									v.has_move_target = false
									v.speed = 0.0
							else:
								v.stuck_time = 0.0
							v.pos = new_pos
							moved = true
						if v.kind == "mbt":
							w._crush_covers_under_tank(v)
							w._tank_ram_building(v, dt)
						if v.speed > 22.0:
							# Crush enemy infantry caught under the tracks.
							for s in w.soldiers:
								if s.is_effective() and s.team != v.team and s.pos.distance_to(v.pos) < v.radius * 0.82:
									w.apply_damage_to_soldier(s, 95.0, -1, v.team, v.unit_id, "tracked", v.id)
						if v.speed > 8.0:
							v.track_timer -= dt
							if v.track_timer <= 0.0:
								v.track_timer = 0.14
								var perp: Vector2 = Vector2(-dir.y, dir.x)
								var half_w: float = v.radius * 0.58
								w._add_decal({"type": "track", "pos": v.pos - dir * (v.radius + 2.0) + perp * half_w, "angle": v.hull_facing, "life": 999.0})
								w._add_decal({"type": "track", "pos": v.pos - dir * (v.radius + 2.0) - perp * half_w, "angle": v.hull_facing, "life": 999.0})
						if v.speed > 4.0:
							w._vehicle_move_feedback(v, dt, dir, false)
					if v.path_index >= v.path.size() or v.pos.distance_to(v.move_target) < 16.0:
						v.has_move_target = false
						v.speed = 0.0
						v.reverse_mode = false
	if not v.has_move_target:
		v.speed = move_toward(v.speed, 0.0, v.brake * dt)
		v.reverse_mode = false
		v.braking_turn = false
		# Turn the hull in place toward the ordered facing.
		var fdiff: float = CF.angle_diff(v.final_facing, v.hull_facing)
		if absf(fdiff) > 0.02:
			var turn_rate: float = v.pivot_rate if v.one_track_stopped else v.hull_turn_rate
			v.hull_facing = wrapf(v.hull_facing + clampf(fdiff, -turn_rate * dt, turn_rate * dt), -PI, PI)
			v.pivoting = absf(v.speed) < 2.0
		else:
			v.pivoting = false
	w._update_vehicle_engine(v, dt, moved)

static func _vehicle_move_feedback(w: SimWorld, v: CFVehicle, dt: float, dir: Vector2, reversing: bool) -> void:
	# Exhaust puffs follow engine revs. Rubble and ruined floors shake the hull and kick dust.
	v.exhaust_timer -= dt
	if v.exhaust_timer <= 0.0 and v.rpm > 0.28:
		v.exhaust_timer = 0.16
		var pipe: Vector2 = v.pos - dir * (v.radius + 7.0) - Vector2(0, 6)
		w._add_effect({"type": "exhaust", "pos": pipe, "vel": Vector2(-dir.x * 12.0 + w.rng.randf_range(-4.0, 4.0), -11.0 - dir.y * 8.0), "life": 1.2, "max_life": 1.2, "radius": 5.0 + v.rpm * 2.0, "seed": w._next_seed()})
	if v.slow_terrain and absf(v.speed) > 8.0:
		if v.jolt_timer <= 0.0:
			v.jolt_timer = 0.36
			v.jolt_count += 1
			w._emit_event({"type": "vehicle_jolt", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "intensity": clampf(absf(v.speed) / 80.0, 0.35, 1.2), "team": v.team})
		v.dust_timer -= dt
		if v.dust_timer <= 0.0:
			v.dust_timer = 0.12
			var perp2: Vector2 = Vector2(-dir.y, dir.x)
			for side in [-1.0, 1.0]:
				w._add_effect({"type": "dust", "pos": v.pos - dir * (v.radius - 2.0) + perp2 * (v.radius * 0.55) * side, "vel": Vector2(-dir.x * 18.0 + perp2.x * side * 8.0, -dir.y * 14.0 - 6.0), "life": 1.1, "max_life": 1.1, "radius": 9.0 + w.rng.randf_range(0.0, 5.0), "seed": w._next_seed()})

static func _update_vehicle_engine(w: SimWorld, v: CFVehicle, dt: float, moving: bool) -> void:
	var frac: float = clampf(absf(v.speed) / maxf(1.0, v.max_speed), 0.0, 1.0)
	if v.speed < -1.0 or v.reverse_mode:
		v.gear = -1
	elif v.pivoting:
		v.gear = 1
	elif not moving and absf(v.speed) < 2.0:
		v.gear = 0
	else:
		v.gear = clampi(1 + int(frac * 4.99), 1, 5)
	var target_rpm: float = 0.18
	if moving or v.pivoting:
		var in_gear: float = frac * 5.0 - float(maxi(1, v.gear) - 1)
		if v.gear < 0:
			in_gear = frac * 2.5
		target_rpm = clampf(0.28 + 0.62 * clampf(in_gear, 0.0, 1.0) + (0.22 if v.pivoting else 0.0), 0.2, 1.0)
	v.rpm = lerpf(v.rpm, target_rpm, clampf(dt * 5.0, 0.0, 1.0))
	v.engine_sound_running = moving or v.pivoting or v.rpm > 0.25
	v.engine_event_timer -= dt
	if v.engine_event_timer <= 0.0:
		v.engine_event_timer = 0.22
		w._emit_event({"type": "vehicle_engine", "vehicle": v.id, "kind": v.kind, "team": v.team, "gear": v.gear, "rpm": v.rpm, "speed": v.speed, "moving": moving, "x": v.pos.x, "y": v.pos.y})

static func _resolve_tank_position(w: SimWorld, pos: Vector2, v: CFVehicle) -> Vector2:
	pos = w.clamp_world(pos, 34.0)
	if w.battle_size >= CF.SIZE_GRAND:
		CFWorldWounds._ensure_move_cache(w)
		for _ti in range(2):
			var bkt: Variant = w._move_cover_grid.get(w._spot_cell(pos))
			if not (bkt is Array):
				break
			var moved_t: bool = false
			for c in (bkt as Array):
				if bool(c["crushed"]) or not bool(c["blocks_move"]):
					continue
				if bool(c["tank_crush"]):
					continue
				if CFGeo.rect_circle_overlap(c["rect"], pos, 26.0):
					pos = CFGeo.resolve_circle_rect(pos, 21.0, c["rect"])
					moved_t = true
			if not moved_t:
				break
	else:
		for c in w.covers:
			if bool(c["crushed"]) or not bool(c["blocks_move"]):
				continue
			if bool(c["tank_crush"]):
				continue
			if CFGeo.rect_circle_overlap(c["rect"], pos, 26.0):
				pos = CFGeo.resolve_circle_rect(pos, 21.0, c["rect"])
	# Buildings no longer stop the tank: it slows down and rams the wall instead.
	return w.clamp_world(pos, 34.0)

static func _tank_terrain_slow(w: SimWorld, v: CFVehicle) -> float:
	var f: float = 1.0
	if v.ram_part_id != -1:
		f = minf(f, 0.34)
	if w.battle_size >= CF.SIZE_GRAND:
		CFWorldWounds._ensure_move_cache(w)
		var bkt: Variant = w._occ_grid.get(Vector2i(int(floor(v.pos.x / w.OCC_CELL)), int(floor(v.pos.y / w.OCC_CELL))))
		if bkt is Array:
			for bi in (bkt as Array):
				var gb: CFBuilding = w.buildings[int(bi)]
				if (gb.rect as Rect2).grow(-4.0).has_point(v.pos):
					if gb.state == CF.BuildingState.GROUND_CLEARED:
						f = minf(f, 0.42)
					elif gb.state == CF.BuildingState.RUINED:
						f = minf(f, 0.48)
				for br in gb.breaches:
					if (br["pos"] as Vector2).distance_to(v.pos) <= 32.0:
						f = minf(f, 0.62)
		var tbkt: Variant = w._cover_near_grid.get(w._spot_cell(v.pos))
		if tbkt is Array:
			for c in (tbkt as Array):
				if bool(c["crushed"]) or String(c["kind"]) != "rubble":
					continue
				if CFGeo.rect_circle_overlap((c["rect"] as Rect2).grow(4.0), v.pos, 20.0):
					f = minf(f, 0.56)
	else:
		for b in w.buildings:
			if (b.rect as Rect2).grow(-4.0).has_point(v.pos):
				if b.state == CF.BuildingState.GROUND_CLEARED:
					f = minf(f, 0.42)
				elif b.state == CF.BuildingState.RUINED:
					f = minf(f, 0.48)
			for br in b.breaches:
				if (br["pos"] as Vector2).distance_to(v.pos) <= 32.0:
					f = minf(f, 0.62)
		for c in w.covers:
			if bool(c["crushed"]):
				continue
			if String(c["kind"]) == "rubble" and CFGeo.rect_circle_overlap((c["rect"] as Rect2).grow(4.0), v.pos, 20.0):
				f = minf(f, 0.56)
	# Known enemy minefields slow vehicles that drive close to them.
	for m in w.mines:
		if int(m["team"]) == v.team or not w.mine_visible_to(m, v.team):
			continue
		var mp: Vector2 = m["pos"]
		if mp.distance_to(v.pos) <= CFMines.MINE_SLOW_RADIUS:
			f = minf(f, CFMines.MINE_SLOW_FACTOR)
		elif v.has_move_target and v.path_index < v.path.size() and mp.distance_to(v.path[v.path_index]) <= CFMines.MINE_SLOW_RADIUS:
			f = minf(f, CFMines.MINE_SLOW_FACTOR)
	if not w.road_rects.is_empty() and w._on_road(v.pos):
		f *= CFMapKit.ROAD_VEHICLE_MULT
	if not w.hills.is_empty():
		for hv in w.hills:
			var hd: Dictionary = hv as Dictionary
			if (hd["rect"] as Rect2).has_point(v.pos):
				f = minf(f, float(hd.get("vehicle_slow", 1.0)))
	if not w.ford_rects.is_empty():
		for fr in w.ford_rects:
			if (fr as Rect2).has_point(v.pos):
				f = minf(f, 0.40)
	return f

## The tank pushes through a wall: slow, then breaches the wall part at its nose.
static func _tank_ram_building(w: SimWorld, v: CFVehicle, dt: float) -> void:
	var dir: Vector2 = Vector2.from_angle(v.hull_facing)
	var probe: Vector2 = v.pos + dir * 20.0
	var hit_b: CFBuilding = null
	var hit_part: Dictionary = {}
	var best_d: float = 1.0e9
	var ram_candidates: Array = []
	if w.battle_size >= CF.SIZE_GRAND and not w._occ_grid.is_empty():
		var rbkt: Variant = w._occ_grid.get(Vector2i(int(floor(probe.x / w.OCC_CELL)), int(floor(probe.y / w.OCC_CELL))))
		if rbkt is Array:
			for bi in (rbkt as Array):
				ram_candidates.append(w.buildings[int(bi)])
	else:
		ram_candidates = w.buildings
	for b in ram_candidates:
		if b.state >= CF.BuildingState.RUINED or b.ground_cleared:
			continue
		if not (b.rect as Rect2).grow(18.0).has_point(probe):
			continue
		for p in b.tank_wall_blockers():
			var pr: Rect2 = p["rect"]
			if not CFGeo.rect_circle_overlap(pr.grow(3.0), probe, 19.0):
				continue
			var d: float = CFGeo.dist_to_rect(probe, pr)
			if d < best_d:
				best_d = d
				hit_b = b
				hit_part = p
	if hit_b == null or hit_part.is_empty():
		v.ram_timer = 0.0
		v.ram_part_id = -1
		return
	var pid: int = int(hit_part["id"])
	if v.ram_part_id != pid:
		v.ram_part_id = pid
		v.ram_timer = 0.0
		v.speed = minf(v.speed, v.max_speed * 0.38)
	v.ram_timer += dt
	if v.ram_timer < 0.32:
		return
	# Ram complete: breach the wall part at the nose and push rubble out.
	var old_state: int = hit_b.state
	var br: Dictionary = hit_b._breach_wall_part(hit_part, probe)
	hit_b.integrity = maxf(6.0, hit_b.integrity - 6.0)
	# Local damage to nearby parts.
	for p in hit_b.parts:
		if String(p["kind"]) == "window" and not bool(p["broken"]) and CFGeo.dist_to_rect(probe, p["rect"]) <= 30.0:
			p["broken"] = true
			p["breached"] = true
			p["hp"] = 0.0
			hit_b.broken_windows += 1
	hit_b._recompute_state()
	if not br.is_empty():
		w._add_rubble_for_breach(hit_b, br, hit_b.state)
		w._emit_event({"type": "breach", "pos": br["pos"], "building": w._building_index(hit_b), "ram": true, "inner": not bool(hit_part["outer"])})
	for i in range(8):
		w._add_effect({"type": "dust", "pos": probe + Vector2(w.rng.randf_range(-26.0, 26.0), w.rng.randf_range(-20.0, 20.0)), "vel": Vector2(w.rng.randf_range(-8.0, 8.0), w.rng.randf_range(-20.0, -4.0)), "life": w.rng.randf_range(1.8, 3.2), "max_life": 3.2, "radius": w.rng.randf_range(12.0, 22.0), "seed": w._next_seed()})
	for i in range(6):
		var ang: float = w.rng.randf_range(0.0, TAU)
		w._add_effect({"type": "debris", "pos": probe, "vel": Vector2(cos(ang), sin(ang)) * w.rng.randf_range(30.0, 80.0), "life": w.rng.randf_range(0.4, 0.9), "max_life": 0.9, "radius": w.rng.randf_range(3.0, 5.0), "seed": w._next_seed()})
	v.speed *= 0.45
	v.crushing_timer = maxf(v.crushing_timer, 1.0)
	v.last_rammed_part = pid
	v.ram_timer = 0.0
	v.ram_part_id = -1
	if hit_b.state != old_state:
		w._on_state_changed(hit_b, old_state, probe)
	else:
		w._rebuild_nav(hit_b.rect.grow(50.0), false)
		w._invalidate_los()
	w._emit_event({"type": "crush", "pos": probe})

static func _try_crush_cover(w: SimWorld, v: CFVehicle, probe: Vector2, c: Dictionary) -> bool:
	if bool(c["crushed"]) or not bool(c["tank_crush"]):
		return false
	if not bool(c["blocks_move"]):
		return false
	if not CFGeo.rect_circle_overlap((c["rect"] as Rect2).grow(4.0), probe, 20.0):
		return false
	c["crushed"] = true
	w._cover_rev += 1
	var cid: int = int(c["id"])
	for sp in w.cover_spots:
		if bool(sp.get("interior", false)):
			continue
		if int(sp["cover_id"]) == cid:
			var occ: int = int(sp["occupant"])
			if occ >= 0:
				var os: CFSoldier = w.soldiers[occ]
				if os.assigned_spot == int(sp["id"]):
					os.assigned_spot = -1
			sp["occupant"] = -1
	var r: Rect2 = c["rect"]
	var center: Vector2 = r.position + r.size * 0.5
	v.crushing_timer = 1.0
	v.speed *= 0.70
	w._add_decal({"type": "crushed", "pos": center, "life": 999.0, "kind": String(c["kind"])})
	for i in range(4):
		w._add_effect({"type": "debris", "pos": center + Vector2(w.rng.randf_range(-12.0, 12.0), w.rng.randf_range(-10.0, 10.0)), "vel": Vector2(w.rng.randf_range(-20.0, 20.0), w.rng.randf_range(-40.0, -10.0)), "life": 0.6, "max_life": 0.6, "radius": 4.0, "seed": w._next_seed()})
	w._emit_event({"type": "crush", "pos": center})
	return true

static func _crush_covers_under_tank(w: SimWorld, v: CFVehicle) -> void:
	if v.speed < 8.0:
		return
	var dir: Vector2 = Vector2.from_angle(v.hull_facing)
	var probe: Vector2 = v.pos + dir * 12.0
	var changed: bool = false
	var reg: Rect2 = Rect2()
	if w.battle_size >= CF.SIZE_GRAND:
		CFWorldWounds._ensure_move_cache(w)
		var pc: Vector2i = w._spot_cell(probe)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var bkt: Variant = w._move_cover_grid.get(Vector2i(pc.x + dx, pc.y + dy))
				if not (bkt is Array):
					continue
				for c in (bkt as Array):
					if CFWorldWounds._try_crush_cover(w, v, probe, c):
						changed = true
						var cr: Rect2 = (c["rect"] as Rect2).grow(30.0)
						reg = cr if not reg.has_area() else reg.merge(cr)
	else:
		for c in w.covers:
			if CFWorldWounds._try_crush_cover(w, v, probe, c):
				changed = true
	if changed:
		w.cover_serial += 1
		w._rebuild_nav(reg, false)
