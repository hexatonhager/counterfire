extends SceneTree
# Read only probe: how many squads the pinned state holds in a pinned battle.
func _init() -> void:
	var seed_value: int = 7711
	if OS.get_environment("CF_PIN_SEED") != "":
		seed_value = int(OS.get_environment("CF_PIN_SEED"))
	var ticks: int = 1800
	if OS.get_environment("CF_PIN_TICKS") != "":
		ticks = int(OS.get_environment("CF_PIN_TICKS"))
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	w.us_ai_enabled = true
	var pinned_squads: Array = [0, 0]
	var pinned_ticks: Array = [0, 0]
	var first_pin: Array = [-1.0, -1.0]
	var pinned_moving: int = 0
	var seen: Dictionary = {}
	var prev_pos: Dictionary = {}
	for s in w.soldiers:
		prev_pos[s.id] = s.pos
	var n: int = 0
	for t in range(ticks):
		w.step()
		if w.result != "":
			break
		n += 1
		for uid in range(w.units.size()):
			var unit: Dictionary = w.units[uid]
			if String(unit["kind"]) != "infantry" or not bool(unit.get("pinned", false)):
				continue
			var team: int = int(unit["team"])
			pinned_ticks[team] += 1
			if not seen.has(uid):
				seen[uid] = true
				pinned_squads[team] += 1
				if first_pin[team] < 0.0:
					first_pin[team] = w.time
			for mid in unit["member_ids"]:
				var s: CFSoldier = w.soldiers[mid]
				if s.is_effective() and s.has_move_target and s.pos.distance_to(prev_pos[mid]) > 0.001:
					pinned_moving += 1
					break
		for s in w.soldiers:
			prev_pos[s.id] = s.pos
	print("seed %d, district grand, both AI, %d ticks, result %s" % [seed_value, n, w.result])
	print("  US squads pinned %d, squad-ticks %d, first pin at %.2f s" % [pinned_squads[0], pinned_ticks[0], first_pin[0]])
	print("  INS squads pinned %d, squad-ticks %d, first pin at %.2f s" % [pinned_squads[1], pinned_ticks[1], first_pin[1]])
	print("  pinned squad-ticks with a man still advancing %d" % [pinned_moving])
	quit()
