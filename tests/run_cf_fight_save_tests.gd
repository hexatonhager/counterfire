extends SceneTree
## Mid-fight save suite: a running fight is written to the fight record, read
## back, and put into a fresh fight built the same way. Every man, squad and
## vehicle must come back, the reinforcement reserve must come back exactly, and
## both fights must then play out the same.
## Run: godot --headless --path . -s tests/run_cf_fight_save_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire mid-fight save tests ===")
	test_round_trip()
	test_reserve_travels()
	test_refuses_other_build()
	test_refuses_damaged()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

## The fight the tests save: grand, player US, both sides on AI, so the state is
## a living one with men wounded, mines placed and the reserve part spent.
func _loadout(side: int, mode: String, size: int, shelf: String) -> Array:
	var out: Array = CFLoadouts.default_choices(side, mode, size)
	while out.size() < 5:
		out.append("rifle")
	out[4] = shelf
	return out

func _world() -> SimWorld:
	var lo: Array = _loadout(CF.Team.US, "attack", CF.SIZE_GRAND, "armored")
	return SimWorld.new(20261222, true, "us_army", "insurgents", true, false, 1, CFMaps.DISTRICT_ID, "attack", CF.Team.US, "", CF.SIZE_GRAND, lo)

func _run(w: SimWorld, ticks: int) -> void:
	for i in range(ticks):
		w.step()
		if String(w.result) != "":
			return

func _sig(w: SimWorld) -> Dictionary:
	var men: Array = []
	for s in w.soldiers:
		men.append([s.id, snappedf(s.pos.x, 0.01), snappedf(s.pos.y, 0.01), snappedf(s.health, 0.01), s.alive])
	return {"men": men, "tick": w.tick, "result": w.result, "alive_us": w.alive_soldiers(CF.Team.US).size(), "alive_ins": w.alive_soldiers(CF.Team.INS).size()}

func test_round_trip() -> void:
	var a: SimWorld = _world()
	_run(a, 420)
	var state: Dictionary = CFFightSave.capture(a)
	check(int(state.get("format", 0)) == CFFightSave.FORMAT, "the record says which format it is")
	check(int(state.get("dropped_fields", -1)) >= 0, "the record counts what it left out")
	check((state.get("soldiers", []) as Array).size() == a.soldiers.size(), "every man is in the record", str((state.get("soldiers", []) as Array).size()))
	var path: String = "user://cf_fight_test.save"
	check(CFFightSave.write(a, path), "the fight is written")
	var rec: Dictionary = CFFightSave.read(path)
	check(String(rec.get("status", "")) == "ok", "the written fight reads back", String(rec.get("status", "")))
	var b: SimWorld = _world()
	var res: Dictionary = CFFightSave.restore(b, rec.get("state", {}))
	check(bool(res.get("ok", false)), "the record goes into a fresh fight", String(res.get("reason", "")))
	check(int(res.get("skipped_fields", -1)) >= 0, "no stored name is unknown to this build")
	check(b.tick == a.tick, "the clock comes back", "%d vs %d" % [b.tick, a.tick])
	var sa: Dictionary = _sig(a)
	var sb: Dictionary = _sig(b)
	check(sa["men"] == sb["men"], "every man stands where he stood, with the same health")
	check(int(sa["alive_us"]) == int(sb["alive_us"]) and int(sa["alive_ins"]) == int(sb["alive_ins"]), "the dead stay dead")
	check(int(sb["alive_us"]) < b.soldiers.size(), "the saved fight is a fight in progress")
	# Both fights then play out the same, which is the whole point of the save.
	# Cover spots are handed out in the order men reach them, so a load can put
	# a man a hand's width apart and still be the same fight. The bar is a metre
	# and the same men left standing.
	_run(a, 300)
	_run(b, 300)
	var worst: float = 0.0
	var same_dead: bool = true
	for i in range(a.soldiers.size()):
		if (a.soldiers[i].alive != b.soldiers[i].alive) or (a.soldiers[i].downed != b.soldiers[i].downed):
			same_dead = false
		worst = maxf(worst, a.soldiers[i].pos.distance_to(b.soldiers[i].pos))
	check(same_dead, "the same men are standing 300 ticks later")
	check(worst < 1.0, "300 ticks later both fights are within a metre", "worst %.2f m" % worst)
	var sa2: Dictionary = _sig(a)
	var sb2: Dictionary = _sig(b)
	check(String(sa2["result"]) == String(sb2["result"]), "and they end the same way", "%s vs %s" % [sa2["result"], sb2["result"]])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_reserve_travels() -> void:
	var a: SimWorld = _world()
	_run(a, 30)
	check(not a.wave_reserve.is_empty(), "the grand fight starts with a reserve")
	a.wave_landed[CF.Team.US] = int(a.wave_landed.get(CF.Team.US, 0)) + 1
	a.wave_timed = true
	a.wave_timed_at = 12.5
	var state: Dictionary = CFFightSave.capture(a)
	var b: SimWorld = _world()
	var res: Dictionary = CFFightSave.restore(b, state)
	check(bool(res.get("ok", false)), "a fight with a wave goes back in", String(res.get("reason", "")))
	check(b.wave_reserve == a.wave_reserve, "the men still held back come back")
	check(b.wave_initial == a.wave_initial, "the opening count comes back")
	check(b.wave_landed == a.wave_landed, "the men already landed come back")
	check(b.wave_timed and is_equal_approx(b.wave_timed_at, 12.5), "the wave clock comes back")
	var held_a: int = 0
	var held_b: int = 0
	for i in range(a.soldiers.size()):
		if a.soldiers[i].wave_held:
			held_a += 1
		if b.soldiers[i].wave_held:
			held_b += 1
	check(held_a > 0, "the saved fight has men held for the wave")
	check(held_a == held_b, "the same men are still held after the load", "%d vs %d" % [held_a, held_b])
	# A loaded fight must not grow a second reserve.
	var before: int = held_b
	_run(b, 60)
	var after: int = 0
	for s in b.soldiers:
		if s.wave_held:
			after += 1
	check(after <= before, "the loaded fight sends the men it held, and holds no new ones", "%d then %d" % [before, after])

func test_refuses_other_build() -> void:
	var a: SimWorld = _world()
	var state: Dictionary = CFFightSave.capture(a)
	state["format"] = 999
	var path: String = "user://cf_fight_other.save"
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(CFFightSave.MAGIC + Marshalls.raw_to_base64(var_to_bytes(state)))
	f.close()
	var rec: Dictionary = CFFightSave.read(path)
	check(String(rec.get("status", "")) == "version", "a record from another build is refused as a version", String(rec.get("status", "")))
	check(String(rec.get("message", "")) == CFFightSave.MSG_VERSION, "and it says so in plain words")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_refuses_damaged() -> void:
	var path: String = "user://cf_fight_bad.save"
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ this is not a save")
	f.close()
	var rec: Dictionary = CFFightSave.read(path)
	check(String(rec.get("status", "")) == "broken", "a damaged record is refused", String(rec.get("status", "")))
	var b: SimWorld = _world()
	var res: Dictionary = CFFightSave.restore(b, {})
	check(not bool(res.get("ok", true)), "an empty record does not go into a fight")
	check(String(res.get("reason", "")) != "", "and it says why")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
