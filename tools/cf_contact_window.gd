extends SceneTree
## Tick cost at 384 a side, measured two ways in one run: the clock window
## (240 ticks after 6 warmup, the number used so far) and the contact window
## (240 ticks after first contact, opposite pair within 400 px).
## Run: godot --headless --path . -s res://tools/cf_contact_window.gd -- [size] [ticks]

const RANGE_SQ: float = 400.0 * 400.0
const FRAME_30: float = 1000.0 / 30.0

func _line(label: String, vals: Array) -> void:
	if vals.is_empty():
		print("--- %s: no ticks" % label)
		return
	var srt: Array = vals.duplicate()
	srt.sort()
	var mean: float = 0.0
	var over: int = 0
	for v in vals:
		mean += float(v)
		if float(v) > FRAME_30:
			over += 1
	mean /= float(vals.size())
	print("--- %s %d ticks: mean %.2f  median %.2f  worst %.2f ms  over 16.7 ms: %d" % [label, vals.size(), mean, float(srt[srt.size() / 2]), float(srt[srt.size() - 1]), over])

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
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	for i in range(6):
		w.step()
	var clock: Array = []
	var contact: Array = []
	var first_contact_tick: int = -1
	SimWorld.step_prof_on = true
	var max_ticks: int = ticks + int(60.0 / w.step_dt)
	for i in range(max_ticks):
		var t0: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		if i < ticks:
			clock.append(ms)
		if first_contact_tick < 0 and _contact(w):
			first_contact_tick = i
		if first_contact_tick >= 0 and i > first_contact_tick and contact.size() < ticks:
			contact.append(ms)
		if contact.size() >= ticks:
			break
	SimWorld.step_prof_on = false
	print("=== contact window, size %d, %d men, seed 7711, district, both AI ===" % [size, w.soldiers.size()])
	print("--- first contact at %.2f s (tick %d)" % [w.time, first_contact_tick])
	_line("contact window", contact)
	_line("clock window", clock)
	quit()
