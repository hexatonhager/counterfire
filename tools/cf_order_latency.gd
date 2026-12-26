extends SceneTree
## Measure what a player squad order costs mid fight: how long the order call
## itself takes, how many ticks pass before every man of the squad has a route,
## and what the tick that serves them costs. Measurement only, no change to the
## battle.
## Run: godot --headless --path . -s res://tools/cf_order_latency.gd

const SEED: int = 7711

func _world(size: int) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(SEED, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	# The player side is the player here, so the AI does not re-order his squads.
	w.us_ai_enabled = false
	return w

func _effective(w: SimWorld, uid: int) -> int:
	var n: int = 0
	for mid in w.units[uid]["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if s.is_effective():
			n += 1
	return n

func _routed(w: SimWorld, uid: int, dest: Vector2) -> int:
	var n: int = 0
	for mid in w.units[uid]["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if not s.is_effective():
			continue
		if s.path.size() > 0 and s.path[s.path.size() - 1].distance_to(dest) <= 3.0:
			n += 1
	return n

## Step to contact time so the order lands mid fight, then order the given squads
## out of cover and time how the squad answers it.
func _one(size: int, label: String, squads: int, move: float) -> void:
	var w: SimWorld = _world(size)
	var guard: int = 0
	while w.first_contact_time < 0.0 and guard < 1200:
		w.step()
		guard += 1
	# A little past contact, so men are in cover and trading fire.
	for i in range(30):
		w.step()
	var ids: Array = CFWorldScenario.player_squad_ids(w)
	var picks: Array = []
	for uid in ids:
		if _effective(w, int(uid)) >= 4 and picks.size() < squads:
			picks.append(int(uid))
	var dests: Array = []
	var starts: Array = []
	var foes: Array[int] = CFWorldScenario.team_squad_ids(w, 1 - w.player_side)
	for uid in picks:
		var c: Vector2 = w.unit_center_pos(int(uid))
		starts.append(c)
		var foe: Vector2 = w.unit_center_pos(int(foes[0])) if not foes.is_empty() else c + Vector2(1.0, 0.0)
		dests.append(c + (foe - c).normalized() * float(move))
	var t_order: int = Time.get_ticks_usec()
	for i in range(picks.size()):
		w.issue_move_order(int(picks[i]), dests[i], 0.0, 1.0)
	var order_ms: float = float(Time.get_ticks_usec() - t_order) / 1000.0
	var reacted: Array = []
	var arrived: Array = []
	reacted.resize(picks.size())
	arrived.resize(picks.size())
	for i in range(picks.size()):
		reacted[i] = -1
		arrived[i] = -1
	var worst_step_ms: float = 0.0
	var over: int = 0
	var frame_ms: float = w.step_dt * 1000.0
	for t in range(300):
		var t1: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t1) / 1000.0
		if ms > worst_step_ms:
			worst_step_ms = ms
		if ms > frame_ms:
			over += 1
		var done_n: int = 0
		for i in range(picks.size()):
			var c: Vector2 = w.unit_center_pos(int(picks[i]))
			if reacted[i] < 0 and c.distance_to(starts[i]) >= 1.5:
				reacted[i] = t + 1
			if arrived[i] < 0 and c.distance_to(dests[i]) <= 8.0:
				arrived[i] = t + 1
			if arrived[i] >= 0:
				done_n += 1
		if done_n == picks.size():
			break
	var r_txt: Array = []
	var a_txt: Array = []
	for i in range(picks.size()):
		r_txt.append(str(reacted[i]) if int(reacted[i]) > 0 else "none")
		a_txt.append(str(arrived[i]) if int(arrived[i]) > 0 else "none")
	print("--- %s, size %d: %d squads, %d men ordered %.0f m toward the enemy ---" % [label, size, picks.size(), _men(w, picks), move])
	print("--- the order call took %.2f ms of wall time for all %d squads ---" % [order_ms, picks.size()])
	print("--- ticks to react (1.5 m moved): %s, ticks to arrive (8 m of the point): %s, one tick is %.1f ms of battle time ---" % [", ".join(r_txt), ", ".join(a_txt), frame_ms])
	print("--- worst step in that window %.2f ms, steps over the frame %d of 300 ---" % [worst_step_ms, over])

func _men(w: SimWorld, picks: Array) -> int:
	var n: int = 0
	for uid in picks:
		n += _effective(w, int(uid))
	return n

func _initialize() -> void:
	print("=== CF order latency, seed %d, district firefight, both sides AI ===" % SEED)
	_one(CF.SIZE_SKIRMISH, "skirmish", 1, 30.0)
	_one(CF.SIZE_GRAND, "grand", 1, 30.0)
	_one(CF.SIZE_GRAND, "grand", 4, 30.0)
	_one(CF.SIZE_ARMY, "field army 32x12", 1, 30.0)
	_one(CF.SIZE_ARMY, "field army 32x12", 4, 30.0)
	print("=== END ===")
	quit()
