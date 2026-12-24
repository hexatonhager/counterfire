extends SceneTree
## Checks the mission briefing that opens before the squad picker: the objectives
## of every map come from one table, the points budget line matches the budget
## table, START opens the picker for the same map, BACK goes to map select, no
## battle starts from the briefing, the panel fits 1280 x 720 and 1080 x 608, and
## the art hooks are wired with a plain text fallback.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

## One function's own text out of the joined UI source, up to the next one.
func _function_body(src: String, header: String) -> String:
	var i: int = src.find(header)
	if i < 0:
		return ""
	var j: int = src.find("\nstatic func ", i + header.length())
	if j < 0:
		j = src.find("\nfunc ", i + header.length())
	if j < 0:
		j = src.length()
	return src.substr(i, j - i)

## The six objective ids of the one table, each with a name, a line and a mark.
func test_objective_table() -> void:
	check(CFBriefing.ORDER.size() == 6, "the table lists six objectives", str(CFBriefing.ORDER))
	for id in ["hold", "take", "escort", "survive", "civ_safe", "civ_limit"]:
		check(CFBriefing.has_objective(id), "the table holds " + id)
		check(CFBriefing.ORDER.has(id), "the listing order holds " + id)
		check(CFBriefing.objective_name(id) != "", "the objective " + id + " has a name")
		check(CFBriefing.objective_line(id) != "", "the objective " + id + " has a line")
		var icon: String = CFBriefing.objective_icon_name(id, 32)
		check(icon == CFArtHooks.objective_icon("obj_" + id, 32), "the objective " + id + " reads its art hook", icon)
		check(icon != "", "the objective " + id + " has an icon name")
		var small: String = CFBriefing.objective_icon_name(id, 16)
		check(small.ends_with("_16"), "the objective " + id + " has a 16 px icon", small)
	check(CFBriefing.has_objective("no_such") == false, "an unknown objective is not in the table")
	check(not CFArtHooks.BRIEF_OBJECTIVES.has("obj_no_such"), "the art hook has no unknown objective")

## The objectives of a map and a mode follow the mode: a hold, a take, or a
## mission goal with the civilians it has.
func test_objectives_per_map() -> void:
	for id in CFMaps.all_ids():
		var hold: Array = CFBriefing.objective_ids(id, "attack")
		check(hold == ["hold"], "attack holds on " + id, str(hold))
		var take: Array = CFBriefing.objective_ids(id, "defense")
		check(take == ["take"], "defense takes on " + id, str(take))
		var fight: Array = CFBriefing.objective_ids(id, "firefight")
		check(fight == ["take"], "firefight takes on " + id, str(fight))
		var rows: Array = CFBriefing.objective_rows(id, "attack")
		check(rows.size() == 1 and String((rows[0] as Dictionary)["id"]) == "hold", "one hold row on " + id)
		check(String((rows[0] as Dictionary)["icon"]) != "", "the hold row carries its art name on " + id)
	# The objective count is the map's own count, so the maps differ.
	var counts: Array = []
	for id in CFMaps.all_ids():
		counts.append(CFBriefing.objective_count(id))
		check(CFBriefing.objective_count(id) == (CFMaps.get_map(id)["objectives"] as Array).size(), "the count reads the map table on " + id)
	check(counts[0] == 2, "the Test map counts 2 objectives", str(counts))
	check(CFBriefing.objective_count(CFMaps.GRAND_ID) == 8, "Grand Citadel counts 8 objectives")
	check(counts[0] != counts[counts.size() - 1], "the maps do not all count the same")
	# A mission adds its goal and its civilian rows, in the one listing order.
	var mission_rows: Array = CFBriefing.objective_ids(CFMaps.DISTRICT_ID, "attack", "hold_the_line")
	check(mission_rows == ["hold", "survive", "civ_safe", "civ_limit"], "a defend mission briefs hold, survive and the civilian rows", str(mission_rows))
	var valley_rows: Array = CFBriefing.objective_ids(CFMaps.VALLEY_ID, "defense", "valley_push")
	check(valley_rows == ["take", "civ_safe", "civ_limit"], "a capture mission briefs take and the civilian rows", str(valley_rows))
	var fight_rows: Array = CFBriefing.objective_ids(CFMaps.TEST_ID, "firefight", "first_contact")
	check(fight_rows.has("take") and fight_rows.has("civ_safe"), "an eliminate mission briefs take and civilians", str(fight_rows))
	check(CFBriefing.goal_id("defend") == "hold" and CFBriefing.goal_id("capture") == "take", "the mission goals read as objective ids")
	check(CFBriefing.goal_id("no_such") == "take", "an unknown goal reads as take")

## The budget line of a map is the one budget table the picker uses.
func test_budget_line() -> void:
	for id in CFMaps.all_ids():
		var want: int = int(CFFactions.MAP_BUDGET[id])
		check(CFBriefing.budget(id) == want, "the budget of " + id + " matches the budget table", str(CFBriefing.budget(id)))
		check(CFBriefing.budget(id) == CFSquadBudget.budget_for_map(id), "the budget of " + id + " matches the picker")
		check(CFBriefing.budget_line(id) == "POINTS  %d" % want, "the budget line of " + id, CFBriefing.budget_line(id))
		check(CFBriefing.spend_line(id, 0) == "SPEND  0 OF %d" % want, "the spend line starts at 0 on " + id)
		check(CFBriefing.spend_line(id, 5) == "SPEND  5 OF %d" % want, "the spend line follows the spend on " + id)
		check(CFBriefing.spend_line(id, -3) == "SPEND  0 OF %d" % want, "a negative spend reads as 0 on " + id)
	var b: Dictionary = CFBriefing.brief(CFMaps.TEST_ID, "attack", CF.Team.US)
	check(int(b["budget"]) == 24, "the Test map brief carries 24 points")
	check(String(b["budget_line"]) == "POINTS  24", "the Test map brief line")
	check(String(b["title"]) == CFMaps.map_name(CFMaps.TEST_ID), "the brief carries the map name")
	check(String(b["line"]) == CFMaps.map_desc(CFMaps.TEST_ID), "the brief carries the one line of the map")
	check(String(b["header"]) == CFBriefing.header_line(CFMaps.TEST_ID, "attack", CF.Team.US), "the brief carries the header")
	check(String(b["header"]).contains("TEST MAP") and String(b["header"]).contains("ATTACK"), "the header names the map and the mode", String(b["header"]))
	check((b["objectives"] as Array).size() == 1, "the brief carries its objective rows")

## The briefing opens from the map flow, START opens the picker for the same map
## and the same budget, and BACK goes to map select. No battle starts here.
func test_briefing_flow() -> void:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	m.settings.reset_loadouts()
	_main_ui(m, "menu_page", "custom_map")
	_main_ui(m, "custom_pick_map", CFMaps.GRAND_ID)
	_main_ui(m, "custom_pick_mode", "attack")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	_main_ui(m, "custom_pick_force")
	check(m.menu_page == "custom_briefing", "NEXT opens the briefing before the picker", String(m.menu_page))
	check(m.screen == "menu", "the briefing stays in the menu")
	check(m.screen != "battle", "no battle starts from the briefing")
	check(String(m.custom_map_id) == CFMaps.GRAND_ID and String(m.custom_mode) == "attack" and int(m.custom_side) == CF.Team.US, "the briefing keeps the map, the mode and the side")
	# The panel words for that map come from the one table.
	var b: Dictionary = CFBriefing.brief(String(m.custom_map_id), String(m.custom_mode), int(m.custom_side))
	check(String(b["title"]) == "GRAND CITADEL", "the briefing names the chosen map", String(b["title"]))
	check(int(b["budget"]) == CFSquadBudget.budget_for_map(CFMaps.GRAND_ID), "the briefing shows the map budget")
	check(String(b["budget_line"]) == "POINTS  %d" % int(CFFactions.MAP_BUDGET[CFMaps.GRAND_ID]), "the briefing budget line matches the table")
	# START opens the picker for the same map with the same budget.
	_main_ui(m, "briefing_start")
	check(m.menu_page == "custom_loadout", "START opens the squad picker", String(m.menu_page))
	check(m.loadout_context == "custom", "the picker is the custom one")
	check(int(m.loadout_size) == CF.SIZE_GRAND, "the picker keeps the battle size")
	check(int(m._loadout_budget()) == CFSquadBudget.budget_for_map(CFMaps.GRAND_ID), "the picker keeps the map budget")
	check(m.loadout_slots.size() == 5, "the picker shows its 5 fixed slots")
	check(m.loadout_choices == CFLoadouts.saved_choices(m.settings, CF.Team.US, "attack", CF.SIZE_GRAND), "the picker opens on the force of that map")
	check(m.screen == "menu", "the picker still starts no battle")
	# BACK from the picker returns to the briefing, and BACK from the briefing
	# returns to map select.
	_main_ui(m, "menu_back")
	check(m.menu_page == "custom_briefing", "BACK from the picker returns to the briefing", String(m.menu_page))
	_main_ui(m, "briefing_back")
	check(m.menu_page == "custom_map", "BACK from the briefing returns to map select", String(m.menu_page))
	check(m.screen == "menu", "map select starts no battle either")
	# The same words for every map: the brief never comes back empty.
	for id in CFMaps.all_ids():
		var bb: Dictionary = CFBriefing.brief(id, "firefight", CF.Team.INS)
		check(String(bb["title"]) != "" and String(bb["line"]) != "", "the brief of " + id + " keeps its words")
		check((bb["objectives"] as Array).size() >= 1, "the brief of " + id + " keeps an objective row")
	# A map id the table does not know reads as the Test map, never blank.
	var bad: Dictionary = CFBriefing.brief("no_such_map", "attack", CF.Team.US)
	check(String(bad["map_id"]) == CFMaps.TEST_ID, "an unknown map reads as the Test map")
	check(String(bad["title"]) != "", "an unknown map still has a title")

## One screen tall at both canvases: the card, the header, the six objective
## rows, the budget line and the START word all end above the BACK button.
func test_layout() -> void:
	for vp in [Vector2(1280, 720), Vector2(1080, 608)]:
		var lay: Dictionary = CFGameUI.briefing_layout(vp)
		var card: Rect2 = lay["card"]
		var head: Rect2 = lay["head"]
		var budget: Rect2 = lay["budget"]
		var start: Rect2 = lay["start"]
		var row_h: float = float(lay["row_h"])
		var obj_bottom: float = float(lay["obj_top"]) + row_h * float(CFBriefing.ORDER.size())
		check(card.position.y >= 0.0 and card.end.y <= vp.y, "the map card fits at %s" % str(vp))
		check(card.size.x == (192.0 if vp.y < 640.0 else 256.0), "the card takes its art width at %s" % str(vp), str(card.size.x))
		check(head.position.y >= card.end.y, "the header sits under the card at %s" % str(vp))
		check(obj_bottom <= budget.position.y, "the six objective rows end above the budget line at %s" % str(vp))
		check(budget.end.y <= start.position.y, "the budget line ends above START at %s" % str(vp))
		check(start.end.y <= vp.y - 60.0, "START ends above the BACK button at %s" % str(vp))
		check(start.size.x >= 320.0 and start.size.y >= 44.0, "START keeps a tappable size at %s" % str(vp))
		check(start.end.x <= vp.x, "START stays on the canvas at %s" % str(vp))
	# The 1080 canvas is the tighter one: it still holds every row.
	var small: Dictionary = CFGameUI.briefing_layout(Vector2(1080, 608))
	check(bool(small["compact"]), "the 1080 canvas takes the compact layout")
	check(int(small["icon"]) == 16, "the compact layout takes the 16 px icons")
	var wide: Dictionary = CFGameUI.briefing_layout(Vector2(1280, 720))
	check(not bool(wide["compact"]), "the 1280 canvas takes the wide layout")
	check(int(wide["icon"]) == 32, "the wide layout takes the 32 px icons")

## The art hooks are wired, and every row keeps plain text when a sheet is not
## on the branch.
func test_art_hooks() -> void:
	check(CFArtHooks.map_card(192, "picked") == "frame_picked_192", "the 192 card frame name")
	check(CFArtHooks.map_card(256, "plain") == "frame_plain_256", "the 256 card frame name")
	check(CFArtHooks.map_card(256, "no_such") == "frame_plain_256", "an unknown card state reads as plain")
	check(CFArtHooks.map_card(120, "locked") == "frame_locked_192", "a narrow card reads as the 192 frame")
	check(CFArtHooks.is_brief_art("budget_line"), "the budget line mark is a brief hook")
	check(CFArtHooks.is_brief_art(CFBriefing.objective_icon_name("take", 32)), "the take icon is a brief hook")
	check(CFArtHooks.is_brief_art(CFArtHooks.map_card(256, "picked")), "the picked card is a brief hook")
	# A sheet that is not on the branch loads as null, so the panel draws plain.
	check(CFArtHooks.brief_paths("frame_no_such_192").is_empty(), "a missing sheet has no path")
	check(CFArtHooks.load_brief_art("frame_no_such_192") == null, "a missing sheet loads as null")
	var ui_src: String = CFUiSource.text()
	check(ui_src.contains("custom_briefing"), "the menu draws the briefing page")
	check(ui_src.contains("_draw_menu_custom_briefing"), "the briefing has its own draw pass")
	check(ui_src.contains("CFArtHooks.map_card("), "the panel takes the map card frame")
	check(ui_src.contains("CFArtHooks.load_brief_art("), "the panel loads the brief sheets")
	check(ui_src.contains("CFArtHooks.objective_icon_name(") or ui_src.contains("CFBriefing.brief("), "the panel reads the objective rows from the table")
	check(ui_src.contains("CFArtHooks.load_budget_line()"), "the panel takes the budget line mark")
	check(ui_src.contains("\"briefing_start\""), "the START word is wired")
	# The panel's own draw pass holds no stray word. The check reads that pass
	# alone, because the C3 split left the word in file comments elsewhere.
	var panel_src: String = _function_body(ui_src, "static func _draw_menu_custom_briefing")
	check(panel_src != "", "the briefing draw pass is found in the UI source")
	check(panel_src.contains("moved") == false, "no stray word in the panel")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("\"custom_briefing\""), "the controller opens the briefing")
	check(main_src.contains("\"briefing_start\""), "the controller wires START")
	check(main_src.contains("\"briefing_back\""), "the controller wires BACK")
	check(main_src.contains("_open_loadout(\"custom\")"), "START opens the custom picker")
	check(not main_src.contains("menu_page = \"custom_briefing\"\n\t\t\t_start_battle"), "the briefing never starts a battle")

func _init() -> void:
	test_objective_table()
	test_objectives_per_map()
	test_budget_line()
	test_briefing_flow()
	test_layout()
	test_art_hooks()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
