extends SceneTree
## Checks the last force kept per map: saved with the game settings, restored when
## the picker opens on that map, cleared back to the default force, and an old
## save with no map loadouts that still loads and never crashes.

var fails: int = 0
var checks: int = 0
const TMP_PATH: String = "user://cf_loadout_recall_test.cfg"

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _slots(side: int, size: int) -> Array:
	return CFLoadouts.slots(side, "firefight", size)

func _defaults(side: int, size: int) -> Array:
	return CFLoadouts.default_choices(side, "firefight", size)

## Clean the test save file before and after each case.
func _fresh_settings() -> CFGameSettings:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH) + CFGameSettings.BAK_SUFFIX)
	var s: CFGameSettings = CFGameSettings.new()
	s.load_from(TMP_PATH)
	return s

## A force with scopes and gear, saved for one map, reads back the same.
func test_save_and_restore() -> void:
	var s: CFGameSettings = _fresh_settings()
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var picks: Array = ["special_forces", "rifle", "recon", "heavy", "mrap"]
	var fitted: Array = [
		{"scope": "thermal", "gear": "bipod"},
		{"scope": "acog", "gear": "laser"},
		{"scope": "thermal", "gear": "off"},
		{"scope": "sight", "gear": "mount"},
		{},
	]
	check(not CFLoadoutRecall.has(s, CFMaps.TEST_ID), "a new save remembers no map")
	check(CFLoadoutRecall.save(s, CFMaps.TEST_ID, picks, fitted), "the force saves")
	check(CFLoadoutRecall.has(s, CFMaps.TEST_ID), "the Test map now remembers a force")
	check(not CFLoadoutRecall.has(s, CFMaps.GRAND_ID), "another map remembers nothing")
	# Read the file back on a new settings object, as a restart would.
	var s2: CFGameSettings = CFGameSettings.new()
	s2.load_from(TMP_PATH)
	check(CFLoadoutRecall.has(s2, CFMaps.TEST_ID), "the force survives a reload")
	var store: Dictionary = CFLoadoutRecall.stored(s2, CFMaps.TEST_ID)
	check(store["choices"] == picks, "the squads read back unchanged", str(store["choices"]))
	check(int(store["spend"]) == CFSquadBudget.spend(slots, picks), "the stored spend is the force's own spend", str(store["spend"]))
	check(int(store["spend"]) == 11 + 4 + 4 + 12 + 7, "the stored spend counts every squad", str(store["spend"]))
	# Restoring into the same picker gives the force and the attachments.
	var r: Dictionary = CFLoadoutRecall.restore(s2, CFMaps.TEST_ID, slots, _defaults(CF.Team.US, CF.SIZE_GRAND))
	check(bool(r["restored"]), "the picker restores the force")
	check(r["choices"] == picks, "the restored squads match the saved force", str(r["choices"]))
	check(int(r["spend"]) == int(store["spend"]), "the restored spend matches")
	var att: Array = r["attachments"]
	check(String((att[0] as Dictionary)["scope"]) == "thermal", "the restored special forces keep the thermal scope")
	check(String((att[0] as Dictionary)["gear"]) == "bipod", "the restored special forces keep the bipod")
	check(String((att[1] as Dictionary)["scope"]) == "acog", "the restored rifle squad keeps the ACOG")
	check(String((att[3] as Dictionary)["gear"]) == "mount", "the restored heavy squad keeps the mount")
	check((att[4] as Dictionary).is_empty(), "the armour slot restores no attachment entry")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))

## Each map keeps its own force, and a second save on a map replaces the first.
func test_one_force_per_map() -> void:
	var s: CFGameSettings = _fresh_settings()
	var slots_g: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var slots_s: Array = _slots(CF.Team.US, CF.SIZE_SKIRMISH)
	CFLoadoutRecall.save(s, CFMaps.GRAND_ID, ["assault", "heavy", "rifle", "rifle", "tank_mrap"], [{"scope": "iron", "gear": "sling"}, {}, {}, {}, {}])
	CFLoadoutRecall.save(s, CFMaps.DISTRICT_ID, ["rifle", "recon", "rifle", "rifle", "tank_only"], [])
	check(CFLoadoutRecall.has(s, CFMaps.GRAND_ID) and CFLoadoutRecall.has(s, CFMaps.DISTRICT_ID), "two maps keep two forces")
	var rg: Dictionary = CFLoadoutRecall.restore(s, CFMaps.GRAND_ID, slots_g, _defaults(CF.Team.US, CF.SIZE_GRAND))
	var rd: Dictionary = CFLoadoutRecall.restore(s, CFMaps.DISTRICT_ID, slots_g, _defaults(CF.Team.US, CF.SIZE_GRAND))
	check(rg["choices"] != rd["choices"], "the two maps restore their own squads")
	check(String((rg["choices"] as Array)[0]) == "assault", "Grand Citadel restores the assault squad")
	check(String((rd["choices"] as Array)[0]) == "rifle", "Old District restores its own first squad")
	check(String(((rg["attachments"] as Array)[0] as Dictionary)["scope"]) == "iron", "Grand Citadel restores its own scope")
	check(CFSquadAttachments.all_off("rifle", (rd["attachments"] as Array)[0]), "Old District restores nothing fitted")
	# A second force on the same map replaces the first.
	CFLoadoutRecall.save(s, CFMaps.DISTRICT_ID, ["recon", "rifle", "rifle", "rifle", "tank_only"], [{"scope": "thermal", "gear": "off"}, {}, {}, {}, {}])
	var rd2: Dictionary = CFLoadoutRecall.restore(s, CFMaps.DISTRICT_ID, slots_g, _defaults(CF.Team.US, CF.SIZE_GRAND))
	check(String((rd2["choices"] as Array)[0]) == "recon", "the newer force on a map wins")
	check(String(((rd2["attachments"] as Array)[0] as Dictionary)["scope"]) == "thermal", "the newer scope wins")
	# Restoring on a small map gives a force that fits the small map's slots.
	var rs: Dictionary = CFLoadoutRecall.restore(s, CFMaps.DISTRICT_ID, slots_s, _defaults(CF.Team.US, CF.SIZE_SKIRMISH))
	check(bool(rs["restored"]), "the force restores on another battle size")
	check((rs["choices"] as Array).size() == 1, "one row on a small map")
	check(String((rs["choices"] as Array)[0]) == "recon", "the shared row keeps its squad")
	check(CFSquadBudget.within_budget(CFSquadBudget.budget_for_map(CFMaps.DISTRICT_ID), slots_s, rs["choices"]), "the restored force fits the map's budget")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))

## A force kept by one picker does not fill another picker on the same map: a map
## fought as Attack leaves the Defense picker on its own force.
func test_force_key() -> void:
	var s: CFGameSettings = _fresh_settings()
	var slots_g: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var attack_key: String = CFLoadouts.loadout_key(CF.Team.US, "attack", CF.SIZE_GRAND)
	var defense_key: String = CFLoadouts.loadout_key(CF.Team.US, "defense", CF.SIZE_GRAND)
	CFLoadoutRecall.save(s, CFMaps.GRAND_ID, ["assault", "rifle", "at", "rifle", "tank_mrap"], [], attack_key)
	var same: Dictionary = CFLoadoutRecall.restore(s, CFMaps.GRAND_ID, slots_g, _defaults(CF.Team.US, CF.SIZE_GRAND), attack_key)
	check(bool(same["restored"]), "the same picker gets the force back")
	check(String((same["choices"] as Array)[0]) == "assault", "the same picker gets its own squads")
	var other: Dictionary = CFLoadoutRecall.restore(s, CFMaps.GRAND_ID, slots_g, _defaults(CF.Team.US, CF.SIZE_GRAND), defense_key)
	check(not bool(other["restored"]), "the Defense picker is left alone")
	check(other["choices"] == _defaults(CF.Team.US, CF.SIZE_GRAND), "the Defense picker opens on its default force")
	check(String(CFLoadoutRecall.stored(s, CFMaps.GRAND_ID).get("key", "")) == attack_key, "the store names the picker it came from")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))

## A stored kind the picker does not offer, or a broken entry, falls back to the
## default force without an error.
func test_bad_store_falls_back() -> void:
	var s: CFGameSettings = _fresh_settings()
	s.map_loadouts[CFMaps.TEST_ID] = {"choices": ["no_such_kind", "heavy"], "attachments": [{"scope": "bogus"}, "junk"], "spend": 9999}
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var r: Dictionary = CFLoadoutRecall.restore(s, CFMaps.TEST_ID, slots, _defaults(CF.Team.US, CF.SIZE_GRAND))
	check(bool(r["restored"]), "a stored force is still read")
	check(String((r["choices"] as Array)[0]) == "rifle", "an unknown kind reads as the default squad", str(r["choices"]))
	check(String((r["choices"] as Array)[1]) == "heavy", "a known kind is kept")
	check(String(((r["attachments"] as Array)[0] as Dictionary).get("scope", "off")) == "off", "a bogus scope reads as off")
	check(CFSquadAttachments.all_off("rifle", (r["attachments"] as Array)[0]), "a broken attachment row carries nothing")
	check(int(r["spend"]) == CFSquadBudget.spend(slots, r["choices"]), "the spend is worked out from the picks again")
	check(int(r["spend"]) < 9999, "the stored spend number is never trusted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))

## CLEAR forgets the map's force and puts the default force back.
func test_clear() -> void:
	var s: CFGameSettings = _fresh_settings()
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var defs: Array = _defaults(CF.Team.US, CF.SIZE_GRAND)
	CFLoadoutRecall.save(s, CFMaps.TEST_ID, ["special_forces", "rifle", "recon", "heavy", "tank_only"], [{"scope": "thermal", "gear": "bipod"}, {}, {}, {}, {}])
	check(CFLoadoutRecall.has(s, CFMaps.TEST_ID), "the force is kept before the clear")
	check(CFLoadoutRecall.clear(s, CFMaps.TEST_ID), "the clear saves")
	check(not CFLoadoutRecall.has(s, CFMaps.TEST_ID), "the map forgets its force")
	var s2: CFGameSettings = CFGameSettings.new()
	s2.load_from(TMP_PATH)
	check(not CFLoadoutRecall.has(s2, CFMaps.TEST_ID), "the clear survives a reload")
	var r: Dictionary = CFLoadoutRecall.restore(s2, CFMaps.TEST_ID, slots, defs)
	check(not bool(r["restored"]), "the picker no longer restores a force")
	check(r["choices"] == defs, "the picker opens on the default force", str(r["choices"]))
	check(CFSquadAttachments.all_off("rifle", (r["attachments"] as Array)[0]), "the default force carries nothing fitted")
	check(CFLoadoutRecall.status_text(23) == "LAST FORCE FOR THIS MAP  ·  23 POINTS", "the status line", CFLoadoutRecall.status_text(23))
	check(CFLoadoutRecall.clear_word() == "CLEAR", "the clear word")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))

## An old save file, written before map loadouts existed, loads with an empty
## store and the picker opens on the default force.
func test_old_save() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "sound_enabled", true)
	cfg.set_value("audio", "radio_enabled", true)
	cfg.set_value("audio", "volume", 0.5)
	cfg.set_value("mission", "ai_difficulty", 2)
	cfg.set_value("missions", "completed", ["first_contact"])
	cfg.set_value("loadouts", "saved", {"us_firefight_skirmish": ["assault"]})
	check(cfg.save(TMP_PATH) == OK, "the old save file is written")
	check(not FileAccess.file_exists(TMP_PATH) or not FileAccess.get_file_as_string(TMP_PATH).contains("maps"), "the old file has no maps entry")
	var s: CFGameSettings = CFGameSettings.new()
	s.load_from(TMP_PATH)
	check(s.ai_difficulty == 2, "the old settings still load")
	check(s.saved_loadouts.has("us_firefight_skirmish"), "the old saved loadout still loads")
	check(s.map_loadouts.is_empty(), "the old save loads an empty map store")
	check(not CFLoadoutRecall.has(s, CFMaps.TEST_ID), "no map is remembered from the old save")
	var slots: Array = _slots(CF.Team.US, CF.SIZE_SKIRMISH)
	var defs: Array = _defaults(CF.Team.US, CF.SIZE_SKIRMISH)
	var r: Dictionary = CFLoadoutRecall.restore(s, CFMaps.TEST_ID, slots, defs)
	check(not bool(r["restored"]), "the picker opens on the default force from an old save")
	check(r["choices"] == defs, "the default squads are used")
	# A broken maps entry in the file also loads clean.
	var cfg2: ConfigFile = ConfigFile.new()
	cfg2.set_value("loadouts", "maps", {"test": "not a dictionary", "grand": {"choices": "bad", "attachments": 7, "spend": "x"}})
	cfg2.save(TMP_PATH)
	var s2: CFGameSettings = CFGameSettings.new()
	s2.load_from(TMP_PATH)
	check(s2.map_loadouts.has("grand"), "a well named map with bad fields still loads")
	check(String(s2.map_loadouts.get("test", "")).is_empty() or not (s2.map_loadouts.get("test", null) is Dictionary), "a map with a broken entry is dropped")
	var r2: Dictionary = CFLoadoutRecall.restore(s2, CFMaps.GRAND_ID, _slots(CF.Team.US, CF.SIZE_GRAND), _defaults(CF.Team.US, CF.SIZE_GRAND))
	check(r2["choices"] == _defaults(CF.Team.US, CF.SIZE_GRAND), "a broken stored force reads as the default force", str(r2["choices"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))

## The picker opens on the remembered force and the CLEAR action puts the
## default force back. The controller is read from its source, as the picker
## suites do.
func test_picker_wiring() -> void:
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("CFLoadoutRecall.restore("), "the picker opens with the remembered force")
	check(main_src.contains("\"loadout_recall_clear\""), "the CLEAR action is wired")
	check(main_src.contains("CFLoadoutRecall.save("), "a deployed force is remembered for its map")
	check(main_src.contains("CFLoadoutRecall.clear("), "CLEAR forgets the map's force")
	check(main_src.contains("\"loadout_recall_restored\""), "the picker state says a force was restored")
	var ui_src: String = CFUiSource.text()
	check(ui_src.contains("CFLoadoutRecall.status_text("), "the picker shows the remembered force line")
	check(ui_src.contains("\"loadout_recall_clear\""), "the CLEAR word is tappable")
	check(ui_src.contains("CFLoadoutRecall.clear_word()"), "the CLEAR word comes from the recall module")

func _init() -> void:
	test_save_and_restore()
	test_one_force_per_map()
	test_force_key()
	test_bad_store_falls_back()
	test_clear()
	test_old_save()
	test_picker_wiring()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
