extends SceneTree
## Mission smoke suite: every mission in the beta list is started through main's
## real start path, played for 600 ticks with the AI on, then saved and loaded.
## Nothing here changes the game. The point is that one long battle per mission
## runs clean, and the save that comes back out holds the same battle.
## Run: godot --headless --path . -s res://tests/run_cf_mission_smoke_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

const TICKS: int = 600
const TEST_PATH: String = "user://cf_mission_smoke.dat"

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _rm(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _men(w: SimWorld, team: int) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s != null and s.team == team:
			n += 1
	return n

## Alive men on a side, the number the victory check reads.
func _alive(w: SimWorld, team: int) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s != null and s.team == team and s.alive:
			n += 1
	return n

func test_mission(m: Dictionary) -> void:
	var id: String = String(m["id"])
	var label: String = String(m["name"])
	main._to_menu()
	main._start_mission(id)
	await process_frame
	check(main.screen == "battle", "%s starts a battle" % label, String(main.screen))
	var w: SimWorld = main.world
	check(w != null, "%s builds a world" % label)
	if w == null:
		return
	check(w.mission_id == id, "%s carries its own mission id, not %s" % [label, w.mission_id])
	check(w.objectives.size() > 0, "%s has at least one objective" % label, str(w.objectives.size()))
	var us0: int = _men(w, CF.Team.US)
	var ins0: int = _men(w, CF.Team.INS)
	check(us0 > 0 and ins0 > 0, "%s fields both sides" % label, "%d vs %d" % [us0, ins0])
	var tick0: int = w.tick
	for i in range(TICKS):
		w.step()
		if w.mission_complete:
			break
	check(w.tick >= tick0 + 1, "%s steps its tick" % label, "%d -> %d" % [tick0, w.tick])
	check(w.tick - tick0 <= TICKS, "%s never steps past its own count" % label, str(w.tick - tick0))
	print("MISSION  %s: %d ticks, complete %s" % [id, w.tick - tick0, str(w.mission_complete)])
	var us1: int = _alive(w, CF.Team.US)
	var ins1: int = _alive(w, CF.Team.INS)
	check(us1 + ins1 > 0, "%s still has men on the field after %d ticks" % [label, w.tick - tick0], "%d vs %d" % [us1, ins1])
	check(us1 <= us0 and ins1 <= ins0, "%s loses no man twice" % label, "%d/%d then %d/%d" % [us0, ins0, us1, ins1])
	# The save the game writes at the end of a mission, read back whole.
	var tick_at_save: int = w.tick
	var objs: int = w.objectives.size()
	var complete: bool = w.mission_complete
	check(w.save_game(TEST_PATH), "%s writes a save" % label)
	# A bare world of the same shape, then the save read into it.
	var back: SimWorld = SimWorld.new(1, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [], [])
	check(bool(back.load_game(TEST_PATH)), "%s reads its save back" % label)
	check(back.tick == tick_at_save, "%s save keeps the tick" % label, "%d vs %d" % [back.tick, tick_at_save])
	check(back.objectives.size() == objs, "%s save keeps its objectives" % label, "%d vs %d" % [back.objectives.size(), objs])
	check(_men(back, CF.Team.US) == us0 and _men(back, CF.Team.INS) == ins0, "%s save keeps every man" % label, "%d/%d vs %d/%d" % [_men(back, CF.Team.US), _men(back, CF.Team.INS), us0, ins0])
	check(back.mission_id == id, "%s save keeps the mission" % label, back.mission_id)
	check(back.mission_complete == complete, "%s save keeps the mission result" % label, "%s vs %s" % [str(back.mission_complete), str(complete)])
	check(back.battle_size == w.battle_size, "%s save keeps the battle size" % label, str(back.battle_size))
	_rm(TEST_PATH)
	main._to_menu()

func test_every_mission_is_in_the_list() -> void:
	var ids: Array = []
	for m in CFMissions.all():
		ids.append(String(m["id"]))
	check(ids.size() >= 4, "the beta has at least four missions", str(ids))
	for want in ["first_contact", "hold_the_line", "valley_push", "valley_ambush"]:
		check(ids.has(want), "the mission list still holds %s" % want, str(ids))

func _initialize() -> void:
	print("=== Counterfire mission smoke tests ===")
	_rm(TEST_PATH)
	test_every_mission_is_in_the_list()
	main = load("res://main.gd").new()
	main.shot_mode = true
	get_root().add_child(main)
	await process_frame
	for m in CFMissions.all():
		await test_mission(m)
	_rm(TEST_PATH)
	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
