extends SceneTree
## The release gate for a sim change: one pinned fight, three seeds, 1800 ticks.
##
## Why two gates exist. The 240 tick fingerprint the room used to quote
## (1970577625) is taken before first contact, so it proves the spawn layout and
## nothing about a fight. A sim change has to be proved on the fight itself,
## which is why these numbers are pinned at 1800 ticks: kills on both sides, the
## position fingerprint and the first contact time, together.
##
## Base pinned on cf-next 71fb79a (district, firefight, 32 squads x 12 men):
##   7711: us down 51, ins down 165, fingerprint 1438840883
##    992: us down 113, ins down 154, fingerprint 51919902
##   4242: us down 92, ins down 160, fingerprint 287192861
##
## Re-pinned on the route spread (freebuff/cf-perf-spikes 8db8b8d), which was a
## reviewed trade, not drift. At the field army size an AI squad order now runs
## on a later tick, so the men are given their path one tick later and the fight
## shifts. Buffy took it at room 2401: contact 28.80 to 28.40 s, and the counts
## below. Re-pin again only on another reviewed trade, never to make a red gate
## green.
##   7711: us down 135, ins down 150, fingerprint 15077143, contact 28.40 s
##    992: us down 108, ins down 123, fingerprint 1689615366
##   4242: us down 79, ins down 146, fingerprint 863671873
##
## Run: godot --headless --path . -s res://tests/run_cf_battle_pin_tests.gd
## Env CF_PIN_SEED=<seed> runs one seed only, so the gate can be split across
## jobs; with no env it runs all three. CF_PIN_TICKS overrides 1800.

const PINNED: Dictionary = {
	7711: {"us": 135, "ins": 150, "fp": 15077143},
	992: {"us": 108, "ins": 123, "fp": 1689615366},
	4242: {"us": 79, "ins": 146, "fp": 863671873},
}

var checks: int = 0
var fails: int = 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: %s" % what)


func _fingerprint(w: SimWorld) -> int:
	var h: int = 0
	for s in w.soldiers:
		h = (h * 31 + s.id * 7 + (1 if s.alive else 0) + int(s.pos.x * 10.0) + int(s.pos.y * 10.0)) & 0x7fffffff
	return h


func _run(seed_value: int, ticks: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	for i in range(ticks):
		w.step()
	var us_down: int = 0
	var ins_down: int = 0
	for s in w.soldiers:
		if not s.is_effective():
			if s.team == CF.Team.US:
				us_down += 1
			else:
				ins_down += 1
	var fp: int = _fingerprint(w)
	var pin: Dictionary = PINNED[seed_value]
	print("seed %d: us %d, ins %d, fp %d, contact %.2f s" % [seed_value, us_down, ins_down, fp, w.first_contact_time])
	_check(us_down == int(pin["us"]), "seed %d us down %d, pinned %d" % [seed_value, us_down, int(pin["us"])])
	_check(ins_down == int(pin["ins"]), "seed %d ins down %d, pinned %d" % [seed_value, ins_down, int(pin["ins"])])
	_check(fp == int(pin["fp"]), "seed %d fingerprint %d, pinned %d" % [seed_value, fp, int(pin["fp"])])
	_check(w.first_contact_time >= 0.0, "seed %d reached contact" % seed_value)


func _initialize() -> void:
	var ticks: int = int(OS.get_environment("CF_PIN_TICKS")) if OS.get_environment("CF_PIN_TICKS") != "" else 1800
	var only: String = OS.get_environment("CF_PIN_SEED")
	var seeds: Array = [int(only)] if only != "" else [7711, 992, 4242]
	for seed_value in seeds:
		_run(int(seed_value), ticks)
	print("battle pin: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
