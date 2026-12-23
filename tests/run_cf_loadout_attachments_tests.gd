extends SceneTree
## Checks the scope and gear picked per squad in the pre-match force screen: the
## fixed set of each squad kind, the off default, a choice saved and restored,
## the effect numbers, the picker row words, the attachment panel at a full and a
## short picker, and that the budget is unchanged. No battle is run here.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _slots(side: int, size: int) -> Array:
	return CFLoadouts.slots(side, "firefight", size)

# --- the set of each squad kind ---------------------------------------------

func test_set_per_kind() -> void:
	var rifle_s: Array = CFSquadAttachments.options_for("rifle", "scope")
	var rifle_g: Array = CFSquadAttachments.options_for("rifle", "gear")
	check(rifle_s == ["off", "iron", "acog"], "a rifle squad takes off, iron or ACOG", str(rifle_s))
	check(rifle_g == ["off", "sling", "laser"], "a rifle squad takes off, a sling or a laser", str(rifle_g))
	var sf_s: Array = CFSquadAttachments.options_for("special_forces", "scope")
	var sf_g: Array = CFSquadAttachments.options_for("special_forces", "gear")
	check(sf_s == ["off", "acog", "thermal"], "special forces take off, ACOG or thermal", str(sf_s))
	check(sf_g == ["off", "suppressor", "bipod"], "special forces take off, a suppressor or a bipod", str(sf_g))
	var hv_s: Array = CFSquadAttachments.options_for("heavy", "scope")
	var hv_g: Array = CFSquadAttachments.options_for("heavy", "gear")
	check(hv_s == ["off", "sight"], "a heavy squad takes off or a sight", str(hv_s))
	check(hv_g == ["off", "mount"], "a heavy squad takes off or a mount", str(hv_g))
	var rc_s: Array = CFSquadAttachments.options_for("recon", "scope")
	var rc_g: Array = CFSquadAttachments.options_for("recon", "gear")
	check(rc_s == ["off", "thermal"], "a recon squad takes off or thermal", str(rc_s))
	check(rc_g == ["off"], "a recon squad takes no gear", str(rc_g))
	check(CFSquadAttachments.options_for("suicide_bomber", "scope").is_empty(), "a bomber team takes no scope")
	check(CFSquadAttachments.options_for("suicide_bomber", "gear") == ["off"], "a bomber team takes gear off only")
	check(CFSquadAttachments.slots_for("suicide_bomber") == ["gear"], "a bomber team has the gear slot only")
	check(CFSquadAttachments.slots_for("rifle") == ["scope", "gear"], "a rifle squad has both slots")
	# The assault squad, the anti-armour squad and the RPG cell use the rifle set.
	for id in ["assault", "at"]:
		check(CFSquadAttachments.kind_for(id) == "rifle", "%s uses the rifle set" % id)
	# A leader and the armour shelf carry nothing.
	for id2 in ["leader_rifle", "leader_assault", "leader_marksman", "leader_heavy", "armored", "tank_mrap", "tank_only"]:
		check(not CFSquadAttachments.has_attachments(id2), "%s carries no attachments" % id2)
		check(CFSquadAttachments.slots_for(id2).is_empty(), "%s has no slot" % id2)

## Every choice in the sets has a name, a short word and an effect number, so no
## panel row is ever blank.
func test_every_choice_is_whole() -> void:
	for kind in CFSquadAttachments.SETS.keys():
		var setd: Dictionary = CFSquadAttachments.SETS[kind]
		for slot in CFSquadAttachments.SLOT_ORDER:
			var opts: Array = setd.get(slot, [])
			for id in opts:
				var cid: String = String(id)
				check(CFSquadAttachments.NAMES.has(cid), "%s %s has a name" % [slot, cid])
				check(CFSquadAttachments.SHORTS.has(cid), "%s %s has a short word" % [slot, cid])
				var e: Dictionary = CFSquadAttachments.effect_for(slot, cid)
				check(e.has("range") and e.has("accuracy") and e.has("spotting"), "%s %s has all three numbers" % [slot, cid])
				if cid != CFSquadAttachments.OFF:
					check(not CFSquadAttachments.effect_line(slot, cid).is_empty(), "%s %s has an effect line" % [slot, cid])
	# The off entry says so in plain words.
	check(CFSquadAttachments.effect_line("scope", "off") == "nothing fitted", "the off entry reads nothing fitted")
	check(CFSquadAttachments.NAMES.has("off"), "the off entry has a name")

# --- the off default and a saved choice -------------------------------------

func test_off_default() -> void:
	var d: Dictionary = CFSquadAttachments.default_for("rifle")
	check(String(d.get("scope", "")) == "off", "a rifle squad starts with no scope")
	check(String(d.get("gear", "")) == "off", "a rifle squad starts with no gear")
	check(CFSquadAttachments.all_off("rifle", d), "the default carries nothing")
	var b: Dictionary = CFSquadAttachments.default_for("suicide_bomber")
	check(b.size() == 1 and String(b.get("gear", "")) == "off", "a bomber team has only the gear entry")
	check(CFSquadAttachments.default_for("leader_rifle").is_empty(), "a leader has no default entry")
	# Nothing saved still reads as the off entry on every row.
	var all: Array = CFSquadAttachments.validate_all(_slots(CF.Team.US, CF.SIZE_GRAND), CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND), [])
	check(all.size() == 5, "a grand force has one entry per row", str(all.size()))
	for row in all:
		var rd: Dictionary = row
		for slot in rd.keys():
			check(String(rd[slot]) == "off", "an unsaved row keeps the off entry")
	check(CFSquadAttachments.row_text("rifle", all[0]) == "", "a row with nothing fitted shows no words")
	check(CFSquadAttachments.all_off("rifle", all[0]), "an unsaved row carries nothing")

func test_choice_saved_and_restored() -> void:
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var picks: Array = ["special_forces", "rifle", "recon", "", "tank_only"]
	var saved: Array = CFSquadAttachments.validate_all(slots, picks, [
		{"scope": "thermal", "gear": "bipod"},
		{"scope": "acog", "gear": "laser"},
		{"scope": "thermal", "gear": "off"},
		{},
		{},
	])
	check(String((saved[0] as Dictionary)["scope"]) == "thermal", "the special forces scope is kept")
	check(String((saved[0] as Dictionary)["gear"]) == "bipod", "the special forces gear is kept")
	check(String((saved[1] as Dictionary)["scope"]) == "acog", "the rifle scope is kept")
	check(String((saved[1] as Dictionary)["gear"]) == "laser", "the rifle gear is kept")
	check(String((saved[2] as Dictionary)["scope"]) == "thermal", "the recon scope is kept")
	check((saved[3] as Dictionary).is_empty(), "an empty slot keeps no entry")
	check((saved[4] as Dictionary).is_empty(), "an armour slot keeps no entry")
	# Read back with the same data: the picks survive a second pass, as a save and
	# a reload would.
	var again: Array = CFSquadAttachments.validate_all(slots, picks, saved)
	check(again == saved, "the picks read back unchanged", str(again))
	# A choice that the kind does not offer reads as off, never as an error.
	var wrong: Array = CFSquadAttachments.validate_all(slots, ["suicide_bomber"], [{"scope": "acog", "gear": "laser"}])
	check(String((wrong[0] as Dictionary)["gear"]) == "off", "a bomber team reads the gear off entry")
	check(not (wrong[0] as Dictionary).has("scope"), "a bomber team keeps no scope entry")
	# A row that changes kind keeps only what the new set offers.
	var changed: Array = CFSquadAttachments.validate_all(slots, ["heavy", "rifle", "recon", "", "tank_only"], [
		{"scope": "acog", "gear": "laser"}, {}, {}, {}, {},
	])
	check(String((changed[0] as Dictionary)["scope"]) == "off", "a heavy squad drops an ACOG it cannot fit")
	check(String((changed[0] as Dictionary)["gear"]) == "off", "a heavy squad drops a laser it cannot fit")
	var kept: Array = CFSquadAttachments.validate_all(slots, ["heavy", "rifle", "recon", "", "tank_only"], [
		{"scope": "sight", "gear": "mount"}, {}, {}, {}, {},
	])
	check(String((kept[0] as Dictionary)["scope"]) == "sight", "a heavy squad keeps the sight")
	check(String((kept[0] as Dictionary)["gear"]) == "mount", "a heavy squad keeps the mount")

# --- the effect numbers and the row words ------------------------------------

func test_effect_numbers() -> void:
	check(CFSquadAttachments.effect_for("scope", "acog")["range"] == 12, "the ACOG gives 12 m of range")
	check(CFSquadAttachments.effect_for("scope", "thermal")["spotting"] == 14, "the thermal scope gives 14 % spotting")
	check(CFSquadAttachments.effect_for("gear", "bipod")["accuracy"] == 10, "the bipod gives 10 % accuracy")
	var line: String = CFSquadAttachments.effect_line("scope", "acog")
	check(line.contains("range + 12 m"), "the effect line names the range", line)
	check(line.contains("accuracy + 2 %"), "the effect line names the accuracy", line)
	check(line.contains("spotting + 3 %"), "the effect line names the spotting", line)
	check(CFSquadAttachments.effect_line("gear", "bipod") == "accuracy + 10 %", "the bipod line is one number", CFSquadAttachments.effect_line("gear", "bipod"))
	for kind in CFSquadAttachments.SETS.keys():
		for slot in CFSquadAttachments.slots_for(String(kind)):
			for cid in CFSquadAttachments.options_for(String(kind), String(slot)):
				if String(cid) == "off":
					continue
				var e: Dictionary = CFSquadAttachments.effect_for(String(slot), String(cid))
				var sum: int = absi(int(e["range"])) + absi(int(e["accuracy"])) + absi(int(e["spotting"]))
				check(sum > 0, "%s %s does something" % [slot, cid])

func test_row_words() -> void:
	check(CFSquadAttachments.row_text("rifle", {"scope": "acog", "gear": "laser"}) == "ACOG  LASER", "the row shows the short words", CFSquadAttachments.row_text("rifle", {"scope": "acog", "gear": "laser"}))
	check(CFSquadAttachments.row_text("rifle", {"scope": "acog", "gear": "off"}) == "ACOG", "a fitted scope alone shows one word")
	check(CFSquadAttachments.row_text("rifle", {"scope": "off", "gear": "sling"}) == "SLING", "fitted gear alone shows one word")
	check(CFSquadAttachments.row_text("heavy", {"scope": "sight", "gear": "mount"}) == "SIGHT  MOUNT", "a heavy squad shows both words")
	check(CFSquadAttachments.row_text("rifle", "junk") == "", "a broken entry shows no words")
	check(CFSquadAttachments.row_text("leader_rifle", {}) == "", "a leader shows no words")
	check(CFSquadAttachments.squad_line("rifle", {"scope": "acog", "gear": "laser"}).contains("ACOG SCOPE"), "the detail line names the scope in full")

## A tap steps one slot through its own choices and wraps.
func test_step() -> void:
	check(CFSquadAttachments.step("rifle", "scope", "off", 1) == "iron", "a step from off reaches iron")
	check(CFSquadAttachments.step("rifle", "scope", "acog", 1) == "off", "a step from the last choice wraps to off")
	check(CFSquadAttachments.step("rifle", "scope", "off", -1) == "acog", "a step back wraps the other way")
	check(CFSquadAttachments.step("suicide_bomber", "scope", "off", 1) == "off", "a slot the kind lacks stays off")
	check(CFSquadAttachments.step("heavy", "gear", "off", 1) == "mount", "a heavy squad steps to the mount")

# --- the budget is unchanged --------------------------------------------------

func test_budget_untouched() -> void:
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var picks: Array = ["special_forces", "rifle", "recon", "rifle", "tank_only"]
	var fitted: Array = CFSquadAttachments.validate_all(slots, picks, [
		{"scope": "thermal", "gear": "bipod"}, {"scope": "acog", "gear": "laser"},
		{"scope": "thermal", "gear": "off"}, {"scope": "iron", "gear": "sling"}, {},
	])
	check(CFSquadAttachments.cost_points("rifle") == 0, "attachments cost no points")
	check(CFSquadAttachments.cost_points("special_forces") == 0, "a special forces scope costs no points")
	check(CFSquadBudget.spend_with_attachments(slots, picks, fitted) == CFSquadBudget.spend(slots, picks), "the spend is the same with attachments")
	var w: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, ["special_forces"], [{"scope": "thermal", "gear": "bipod"}])
	check(w.player_attachments.size() == 1, "the battle keeps one attachment entry per row", str(w.player_attachments.size()))
	var wp: Dictionary = w.player_attachments[0]
	check(String(wp.get("scope", "")) == "thermal", "the battle keeps the picked scope", str(wp))
	check(String(wp.get("gear", "")) == "bipod", "the battle keeps the picked gear", str(wp))
	check(w.squad_budget == 24, "the budget is unchanged at 24", str(w.squad_budget))
	check(w.ai_attachments.size() == 1, "the AI side has one entry per row")
	check(CFSquadAttachments.all_off(w.ai_loadout[0], w.ai_attachments[0]), "the AI side carries nothing")
	var w2: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, ["rifle"], [])
	check(CFSquadAttachments.all_off("rifle", w2.player_attachments[0]), "a battle with no picks carries nothing")

# --- the attachment panel at a full and a short picker -----------------------

## The panels for every squad kind that carries attachments.
func _panels() -> Array:
	var out: Array = []
	for id in ["rifle", "special_forces", "heavy", "recon", "suicide_bomber"]:
		out.append(CFSquadAttachments.panel_rows(id))
	return out

## A canvas that gives this many picker rows. A wide canvas gives nine or seven
## rows, and a 1080 wide canvas gives five, which is the short desktop picker.
func _viewport_for_rows(rows: int) -> Vector2:
	for w in [1280.0, 1080.0, 1558.0]:
		for h in range(600, 1400, 2):
			var vp: Vector2 = Vector2(w, float(h))
			if CFGameUI.loadout_visible_rows(vp) == rows:
				return vp
	return Vector2.ZERO

func test_panel_reading() -> void:
	var seen: Array = []
	for want in [9, 7, 5]:
		var vp: Vector2 = _viewport_for_rows(want)
		check(vp != Vector2.ZERO, "a canvas that shows %d rows exists" % want)
		if vp == Vector2.ZERO:
			continue
		seen.append(want)
		for rows in _panels():
			var lay: Dictionary = CFGameUI.attach_panel_layout(vp, rows)
			var panel: Rect2 = lay["panel"]
			check(bool(lay["fits"]), "%d rows: the panel fits the canvas" % want)
			check(panel.position.y >= 0.0, "%d rows: the panel starts on screen" % want)
			check(panel.end.y <= vp.y - 60.0, "%d rows: the panel clears the bottom buttons" % want, "%.1f of %.1f" % [panel.end.y, vp.y])
			check(panel.end.x <= vp.x - 40.0 and panel.position.x >= 40.0, "%d rows: the panel sits inside the picker width" % want)
			var inner_left: float = panel.position.x + 14.0
			var inner_right: float = panel.end.x - 14.0
			var last_bottom: float = panel.position.y
			for sd in (lay["slots"] as Array):
				var slot_d: Dictionary = sd
				var lr: Rect2 = slot_d["label_rect"]
				check(lr.position.y >= last_bottom - 0.5, "%d rows: slot labels stack down" % want)
				check(lr.position.x >= inner_left - 0.5 and lr.end.x <= inner_right + 0.5, "%d rows: the label stays inside" % want)
				var choice_rows: Array = slot_d["choices"]
				check(not choice_rows.is_empty(), "%d rows: the slot lists its choices" % want)
				for cd in choice_rows:
					var cr: Rect2 = (cd as Dictionary)["rect"]
					check(cr.size.y >= 17.0 - 0.01, "%d rows: a choice row is readable" % want, str(cr.size.y))
					check(cr.position.y >= lr.end.y - 0.5, "%d rows: choices start under the label" % want)
					check(cr.end.x <= inner_right + 0.5, "%d rows: a choice stays inside the panel" % want)
					last_bottom = cr.end.y
			var back: Rect2 = lay["back"]
			check(back.end.x <= panel.end.x + 0.5 and back.position.x >= panel.position.x, "%d rows: the back button sits inside" % want)
			check(back.end.y <= panel.end.y + 0.5, "%d rows: the back button clears the panel edge" % want)
			check(last_bottom <= back.position.y + 0.5, "%d rows: the choices clear the back button" % want)
	check(seen.size() == 3, "the panel was read at all three picker heights", str(seen))

## The panel's rows carry both slots with their labels and every choice, so the
## screen never invents a row of its own.
func test_panel_rows() -> void:
	var rows: Array = CFSquadAttachments.panel_rows("rifle")
	check(rows.size() == 2, "a rifle squad has two slot rows", str(rows.size()))
	check(String((rows[0] as Dictionary)["slot"]) == "scope", "the scope is the first row")
	check(String((rows[0] as Dictionary)["label"]) == "SCOPE", "the scope row is labelled")
	check(((rows[0] as Dictionary)["choices"] as Array).size() == 3, "the scope row lists three choices")
	check(((rows[1] as Dictionary)["choices"] as Array).size() == 3, "the gear row lists three choices")
	for c in ((rows[0] as Dictionary)["choices"] as Array):
		var cd: Dictionary = c
		check(cd.has("id") and cd.has("name") and cd.has("effect"), "every choice row has an id, a name and an effect")
	var bomber: Array = CFSquadAttachments.panel_rows("suicide_bomber")
	check(bomber.size() == 1, "a bomber team has one slot row")
	check(String((bomber[0] as Dictionary)["slot"]) == "gear", "the bomber row is the gear slot")
	check(((bomber[0] as Dictionary)["choices"] as Array).size() == 1, "the bomber row has the off choice only")
	check(CFSquadAttachments.panel_rows("leader_rifle").is_empty(), "a leader has no panel")

## The screen draws the panel over the picker and closes it again.
func test_ui_wiring() -> void:
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(src.contains("_draw_loadout_attach_panel("), "the picker draws the attachment panel")
	check(src.contains("\"loadout_attach_set\""), "a choice row is tappable")
	check(src.contains("\"loadout_attach_close\""), "the panel has a back word")
	check(src.contains("CFSquadAttachments.row_text("), "the picker row shows the fitted scope and gear")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("\"loadout_attach_set\""), "the picker sets a choice")
	check(main_src.contains("\"loadout_attach_open\""), "a squad row opens the panel")
	check(main_src.contains("battle_attachments"), "the picks go into the battle")

func _init() -> void:
	test_set_per_kind()
	test_every_choice_is_whole()
	test_off_default()
	test_choice_saved_and_restored()
	test_effect_numbers()
	test_row_words()
	test_step()
	test_budget_untouched()
	test_panel_reading()
	test_panel_rows()
	test_ui_wiring()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
