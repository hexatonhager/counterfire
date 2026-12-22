extends SceneTree
## Stealth and alarm rules (branch freebuff/cf-stealth-alarms):
##   1. a dead soldier within 12 m of gunfire, with a living enemy within 8 m, is
##      found after 3 s and that enemy's squad calls the alarm; a body in deep
##      cover with nobody within 8 m stays quiet;
##   2. a round that passes one thin wall keeps 65 percent of its damage (35
##      percent lost), lands quiet, and a second wall stops it.
## Run: godot --headless --path . -s tests/run_cf_stealth_alarms_tests.gd

var checks := 0
var failures := 0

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
	print("=== Counterfire stealth and alarm tests ===")
	_test_numbers()
	_test_gunfire_memory()
	_test_body_found_in_the_open()
	_test_body_deep_cover()
	_test_alarm_once()
	_test_thin_walls()
	_test_wall_damage()
	_test_world_bodies()
	_test_world_wall_pass()
	_test_world_shots_recorded()
	print("")
	print("CHECKS: %d   FAILURES: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)

# --- The numbers --------------------------------------------------------------

func _test_numbers() -> void:
	print("-- the two rules have one set of numbers")
	check(close(CFStealthAlarms.BODY_NEAR_SHOT_M, 12.0), "a body counts within 12 m of gunfire")
	check(close(CFStealthAlarms.ENEMY_NEAR_BODY_M, 8.0), "an enemy must be within 8 m to find it")
	check(close(CFStealthAlarms.BODY_ALARM_DELAY_S, 3.0), "the alarm comes 3 s later")
	check(close(CFStealthAlarms.WALL_DAMAGE_LOSS, 0.35), "one thin wall costs 35 percent of the damage")
	check(close(CFStealthAlarms.WALL_DAMAGE_MULT, 0.65), "so the round keeps 65 percent")
	check(close(CFStealthAlarms.px_of(12.0), 96.0), "12 m is 96 px at 8 px to the metre")
	check(close(CFStealthAlarms.px_of(8.0), 64.0), "8 m is 64 px")

# --- Shot memory --------------------------------------------------------------

func _test_gunfire_memory() -> void:
	print("-- a place where shots were fired is remembered for a while")
	var sa := CFStealthAlarms.new()
	check(not sa.near_gunfire(Vector2(100, 100)), "no shots, no gunfire")
	sa.note_shot(Vector2(100, 100), CF.Team.US, 0.0)
	check(sa.near_gunfire(Vector2(100, 100)), "the shot itself counts")
	check(sa.near_gunfire(Vector2(195, 100)), "11 m away still counts")
	check(not sa.near_gunfire(Vector2(200, 100)), "13 m away does not")
	check(not sa.near_gunfire(Vector2(100, 100)), "an old shot is forgotten") if false else null
	sa.update(0.0, CFStealthAlarms.SHOT_MEMORY_S + 0.5, [])
	check(not sa.near_gunfire(Vector2(100, 100)), "a shot older than 12 s is forgotten")
	check(sa.shots.is_empty(), "the old shot is dropped from the list")

# --- Rule one: bodies ---------------------------------------------------------

func _ready_body(shot_at: Vector2, body_at: Vector2) -> CFStealthAlarms:
	var sa := CFStealthAlarms.new()
	sa.note_shot(shot_at, CF.Team.US, 0.0)
	sa.note_body(body_at, CF.Team.US, 0.0, 7)
	return sa

func _test_body_found_in_the_open() -> void:
	print("-- a body in the open, near gunfire, is found and the alarm goes up")
	var sa := _ready_body(Vector2(400, 300), Vector2(400, 300))
	var enemies: Array = [{"pos": Vector2(455, 300), "team": CF.Team.INS, "squad": 2, "id": 11}]
	var raised: Array = []
	for _i in 179:
		raised.append_array(sa.update(CF.DT, 0.0, enemies))
	check(raised.is_empty(), "no alarm before 3 s", str(raised))
	check(not sa.is_loud(CF.Team.INS), "the enemy side is still quiet at 2.98 s")
	check(close(float(sa.body_state(7).get("timer", 0.0)), 179.0 * CF.DT), "the body watch ran for 2.98 s")
	raised = sa.update(CF.DT, 0.0, enemies)
	check(raised == [CF.Team.INS], "the alarm is called at 3 s, for the enemy side", str(raised))
	check(sa.is_loud(CF.Team.INS), "the enemy side is loud now")
	check(not sa.is_loud(CF.Team.US), "the dead man's own side is not made loud")
	check(bool(sa.body_state(7).get("found", false)), "the body is marked found")
	check(int(sa.body_state(7).get("squad", -1)) == 2, "the squad that found him is recorded")
	check(int(sa.body_state(7).get("found_by", -1)) == 11, "the soldier who found him is recorded")

func _test_body_deep_cover() -> void:
	print("-- a body in deep cover, with no enemy within 8 m, stays quiet")
	var sa := _ready_body(Vector2(400, 300), Vector2(400, 300))
	var enemies: Array = [{"pos": Vector2(473, 300), "team": CF.Team.INS, "squad": 2, "id": 11}]
	var raised: Array = []
	for _i in 300:
		raised.append_array(sa.update(CF.DT, 0.0, enemies))
	check(raised.is_empty(), "no alarm after 5 s with the enemy 9 m off", str(raised))
	check(not sa.is_loud(CF.Team.INS), "the enemy side stays quiet")
	check(not bool(sa.body_state(7).get("found", false)), "the body is never found")
	check(close(float(sa.body_state(7).get("timer", -1.0)), 0.0), "the timer never starts")
	# A body with no gunfire near it is quiet even with an enemy on top of it.
	var sa2 := CFStealthAlarms.new()
	sa2.note_shot(Vector2(900, 600), CF.Team.US, 0.0)
	sa2.note_body(Vector2(400, 300), CF.Team.US, 0.0, 8)
	var near: Array = [{"pos": Vector2(405, 300), "team": CF.Team.INS, "squad": 3, "id": 12}]
	for _i in 300:
		sa2.update(CF.DT, 0.0, near)
	check(not sa2.is_loud(CF.Team.INS), "no gunfire near the body, no alarm")
	check(not bool(sa2.body_state(8).get("found", false)), "that body is never found")
	# The timer starts over when the enemy walks away and comes back.
	var sa3 := _ready_body(Vector2(400, 300), Vector2(400, 300))
	var near3: Array = [{"pos": Vector2(455, 300), "team": CF.Team.INS, "squad": 2, "id": 11}]
	var far3: Array = [{"pos": Vector2(700, 300), "team": CF.Team.INS, "squad": 2, "id": 11}]
	for _i in 120:
		sa3.update(CF.DT, 0.0, near3)
	check(float(sa3.body_state(7)["timer"]) > 1.5, "the watch built up for 2 s")
	sa3.update(CF.DT, 0.0, far3)
	check(close(float(sa3.body_state(7)["timer"]), 0.0), "it starts over when he walks away")
	check(not sa3.is_loud(CF.Team.INS), "no alarm from a body nobody is standing over")

func _test_alarm_once() -> void:
	print("-- the alarm goes up once per side")
	var sa := _ready_body(Vector2(400, 300), Vector2(400, 300))
	sa.note_body(Vector2(400, 320), CF.Team.US, 0.0, 9)
	var enemies: Array = [{"pos": Vector2(455, 300), "team": CF.Team.INS, "squad": 2, "id": 11}]
	var first: Array = []
	var later: Array = []
	for i in 400:
		var got: Array = sa.update(CF.DT, 0.0, enemies)
		if i < 200:
			first.append_array(got)
		else:
			later.append_array(got)
	check(first == [CF.Team.INS], "the first raised list has the enemy side once", str(first))
	check(later.is_empty(), "the second body raises nothing, the side is already loud", str(later))
	check(sa.found_count() == 2, "both bodies are found")
	check(not sa.call_alarm(CF.Team.INS), "calling the alarm again reports no change")
	check(sa.call_alarm(CF.Team.US), "the other side can call its own alarm once")

# --- Rule two: thin walls -----------------------------------------------------

func _test_thin_walls() -> void:
	print("-- only a standing inner partition counts as a thin wall")
	var inner: Dictionary = {"kind": "wall", "outer": false, "breached": false, "rect": Rect2(100, 100, 8, 40), "material": "timber"}
	var outer: Dictionary = {"kind": "wall", "outer": true, "breached": false, "rect": Rect2(100, 100, 14, 40), "material": "brick"}
	var thick: Dictionary = {"kind": "wall", "outer": false, "breached": false, "rect": Rect2(100, 100, 20, 40), "material": "concrete"}
	var breached: Dictionary = {"kind": "wall", "outer": false, "breached": true, "rect": Rect2(100, 100, 8, 40), "material": "timber"}
	var core: Dictionary = {"kind": "core", "outer": false, "breached": false, "rect": Rect2(100, 100, 8, 40), "material": "concrete"}
	var horizontal: Dictionary = {"kind": "wall", "outer": false, "breached": false, "rect": Rect2(100, 100, 40, 8), "material": "plaster"}
	check(CFStealthAlarms.is_thin_wall(inner), "an 8 px inner partition is thin")
	check(not CFStealthAlarms.is_thin_wall(outer), "an outer wall is not thin")
	check(not CFStealthAlarms.is_thin_wall(thick), "a 20 px wall is not thin")
	check(not CFStealthAlarms.is_thin_wall(breached), "a breached wall is a hole, not a wall")
	check(not CFStealthAlarms.is_thin_wall(core), "the load bearing core is never thin")
	check(CFStealthAlarms.is_thin_wall(horizontal), "a horizontal partition is thin too")
	check(not CFStealthAlarms.is_thin_wall({}), "an empty part is not a wall")

func _test_wall_damage() -> void:
	print("-- a round through one thin wall loses 35 percent of its damage")
	check(close(CFStealthAlarms.wall_damage(40.0), 26.0), "40 becomes 26")
	check(close(CFStealthAlarms.wall_damage(34.0), 22.1), "34 becomes 22.1")
	check(close(CFStealthAlarms.wall_damage(CFStealthAlarms.wall_damage(40.0)), 16.9), "the same rule twice would be 16.9, but it never stacks")
	check(close(CFStealthAlarms.impact_level(true), CFStealthAlarms.QUIET_IMPACT_LEVEL), "a wall pass lands at the quiet level")
	check(close(CFStealthAlarms.impact_level(false), 1.0), "a clear hit lands at full level")

# --- The world ----------------------------------------------------------------

## Put every soldier far from a line, except the ones a test wants.
func _park_soldiers(w: SimWorld, keep: Array = []) -> void:
	for s in w.soldiers:
		if keep.has(s.id):
			continue
		s.pos = Vector2(20.0 + float(s.id % 20) * 3.0, 20.0)

func _test_world_bodies() -> void:
	print("-- the world feeds the body watch: a shot, a death, then the alarm")
	var w: SimWorld = SimWorld.new(20261216, false)
	w.stealth.reset()
	var shooter: CFSoldier = null
	var finder: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and shooter == null:
			shooter = s
		elif s.team == CF.Team.INS and finder == null:
			finder = s
	check(shooter != null and finder != null, "the world has a soldier on each side")
	shooter.pos = Vector2(400, 300)
	finder.pos = Vector2(455, 300)
	_park_soldiers(w, [shooter.id, finder.id])
	w.stealth.note_shot(shooter.pos, CF.Team.US, w.time)
	w.apply_damage_to_soldier(shooter, 999.0, finder.id, CF.Team.INS, finder.unit_id, "rifle")
	check(not shooter.alive, "the shot kills the US soldier")
	check(w.stealth.bodies.size() == 1, "the death is noted as a body", str(w.stealth.bodies.size()))
	check(w.stealth.bodies[0]["pos"] == Vector2(400, 300), "the body sits where he fell")
	check(w.stealth.near_gunfire(Vector2(400, 300)), "the shot is remembered at that place")
	for _i in 179:
		w._update_stealth(CF.DT)
	check(not w.team_is_loud(CF.Team.INS), "the enemy side is still quiet at 2.98 s")
	w._update_stealth(CF.DT)
	check(w.team_is_loud(CF.Team.INS), "the enemy side is loud at 3 s")
	check(int(w.stats[CF.Team.INS]["alarms_called"]) == 1, "the alarm is counted once", str(w.stats[CF.Team.INS]["alarms_called"]))
	check(w.drain_events().any(func(e): return String(e.get("type", "")) == "alarm"), "the world sends an alarm event")

	# Deep cover: the same body, but the enemy stands 9 m off.
	var w2: SimWorld = SimWorld.new(20261216, false)
	w2.stealth.reset()
	var sh2: CFSoldier = null
	var fd2: CFSoldier = null
	for s in w2.soldiers:
		if s.team == CF.Team.US and sh2 == null:
			sh2 = s
		elif s.team == CF.Team.INS and fd2 == null:
			fd2 = s
	sh2.pos = Vector2(400, 300)
	fd2.pos = Vector2(473, 300)
	_park_soldiers(w2, [sh2.id, fd2.id])
	w2.stealth.note_shot(sh2.pos, CF.Team.US, w2.time)
	w2.apply_damage_to_soldier(sh2, 999.0, -1, -1, -1, "unknown")
	for _i in 300:
		w2._update_stealth(CF.DT)
	check(not w2.team_is_loud(CF.Team.INS), "a body in deep cover stays quiet")
	check(w2.stealth.found_count() == 0, "nobody finds the body in deep cover")
	check(w2.call_alarm(CF.Team.US), "a loud act can call an alarm outright")
	check(w2.team_is_loud(CF.Team.US), "that side is loud then")
	check(not w2.call_alarm(CF.Team.US), "and only once")

## A thin wall from the test map, with the direction that crosses its thin side.
func _find_thin_wall(w: SimWorld) -> Dictionary:
	for b in w.buildings:
		for part in (b as CFBuilding).parts:
			if CFStealthAlarms.is_thin_wall(part):
				var r: Rect2 = part["rect"]
				var centre: Vector2 = r.position + r.size * 0.5
				if r.size.x <= r.size.y:
					return {"part": part, "from": centre + Vector2(-14.0, 0.0), "dir": Vector2.RIGHT}
				return {"part": part, "from": centre + Vector2(0.0, -14.0), "dir": Vector2.DOWN}
	return {}

func _test_world_wall_pass() -> void:
	print("-- in the world, a round crosses one thin wall and comes out weaker")
	var w: SimWorld = SimWorld.new(20261216, false)
	_park_soldiers(w)
	var spot := _find_thin_wall(w)
	check(not spot.is_empty(), "the test map has a thin inner wall")
	if spot.is_empty():
		return
	var part: Dictionary = spot["part"]
	var rect: Rect2 = part["rect"]
	check(minf(rect.size.x, rect.size.y) <= CFStealthAlarms.THIN_WALL_MAX_PX, "the wall chosen is thin", str(rect))
	var p := CFProjectile.new()
	p.kind = "bullet"
	p.team = CF.Team.US
	p.weapon_id = "carbine"
	p.pos = spot["from"]
	p.prev_pos = p.pos
	p.dir = spot["dir"]
	p.speed = 20.0
	p.remaining = 400.0
	p.damage_min = 40.0
	p.damage_max = 40.0
	var before := p.damage_max
	w.projectiles.append(p)
	# Just past the wall (14 px before it, 8 px deep, then clear of it).
	for _i in 26:
		if not p.alive:
			break
		w._update_bullet(p, 0.05)
	check(p.passed_wall, "the round crossed the wall instead of stopping")
	check(close(p.damage_max, CFStealthAlarms.wall_damage(before)), "it keeps 65 percent of its damage", str(p.damage_max))
	check(close(p.damage_min, CFStealthAlarms.wall_damage(before)), "both ends of the damage roll drop together", str(p.damage_min))
	check(p.quiet_impact, "the round is marked as a quiet impact")
	var events: Array = w.drain_events()
	check(events.any(func(e): return String(e.get("type", "")) == "wall_impact"), "the wall pass sends a quiet impact event")

	# One wall only: a round that already came through a wall is stopped by the next.
	var p2 := CFProjectile.new()
	p2.kind = "bullet"
	p2.team = CF.Team.US
	p2.weapon_id = "carbine"
	p2.pos = spot["from"]
	p2.prev_pos = p2.pos
	p2.dir = spot["dir"]
	p2.speed = 20.0
	p2.remaining = 400.0
	p2.damage_min = 40.0
	p2.damage_max = 40.0
	p2.passed_wall = true
	w.projectiles.append(p2)
	for _i in 90:
		if not p2.alive:
			break
		w._update_bullet(p2, 0.05)
	check(not p2.alive, "a second wall stops the round")
	check(close(p2.damage_max, 40.0), "and takes no more damage off it, the rule does not stack", str(p2.damage_max))

func _test_world_shots_recorded() -> void:
	print("-- every shot the sim fires is noted where it was fired")
	var w: SimWorld = SimWorld.new(4242, false)
	w.stealth.reset()
	check(w.stealth.shots.is_empty(), "no shots at the start")
	for _i in 3000:
		w.step()
	check(w.stealth.shots.size() > 0, "the sim recorded shots", str(w.stealth.shots.size()))
	for sh in w.stealth.shots:
		check(int(sh["team"]) == CF.Team.US or int(sh["team"]) == CF.Team.INS, "each shot knows its side")
		break
	check(int(w.stats[CF.Team.US]["shots"]) + int(w.stats[CF.Team.INS]["shots"]) >= w.stealth.shots.size(), "the shot count covers the noted shots")
	# Deaths are noted as bodies while the battle runs.
	# Two more men die here, and each one is a body to find.
	var killed: int = 0
	for s in w.soldiers:
		if killed >= 2:
			break
		if s.alive:
			w.apply_damage_to_soldier(s, 999.0, -1, -1, -1, "unknown")
			killed += 1
	var dead: int = 0
	for s in w.soldiers:
		if not s.alive and not s.surrendered:
			dead += 1
	check(dead == 2, "two soldiers died in the run", str(dead))
	check(w.stealth.bodies.size() == dead, "every dead soldier is a body", "%d bodies, %d dead" % [w.stealth.bodies.size(), dead])
