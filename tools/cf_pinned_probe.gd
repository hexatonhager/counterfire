extends SceneTree
# Read only probe: how the HUD word PINNED behaves in a real battle, and what
# the men under it actually do. Both sides on AI. No code change.
func _run(size: int, ticks: int, label: String) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	var prev_status: Dictionary = {}
	var avg_s_max: Dictionary = {}
	var avg_m_min: Dictionary = {}
	var sup55: Dictionary = {}
	var mor22: Dictionary = {}
	var pinned_ticks: Dictionary = {}
	var flips: Dictionary = {}
	var pinned_moving: Dictionary = {}
	var pinned_pressing: Dictionary = {}
	var seen_ticks: Dictionary = {}
	var prev_pos: Dictionary = {}
	for s in w.soldiers:
		prev_pos[s.id] = s.pos
	var tick_n: int = 0
	for t in range(ticks):
		w.step()
		if w.result != "":
			break
		tick_n += 1
		for uid in range(w.units.size()):
			var unit: Dictionary = w.units[uid]
			if String(unit["kind"]) != "infantry":
				continue
			if (unit["member_ids"] as Array).is_empty():
				continue
			seen_ticks[uid] = int(seen_ticks.get(uid, 0)) + 1
			var st: String = w.unit_status_text(uid)
			if prev_status.has(uid) and String(prev_status[uid]) != st:
				flips[uid] = int(flips.get(uid, 0)) + 1
			prev_status[uid] = st
			avg_s_max[uid] = maxf(float(avg_s_max.get(uid, 0.0)), w.unit_suppress_avg(uid))
			if w.unit_effective_count(uid) > 0:
				avg_m_min[uid] = minf(float(avg_m_min.get(uid, 999.0)), w.unit_morale_avg(uid))
				if w.unit_morale_avg(uid) <= 22.0:
					mor22[uid] = int(mor22.get(uid, 0)) + 1
			if w.unit_suppress_avg(uid) >= 55.0:
				sup55[uid] = int(sup55.get(uid, 0)) + 1
			if st != "PINNED":
				continue
			pinned_ticks[uid] = int(pinned_ticks.get(uid, 0)) + 1
			var any_move: bool = false
			var any_press: bool = false
			for mid in unit["member_ids"]:
				var s: CFSoldier = w.soldiers[mid]
				if not s.is_effective():
					continue
				if s.has_move_target and s.pos.distance_to(prev_pos[mid]) > 0.001:
					any_move = true
				if s.is_pressing_on():
					any_press = true
			if any_move:
				pinned_moving[uid] = int(pinned_moving.get(uid, 0)) + 1
			if any_press:
				pinned_pressing[uid] = int(pinned_pressing.get(uid, 0)) + 1
		for s in w.soldiers:
			prev_pos[s.id] = s.pos
	var tot: int = 0
	var pin: int = 0
	var pin_moving: int = 0
	var pin_press: int = 0
	var flip_n: int = 0
	var squads: int = 0
	var pinned_squads: int = 0
	var longest: Dictionary = {}
	for uid in seen_ticks.keys():
		var se: int = int(seen_ticks[uid])
		tot += se
		squads += 1
		var p: int = int(pinned_ticks.get(uid, 0))
		pin += p
		pin_moving += int(pinned_moving.get(uid, 0))
		pin_press += int(pinned_pressing.get(uid, 0))
		flip_n += int(flips.get(uid, 0))
		if p > 0:
			pinned_squads += 1
	print("%s size %d seed 7711 district, both AI, %d ticks, first contact tick %.0f, result %s" % [label, size, tick_n, w.first_contact_time * 60.0, w.result])
	print("  squads %d, squad-ticks %d, PINNED squad-ticks %d (%.1f percent), squads that read PINNED at least once %d" % [squads, tot, pin, 100.0 * float(pin) / float(maxi(1, tot)), pinned_squads])
	print("  status word changes over the battle %d, so %.2f per squad per 1000 ticks" % [flip_n, 1000.0 * float(flip_n) / float(maxi(1, tot))])
	print("  of the PINNED squad-ticks, men still had a move target and moved %d (%.1f percent), men on a player order %d" % [pin_moving, 100.0 * float(pin_moving) / float(maxi(1, pin)), pin_press])
	var s55: int = 0
	var m22: int = 0
	var best_s: float = 0.0
	var worst_m: float = 999.0
	for uid in avg_s_max.keys():
		s55 += int(sup55.get(uid, 0))
		m22 += int(mor22.get(uid, 0))
		best_s = maxf(best_s, float(avg_s_max.get(uid, 0.0)))
		worst_m = minf(worst_m, float(avg_m_min.get(uid, 999.0)))
	print("  squad-ticks with mean suppress 55 or more %d, with mean morale 22 or less %d; highest mean suppress %.1f, lowest mean morale %.1f" % [s55, m22, best_s, worst_m])

# Player move order under held suppression: does the word PINNED show, and do
# the men advance under it?
func _pressed(size: int, ticks: int, label: String) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	var guard: int = 0
	while w.first_contact_time < 0.0 and guard < 1200:
		w.step()
		guard += 1
	for i in range(30):
		w.step()
	var uid: int = int(CFWorldScenario.player_squad_ids(w)[0])
	var start: Vector2 = w.unit_center_pos(uid)
	var foes: Array[int] = CFWorldScenario.team_squad_ids(w, 1 - w.player_side)
	var dest: Vector2 = start + (w.unit_center_pos(int(foes[0])) - start).normalized() * 55.0
	var prev: Dictionary = {}
	for mid in w.units[uid]["member_ids"]:
		prev[mid] = (w.soldiers[mid] as CFSoldier).pos
	w.issue_move_order(uid, dest, 0.0, 1.0, true)
	var pin: int = 0
	var pin_move: int = 0
	var moved_pin: float = 0.0
	var moved_all: float = 0.0
	var press_orders: int = 0
	for t in range(ticks):
		for mid in w.units[uid]["member_ids"]:
			var s0: CFSoldier = w.soldiers[mid]
			if s0.is_effective():
				w.apply_suppression(s0, 2.0)
		w.step()
		for mid in w.units[uid]["member_ids"]:
			var s: CFSoldier = w.soldiers[mid]
			var d: float = s.pos.distance_to(prev[mid])
			prev[mid] = s.pos
			moved_all += d
		if w.unit_status_text(uid) == "PINNED":
			pin += 1
			for mid in w.units[uid]["member_ids"]:
				var s2: CFSoldier = w.soldiers[mid]
				if s2.is_effective() and s2.has_move_target:
					pin_move += 1
	print("%s size %d, player move order with suppression held at 60 for %d ticks" % [label, size, ticks])
	print("  word PINNED on %d of %d ticks, man-ticks under the word with a move target %d, squad covered %.1f m of the 55 m, mean ground speed %.1f m/s, status now %s" % [pin, ticks, pin_move, w.unit_center_pos(uid).distance_to(start), moved_all * 60.0 / float(maxi(1, ticks * 6)), w.unit_status_text(uid)])

func _init() -> void:
	_run(CF.SIZE_SKIRMISH, 900, "skirmish")
	_run(CF.SIZE_GRAND, 600, "grand")
	_pressed(CF.SIZE_SKIRMISH, 240, "pressed")
	quit()
