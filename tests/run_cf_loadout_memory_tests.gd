extends SceneTree
## Loadout memory tests.
## Run: godot --headless --path . -s tests/run_cf_loadout_memory_tests.gd
##
## Checks that the plan screen starts on the set saved for a mission type, that
## a pick survives a save and a reload, that a set from an older build with an
## unknown attachment id falls back to the default, that two mission types keep
## separate picks, and that a locked part is never stored.

var passed: int = 0
var failed: int = 0
var failures: Array = []

var _tmp_dir: String = "user://test_loadout_memory"

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

func _fresh_settings(path: String) -> CFGameSettings:
	var s: CFGameSettings = CFGameSettings.new()
	s.load_from(path)
	s.save_path = path
	return s

func _initialize() -> void:
	print("=== Counterfire loadout memory tests ===")
	DirAccess.make_dir_recursive_absolute(_tmp_dir)
	test_first_open_is_default()
	test_save_and_reopen()
	test_old_build_unknown_part_falls_back()
	test_two_mission_types_stay_separate()
	test_locked_part_is_never_stored()
	test_reset_clears_memory()
	test_main_plan_opens_on_saved_set()
	test_main_plan_stores_on_start()
	test_weapon_stats_untouched()
	print("CHECKS: %d  FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)

# ---------------------------------------------------------------------------
# Data layer
# ---------------------------------------------------------------------------

func test_first_open_is_default() -> void:
	var path: String = _tmp_dir + "/fresh.cfg"
	DirAccess.remove_absolute(path)
	var s: CFGameSettings = _fresh_settings(path)
	check(not CFLoadoutMemory.has_saved(s, "first_contact"), "a fresh settings file has nothing saved for a mission type")
	var set1: Dictionary = CFLoadoutMemory.recall(s, "first_contact")
	check(set1 == CFAttachments.defaults(), "the first open shows the plain defaults", str(set1))
	check(CFLoadoutMemory.recall(s, "").size() == CFAttachments.SLOT_IDS.size(), "a custom game with no mission id also opens on defaults")
	check(FileAccess.file_exists(path) == false, "reading the memory writes no file")

func test_save_and_reopen() -> void:
	var path: String = _tmp_dir + "/save.cfg"
	DirAccess.remove_absolute(path)
	var s: CFGameSettings = _fresh_settings(path)
	s.unlock_all_parts = true
	var pick: Dictionary = CFAttachments.defaults()
	pick["optic"] = "optic_scope2"
	pick["muzzle"] = "muzzle_brake"
	pick["mag"] = "mag_ext"
	check(CFLoadoutMemory.remember(s, "hold_the_line", pick), "saving the pick writes the settings file")
	check(CFLoadoutMemory.has_saved(s, "hold_the_line"), "the mission type now has a set saved")
	var same: Dictionary = CFLoadoutMemory.recall(s, "hold_the_line")
	check(String(same["optic"]) == "optic_scope2" and String(same["muzzle"]) == "muzzle_brake" and String(same["mag"]) == "mag_ext", "the saved pick comes straight back", str(same))
	# Reload from the file, as an app restart does.
	var again: CFGameSettings = _fresh_settings(path)
	var after: Dictionary = CFLoadoutMemory.recall(again, "hold_the_line")
	check(String(after["optic"]) == "optic_scope2" and String(after["muzzle"]) == "muzzle_brake" and String(after["mag"]) == "mag_ext", "the pick survives a save and a reload", str(after))
	check(after == same, "the reloaded set matches the saved set slot for slot", str(after))

func test_old_build_unknown_part_falls_back() -> void:
	var path: String = _tmp_dir + "/old.cfg"
	DirAccess.remove_absolute(path)
	# A save written by an older build: one slot names a part this build lost.
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("plan_memory", "by_mission", {
		"valley_push": {"optic": "optic_thermal", "muzzle": "muzzle_suppressor", "under": "under_grip", "mag": "mag_ext", "stock": "stock_light", "rail": "rail_nightvision"}
	})
	check(cfg.save(path) == OK, "the old build save file is written")
	var s: CFGameSettings = _fresh_settings(path)
	check(CFLoadoutMemory.has_saved(s, "valley_push"), "the old build set is still found for its mission type")
	var got: Dictionary = CFLoadoutMemory.recall(s, "valley_push")
	check(String(got["optic"]) == CFAttachments.default_choice("optic"), "an unknown attachment id falls back to the slot default", str(got["optic"]))
	check(String(got["rail"]) == CFAttachments.default_choice("rail"), "a second unknown id also falls back", str(got["rail"]))
	check(String(got["muzzle"]) == "muzzle_suppressor" or String(got["muzzle"]) == CFAttachments.default_choice("muzzle"), "a known id is kept when it is open, else it falls back", str(got["muzzle"]))
	check(got.size() == CFAttachments.SLOT_IDS.size(), "the set still holds every slot after the fallback", str(got.size()))
	# A saved value of the wrong shape is ignored, not crashed on.
	var broken: ConfigFile = ConfigFile.new()
	broken.set_value("plan_memory", "by_mission", {"valley_ambush": "not a dictionary"})
	broken.save(path)
	var s2: CFGameSettings = _fresh_settings(path)
	check(CFLoadoutMemory.recall(s2, "valley_ambush") == CFAttachments.defaults(), "a broken entry falls back to the defaults")

func test_two_mission_types_stay_separate() -> void:
	var path: String = _tmp_dir + "/two.cfg"
	DirAccess.remove_absolute(path)
	var s: CFGameSettings = _fresh_settings(path)
	s.unlock_all_parts = true
	var a: Dictionary = CFAttachments.defaults()
	a["optic"] = "optic_scope2"
	a["stock"] = "stock_light"
	var b: Dictionary = CFAttachments.defaults()
	b["optic"] = "optic_scope4"
	b["mag"] = "mag_ext"
	b["rail"] = "rail_light"
	CFLoadoutMemory.remember(s, "first_contact", a)
	CFLoadoutMemory.remember(s, "valley_push", b)
	var ra: Dictionary = CFLoadoutMemory.recall(s, "first_contact")
	var rb: Dictionary = CFLoadoutMemory.recall(s, "valley_push")
	check(String(ra["optic"]) == "optic_scope2" and String(ra["mag"]) == "mag_std", "the first mission type keeps its own pick", str(ra))
	check(String(rb["optic"]) == "optic_scope4" and String(rb["mag"]) == "mag_ext", "the second mission type keeps its own pick", str(rb))
	var reloaded: CFGameSettings = _fresh_settings(path)
	check(String(CFLoadoutMemory.recall(reloaded, "first_contact")["optic"]) == "optic_scope2" and String(CFLoadoutMemory.recall(reloaded, "valley_push")["optic"]) == "optic_scope4", "both picks survive a reload and stay separate")
	check(not CFLoadoutMemory.has_saved(s, "hold_the_line"), "a third mission type with nothing saved is untouched", str(s.plan_memory.keys()))

func test_locked_part_is_never_stored() -> void:
	var path: String = _tmp_dir + "/locked.cfg"
	DirAccess.remove_absolute(path)
	var s: CFGameSettings = _fresh_settings(path)
	s.unlock_all_parts = false
	var pick: Dictionary = CFAttachments.defaults()
	pick["optic"] = "optic_scope4"
	pick["muzzle"] = "muzzle_suppressor"
	CFLoadoutMemory.remember(s, "first_contact", pick)
	var got: Dictionary = CFLoadoutMemory.recall(s, "first_contact")
	check(String(got["optic"]) == CFAttachments.default_choice("optic"), "a locked optic is stored as the slot default", str(got["optic"]))
	check(String(got["muzzle"]) == CFAttachments.default_choice("muzzle"), "a locked muzzle part is stored as the slot default", str(got["muzzle"]))
	check(String(s.plan_memory["first_contact"]["optic"]) == CFAttachments.default_choice("optic"), "the stored dictionary itself holds no locked part")
	s.unlock_all_parts = true
	var open: Dictionary = CFLoadoutMemory.recall(s, "first_contact")
	check(String(open["optic"]) == CFAttachments.default_choice("optic"), "turning the dev switch on later does not bring the locked pick back", str(open["optic"]))

func test_reset_clears_memory() -> void:
	var path: String = _tmp_dir + "/reset.cfg"
	DirAccess.remove_absolute(path)
	var s: CFGameSettings = _fresh_settings(path)
	var pick: Dictionary = CFAttachments.defaults()
	pick["mag"] = "mag_ext"
	CFLoadoutMemory.remember(s, "first_contact", pick)
	s.reset_loadouts()
	check(s.plan_memory.is_empty(), "the loadout reset also clears the saved plan picks")
	s.save_to(path)
	var again: CFGameSettings = _fresh_settings(path)
	check(again.plan_memory.is_empty(), "the cleared picks stay cleared after a reload")
	check(CFLoadoutMemory.recall(again, "first_contact") == CFAttachments.defaults(), "the cleared mission type opens on the defaults again")

# ---------------------------------------------------------------------------
# Main screen
# ---------------------------------------------------------------------------

func test_main_plan_opens_on_saved_set() -> void:
	var backup: String = _save_backup()
	var s: CFGameSettings = CFGameSettings.new()
	s.unlock_all_parts = true
	var pick: Dictionary = CFAttachments.defaults()
	pick["optic"] = "optic_scope2"
	pick["under"] = "under_laser"
	CFLoadoutMemory.remember(s, "first_contact", pick)
	var m: Node = load("res://main.gd").new()
	m.settings = s
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "first_contact")
	check(String(m.plan_attachments["optic"]) == "optic_scope2", "the mission brief already shows the saved optic", str(m.plan_attachments))
	_main_ui(m, "plan_open")
	check(m.menu_page == "plan", "the plan screen opens from the mission brief")
	check(String(m.plan_attachments["optic"]) == "optic_scope2", "the plan screen opens on the saved optic for this mission type", str(m.plan_attachments))
	check(String(m.plan_attachments["under"]) == "under_laser", "the plan screen opens on the saved underbarrel too", str(m.plan_attachments))
	_main_ui(m, "plan_back")
	_main_ui(m, "mission_select", "valley_push")
	_main_ui(m, "plan_open")
	check(m.plan_attachments == CFAttachments.defaults(), "a mission type with nothing saved opens on the defaults", str(m.plan_attachments))
	_main_ui(m, "plan_back")
	_main_ui(m, "mission_select", "first_contact")
	_main_ui(m, "plan_open")
	check(String(m.plan_attachments["optic"]) == "optic_scope2", "coming back to the first mission type shows its own pick again", str(m.plan_attachments))
	m.free()
	_save_restore(backup)

func test_main_plan_stores_on_start() -> void:
	var backup: String = _save_backup()
	var s: CFGameSettings = CFGameSettings.new()
	s.unlock_all_parts = true
	var m: Node = load("res://main.gd").new()
	m.settings = s
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "hold_the_line")
	_main_ui(m, "plan_open")
	check(not CFLoadoutMemory.has_saved(s, "hold_the_line"), "nothing is saved for the mission type before the start")
	_main_ui(m, "plan_slot", "mag")
	_main_ui(m, "plan_step", ["mag", 1])
	var chosen: String = String(m.plan_attachments["mag"])
	check(chosen == "mag_ext", "the player can still change a part on the plan screen", chosen)
	check(not CFLoadoutMemory.has_saved(s, "hold_the_line"), "a change alone does not save the pick yet")
	m._start_mission("hold_the_line")
	check(CFLoadoutMemory.has_saved(s, "hold_the_line"), "starting the mission saves the pick for that mission type")
	var again: Dictionary = CFLoadoutMemory.recall(s, "hold_the_line")
	check(String(again["mag"]) == "mag_ext", "the saved set holds the part the player picked", str(again))
	check(String(m.battle_attachments["mag"]) == "mag_ext", "the battle still starts with the picked part", str(m.battle_attachments))
	var reopened: Node = load("res://main.gd").new()
	reopened.settings = s
	reopened.shot_mode = false
	reopened._to_menu()
	_main_ui(reopened, "mission_select", "hold_the_line")
	_main_ui(reopened, "plan_open")
	check(String(reopened.plan_attachments["mag"]) == "mag_ext", "the next visit to the plan opens on the part just used", str(reopened.plan_attachments))
	m.free()
	reopened.free()
	_save_restore(backup)

## Keep the machine's own settings file safe while a main-screen test saves.
func _save_backup() -> String:
	var path: String = CFGameSettings.DEFAULT_PATH
	var backup: String = path + ".test-bak"
	DirAccess.remove_absolute(backup)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, backup)
	return backup

func _save_restore(backup: String) -> void:
	var path: String = CFGameSettings.DEFAULT_PATH
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(backup):
		DirAccess.copy_absolute(backup, path)
		DirAccess.remove_absolute(backup)

func test_weapon_stats_untouched() -> void:
	# The job records a pick only. The weapon data and the stat lookups stay as
	# they were, and only the brief and the plan read the memory.
	var src: String = FileAccess.get_file_as_string("res://data/weapons.gd")
	check(not src.contains("CFLoadoutMemory") and not src.contains("plan_memory"), "the weapon data does not read the loadout memory")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("CFLoadoutMemory.recall") and main_src.contains("CFLoadoutMemory.remember"), "the plan screen reads and writes the memory")
	var attach_src: String = FileAccess.get_file_as_string("res://data/attachments.gd")
	check(not attach_src.contains("plan_memory") and not attach_src.contains("CFLoadoutMemory"), "the attachment table itself stores no saved pick")
