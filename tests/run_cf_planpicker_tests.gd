extends SceneTree
## Mission plan attachment picker tests.
## Run: godot --headless --path . -s tests/run_cf_planpicker_tests.gd
##
## Checks the attachment data, the plan screen layout at 1220x720 and 1080x720
## with text scaled to 1.3, the picker wiring on main, the hand over into the
## battle world, and that no weapon stat changes when parts are chosen.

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
	print("=== Counterfire mission plan attachment tests ===")
	test_slots_and_parts()
	test_defaults_and_normalize()
	test_cycle_and_locks()
	test_icon_names()
	test_strip_layout()
	test_plan_layout_at_both_sizes()
	test_text_fits_at_scale()
	test_main_picker_flow()
	test_choice_reaches_world()
	test_no_weapon_stat_change()
	print("CHECKS: %d  FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)

# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

func test_slots_and_parts() -> void:
	check(CFAttachments.SLOT_IDS.size() == 6, "plan has six slots", str(CFAttachments.SLOT_IDS))
	check(CFAttachments.SLOT_IDS == ["optic", "muzzle", "under", "mag", "stock", "rail"], "slot order is optic, muzzle, underbarrel, magazine, stock, side rail", str(CFAttachments.SLOT_IDS))
	check(CFAttachments.slot_label("under") == "UNDERBARREL" and CFAttachments.slot_label("rail") == "SIDE RAIL", "underbarrel and side rail use their full names")
	var all_ok: bool = true
	var bad: String = ""
	for slot in CFAttachments.SLOT_IDS:
		var list: Array = CFAttachments.parts(slot)
		if list.size() < 3:
			all_ok = false
			bad = slot
		for p in list:
			if CFAttachments.part_slot(String(p)) != slot:
				all_ok = false
				bad = String(p)
			if CFAttachments.part_name(String(p)) == "":
				all_ok = false
				bad = String(p)
	check(all_ok, "every slot lists at least three parts and every part names its own slot", bad)
	var unlisted: bool = true
	for pid in CFAttachments.PARTS.keys():
		var slot: String = CFAttachments.part_slot(String(pid))
		if not CFAttachments.parts(slot).has(String(pid)):
			unlisted = false
	check(unlisted and CFAttachments.PARTS.size() == 21, "21 parts, all listed under their slot", str(CFAttachments.PARTS.size()))
	var shorts_ok: bool = true
	for pid in CFAttachments.PARTS.keys():
		if CFAttachments.short_label(String(pid)) == "":
			shorts_ok = false
	check(shorts_ok, "every part has a short label for the brief strip")

func test_defaults_and_normalize() -> void:
	var d: Dictionary = CFAttachments.defaults()
	check(d.size() == 6, "defaults cover every slot")
	var first_ok: bool = true
	for slot in CFAttachments.SLOT_IDS:
		if String(d[slot]) != CFAttachments.parts(slot)[0]:
			first_ok = false
	check(first_ok, "each slot starts on the first part in its list", str(d))
	var n: Dictionary = CFAttachments.normalize({"optic": "optic_scope2"})
	check(String(n["optic"]) == "optic_scope2" and String(n["muzzle"]) == "muzzle_none" and n.size() == 6, "normalize keeps a real choice and fills the rest")
	n = CFAttachments.normalize({"optic": "mag_drum", "muzzle": "not_a_part", "stock": ""})
	check(String(n["optic"]) == "optic_iron" and String(n["muzzle"]) == "muzzle_none" and String(n["stock"]) == "stock_none", "normalize rejects a part from another slot, an unknown part and an empty choice", str(n))
	check(CFAttachments.normalize({}).size() == 6 and String(CFAttachments.normalize({})["rail"]) == "rail_none", "an empty plan falls back to the defaults")

func test_cycle_and_locks() -> void:
	check(CFAttachments.cycle("optic", "optic_iron", 1) == "optic_reddot", "one step forward moves to the next part")
	check(CFAttachments.cycle("optic", "optic_scope4", 1) == "optic_iron", "the last part wraps to the first")
	check(CFAttachments.cycle("optic", "optic_iron", -1) == "optic_scope4", "one step back wraps to the last part")
	check(CFAttachments.cycle("mag", "nonsense", 1) == "mag_std", "an unknown current part steps from the default")
	check(CFAttachments.cycle("noslot", "mag_std", 1) == "", "an unknown slot cycles to nothing")
	var locked: int = 0
	for pid in CFAttachments.PARTS.keys():
		if CFAttachments.is_locked(String(pid)):
			locked += 1
	check(locked == 8, "eight parts start locked, matching the artist's locked icons", str(locked))
	check(CFAttachments.is_locked("optic_reddot") and not CFAttachments.is_locked("optic_iron"), "red dot is locked and the iron sight is not")
	check(CFAttachments.index_of("optic", "optic_scope2") == 2, "index_of reports the position in the slot")

func test_icon_names() -> void:
	check(CFAttachments.icon_file_name("optic_reddot") == "optic_reddot_locked_64.png", "a locked part uses its _locked icon at 64", CFAttachments.icon_file_name("optic_reddot"))
	check(CFAttachments.icon_file_name("optic_iron", "32") == "optic_iron_32.png", "an unlocked part uses its plain icon at 32")
	check(CFAttachments.icon_path("mag_drum") == "res://art/cfplan/mag_drum_locked_64.png", "the icon path points at art/cfplan", CFAttachments.icon_path("mag_drum"))
	check(CFAttachments.icon_path("nope") == "", "an unknown part has no icon path")
	var match_ok: bool = true
	for pid in CFAttachments.PARTS.keys():
		var p: String = CFAttachments.icon_path(String(pid))
		if CFAttachments.has_icon(String(pid)) != ResourceLoader.exists(p):
			match_ok = false
	check(match_ok, "has_icon follows whether the PNG is in the project")
	# Art is a separate branch, so on this tree the fallback text label is used.
	check(CFAttachments.has_icon("optic_iron") == ResourceLoader.exists("res://art/cfplan/optic_iron_64.png"), "a missing icon falls back to the text label without a crash")
	var labels_ok: bool = true
	for pid in CFAttachments.PARTS.keys():
		if CFAttachments.label(String(pid)) == "" or CFAttachments.label(String(pid)) == "UNKNOWN":
			labels_ok = false
	check(labels_ok, "every part has a text label to draw when the art is missing")

# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

func test_strip_layout() -> void:
	for vp in [Vector2(1220, 720), Vector2(1080, 720)]:
		var cells: Array = CFGameUI.plan_strip_layout(vp, 440.0)
		var ok: bool = cells.size() == 6
		var prev_end: float = -1.0
		for r in cells:
			var rr: Rect2 = r
			if rr.size.x < 80.0 or rr.size.y < 36.0 or rr.position.x < 46.0 or rr.end.x > 46.0 + minf(600.0, vp.x - 76.0) + 0.5:
				ok = false
			if prev_end > rr.position.x + 0.01:
				ok = false
			prev_end = rr.end.x
		check(ok, "brief strip holds six even cells inside the button width at %s" % str(vp), str(cells[0]))

func test_plan_layout_at_both_sizes() -> void:
	var sizes: Array = [Vector2(1220, 720), Vector2(1080, 720)]
	for vp in sizes:
		var lay: Dictionary = CFGameUI.plan_layout(vp)
		var rows: Array = lay["rows"]
		var ok: bool = rows.size() == 6
		var prev_bottom: float = -1.0
		var min_h: float = 9999.0
		for r in rows:
			var rr: Rect2 = r
			min_h = minf(min_h, rr.size.y)
			if rr.position.y < prev_bottom - 0.01:
				ok = false
			prev_bottom = rr.end.y
			if rr.position.x < 0.0 or rr.end.x > vp.x or rr.end.y > vp.y:
				ok = false
		check(ok and min_h >= 44.0, "six plan rows stack with no overlap and at least 44 px each at %s" % str(vp), "min_h=%.1f" % min_h)
		var done_r: Rect2 = lay["done"]
		var start_r: Rect2 = lay["start"]
		var rows_bottom: float = (rows[5] as Rect2).end.y
		var btns_ok: bool = done_r.size.y >= 44.0 and start_r.size.y >= 44.0 and done_r.size.x >= 200.0 and start_r.size.x >= 200.0
		btns_ok = btns_ok and done_r.position.y > rows_bottom and start_r.position.y > rows_bottom
		btns_ok = btns_ok and done_r.end.x <= start_r.position.x + 0.01 and start_r.end.x <= vp.x and start_r.end.y <= vp.y
		check(btns_ok, "DONE and START MISSION sit under the rows inside the screen at %s" % str(vp), "%s %s" % [str(done_r), str(start_r)])
		check(done_r.end.y <= vp.y - 60.0, "the buttons clear the BACK button and the footer line at %s" % str(vp), str(done_r.end.y))

func test_text_fits_at_scale() -> void:
	# Font size 1.3 is the largest scale the plan screen must hold.
	var scale: float = 1.3
	var sizes: Array = [Vector2(1220, 720), Vector2(1080, 720)]
	for vp in sizes:
		var lay: Dictionary = CFGameUI.plan_layout(vp)
		var row_w: float = float(lay["width"])
		var worst: String = ""
		var worst_w: float = 0.0
		var fit: bool = true
		for slot in CFAttachments.SLOT_IDS:
			var slot_w: float = CFTheme.text_w(CFTheme.F_COND_SEMI, CFAttachments.slot_label(slot), int(round(12.0 * scale)))
			for p in CFAttachments.parts(slot):
				var name_w: float = CFTheme.text_w(CFTheme.F_COND_BOLD, CFAttachments.label(String(p)), int(round(20.0 * scale)))
				# icon 40 + left pad 16 + gap 12 + counter 44 + two 44 px arrows + right pad 12
				var used: float = 16.0 + 40.0 + 12.0 + maxf(slot_w, name_w) + 44.0 + 88.0 + 12.0
				if used > worst_w:
					worst_w = used
					worst = String(p)
				if used > row_w:
					fit = false
		check(fit, "no slot label or part name is wider than its plan row at scale 1.3 at %s" % str(vp), "%s needs %.1f of %.1f" % [worst, worst_w, row_w])
		# The brief strip draws smaller text in a narrow cell.
		var cells: Array = CFGameUI.plan_strip_layout(vp, 440.0)
		var cw: float = (cells[0] as Rect2).size.x
		var strip_fit: bool = true
		var strip_worst: String = ""
		for slot in CFAttachments.SLOT_IDS:
			var lw: float = CFTheme.text_w(CFTheme.F_COND_SEMI, CFAttachments.slot_label(slot), int(round(10.0 * scale)))
			if lw > cw - 8.0:
				strip_fit = false
				strip_worst = "label " + slot
			for p in CFAttachments.parts(slot):
				var pw: float = CFTheme.text_w(CFTheme.F_COND_BOLD, CFAttachments.short_label(String(p)), int(round(14.0 * scale)))
				if pw > cw - 8.0:
					strip_fit = false
					strip_worst = String(p)
		check(strip_fit, "brief strip labels and short part names fit their cell at scale 1.3 at %s" % str(vp), "%s in %.1f px" % [strip_worst, cw])

# ---------------------------------------------------------------------------
# Main wiring and the mission itself
# ---------------------------------------------------------------------------

func test_main_picker_flow() -> void:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "first_contact")
	check(m.menu_page == "mission_detail" and m.selected_mission_id == "first_contact", "picking a mission opens the brief")
	_main_ui(m, "plan_open")
	check(m.menu_page == "plan", "the brief attachment row opens the plan screen")
	check(m.plan_slot == "optic", "the plan screen starts on the optic slot")
	_main_ui(m, "plan_slot", "mag")
	check(m.plan_slot == "mag", "tapping a row selects that slot")
	_main_ui(m, "plan_step", ["mag", 1])
	check(String(m.plan_attachments["mag"]) == "mag_ext" and m.plan_slot == "mag", "the right arrow moves the magazine to the extended mag")
	_main_ui(m, "plan_step", ["mag", -1])
	check(String(m.plan_attachments["mag"]) == "mag_std", "the left arrow steps the magazine back")
	_main_ui(m, "plan_step", ["optic", 1])
	check(String(m.plan_attachments["optic"]) == "optic_scope2", "the optic arrow skips a locked part (unlock rules live in their own job)")
	check(String(m.plan_lock_note) != "", "the skipped locked part leaves its reason line")
	_main_ui(m, "plan_step", ["rail", -1])
	check(String(m.plan_attachments["rail"]) == "rail_laser", "the rail slot wraps back to its last part")
	_main_ui(m, "plan_back")
	check(m.menu_page == "mission_detail", "DONE returns to the mission brief")
	_main_ui(m, "plan_open")
	_main_ui(m, "menu_back")
	check(m.menu_page == "mission_detail", "BACK from the plan screen returns to the brief")
	_main_ui(m, "plan_reset")
	check(String(m.plan_attachments["optic"]) == "optic_iron" and String(m.plan_attachments["rail"]) == "rail_none", "reset puts every slot back on its default")

func test_choice_reaches_world() -> void:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "first_contact")
	# The dev switch opens every part, so the locked red dot can be chosen here.
	m.settings.unlock_all_parts = true
	_main_ui(m, "plan_open")
	_main_ui(m, "plan_step", ["optic", 1])
	_main_ui(m, "plan_step", ["under", 2])
	_main_ui(m, "plan_start")
	check(m.screen == "battle" and m.world != null, "START MISSION on the plan screen starts the battle")
	check(m.battle_attachments.size() == 6 and String(m.battle_attachments["optic"]) == "optic_reddot", "the chosen plan is copied into the battle", str(m.battle_attachments))
	check(String(m.world.player_attachments["optic"]) == "optic_reddot" and String(m.world.player_attachments["under"]) == "under_laser", "the mission world carries the plan", str(m.world.player_attachments))
	check(String(m.world.player_attachments["muzzle"]) == "muzzle_none" and m.world.player_attachments.size() == 6, "slots the player did not touch keep their default part")
	check(not is_same(m.world.player_attachments, m.plan_attachments), "the world gets its own copy of the plan, not the picker's table")
	m.plan_attachments["optic"] = "optic_scope4"
	check(String(m.world.player_attachments["optic"]) == "optic_reddot", "changing the picker later does not change a battle that already started")

func test_no_weapon_stat_change() -> void:
	var data_before: String = str(CFWeapons.DATA)
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "mission_select", "first_contact")
	m.settings.unlock_all_parts = true
	_main_ui(m, "plan_open")
	_main_ui(m, "plan_step", ["optic", 1])
	_main_ui(m, "plan_step", ["muzzle", 1])
	_main_ui(m, "plan_step", ["mag", 1])
	_main_ui(m, "plan_start")
	check(str(CFWeapons.DATA) == data_before, "the weapon table is untouched after a plan is chosen")
	var plain: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "first_contact", CF.SIZE_SKIRMISH, [])
	var same: bool = plain.soldiers.size() == m.world.soldiers.size()
	var detail: String = "size %d vs %d" % [plain.soldiers.size(), m.world.soldiers.size()]
	if same:
		for i in range(plain.soldiers.size()):
			var a: CFSoldier = plain.soldiers[i]
			var b: CFSoldier = m.world.soldiers[i]
			if a.weapon_id != b.weapon_id or a.mag_size != b.mag_size or a.ammo_in_mag != b.ammo_in_mag or a.reserve_max != b.reserve_max or a.ammo_reserve != b.ammo_reserve:
				same = false
				detail = "soldier %d: %s mag %d/%d against %s mag %d/%d" % [i, a.weapon_id, a.mag_size, a.reserve_max, b.weapon_id, b.mag_size, b.reserve_max]
				break
	check(same, "every soldier keeps the same weapon and ammo with a plan chosen", detail)
	check(m.world.player_attachments.size() == 6 and String(m.world.player_attachments["muzzle"]) == "muzzle_suppressor", "the plan is still recorded on the world for the job that applies it")
