extends SceneTree
## Statement profile of the tank optics pass (spot_tanks) in a real fight.
##
## The pass is profiled from first contact to the last tick, so the numbers are
## the fight and not the opening march. Every statement the pass spends time in
## is timed, and the same statements inside the line of sight test are timed
## too, because the sight answer is asked from nowhere else in this window.
##
## Timing costs time: about four clock reads per man examined, which is a few
## per cent of the pass. Shares are the point, not absolute totals.
##
## Run: godot --headless --path . -s res://tools/cf_spot_prof.gd
## Env CF_ONLY=map:seed for one seed, CF_TICKS (default 1800).

const TICKS_DEFAULT: int = 1800

const ROWS: Array = [
	["tank_setup", "per tank: reach and position setup"],
	["squad_cull", "per squad: team check and centre distance cull"],
	["man_dist", "per man: distance check"],
	["can_spot", "per man: the can-spot call, conceal and sight together"],
	["tank_los", "inside can-spot: the line of sight answer"],
	["hit_book", "per hit: spot timer, last seen, contact note"],
	["los_smoke", "sight: smoke clouds"],
	["los_floor", "sight: floor level check"],
	["los_fires", "sight: building fires"],
	["los_idx", "sight: block index check"],
	["los_cand", "sight: block candidate walk"],
	["los_rects", "sight: blocker rect tests"],
	["los_veh", "sight: vehicle blockers"],
	["drones", "whole block: drones spotting"],
	["vehcrew", "whole block: vehicle crews spotting other vehicles"],
	["mines", "whole block: mine detection"],
	["obs_setup", "per observer: stance, facing and reach setup"],
	["obs_cull", "per observer per squad: team check and centre cull"],
	["obs_man_dist", "per observer per man: distance check"],
	["obs_can_spot", "per observer per man in reach: the can-spot call"],
]

const COUNTS: Array = [
	["n_tanks", "tanks looked at"],
	["n_squads", "squad culls"],
	["n_men", "men distance-checked"],
	["n_spot_calls", "men inside reach, can-spot called"],
	["n_hits", "men spotted"],
	["n_los", "sight answers asked"],
	["los_n", "sight answers timed"],
	["los_ncand", "blocker candidates walked"],
	["n_dromes", "drones after contact"],
	["n_crew_tanks", "tanks in the crew loop"],
	["n_obs", "observers"],
	["n_obs_squads", "squad culls by observers"],
	["n_obs_men", "men distance-checked by observers"],
	["n_obs_spot_calls", "can-spot calls by observers"],
]


func _run(map_id: String, seed_value: int) -> void:
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else TICKS_DEFAULT
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	for i in range(6):
		w.step()
	var started: bool = false
	var post_ticks: int = 0
	var post_us: int = 0
	for i in range(ticks):
		if not started and w.first_contact_time >= 0.0:
			started = true
			SimWorld.step_prof = {}
			SimWorld.step_prof_on = true
			CFWorldSight.sp = {}
			CFWorldSight.sp_on = true
		var t0: int = Time.get_ticks_usec()
		w.step()
		if started:
			post_ticks += 1
			post_us += Time.get_ticks_usec() - t0
	CFWorldSight.sp_on = false
	var pass_us: int = 0
	if SimWorld.step_prof.has("spot_tanks"):
		pass_us = int((SimWorld.step_prof["spot_tanks"] as Array)[0])
	var sp: Dictionary = CFWorldSight.sp
	print("%s seed %d: %d ticks after contact, mean %.2f ms a tick" % [map_id, seed_value, post_ticks, float(post_us) / 1000.0 / float(maxi(1, post_ticks))])
	print("    spot_tanks in that window: %.2f ms a tick, %.2f s in all" % [float(pass_us) / 1000.0 / float(maxi(1, post_ticks)), float(pass_us) / 1000000.0])
	print("    statements, largest first (ms in the window, share of spot_tanks, ms a tick):")
	var rows: Array = []
	for r in ROWS:
		var k: String = r[0]
		var us: int = int(sp.get(k, 0))
		if us <= 0:
			continue
		rows.append([us, k, String(r[1])])
	rows.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for r in rows:
		var us2: int = int(r[0])
		print("      %-12s %8.1f ms  %5.1f%%  %.2f ms a tick   %s" % [String(r[1]), float(us2) / 1000.0, 100.0 * float(us2) / float(maxi(1, pass_us)), float(us2) / 1000.0 / float(maxi(1, post_ticks)), String(r[2])])
	print("    passes in the window (sp_mark, ms a tick):")
	var prows: Array = []
	for k in SimWorld.step_prof.keys():
		var r: Array = SimWorld.step_prof[k]
		prows.append([int(r[0]), String(k)])
	prows.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for r in prows:
		print("      %-16s %7.2f ms a tick  %8.1f ms in all" % [String(r[1]), float(int(r[0])) / 1000.0 / float(maxi(1, post_ticks)), float(int(r[0])) / 1000.0])
	print("    counts:")
	for r in COUNTS:
		var k2: String = r[0]
		print("      %-12s %10d   %s" % [k2, int(sp.get(k2, 0)), String(r[1])])


func _initialize() -> void:
	var only: String = OS.get_environment("CF_ONLY")
	if only != "":
		var parts: PackedStringArray = only.split(":")
		_run(parts[0], int(parts[1]))
		quit()
		return
	for seed_value in [7711, 992, 4242]:
		_run(CFMaps.DISTRICT_ID, seed_value)
	quit()
