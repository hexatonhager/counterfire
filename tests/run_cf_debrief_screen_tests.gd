extends SceneTree
## Checks the end of mission debrief: it opens when a campaign mission or a
## custom game ends and the other battles keep the report, it shows the mission
## name, side, result word, reason line, objective rows and the four stat lines,
## a failed battle shows its reason, the layout is one screen tall at 1280 x 720
## and 1080 x 608, CONTINUE opens the next mission and BACK goes to the mission
## list, and the art hooks keep a plain text fallback.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

func _world(mission_id: String, map_id: String = "test", mode: String = "firefight", side: int = 0) -> SimWorld:
	return SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, map_id, mode, side, mission_id, CF.SIZE_SKIRMISH, [], [])

## A won campaign mission reads its words from the mission state.
func test_campaign_win() -> void:
	var w: SimWorld = _world("first_contact")
	w._set_result("us", "Insurgent cell killed or captured - the block is clear")
	var d: Dictionary = CFDebrief.build(w)
	check(String(d["title"]) == "FIRST CONTACT", "the debrief names the mission", String(d["title"]))
	check(String(d["side"]) == "US ARMY", "the debrief names the side", String(d["side"]))
	check(String(d["result"]) == "SUCCESS", "a won mission reads SUCCESS", String(d["result"]))
	check(bool(d["won"]), "the debrief knows the battle was won")
	check(String(d["reason"]) == "Insurgent cell killed or captured - the block is clear", "the reason line is the sim reason", String(d["reason"]))
	check(String(d["state"]) == "win", "a won mission takes the win frame", String(d["state"]))
	var rows: Array = d["rows"]
	check(rows.size() == 3, "the mission row plus the two Test map objectives", str(rows.size()))
	check(String((rows[0] as Dictionary)["id"]) == "goal_eliminate", "the mission goal row leads", String((rows[0] as Dictionary)["id"]))
	check(String((rows[0] as Dictionary)["name"]) == "TAKE", "an eliminate mission reads TAKE from the one table", String((rows[0] as Dictionary)["name"]))
	check(bool((rows[0] as Dictionary)["done"]), "the goal row is done on a win")
	check(String((rows[1] as Dictionary)["name"]) == "BAKERY" and String((rows[2] as Dictionary)["name"]) == "MARKET", "the map objective rows use the map names")
	var stats: Array = d["stats"]
	check(stats.size() == 4, "four stat lines", str(stats.size()))
	check(String((stats[0] as Dictionary)["id"]) == "time" and String((stats[0] as Dictionary)["label"]) == "MISSION TIME", "the first stat line is the mission time")
	check(String((stats[1] as Dictionary)["id"]) == "soldiers_lost" and String((stats[1] as Dictionary)["label"]) == "SOLDIERS LOST", "the second stat line is the soldiers lost")
	check(String((stats[2] as Dictionary)["id"]) == "civilians_lost" and String((stats[2] as Dictionary)["label"]) == "CIVILIANS LOST", "the third stat line is the civilians lost")
	check(String((stats[3] as Dictionary)["id"]) == "objectives_met" and String((stats[3] as Dictionary)["label"]) == "OBJECTIVES MET", "the fourth stat line is the objectives met")
	check(String((stats[0] as Dictionary)["mark"]) == "stat_time", "the time line carries its art mark")
	check(String((stats[1] as Dictionary)["mark"]) == "stat_squads", "the soldiers line carries its art mark")
	check(String((stats[2] as Dictionary)["mark"]) == "stat_civ", "the civilians line carries its art mark")
	check(String(d["rating"]) == "" and CFDebrief.rating_line(w) == "", "no rating line, the budget code gives no rating numbers")
	check(String(d["next_mission"]) == "hold_the_line", "the next campaign mission follows", String(d["next_mission"]))

## A lost battle reads FAILED and keeps the reason of the sim.
func test_campaign_failed() -> void:
	var w: SimWorld = _world("hold_the_line", "district", "attack", 0)
	w._set_result("ins", "Defenders lost all objectives")
	var d: Dictionary = CFDebrief.build(w)
	check(String(d["title"]) == "HOLD THE LINE", "the failed debrief names the mission")
	check(String(d["result"]) == "FAILED", "a lost mission reads FAILED", String(d["result"]))
	check(not bool(d["won"]), "the debrief knows the battle was lost")
	check(String(d["reason"]) == "Defenders lost all objectives", "a failed battle shows its reason", String(d["reason"]))
	check(String(d["state"]) == "loss", "a lost mission takes the loss frame", String(d["state"]))
	var rows: Array = d["rows"]
	check(not bool((rows[0] as Dictionary)["done"]), "the goal row is failed on a loss")
	var any_failed: bool = false
	for r in rows:
		if not bool((r as Dictionary)["done"]):
			any_failed = true
	check(any_failed, "at least one objective row is marked failed")
	check(String(d["next_mission"]) == "valley_push", "the next mission after Hold the Line is Twin Valley Push", String(d["next_mission"]))
	# A battle with no sim reason keeps a short plain line of its own.
	w.result_reason = ""
	var d2: Dictionary = CFDebrief.build(w)
	check(String(d2["reason"]) == "Mission failed.", "a missing reason falls to one plain line", String(d2["reason"]))
	var w6: SimWorld = _world("hold_the_line", "district", "attack", 0)
	w6._set_result("us", "")
	check(String(w6.result) == "us", "the won test battle ends for the player")
	check(CFDebrief.reason_line(w6) == "Mission complete.", "a won battle with no reason keeps one plain line", CFDebrief.reason_line(w6))

## Objective rows and the objectives met count follow the owner of each
## objective, and the civilians line follows the civilian total.
func test_rows_and_stats() -> void:
	var w: SimWorld = _world("", "district", "defense", 0)
	check(w.objectives.size() == 3, "Old District has three objectives")
	for i in range(w.objectives.size()):
		w.objectives[i]["owner_team"] = 0 if i < 2 else 1
	w._set_result("ins", "US force wiped out")
	var d: Dictionary = CFDebrief.build(w)
	var rows: Array = d["rows"]
	check(rows.size() == 3, "a custom game lists the map objectives only", str(rows.size()))
	check(int((rows[0] as Dictionary).get("id", "").substr(4)) == 0, "the row ids read the objective ids")
	check(bool((rows[0] as Dictionary)["done"]) and bool((rows[1] as Dictionary)["done"]) and not bool((rows[2] as Dictionary)["done"]), "each objective row follows its owner")
	var stats: Array = d["stats"]
	check(String((stats[3] as Dictionary)["value"]) == "2 OF 3", "objectives met counts the done rows", String((stats[3] as Dictionary)["value"]))
	check(String((stats[2] as Dictionary)["value"]) == "NONE", "a battle with no civilians reads NONE", String((stats[2] as Dictionary)["value"]))
	var w2: SimWorld = _world("first_contact")
	w2.civilian_total = 6
	w2.civilian_dead = 2
	w2._set_result("us", "ok")
	var s2: Array = CFDebrief.build(w2)["stats"]
	check(String((s2[2] as Dictionary)["value"]) == "2 OF 6", "the civilians lost line reads dead of total", String((s2[2] as Dictionary)["value"]))
	var w3: SimWorld = _world("first_contact")
	w3.civilian_total = 6
	w3.civilian_dead = 4
	w3.civilian_limit = 3
	w3.civilian_failed = true
	var d3: Dictionary = CFDebrief.build(w3)
	check(String(d3["state"]) == "civ_fail", "a civilian failure takes the civ_fail frame", String(d3["state"]))
	w3.result_time = 135.7
	var s3: Array = CFDebrief.build(w3)["stats"]
	check(String((s3[0] as Dictionary)["value"]) == "02:15", "the mission time reads minutes and seconds", String((s3[0] as Dictionary)["value"]))
	check(CFDebrief.time_text(0.0) == "00:00" and CFDebrief.time_text(3600.0) == "60:00" and CFDebrief.time_text(-5.0) == "00:00", "the time text holds its edges")
	var w4: SimWorld = _world("first_contact")
	w4.stats[0]["casualties"] = 3
	var s4: Array = CFDebrief.build(w4)["stats"]
	check(String((s4[1] as Dictionary)["value"]) == "3", "the soldiers lost line reads the side casualties", String((s4[1] as Dictionary)["value"]))
	# A custom game on a side with ins player reads the ins side name.
	var w5: SimWorld = _world("", "test", "firefight", 1)
	w5._set_result("ins", "held")
	var d5: Dictionary = CFDebrief.build(w5)
	check(String(d5["side"]) == "INSURGENT CELL", "the debrief names the side the player fought for", String(d5["side"]))
	check(String(d5["title"]) == CFMaps.map_name("test"), "a custom game is titled by its map", String(d5["title"]))
	check(String(d5["result"]) == "SUCCESS", "an ins win reads SUCCESS")
	check(String(d5["next_mission"]) == "", "a custom game has no next mission")
	check(bool(w5.player_won()), "the sim agrees the ins side won")

## The next mission of the campaign walks the mission list and stops at the end.
func test_next_mission() -> void:
	check(CFDebrief.next_mission_id("first_contact") == "hold_the_line", "first to second")
	check(CFDebrief.next_mission_id("hold_the_line") == "valley_push", "second to third")
	check(CFDebrief.next_mission_id("valley_push") == "valley_ambush", "third to fourth")
	check(CFDebrief.next_mission_id("valley_ambush") == "", "the last mission has no next")
	check(CFDebrief.next_mission_id("") == "", "no mission has no next")
	check(CFDebrief.next_mission_id("no_such") == "", "an unknown mission has no next")

## The layout fits one screen at both canvases with the nine rows of the biggest
## map and the four stat lines.
func test_layout() -> void:
	for vp in [Vector2(1280, 720), Vector2(1080, 608)]:
		var lay: Dictionary = CFGameUI.debrief_layout(vp)
		var panel: Rect2 = lay["panel"]
		var cont: Rect2 = lay["continue"]
		var back: Rect2 = lay["back"]
		var obj_bottom: float = float(lay["col_top"]) + float(lay["obj_row_h"]) * 9.0
		var stat_bottom: float = float(lay["col_top"]) + float(lay["stat_row_h"]) * 4.0
		check(panel.position.y >= 0.0 and panel.end.y < vp.y, "the panel fits the canvas at %s" % str(vp))
		check(panel.position.x >= 0.0 and panel.end.x <= vp.x, "the panel stays on the canvas at %s" % str(vp))
		check(obj_bottom <= panel.end.y, "nine objective rows end inside the panel at %s" % str(vp))
		check(stat_bottom <= panel.end.y, "four stat rows end inside the panel at %s" % str(vp))
		check(float(lay["reason_y"]) + float(lay["reason_step"]) * 2.0 <= float(lay["col_top"]), "two reason lines end above the columns at %s" % str(vp))
		check(cont.position.y >= panel.end.y, "CONTINUE sits under the panel at %s" % str(vp))
		check(cont.end.y <= vp.y and back.end.y <= vp.y, "both buttons stay on the canvas at %s" % str(vp))
		check(cont.size.y >= 44.0 and back.size.y >= 44.0, "both buttons stay tappable at %s" % str(vp))
		check(cont.position.x >= panel.position.x and back.end.x <= cont.position.x, "the buttons do not overlap at %s" % str(vp))
		check(not cont.intersects(panel) and not back.intersects(panel), "the buttons sit clear of the panel at %s" % str(vp))
	var small: Dictionary = CFGameUI.debrief_layout(Vector2(1080, 608))
	check(bool(small["compact"]), "the 1080 canvas takes the compact layout")
	check(CFArtHooks.debrief_panel(int((small["panel"] as Rect2).size.x * 0.5), "win") == "debrief_win_240", "the compact canvas takes the 240 frame")
	var wide: Dictionary = CFGameUI.debrief_layout(Vector2(1280, 720))
	check(not bool(wide["compact"]), "the 1280 canvas takes the wide layout")
	check(CFArtHooks.debrief_panel(int((wide["panel"] as Rect2).size.x * 0.5), "win") == "debrief_win_320", "the wide canvas takes the 320 frame")

## The art hooks of the debrief panel are wired with a plain fallback.
func test_art_hooks() -> void:
	check(CFArtHooks.debrief_panel(320, "win") == "debrief_win_320", "win at 320")
	check(CFArtHooks.debrief_panel(320, "loss") == "debrief_loss_320", "loss at 320")
	check(CFArtHooks.debrief_panel(240, "civ_fail") == "debrief_civ_fail_240", "civ_fail at 240")
	check(CFArtHooks.debrief_panel(480, "no_such") == "debrief_win_320", "an unknown state reads as win")
	check(CFArtHooks.is_debrief_art(CFArtHooks.debrief_panel(320, "loss")), "the frame is a debrief hook")
	check(CFArtHooks.stat_mark("stat_time") == "stat_time" and CFArtHooks.stat_mark("no_such") == "", "a stat mark falls to empty for an unknown stat")
	check(CFDebrief.STAT_MARKS["objectives_met"] == "", "the objectives line keeps plain text")
	check(CFArtHooks.load_debrief_art("no_such_sheet") == null, "a missing sheet loads as null")
	var ui_src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(ui_src.contains("_draw_debrief"), "the UI draws the debrief")
	check(ui_src.contains("CFArtHooks.debrief_panel("), "the debrief takes its frame from the art hooks")
	check(ui_src.contains("CFArtHooks.load_debrief_art("), "the debrief loads the marks from the art hooks")
	check(ui_src.contains("\"debrief_continue\"") and ui_src.contains("\"debrief_back\""), "the two words are wired")
	check(ui_src.contains("\"debrief\""), "the debrief is a screen of the UI")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("\"debrief_continue\"") and main_src.contains("\"debrief_back\""), "the controller wires both words")
	check(main_src.contains("screen = \"debrief\""), "the controller opens the debrief at the end of a battle")
	check(main_src.contains("CFDebrief.next_mission_id("), "CONTINUE reads the next mission from the debrief table")

## Reach the debrief from a campaign mission and from a custom game, with the
## two words doing their work. An existing mode keeps the report.
func test_flow() -> void:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	m.settings.reset_loadouts()
	# Campaign: First Contact ends on the debrief.
	m._start_mission("first_contact")
	check(m.screen == "battle" and m.battle_mission_id == "first_contact", "the campaign mission starts")
	m.world._set_result("us", "Insurgent cell killed or captured - the block is clear")
	m._finish_battle()
	check(m.screen == "debrief", "a campaign mission ends on the debrief", String(m.screen))
	var d: Dictionary = CFDebrief.build(m.world)
	check(String(d["title"]) == "FIRST CONTACT" and String(d["result"]) == "SUCCESS", "the campaign debrief shows its words")
	check(m.settings.is_mission_done("first_contact"), "the win still marks the mission DONE")
	_main_ui(m, "debrief_continue")
	check(m.screen == "menu" and m.menu_page == "mission_detail", "CONTINUE opens the next mission brief", String(m.menu_page))
	check(m.selected_mission_id == "hold_the_line", "CONTINUE picks the next mission", m.selected_mission_id)
	# A failed campaign mission shows its reason, and BACK goes to the list.
	m._start_mission("hold_the_line")
	for o in m.world.objectives:
		o["owner_team"] = m.world.ai_team()
	m.world._set_result("ins", "Defenders lost all objectives")
	m._finish_battle()
	check(m.screen == "debrief", "a failed mission also ends on the debrief", String(m.screen))
	var d2: Dictionary = CFDebrief.build(m.world)
	check(String(d2["result"]) == "FAILED" and String(d2["reason"]) == "Defenders lost all objectives", "the failed debrief shows FAILED and its reason", String(d2["reason"]))
	var rows: Array = d2["rows"]
	check(rows.size() >= 1 and not bool((rows[rows.size() - 1] as Dictionary)["done"]), "the lost objective rows read failed")
	_main_ui(m, "debrief_back")
	check(m.screen == "menu" and m.menu_page == "missions", "BACK opens the mission list", String(m.menu_page))
	# The last mission sends CONTINUE to the mission list.
	m._start_mission("valley_ambush")
	m.world._set_result("us", "Defense held")
	m._finish_battle()
	check(m.screen == "debrief", "the last mission ends on the debrief")
	check(String(CFDebrief.build(m.world)["next_mission"]) == "", "the last mission has no next")
	_main_ui(m, "debrief_continue")
	check(m.screen == "menu" and m.menu_page == "missions", "after the last mission CONTINUE opens the mission list", String(m.menu_page))
	# Custom: pick a map through the menu, start, end on the debrief.
	m._to_menu()
	_main_ui(m, "menu_page", "custom_map")
	_main_ui(m, "custom_pick_map", CFMaps.VALLEY_ID)
	_main_ui(m, "custom_pick_mode", "defense")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_SKIRMISH)
	_main_ui(m, "custom_pick_force")
	_main_ui(m, "briefing_start")
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.battle_custom, "the custom game starts and says it is custom")
	m.world._set_result("ins", "All objectives captured - defenders broken")
	m._finish_battle()
	check(m.screen == "debrief", "a custom game ends on the debrief", String(m.screen))
	var d3: Dictionary = CFDebrief.build(m.world)
	check(String(d3["title"]) == "TWIN VALLEY", "the custom debrief names the map", String(d3["title"]))
	check(String(d3["side"]) == "US ARMY", "the custom debrief names the side")
	check(String(d3["result"]) == "FAILED" and String(d3["reason"]) == "All objectives captured - defenders broken", "the custom debrief shows its reason", String(d3["reason"]))
	check((d3["rows"] as Array).size() == CFBriefing.objective_count(CFMaps.VALLEY_ID), "the custom debrief lists the map objectives", str((d3["rows"] as Array).size()))
	check((d3["stats"] as Array).size() == 4, "the custom debrief shows the four stat lines")
	_main_ui(m, "debrief_continue")
	check(m.screen == "menu" and m.menu_page == "missions", "a custom game CONTINUE opens the mission list", String(m.menu_page))
	# An existing mode keeps the after-action report.
	m._to_menu()
	m._start_existing_mode("classic")
	check(m.screen == "battle" and not m.battle_custom and m.battle_mission_id == "", "the existing mode starts as a plain battle")
	m.world._set_result("us", "Insurgent cell surrendered - the block is clear")
	m._finish_battle()
	check(m.screen == "report", "an existing mode keeps the after-action report", String(m.screen))

func _init() -> void:
	test_campaign_win()
	test_campaign_failed()
	test_rows_and_stats()
	test_next_mission()
	test_layout()
	test_art_hooks()
	test_flow()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
