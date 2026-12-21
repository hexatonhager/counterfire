extends SceneTree
## Attachment unlock rule tests.
## Run: godot --headless --path . -s tests/run_cf_attach_unlock_tests.gd
##
## Checks the unlock rules, the reason lines, the save file, the dev switch in
## settings, that a locked part is never picked, and that the plan screen owns
## the padlock and the reason line.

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

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

func _initialize() -> void:
	print("=== Counterfire attachment unlock tests ===")
	test_rules_cover_every_locked_part()
	test_reason_lines()
	test_earned_parts()
	test_settings_default_and_sync()
	test_save_keeps_state()
	test_dev_switch()
	test_sanitize_choice()
	test_main_plan_refuses_locked()
	test_main_start_carries_no_locked_part()
	test_side_lines_and_padlock()
	test_settings_sheet_fits()
	test_per_weapon_lists()
	test_per_weapon_plan()
	test_art_id_maps()
	print("CHECKS: %d  FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)

# ---------------------------------------------------------------------------
# Rules
# ---------------------------------------------------------------------------

func test_rules_cover_every_locked_part() -> void:
	check(CFAttachmentUnlocks.parts_without_rule().is_empty(), "every locked part has an unlock rule", str(CFAttachmentUnlocks.parts_without_rule()))
	check(CFAttachmentUnlocks.RULES.size() == 8, "eight locked parts have a rule", str(CFAttachmentUnlocks.RULES.size()))
	var locked: int = 0
	for pid in CFAttachments.PARTS.keys():
		if CFAttachments.is_locked(String(pid)):
			locked += 1
			check(CFAttachmentUnlocks.has_rule(String(pid)), "%s has a rule" % pid)
	check(locked == 8, "eight parts start locked", str(locked))
	var missions_ok: bool = true
	var bad: String = ""
	for pid in CFAttachmentUnlocks.RULES.keys():
		var mid: String = CFAttachmentUnlocks.required_mission(String(pid))
		if not CFMissions.has_mission(mid) or CFAttachmentUnlocks.mission_number(mid) <= 0:
			missions_ok = false
			bad = String(pid) + " -> " + mid
	check(missions_ok, "every rule names a mission that is in the campaign list", bad)
	# Every mission in the list opens at least one part.
	for i in range(CFMissions.all().size()):
		var mid: String = String((CFMissions.all()[i] as Dictionary)["id"])
		var found: bool = false
		for pid in CFAttachmentUnlocks.RULES.keys():
			if CFAttachmentUnlocks.required_mission(String(pid)) == mid:
				found = true
		check(found, "mission %d opens at least one part" % (i + 1), mid)
	check(not CFAttachmentUnlocks.has_rule("optic_iron") and CFAttachmentUnlocks.reason("optic_iron") == "", "an open part has no rule and no reason line")

func test_reason_lines() -> void:
	check(CFAttachmentUnlocks.reason("optic_reddot") == "Locked: finish mission 1, FIRST CONTACT.", "red dot says finish mission 1", CFAttachmentUnlocks.reason("optic_reddot"))
	check(CFAttachmentUnlocks.reason("mag_drum") == "Locked: finish mission 3, TWIN VALLEY PUSH.", "drum mag says finish mission 3", CFAttachmentUnlocks.reason("mag_drum"))
	check(CFAttachmentUnlocks.reason("under_launcher") == "Locked: finish mission 4, VALLEY AMBUSH.", "launcher says finish mission 4", CFAttachmentUnlocks.reason("under_launcher"))
	check(CFAttachmentUnlocks.short_tag("muzzle_suppressor") == "MISSION 2", "the short tag names the mission number", CFAttachmentUnlocks.short_tag("muzzle_suppressor"))
	var every_line: bool = true
	for pid in CFAttachmentUnlocks.RULES.keys():
		var line: String = CFAttachmentUnlocks.reason(String(pid))
		if not line.begins_with("Locked: finish mission ") or not line.ends_with("."):
			every_line = false
	check(every_line, "every locked part says Locked: finish mission N and what it is")

func test_earned_parts() -> void:
	var one: Array = CFAttachmentUnlocks.earned_parts(["first_contact"])
	check(one == ["optic_reddot", "stock_heavy"], "finishing mission 1 opens the red dot and the heavy stock", str(one))
	var none: Array = CFAttachmentUnlocks.earned_parts([])
	check(none.is_empty(), "no finished mission opens no part", str(none))
	var all: Array = CFAttachmentUnlocks.earned_parts(["first_contact", "hold_the_line", "valley_push", "valley_ambush"])
	check(all.size() == 8, "finishing all four missions opens all eight parts", str(all))
	var odd: Array = CFAttachmentUnlocks.earned_parts(["unknown_mission"])
	check(odd.is_empty(), "an unknown mission opens nothing", str(odd))

# ---------------------------------------------------------------------------
# Save state
# ---------------------------------------------------------------------------

func test_settings_default_and_sync() -> void:
	var st: CFGameSettings = CFGameSettings.new()
	check(st.unlocked_parts.is_empty() and not st.unlock_all_parts, "new settings start with no part open and the dev switch off")
	check(st.is_part_unlocked("optic_iron") and not st.is_part_unlocked("optic_reddot"), "an open part is open and a locked part is not")
	st.mark_mission_done("first_contact")
	check(st.sync_unlocks(), "a mission win opens the parts of its rule")
	check(st.is_part_unlocked("optic_reddot") and st.is_part_unlocked("stock_heavy"), "the red dot and the heavy stock are open after mission 1")
	check(not st.is_part_unlocked("muzzle_suppressor"), "a part of mission 2 stays locked after mission 1")
	check(not st.sync_unlocks(), "a second sync on the same save opens nothing new")
	st.mark_mission_done("hold_the_line")
	st.sync_unlocks()
	check(st.is_part_unlocked("muzzle_suppressor") and st.is_part_unlocked("muzzle_comp"), "mission 2 opens the suppressor and the compensator")

func test_save_keeps_state() -> void:
	var path: String = "user://cf_attach_unlock_test.cfg"
	var st: CFGameSettings = CFGameSettings.new()
	st.mark_mission_done("first_contact")
	st.mark_mission_done("valley_push")
	st.sync_unlocks()
	check(st.save_to(path), "settings with open parts save to a cfg")
	var back: CFGameSettings = CFGameSettings.new()
	back.load_from(path)
	check(back.unlocked_parts == st.unlocked_parts, "the open parts load back", str(back.unlocked_parts))
	check(back.is_part_unlocked("mag_drum") and not back.is_part_unlocked("optic_scope4"), "the drum mag stays open and the 4x scope stays locked after a reload")
	# A save that only kept the finished missions still opens the parts on load.
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("missions", "completed", ["valley_ambush"])
	cfg.set_value("attachments", "unlocked", [])
	cfg.save(path)
	var older: CFGameSettings = CFGameSettings.new()
	older.load_from(path)
	check(older.is_part_unlocked("optic_scope4") and older.is_part_unlocked("under_launcher"), "an old save gains the parts of its finished missions on load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_dev_switch() -> void:
	var st: CFGameSettings = CFGameSettings.new()
	st.toggle_unlock_all()
	check(st.unlock_all_parts, "the dev switch turns on")
	var all_open: bool = true
	for pid in CFAttachments.PARTS.keys():
		if not st.is_part_unlocked(String(pid)):
			all_open = false
	check(all_open, "the dev switch opens every part")
	st.toggle_unlock_all()
	check(not st.unlock_all_parts and not st.is_part_unlocked("mag_drum"), "the dev switch off puts the locked parts back")
	var path: String = "user://cf_attach_unlock_dev.cfg"
	st.unlock_all_parts = true
	st.save_to(path)
	var back: CFGameSettings = CFGameSettings.new()
	back.load_from(path)
	check(back.unlock_all_parts and back.is_part_unlocked("under_launcher"), "the dev switch survives a reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_sanitize_choice() -> void:
	var st: CFGameSettings = CFGameSettings.new()
	var pick: Dictionary = CFAttachments.defaults()
	pick["optic"] = "optic_reddot"
	pick["mag"] = "mag_drum"
	var clean: Dictionary = st.sanitize_attachments(pick)
	check(String(clean["optic"]) == "optic_iron" and String(clean["mag"]) == "mag_std", "a locked pick falls back to the slot default", str(clean))
	st.unlock_all_parts = true
	var kept: Dictionary = st.sanitize_attachments(pick)
	check(String(kept["optic"]) == "optic_reddot" and String(kept["mag"]) == "mag_drum", "with the dev switch on the same picks are kept", str(kept))
	st.unlock_all_parts = false
	st.mark_mission_done("valley_push")
	st.sync_unlocks()
	check(String(st.sanitize_attachments(pick)["mag"]) == "mag_drum", "a pick earned by a mission stays")

# ---------------------------------------------------------------------------
# Per weapon part lists
# ---------------------------------------------------------------------------

func test_per_weapon_lists() -> void:
	var full: int = CFAttachments.PARTS.size()
	check(full == 21, "the plan has 21 parts in all", str(full))
	# Every weapon reports its own count, and no list names a part from another slot.
	var report: Array = []
	var slots_ok: bool = true
	var bad: String = ""
	for wid in CFWeapons.DATA.keys():
		var w: String = String(wid)
		var n: int = CFAttachments.all_parts_for(w).size()
		report.append("%s=%d" % [w, n])
		for slot in CFAttachments.SLOT_IDS:
			for p in CFAttachments.parts_for(w, slot):
				if CFAttachments.part_slot(p) != slot:
					slots_ok = false
					bad = w + "/" + slot + "/" + p
	check(CFWeapons.DATA.size() == 20, "twenty weapons are reported", str(report))
	check(slots_ok, "every part a weapon names belongs to the slot it sits in", bad)
	# An infantry weapon with no list keeps the full list in all six slots.
	for wid in ["carbine", "saw", "m14", "mp5", "ak", "rpk", "pkm", "sks", "g3"]:
		check(not CFWeapons.has_attach_list(wid), "%s keeps the full list" % wid)
		check(CFAttachments.all_parts_for(wid).size() == 21, "%s offers all 21 parts" % wid, str(CFAttachments.all_parts_for(wid).size()))
		check(CFAttachments.slots_for(wid).size() == 6, "%s shows all six slots" % wid)
	# The launchers and mounts name only what they can take.
	check(CFAttachments.all_parts_for("rpg") == ["optic_iron"], "the RPG offers the iron sight only", str(CFAttachments.all_parts_for("rpg")))
	check(CFAttachments.slots_for("rpg") == ["optic"], "the RPG shows the optic slot only", str(CFAttachments.slots_for("rpg")))
	check(CFAttachments.all_parts_for("cannon") == ["optic_iron"], "the 120mm cannon offers the iron sight only", str(CFAttachments.all_parts_for("cannon")))
	check(not CFAttachments.offers("rpg", "rail") and not CFAttachments.offers("rpg", "under"), "the RPG offers no side rail and no underbarrel")
	check(CFAttachments.all_parts_for("grenade").is_empty(), "a frag grenade offers no part")
	check(CFAttachments.all_parts_for("molotov").is_empty(), "a molotov offers no part")
	check(CFAttachments.parts_for("recoilless", "under") == ["under_bipod"], "the recoilless rifle takes a bipod only", str(CFAttachments.parts_for("recoilless", "under")))
	check(CFAttachments.parts_for("atgm", "optic") == ["optic_iron", "optic_scope4"], "the Javelin takes its own sight and the 4x", str(CFAttachments.parts_for("atgm", "optic")))
	# The full list still comes back for a weapon that names none.
	check(CFAttachments.parts_for("carbine", "rail") == CFAttachments.parts("rail"), "a weapon with no list falls back to the slot list")
	check(CFAttachments.parts_for("no_such_weapon", "rail") == CFAttachments.parts("rail"), "an unknown weapon falls back to the slot list")
	print("WEAPON PARTS: ", ", ".join(report))

func test_per_weapon_plan() -> void:
	# A part the weapon cannot take falls back to what it offers.
	var pick: Dictionary = CFAttachments.defaults()
	pick["rail"] = "rail_laser"
	pick["optic"] = "optic_iron"
	var rpg_pick: Dictionary = CFAttachments.normalize_for("rpg", pick)
	check(String(rpg_pick["rail"]) == "", "the RPG drops a side rail", str(rpg_pick))
	check(String(rpg_pick["optic"]) == "optic_iron", "the RPG keeps its iron sight")
	var st: CFGameSettings = CFGameSettings.new()
	st.unlock_all_parts = true
	check(String(st.sanitize_attachments(pick, "rpg")["muzzle"]) == "", "sanitize with the RPG drops the muzzle part")
	check(String(st.sanitize_attachments(pick, "carbine")["rail"]) == "rail_laser", "sanitize with the carbine keeps the rail laser")
	# Normalize keeps the full list when the weapon has none.
	check(String(CFAttachments.normalize_for("ak", pick)["rail"]) == "rail_laser", "a weapon with no list keeps its pick")
	# The plan screen of an RPG leader hides the slots the RPG has no part for.
	var m: Node = load("res://main.gd").new()
	m.settings = CFGameSettings.new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "valley_ambush")
	check(String(m.plan_weapon()) == "ak", "the insurgent mission plans for the AKM", String(m.plan_weapon()))
	m.plan_weapon_id = "rpg"
	_main_ui(m, "plan_open")
	check(String(m.plan_attachments["rail"]) == "" and String(m.plan_attachments["muzzle"]) == "", "the RPG plan holds no side rail and no muzzle part", str(m.plan_attachments))
	_main_ui(m, "plan_step", ["rail", 1])
	check(String(m.plan_attachments["rail"]) == "", "the arrows do nothing on a slot the RPG has no part for")
	_main_ui(m, "plan_step", ["optic", 1])
	check(String(m.plan_attachments["optic"]) == "optic_iron", "the RPG optic stays on the iron sight")
	var ui: Control = CFGameUI.new()
	ui.game = m
	var lines: Array = ui._plan_side_lines("rail", m.plan_attachments)
	check(String((lines[0] as Array)[0]) == "NO PART", "the part list says NO PART for a slot the weapon has not", str(lines))
	ui.free()
	m.free()

# ---------------------------------------------------------------------------
# One id set: plan slots and plan optics against the art branches
# ---------------------------------------------------------------------------

## Every file on a commit, or an empty array when the commit is not in this
## clone. Used to check the id maps against the real art branches.
func _git_tree(commit: String, folder: String) -> Array:
	var out: Array = []
	var code: int = OS.execute("git", PackedStringArray(["ls-tree", "-r", "--name-only", commit, "--", folder]), out, true)
	if code != 0 or out.is_empty():
		return []
	var text: String = String(out[0])
	var lines: Array = []
	for line in text.split("\n", false):
		lines.append(String(line).strip_edges())
	return lines

func test_art_id_maps() -> void:
	# No id is renamed: the plan keeps the six slot ids it already had.
	check(CFAttachments.SLOT_IDS == ["optic", "muzzle", "under", "mag", "stock", "rail"], "the plan slot ids are unchanged", str(CFAttachments.SLOT_IDS))
	check(CFAttachments.SLOT_ART.size() == 6, "the slot art map covers six slots", str(CFAttachments.SLOT_ART.size()))
	var names: Array = []
	var slots_ok: bool = true
	for slot in CFAttachments.SLOT_IDS:
		var n: String = CFAttachments.slot_art_name(slot)
		if n == "":
			slots_ok = false
		names.append(n)
	check(slots_ok, "every plan slot has an art-cfatt name")
	check(names.size() == 6 and not names.has("") and names.duplicate().size() == _unique(names).size(), "every art-cfatt name is used once", str(names))
	# The plan parts keep their ids too, and the reticle map uses the art ids.
	check(CFAttachments.parts("optic") == ["optic_iron", "optic_reddot", "optic_scope2", "optic_scope4"], "the plan optic ids are unchanged", str(CFAttachments.parts("optic")))
	check(CFAttachments.reticle_id("optic_reddot") == "reticle_optic_red_dot", "the red dot maps to reticle_optic_red_dot", CFAttachments.reticle_id("optic_reddot"))
	check(CFAttachments.reticle_id("optic_scope4") == "reticle_optic_scope4", "the 4X maps to reticle_optic_scope4", CFAttachments.reticle_id("optic_scope4"))
	check(CFAttachments.NO_RETICLE.is_empty(), "no plan optic is left without a reticle", str(CFAttachments.NO_RETICLE))
	check(CFAttachments.parts_without_id_rule().is_empty(), "every plan optic has a reticle or is named as having none", str(CFAttachments.parts_without_id_rule()))
	var optic_only: bool = true
	for p in CFAttachments.RETICLE_FOR_PART.keys():
		if CFAttachments.part_slot(String(p)) != "optic":
			optic_only = false
	for p in CFAttachments.NO_RETICLE.keys():
		if CFAttachments.part_slot(String(p)) != "optic":
			optic_only = false
	check(optic_only, "only optics carry a reticle rule")
	# File paths follow the art names and both sizes.
	check(CFAttachments.slot_art_files("rail") == ["art/cfatt/side_rail_96.png", "art/cfatt/side_rail_48.png"], "the side rail points at side_rail art", str(CFAttachments.slot_art_files("rail")))
	check(CFAttachments.slot_art_files("under") == ["art/cfatt/underbarrel_96.png", "art/cfatt/underbarrel_48.png"], "the underbarrel slot points at underbarrel art")
	check(CFAttachments.slot_pip_files("mag", "worn") == "art/cfatt/pip_magazine_worn_32.png", "the magazine slot has a worn pip", CFAttachments.slot_pip_files("mag", "worn"))
	check(CFAttachments.reticle_files("optic_iron") == ["art/cfreticle/reticle_optic_iron_128.png", "art/cfreticle/reticle_optic_iron_64.png"], "the iron sight points at both reticle sizes", str(CFAttachments.reticle_files("optic_iron")))
	check(CFAttachments.reticle_files("optic_scope4") == ["art/cfreticle/reticle_optic_scope4_128.png", "art/cfreticle/reticle_optic_scope4_64.png"], "the 4X points at its own reticle files", str(CFAttachments.reticle_files("optic_scope4")))
	# Every id in the maps exists on the named art branch.
	var slot_tree: Array = _git_tree(CFAttachments.SLOT_ART_HEAD, CFAttachments.SLOT_ART_DIR)
	if slot_tree.is_empty():
		print("SKIP  art-cfatt " + CFAttachments.SLOT_ART_HEAD + " is not in this clone; run the branch check in the main repo")
	else:
		var all_slots: bool = true
		var missing: String = ""
		for slot in CFAttachments.SLOT_IDS:
			for f in CFAttachments.slot_art_files(slot):
				if not slot_tree.has(f):
					all_slots = false
					missing = f
			for state in ["worn", "empty"]:
				var pip: String = CFAttachments.slot_pip_files(slot, state)
				if not slot_tree.has(pip):
					all_slots = false
					missing = pip
		check(all_slots, "every slot icon and pip exists on art-cfatt %s" % CFAttachments.SLOT_ART_HEAD, missing)
	var ret_tree: Array = _git_tree(CFAttachments.RETICLE_HEAD, CFAttachments.RETICLE_DIR)
	if ret_tree.is_empty():
		print("SKIP  art-cf-reticles " + CFAttachments.RETICLE_HEAD + " is not in this clone; run the branch check in the main repo")
	else:
		var all_ret: bool = true
		var miss: String = ""
		for p in CFAttachments.RETICLE_FOR_PART.keys():
			for f in CFAttachments.reticle_files(String(p)):
				if not ret_tree.has(f):
					all_ret = false
					miss = f
		check(all_ret, "every reticle exists on art-cf-reticles %s" % CFAttachments.RETICLE_HEAD, miss)
		check(ret_tree.has("art/cfreticle/reticle_optic_scope4_128.png") and ret_tree.has("art/cfreticle/reticle_optic_scope4_64.png"), "the 4X reticle is on art-cf-reticle-4x %s" % CFAttachments.RETICLE_HEAD)
		print("SLOT ART: ", str(CFAttachments.SLOT_ART))
		print("RETICLES: ", str(CFAttachments.RETICLE_FOR_PART), "  NONE: ", str(CFAttachments.NO_RETICLE))

func _unique(list: Array) -> Array:
	var out: Array = []
	for v in list:
		if not out.has(v):
			out.append(v)
	return out

# ---------------------------------------------------------------------------
# Main and the plan screen
# ---------------------------------------------------------------------------

func test_main_plan_refuses_locked() -> void:
	var m: Node = load("res://main.gd").new()
	m.settings = CFGameSettings.new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "first_contact")
	_main_ui(m, "plan_open")
	_main_ui(m, "plan_step", ["optic", 1])
	check(String(m.plan_attachments["optic"]) == "optic_scope2", "the right arrow skips the locked red dot to the 2x scope", String(m.plan_attachments["optic"]))
	check(String(m.plan_lock_note) == "Locked: finish mission 1, FIRST CONTACT.", "the skipped part keeps its reason line", String(m.plan_lock_note))
	_main_ui(m, "plan_step", ["optic", -1])
	check(String(m.plan_attachments["optic"]) == "optic_iron", "the left arrow steps back to the iron sight", String(m.plan_attachments["optic"]))
	check(String(m.plan_lock_note) != "", "the reason line stays while the slider is on an open part")
	_main_ui(m, "plan_step", ["optic", -1])
	check(String(m.plan_attachments["optic"]) == "optic_scope2", "the left arrow skips the locked red dot on the way round", String(m.plan_attachments["optic"]))
	# A slot whose locked part wraps back to the open part.
	_main_ui(m, "plan_step", ["stock", -1])
	check(String(m.plan_attachments["stock"]) == "stock_light", "the stock skips the heavy stock and wraps to the light stock", String(m.plan_attachments["stock"]))
	check(String(m.plan_lock_note).begins_with("Locked: finish mission 1"), "wrapping past the heavy stock gives its reason", String(m.plan_lock_note))
	# No locked part is ever the pick, walking both ways through every slot.
	var clean: bool = true
	for slot in CFAttachments.SLOT_IDS:
		for dir in [1, -1, 1, -1, 1]:
			_main_ui(m, "plan_step", [slot, dir])
			var part: String = String(m.plan_attachments[slot])
			if not m.settings.is_part_unlocked(part):
				clean = false
	check(clean, "no arrow press leaves a locked part in the plan")
	_main_ui(m, "plan_back")
	check(String(m.plan_lock_note) == "", "DONE clears the reason line")
	# Earn the part and pick it.
	m.settings.mark_mission_done("first_contact")
	m.settings.sync_unlocks()
	_main_ui(m, "plan_open")
	_main_ui(m, "plan_step", ["optic", 1])
	check(String(m.plan_attachments["optic"]) == "optic_reddot", "an earned red dot is the next part on the right arrow", String(m.plan_attachments["optic"]))
	check(String(m.plan_lock_note) == "", "a pick that lands on an open part leaves the reason line empty")
	m.free()

func test_main_start_carries_no_locked_part() -> void:
	var m: Node = load("res://main.gd").new()
	m.settings = CFGameSettings.new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "first_contact")
	_main_ui(m, "plan_open")
	var pick: Dictionary = CFAttachments.defaults()
	pick["optic"] = "optic_reddot"
	pick["under"] = "under_launcher"
	m.plan_attachments = pick
	m.selected_mission_id = "first_contact"
	m._handle_ui({"action": "plan_start", "data": "first_contact", "rect": Rect2()}, Vector2.ZERO)
	check(m.battle_attachments.is_empty() or String(m.battle_attachments["optic"]) == "optic_iron", "a locked optic never reaches the battle", str(m.battle_attachments))
	check(m.world == null or String(m.world.player_attachments["under"]) == "under_grip", "a locked launcher never reaches the battle", str(m.world.player_attachments if m.world != null else {}))
	check(String(m.plan_attachments["optic"]) == "optic_iron", "the plan is cleaned on the way into the mission")
	m.free()

func test_side_lines_and_padlock() -> void:
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(src.contains("_draw_padlock"), "the UI draws a padlock mark")
	check(src.contains("SHOW ALL PARTS UNLOCKED") and src.contains("toggle_unlock_all") and CFGameUI.settings_sheet_layout(Vector2(1220, 720))["rows"].any(func(r): return String(r["id"]) == "toggle_unlock_all"), "the settings sheet has the dev switch row")
	check(src.contains("plan_lock_note") and src.contains("CFAttachmentUnlocks.reason"), "the plan screen shows the reason line")
	check(src.contains("\"plan_step\""), "the plan screen keeps its arrow hits")
	var m: Node = load("res://main.gd").new()
	m.settings = CFGameSettings.new()
	m._to_menu()
	var ui: Control = CFGameUI.new()
	ui.game = m
	var pick: Dictionary = CFAttachments.defaults()
	pick["optic"] = "optic_scope2"
	m.plan_lock_note = "Locked: finish mission 1, FIRST CONTACT."
	var lines: Array = ui._plan_side_lines("optic", pick)
	var first: Array = lines[0]
	check(String(first[0]) == "Locked: finish mission 1, FIRST CONTACT.", "the reason line is the first line of the part list", str(first))
	var found_lock: bool = false
	var found_open: bool = false
	for item in lines:
		if item is Array and (item as Array).size() > 2:
			var arr: Array = item
			if String(arr[0]).contains("RED DOT") and bool(arr[2]) and String(arr[1]).begins_with("Locked: finish mission 1"):
				found_lock = true
			if String(arr[0]).contains("2X SCOPE") and not bool(arr[2]) and String(arr[1]) == CFAttachments.part_note("optic_scope2"):
				found_open = true
	check(found_lock, "the locked part carries a padlock flag and its reason")
	check(found_open, "an open part keeps its note and no padlock")
	m.settings.unlock_all_parts = true
	var open_lines: Array = ui._plan_side_lines("optic", pick)
	var no_lock: bool = true
	for item in open_lines:
		if item is Array and (item as Array).size() > 2 and bool((item as Array)[2]):
			no_lock = false
	check(no_lock, "with the dev switch on no part in the list is locked")
	ui.free()
	m.free()

func test_settings_sheet_fits() -> void:
	for vp in [Vector2(1220, 720), Vector2(1080, 720), Vector2(1920, 1080)]:
		var lay: Dictionary = CFGameUI.settings_sheet_layout(vp)
		var panel: Rect2 = lay["panel"]
		var rows: Array = lay["rows"]
		var ids: Array = []
		var ok: bool = true
		var detail: String = ""
		var prev_bottom: float = panel.position.y + 86.0
		for row in rows:
			var item: Dictionary = row
			var y: float = float(item["y"])
			ids.append(String(item["id"]))
			if y < prev_bottom - 0.01:
				ok = false
				detail = "row %s overlaps" % item["id"]
			var tr: Rect2 = item["toggle"]
			if String(item["kind"]) == "toggle" or String(item["kind"]) == "volume":
				if tr.position.x < panel.position.x or tr.end.x > panel.end.x or tr.size.y < 30.0:
					ok = false
					detail = "toggle %s out of the sheet" % item["id"]
			var adv: float = 50.0
			if String(item["kind"]) == "header":
				adv = 22.0
			elif String(item["kind"]) == "note":
				adv = 18.0
			elif String(item["kind"]) == "volume":
				adv = 56.0
			elif String(item["id"]) == "toggle_unlock_all":
				adv = 46.0
			prev_bottom = y + adv
		check(ids.has("toggle_unlock_all"), "the settings sheet has the dev switch row at %s" % str(vp))
		check(ok, "settings rows stack with no overlap and their buttons stay inside the sheet at %s" % str(vp), detail)
		var close_r: Rect2 = lay["close"]
		var reset_r: Rect2 = lay["reset"]
		check(close_r.end.y <= panel.end.y + 0.01 and reset_r.end.y <= panel.end.y + 0.01, "the reset and close buttons fit inside the sheet at %s" % str(vp), "%s in %s" % [str(close_r), str(panel)])
		check(close_r.end.y <= vp.y and reset_r.size.x >= 180.0 and close_r.size.x >= 180.0, "the settings buttons stay on screen at %s" % str(vp), str(close_r))
		# The longest dev row title fits beside its toggle.
		for row in rows:
			var item2: Dictionary = row
			if String(item2["id"]) != "toggle_unlock_all":
				continue
			var tw: float = CFTheme.text_w(CFTheme.F_COND_SEMI, String(item2["title"]), 19)
			var room: float = (item2["toggle"] as Rect2).position.x - float(lay["x0"]) - 8.0
			check(tw <= room, "the dev switch title fits beside its toggle at %s" % str(vp), "%.1f of %.1f" % [tw, room])
