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
## Re-pinned on cf-next 9b9fd2a for freebuff/cf-perf-spikes 8db8b8d (contact
## 28.40 s). The pin moved on a reviewed route spread, not on drift: one AI
## squad order now waits for its own tick at the field army size. Down counts:
##   7711: us down 135, ins down 150, fingerprint 15077143
##    992: us down 108, ins down 123, fingerprint 1689615366
##   4242: us down 79, ins down 146, fingerprint 863671873
##
## Re-pinned on cf-next 27ee2ee for freebuff/cf-grand-meet 95d668c (contact
## 15.60 s). The pin moved because the meeting line changed on a reviewed design
## change: both sides now walk to the same lane on the midpoint of the two
## spawn lines. Down counts:
##   7711: us down 174, ins down 254, fingerprint 1300339232
##    992: us down 110, ins down 240, fingerprint 1704994849
##   4242: us down 165, ins down 252, fingerprint 491925998
##
## Run: godot --headless --path . -s res://tests/run_cf_battle_pin_tests.gd
## Env CF_PIN_SEED=<seed> runs one seed only, so the gate can be split across
## jobs; with no env it runs all three. CF_PIN_TICKS overrides 1800.

## Re-pinned on 18761c7+ for freebuff/cf-sight-cache-key (sight cache keyed on
## the exact query and the sight state, and a breach now moves the sight epoch).
## buffy called the re-pin at room 2484: a corrected sight model re-pins the bar,
## and the bar is then the new number. Both sides on AI, seed, district map,
## 32 squads a side, 1800 ticks. Contact 15.60 s on all three seeds, unchanged.
## The wall-breach fix moved no result here: the fingerprints below equal the
## ones before it, so the exactness cost on this fight is zero.
## Re-pinned on b5f2d0b for freebuff/cf-force-screen 10f407c. The pin moved on a
## reviewed fix: the field army battle read the map budget with no size, so the
## INS AI force was built against 30 points instead of 240 and fielded about ten
## squads instead of its whole 32. With one budget per map and size the AI keeps
## the whole default force, which is the battle the player was always meant to
## get. Player force, map, seed and tick count are unchanged, and contact stays
## 15.60 s on all three seeds. Down counts:
##   7711: us down 106, ins down 258, fingerprint 1935442715
##    992: us down 129, ins down 257, fingerprint 50680261
##   4242: us down 118, ins down 260, fingerprint 176653846
## Re-pinned on 8ec38a7 for freebuff/cf-ai-path-share d1b1eb1. The pin moved on
## a reviewed route change: one move order now searches one shared squad route
## and each man leaves it at the point nearest his spot, instead of twelve men
## running twelve private searches. buffy called the re-pin at room 2610, on the
## ground that a squad which walks one shared route instead of twelve private
## ones is a real change in how it fights, and a pin is a photograph, not a rule.
## Contact 15.60 s on all three seeds, unchanged. Down counts:
##   7711: us down 124, ins down 241, fingerprint 1701202939
##    992: us down 148, ins down 266, fingerprint 196496208
##   4242: us down 189, ins down 280, fingerprint 965245647
## Re-pinned a second time on 205c299 for the same branch, legal routes. The
## legality print buffy asked for at room 2615 found that a man's own spot was
## appended to the shared route with no clear check, and that a man close to the
## squad centroid walked to it with none either. With both fixed the squad
## reaches the enemy at 13.60 s instead of 15.60 s, because it no longer cuts the
## last leg through a wall. buffy called the second re-pin at room 2621. Down
## counts:
##   7711: us down 172, ins down 305, fingerprint 1540641076
##    992: us down 156, ins down 312, fingerprint 331784344
##   4242: us down 230, ins down 285, fingerprint 844092489
## Re-pinned on freebuff/cf-repath fd8ed6c for the stale path pass (a man is
## re-pathed when a nav change crossed his planned path or made it illegal).
## The rows from c9a8fea (us 154/108/230, ins 310/321/272) are not used: that
## pass judged the leg each man was walking, which is not a planned leg. Contact
## 13.60 s on all three seeds. Down counts and men re-pathed:
##   7711: us down 245, ins down 263, fingerprint 1603054409, re-pathed 8
##    992: us down 167, ins down 321, fingerprint 674101853, re-pathed 73
##   4242: us down 214, ins down 275, fingerprint 2076301213, re-pathed 7
## Re-pinned on freebuff/cf-next 95fa991 for freebuff/cf-leg-nosearch 11f983c.
## The last-leg change moved the movement numbers: ordered men now end on the
## cell at their spot, not somewhere on a route, so unit seconds (us), inserts
## and re-paths change. Contact 13.60 s on all three seeds, unchanged. The 4242
## us down count did not move. Down counts and men re-pathed:
##   7711: us down 271, ins down 267, fingerprint 2053373600, re-pathed 46
##    992: us down 125, ins down 317, fingerprint 908779136, re-pathed 40
##   4242: us down 214, ins down 304, fingerprint 757370696, re-pathed 30
## Re-pinned on freebuff/cf-next at 1b62cf7 for freebuff/cf-legcut 6fff6cc, on
## buffy's ruling at room 2801 and 2810. A man whose joined spot route held one
## segment the nav grid refuses now keeps the part he can walk, so he is sent on
## a legal spot route instead of being refused and given a searched path of his
## own. Contact 13.60 s on all three seeds, so the first contact is unchanged and
## the drift comes from the fight after it. Every row below moved for the same
## reason, legal spot route instead of a refused straight line. Old and new:
##   7711 us down  271 -> 212, legal spot route instead of a refused straight line
##   7711 ins down 267 -> 263, legal spot route instead of a refused straight line
##   7711 fingerprint 2053373600 -> 594730811, legal spot route instead of a refused straight line
##   7711 re-pathed 46 -> 7, legal spot route instead of a refused straight line
##    992 us down  125 -> 180, legal spot route instead of a refused straight line
##    992 ins down 317 -> 266, legal spot route instead of a refused straight line
##    992 fingerprint 908779136 -> 1558734182, legal spot route instead of a refused straight line
##    992 re-pathed 40 -> 16, legal spot route instead of a refused straight line
##   4242 us down  214 -> 197, legal spot route instead of a refused straight line
##   4242 ins down 304 -> 263, legal spot route instead of a refused straight line
##   4242 fingerprint 757370696 -> 1918716454, legal spot route instead of a refused straight line
##   4242 re-pathed 30 -> 14, legal spot route instead of a refused straight line
## Contact 13.60 s on all three seeds, pinned unchanged.
## Option 2 (shared route left at the point nearest the man's spot), accepted
## by buffy-3 at 2822. Old (7e0e023) and new, re-pin 12 rows:
##   7711 us down  212 -> 193, shared route left at the point nearest the man's spot
##   7711 ins down 263 -> 288, shared route left at the point nearest the man's spot
##   7711 fingerprint 594730811 -> 1846654013, shared route left at the point nearest the man's spot
##   7711 re-pathed 7 -> 8, shared route left at the point nearest the man's spot
##    992 us down  180 -> 231, shared route left at the point nearest the man's spot
##    992 ins down 266 -> 270, shared route left at the point nearest the man's spot
##    992 fingerprint 1558734182 -> 424379175, shared route left at the point nearest the man's spot
##    992 re-pathed 16 -> 91, shared route left at the point nearest the man's spot
##   4242 us down  197 -> 107, shared route left at the point nearest the man's spot
##   4242 ins down 263 -> 328, shared route left at the point nearest the man's spot
##   4242 fingerprint 1918716454 -> 1814768699, shared route left at the point nearest the man's spot
##   4242 re-pathed 14 -> 91, shared route left at the point nearest the man's spot
## Contact 13.60 s on all three seeds, pinned unchanged.
## Nav core (refuse a straight route out of a blocked cell, and snap the squad
## mean to the centroid), accepted by buffy at 2839. Old (17fd9d2) and new,
## re-pin 11 rows:
##   7711 us down  193 -> 158, centroid snap on the squad mean
##   7711 fingerprint 1846654013 -> 707797579, centroid snap on the squad mean
##   7711 re-pathed 8 -> 43, centroid snap on the squad mean
##    992 us down  231 -> 184, centroid snap on the squad mean
##    992 ins down 270 -> 258, centroid snap on the squad mean
##    992 fingerprint 424379175 -> 1547144135, centroid snap on the squad mean
##    992 re-pathed 91 -> 3, centroid snap on the squad mean
##   4242 us down  107 -> 132, centroid snap on the squad mean
##   4242 ins down 328 -> 296, centroid snap on the squad mean
##   4242 fingerprint 1814768699 -> 1011317872, centroid snap on the squad mean
##   4242 re-pathed 91 -> 60, centroid snap on the squad mean
## 7711 ins down stays 288.
## Stub route fix (one search ends a stub order at the man's spot), accepted by
## buffy at 2849. Old (d9d3fca, nav core merged) and new, re-pin 11 rows:
##   7711 us down  158 -> 225, one search ends a stub order at the man's spot
##   7711 ins down 288 -> 277, one search ends a stub order at the man's spot
##   7711 fingerprint 707797579 -> 1834845876, one search ends a stub order at the man's spot
##    992 us down  184 -> 195, one search ends a stub order at the man's spot
##    992 ins down 258 -> 279, one search ends a stub order at the man's spot
##    992 fingerprint 1547144135 -> 69092329, one search ends a stub order at the man's spot
##    992 re-pathed 3 -> 37, one search ends a stub order at the man's spot
##   4242 us down  132 -> 136, one search ends a stub order at the man's spot
##   4242 ins down 296 -> 276, one search ends a stub order at the man's spot
##   4242 fingerprint 1011317872 -> 963061547, one search ends a stub order at the man's spot
##   4242 re-pathed 60 -> 19, one search ends a stub order at the man's spot
## 7711 re-pathed stays 43.
## Re-pinned on 3b91a64 for freebuff/cf-medic-revive (medic drag and revive).
## buffy called the re-pin at room 3098: medics now reach and revive casualties,
## so fewer men end down and the fingerprint moves. Contact 13.60 s on all three
## seeds, unchanged, so the spawn and the meeting line did not move.
##   7711: us down 225 -> 226, ins down 277 -> 297, fingerprint 1834845876 -> 1951803144, re-pathed 43 -> 89, medics finish the job
##    992: us down 195 -> 162, ins down 279 -> 286, fingerprint 69092329 -> 26384548, re-pathed 37 -> 56, medics finish the job
##   4242: us down 136 -> 224, ins down 276 -> 255, fingerprint 963061547 -> 1072260980, re-pathed 19 -> 14, medics finish the job
## Re-pinned on freebuff/cf-pinned off 9db5c89 (the PINNED state, buffy at room
## 3223). buffy called the re-pin in that message, with the reason line per
## seed: heavy fire now stops a squad. Until this step the word was only a HUD
## string. Now a squad whose effective men average 55 suppress enters PINNED,
## refuses a new advance order and holds the ground it has, and leaves at 45.
## Every row below moved for that one reason: squads that used to walk on under
## pinning fire now stop and shoot from cover, so the down counts, the positions
## and the re-pathed counts all move. Contact stays 13.60 s on all three seeds,
## so the spawns and the meeting line did not move. Squads that pinned, by the
## pin event probe:
##   7711: US 18 squads 4131 squad-ticks, INS 19 squads 1351 squad-ticks
##    992: US 17 squads 3060 squad-ticks, INS 23 squads 1116 squad-ticks
##   4242: US 27 squads 6348 squad-ticks, INS 21 squads 1835 squad-ticks
## Rows (before -> after):
##   7711: us down 226 -> 206, ins down 297 -> 289, fingerprint 1951803144 -> 1969645233, re-pathed 89 -> 54, pinned squads hold instead of advancing
##    992: us down 162 -> 184, ins down 286 -> 295, fingerprint 26384548 -> 1552085005, re-pathed 56 -> 37, pinned squads hold instead of advancing
##   4242: us down 224 -> 157, ins down 255 -> 276, fingerprint 1072260980 -> 2052647456, re-pathed 14 -> 36, pinned squads hold instead of advancing
## Re-pinned on 4041058 for the map batch: map kit, Old District redesign, Citadel
## compound, Twin Valley step 4 and its pocket fix, Grand Citadel river step 5
## and the grand spawn-column fix, the spawn blocker guard and the walk-in clamp
## fix. The pin fights on Old District, so the district redesign and the spawn
## and movement fixes move every row. Contact reads 14.00 s on all three seeds
## (the old 13.60 s row was already stale before this batch); the meeting line
## reads as the sim gives it and is not tuned.
##   7711: us down 206 -> 257, ins down 289 -> 370, fingerprint 1969645233 -> 825260257, re-pathed 54 -> 31, contact 13.60 -> 14.00
##    992: us down 184 -> 338, ins down 295 -> 359, fingerprint 1552085005 -> 1287799683, re-pathed 37 -> 34, contact 13.60 -> 14.00
##   4242: us down 157 -> 334, ins down 276 -> 357, fingerprint 2052647456 -> 1114047762, re-pathed 36 -> 31, contact 13.60 -> 14.00
## Re-pinned on 99abe98 for freebuff/cf-morale: casualty morale shock stays in
## its own squad, the morale-only break rule also needs surrender-level
## suppression, the wave reserve fields the same number of squads on both sides
## and the surrender end rule needs the whole side out. The pin fights at 384 a
## side, which holds no wave reserve. Contact stays 14.00 s on all three seeds;
## these rows are the measured values and are not tuned.
##   7711: us down 257 -> 254, ins down 370 -> 360, fingerprint 825260257 -> 1319815931, re-pathed 31 -> 62
##    992: us down 338 -> 300, ins down 359 -> 370, fingerprint 1287799683 -> 1632245091, re-pathed 34 -> 56
##   4242: us down 334 -> 252, ins down 357 -> 377, fingerprint 1114047762 -> 1899076890, re-pathed 31 -> 57
const PINNED: Dictionary = {
	7711: {"us": 254, "ins": 360, "fp": 1319815931, "repathed": 62, "contact": 14.00},
	992: {"us": 300, "ins": 370, "fp": 1632245091, "repathed": 56, "contact": 14.00},
	4242: {"us": 252, "ins": 377, "fp": 1899076890, "repathed": 57, "contact": 14.00},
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
	print("seed %d: us %d, ins %d, fp %d, contact %.2f s, re-pathed %d" % [seed_value, us_down, ins_down, fp, w.first_contact_time, w.repath_count])
	_check(us_down == int(pin["us"]), "seed %d us down %d, pinned %d" % [seed_value, us_down, int(pin["us"])])
	_check(ins_down == int(pin["ins"]), "seed %d ins down %d, pinned %d" % [seed_value, ins_down, int(pin["ins"])])
	_check(fp == int(pin["fp"]), "seed %d fingerprint %d, pinned %d" % [seed_value, fp, int(pin["fp"])])
	_check(w.repath_count == int(pin["repathed"]), "seed %d re-pathed %d, pinned %d" % [seed_value, w.repath_count, int(pin["repathed"])])
	_check(absf(w.first_contact_time - float(pin["contact"])) <= 0.01, "seed %d contact %.2f s, pinned %.2f s" % [seed_value, w.first_contact_time, float(pin["contact"])])


func _initialize() -> void:
	var ticks: int = int(OS.get_environment("CF_PIN_TICKS")) if OS.get_environment("CF_PIN_TICKS") != "" else 1800
	var only: String = OS.get_environment("CF_PIN_SEED")
	var seeds: Array = [int(only)] if only != "" else [7711, 992, 4242]
	for seed_value in seeds:
		_run(int(seed_value), ticks)
	print("battle pin: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
