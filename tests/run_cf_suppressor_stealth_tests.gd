extends SceneTree
## Suppressor and the stealth alarm rule (branch freebuff/cf-suppressor-stealth).
## A suppressed shot drops the body ring from 12 m to zero and the enemy ring
## from 8 m to zero: no place counts as gunfire, so a body near that fire is
## never found. The 3 s over the body and the 12 s shot memory stay the same for
## every loud shot, and rockets stay loud with a suppressor fitted.
## Run: godot --headless --path . -s tests/run_cf_suppressor_stealth_tests.gd

var checks: int = 0
var failures: int = 0

func check(cond: bool, label: String, detail: String = "") -> void:
	checks += 1
	if cond:
		print("PASS  ", label)
	else:
		failures += 1
		print("FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")

func close(a: float, b: float, eps: float = 0.05) -> bool:
	return absf(a - b) <= eps

func _initialize() -> void:
	print("=== Counterfire suppressor and stealth ===")
	_test_numbers()
	_test_quiet_shot_class()
	_test_loud_shot_class()
	_test_memory_kept()
	_test_world_silenced()
	_test_world_unsuppressed()
	_test_rocket_stays_loud()
	print("")
	print("SUPPRESSOR CHECKS: %d   FAILURES: %d" % [checks, failures])
	if failures > 0:
		print("FAILED: ", failures)
	quit(1 if failures > 0 else 0)

# --- The numbers --------------------------------------------------------------

func _test_numbers() -> void:
	print("-- a suppressed shot has a zero ring on both sides")
	check(close(CFStealthAlarms.BODY_NEAR_SHOT_M, 12.0), "a loud shot keeps the 12 m body ring")
	check(close(CFStealthAlarms.ENEMY_NEAR_BODY_M, 8.0), "a loud shot keeps the 8 m enemy ring")
	check(close(CFStealthAlarms.SILENCED_BODY_NEAR_SHOT_M, 0.0), "a quiet shot drops the body ring to zero")
	check(close(CFStealthAlarms.SILENCED_ENEMY_NEAR_BODY_M, 0.0), "a quiet shot drops the enemy ring to zero")
	check(close(CFStealthAlarms.body_near_shot_m(true), 0.0), "the body ring is zero when the shot is quiet")
	check(close(CFStealthAlarms.enemy_near_body_m(true), 0.0), "the enemy ring is zero when the shot is quiet")
	check(close(CFStealthAlarms.body_near_shot_m(false), 12.0), "the body ring is 12 m when the shot is loud")
	check(close(CFStealthAlarms.enemy_near_body_m(false), 8.0), "the enemy ring is 8 m when the shot is loud")
	check(close(CFStealthAlarms.BODY_ALARM_DELAY_S, 3.0), "the 3 s over the body stays")
	check(close(CFStealthAlarms.SHOT_MEMORY_S, 12.0), "the 12 s shot memory stays")
	check(CFStealthAlarms.shot_is_quiet(true, "carbine"), "a suppressed carbine shot is quiet")
	check(CFStealthAlarms.shot_is_quiet(true, "mp5"), "a suppressed mp5 shot is quiet")
	check(not CFStealthAlarms.shot_is_quiet(false, "carbine"), "a carbine shot with no suppressor is loud")
	check(not CFStealthAlarms.shot_is_quiet(true, "rpg"), "a rocket stays loud with a suppressor")
	check(not CFStealthAlarms.shot_is_quiet(true, "recoilless"), "a recoilless gun stays loud")
	check(not CFStealthAlarms.shot_is_quiet(true, "atgm"), "a missile stays loud")

# --- The rule at its lowest level ---------------------------------------------

func _test_quiet_shot_class() -> void:
	print("-- a quiet shot leaves no gunfire place, so the body is never found")
	var sa: CFStealthAlarms = CFStealthAlarms.new()
	sa.note_shot(Vector2(400, 300), CF.Team.US, 0.0, true, "carbine")
	check(sa.shots.is_empty(), "the quiet shot is not remembered", str(sa.shots))
	check(not sa.near_gunfire(Vector2(400, 300)), "the spot is not gunfire")
	sa.note_body(Vector2(400, 300), CF.Team.US, 0.0, 7)
	var enemies: Array = [{"pos": Vector2(455, 300), "team": CF.Team.INS, "squad": 2, "id": 11}]
	var raised: Array = []
	for _i in 300:
		raised.append_array(sa.update(CF.DT, 0.0, enemies))
	check(sa.found_count() == 0, "nobody finds the body", str(sa.found_count()))
	check(not sa.is_loud(CF.Team.INS), "the enemy side stays quiet")
	check(raised.is_empty(), "no alarm was raised", str(raised))
	check(sa.bodies.size() == 1, "the body is still on the list", str(sa.bodies.size()))

func _test_loud_shot_class() -> void:
	print("-- the same body, with a loud shot, is found after 3 s")
	var sa: CFStealthAlarms = CFStealthAlarms.new()
	sa.note_shot(Vector2(400, 300), CF.Team.US, 0.0, false, "carbine")
	check(sa.shots.size() == 1, "the loud shot is remembered")
	sa.note_body(Vector2(400, 300), CF.Team.US, 0.0, 7)
	var enemies: Array = [{"pos": Vector2(455, 300), "team": CF.Team.INS, "squad": 2, "id": 11}]
	for _i in 179:
		sa.update(CF.DT, 0.0, enemies)
	check(sa.found_count() == 0, "nobody has found him at 2.98 s", str(sa.found_count()))
	check(not sa.is_loud(CF.Team.INS), "the enemy side is still quiet at 2.98 s")
	var raised: Array = sa.update(CF.DT, 0.0, enemies)
	check(sa.found_count() == 1, "he is found at 3 s", str(sa.found_count()))
	check(sa.is_loud(CF.Team.INS), "the enemy side is loud at 3 s")
	check(raised.count(CF.Team.INS) == 1, "one alarm is raised", str(raised))

func _test_memory_kept() -> void:
	print("-- the 12 s shot memory is unchanged for loud shots")
	var sa: CFStealthAlarms = CFStealthAlarms.new()
	sa.note_shot(Vector2(100, 100), CF.Team.US, 0.0)
	sa.update(0.0, 11.9, [])
	check(sa.near_gunfire(Vector2(100, 100)), "the shot still counts at 11.9 s")
	sa.update(0.0, 12.5, [])
	check(not sa.near_gunfire(Vector2(100, 100)), "the shot is forgotten at 12.5 s")
	check(sa.shots.is_empty(), "the old shot is dropped")

# --- The wiring in the world --------------------------------------------------

func _park(w: SimWorld, keep: Array) -> void:
	for s in w.soldiers:
		if keep.has(s.id):
			continue
		s.pos = Vector2(20.0 + float(s.id % 20) * 3.0, 20.0)

func _alarm_events(w: SimWorld) -> int:
	var n: int = 0
	for e in w.events:
		if String((e as Dictionary).get("type", "")) == "alarm":
			n += 1
	return n

## A world with one dead man at (400, 300), one living enemy 7 m off, and the
## shot that killed him noted through the sim path. Returns the world.
func _killed_world(silenced: bool, weapon_id: String, ticks: int) -> SimWorld:
	var w: SimWorld = SimWorld.new(20261222, false)
	w.stealth.reset()
	var shooter: CFSoldier = null
	var finder: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and shooter == null:
			shooter = s
		elif s.team == CF.Team.INS and finder == null:
			finder = s
	shooter.pos = Vector2(400, 300)
	finder.pos = Vector2(455, 300)
	_park(w, [shooter.id, finder.id])
	shooter.silenced = silenced
	shooter.weapon_id = weapon_id
	w._note_shot_for_stealth(shooter)
	w.apply_damage_to_soldier(shooter, 999.0, -1, -1, -1, "unknown")
	for _i in ticks:
		w._update_stealth(CF.DT)
	return w

func _test_world_silenced() -> void:
	print("-- in the world, a suppressed shot raises no alarm")
	var w: SimWorld = _killed_world(true, "carbine", 240)
	check(w.stealth.shots.is_empty(), "the world noted no gunfire place", str(w.stealth.shots.size()))
	check(w.stealth.bodies.size() == 1, "the dead man is a body", str(w.stealth.bodies.size()))
	check(w.stealth.found_count() == 0, "nobody finds him", str(w.stealth.found_count()))
	check(not w.team_is_loud(CF.Team.INS), "the enemy side is quiet")
	check(int(w.stats[CF.Team.INS]["alarms_called"]) == 0, "no alarm is counted", str(w.stats[CF.Team.INS]["alarms_called"]))
	check(_alarm_events(w) == 0, "the world sends no alarm event", str(_alarm_events(w)))

func _test_world_unsuppressed() -> void:
	print("-- the same shot with no suppressor raises the alarm")
	var w: SimWorld = _killed_world(false, "carbine", 179)
	check(w.stealth.shots.size() == 1, "the loud shot is noted", str(w.stealth.shots.size()))
	check(w.stealth.bodies.size() == 1, "the dead man is a body", str(w.stealth.bodies.size()))
	check(not w.team_is_loud(CF.Team.INS), "the enemy side is quiet at 2.98 s")
	check(w.stealth.found_count() == 0, "nobody has found him at 2.98 s", str(w.stealth.found_count()))
	for _i in 1:
		w._update_stealth(CF.DT)
	check(w.team_is_loud(CF.Team.INS), "the enemy side is loud at 3 s")
	check(w.stealth.found_count() == 1, "one body is found", str(w.stealth.found_count()))
	check(_alarm_events(w) >= 1, "the world sends the alarm event", str(_alarm_events(w)))

func _test_rocket_stays_loud() -> void:
	print("-- a rocket stays loud even with a suppressor fitted")
	var w: SimWorld = _killed_world(true, "rpg", 240)
	check(w.stealth.shots.size() == 1, "the rocket shot is noted", str(w.stealth.shots.size()))
	check(w.stealth.found_count() == 1, "the body is found", str(w.stealth.found_count()))
	check(w.team_is_loud(CF.Team.INS), "the enemy side is loud")
	check(_alarm_events(w) >= 1, "the world sends the alarm event", str(_alarm_events(w)))
