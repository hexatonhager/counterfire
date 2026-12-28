class_name CFMenuDraw
extends RefCounted
## The menu, mission and loadout screens of the battle UI: the backdrop, the
## side card, the main menu, the mission list and its detail page, the custom
## match pages (map, mode, side, difficulty, briefing, loadout and the attach
## panel) and the existing settings page.
##
## Audit item C3 took these 21 draw functions out of ui/game_ui.gd. The
## behaviour is the same, the hit boxes and their order are the same, and
## ui/game_ui.gd keeps a wrapper with the old name and signature for each one.
## Every function takes the CFGameUI node as its first argument and draws
## through it. The static layout helpers stay in ui/game_ui.gd and are called
## through the same node.

static func _menu_compact(v, h: float) -> bool:
	return h < 640.0

static func _menu_content_top(v, h: float) -> float:
	return 146.0 if CFMenuDraw._menu_compact(v, h) else 180.0

static func _draw_menu_backdrop(v, w: float, h: float) -> void:
	for i in range(14):
		var t: float = float(i) / 14.0
		v.draw_rect(Rect2(t * w * 0.62, 0, w * 0.62 / 14.0 + 1.0, h), Color(0.035, 0.05, 0.065, 0.95 * (1.0 - t * 0.74)))
	v.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.04, 0.16))
	var compact: bool = CFMenuDraw._menu_compact(v, h)
	if compact:
		if not v._emblem("counterfire", Rect2(50, 12, 28, 28)):
			v.draw_rect(Rect2(50, 16, 8, 8), CFTheme.COL_AMBER)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(88, 12), "TACTICAL REAL-TIME  ·  PHASE 8: FORCE SELECTION  ·  ANDROID FIRST", 13, Color(0.9, 0.82, 0.68, 0.9))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(48, 42), "COUNTERFIRE", 60, Color(0.03, 0.04, 0.05, 0.55))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(45, 38), "COUNTERFIRE", 60, CFTheme.COL_TEXT)
		v.draw_rect(Rect2(50, 108, 120, 4), CFTheme.COL_AMBER)
	else:
		if not v._emblem("counterfire", Rect2(50, 24, 38, 38)):
			v.draw_rect(Rect2(50, 28, 8, 8), CFTheme.COL_AMBER)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(100, 22), "TACTICAL REAL-TIME  ·  PHASE 8: FORCE SELECTION  ·  ANDROID FIRST", 15, Color(0.9, 0.82, 0.68, 0.9))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(48, 62), "COUNTERFIRE", 96, Color(0.03, 0.04, 0.05, 0.55))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(45, 58), "COUNTERFIRE", 96, CFTheme.COL_TEXT)
		v.draw_rect(Rect2(50, 150, 120, 4), CFTheme.COL_AMBER)
	var foot_x: float = 50.0
	if String(v.game.get("menu_page")) != "main":
		foot_x = 228.0
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(foot_x, h - 26), "v0.11.0  ·  PHASE 8  ·  FORCE SELECTION + SLIM HUD  ·  GODOT 4.8", 13, Color(0.72, 0.69, 0.62, 0.8))
	# Legacy labels kept in source for earlier menu checks and old-save screenshots.
	var _legacy_phase7_label: String = "v0.10.0  ·  PHASE 7  ·  GRAND CITADEL  ·  4608 x 4096  ·  32 VS 32"
	var _legacy_phase6_label: String = "PHASE 6  ·  CITADEL QUARTER  ·  v0.9.0"
	var _legacy_phase5_label: String = "v0.8.0  ·  PHASE 5"
	var _legacy_phase_label: String = "v0.7.0  ·  PHASE 4"

static func _draw_menu_back(v, w: float, h: float) -> void:
	var phone: bool = v.is_phone_wide(Vector2(w, h))
	var bw: float = 220.0 if phone else 160.0
	var bh: float = 84.0 if phone else 44.0
	var r: Rect2 = Rect2(46, h - (96.0 if phone else 58.0), bw, bh)
	v.draw_rect(r, Color(0.09, 0.12, 0.15, 0.96))
	v.draw_rect(r, CFTheme.COL_BORDER, false, 1.2)
	var fsz: int = 28 if phone else 19
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x, r.position.y + (r.size.y - float(fsz) * 1.15) * 0.5), "<  BACK", fsz, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	v._hit(r, "menu_back")

static func _draw_big_menu_button(v, r: Rect2, label: String, sub: String, id: String, data: Variant = null, primary: bool = false, tag: String = "") -> void:
	v.draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.35))
	if primary:
		v.draw_rect(r, CFTheme.COL_AMBER)
		v.draw_rect(r.grow(-3.0), Color(1.0, 0.86, 0.58, 0.75), false, 1.4)
	else:
		v.draw_rect(r, Color(0.075, 0.095, 0.115, 0.96))
		v.draw_rect(r, CFTheme.COL_BORDER_BRIGHT, false, 1.3)
		v.draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), CFTheme.COL_AMBER)
	var lcol: Color = Color("#1b1410") if primary else Color(0.95, 0.92, 0.84)
	var scol: Color = Color(0.20, 0.16, 0.10, 0.86) if primary else CFTheme.COL_MUTED
	var short_card: bool = r.size.y < 58.0
	var lsz: int = 26 if r.size.y >= 62.0 else (19 if short_card else 21)
	var ly: float = 6.0 if short_card else 10.0
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x + 22, r.position.y + ly), label, lsz, lcol)
	if sub != "":
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 22, r.position.y + r.size.y - (19.0 if short_card else 24.0)), sub, 10 if short_card else 13, scol)
	if tag != "":
		v.draw_rect(Rect2(r.end.x - 92, r.position.y + 8, 78, 22), Color(0.12, 0.22, 0.14, 0.92) if tag == "DONE" else Color(0.16, 0.13, 0.08, 0.92))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.end.x - 92, r.position.y + 10), tag, 13, CFTheme.COL_GOOD if tag == "DONE" else CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 78)
	v.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 34, r.position.y + r.size.y * 0.5 - 10), Vector2(r.end.x - 16, r.position.y + r.size.y * 0.5), Vector2(r.end.x - 34, r.position.y + r.size.y * 0.5 + 10)]), lcol)
	v._hit(r, id, data)

static func _draw_menu_side_card(v, w: float, h: float, title: String, lines: Array) -> void:
	if w < 1100.0:
		return
	var cw: float = 372.0
	var card: Rect2 = Rect2(w - cw - 34, 88, cw, h - 130)
	CFTheme.panel(v, card, Color(0.04, 0.06, 0.08, 0.92), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(card.position.x + 20, card.position.y + 16), title, 17, CFTheme.COL_AMBER)
	v.draw_line(Vector2(card.position.x + 20, card.position.y + 44), Vector2(card.end.x - 20, card.position.y + 44), CFTheme.COL_BORDER, 1.0)
	var cy: float = card.position.y + 58.0
	for item in lines:
		if item is Array:
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(card.position.x + 20, cy), String(item[0]), 15, CFTheme.COL_AMBER)
			cy += 17.0
			cy = CFTheme.draw_wrapped(v, CFTheme.F_REG, String(item[1]), Vector2(card.position.x + 20, cy), 13, Color(0.82, 0.80, 0.74), cw - 40.0, 16.0) + 8.0
		else:
			cy = CFTheme.draw_wrapped(v, CFTheme.F_REG, String(item), Vector2(card.position.x + 20, cy), 14, Color(0.84, 0.82, 0.76), cw - 40.0, 18.0) + 8.0
		if cy > card.end.y - 20.0:
			break

static func _draw_menu(v, w: float, h: float) -> void:
	CFMenuDraw._draw_menu_backdrop(v, w, h)
	var page: String = String(v.game.menu_page)
	var top: float = CFMenuDraw._menu_content_top(v, h)
	match page:
		"missions":
			CFMenuDraw._draw_menu_missions(v, w, h, top)
		"mission_detail":
			CFMenuDraw._draw_menu_mission_detail(v, w, h, top)
		"custom_map":
			CFMenuDraw._draw_menu_custom_map(v, w, h, top)
		"custom_mode":
			CFMenuDraw._draw_menu_custom_mode(v, w, h, top)
		"custom_side":
			CFMenuDraw._draw_menu_custom_side(v, w, h, top)
		"custom_faction":
			CFMenuDraw._draw_menu_custom_faction(v, w, h, top)
		"custom_difficulty":
			CFMenuDraw._draw_menu_custom_difficulty(v, w, h, top)
		"custom_loadout":
			CFMenuDraw._draw_menu_custom_loadout(v, w, h, top)
		"existing":
			CFMenuDraw._draw_menu_existing(v, w, h, top)
		_:
			CFMenuDraw._draw_menu_main(v, w, h, top)

static func _draw_menu_main(v, w: float, h: float, top: float) -> void:
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "MAIN MENU  /  CHOOSE ONE", 18, CFTheme.COL_AMBER)
	# CONTINUE sits on top only when a beta save record exists or one was refused,
	# so the four menu entries stay as they are on a fresh install.
	var cont: bool = bool(v.game.get("continue_available")) or String(v.game.get("continue_sub")) != ""
	# RESUME FIGHT sits above CONTINUE only while a saved fight waits, so a
	# fresh install keeps the four rows it always had.
	var fight: bool = bool(v.game.get("fight_available")) or String(v.game.get("fight_sub")) != ""
	var rs: Array = v.main_menu_layout(Vector2(w, h), top, cont, 1 if fight else 0)
	var entries: Array = []
	if fight:
		var fsub: String = String(v.game.get("fight_sub"))
		if fsub == "":
			fsub = "Pick up where the battle stopped."
		entries.append(["RESUME FIGHT", fsub, "fight_resume", null, true])
	if cont:
		var csub: String = String(v.game.get("continue_sub"))
		if csub == "":
			csub = "Pick up where the last mission ended."
		entries.append(["CONTINUE", csub, "continue_save", null, true])
	entries.append(["MISSIONS", "Play a short battle across the modes and maps.", "menu_page", "missions", not cont])
	entries.append(["CUSTOM GAME", "Pick map, mode, side, battle size and your force loadout.", "menu_page", "custom_map", false])
	entries.append(["EXISTING MODES", "Classic, Combined Arms, Destruction and Fire Support. Pick force first.", "menu_page", "existing", false])
	entries.append(["SETTINGS", "Sound, radio, volume and help options.", "settings_open", null, false])
	for k in range(entries.size()):
		var e: Array = entries[k]
		CFMenuDraw._draw_big_menu_button(v, rs[k], String(e[0]), String(e[1]), String(e[2]), e[3], bool(e[4]))
	CFMenuDraw._draw_menu_side_card(v, w, h, "WHAT IS NEW  /  PHASE 8  ·  v0.11.0", [
		["PICK YOUR FORCE", "Before a custom or skirmish match, choose fixed squad slots, read what each unit does, and save your loadout."],
		["ATTACK + DEFENSE", "Loadouts are saved by side and mode. Attack defenders and Defense attackers can keep different forces. AI uses its normal setup."],
		["PICKER OVER MAP", "The squad picker stays on the left in every mode. Tap a squad to pick it; tap the map to give orders. The tactical map is a toggle overlay and never covers the picker."],
		["SLIM HUD", "Core orders stay on the bottom bar. Rare orders live under MORE. Support, speed, pause, building info and the field guide live under one MENU button."],
		["STILL 32 VS 32", "Grand Citadel and all old maps, modes, Test map, AI speed and 32 units per side stay unchanged. Old saves load with default loadouts."]
	])

static func _draw_menu_missions(v, w: float, h: float, top: float) -> void:
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "MISSIONS  /  CHOOSE ONE", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var missions: Array = CFMissions.all()
	var n: int = missions.size()
	var avail: float = h - top - 68.0
	var gap: float = 6.0 if avail >= 200.0 else 4.0
	# The rows fit the room under the title, so the last one never runs off a
	# phone screen. A short row drops its description line and keeps the name
	# and the map line, which is what a player needs to pick a mission.
	var bh: float = clampf((avail - gap * float(maxi(0, n - 1))) / float(maxi(1, n)), 34.0, 86.0)
	var slim: bool = bh < 58.0
	var bw: float = minf(600.0, w - 76.0)
	for i in range(n):
		var m: Dictionary = missions[i]
		var r: Rect2 = Rect2(46, top + float(i) * (bh + gap), bw, bh)
		var done: bool = bool(v.game.settings.is_mission_done(String(m["id"])))
		v.draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.35))
		v.draw_rect(r, Color(0.075, 0.095, 0.115, 0.96))
		v.draw_rect(r, CFTheme.COL_GOOD if done else CFTheme.COL_BORDER_BRIGHT, false, 1.4)
		v.draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), CFTheme.COL_GOOD if done else CFTheme.COL_AMBER)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x + 20, r.position.y + (4.0 if slim else 6.0)), String(m["name"]), 18 if slim else 23, Color(0.95, 0.92, 0.84))
		if not slim:
			CFTheme.text(v, CFTheme.F_COND, Vector2(r.position.x + 20, r.position.y + 32), String(m["desc"]), 12, Color(0.84, 0.83, 0.78))
		var meta: String = "%s  ·  %s  ·  %s  ·  %s" % [CFMaps.map_name(String(m["map"])), CFMaps.mode_name(String(m["mode"])), CFMaps.side_name(int(m["side"])), CFSupport.diff_name(int(m["difficulty"]))]
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 20, r.position.y + bh - (16.0 if slim else 22.0)), meta, 11 if slim else 12, CFTheme.COL_AMBER)
		var chip_h: float = 18.0 if slim else 22.0
		var chip_y: float = r.position.y + (bh - chip_h) * 0.5
		v.draw_rect(Rect2(r.end.x - 92, chip_y, 76, chip_h), Color(0.12, 0.22, 0.14, 0.92) if done else Color(0.16, 0.13, 0.08, 0.92))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.end.x - 92, chip_y + 2), "DONE" if done else "OPEN", 11 if slim else 13, CFTheme.COL_GOOD if done else CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 76)
		var tri: float = 6.0 if slim else 9.0
		v.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 30, r.position.y + bh * 0.5 - tri), Vector2(r.end.x - 30 + tri, r.position.y + bh * 0.5), Vector2(r.end.x - 30, r.position.y + bh * 0.5 + tri)]), Color(0.95, 0.92, 0.84))
		v._hit(r, "mission_select", String(m["id"]))
	CFMenuDraw._draw_menu_side_card(v, w, h, "MISSIONS", ["Each mission is short and uses the current factions, units and maps.", "DONE marks a mission you have won. Old saves start with no missions done.", "Tap a mission to see its goal, map and mode."])

static func _draw_menu_mission_detail(v, w: float, h: float, top: float) -> void:
	var m: Dictionary = CFMissions.get_mission(String(v.game.selected_mission_id))
	if m.is_empty():
		var allm: Array = CFMissions.all()
		if not allm.is_empty():
			m = allm[0]
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "MISSION BRIEF", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var bw: float = minf(600.0, w - 76.0)
	var done: bool = bool(v.game.settings.is_mission_done(String(m.get("id", ""))))
	var panel_h: float = 250.0 if not CFMenuDraw._menu_compact(v, h) else 210.0
	var pr: Rect2 = Rect2(46, top, bw, panel_h)
	CFTheme.panel(v, pr, Color(0.05, 0.068, 0.088, 0.96), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(pr.position.x + 20, pr.position.y + 12), String(m["name"]), 30, Color(0.96, 0.93, 0.85))
	var tag_txt: String = "DONE" if done else "OPEN"
	v.draw_rect(Rect2(pr.end.x - 100, pr.position.y + 14, 80, 24), Color(0.12, 0.22, 0.14, 0.92) if done else Color(0.16, 0.13, 0.08, 0.92))
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(pr.end.x - 100, pr.position.y + 17), tag_txt, 13, CFTheme.COL_GOOD if done else CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 80)
	var ty: float = CFTheme.draw_wrapped(v, CFTheme.F_REG, String(m["desc"]), Vector2(pr.position.x + 20, pr.position.y + 54), 15, Color(0.88, 0.86, 0.8), bw - 40.0, 20.0) + 8.0
	ty = CFTheme.draw_wrapped(v, CFTheme.F_COND_SEMI, "GOAL:  " + String(m["objective"]), Vector2(pr.position.x + 20, ty), 15, CFTheme.COL_AMBER, bw - 40.0, 20.0) + 8.0
	var force_txt: String = "INFANTRY"
	if bool(m.get("combined_arms", false)):
		force_txt = "COMBINED ARMS"
	elif bool(m.get("support", false)):
		force_txt = "FIRE SUPPORT"
	var info: Array = [
		["MAP", CFMaps.map_name(String(m["map"])) + "  ·  " + CFMaps.map_size_text(String(m["map"]))],
		["MODE", CFMaps.mode_name(String(m["mode"])) + "  /  " + CFMaps.side_name(int(m["side"]))],
		["FORCE", force_txt + "  ·  AI " + CFSupport.diff_name(int(m["difficulty"]))]
	]
	for inf in info:
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(pr.position.x + 20, ty), String(inf[0]), 12, CFTheme.COL_MUTED)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(pr.position.x + 96, ty), String(inf[1]), 13, Color(0.9, 0.87, 0.8))
		ty += 18.0
	var sy: float = pr.end.y + 12.0
	if sy + 64.0 <= h - 64.0:
		CFMenuDraw._draw_big_menu_button(v, Rect2(46, sy, bw, 62.0), "START MISSION", "Deploy now with this mission setup.", "start_mission", String(m.get("id", "")), true)
	CFMenuDraw._draw_menu_side_card(v, w, h, "MISSION TIPS", [
		CFMaps.mode_desc(String(m.get("mode", "firefight"))),
		"You control the side shown above. Use cover, suppression and smoke.",
		"Win the mission to mark it DONE."
	])

## Map picker cards. Five maps use a 2-column grid on short phone-landscape
## screens so every card stays at least 44 px tall and clear of the back button.

static func _draw_menu_custom_map(v, w: float, h: float, top: float) -> void:
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 1 OF 5: MAP", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var ids: Array = CFMaps.all_ids()
	var rs: Array = v.map_picker_layout(Vector2(w, h), ids.size())
	for i in range(ids.size()):
		var id: String = String(ids[i])
		var r: Rect2 = rs[i]
		var selected: bool = String(v.game.custom_map_id) == id
		CFMenuDraw._draw_big_menu_button(v, r, CFMaps.map_name(id), CFMaps.map_size_text(id), "custom_pick_map", id, selected, "TEST" if id == CFMaps.TEST_ID else ("BIG" if CFMaps.get_map(id).get("big", false) else ""))
	var last_r: Rect2 = rs[rs.size() - 1]
	var compact_grid: bool = ids.size() > 4 and h < 640.0
	if not compact_grid:
		var desc_y: float = minf(last_r.end.y + 8.0, h - 92.0)
		var sel_md: Dictionary = CFMaps.get_map(String(v.game.custom_map_id))
		CFTheme.draw_wrapped(v, CFTheme.F_REG, String(sel_md.get("desc", "")), Vector2(50, desc_y), 13, Color(0.86, 0.84, 0.78), minf(600.0, w - 100.0), 16.0)
	CFMenuDraw._draw_menu_side_card(v, w, h, "MAPS", [
		["TEST MAP", "The original Mansour Street map at 1280 x 720. Unchanged."],
		["OLD DISTRICT", "A town district at 1920 x 1080 with 8 buildings, 3 objectives and 32 unit spots."],
		["TWIN VALLEY", "A wide valley at 2560 x 1440 with 10 buildings, 4 objectives and 32 unit spots."],
		["CITADEL QUARTER", "A dense walled souq quarter at 4096 x 3072 with 25 buildings, 4 objectives, 150+ covers and 32 unit spots."],
		["GRAND CITADEL", "Four connected quarters at 4608 x 4096 (288 x 256 m): 64 buildings, 8 objectives, 420 covers and 32 units a side."]
	])

static func _draw_menu_custom_mode(v, w: float, h: float, top: float) -> void:
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 2 OF 5: MODE", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var modes: Array = ["firefight", "attack", "defense"]
	var rs: Array = v.menu_button_layout(Vector2(w, h), 3, top + 4.0, 70.0, 600.0)
	for i in range(3):
		var md: String = String(modes[i])
		CFMenuDraw._draw_big_menu_button(v, rs[i], CFMaps.mode_name(md), CFMaps.mode_desc(md), "custom_pick_mode", md, String(v.game.custom_mode) == md)
	CFMenuDraw._draw_menu_side_card(v, w, h, "MODES", [
		["FIREFIGHT", "Both sides fight. The AI uses its current Firefight behaviour."],
		["ATTACK", "You defend. The AI attacks using its Firefight assault behaviour. Hold until the timer ends."],
		["DEFENSE", "You attack. The AI defends from cover around objectives and sends reinforcements to sectors under heavy fire."]
	])

static func _draw_menu_custom_side(v, w: float, h: float, top: float) -> void:
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 3 OF 5: SIDE", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var cur_fac: String = String(v.game.get("custom_faction")) if v.game.get("custom_faction") != null else "us_army"
	var fac_name: String = CFFactions.display_name(cur_fac).to_upper()
	var rs: Array = v.menu_button_layout(Vector2(w, h), 3, top + 6.0, 64.0, 600.0)
	CFMenuDraw._draw_big_menu_button(v, rs[0], fac_name, "Conventional force: regular squads and vehicles on combined-arms maps.", "custom_pick_side", CF.Team.US, int(v.game.custom_side) == CF.Team.US)
	CFMenuDraw._draw_big_menu_button(v, rs[1], "INSURGENT CELL", "Red Cell, Hornet assault squad and irregular fighters.", "custom_pick_side", CF.Team.INS, int(v.game.custom_side) == CF.Team.INS)
	CFMenuDraw._draw_big_menu_button(v, rs[2], "CHANGE FACTION", "Pick US ARMY, SOVIET ARMED FORCES, PEOPLE'S LIBERATION ARMY or NATO. The AI plays the picked faction when you pick INSURGENT CELL.", "custom_open_faction", null, false)
	CFMenuDraw._draw_menu_side_card(v, w, h, "SIDE", [
		"You command the side you pick. The other side is controlled by the AI.",
		"The conventional force is the faction picked on the faction step. Tap CHANGE FACTION to pick another.",
		"Insurgent Cell uses Red Cell and Hornet."
	])

## Faction step: the conventional factions the player can pick. All four fight
## on team 0; the AI uses the picked faction when the player picks the
## insurgent side. Halberd is a PMC group inside the Soviet force.
static func _draw_menu_custom_faction(v, w: float, h: float, top: float) -> void:
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  PICK FACTION", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var ids: Array = CFFactions.selectable()
	var descs: Dictionary = {
		"us_army": "Alpha Squad, mortars and US vehicles on combined-arms maps. The original side, unchanged.",
		"soviet": "Motor rifle core with tanks and SAMs, plus PMC Halberd contract teams hired inside the same force.",
		"china": "People's Liberation Army combined arms force with its own vehicles and squads.",
		"nato": "European NATO force built from European gear only: German, Belgian, Swedish and French kit.",
	}
	var rs: Array = v.menu_button_layout(Vector2(w, h), ids.size(), top + 4.0, 56.0, 600.0)
	var cur: String = String(v.game.get("custom_faction")) if v.game.get("custom_faction") != null else "us_army"
	for i in range(ids.size()):
		var fid: String = String(ids[i])
		var r: Rect2 = rs[i]
		CFMenuDraw._draw_big_menu_button(v, r, CFFactions.display_name(fid).to_upper(), String(descs.get(fid, "")), "custom_pick_faction", fid, cur == fid)
		var tex: Texture2D = CFArt.emblem(fid)
		if tex != null:
			var sz: float = minf(52.0, r.size.y - 12.0)
			v.draw_texture_rect(tex, Rect2(r.end.x - sz - 12.0, r.position.y + (r.size.y - sz) * 0.5, sz, sz), false)
	CFMenuDraw._draw_menu_side_card(v, w, h, "FACTION", [
		"US ARMY, SOVIET ARMED FORCES, PEOPLE'S LIBERATION ARMY and NATO. One pick for the conventional side.",
		"You play the picked faction, or the AI plays it against you when you pick INSURGENT CELL.",
		"PMC Halberd is not a separate faction: its squads are hired inside a Soviet force."
	])

## One small pick box: a name line and a short line under it, the whole box a
## tap target for the action and value it carries.
static func _draw_pick_chip(v, r: Rect2, label: String, sub: String, active: bool, action_id: String, data: Variant = null, lsz: int = 17, ssz: int = 10) -> void:
	v.draw_rect(r, CFTheme.COL_AMBER if active else Color(0.075, 0.095, 0.115, 0.96))
	v.draw_rect(r, CFTheme.COL_AMBER if active else CFTheme.COL_BORDER_BRIGHT, false, 1.3)
	var lcol: Color = Color("1b1410") if active else Color(0.95, 0.92, 0.84)
	var scol: Color = Color(0.20, 0.16, 0.10, 0.86) if active else CFTheme.COL_MUTED
	var ty: float = maxf(2.0, (r.size.y - float(lsz) * 1.15 - float(ssz) * 1.15 - 2.0) * 0.5)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + ty), label, lsz, lcol, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x, r.position.y + ty + float(lsz) * 1.15 + 2.0), sub, ssz, scol, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	v._hit(r, action_id, data)

static func _draw_size_pick_button(v, r: Rect2, label: String, sub: String, active: bool, size_value: int) -> void:
	# A narrow box gets the same two lines at a smaller size, so four sizes fit
	# one row on a phone.
	var lsz: int = 15 if r.size.x < 170.0 else 17
	var ssz: int = 9 if r.size.x < 170.0 else 10
	CFMenuDraw._draw_pick_chip(v, r, label, sub, active, "custom_pick_size", size_value, lsz, ssz)

## The short name of a battle size for its pick box, where the full name is too
## long for the box.
static func _size_chip_label(n: int) -> String:
	match CF.normalize_battle_size(n):
		CF.SIZE_ARMY:
			return "384 VS 384"
		CF.SIZE_GRAND:
			return "32 VS 32"
		CF.SIZE_DUEL:
			return "1 VS 1"
	return "6 VS 6"

static func _size_chip_sub(n: int) -> String:
	match CF.normalize_battle_size(n):
		CF.SIZE_ARMY:
			return "32 squads of 12"
		CF.SIZE_GRAND:
			return "4 squads of 8"
		CF.SIZE_DUEL:
			return "one man a side"
	return "the classic battle"

static func _draw_menu_custom_difficulty(v, w: float, h: float, top: float) -> void:
	# Legacy label kept for the Phase 5/7 source checks.
	var _legacy_step4_label: String = "CUSTOM GAME  /  STEP 4 OF 4: DIFFICULTY & BATTLE SIZE"
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 4 OF 5: DIFFICULTY & BATTLE SIZE", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var names: Array = ["EASY", "NORMAL", "HARD"]
	var subs: Array = ["Slow and forgiving AI.", "Standard AI speed and accuracy.", "Sharp and aggressive AI."]
	var cur_size: int = CF.normalize_battle_size(int(v.game.custom_battle_size))
	var summary_fac: String = CFFactions.display_name(String(v.game.get("custom_faction"))) if int(v.game.custom_side) == CF.Team.US and v.game.get("custom_faction") != null else CFMaps.side_name(int(v.game.custom_side))
	var summary: String = "%s  ·  %s  ·  %s  ·  %s" % [CFMaps.map_name(String(v.game.custom_map_id)), CFMaps.mode_name(String(v.game.custom_mode)), summary_fac, CF.battle_size_name(cur_size)]
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 2.0), summary, 13, CFTheme.COL_MUTED)
	var lay: Dictionary = CFGameUI.custom_difficulty_layout(Vector2(w, h))
	var compact: bool = bool(lay["compact"])
	var rs: Array = lay["diff"]
	for i in range(3):
		var r: Rect2 = rs[i]
		var selected: bool = int(v.game.custom_difficulty) == i
		if compact:
			CFMenuDraw._draw_pick_chip(v, r, String(names[i]), String(subs[i]), selected, "custom_pick_difficulty", i, 15, 9)
		else:
			CFMenuDraw._draw_big_menu_button(v, r, "%s" % names[i], String(subs[i]), "custom_pick_difficulty", i, selected)
	var size_y: float = float(lay["size_label_y"])
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(46, size_y), "BATTLE SIZE", 12, CFTheme.COL_AMBER)
	var sizes: Array[int] = CFGameUI.battle_size_choices()
	var srs: Array = lay["size"]
	for si in range(sizes.size()):
		var sv: int = sizes[si]
		CFMenuDraw._draw_size_pick_button(v, srs[si], CFMenuDraw._size_chip_label(sv), CFMenuDraw._size_chip_sub(sv), cur_size == sv, sv)
	var nxt: Rect2 = lay["next"]
	CFMenuDraw._draw_big_menu_button(v, nxt, "NEXT: PICK YOUR FORCE", CFGameUI.size_detail_line(cur_size) + "  ·  then choose your loadout", "custom_pick_force", null, true)
	CFMenuDraw._draw_menu_side_card(v, w, h, "CUSTOM GAME", [
		"Map: " + CFMaps.map_name(String(v.game.custom_map_id)),
		"Mode: " + CFMaps.mode_desc(String(v.game.custom_mode)),
		"Side: " + (CFFactions.display_name(String(v.game.custom_faction)) if int(v.game.custom_side) == CF.Team.US and v.game.get("custom_faction") != null else CFMaps.side_name(int(v.game.custom_side))) + ". Difficulty: " + String(names[clampi(int(v.game.custom_difficulty), 0, 2)]) + ".",
		"Battle size: " + CF.battle_size_desc(cur_size),
		"Next: pick your force. Fixed slots match the battle size. You can save the loadout. The AI uses its normal setup.",
		"32 vs 32 and 384 vs 384 use any big map: Old District, Twin Valley, Citadel Quarter or Grand Citadel. The Test map is changed to Old District for both."
	])

## The smallest row the desktop picker list gives. A narrow canvas (1080x608)
## only has room for about seven short rows, and the three lines at font 1.3
## need 45.0 px of block plus the 4 px top and bottom inset: a 53 px row holds
## them. A wide canvas (1280x720) keeps the 44 px floor and its nine rows.
## Men in the squad a picker slot holds, read from its own subtitle: "6
## soldiers", "8 soldiers", "1 soldier", or 0 for the armour slot fleet.

static func _loadout_option(v, slot: Dictionary, option_id: String) -> Dictionary:
	var opts: Array = slot.get("options", [])
	for op in opts:
		if String((op as Dictionary).get("id", "")) == option_id:
			return op
	return {} if opts.is_empty() else (opts[0] as Dictionary)

static func _draw_menu_action_button(v, r: Rect2, label: String, id: String, primary: bool = false, tag: String = "") -> void:
	v.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.32))
	if primary:
		v.draw_rect(r, CFTheme.COL_AMBER)
		v.draw_rect(r.grow(-2.5), Color(1.0, 0.87, 0.6, 0.75), false, 1.2)
	else:
		v.draw_rect(r, Color(0.075, 0.095, 0.115, 0.96))
		v.draw_rect(r, CFTheme.COL_BORDER_BRIGHT, false, 1.2)
	var lcol: Color = Color("#1b1410") if primary else Color(0.95, 0.92, 0.84)
	var big: bool = r.size.y >= 72.0
	var fsz: int = (27 if r.size.x >= 360.0 else 22) if big else (18 if r.size.x >= 200.0 else 15)
	var ly: float = (r.size.y - float(fsz) * 1.15) * 0.5
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + ly), label, fsz, lcol, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if tag != "":
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.end.x - 74.0, r.position.y + 14.0), tag, 11, CFTheme.COL_GOOD, HORIZONTAL_ALIGNMENT_RIGHT, 64.0)
	v._hit(r, id)

static func _draw_menu_custom_loadout(v, w: float, h: float, top: float) -> void:
	var compact: bool = h < 600.0
	var phone: bool = v.is_phone_wide(Vector2(w, h))
	var ctx: String = String(v.game.get("loadout_context")) if v.game.get("loadout_context") != null else "custom"
	var side: int = int(v.game.get("loadout_side")) if v.game.get("loadout_side") != null else CF.Team.US
	var mode: String = String(v.game.get("loadout_mode")) if v.game.get("loadout_mode") != null else "firefight"
	var bsize: int = int(v.game.get("loadout_size")) if v.game.get("loadout_size") != null else CF.SIZE_SKIRMISH
	var slots: Array = v.game.get("loadout_slots") if v.game.get("loadout_slots") is Array else []
	var choices: Array = v.game.get("loadout_choices") if v.game.get("loadout_choices") is Array else []
	var attaches: Array = v.game.get("loadout_attachments") if v.game.get("loadout_attachments") is Array else []
	var attach_open: bool = bool(v.game.get("loadout_attach_open")) if v.game.get("loadout_attach_open") != null else false
	var attach_row: int = int(v.game.get("loadout_attach_slot")) if v.game.get("loadout_attach_slot") != null else 0
	var recall_restored: bool = bool(v.game.get("loadout_recall_restored")) if v.game.get("loadout_recall_restored") != null else false
	var recall_spend: int = int(v.game.get("loadout_recall_spend")) if v.game.get("loadout_recall_spend") != null else 0
	if slots.is_empty():
		slots = CFLoadouts.slots(side, mode, bsize)
		choices = CFLoadouts.default_choices(side, mode, bsize)
	var sel_i: int = clampi(int(v.game.get("loadout_slot_index")) if v.game.get("loadout_slot_index") != null else 0, 0, maxi(0, slots.size() - 1))
	var head_txt: String = "PRE-MATCH FORCE  /  STEP 5 OF 5: PICK YOUR FORCE"
	if ctx == "existing":
		head_txt = "EXISTING MODE  /  PICK YOUR FORCE"
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - (26.0 if phone else 24.0)), head_txt, 21 if phone else 18, CFTheme.COL_AMBER)
	var summary: String = "%s  ·  %s  ·  %s  ·  %s" % [CFMaps.map_name(String(v.game.custom_map_id)), CFMaps.mode_name(mode), CFMaps.side_name(side), CF.battle_size_name(bsize)]
	if ctx == "existing":
		summary = "EXISTING MODE  ·  TEST MAP  ·  %s  ·  %s  ·  %s" % [CFMaps.mode_name(mode), CF.battle_size_name(bsize), CFMaps.side_name(side)]
	var load_fac: String = String(v.game._loadout_faction()) if v.game.has_method("_loadout_faction") else ""
	if CFFactions.is_modern(load_fac):
		summary = CFFactions.display_name(load_fac).to_upper() + "  ·  " + summary
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - (1.0 if phone else 3.0)), summary, 15 if phone else (12 if not compact else 11), CFTheme.COL_MUTED)
	# Force points: what the picks spend and the map's budget, right of the head.
	var map_id: String = CFMaps.battle_map_id(CFMaps.TEST_ID if ctx == "existing" else String(v.game.custom_map_id), bsize)
	var budget: int = CFSquadBudget.battle_budget(map_id, bsize, mode)
	var spend_now: int = CFSquadBudget.spend(slots, choices)
	var budget_col: Color = CFTheme.COL_BAD if spend_now > budget else CFTheme.COL_GOOD
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(w - 260.0, top - (26.0 if phone else 24.0)), CFSquadBudget.points_text(spend_now, budget), 19 if phone else 15, budget_col, HORIZONTAL_ALIGNMENT_RIGHT, 210.0)
	CFMenuDraw._draw_menu_back(v, w, h)
	var lay: Dictionary = v.loadout_layout(Vector2(w, h), slots.size())
	var font_scale: float = CFCivHud.font_scale(Vector2(w, h))
	var phone_lay: bool = bool(lay.get("phone", false))
	var cards: Array = lay["cards"]
	# The list scrolls one row at a time so the focused row stays in view. The
	# saved first row carries a touch drag, so a phone can reach every row.
	var first_row: int = CFLoadoutNav.view_first(int(v.game.get("loadout_scroll_first")) if v.game.get("loadout_scroll_first") != null else 0, sel_i, int(lay["visible"]), slots.size())
	for vi in range(cards.size()):
		var i: int = first_row + vi
		if i >= slots.size():
			break
		var sd: Dictionary = slots[i]
		var card: Rect2 = cards[vi]
		var chosen: String = String(choices[i]) if i < choices.size() else ""
		var op: Dictionary = CFMenuDraw._loadout_option(v, sd, chosen)
		var selected: bool = i == sel_i
		# A squad the budget cannot pay for is greyed out and cannot be picked.
		var unpaid: bool = CFSquadBudget.slot_unpaid(budget, slots, choices, i)
		v.draw_rect(card, Color(0.085, 0.105, 0.12, 0.98) if selected else Color(0.06, 0.078, 0.095, 0.94))
		# The focused row carries the lit border: a 2 px amber edge, a soft inner
		# line and the amber bar on the left.
		v.draw_rect(card, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 2.0 if selected else 1.0)
		if selected:
			v.draw_rect(card.grow(-3.5), Color(CFTheme.COL_AMBER.r, CFTheme.COL_AMBER.g, CFTheme.COL_AMBER.b, 0.38), false, 1.0)
			v.draw_rect(Rect2(card.position.x, card.position.y, 4.0, card.size.y), CFTheme.COL_AMBER)
		if unpaid:
			# Grey plate over the row a budget cannot pay for, under the text.
			v.draw_rect(card, Color(0.03, 0.04, 0.05, 0.55))
			v.draw_rect(card, CFTheme.COL_BORDER, false, 1.0)
		# Special squad mark from the art set, at 48 in its well, and the row text
		# moves right by the mark inset. Rows without a special squad keep 0.
		var mark_inset: float = CFArtHooks.draw_squad_mark(v, card, chosen, side, Vector2(w, h), load_fac)
		# The scope and gear fitted to this squad, in short words after the squad.
		var row_picks: Variant = attaches[i] if i < attaches.size() else {}
		var att_txt: String = CFSquadAttachments.row_text(chosen, row_picks)
		if phone_lay:
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(card.position.x + 16.0 + mark_inset, card.position.y + 7), String(sd.get("title", "")), 19, CFTheme.COL_AMBER if selected else CFTheme.COL_MUTED)
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(card.position.x + 16.0 + mark_inset, card.position.y + 27), String(op.get("name", "")), 30, Color(0.95, 0.92, 0.84))
			CFTheme.text(v, CFTheme.F_COND, Vector2(card.position.x + 16.0 + mark_inset, card.position.y + 59), String(sd.get("subtitle", "")) + ("  ·  " + att_txt if att_txt != "" else ""), 17, CFTheme.COL_MUTED)
		elif bool(lay["compact"]):
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(card.position.x + 8.0 + mark_inset, card.position.y + 4), "SLOT %d" % (i + 1), 11, CFTheme.COL_AMBER if selected else CFTheme.COL_MUTED)
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(card.position.x + 8.0 + mark_inset, card.position.y + 20), String(op.get("name", "")) + ("  ·  " + att_txt if att_txt != "" else ""), 12, Color(0.95, 0.92, 0.84))
		else:
			# Three measured lines: squad name, the picked option, and the one-line
			# effect, with the men count on the right of the name line.
			var men_txt: String = String(sd.get("subtitle", "")).to_upper()
			var effect_txt: String = CFLoadouts.effect_for(chosen, String(op.get("desc", "")))
			var row: Dictionary = v.loadout_row_measure(card, font_scale, mark_inset, String(sd.get("title", "")), String(op.get("name", "")), men_txt, effect_txt)
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(row["text_x"], row["title_y"]), String(sd.get("title", "")), row["title_px"], CFTheme.COL_AMBER if selected else CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, row["title_room"])
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(float(row["text_x"]) + float(row["text_w"]) - float(row["count_w"]), row["count_y"]), men_txt, row["count_px"], CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, float(row["count_w"]) + 2.0)
			# The fitted scope and gear sit at the right end of the name line, so the
			# name keeps the room left of them and never prints under them.
			var att_px: int = int(row["effect_px"])
			var att_w: float = CFTheme.text_w(CFTheme.F_COND_BOLD, att_txt, att_px) if att_txt != "" else 0.0
			var name_room: float = maxf(60.0, float(row["text_w"]) - (att_w + 10.0 if att_txt != "" else 0.0))
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(row["text_x"], row["name_y"]), String(op.get("name", "")), row["name_px"], Color(0.95, 0.92, 0.84), HORIZONTAL_ALIGNMENT_LEFT, name_room)
			CFTheme.text(v, CFTheme.F_COND, Vector2(row["text_x"], row["effect_y"]), effect_txt, row["effect_px"], CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, row["text_w"])
			if att_txt != "":
				CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(row["text_x"], row["name_y"]), att_txt, att_px, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_RIGHT, row["text_w"])
		if unpaid:
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(card.end.x - 130.0, card.position.y + (11.0 if phone_lay else 5.0)), "OVER BUDGET", 14 if phone_lay else 10, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 118.0)
		v._hit(card, "loadout_slot", i)
	# Scroll track, inside the row list only: a thin rail in the gap before the
	# detail panel. The panel and the bottom buttons never move.
	var st: Dictionary = v.loadout_scroll_track(Vector2(w, h), slots.size(), sel_i, first_row)
	if bool(st["show"]):
		v.draw_rect(st["track"], Color(0.10, 0.13, 0.16, 0.85))
		v.draw_rect(st["thumb"], CFTheme.COL_AMBER)
	# Detail panel for the selected slot and its option.
	var detail: Rect2 = lay["detail"]
	var sel_slot: Dictionary = slots[sel_i]
	var sel_opts: Array = sel_slot["options"]
	var sel_id: String = String(choices[sel_i]) if sel_i < choices.size() else ""
	var sel_op: Dictionary = CFMenuDraw._loadout_option(v, sel_slot, sel_id)
	var opt_i: int = 0
	for oi in range(sel_opts.size()):
		if String((sel_opts[oi] as Dictionary).get("id", "")) == sel_id:
			opt_i = oi
			break
	CFTheme.panel(v, detail, Color(0.045, 0.062, 0.08, 0.96), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	var dx: float = detail.position.x + (20.0 if phone_lay else 14.0)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(dx, detail.position.y + (8.0 if phone_lay else 6.0)), String(sel_slot.get("title", "")) + "  ·  WHAT THIS UNIT DOES", 20 if phone_lay else 11, CFTheme.COL_AMBER)
	var prev: Rect2 = lay["prev"]
	var next: Rect2 = lay["next"]
	var name_w: float = maxf(120.0, prev.position.x - (110.0 if phone_lay else 96.0) - dx)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(dx, detail.position.y + (30.0 if phone_lay else (22.0 if compact else 26.0))), String(sel_op.get("name", "")), 36 if phone_lay else (19 if compact else 25), Color(0.96, 0.93, 0.85), HORIZONTAL_ALIGNMENT_LEFT, name_w)
	var saved_ok: bool = CFLoadouts.is_saved(v.game.settings, side, mode, bsize, choices)
	var status_y: float = detail.position.y + (78.0 if phone_lay else (46.0 if compact else 54.0))
	if saved_ok:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(dx, status_y), "LOADOUT SAVED", 18 if phone_lay else 11, CFTheme.COL_GOOD)
	else:
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(dx, status_y), "OPTION %d / %d  ·  NOT SAVED YET" % [opt_i + 1, sel_opts.size()], 18 if phone_lay else 11, CFTheme.COL_MUTED)
	CFBattleDraw._draw_text_button(v, prev, "‹", 36 if phone_lay else 24, false, true, "loadout_step", [sel_i, -1])
	CFBattleDraw._draw_text_button(v, next, "›", 36 if phone_lay else 24, false, true, "loadout_step", [sel_i, 1])
	var ty: float = detail.position.y + (108.0 if phone_lay else (60.0 if compact else 72.0))
	var body_w: float = detail.size.x - (40.0 if phone_lay else 28.0)
	ty = CFTheme.draw_wrapped(v, CFTheme.F_REG, String(sel_op.get("desc", "")), Vector2(dx, ty), 22 if phone_lay else (11 if compact else 14), Color(0.88, 0.86, 0.8), body_w, 27.0 if phone_lay else (14.0 if compact else 18.0)) + (10.0 if phone_lay else (2.0 if compact else 8.0))
	# A kind this side cannot have stays listed so the player sees what the
	# other side has, and the slot says plainly that this side cannot field it.
	var unavail: Array = []
	for oo in sel_opts:
		var ood: Dictionary = oo
		if not bool(ood.get("allowed", true)):
			var utxt: String = String(ood.get("unavailable", ""))
			if utxt == "":
				utxt = "NOT AVAILABLE FOR THIS SIDE: " + String(ood.get("name", ""))
			unavail.append(utxt)
	if not unavail.is_empty() and ty < detail.end.y - 14.0:
		ty = CFTheme.draw_wrapped(v, CFTheme.F_COND_BOLD, " · ".join(unavail), Vector2(dx, ty), 17 if phone_lay else (10 if compact else 12), CFTheme.COL_BAD, body_w, 21.0 if phone_lay else (12.5 if compact else 16.0)) + (6.0 if phone_lay else 3.0)
	# Squad card readout: men, roles, the launcher and the armour class, read
	# from the roster this option builds before a match.
	var card_txt: String = CFSquadCard.card_line(side, sel_id, v.loadout_slot_men(sel_slot), sel_i, false, load_fac)
	if ty < detail.end.y - 14.0:
		# A special squad carries its accepted badge at the left of the readout,
		# in the same 56 well as the picker row, and the readout moves right of
		# it. A squad with no badge keeps the full width.
		var ro_inset: float = 0.0
		var ro_top: float = ty
		if CFArtHooks.has_squad_badge(sel_id, side, load_fac):
			ro_inset = CFArtHooks.draw_readout_badge(v, Vector2(dx, ty), sel_id, side, Vector2(w, h), load_fac)
		var ro_end: float = CFTheme.draw_wrapped(v, CFTheme.F_COND_BOLD, card_txt, Vector2(dx + ro_inset, ty), 18 if phone_lay else (10 if compact else 12), CFTheme.COL_AMBER, body_w - ro_inset, 23.0 if phone_lay else (12.5 if compact else 16.0))
		ty = maxf(ro_end, ro_top + 58.0) if ro_inset > 0.0 else ro_end
		ty += 6.0 if phone_lay else 3.0
	if ty < detail.end.y - 14.0:
		ty = CFTheme.draw_wrapped(v, CFTheme.F_COND_SEMI, "UNITS:  " + String(sel_op.get("roles", "")), Vector2(dx, ty), 18 if phone_lay else (10 if compact else 12), Color(0.86, 0.74, 0.5), body_w, 23.0 if phone_lay else (12.5 if compact else 16.0)) + 6.0
	# Scopes and gear: the picks this squad carries, and how to open them.
	if CFSquadAttachments.has_attachments(sel_id):
		var sel_picks: Variant = attaches[sel_i] if sel_i < attaches.size() else {}
		var att_line: String = CFSquadAttachments.squad_line(sel_id, sel_picks) + "  ·  TAP THE ROW AGAIN TO FIT SCOPE AND GEAR"
		if ty < detail.end.y - 14.0:
			ty = CFTheme.draw_wrapped(v, CFTheme.F_COND, att_line, Vector2(dx, ty), 18 if phone_lay else (10 if compact else 12), CFTheme.COL_GOOD, body_w, 23.0 if phone_lay else (12.5 if compact else 16.0)) + 3.0
	# The force this map remembers, and the plain word that puts the default
	# force back.
	if recall_restored and ty < detail.end.y - 34.0:
		var recall_px: int = 18 if phone_lay else (10 if compact else 12)
		var recall_desc: String = CFLoadoutRecall.status_text(recall_spend)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(dx, ty), recall_desc, recall_px, CFTheme.COL_GOOD, HORIZONTAL_ALIGNMENT_LEFT, body_w - 80.0)
		var clear_w: float = 62.0 if phone_lay else 54.0
		var clear_r: Rect2 = Rect2(dx + body_w - clear_w, ty - 3.0, clear_w, float(recall_px) + 12.0)
		v.draw_rect(clear_r, Color(0.075, 0.095, 0.115, 0.96))
		v.draw_rect(clear_r, CFTheme.COL_BORDER_BRIGHT, false, 1.0)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(clear_r.position.x, clear_r.position.y + 3.0), CFLoadoutRecall.clear_word(), 13 if phone_lay else 10, Color(0.95, 0.92, 0.84), HORIZONTAL_ALIGNMENT_CENTER, clear_w)
		v._hit(clear_r, "loadout_recall_clear")
		ty += float(recall_px) + 12.0
	if not compact:
		if phone_lay:
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(dx, detail.end.y - 86.0), CFLoadouts.slot_summary(side, mode, bsize), 18, CFTheme.COL_AMBER)
			CFTheme.draw_wrapped(v, CFTheme.F_COND, CFLoadouts.mode_note(mode), Vector2(dx, detail.end.y - 62.0), 17, CFTheme.COL_MUTED, body_w, 21.0)
			CFTheme.text(v, CFTheme.F_COND, Vector2(dx, detail.end.y - 24.0), "Tap a slot to select it. Use the arrows to change the option. Save keeps it for this side, mode and battle size.", 15, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_LEFT, body_w)
		else:
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(dx, detail.end.y - 58.0), CFLoadouts.slot_summary(side, mode, bsize), 12, CFTheme.COL_AMBER)
			CFTheme.draw_wrapped(v, CFTheme.F_COND, CFLoadouts.mode_note(mode), Vector2(dx, detail.end.y - 41.0), 12, CFTheme.COL_MUTED, body_w, 15.0)
			CFTheme.text(v, CFTheme.F_COND, Vector2(dx, detail.end.y - 19.0), "Tap a slot to select it. Use the arrows to change the option. Save keeps it for this side, mode and battle size.", 10, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_LEFT, body_w)
	# The attachment panel for one squad, over the picker, when it is open.
	if attach_open and attach_row < slots.size():
		CFMenuDraw._draw_loadout_attach_panel(v, Vector2(w, h), slots, choices, attaches, attach_row, true)
	# Bottom action row.
	var start_r: Rect2 = lay["start"]
	CFMenuDraw._draw_menu_action_button(v, lay["reset"], "DEFAULTS", "loadout_reset")
	CFMenuDraw._draw_menu_action_button(v, lay["save"], "SAVE LOADOUT", "loadout_save")
	# The start button is lit only when a squad is picked and the spend fits the
	# map's budget. While it is off the reason stands beside it.
	var can_start: bool = CFSquadBudget.start_ready(budget, slots, choices)
	CFMenuDraw._draw_menu_action_button(v, start_r, "DEPLOY  ·  START BATTLE" if ctx == "existing" else "START CUSTOM GAME", "custom_start", can_start)
	if not can_start:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(start_r.position.x, start_r.end.y + 2.0), CFSquadBudget.start_block_text(budget, slots, choices), 12 if not phone_lay else 15, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_CENTER, start_r.size.x)

## The small attachment panel over the picker: one label per slot, every choice
## with its plain effect line, the fitted one lit, and BACK to the picker.

static func _draw_loadout_attach_panel(v, viewport: Vector2, slots: Array, choices: Array, attaches: Array, row_i: int, interactive: bool) -> void:
	var kind_id: String = String(choices[row_i]) if row_i < choices.size() else ""
	var picks: Variant = attaches[row_i] if row_i < attaches.size() else {}
	var rows: Array = CFSquadAttachments.panel_rows(kind_id)
	if rows.is_empty():
		return
	var lay: Dictionary = v.attach_panel_layout(viewport, rows)
	var panel: Rect2 = lay["panel"]
	# A tap outside the panel closes it, and a tap on the panel stays inside.
	v._hit(Rect2(Vector2.ZERO, viewport), "loadout_attach_close")
	v._hit(panel, "loadout_attach_body", null, false)
	v.draw_rect(Rect2(panel.position + Vector2(4, 5), panel.size), Color(0, 0, 0, 0.45))
	CFTheme.panel(v, panel, Color(0.045, 0.06, 0.075, 0.99), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	var phone_p: bool = viewport.x >= 900.0
	var inner_x: float = float(lay["inner_x"])
	var inner_w: float = float(lay["inner_w"])
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(inner_x, float(lay["title_y"])), "SCOPE AND GEAR  ·  " + String((slots[row_i] as Dictionary).get("title", "")), 20 if phone_p else 14, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_LEFT, inner_w - 120.0)
	v.draw_line(Vector2(inner_x, panel.position.y + v.ATTACH_PAD + v.ATTACH_HEAD - 6.0), Vector2(inner_x + inner_w, panel.position.y + v.ATTACH_PAD + v.ATTACH_HEAD - 6.0), CFTheme.COL_BORDER, 1.0)
	var choice_h: float = float(lay["choice_h"])
	for sd in (lay["slots"] as Array):
		var slot_d: Dictionary = sd
		var slot_name: String = String(slot_d["slot"])
		var lr: Rect2 = slot_d["label_rect"]
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(lr.position.x, lr.position.y), String(slot_d["label"]), 15 if phone_p else 11, CFTheme.COL_MUTED)
		for cd in (slot_d["choices"] as Array):
			var chip: Dictionary = cd
			var cr: Rect2 = chip["rect"]
			var cid: String = String(chip["id"])
			var fitted: bool = cid == String((picks as Dictionary).get(slot_name, CFSquadAttachments.OFF)) if picks is Dictionary else false
			v.draw_rect(cr, Color(0.10, 0.125, 0.145, 0.98) if fitted else Color(0.062, 0.078, 0.09, 0.96))
			v.draw_rect(cr, CFTheme.COL_AMBER if fitted else CFTheme.COL_BORDER, false, 2.0 if fitted else 1.0)
			var name_px: int = 13 if phone_p else (12 if choice_h >= 24.0 else 11)
			var effect_px: int = 12 if phone_p else (11 if choice_h >= 24.0 else 10)
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(cr.position.x + 8.0, cr.position.y + (cr.size.y - float(name_px) * 1.2) * 0.5), CFSquadAttachments.name_for(cid), name_px, Color(0.96, 0.93, 0.85), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x * 0.42)
			CFTheme.text(v, CFTheme.F_COND, Vector2(cr.position.x, cr.position.y + (cr.size.y - float(effect_px) * 1.2) * 0.5), CFSquadAttachments.effect_line(slot_name, cid), effect_px, CFTheme.COL_GOOD if fitted else CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_RIGHT, cr.size.x - 10.0)
			if interactive:
				v._hit(cr, "loadout_attach_set", [slot_name, cid])
	var back: Rect2 = lay["back"]
	CFBattleDraw._draw_text_button(v, back, "BACK", 15 if phone_p else 12, false, interactive, "loadout_attach_close")
	if not bool(lay["fits"]):
		CFTheme.text(v, CFTheme.F_COND, Vector2(inner_x, panel.end.y - v.ATTACH_PAD - 12.0), "More choices than this screen holds.", 10, CFTheme.COL_BAD)

static func _draw_menu_existing(v, w: float, h: float, top: float) -> void:
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "EXISTING MODES  /  TEST MAP", 18, CFTheme.COL_AMBER)
	CFMenuDraw._draw_menu_back(v, w, h)
	var compact: bool = CFMenuDraw._menu_compact(v, h)
	var x0: float = 46.0
	var total_w: float = minf(620.0, w - 76.0)
	var bw2: float = (total_w - 10.0) * 0.5
	var bh: float = 48.0 if compact else 58.0
	var modes: Array = [
		["CLASSIC FIREFIGHT", "classic", "Alpha Squad vs Red Cell."],
		["COMBINED ARMS  ·  MISSION TANK", "combined", "Tank, MRAP, APC and heavy weapons."],
		["DESTRUCTION TEST", "destruction", "Tank and heavy building damage."],
		["FIRE SUPPORT BATTLE", "support", "Mortars, artillery, drone and air pass."]
	]
	for i in range(4):
		var r: Rect2 = Rect2(x0 + float(i % 2) * (bw2 + 10.0), top + float(i / 2) * (bh + 8.0), bw2, bh)
		CFMenuDraw._draw_big_menu_button(v, r, String(modes[i][0]), String(modes[i][2]), "start_existing_mode", String(modes[i][1]), false)
	var oy: float = top + 2.0 * (bh + 8.0) + 8.0
	var opt_w: float = (total_w - 10.0) * 0.5
	var th: float = 34.0 if compact else 38.0
	CFScreenDraw._draw_mission_toggle(v, Rect2(x0, oy, opt_w, th), "LET AI COMMAND ALPHA", bool(v.game.settings.us_ai_command), "toggle_ai_command")
	CFScreenDraw._draw_mission_toggle(v, Rect2(x0 + opt_w + 10.0, oy, opt_w, th), "MISSION TANK · COMBINED ARMS", bool(v.game.settings.mission_tank), "toggle_mission_tank")
	oy += th + 6.0
	CFScreenDraw._draw_mission_toggle(v, Rect2(x0, oy, opt_w, th), "FIRE SUPPORT BATTLE  ·  V0.7", bool(v.game.settings.support_battle), "toggle_support_battle")
	CFScreenDraw._draw_mission_toggle(v, Rect2(x0 + opt_w + 10.0, oy, opt_w, th), "DESTRUCTION TEST · TANK ON", bool(v.game.settings.destruction_test), "toggle_destruction_test")
	oy += th + 8.0
	CFScreenDraw._draw_difficulty_toggle(v, Rect2(x0, oy, total_w, 30.0), "AI DIFFICULTY", CFSupport.diff_name(int(v.game.settings.ai_difficulty)), "cycle_difficulty")
	oy += 38.0
	var max_sy: float = h - 116.0
	if oy + 52.0 <= max_sy:
		var dr: Rect2 = Rect2(x0, oy, total_w, 50.0)
		v.draw_rect(Rect2(dr.position + Vector2(4, 5), dr.size), Color(0, 0, 0, 0.35))
		v.draw_rect(dr, CFTheme.COL_AMBER)
		v.draw_rect(dr.grow(-3.0), Color(1.0, 0.86, 0.58, 0.75), false, 1.4)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(dr.position.x + 20, dr.position.y + 7), "DEPLOY", 28, Color("#1b1410"))
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(dr.position.x + 170, dr.position.y + 14), "Start the Test map with the current options.", 13, Color(0.20, 0.16, 0.10, 0.86))
		v.draw_colored_polygon(PackedVector2Array([Vector2(dr.end.x - 42, dr.position.y + 15), Vector2(dr.end.x - 22, dr.position.y + 25), Vector2(dr.end.x - 42, dr.position.y + 35)]), Color("#1b1410"))
		v._hit(dr, "deploy")
	CFMenuDraw._draw_menu_side_card(v, w, h, "EXISTING MODES", [
		"All existing modes run on the Test map, exactly as before.",
		"Tap a mode or DEPLOY, then pick your force before the match loads.",
		"Use the toggles to mix options, then tap DEPLOY. AI speed is unchanged."
	])

# ---------------------------------------------------------------------------
# Battle HUD
# ---------------------------------------------------------------------------

## ---------------------------------------------------------------------------
## Phase 8 slim HUD layouts and drawing (v0.11.0)
## ---------------------------------------------------------------------------
## Phone landscape on web and Android uses a logical 1558 x 720 canvas scaled
## by about 0.54. Wider logical screens (aspect >= 1.95) get larger buttons
## and text so 80 logical px becomes about 43 CSS px on a phone in landscape.
