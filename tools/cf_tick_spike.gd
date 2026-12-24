extends SceneTree
## Per-tick spike analysis at one size a side. Records every phase of every
## SimWorld.step() and reports the ticks that go over a frame, which phase
## carries the excess on those ticks, and whether the slow ticks land on the
## periodic passes. Measurement only.
## Run: godot --headless --path . -s res://tools/cf_tick_spike.gd -- [size] [ticks]

const FRAME_30: float = 1000.0 / 30.0
const FRAME_60: float = 1000.0 / 60.0

# The periodic work in SimWorld.step(), as tick steps, at the army size.
const PERIODS: Dictionary = {"spotting": 12, "status_4hz": 30, "cover_stance": 3}

func _sorted(vals: Array) -> Array:
	var a: Array = vals.duplicate()
	a.sort()
	return a

func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var i: int = int(round(p * float(a.size() - 1)))
	return float(a[clampi(i, 0, a.size() - 1)])

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var size: int = int(args[0]) if args.size() > 0 else CF.SIZE_ARMY
	var ticks: int = int(args[1]) if args.size() > 1 else 240
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	for i in range(6):
		w.step()
	SimWorld.step_prof = {}
	SimWorld.step_prof_on = true
	var totals: Array = []
	var recs: Array = []   # per tick: {tick, ms, phases: Dictionary}
	for i in range(ticks):
		SimWorld.step_prof = {}
		SimWorld._sp_t0 = Time.get_ticks_usec()
		var t0: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		var phases: Dictionary = {}
		for k in SimWorld.step_prof.keys():
			phases[String(k)] = float(int(SimWorld.step_prof[k][0])) / 1000.0
		totals.append(ms)
		recs.append({"tick": SimWorld.step_prof_tick, "ms": ms, "ph": phases})
	SimWorld.step_prof_on = false
	var srt: Array = _sorted(totals)
	var mean: float = 0.0
	for v in totals:
		mean += float(v)
	mean /= float(totals.size())
	var median: float = _pct(srt, 0.5)
	var over30: int = 0
	var over60: int = 0
	var over2x: int = 0
	for v in totals:
		if float(v) > FRAME_30:
			over30 += 1
		if float(v) > FRAME_60:
			over60 += 1
		if float(v) > 2.0 * median:
			over2x += 1
	print("=== tick spike, size %d, %d men, %d ticks after 6 warmup ===" % [size, w.soldiers.size(), ticks])
	print("--- mean %.2f  median %.2f  p90 %.2f  p95 %.2f  p99 %.2f  worst %.2f ms" % [mean, median, _pct(srt, 0.90), _pct(srt, 0.95), _pct(srt, 0.99), float(srt[srt.size() - 1])])
	print("--- over 33.3 ms: %d of %d   over 16.7 ms: %d   over 2x median: %d" % [over30, ticks, over60, over2x])

	# Phase names, in the order they appear in a step.
	var names: Array = []
	for r in recs:
		for k in (r["ph"] as Dictionary).keys():
			if not names.has(String(k)):
				names.append(String(k))

	# Slow ticks: the worst quarter, but at least the ones over the 60 fps line.
	var ranked: Array = recs.duplicate()
	ranked.sort_custom(func(a, b): return float(a["ms"]) > float(b["ms"]))
	var slow_n: int = maxi(over60, int(ceil(float(ticks) * 0.1)))
	var slow: Array = ranked.slice(0, slow_n)
	var fast: Array = ranked.slice(ranked.size() - slow_n, ranked.size())
	var slow_mean: float = 0.0
	for r in slow:
		slow_mean += float(r["ms"])
	slow_mean /= float(slow.size())
	print("")
	print("--- worst %d ticks (%d over 16.7 ms): mean %.2f ms, against %.2f ms for the fast %d ---" % [slow.size(), over60, slow_mean, (func() -> float:
		var m: float = 0.0
		for r in fast:
			m += float(r["ms"])
		return m / float(fast.size())).call(), fast.size()])
	print("--- per tick, worst first: total, then its three largest phases")
	for i in range(mini(12, slow.size())):
		var r: Dictionary = slow[i]
		var ph: Array = []
		for k in names:
			ph.append([float(r["ph"].get(k, 0.0)), String(k)])
		ph.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
		var parts: PackedStringArray = []
		for j in range(mini(3, ph.size())):
			parts.append("%s %.2f" % [String(ph[j][1]), float(ph[j][0])])
		print("  tick %4d  %.2f ms   %s" % [int(r["tick"]), float(r["ms"]), " | ".join(parts)])

	print("")
	print("--- excess on the slow ticks, by phase (ms a tick, slow mean minus fast mean) ---")
	var rows: Array = []
	for k in names:
		var sm: float = 0.0
		for r in slow:
			sm += float(r["ph"].get(k, 0.0))
		sm /= float(slow.size())
		var fm: float = 0.0
		for r in fast:
			fm += float(r["ph"].get(k, 0.0))
		fm /= float(fast.size())
		var all: float = 0.0
		for r in recs:
			all += float(r["ph"].get(k, 0.0))
		rows.append([sm - fm, String(k), sm, fm, all / float(recs.size())])
	rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	var excess_total: float = 0.0
	for r in rows:
		excess_total += maxf(0.0, float(r[0]))
	for r in rows:
		var share: float = 100.0 * maxf(0.0, float(r[0])) / excess_total if excess_total > 0.0 else 0.0
		print("  %-20s slow %.2f  fast %.2f  excess %+.2f ms  %.0f%% of the excess  (all-tick mean %.2f)" % [String(r[1]), float(r[2]), float(r[3]), float(r[0]), share, float(r[4])])

	print("")
	print("--- do the slow ticks land on the periodic passes? ---")
	for k in PERIODS.keys():
		var p: int = int(PERIODS[k])
		var hit: int = 0
		for r in slow:
			if int(r["tick"]) % p == 0:
				hit += 1
		var base: float = float(ticks) / float(p)
		print("  %-14s every %2d ticks: %d of the %d slow ticks land on it (chance alone %.1f of %d)" % [String(k), p, hit, slow.size(), base * float(slow.size()) / float(ticks), slow.size()])
	# Which phase is largest, tick by tick, over the whole run.
	var blamed: Dictionary = {}
	for r in recs:
		var best: String = ""
		var bv: float = -1.0
		for k in names:
			var v: float = float(r["ph"].get(k, 0.0))
			if v > bv:
				bv = v
				best = String(k)
		blamed[best] = int(blamed.get(best, 0)) + 1
	var bl: Array = []
	for k in blamed.keys():
		bl.append([int(blamed[k]), String(k)])
	bl.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	var bl_str: PackedStringArray = []
	for b in bl:
		bl_str.append("%s %d" % [String(b[1]), int(b[0])])
	# AI sub-profile, if the sim kept one.
	var subs: Array = []
	for k in SimWorld.ai_sub.keys():
		var r: Array = SimWorld.ai_sub[k]
		subs.append([int(r[0]), String(k), int(r[1])])
	subs.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for r in subs:
		print("  ai sub %-30s total %.2f ms  worst %.2f ms" % [String(r[1]), float(r[0]) / 1000.0, float(r[2]) / 1000.0])
	print("--- largest phase of the tick, counted over all %d ticks: %s" % [ticks, ", ".join(bl_str)])
	quit()
