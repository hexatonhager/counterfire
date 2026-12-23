extends SceneTree
## Checks the reason line of a plain defeat on the end of mission card. When the
## sim gives no reason, the card names the cause it can read: no fighting squads
## left, the other side holding every objective, or the clock running out on an
## attack. It also checks that a civilian failure keeps its own plate and its own
## reason line, and that a state with no readable cause keeps the plain line.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _world(mission_id: String, map_id: String = "test", mode: String = "firefight", side: int = 0) -> SimWorld:
	return SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, map_id, mode, side, mission_id, CF.SIZE_SKIRMISH, [], [])

## Every squad of a side is out of the fight, either down or surrendered.
func _squads_out(w: SimWorld, team: int) -> void:
	for uid in w.team_squad_ids(team):
		w.units[int(uid)]["surrendered"] = true

## A loss whose squads are all down or captured names that cause.
func test_squads_out() -> void:
	var w: SimWorld = _world("first_contact")
	w._set_result("ins", "")
	_squads_out(w, w.player_side)
	var line: String = CFDebrief.reason_line(w)
	check(line == "All your squads are down or captured", "a loss with no squads left names that cause", line)
	var d: Dictionary = CFDebrief.build(w)
	check(String(d["result"]) == "FAILED" and String(d["reason"]) == line, "the card carries that cause", String(d["reason"]))

## A loss where the other side holds every objective names that cause.
func test_objectives_lost() -> void:
	var w: SimWorld = _world("", "district", "defense", 0)
	w._set_result("ins", "")
	for o in w.objectives:
		(o as Dictionary)["owner_team"] = w.ai_team()
	var line: String = CFDebrief.reason_line(w)
	check(line == "The enemy holds every objective", "a loss with every objective gone names that cause", line)

## A lost attack whose clock ran out names the clock.
func test_time_ran_out() -> void:
	var w: SimWorld = _world("valley_ambush", "valley", "attack", 1)
	w.result = "us"
	w.result_reason = ""
	w.defend_remaining = 0.0
	var line: String = CFDebrief.reason_line(w)
	check(line == "Time ran out before the objective was taken", "a lost attack with no time left names the clock", line)

## A state with no readable cause keeps the one plain line.
func test_plain_fallback() -> void:
	var w: SimWorld = _world("", "test", "firefight", 0)
	w.result = "ins"
	w.result_reason = ""
	var line: String = CFDebrief.reason_line(w)
	check(line == "Mission failed.", "a state with no readable cause keeps the plain line", line)

## A win with no sim reason still reads one plain line.
func test_win_line() -> void:
	var w: SimWorld = _world("first_contact")
	w._set_result("us", "")
	check(CFDebrief.reason_line(w) == "Mission complete.", "a win with no reason keeps its plain line", CFDebrief.reason_line(w))

## A civilian failure keeps its own plate and its own reason line.
func test_civ_fail_unchanged() -> void:
	var w: SimWorld = _world("first_contact")
	w.civilian_total = 6
	w.civilian_dead = 4
	w.civilian_limit = 3
	w.civilian_failed = true
	w._set_result("ins", CFCivilians.fail_text(4, 3))
	var d: Dictionary = CFDebrief.build(w)
	check(String(d["state"]) == "civ_fail", "a civilian failure keeps the civ_fail plate", String(d["state"]))
	check(String(d["reason"]) == CFCivilians.fail_text(4, 3), "a civilian failure keeps the sim reason line", String(d["reason"]))
	check(String(d["reason"]).contains("TOO MANY CIVILIANS LOST"), "the civilian reason names the loss", String(d["reason"]))

## The sim reason always wins over the cause line when it has one.
func test_sim_reason_wins() -> void:
	var w: SimWorld = _world("hold_the_line", "district", "attack", 0)
	w._set_result("ins", "Defenders lost all objectives")
	_squads_out(w, w.player_side)
	check(CFDebrief.reason_line(w) == "Defenders lost all objectives", "the sim reason wins when it has one", CFDebrief.reason_line(w))

func _init() -> void:
	test_squads_out()
	test_objectives_lost()
	test_time_ran_out()
	test_plain_fallback()
	test_win_line()
	test_civ_fail_unchanged()
	test_sim_reason_wins()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
