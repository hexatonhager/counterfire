extends SceneTree
## Tick cost, measured two ways in one run: the clock window (every tick from the
## start, after 6 warmup ticks) and the contact window (every tick after first
## contact, an opposite pair within 400 px).
## Every window counts ticks over both a 60 Hz frame (16.7 ms) and a 30 Hz frame
## (33.3 ms). Before this change the line said 16.7 ms and counted 33.3 ms.
## Run: godot --headless --path . -s res://tools/cf_contact_window.gd -- [size] [ticks] [map] [seed]

const RANGE_SQ: float = 400.0 * 400.0
const FRAME_60: float = 1000.0 / 60.0
const FRAME_30: float = 1000.0 / 30.0

func _line(label: String, vals: Array) -> void:
	if vals.is_empty():
		print("--- %s: no ticks" % label)
		return
	var srt: Array = vals.duplicate()
	srt.sort()
	var mean: float = 0.0
	var over60: int = 0
	var over30: int = 0
	for v in vals:
		mean += float(v)
		if float(v) > FRAME_60:
			over60 += 1
		if float(v) > FRAME_30:
			over30 += 1
	mean /= float(vals.size())
	print("--- %s %d ticks: mean %.2f  median %.2f  worst %.2f ms  over 16.7 ms: %d  over 33.3 ms: %d" % [label, vals.size(), mean, float(srt[srt.size() / 2]), float(srt[srt.size() - 1]), over60, over30])

func _contact(w: SimWorld) -> bool:
	var us: Array = []
	var ins: Array = []
	for s in w.soldiers:
		if s.alive:
			if s.team == CF.Team.US:
				us.append(s)
			else:
				ins.append(s)
	for u in us:
		for e in ins:
			if (u as CFSoldier).pos.distance_squared_to((e as CFSoldier).pos) <= RANGE_SQ:
				return true
	return false

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var size: int = int(args[0]) if args.size() > 0 else CF.SIZE_ARMY
	var ticks: int = int(args[1]) if args.size() > 1 else 240
	var map_id: String = String(args[2]) if args.size() > 2 else CFMaps.DISTRICT_ID
	var seed_v: int = int(args[3]) if args.size() > 3 else 7711
	# The force is the game's own default force, and the run prints what it spends
	# against the budget the picker shows for this map and size, so the figure is
	# a battle a player can start and not a force the budget could never pay for.
	var battle_map: String = CFMaps.battle_map_id(map_id, size)
	var budget: int = CFSquadBudget.battle_budget(battle_map, size, "firefight")
	var slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", size)
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var spend: int = CFSquadBudget.spend(slots, loadout)
	if spend > budget:
		loadout = CFSquadBudget.ai_choices(slots, budget, loadout)
		spend = CFSquadBudget.spend(slots, loadout)
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	for i in range(6):
		w.step()
	var clock: Array = []
	var contact: Array = []
	var phases: Array = []   # one Dictionary a tick, all measured ticks
	var first_contact_tick: int = -1
	SimWorld.step_prof_on = true
	var max_ticks: int = ticks + int(60.0 / w.step_dt)
	for i in range(max_ticks):
		SimWorld.step_prof = {}
		var t0: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		var ph: Dictionary = {}
		for k in SimWorld.step_prof.keys():
			ph[String(k)] = float(int(SimWorld.step_prof[k][0])) / 1000.0
		phases.append({"ms": ms, "ph": ph, "tick": SimWorld.step_prof_tick})
		if i < ticks:
			clock.append(ms)
		if first_contact_tick < 0 and _contact(w):
			first_contact_tick = i
		if first_contact_tick >= 0 and i > first_contact_tick and contact.size() < ticks:
			contact.append(ms)
		if contact.size() >= ticks:
			break
	SimWorld.step_prof_on = false
	var us_men: int = 0
	for s in w.soldiers:
		if s.team == CF.Team.US:
			us_men += 1
	print("=== contact window, size %d, map %s, force %d of %d points, %d slots, %d men on the field (%d US, %d INS), seed %d, both AI ===" % [size, battle_map, spend, budget, slots.size(), w.soldiers.size(), us_men, w.soldiers.size() - us_men, seed_v])
	print("--- first contact at %.2f s (tick %d)" % [w.time, first_contact_tick])
	_line("contact window", contact)
	_line("clock window", clock)
	# Where the time goes on the first contact tick and on the worst tick.
	var worst_i: int = -1
	var worst_ms: float = 0.0
	for i in range(phases.size()):
		if float(phases[i]["ms"]) > worst_ms:
			worst_ms = float(phases[i]["ms"])
			worst_i = i
	for pair in [["first contact tick", first_contact_tick], ["worst tick", worst_i]]:
		var i: int = int(pair[1])
		print("--- %s (tick %d): %.2f ms, by function" % [String(pair[0]), int(phases[i]["tick"]) if i >= 0 else -1, float(phases[i]["ms"]) if i >= 0 else 0.0])
		if i < 0:
			continue
		var rows: Array = []
		for k in (phases[i]["ph"] as Dictionary).keys():
			rows.append([float(phases[i]["ph"][k]), String(k)])
		rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
		for r in rows:
			if float(r[0]) >= 0.05:
				print("    %-28s %8.2f ms" % [String(r[1]), float(r[0])])
	quit()
