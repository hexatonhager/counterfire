extends SceneTree
# 1) Held suppression while a player order runs: ground speed and stance of the men.
# 2) Real battle, both sides on AI: does anything move at all.
func _held(size: int, ticks: int, label: String) -> void:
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
	var ticks_n: int = 0
	var moved: float = 0.0
	var prone: int = 0
	var crouch: int = 0
	var stand: int = 0
	for i in range(30):
		for mid in w.units[uid]["member_ids"]:
			var s0: CFSoldier = w.soldiers[mid]
			if s0.is_effective():
				w.apply_suppression(s0, 2.0)
	for t in range(ticks):
		for mid in w.units[uid]["member_ids"]:
			var s: CFSoldier = w.soldiers[mid]
			if s.is_effective():
				w.apply_suppression(s, 2.0)
		w.step()
		for mid in w.units[uid]["member_ids"]:
			var s: CFSoldier = w.soldiers[mid]
			var d: float = s.pos.distance_to(prev[mid]) if s.is_effective() and s.has_move_target else 0.0
			prev[mid] = s.pos
			if not s.is_effective() or not s.has_move_target:
				continue
			ticks_n += 1
			moved += d
			if s.stance == CF.Stance.PRONE:
				prone += 1
			elif s.stance == CF.Stance.CROUCH:
				crouch += 1
			else:
				stand += 1
	print("%s size %d, suppression held at 60 for the ordered squad: moving man-ticks %d, mean ground speed %.1f m/s, prone %d crouch %d stand %d, squad covers %.1f m of the 55 m" % [label, size, ticks_n, moved * 60.0 / float(maxi(1, ticks_n)), prone, crouch, stand, w.unit_center_pos(uid).distance_to(start)])
func _battle(size: int, ticks: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	var hot: int = 0
	var hot_move: float = 0.0
	var allm: int = 0
	var all_move: float = 0.0
	var prev: Dictionary = {}
	for s in w.soldiers:
		prev[s.id] = s.pos
	for t in range(ticks):
		w.step()
		for s in w.soldiers:
			var d: float = s.pos.distance_to(prev[s.id]) if s.is_effective() and s.has_move_target else 0.0
			prev[s.id] = s.pos
			if not s.is_effective() or not s.has_move_target:
				continue
			allm += 1
			all_move += d
			if s.suppress >= 50.0:
				hot += 1
				hot_move += d
	print("battle size %d %d ticks both sides AI: moving man-ticks %d mean %.1f m/s, of them at suppress 50+ %d mean %.1f m/s" % [size, ticks, allm, all_move * 60.0 / float(maxi(1, allm)), hot, hot_move * 60.0 / float(maxi(1, hot))])
func _initialize() -> void:
	_held(CF.SIZE_SKIRMISH, 240, "held")
	_held(CF.SIZE_GRAND, 300, "held")
	_battle(CF.SIZE_SKIRMISH, 900)
	_battle(CF.SIZE_GRAND, 600)
	quit()
