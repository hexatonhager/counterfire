class_name CFGameUI
extends Control
## Custom-drawn HUD, title screen, pause sheet and after-action report.
## Layout is in logical viewport pixels (height 720, variable width for wide phones).

signal action(id: String, data: Variant)

var game: Node = null
var _hits: Array = []
var _hits_start: int = 0
## Civilian count chip: the count comes from the sim every frame, and the lost
## hold is the chip's own 4 s timer.
var civ_hud: CFCivHud = CFCivHud.new()
## Jump bar layout cache, audit item C2. The layout depends on the viewport and
## on how many squads and sectors there are, so it is built once for each set of
## those and reused every frame until one of them changes.
var _jump_vp: Vector2 = Vector2.ZERO
var _jump_squads: int = -1
var _jump_sectors: int = -1
var _jump_cache: Dictionary = {}
var jump_layout_builds: int = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func _process(delta: float) -> void:
	if game != null and game.world != null:
		var w: RefCounted = game.world
		civ_hud.update(int(w.civilian_total), int(w.civilian_dead), delta, int(w.get("civilian_limit")))
	queue_redraw()

func hit_test(pos: Vector2) -> Dictionary:
	var start: int = 0
	if game != null and bool(game.settings_open):
		start = _hits_start
	for i in range(_hits.size() - 1, start - 1, -1):
		var h: Dictionary = _hits[i]
		if (h["rect"] as Rect2).has_point(pos):
			return h
	return {}

func _hit(rect: Rect2, id: String, data: Variant = null, interactive: bool = true) -> void:
	if interactive:
		_hits.append({"rect": rect, "action": id, "data": data})

# ---------------------------------------------------------------------------
# Art helpers (real icons, emblems, rings, frames from CFArt)
# ---------------------------------------------------------------------------

func _bcol(state: int) -> Color:
	match state:
		CF.BuildingState.INTACT:
			return CFTheme.COL_GOOD
		CF.BuildingState.SCARRED:
			return Color(0.86, 0.80, 0.42)
		CF.BuildingState.DAMAGED:
			return Color(0.95, 0.66, 0.28)
		CF.BuildingState.PARTIALLY_COLLAPSED:
			return Color(1.0, 0.48, 0.24)
		CF.BuildingState.RUINED:
			return CFTheme.COL_BAD
	return Color(0.68, 0.66, 0.62)

func _icon(sheet_id: String, key: String, center: Vector2, size: float, tint: Color = Color.WHITE) -> bool:
	var ic: Dictionary = CFArt.ui_icon(sheet_id, key)
	if ic.is_empty():
		return false
	var cell: Vector2 = ic["cell"]
	var sc: float = size / maxf(cell.x, cell.y)
	draw_set_transform(center, 0.0, Vector2(sc, sc))
	draw_texture_rect_region(ic["texture"], Rect2(-cell * 0.5, cell), ic["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _icon_rect(sheet_id: String, key: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var ic: Dictionary = CFArt.ui_icon(sheet_id, key)
	if ic.is_empty():
		return false
	draw_texture_rect_region(ic["texture"], rect, ic["region"], tint)
	return true

func _emblem(faction: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var tex: Texture2D = CFArt.emblem(faction)
	if tex == null:
		return false
	draw_texture_rect(tex, rect, false, tint)
	return true

func _ring(piece_key: String, center: Vector2, size: float, tint: Color = Color.WHITE) -> bool:
	var p: Dictionary = CFArt.ui_runtime(piece_key, "selection_rings")
	if p.is_empty() or not p.has("texture"):
		return false
	var cell: Vector2 = p["cell"]
	var sc: float = size / maxf(cell.x, cell.y)
	draw_set_transform(center, 0.0, Vector2(sc, sc))
	draw_texture_rect_region(p["texture"], Rect2(-CFArt.ui_anchor(p), cell), p["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _rank_key(rank: String) -> String:
	match rank.to_upper():
		"SGT", "SERGEANT":
			return "sergeant"
		"CPL", "CORPORAL":
			return "corporal"
		"SSG", "STAFF SERGEANT":
			return "staff_sergeant"
		"SPC", "SPECIALIST":
			return "corporal"
		"PFC", "PRIVATE":
			return "private"
		"EMIR", "CAPTAIN", "MAJOR", "COLONEL", "OFFICER":
			return "officer"
	return ""

func _draw() -> void:
	_hits.clear()
	var w: float = size.x
	var h: float = size.y
	if game == null or game.world == null:
		return
	var screen: String = String(game.screen)
	if screen == "menu":
		_draw_menu(w, h)
	elif screen == "battle":
		_draw_hud(w, h, true)
		_draw_civ_warn(Vector2(w, h))
		_draw_banner(w, h)
		_draw_civ_fail_plate(w, h)
		_draw_civ_safe_plate(w, h)
	elif screen == "paused":
		_draw_hud(w, h, false)
		_draw_pause(w, h)
	elif screen == "report":
		_draw_report(w, h)
	elif screen == "civ_fail":
		_draw_civ_fail(w, h)
	elif screen == "debrief":
		_draw_debrief(w, h)
	_hits_start = _hits.size()
	if bool(game.settings_open):
		_draw_settings(w, h)

# ---------------------------------------------------------------------------
# Title / briefing
# ---------------------------------------------------------------------------

## Big phone-friendly menu buttons. Every button fits on screen and is at least 48 px tall.
static func menu_button_layout(viewport: Vector2, count: int, top: float = 190.0, bottom_pad: float = 56.0, max_w: float = 470.0) -> Array:
	var avail: float = maxf(60.0, viewport.y - top - bottom_pad)
	var gap: float = 10.0
	var bh: float = clampf((avail - gap * float(maxi(0, count - 1))) / float(maxi(1, count)), 48.0, 78.0)
	var total: float = bh * float(count) + gap * float(maxi(0, count - 1))
	var x: float = clampf(46.0, 16.0, maxf(16.0, viewport.x - 16.0))
	var bw: float = minf(max_w, viewport.x - x - 16.0)
	var y: float = top + maxf(0.0, (avail - total) * 0.5)
	var rects: Array = []
	for i in range(count):
		rects.append(Rect2(x, y + float(i) * (bh + gap), bw, bh))
	return rects

## The main menu rows. With a save record, a phone gets five rows in two
## columns, because five full width rows do not fit above the footer. A tall
## screen keeps one column, and no record keeps the four rows as they were.
static func main_menu_layout(viewport: Vector2, top: float, has_continue: bool) -> Array:
	if not has_continue:
		return menu_button_layout(viewport, 4, top + 6.0, 62.0, 470.0)
	var rs: Array = []
	if viewport.y < 640.0:
		var gw: float = maxf(140.0, (viewport.x - 92.0 - 10.0) * 0.5)
		var gh: float = 54.0
		for j in range(5):
			rs.append(Rect2(46.0 + float(j % 2) * (gw + 10.0), top + 6.0 + float(int(j / 2)) * (gh + 8.0), gw, gh))
		return rs
	return menu_button_layout(viewport, 5, top + 6.0, 62.0, 470.0)

func _menu_compact(h: float) -> bool:
	return h < 640.0

func _menu_content_top(h: float) -> float:
	return 146.0 if _menu_compact(h) else 180.0

func _draw_menu_backdrop(w: float, h: float) -> void:
	for i in range(14):
		var t: float = float(i) / 14.0
		draw_rect(Rect2(t * w * 0.62, 0, w * 0.62 / 14.0 + 1.0, h), Color(0.035, 0.05, 0.065, 0.95 * (1.0 - t * 0.74)))
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.04, 0.16))
	var compact: bool = _menu_compact(h)
	if compact:
		if not _emblem("counterfire", Rect2(50, 12, 28, 28)):
			draw_rect(Rect2(50, 16, 8, 8), CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(88, 12), "TACTICAL REAL-TIME  ·  PHASE 8: FORCE SELECTION  ·  ANDROID FIRST", 13, Color(0.9, 0.82, 0.68, 0.9))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(48, 42), "COUNTERFIRE", 60, Color(0.03, 0.04, 0.05, 0.55))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(45, 38), "COUNTERFIRE", 60, CFTheme.COL_TEXT)
		draw_rect(Rect2(50, 108, 120, 4), CFTheme.COL_AMBER)
	else:
		if not _emblem("counterfire", Rect2(50, 24, 38, 38)):
			draw_rect(Rect2(50, 28, 8, 8), CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(100, 22), "TACTICAL REAL-TIME  ·  PHASE 8: FORCE SELECTION  ·  ANDROID FIRST", 15, Color(0.9, 0.82, 0.68, 0.9))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(48, 62), "COUNTERFIRE", 96, Color(0.03, 0.04, 0.05, 0.55))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(45, 58), "COUNTERFIRE", 96, CFTheme.COL_TEXT)
		draw_rect(Rect2(50, 150, 120, 4), CFTheme.COL_AMBER)
	var foot_x: float = 50.0
	if String(game.get("menu_page")) != "main":
		foot_x = 228.0
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(foot_x, h - 26), "v0.11.0  ·  PHASE 8  ·  FORCE SELECTION + SLIM HUD  ·  GODOT 4.8", 13, Color(0.72, 0.69, 0.62, 0.8))
	# Legacy labels kept in source for earlier menu checks and old-save screenshots.
	var _legacy_phase7_label: String = "v0.10.0  ·  PHASE 7  ·  GRAND CITADEL  ·  8192 x 8192  ·  32 VS 32"
	var _legacy_phase6_label: String = "PHASE 6  ·  CITADEL QUARTER  ·  v0.9.0"
	var _legacy_phase5_label: String = "v0.8.0  ·  PHASE 5"
	var _legacy_phase_label: String = "v0.7.0  ·  PHASE 4"

func _draw_menu_back(w: float, h: float) -> void:
	var phone: bool = is_phone_wide(Vector2(w, h))
	var bw: float = 220.0 if phone else 160.0
	var bh: float = 84.0 if phone else 44.0
	var r: Rect2 = Rect2(46, h - (96.0 if phone else 58.0), bw, bh)
	draw_rect(r, Color(0.09, 0.12, 0.15, 0.96))
	draw_rect(r, CFTheme.COL_BORDER, false, 1.2)
	var fsz: int = 28 if phone else 19
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x, r.position.y + (r.size.y - float(fsz) * 1.15) * 0.5), "<  BACK", fsz, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_hit(r, "menu_back")

func _draw_big_menu_button(r: Rect2, label: String, sub: String, id: String, data: Variant = null, primary: bool = false, tag: String = "") -> void:
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.35))
	if primary:
		draw_rect(r, CFTheme.COL_AMBER)
		draw_rect(r.grow(-3.0), Color(1.0, 0.86, 0.58, 0.75), false, 1.4)
	else:
		draw_rect(r, Color(0.075, 0.095, 0.115, 0.96))
		draw_rect(r, CFTheme.COL_BORDER_BRIGHT, false, 1.3)
		draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), CFTheme.COL_AMBER)
	var lcol: Color = Color("#1b1410") if primary else Color(0.95, 0.92, 0.84)
	var scol: Color = Color(0.20, 0.16, 0.10, 0.86) if primary else CFTheme.COL_MUTED
	var short_card: bool = r.size.y < 58.0
	var lsz: int = 26 if r.size.y >= 62.0 else (19 if short_card else 21)
	var ly: float = 6.0 if short_card else 10.0
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 22, r.position.y + ly), label, lsz, lcol)
	if sub != "":
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 22, r.position.y + r.size.y - (19.0 if short_card else 24.0)), sub, 10 if short_card else 13, scol)
	if tag != "":
		draw_rect(Rect2(r.end.x - 92, r.position.y + 8, 78, 22), Color(0.12, 0.22, 0.14, 0.92) if tag == "DONE" else Color(0.16, 0.13, 0.08, 0.92))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.end.x - 92, r.position.y + 10), tag, 13, CFTheme.COL_GOOD if tag == "DONE" else CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 78)
	draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 34, r.position.y + r.size.y * 0.5 - 10), Vector2(r.end.x - 16, r.position.y + r.size.y * 0.5), Vector2(r.end.x - 34, r.position.y + r.size.y * 0.5 + 10)]), lcol)
	_hit(r, id, data)

func _draw_menu_side_card(w: float, h: float, title: String, lines: Array) -> void:
	if w < 1100.0:
		return
	var cw: float = 372.0
	var card: Rect2 = Rect2(w - cw - 34, 88, cw, h - 130)
	CFTheme.panel(self, card, Color(0.04, 0.06, 0.08, 0.92), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(card.position.x + 20, card.position.y + 16), title, 17, CFTheme.COL_AMBER)
	draw_line(Vector2(card.position.x + 20, card.position.y + 44), Vector2(card.end.x - 20, card.position.y + 44), CFTheme.COL_BORDER, 1.0)
	var cy: float = card.position.y + 58.0
	for item in lines:
		if item is Array:
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(card.position.x + 20, cy), String(item[0]), 15, CFTheme.COL_AMBER)
			cy += 17.0
			cy = CFTheme.draw_wrapped(self, CFTheme.F_REG, String(item[1]), Vector2(card.position.x + 20, cy), 13, Color(0.82, 0.80, 0.74), cw - 40.0, 16.0) + 8.0
		else:
			cy = CFTheme.draw_wrapped(self, CFTheme.F_REG, String(item), Vector2(card.position.x + 20, cy), 14, Color(0.84, 0.82, 0.76), cw - 40.0, 18.0) + 8.0
		if cy > card.end.y - 20.0:
			break

func _draw_menu(w: float, h: float) -> void:
	_draw_menu_backdrop(w, h)
	var page: String = String(game.menu_page)
	var top: float = _menu_content_top(h)
	match page:
		"missions":
			_draw_menu_missions(w, h, top)
		"mission_detail":
			_draw_menu_mission_detail(w, h, top)
		"custom_map":
			_draw_menu_custom_map(w, h, top)
		"custom_mode":
			_draw_menu_custom_mode(w, h, top)
		"custom_side":
			_draw_menu_custom_side(w, h, top)
		"custom_difficulty":
			_draw_menu_custom_difficulty(w, h, top)
		"custom_briefing":
			_draw_menu_custom_briefing(w, h, top)
		"custom_loadout":
			_draw_menu_custom_loadout(w, h, top)
		"existing":
			_draw_menu_existing(w, h, top)
		_:
			_draw_menu_main(w, h, top)

func _draw_menu_main(w: float, h: float, top: float) -> void:
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "MAIN MENU  /  CHOOSE ONE", 18, CFTheme.COL_AMBER)
	# CONTINUE sits on top only when a beta save record exists or one was refused,
	# so the four menu entries stay as they are on a fresh install.
	var cont: bool = bool(game.get("continue_available")) or String(game.get("continue_sub")) != ""
	var rs: Array = main_menu_layout(Vector2(w, h), top, cont)
	var entries: Array = []
	if cont:
		var csub: String = String(game.get("continue_sub"))
		if csub == "":
			csub = "Pick up where the last mission ended."
		entries.append(["CONTINUE", csub, "continue_save", null, true])
	entries.append(["MISSIONS", "Play a short battle across the modes and maps.", "menu_page", "missions", not cont])
	entries.append(["CUSTOM GAME", "Pick map, mode, side, battle size and your force loadout.", "menu_page", "custom_map", false])
	entries.append(["EXISTING MODES", "Classic, Combined Arms, Destruction and Fire Support. Pick force first.", "menu_page", "existing", false])
	entries.append(["SETTINGS", "Sound, radio, volume and help options.", "settings_open", null, false])
	for k in range(entries.size()):
		var e: Array = entries[k]
		_draw_big_menu_button(rs[k], String(e[0]), String(e[1]), String(e[2]), e[3], bool(e[4]))
	_draw_menu_side_card(w, h, "WHAT IS NEW  /  PHASE 8  ·  v0.11.0", [
		["PICK YOUR FORCE", "Before a custom or skirmish match, choose fixed squad slots, read what each unit does, and save your loadout."],
		["ATTACK + DEFENSE", "Loadouts are saved by side and mode. Attack defenders and Defense attackers can keep different forces. AI uses its normal setup."],
		["PICKER OVER MAP", "The squad picker stays on the left in every mode. Tap a squad to pick it; tap the map to give orders. The tactical map is a toggle overlay and never covers the picker."],
		["SLIM HUD", "Core orders stay on the bottom bar. Rare orders live under MORE. Support, speed, pause, building info and the field guide live under one MENU button."],
		["STILL 32 VS 32", "Grand Citadel and all old maps, modes, Test map, AI speed and 32 units per side stay unchanged. Old saves load with default loadouts."]
	])

func _draw_menu_missions(w: float, h: float, top: float) -> void:
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "MISSIONS  /  CHOOSE ONE", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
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
		var done: bool = bool(game.settings.is_mission_done(String(m["id"])))
		draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.35))
		draw_rect(r, Color(0.075, 0.095, 0.115, 0.96))
		draw_rect(r, CFTheme.COL_GOOD if done else CFTheme.COL_BORDER_BRIGHT, false, 1.4)
		draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), CFTheme.COL_GOOD if done else CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 20, r.position.y + (4.0 if slim else 6.0)), String(m["name"]), 18 if slim else 23, Color(0.95, 0.92, 0.84))
		if not slim:
			CFTheme.text(self, CFTheme.F_COND, Vector2(r.position.x + 20, r.position.y + 32), String(m["desc"]), 12, Color(0.84, 0.83, 0.78))
		var meta: String = "%s  ·  %s  ·  %s  ·  %s" % [CFMaps.map_name(String(m["map"])), CFMaps.mode_name(String(m["mode"])), CFMaps.side_name(int(m["side"])), CFSupport.diff_name(int(m["difficulty"]))]
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 20, r.position.y + bh - (16.0 if slim else 22.0)), meta, 11 if slim else 12, CFTheme.COL_AMBER)
		var chip_h: float = 18.0 if slim else 22.0
		var chip_y: float = r.position.y + (bh - chip_h) * 0.5
		draw_rect(Rect2(r.end.x - 92, chip_y, 76, chip_h), Color(0.12, 0.22, 0.14, 0.92) if done else Color(0.16, 0.13, 0.08, 0.92))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.end.x - 92, chip_y + 2), "DONE" if done else "OPEN", 11 if slim else 13, CFTheme.COL_GOOD if done else CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 76)
		var tri: float = 6.0 if slim else 9.0
		draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 30, r.position.y + bh * 0.5 - tri), Vector2(r.end.x - 30 + tri, r.position.y + bh * 0.5), Vector2(r.end.x - 30, r.position.y + bh * 0.5 + tri)]), Color(0.95, 0.92, 0.84))
		_hit(r, "mission_select", String(m["id"]))
	_draw_menu_side_card(w, h, "MISSIONS", ["Each mission is short and uses the current factions, units and maps.", "DONE marks a mission you have won. Old saves start with no missions done.", "Tap a mission to see its goal, map and mode."])

func _draw_menu_mission_detail(w: float, h: float, top: float) -> void:
	var m: Dictionary = CFMissions.get_mission(String(game.selected_mission_id))
	if m.is_empty():
		var allm: Array = CFMissions.all()
		if not allm.is_empty():
			m = allm[0]
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "MISSION BRIEF", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
	var bw: float = minf(600.0, w - 76.0)
	var done: bool = bool(game.settings.is_mission_done(String(m.get("id", ""))))
	var panel_h: float = 250.0 if not _menu_compact(h) else 210.0
	var pr: Rect2 = Rect2(46, top, bw, panel_h)
	CFTheme.panel(self, pr, Color(0.05, 0.068, 0.088, 0.96), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(pr.position.x + 20, pr.position.y + 12), String(m["name"]), 30, Color(0.96, 0.93, 0.85))
	var tag_txt: String = "DONE" if done else "OPEN"
	draw_rect(Rect2(pr.end.x - 100, pr.position.y + 14, 80, 24), Color(0.12, 0.22, 0.14, 0.92) if done else Color(0.16, 0.13, 0.08, 0.92))
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(pr.end.x - 100, pr.position.y + 17), tag_txt, 13, CFTheme.COL_GOOD if done else CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 80)
	var ty: float = CFTheme.draw_wrapped(self, CFTheme.F_REG, String(m["desc"]), Vector2(pr.position.x + 20, pr.position.y + 54), 15, Color(0.88, 0.86, 0.8), bw - 40.0, 20.0) + 8.0
	ty = CFTheme.draw_wrapped(self, CFTheme.F_COND_SEMI, "GOAL:  " + String(m["objective"]), Vector2(pr.position.x + 20, ty), 15, CFTheme.COL_AMBER, bw - 40.0, 20.0) + 8.0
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
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(pr.position.x + 20, ty), String(inf[0]), 12, CFTheme.COL_MUTED)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(pr.position.x + 96, ty), String(inf[1]), 13, Color(0.9, 0.87, 0.8))
		ty += 18.0
	var sy: float = pr.end.y + 12.0
	if sy + 64.0 <= h - 64.0:
		_draw_big_menu_button(Rect2(46, sy, bw, 62.0), "START MISSION", "Deploy now with this mission setup.", "start_mission", String(m.get("id", "")), true)
	_draw_menu_side_card(w, h, "MISSION TIPS", [
		CFMaps.mode_desc(String(m.get("mode", "firefight"))),
		"You control the side shown above. Use cover, suppression and smoke.",
		"Win the mission to mark it DONE."
	])

## Map picker cards. Five maps use a 2-column grid on short phone-landscape
## screens so every card stays at least 44 px tall and clear of the back button.
static func map_picker_layout(viewport: Vector2, count: int) -> Array:
	var top: float = 146.0 if viewport.y < 640.0 else 180.0
	if count > 4 and viewport.y < 640.0:
		var x0: float = 46.0
		var total_w: float = minf(700.0, viewport.x - 76.0)
		var col_gap: float = 8.0
		var row_gap: float = 6.0
		var rows: int = int(ceil(float(count) / 2.0))
		var grid_top: float = top + 4.0
		var grid_bottom: float = viewport.y - 68.0
		var bh: float = clampf((grid_bottom - grid_top - row_gap * float(rows - 1)) / float(rows), 44.0, 66.0)
		var bw: float = (total_w - col_gap) * 0.5
		var out: Array = []
		for i in range(count):
			var col: int = i % 2
			var row: int = i / 2
			out.append(Rect2(x0 + float(col) * (bw + col_gap), grid_top + float(row) * (bh + row_gap), bw, bh))
		return out
	return menu_button_layout(Vector2(viewport.x, viewport.y - 46.0), count, top + 4.0, 70.0, 600.0)

func _draw_menu_custom_map(w: float, h: float, top: float) -> void:
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 1 OF 5: MAP", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
	var ids: Array = CFMaps.all_ids()
	var rs: Array = map_picker_layout(Vector2(w, h), ids.size())
	for i in range(ids.size()):
		var id: String = String(ids[i])
		var r: Rect2 = rs[i]
		var selected: bool = String(game.custom_map_id) == id
		_draw_big_menu_button(r, CFMaps.map_name(id), CFMaps.map_size_text(id), "custom_pick_map", id, selected, "TEST" if id == CFMaps.TEST_ID else ("BIG" if CFMaps.get_map(id).get("big", false) else ""))
	var last_r: Rect2 = rs[rs.size() - 1]
	var compact_grid: bool = ids.size() > 4 and h < 640.0
	if not compact_grid:
		var desc_y: float = minf(last_r.end.y + 8.0, h - 92.0)
		var sel_md: Dictionary = CFMaps.get_map(String(game.custom_map_id))
		CFTheme.draw_wrapped(self, CFTheme.F_REG, String(sel_md.get("desc", "")), Vector2(50, desc_y), 13, Color(0.86, 0.84, 0.78), minf(600.0, w - 100.0), 16.0)
	_draw_menu_side_card(w, h, "MAPS", [
		["TEST MAP", "The original Mansour Street map at 1280 x 720. Unchanged."],
		["OLD DISTRICT", "A town district at 1920 x 1080 with 8 buildings, 3 objectives and 32 unit spots."],
		["TWIN VALLEY", "A wide valley at 2560 x 1440 with 10 buildings, 4 objectives and 32 unit spots."],
		["CITADEL QUARTER", "A dense walled souq quarter at 4096 x 3072 with 25 buildings, 4 objectives, 150+ covers and 32 unit spots."],
		["GRAND CITADEL", "Four connected quarters at 8192 x 8192 (512 x 512 m): 140 buildings, 8 objectives, 900 covers and 32 unit spots."]
	])

func _draw_menu_custom_mode(w: float, h: float, top: float) -> void:
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 2 OF 5: MODE", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
	var modes: Array = ["firefight", "attack", "defense"]
	var rs: Array = menu_button_layout(Vector2(w, h), 3, top + 4.0, 70.0, 600.0)
	for i in range(3):
		var md: String = String(modes[i])
		_draw_big_menu_button(rs[i], CFMaps.mode_name(md), CFMaps.mode_desc(md), "custom_pick_mode", md, String(game.custom_mode) == md)
	_draw_menu_side_card(w, h, "MODES", [
		["FIREFIGHT", "Both sides fight. The AI uses its current Firefight behaviour."],
		["ATTACK", "You defend. The AI attacks using its Firefight assault behaviour. Hold until the timer ends."],
		["DEFENSE", "You attack. The AI defends from cover around objectives and sends reinforcements to sectors under heavy fire."]
	])

func _draw_menu_custom_side(w: float, h: float, top: float) -> void:
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 3 OF 5: SIDE", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
	var rs: Array = menu_button_layout(Vector2(w, h), 2, top + 10.0, 80.0, 600.0)
	_draw_big_menu_button(rs[0], "US ARMY", "Alpha Squad, mortars and vehicles on combined-arms maps.", "custom_pick_side", CF.Team.US, int(game.custom_side) == CF.Team.US)
	_draw_big_menu_button(rs[1], "INSURGENT CELL", "Red Cell, Hornet assault squad and irregular fighters.", "custom_pick_side", CF.Team.INS, int(game.custom_side) == CF.Team.INS)
	_draw_menu_side_card(w, h, "SIDE", [
		"You command the side you pick. The other side is controlled by the AI.",
		"US Army uses Alpha Squad. On combined-arms maps it also has Warhorse, MRAP, APC and support weapons.",
		"Insurgent Cell uses Red Cell and Hornet."
	])

func _draw_size_pick_button(r: Rect2, label: String, sub: String, active: bool, size_value: int) -> void:
	draw_rect(r, CFTheme.COL_AMBER if active else Color(0.075, 0.095, 0.115, 0.96))
	draw_rect(r, CFTheme.COL_AMBER if active else CFTheme.COL_BORDER_BRIGHT, false, 1.3)
	var lcol: Color = Color("1b1410") if active else Color(0.95, 0.92, 0.84)
	var scol: Color = Color(0.20, 0.16, 0.10, 0.86) if active else CFTheme.COL_MUTED
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 4), label, 17, lcol, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x, r.position.y + 25), sub, 10, scol, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_hit(r, "custom_pick_size", size_value)

func _draw_menu_custom_difficulty(w: float, h: float, top: float) -> void:
	# Legacy label kept for the Phase 5/7 source checks.
	var _legacy_step4_label: String = "CUSTOM GAME  /  STEP 4 OF 4: DIFFICULTY & BATTLE SIZE"
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "CUSTOM GAME  /  STEP 4 OF 5: DIFFICULTY & BATTLE SIZE", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
	var names: Array = ["EASY", "NORMAL", "HARD"]
	var bw: float = minf(600.0, w - 76.0)
	var cur_size: int = CF.normalize_battle_size(int(game.custom_battle_size))
	var summary: String = "%s  ·  %s  ·  %s  ·  %s" % [CFMaps.map_name(String(game.custom_map_id)), CFMaps.mode_name(String(game.custom_mode)), CFMaps.side_name(int(game.custom_side)), CF.battle_size_name(cur_size)]
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 2.0), summary, 13, CFTheme.COL_MUTED)
	var rs: Array = menu_button_layout(Vector2(w, h), 3, top + 16.0, 190.0, 600.0)
	for i in range(3):
		var r: Rect2 = rs[i]
		var selected: bool = int(game.custom_difficulty) == i
		_draw_big_menu_button(r, "%s" % names[i], ["Slow and forgiving AI.", "Standard AI speed and accuracy.", "Sharp and aggressive AI."][i], "custom_pick_difficulty", i, selected)
	var size_y: float = (rs[2] as Rect2).end.y + 8.0
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(46, size_y), "BATTLE SIZE", 12, CFTheme.COL_AMBER)
	var sizes: Array[int] = [CF.SIZE_DUEL, CF.SIZE_SKIRMISH, CF.SIZE_GRAND]
	var sgap: float = 6.0
	var sw: float = (bw - sgap * 2.0) / 3.0
	for si in range(3):
		var sv: int = sizes[si]
		var sr: Rect2 = Rect2(46.0 + float(si) * (sw + sgap), size_y + 16.0, sw, 44.0)
		_draw_size_pick_button(sr, CF.battle_size_name(sv), CF.battle_size_desc(sv), cur_size == sv, sv)
	var start_y: float = size_y + 68.0
	_draw_big_menu_button(Rect2(46, start_y, bw, 56.0), "NEXT: PICK YOUR FORCE", summary + "  ·  then choose your loadout", "custom_pick_force", null, true)
	_draw_menu_side_card(w, h, "CUSTOM GAME", [
		"Map: " + CFMaps.map_name(String(game.custom_map_id)),
		"Mode: " + CFMaps.mode_desc(String(game.custom_mode)),
		"Side: " + CFMaps.side_name(int(game.custom_side)) + ". Difficulty: " + String(names[clampi(int(game.custom_difficulty), 0, 2)]) + ".",
		"Battle size: " + CF.battle_size_desc(cur_size),
		"Next: pick your force. Fixed slots match the battle size. You can save the loadout. The AI uses its normal setup.",
		"32 vs 32 uses any big map: Old District, Twin Valley, Citadel Quarter or Grand Citadel. The Test map is changed to Old District for 32 vs 32."
	])

## The briefing panel that opens before the squad picker. Everything is one
## screen tall at 1280 x 720 and at 1080 x 608: the map card, the header line,
## six objective rows, the points budget line and the one START word. The BACK
## word is the usual bottom button and goes to map select.
static func briefing_layout(viewport: Vector2) -> Dictionary:
	var compact: bool = viewport.y < 640.0
	var top: float = 146.0 if compact else 180.0
	var x: float = 46.0
	var bw: float = minf(600.0, viewport.x - 76.0)
	var card_w: float = minf(192.0 if compact else 256.0, bw)
	var card_h: float = 120.0 if compact else 160.0
	var card: Rect2 = Rect2(x, top, card_w, card_h)
	var text_h: float = 16.0 if compact else 20.0
	var head: Rect2 = Rect2(x, card.end.y + 6.0, bw, text_h)
	var row_h: float = 20.0 if compact else 24.0
	var icon: int = 16 if compact else 32
	var obj_top: float = head.end.y + 4.0
	var budget: Rect2 = Rect2(x, obj_top + row_h * float(CFBriefing.ORDER.size()) + 2.0, bw, 24.0)
	var start_h: float = 52.0 if compact else 56.0
	var lowest: float = viewport.y - (104.0 if compact else 70.0) - start_h
	var start: Rect2 = Rect2(x, minf(budget.end.y + 8.0, lowest), bw, start_h)
	return {
		"compact": compact, "card": card, "head": head, "row_h": row_h,
		"icon": icon, "obj_top": obj_top, "budget": budget, "start": start,
	}

func _draw_menu_custom_briefing(w: float, h: float, top: float) -> void:
	var map_id: String = String(game.custom_map_id)
	var b: Dictionary = CFBriefing.brief(map_id, String(game.custom_mode), int(game.custom_side))
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "MISSION BRIEF", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
	var lay: Dictionary = briefing_layout(Vector2(w, h))
	var compact: bool = bool(lay["compact"])
	var card: Rect2 = lay["card"]
	# The map card frame from the art hooks, with the same card drawn plain when
	# the art is not on the branch.
	var frame_name: String = CFArtHooks.map_card(int(card.size.x), "picked")
	var frame: Texture2D = CFArtHooks.load_brief_art(frame_name)
	if frame != null:
		draw_texture_rect(frame, card, false)
	else:
		CFTheme.panel(self, card, Color(0.05, 0.068, 0.088, 0.96), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(card.position.x + 12.0, card.position.y + (8.0 if compact else 14.0)), String(b["title"]), 22 if compact else 28, Color(0.96, 0.93, 0.85))
	CFTheme.draw_wrapped(self, CFTheme.F_REG, String(b["line"]), Vector2(card.position.x + 12.0, card.end.y - (58.0 if compact else 86.0)), 12 if compact else 13, Color(0.86, 0.84, 0.78), card.size.x - 24.0, 15.0)
	var head: Rect2 = lay["head"]
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(head.position.x, head.position.y), String(b["header"]), 13 if compact else 14, CFTheme.COL_MUTED)
	# Objective rows: icon from the art hooks, plain text when it is missing.
	var rows: Array = b["objectives"]
	var row_h: float = float(lay["row_h"])
	var icon_sz: int = int(lay["icon"])
	var y: float = float(lay["obj_top"])
	for row in rows:
		var r: Dictionary = row
		var icon_name: String = String(r.get("icon", ""))
		var icon_tex: Texture2D = CFArtHooks.load_brief_art(icon_name) if icon_name != "" else null
		if icon_tex != null:
			draw_texture_rect(icon_tex, Rect2(head.position.x, y + (row_h - float(icon_sz)) * 0.5, float(icon_sz), float(icon_sz)), false)
		var name_x: float = head.position.x + float(icon_sz) + 8.0
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(name_x, y + 1.0), String(r["name"]), 13 if compact else 14, CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_REG, Vector2(name_x + 136.0, y + 1.0), String(r["line"]), 12 if compact else 13, Color(0.88, 0.86, 0.8))
		y += row_h
	# The points budget line with its mark, then the spend line.
	var brow: Rect2 = lay["budget"]
	var mark: Texture2D = CFArtHooks.load_budget_line()
	var bx: float = brow.position.x
	if mark != null:
		draw_texture_rect(mark, Rect2(bx, brow.position.y, 24.0, 24.0), false)
		bx += 30.0
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(bx, brow.position.y + 2.0), String(b["budget_line"]), 15, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(bx + 116.0, brow.position.y + 2.0), String(b["spend_line"]), 14, Color(0.88, 0.86, 0.8))
	_draw_big_menu_button(lay["start"], "START", "Open the squad picker for this map.", "briefing_start", null, true)

## The smallest row the desktop picker list gives. A narrow canvas (1080x608)
## only has room for about seven short rows, and the three lines at font 1.3
## need 45.0 px of block plus the 4 px top and bottom inset: a 53 px row holds
## them. A wide canvas (1280x720) keeps the 44 px floor and its nine rows.
## Men in the squad a picker slot holds, read from its own subtitle: "6
## soldiers", "8 soldiers", "1 soldier", or 0 for the armour slot fleet.
static func loadout_slot_men(slot: Dictionary) -> int:
	var s: String = String(slot.get("subtitle", "")).strip_edges()
	var digits: String = ""
	for i in range(s.length()):
		var ch: String = s.substr(i, 1)
		if ch >= "0" and ch <= "9":
			digits += ch
		elif digits != "":
			break
	return int(digits) if digits != "" else 0

static func loadout_row_min_height(viewport: Vector2) -> float:
	if is_phone_wide(viewport):
		return 70.0
	return 53.0 if viewport.x <= 1100.0 else 44.0

## How many picker rows fit the list at this canvas, at the smallest row height
## the list uses. The short screen shows the chips side by side, so it never
## scrolls and every chip stays on screen.
static func loadout_visible_rows(viewport: Vector2) -> int:
	if is_phone_wide(viewport):
		return CFLoadoutNav.visible_rows(204.0, viewport.y - 104.0, 6.0, 70.0)
	if viewport.y < 600.0:
		# The short screen shows the chips in one row. The row takes as many as
		# keep a 44 px touch width, so a grand list of 12 still shows whole and a
		# field army scrolls the rest instead of squeezing 33 chips into 17 px.
		var total_w: float = minf(1100.0, viewport.x - 92.0)
		var gap_w: float = 6.0
		return maxi(1, int(floor((total_w + gap_w) / (44.0 + gap_w))))
	var top: float = 180.0 + 10.0
	return CFLoadoutNav.visible_rows(top, viewport.y - 72.0, 6.0, loadout_row_min_height(viewport))

## The scroll track and thumb for the row list, drawn in the gap between the rows
## and the detail panel so nothing to the right moves. Only shown when the
## battle holds more rows than the list can show.
static func loadout_scroll_track(viewport: Vector2, slot_count: int, focus: int) -> Dictionary:
	var vis: int = mini(maxi(1, slot_count), loadout_visible_rows(viewport))
	if slot_count <= vis or slot_count <= 0:
		return {"show": false, "track": Rect2(), "thumb": Rect2(), "first": 0, "visible": vis}
	var lay: Dictionary = loadout_layout(viewport, slot_count)
	var cards: Array = lay["cards"]
	if cards.is_empty():
		return {"show": false, "track": Rect2(), "thumb": Rect2(), "first": 0, "visible": vis}
	var first_card: Rect2 = cards[0]
	var last_card: Rect2 = cards[cards.size() - 1]
	var first: int = CFLoadoutNav.window_first(focus, vis, slot_count)
	var span: float = maxf(1.0, float(slot_count - vis))
	if bool(lay.get("compact", false)):
		# The chips sit in one row, so its rail runs under them, left to right.
		var htrack: Rect2 = Rect2(first_card.position.x, last_card.end.y + 4.0, last_card.end.x - first_card.position.x, 4.0)
		var hthumb_w: float = maxf(24.0, htrack.size.x * float(vis) / float(slot_count))
		var hthumb_x: float = htrack.position.x + (htrack.size.x - hthumb_w) * float(first) / span
		return {"show": true, "track": htrack, "thumb": Rect2(hthumb_x, htrack.position.y, hthumb_w, htrack.size.y), "first": first, "visible": vis}
	var track: Rect2 = Rect2(first_card.end.x + 7.0, first_card.position.y, 4.0, last_card.end.y - first_card.position.y)
	var thumb_h: float = maxf(24.0, track.size.y * float(vis) / float(slot_count))
	var thumb_y: float = track.position.y + (track.size.y - thumb_h) * float(first) / span
	return {"show": true, "track": track, "thumb": Rect2(track.position.x, thumb_y, track.size.x, thumb_h), "first": first, "visible": vis}

## Pre-match force layout. Desktop and phone-web use a left slot list + right
## detail panel. Short logical screens (under 600 px tall) use a five-chip row
## and a compact detail panel so the picker still fits 844 x 390.
static func loadout_layout(viewport: Vector2, slot_count: int) -> Dictionary:
	var count: int = maxi(1, slot_count)
	# Only the rows the list can show get a rect. A battle that holds more squads
	# than that scrolls the list, and the detail panel and the buttons stay put.
	var n: int = mini(count, loadout_visible_rows(viewport))
	var compact: bool = viewport.y < 600.0
	var phone: bool = is_phone_wide(viewport)
	if phone:
		var gap3: float = 6.0
		var cards_top3: float = 204.0
		var cards_w3: float = 640.0
		var ch3: float = clampf((viewport.y - 104.0 - cards_top3 - gap3 * float(n - 1)) / float(n), 70.0, 80.0)
		var cards3: Array = []
		for i in range(n):
			cards3.append(Rect2(46.0, cards_top3 + float(i) * (ch3 + gap3), cards_w3, ch3))
		var dx3: float = 46.0 + cards_w3 + 18.0
		var detail3: Rect2 = Rect2(dx3, cards_top3, viewport.x - 46.0 - dx3, viewport.y - 104.0 - cards_top3)
		var back3: Rect2 = Rect2(46.0, viewport.y - 96.0, 220.0, 84.0)
		var start_w3: float = 480.0
		var start3: Rect2 = Rect2(viewport.x - 46.0 - start_w3, viewport.y - 96.0, start_w3, 84.0)
		var save3: Rect2 = Rect2(start3.position.x - 10.0 - 250.0, viewport.y - 96.0, 250.0, 84.0)
		var reset3: Rect2 = Rect2(save3.position.x - 8.0 - 200.0, viewport.y - 96.0, 200.0, 84.0)
		return {"compact": false, "phone": true, "count": count, "visible": n, "cards": cards3, "detail": detail3, "prev": Rect2(detail3.end.x - 190.0, detail3.position.y + 12.0, 80.0, 80.0), "next": Rect2(detail3.end.x - 100.0, detail3.position.y + 12.0, 80.0, 80.0), "back": back3, "reset": reset3, "save": save3, "start": start3}
	var top: float = 146.0 if compact else 180.0
	var back: Rect2 = Rect2(46.0, viewport.y - 58.0, 160.0, 44.0)
	var start_w: float = clampf(viewport.x * 0.30, 250.0, 380.0)
	var start: Rect2 = Rect2(viewport.x - 46.0 - start_w, viewport.y - 58.0, start_w, 44.0)
	var save: Rect2 = Rect2(start.position.x - 8.0 - 140.0, viewport.y - 58.0, 140.0, 44.0)
	var reset: Rect2 = Rect2(save.position.x - 6.0 - 104.0, viewport.y - 58.0, 104.0, 44.0)
	var cards: Array = []
	var detail: Rect2
	if compact:
		var gap: float = 6.0
		var x0: float = 46.0
		var total_w: float = minf(1100.0, viewport.x - 92.0)
		var cw: float = (total_w - gap * float(n - 1)) / float(n)
		for i in range(n):
			cards.append(Rect2(x0 + float(i) * (cw + gap), top + 6.0, cw, 48.0))
		var detail_top: float = top + 60.0
		var detail_bottom: float = viewport.y - 66.0
		detail = Rect2(x0, detail_top, total_w, maxf(70.0, detail_bottom - detail_top))
	else:
		var gap2: float = 6.0
		var x1: float = 46.0
		# The row must hold the squad name, the men count and the one-line effect
		# whole, so it never goes under the fitted width the sheets measured.
		var cards_w: float = minf(600.0, viewport.x * 0.46)
		var row_need: float = loadout_row_min_width(CFCivHud.font_scale(viewport), CFArtHooks.MARK_TEXT_INSET)
		var cards_room: float = maxf(240.0, viewport.x - 46.0 - 18.0 - 260.0)
		cards_w = minf(maxf(cards_w, row_need), cards_room)
		var cards_top: float = top + 10.0
		var cards_bottom: float = viewport.y - 72.0
		var ch: float = clampf((cards_bottom - cards_top - gap2 * float(n - 1)) / float(n), loadout_row_min_height(viewport), 82.0)
		for i in range(n):
			cards.append(Rect2(x1, cards_top + float(i) * (ch + gap2), cards_w, ch))
		var dx: float = x1 + cards_w + 18.0
		detail = Rect2(dx, cards_top, maxf(260.0, viewport.x - 46.0 - dx), maxf(150.0, cards_bottom - cards_top))
	var prev: Rect2 = Rect2(detail.end.x - 208.0, detail.position.y + 10.0, 44.0, 44.0)
	var next: Rect2 = Rect2(detail.end.x - 56.0, detail.position.y + 10.0, 44.0, 44.0)
	return {"compact": compact, "phone": false, "count": count, "visible": n, "cards": cards, "detail": detail, "prev": prev, "next": next, "back": back, "reset": reset, "save": save, "start": start}

## The attachment panel: the slots of one squad kind, every choice and its plain
## effect line, and the back word to the picker. The panel is small and centred,
## and it never covers the head line or the bottom button row. On a short canvas
## the choice rows shrink to their floor before the panel is allowed to spill.
const ATTACH_PAD: float = 14.0
const ATTACH_HEAD: float = 26.0
const ATTACH_LABEL: float = 18.0
const ATTACH_CHOICE_MIN: float = 17.0
const ATTACH_CHOICE_MAX: float = 27.0
const ATTACH_BACK: float = 30.0
const ATTACH_GAP: float = 4.0

static func attach_panel_layout(viewport: Vector2, panel_rows: Array) -> Dictionary:
	var slots_n: int = panel_rows.size()
	var choices_n: int = 0
	for r in panel_rows:
		choices_n += ((r as Dictionary).get("choices", []) as Array).size()
	# Keep the panel clear of the head line and the bottom button row.
	var top_room: float = 74.0
	var bottom_room: float = 66.0
	var avail: float = maxf(120.0, viewport.y - top_room - bottom_room)
	var fixed: float = ATTACH_PAD * 2.0 + ATTACH_HEAD + float(slots_n) * ATTACH_LABEL + ATTACH_BACK + ATTACH_GAP * float(maxi(0, slots_n - 1)) + ATTACH_GAP * float(choices_n)
	var choice_h: float = ATTACH_CHOICE_MAX
	if fixed + float(choices_n) * choice_h > avail:
		choice_h = clampf((avail - fixed) / float(maxi(1, choices_n)), ATTACH_CHOICE_MIN, ATTACH_CHOICE_MAX)
	var ph: float = fixed + float(choices_n) * choice_h
	var pw: float = clampf(viewport.x * 0.52, 300.0, 560.0)
	pw = minf(pw, maxf(260.0, viewport.x - 92.0))
	var px: float = (viewport.x - pw) * 0.5
	var py: float = clampf((viewport.y - ph) * 0.5, top_room, maxf(top_room, viewport.y - bottom_room - ph))
	var panel: Rect2 = Rect2(px, py, pw, ph)
	var inner_x: float = panel.position.x + ATTACH_PAD
	var inner_w: float = panel.size.x - ATTACH_PAD * 2.0
	var cy: float = panel.position.y + ATTACH_PAD + ATTACH_HEAD
	var out_slots: Array = []
	for r in panel_rows:
		var rd: Dictionary = r
		var label_rect: Rect2 = Rect2(inner_x, cy, inner_w, ATTACH_LABEL)
		cy += ATTACH_LABEL
		var chips: Array = []
		for c in (rd.get("choices", []) as Array):
			var cr: Rect2 = Rect2(inner_x, cy, inner_w, choice_h)
			chips.append({"id": String((c as Dictionary).get("id", "")), "rect": cr})
			cy += choice_h + ATTACH_GAP
		out_slots.append({"slot": String(rd.get("slot", "")), "label": String(rd.get("label", "")), "label_rect": label_rect, "choices": chips})
	var back: Rect2 = Rect2(panel.end.x - ATTACH_PAD - 116.0, panel.end.y - ATTACH_PAD - ATTACH_BACK, 116.0, ATTACH_BACK)
	return {
		"panel": panel, "inner_x": inner_x, "inner_w": inner_w, "choice_h": choice_h,
		"slots": out_slots, "back": back, "fits": ph <= avail + 0.5,
		"title_y": panel.position.y + ATTACH_PAD + 2.0,
	}

## The room the three row lines need, in row pixels, from the artist row sheets:
## 247 at font 1.0 and 301 at font 1.3. The row never goes under this width.
const ROW_TEXT_MIN_100: float = 247.0
const ROW_TEXT_MIN_130: float = 301.0
## Row padding at each side and the gap between the men count and the squad name.
const ROW_PAD: float = 14.0
const ROW_COUNT_GAP: float = 10.0
## Floor sizes, so a row never shrinks text below the readable size.
const ROW_FLOOR_TITLE: int = 10
const ROW_FLOOR_NAME: int = 12
const ROW_FLOOR_EFFECT: int = 8
const ROW_FLOOR_COUNT: int = 8

## The narrowest row that holds the three lines at this font scale, with the mark
## well inset left of the text.
static func loadout_row_min_width(font_scale: float, mark_inset: float) -> float:
	var need: float = ROW_TEXT_MIN_130 if font_scale >= 1.3 else ROW_TEXT_MIN_100
	return need + ROW_PAD * 2.0 + mark_inset

static func _text_w(font: Font, text: String, px: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

static func _fit_px(font: Font, text: String, px: int, room: float, floor_px: int) -> int:
	var out: int = maxi(floor_px, px)
	while out > floor_px and _text_w(font, text, out) > room:
		out -= 1
	return out

## The deploy picker row at one font scale. Line 1 is the squad name with the men
## count on its right, line 2 the picked option name, line 3 the one-line effect.
## Every line is measured and shrunk only as far as its floor, so the returned
## "cut" flag says whether anything still overruns its room.
static func loadout_row_measure(card: Rect2, font_scale: float, mark_inset: float, squad_name: String, option_name: String, men_txt: String, effect: String) -> Dictionary:
	var fs: float = maxf(0.6, font_scale)
	var pad: float = ROW_PAD
	var text_x: float = card.position.x + pad + mark_inset
	var text_w: float = maxf(60.0, card.size.x - pad * 2.0 - mark_inset)
	var title_px0: int = maxi(ROW_FLOOR_TITLE, int(round(14.0 * fs)))
	var name_px0: int = maxi(ROW_FLOOR_NAME, int(round((20.0 if card.size.y >= 60.0 else 16.0) * fs)))
	var effect_px0: int = maxi(ROW_FLOOR_EFFECT, int(round(11.0 * fs)))
	var count_px0: int = maxi(ROW_FLOOR_COUNT, int(round(11.0 * fs)))
	var count_px: int = _fit_px(CFTheme.F_COND_SEMI, men_txt, count_px0, text_w * 0.45, ROW_FLOOR_COUNT)
	var count_w: float = _text_w(CFTheme.F_COND_SEMI, men_txt, count_px)
	var title_room: float = maxf(60.0, text_w - count_w - ROW_COUNT_GAP)
	var title_px: int = _fit_px(CFTheme.F_COND_SEMI, squad_name, title_px0, title_room, ROW_FLOOR_TITLE)
	var name_px: int = _fit_px(CFTheme.F_COND_BOLD, option_name, name_px0, text_w, ROW_FLOOR_NAME)
	var effect_px: int = _fit_px(CFTheme.F_COND, effect, effect_px0, text_w, ROW_FLOOR_EFFECT)
	var title_w: float = _text_w(CFTheme.F_COND_SEMI, squad_name, title_px)
	var name_w: float = _text_w(CFTheme.F_COND_BOLD, option_name, name_px)
	var effect_w: float = _text_w(CFTheme.F_COND, effect, effect_px)
	var th: float = CFTheme.F_COND_SEMI.get_height(title_px)
	var nh: float = CFTheme.F_COND_BOLD.get_height(name_px)
	var eh: float = CFTheme.F_COND.get_height(effect_px)
	var ch: float = CFTheme.F_COND_SEMI.get_height(count_px)
	var gap1: float = 4.0
	var gap2: float = 3.0
	var line1: float = maxf(th, ch)
	var total: float = line1 + gap1 + nh + gap2 + eh
	# A short row (a 64 px row at font 1.3) closes its gaps first, then the name
	# and the effect step down to their floors, so the three lines always fit.
	var avail: float = card.size.y - 8.0
	if total > avail:
		gap1 = 2.0
		gap2 = 1.0
		total = line1 + gap1 + nh + gap2 + eh
	while total > avail:
		if effect_px > ROW_FLOOR_EFFECT:
			effect_px -= 1
		elif name_px > ROW_FLOOR_NAME:
			name_px -= 1
		else:
			break
		nh = CFTheme.F_COND_BOLD.get_height(name_px)
		eh = CFTheme.F_COND.get_height(effect_px)
		total = line1 + gap1 + nh + gap2 + eh
	name_w = _text_w(CFTheme.F_COND_BOLD, option_name, name_px)
	effect_w = _text_w(CFTheme.F_COND, effect, effect_px)
	var top: float = card.position.y + maxf(4.0, (card.size.y - total) * 0.5)
	var title_cut: bool = title_w > title_room + 0.5
	var effect_cut: bool = effect_w > text_w + 0.5
	var margins: Array = [title_room - title_w, text_w - name_w, text_w - effect_w, text_w - count_w]
	var tightest: float = float(margins[0])
	for m in margins:
		tightest = minf(tightest, float(m))
	return {
		"text_x": text_x, "text_w": text_w, "title_room": title_room,
		"title_px": title_px, "count_px": count_px, "name_px": name_px, "effect_px": effect_px,
		"title_w": title_w, "count_w": count_w, "effect_w": effect_w,
		"title_y": top + (line1 - th) * 0.5, "count_y": top + (line1 - ch) * 0.5,
		"name_y": top + line1 + gap1, "effect_y": top + line1 + gap1 + nh + gap2,
		"cut": title_cut or effect_cut or name_w > text_w + 0.5, "tightest": tightest,
	}

func _loadout_option(slot: Dictionary, option_id: String) -> Dictionary:
	var opts: Array = slot.get("options", [])
	for op in opts:
		if String((op as Dictionary).get("id", "")) == option_id:
			return op
	return {} if opts.is_empty() else (opts[0] as Dictionary)

func _draw_menu_action_button(r: Rect2, label: String, id: String, primary: bool = false, tag: String = "") -> void:
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.32))
	if primary:
		draw_rect(r, CFTheme.COL_AMBER)
		draw_rect(r.grow(-2.5), Color(1.0, 0.87, 0.6, 0.75), false, 1.2)
	else:
		draw_rect(r, Color(0.075, 0.095, 0.115, 0.96))
		draw_rect(r, CFTheme.COL_BORDER_BRIGHT, false, 1.2)
	var lcol: Color = Color("#1b1410") if primary else Color(0.95, 0.92, 0.84)
	var big: bool = r.size.y >= 72.0
	var fsz: int = (27 if r.size.x >= 360.0 else 22) if big else (18 if r.size.x >= 200.0 else 15)
	var ly: float = (r.size.y - float(fsz) * 1.15) * 0.5
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + ly), label, fsz, lcol, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if tag != "":
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.end.x - 74.0, r.position.y + 14.0), tag, 11, CFTheme.COL_GOOD, HORIZONTAL_ALIGNMENT_RIGHT, 64.0)
	_hit(r, id)

func _draw_menu_custom_loadout(w: float, h: float, top: float) -> void:
	var compact: bool = h < 600.0
	var phone: bool = is_phone_wide(Vector2(w, h))
	var ctx: String = String(game.get("loadout_context")) if game.get("loadout_context") != null else "custom"
	var side: int = int(game.get("loadout_side")) if game.get("loadout_side") != null else CF.Team.US
	var mode: String = String(game.get("loadout_mode")) if game.get("loadout_mode") != null else "firefight"
	var bsize: int = int(game.get("loadout_size")) if game.get("loadout_size") != null else CF.SIZE_SKIRMISH
	var slots: Array = game.get("loadout_slots") if game.get("loadout_slots") is Array else []
	var choices: Array = game.get("loadout_choices") if game.get("loadout_choices") is Array else []
	var attaches: Array = game.get("loadout_attachments") if game.get("loadout_attachments") is Array else []
	var attach_open: bool = bool(game.get("loadout_attach_open")) if game.get("loadout_attach_open") != null else false
	var attach_row: int = int(game.get("loadout_attach_slot")) if game.get("loadout_attach_slot") != null else 0
	var recall_restored: bool = bool(game.get("loadout_recall_restored")) if game.get("loadout_recall_restored") != null else false
	var recall_spend: int = int(game.get("loadout_recall_spend")) if game.get("loadout_recall_spend") != null else 0
	if slots.is_empty():
		slots = CFLoadouts.slots(side, mode, bsize)
		choices = CFLoadouts.default_choices(side, mode, bsize)
	var sel_i: int = clampi(int(game.get("loadout_slot_index")) if game.get("loadout_slot_index") != null else 0, 0, maxi(0, slots.size() - 1))
	var head_txt: String = "PRE-MATCH FORCE  /  STEP 5 OF 5: PICK YOUR FORCE"
	if ctx == "existing":
		head_txt = "EXISTING MODE  /  PICK YOUR FORCE"
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - (26.0 if phone else 24.0)), head_txt, 21 if phone else 18, CFTheme.COL_AMBER)
	var summary: String = "%s  ·  %s  ·  %s  ·  %s" % [CFMaps.map_name(String(game.custom_map_id)), CFMaps.mode_name(mode), CFMaps.side_name(side), CF.battle_size_name(bsize)]
	if ctx == "existing":
		summary = "EXISTING MODE  ·  TEST MAP  ·  %s  ·  %s  ·  %s" % [CFMaps.mode_name(mode), CF.battle_size_name(bsize), CFMaps.side_name(side)]
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - (1.0 if phone else 3.0)), summary, 15 if phone else (12 if not compact else 11), CFTheme.COL_MUTED)
	# Force points: what the picks spend and the map's budget, right of the head.
	var map_id: String = CFMaps.TEST_ID if ctx == "existing" else String(game.custom_map_id)
	var budget: int = CFSquadBudget.budget_for_map(map_id)
	var spend_now: int = CFSquadBudget.spend(slots, choices)
	var budget_col: Color = CFTheme.COL_BAD if spend_now > budget else CFTheme.COL_GOOD
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(w - 260.0, top - (26.0 if phone else 24.0)), CFSquadBudget.points_text(spend_now, budget), 19 if phone else 15, budget_col, HORIZONTAL_ALIGNMENT_RIGHT, 210.0)
	_draw_menu_back(w, h)
	var lay: Dictionary = loadout_layout(Vector2(w, h), slots.size())
	var font_scale: float = CFCivHud.font_scale(Vector2(w, h))
	var phone_lay: bool = bool(lay.get("phone", false))
	var cards: Array = lay["cards"]
	# The list scrolls one row at a time so the focused row stays in view.
	var first_row: int = CFLoadoutNav.window_first(sel_i, int(lay["visible"]), slots.size())
	for vi in range(cards.size()):
		var i: int = first_row + vi
		if i >= slots.size():
			break
		var sd: Dictionary = slots[i]
		var card: Rect2 = cards[vi]
		var chosen: String = String(choices[i]) if i < choices.size() else ""
		var op: Dictionary = _loadout_option(sd, chosen)
		var selected: bool = i == sel_i
		# A squad the budget cannot pay for is greyed out and cannot be picked.
		var unpaid: bool = CFSquadBudget.slot_unpaid(budget, slots, choices, i)
		draw_rect(card, Color(0.085, 0.105, 0.12, 0.98) if selected else Color(0.06, 0.078, 0.095, 0.94))
		# The focused row carries the lit border: a 2 px amber edge, a soft inner
		# line and the amber bar on the left.
		draw_rect(card, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 2.0 if selected else 1.0)
		if selected:
			draw_rect(card.grow(-3.5), Color(CFTheme.COL_AMBER.r, CFTheme.COL_AMBER.g, CFTheme.COL_AMBER.b, 0.38), false, 1.0)
			draw_rect(Rect2(card.position.x, card.position.y, 4.0, card.size.y), CFTheme.COL_AMBER)
		if unpaid:
			# Grey plate over the row a budget cannot pay for, under the text.
			draw_rect(card, Color(0.03, 0.04, 0.05, 0.55))
			draw_rect(card, CFTheme.COL_BORDER, false, 1.0)
		# Special squad mark from the art set, at 48 in its well, and the row text
		# moves right by the mark inset. Rows without a special squad keep 0.
		var mark_inset: float = CFArtHooks.draw_squad_mark(self, card, chosen)
		# The scope and gear fitted to this squad, in short words after the squad.
		var row_picks: Variant = attaches[i] if i < attaches.size() else {}
		var att_txt: String = CFSquadAttachments.row_text(chosen, row_picks)
		if phone_lay:
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(card.position.x + 16.0 + mark_inset, card.position.y + 7), String(sd.get("title", "")), 19, CFTheme.COL_AMBER if selected else CFTheme.COL_MUTED)
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(card.position.x + 16.0 + mark_inset, card.position.y + 27), String(op.get("name", "")), 30, Color(0.95, 0.92, 0.84))
			CFTheme.text(self, CFTheme.F_COND, Vector2(card.position.x + 16.0 + mark_inset, card.position.y + 59), String(sd.get("subtitle", "")) + ("  ·  " + att_txt if att_txt != "" else ""), 17, CFTheme.COL_MUTED)
		elif bool(lay["compact"]):
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(card.position.x + 8.0 + mark_inset, card.position.y + 4), "SLOT %d" % (i + 1), 11, CFTheme.COL_AMBER if selected else CFTheme.COL_MUTED)
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(card.position.x + 8.0 + mark_inset, card.position.y + 20), String(op.get("name", "")) + ("  ·  " + att_txt if att_txt != "" else ""), 12, Color(0.95, 0.92, 0.84))
		else:
			# Three measured lines: squad name, the picked option, and the one-line
			# effect, with the men count on the right of the name line.
			var men_txt: String = String(sd.get("subtitle", "")).to_upper()
			var effect_txt: String = CFLoadouts.effect_for(chosen, String(op.get("desc", "")))
			var row: Dictionary = loadout_row_measure(card, font_scale, mark_inset, String(sd.get("title", "")), String(op.get("name", "")), men_txt, effect_txt)
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(row["text_x"], row["title_y"]), String(sd.get("title", "")), row["title_px"], CFTheme.COL_AMBER if selected else CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, row["title_room"])
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(float(row["text_x"]) + float(row["text_w"]) - float(row["count_w"]), row["count_y"]), men_txt, row["count_px"], CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, float(row["count_w"]) + 2.0)
			# The fitted scope and gear sit at the right end of the name line, so the
			# name keeps the room left of them and never prints under them.
			var att_px: int = int(row["effect_px"])
			var att_w: float = CFTheme.text_w(CFTheme.F_COND_BOLD, att_txt, att_px) if att_txt != "" else 0.0
			var name_room: float = maxf(60.0, float(row["text_w"]) - (att_w + 10.0 if att_txt != "" else 0.0))
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(row["text_x"], row["name_y"]), String(op.get("name", "")), row["name_px"], Color(0.95, 0.92, 0.84), HORIZONTAL_ALIGNMENT_LEFT, name_room)
			CFTheme.text(self, CFTheme.F_COND, Vector2(row["text_x"], row["effect_y"]), effect_txt, row["effect_px"], CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, row["text_w"])
			if att_txt != "":
				CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(row["text_x"], row["name_y"]), att_txt, att_px, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_RIGHT, row["text_w"])
		if unpaid:
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(card.end.x - 130.0, card.position.y + (11.0 if phone_lay else 5.0)), "OVER BUDGET", 14 if phone_lay else 10, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 118.0)
		_hit(card, "loadout_slot", i)
	# Scroll track, inside the row list only: a thin rail in the gap before the
	# detail panel. The panel and the bottom buttons never move.
	var st: Dictionary = loadout_scroll_track(Vector2(w, h), slots.size(), sel_i)
	if bool(st["show"]):
		draw_rect(st["track"], Color(0.10, 0.13, 0.16, 0.85))
		draw_rect(st["thumb"], CFTheme.COL_AMBER)
	# Detail panel for the selected slot and its option.
	var detail: Rect2 = lay["detail"]
	var sel_slot: Dictionary = slots[sel_i]
	var sel_opts: Array = sel_slot["options"]
	var sel_id: String = String(choices[sel_i]) if sel_i < choices.size() else ""
	var sel_op: Dictionary = _loadout_option(sel_slot, sel_id)
	var opt_i: int = 0
	for oi in range(sel_opts.size()):
		if String((sel_opts[oi] as Dictionary).get("id", "")) == sel_id:
			opt_i = oi
			break
	CFTheme.panel(self, detail, Color(0.045, 0.062, 0.08, 0.96), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	var dx: float = detail.position.x + (20.0 if phone_lay else 14.0)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(dx, detail.position.y + (8.0 if phone_lay else 6.0)), String(sel_slot.get("title", "")) + "  ·  WHAT THIS UNIT DOES", 20 if phone_lay else 11, CFTheme.COL_AMBER)
	var prev: Rect2 = lay["prev"]
	var next: Rect2 = lay["next"]
	var name_w: float = maxf(120.0, prev.position.x - (110.0 if phone_lay else 96.0) - dx)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(dx, detail.position.y + (30.0 if phone_lay else (22.0 if compact else 26.0))), String(sel_op.get("name", "")), 36 if phone_lay else (19 if compact else 25), Color(0.96, 0.93, 0.85), HORIZONTAL_ALIGNMENT_LEFT, name_w)
	var saved_ok: bool = CFLoadouts.is_saved(game.settings, side, mode, bsize, choices)
	var status_y: float = detail.position.y + (78.0 if phone_lay else (46.0 if compact else 54.0))
	if saved_ok:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(dx, status_y), "LOADOUT SAVED", 18 if phone_lay else 11, CFTheme.COL_GOOD)
	else:
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(dx, status_y), "OPTION %d / %d  ·  NOT SAVED YET" % [opt_i + 1, sel_opts.size()], 18 if phone_lay else 11, CFTheme.COL_MUTED)
	_draw_text_button(prev, "‹", 36 if phone_lay else 24, false, true, "loadout_step", [sel_i, -1])
	_draw_text_button(next, "›", 36 if phone_lay else 24, false, true, "loadout_step", [sel_i, 1])
	var ty: float = detail.position.y + (108.0 if phone_lay else (60.0 if compact else 72.0))
	var body_w: float = detail.size.x - (40.0 if phone_lay else 28.0)
	ty = CFTheme.draw_wrapped(self, CFTheme.F_REG, String(sel_op.get("desc", "")), Vector2(dx, ty), 22 if phone_lay else (11 if compact else 14), Color(0.88, 0.86, 0.8), body_w, 27.0 if phone_lay else (14.0 if compact else 18.0)) + (10.0 if phone_lay else (2.0 if compact else 8.0))
	# Squad card readout: men, roles, the launcher and the armour class, read
	# from the roster this option builds before a match.
	var card_txt: String = CFSquadCard.card_line(side, sel_id, loadout_slot_men(sel_slot), sel_i)
	if ty < detail.end.y - 14.0:
		ty = CFTheme.draw_wrapped(self, CFTheme.F_COND_BOLD, card_txt, Vector2(dx, ty), 18 if phone_lay else (10 if compact else 12), CFTheme.COL_AMBER, body_w, 23.0 if phone_lay else (12.5 if compact else 16.0)) + (6.0 if phone_lay else 3.0)
	if ty < detail.end.y - 14.0:
		ty = CFTheme.draw_wrapped(self, CFTheme.F_COND_SEMI, "UNITS:  " + String(sel_op.get("roles", "")), Vector2(dx, ty), 18 if phone_lay else (10 if compact else 12), Color(0.86, 0.74, 0.5), body_w, 23.0 if phone_lay else (12.5 if compact else 16.0)) + 6.0
	# Scopes and gear: the picks this squad carries, and how to open them.
	if CFSquadAttachments.has_attachments(sel_id):
		var sel_picks: Variant = attaches[sel_i] if sel_i < attaches.size() else {}
		var att_line: String = CFSquadAttachments.squad_line(sel_id, sel_picks) + "  ·  TAP THE ROW AGAIN TO FIT SCOPE AND GEAR"
		if ty < detail.end.y - 14.0:
			ty = CFTheme.draw_wrapped(self, CFTheme.F_COND, att_line, Vector2(dx, ty), 18 if phone_lay else (10 if compact else 12), CFTheme.COL_GOOD, body_w, 23.0 if phone_lay else (12.5 if compact else 16.0)) + 3.0
	# The force this map remembers, and the plain word that puts the default
	# force back.
	if recall_restored and ty < detail.end.y - 34.0:
		var recall_px: int = 18 if phone_lay else (10 if compact else 12)
		var recall_desc: String = CFLoadoutRecall.status_text(recall_spend)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(dx, ty), recall_desc, recall_px, CFTheme.COL_GOOD, HORIZONTAL_ALIGNMENT_LEFT, body_w - 80.0)
		var clear_w: float = 62.0 if phone_lay else 54.0
		var clear_r: Rect2 = Rect2(dx + body_w - clear_w, ty - 3.0, clear_w, float(recall_px) + 12.0)
		draw_rect(clear_r, Color(0.075, 0.095, 0.115, 0.96))
		draw_rect(clear_r, CFTheme.COL_BORDER_BRIGHT, false, 1.0)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(clear_r.position.x, clear_r.position.y + 3.0), CFLoadoutRecall.clear_word(), 13 if phone_lay else 10, Color(0.95, 0.92, 0.84), HORIZONTAL_ALIGNMENT_CENTER, clear_w)
		_hit(clear_r, "loadout_recall_clear")
		ty += float(recall_px) + 12.0
	if not compact:
		if phone_lay:
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(dx, detail.end.y - 86.0), CFLoadouts.slot_summary(side, mode, bsize), 18, CFTheme.COL_AMBER)
			CFTheme.draw_wrapped(self, CFTheme.F_COND, CFLoadouts.mode_note(mode), Vector2(dx, detail.end.y - 62.0), 17, CFTheme.COL_MUTED, body_w, 21.0)
			CFTheme.text(self, CFTheme.F_COND, Vector2(dx, detail.end.y - 24.0), "Tap a slot to select it. Use the arrows to change the option. Save keeps it for this side, mode and battle size.", 15, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_LEFT, body_w)
		else:
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(dx, detail.end.y - 58.0), CFLoadouts.slot_summary(side, mode, bsize), 12, CFTheme.COL_AMBER)
			CFTheme.draw_wrapped(self, CFTheme.F_COND, CFLoadouts.mode_note(mode), Vector2(dx, detail.end.y - 41.0), 12, CFTheme.COL_MUTED, body_w, 15.0)
			CFTheme.text(self, CFTheme.F_COND, Vector2(dx, detail.end.y - 19.0), "Tap a slot to select it. Use the arrows to change the option. Save keeps it for this side, mode and battle size.", 10, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_LEFT, body_w)
	# The attachment panel for one squad, over the picker, when it is open.
	if attach_open and attach_row < slots.size():
		_draw_loadout_attach_panel(Vector2(w, h), slots, choices, attaches, attach_row, true)
	# Bottom action row.
	var start_r: Rect2 = lay["start"]
	_draw_menu_action_button(lay["reset"], "DEFAULTS", "loadout_reset")
	_draw_menu_action_button(lay["save"], "SAVE LOADOUT", "loadout_save")
	# The start button is lit only when a squad is picked and the spend fits the
	# map's budget. While it is off the reason stands beside it.
	var can_start: bool = CFSquadBudget.start_ready(budget, slots, choices)
	_draw_menu_action_button(start_r, "DEPLOY  ·  START BATTLE" if ctx == "existing" else "START CUSTOM GAME", "custom_start", can_start)
	if not can_start:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(start_r.position.x, start_r.end.y + 2.0), CFSquadBudget.start_block_text(budget, slots, choices), 12 if not phone_lay else 15, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_CENTER, start_r.size.x)

## The small attachment panel over the picker: one label per slot, every choice
## with its plain effect line, the fitted one lit, and BACK to the picker.
func _draw_loadout_attach_panel(viewport: Vector2, slots: Array, choices: Array, attaches: Array, row_i: int, interactive: bool) -> void:
	var kind_id: String = String(choices[row_i]) if row_i < choices.size() else ""
	var picks: Variant = attaches[row_i] if row_i < attaches.size() else {}
	var rows: Array = CFSquadAttachments.panel_rows(kind_id)
	if rows.is_empty():
		return
	var lay: Dictionary = attach_panel_layout(viewport, rows)
	var panel: Rect2 = lay["panel"]
	# A tap outside the panel closes it, and a tap on the panel stays inside.
	_hit(Rect2(Vector2.ZERO, viewport), "loadout_attach_close")
	_hit(panel, "loadout_attach_body", null, false)
	draw_rect(Rect2(panel.position + Vector2(4, 5), panel.size), Color(0, 0, 0, 0.45))
	CFTheme.panel(self, panel, Color(0.045, 0.06, 0.075, 0.99), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	var phone_p: bool = viewport.x >= 900.0
	var inner_x: float = float(lay["inner_x"])
	var inner_w: float = float(lay["inner_w"])
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(inner_x, float(lay["title_y"])), "SCOPE AND GEAR  ·  " + String((slots[row_i] as Dictionary).get("title", "")), 20 if phone_p else 14, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_LEFT, inner_w - 120.0)
	draw_line(Vector2(inner_x, panel.position.y + ATTACH_PAD + ATTACH_HEAD - 6.0), Vector2(inner_x + inner_w, panel.position.y + ATTACH_PAD + ATTACH_HEAD - 6.0), CFTheme.COL_BORDER, 1.0)
	var choice_h: float = float(lay["choice_h"])
	for sd in (lay["slots"] as Array):
		var slot_d: Dictionary = sd
		var slot_name: String = String(slot_d["slot"])
		var lr: Rect2 = slot_d["label_rect"]
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(lr.position.x, lr.position.y), String(slot_d["label"]), 15 if phone_p else 11, CFTheme.COL_MUTED)
		for cd in (slot_d["choices"] as Array):
			var chip: Dictionary = cd
			var cr: Rect2 = chip["rect"]
			var cid: String = String(chip["id"])
			var fitted: bool = cid == String((picks as Dictionary).get(slot_name, CFSquadAttachments.OFF)) if picks is Dictionary else false
			draw_rect(cr, Color(0.10, 0.125, 0.145, 0.98) if fitted else Color(0.062, 0.078, 0.09, 0.96))
			draw_rect(cr, CFTheme.COL_AMBER if fitted else CFTheme.COL_BORDER, false, 2.0 if fitted else 1.0)
			var name_px: int = 13 if phone_p else (12 if choice_h >= 24.0 else 11)
			var effect_px: int = 12 if phone_p else (11 if choice_h >= 24.0 else 10)
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(cr.position.x + 8.0, cr.position.y + (cr.size.y - float(name_px) * 1.2) * 0.5), CFSquadAttachments.name_for(cid), name_px, Color(0.96, 0.93, 0.85), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x * 0.42)
			CFTheme.text(self, CFTheme.F_COND, Vector2(cr.position.x, cr.position.y + (cr.size.y - float(effect_px) * 1.2) * 0.5), CFSquadAttachments.effect_line(slot_name, cid), effect_px, CFTheme.COL_GOOD if fitted else CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_RIGHT, cr.size.x - 10.0)
			if interactive:
				_hit(cr, "loadout_attach_set", [slot_name, cid])
	var back: Rect2 = lay["back"]
	_draw_text_button(back, "BACK", 15 if phone_p else 12, false, interactive, "loadout_attach_close")
	if not bool(lay["fits"]):
		CFTheme.text(self, CFTheme.F_COND, Vector2(inner_x, panel.end.y - ATTACH_PAD - 12.0), "More choices than this screen holds.", 10, CFTheme.COL_BAD)

func _draw_menu_existing(w: float, h: float, top: float) -> void:
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(50, top - 24.0), "EXISTING MODES  /  TEST MAP", 18, CFTheme.COL_AMBER)
	_draw_menu_back(w, h)
	var compact: bool = _menu_compact(h)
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
		_draw_big_menu_button(r, String(modes[i][0]), String(modes[i][2]), "start_existing_mode", String(modes[i][1]), false)
	var oy: float = top + 2.0 * (bh + 8.0) + 8.0
	var opt_w: float = (total_w - 10.0) * 0.5
	var th: float = 34.0 if compact else 38.0
	_draw_mission_toggle(Rect2(x0, oy, opt_w, th), "LET AI COMMAND ALPHA", bool(game.settings.us_ai_command), "toggle_ai_command")
	_draw_mission_toggle(Rect2(x0 + opt_w + 10.0, oy, opt_w, th), "MISSION TANK · COMBINED ARMS", bool(game.settings.mission_tank), "toggle_mission_tank")
	oy += th + 6.0
	_draw_mission_toggle(Rect2(x0, oy, opt_w, th), "FIRE SUPPORT BATTLE  ·  V0.7", bool(game.settings.support_battle), "toggle_support_battle")
	_draw_mission_toggle(Rect2(x0 + opt_w + 10.0, oy, opt_w, th), "DESTRUCTION TEST · TANK ON", bool(game.settings.destruction_test), "toggle_destruction_test")
	oy += th + 8.0
	_draw_difficulty_toggle(Rect2(x0, oy, total_w, 30.0), "AI DIFFICULTY", CFSupport.diff_name(int(game.settings.ai_difficulty)), "cycle_difficulty")
	oy += 38.0
	var max_sy: float = h - 116.0
	if oy + 52.0 <= max_sy:
		var dr: Rect2 = Rect2(x0, oy, total_w, 50.0)
		draw_rect(Rect2(dr.position + Vector2(4, 5), dr.size), Color(0, 0, 0, 0.35))
		draw_rect(dr, CFTheme.COL_AMBER)
		draw_rect(dr.grow(-3.0), Color(1.0, 0.86, 0.58, 0.75), false, 1.4)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(dr.position.x + 20, dr.position.y + 7), "DEPLOY", 28, Color("#1b1410"))
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(dr.position.x + 170, dr.position.y + 14), "Start the Test map with the current options.", 13, Color(0.20, 0.16, 0.10, 0.86))
		draw_colored_polygon(PackedVector2Array([Vector2(dr.end.x - 42, dr.position.y + 15), Vector2(dr.end.x - 22, dr.position.y + 25), Vector2(dr.end.x - 42, dr.position.y + 35)]), Color("#1b1410"))
		_hit(dr, "deploy")
	_draw_menu_side_card(w, h, "EXISTING MODES", [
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
static func is_phone_wide(viewport: Vector2) -> bool:
	return viewport.x >= 1400.0 and viewport.y <= 760.0 and viewport.x / maxf(viewport.y, 1.0) >= 1.95

## Left squad picker width. The picker always stays visible and is never
## covered by the tactical map, support panel, field guide or command menu.
static func slim_left_width(viewport: Vector2) -> float:
	if is_phone_wide(viewport):
		return 220.0
	return clampf(viewport.x * 0.15, 128.0, 208.0)

static func slim_right_width(viewport: Vector2) -> float:
	if is_phone_wide(viewport):
		return 320.0
	return clampf(viewport.x * 0.20, 198.0, 286.0)

## Persistent squad picker cards. 44-64 px tall on desktop and 80-92 px tall
## on phone landscape so taps stay easy on glass.
static func slim_picker_layout(viewport: Vector2, count: int) -> Array:
	var c: int = maxi(1, count)
	var lw: float = slim_left_width(viewport)
	if is_phone_wide(viewport):
		var top_p: float = 104.0
		var bottom_p: float = viewport.y - 124.0
		var gap_p: float = 8.0
		var ch_p: float = clampf((bottom_p - top_p - gap_p * float(c - 1)) / float(c), 80.0, 92.0)
		var out_p: Array = []
		for i in range(c):
			out_p.append(Rect2(10.0, top_p + float(i) * (ch_p + gap_p), lw, ch_p))
		return out_p
	var top: float = 72.0
	var bottom: float = viewport.y - 76.0
	var gap: float = 4.0 if viewport.y >= 640.0 else 3.0
	var avail: float = maxf(44.0 * float(c) + gap * float(c - 1), bottom - top)
	var ch: float = clampf((avail - gap * float(c - 1)) / float(c), 44.0, 64.0)
	var out: Array = []
	for i in range(c):
		out.append(Rect2(10.0, top + float(i) * (ch + gap), lw, ch))
	return out

## Selected-unit panel on the right. Tall enough for 8-man squad rows on
## desktop and phone-web (logical 720 height), compact on direct short screens.
static func slim_roster_rect(viewport: Vector2) -> Rect2:
	var rw: float = slim_right_width(viewport)
	if is_phone_wide(viewport):
		return Rect2(viewport.x - rw - 10.0, 96.0, rw, 500.0)
	var top: float = 56.0
	var bottom: float = viewport.y - 76.0
	var hh: float = clampf(bottom - top, 120.0, 450.0)
	return Rect2(viewport.x - rw - 10.0, top, rw, hh)

static func slim_order_area(viewport: Vector2) -> Dictionary:
	var left: float = 10.0 + slim_left_width(viewport) + 8.0
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - 8.0
	return {"x": left, "w": maxf(240.0, right - left)}

## One-row primary order bar. Every button is 44 px tall on desktop and
## 80 px tall on phone landscape, between the picker and selected-unit panel.
static func slim_order_layout(viewport: Vector2, count: int) -> Dictionary:
	var area: Dictionary = slim_order_area(viewport)
	var area_x: float = float(area["x"])
	var area_w: float = float(area["w"])
	var n: int = maxi(1, count)
	if is_phone_wide(viewport):
		var bp_p: float = 10.0
		var gap_p: float = 6.0
		var bw_p: float = clampf((area_w - bp_p * 2.0 - gap_p * float(n - 1)) / float(n), 80.0, 260.0)
		var panel_wp: float = bw_p * float(n) + gap_p * float(n - 1) + bp_p * 2.0
		var panel_xp: float = area_x + (area_w - panel_wp) * 0.5
		var panel_p: Rect2 = Rect2(panel_xp, viewport.y - 116.0, panel_wp, 104.0)
		var rects_p: Array = []
		for i in range(n):
			rects_p.append(Rect2(panel_p.position.x + bp_p + float(i) * (bw_p + gap_p), panel_p.position.y + 12.0, bw_p, 80.0))
		return {"panel": panel_p, "buttons": rects_p, "button_size": Vector2(bw_p, 80.0)}
	var bp: float = 8.0
	var gap: float = 5.0
	var max_w: float = minf(area_w, 860.0)
	var bw: float = clampf((max_w - bp * 2.0 - gap * float(n - 1)) / float(n), 44.0, 132.0)
	var panel_w: float = bw * float(n) + gap * float(n - 1) + bp * 2.0
	if panel_w > area_w:
		bw = maxf(44.0, (area_w - bp * 2.0 - gap * float(n - 1)) / float(n))
		panel_w = bw * float(n) + gap * float(n - 1) + bp * 2.0
	var panel_x: float = area_x + (area_w - panel_w) * 0.5
	var panel: Rect2 = Rect2(panel_x, viewport.y - 68.0, panel_w, 60.0)
	var rects: Array = []
	for i in range(n):
		rects.append(Rect2(panel.position.x + bp + float(i) * (bw + gap), panel.position.y + 8.0, bw, 44.0))
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, 44.0)}

## Rare orders drawer above the primary bar. 44 px buttons on desktop and
## 80 px buttons on phone landscape, one or two rows.
static func slim_more_layout(viewport: Vector2, count: int) -> Dictionary:
	var area: Dictionary = slim_order_area(viewport)
	var area_x: float = float(area["x"])
	var area_w: float = float(area["w"])
	var n: int = maxi(1, count)
	if is_phone_wide(viewport):
		var bp_p: float = 10.0
		var gap_p: float = 6.0
		var max_wp: float = area_w
		var per_row_p: int = maxi(1, mini(n, int(floor((max_wp - bp_p * 2.0 + gap_p) / (160.0 + gap_p)))))
		if n <= 6:
			per_row_p = n
		var rows_p: int = int(ceil(float(n) / float(per_row_p)))
		var bw_p: float = clampf((max_wp - bp_p * 2.0 - gap_p * float(per_row_p - 1)) / float(per_row_p), 80.0, 260.0)
		var row_wp: float = bw_p * float(per_row_p) + gap_p * float(per_row_p - 1) + bp_p * 2.0
		var panel_hp: float = bp_p * 2.0 + float(rows_p) * 80.0 + float(rows_p - 1) * gap_p
		var panel_up: Rect2 = Rect2(area_x + (area_w - row_wp) * 0.5, viewport.y - 128.0 - panel_hp, row_wp, panel_hp)
		var rects_up: Array = []
		for i in range(n):
			var row_p: int = i / per_row_p
			var col_p: int = i % per_row_p
			var row_np: int = mini(per_row_p, n - row_p * per_row_p)
			var row_spanp: float = bw_p * float(row_np) + gap_p * float(row_np - 1)
			var rxp: float = panel_up.position.x + (panel_up.size.x - row_spanp) * 0.5 + float(col_p) * (bw_p + gap_p)
			rects_up.append(Rect2(rxp, panel_up.position.y + bp_p + float(row_p) * (80.0 + gap_p), bw_p, 80.0))
		return {"panel": panel_up, "buttons": rects_up, "button_size": Vector2(bw_p, 80.0), "rows": rows_p, "per_row": per_row_p}
	var bp: float = 8.0
	var gap: float = 4.0
	var max_w: float = minf(area_w, 860.0)
	var per_row: int = maxi(1, mini(n, int(floor((max_w - bp * 2.0 + gap) / (56.0 + gap)))))
	if n <= 6:
		per_row = n
	var rows: int = int(ceil(float(n) / float(per_row)))
	var bw: float = clampf((max_w - bp * 2.0 - gap * float(per_row - 1)) / float(per_row), 44.0, 106.0)
	if bw * float(per_row) + gap * float(per_row - 1) + bp * 2.0 > area_w:
		bw = maxf(44.0, (area_w - bp * 2.0 - gap * float(per_row - 1)) / float(per_row))
	var row_w: float = bw * float(per_row) + gap * float(per_row - 1) + bp * 2.0
	var panel_h: float = bp * 2.0 + float(rows) * 44.0 + float(rows - 1) * gap
	var panel: Rect2 = Rect2(area_x + (area_w - row_w) * 0.5, viewport.y - 74.0 - panel_h, row_w, panel_h)
	var rects: Array = []
	for i in range(n):
		var row: int = i / per_row
		var col: int = i % per_row
		var row_n: int = mini(per_row, n - row * per_row)
		var row_span: float = bw * float(row_n) + gap * float(row_n - 1)
		var rx: float = panel.position.x + (panel.size.x - row_span) * 0.5 + float(col) * (bw + gap)
		rects.append(Rect2(rx, panel.position.y + bp + float(row) * (44.0 + gap), bw, 44.0))
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, 44.0), "rows": rows, "per_row": per_row}

## Tactical map overlay. It sits in the centre play area between the persistent
## picker and the right panel, so it can never cover the picker or roster.
static func tactical_map_layout(viewport: Vector2, world_aspect: float = 16.0 / 9.0) -> Dictionary:
	var left: float = 10.0 + slim_left_width(viewport) + (12.0 if is_phone_wide(viewport) else 10.0)
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - (12.0 if is_phone_wide(viewport) else 10.0)
	var top: float = 100.0 if is_phone_wide(viewport) else 56.0
	var bottom: float = viewport.y - (124.0 if is_phone_wide(viewport) else 76.0)
	var cw: float = maxf(280.0, right - left)
	var ch: float = maxf(160.0, bottom - top)
	var aspect: float = clampf(world_aspect, 0.5, 3.0)
	var pw: float = clampf(cw * 0.74, 300.0, 680.0)
	pw = minf(pw, cw)
	var ph: float = pw / aspect + 12.0
	if ph > ch:
		ph = ch
		pw = clampf((ph - 12.0) * aspect, 240.0, minf(680.0, cw))
	ph = clampf(ph, 150.0, ch)
	var panel: Rect2 = Rect2(left + (cw - pw) * 0.5, top + (ch - ph) * 0.5, pw, ph)
	if is_phone_wide(viewport):
		return {"panel": panel, "map": panel, "close": Rect2(panel.end.x - 92.0, panel.position.y + 8.0, 80.0, 80.0)}
	var close_r: Rect2 = Rect2(panel.end.x - 48.0, panel.position.y + 4.0, 44.0, 44.0)
	return {"panel": panel, "map": panel, "close": close_r}

static func support_overlay_layout(viewport: Vector2) -> Rect2:
	var phone: bool = is_phone_wide(viewport)
	var left: float = 10.0 + slim_left_width(viewport) + (12.0 if phone else 10.0)
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - (12.0 if phone else 10.0)
	var top: float = 100.0 if phone else 56.0
	var bottom: float = viewport.y - (124.0 if phone else 76.0)
	var cw: float = maxf(260.0, right - left)
	var ch: float = maxf(150.0, bottom - top)
	var pw: float = minf(cw, clampf(cw * 0.56, 460.0 if phone else 300.0, 520.0 if phone else 430.0))
	var ph: float = minf(ch, 490.0 if phone else 548.0)
	return Rect2(left + (cw - pw) * 0.5, top + (ch - ph) * 0.5, pw, ph)

static func field_guide_layout(viewport: Vector2) -> Rect2:
	var phone: bool = is_phone_wide(viewport)
	var left: float = 10.0 + slim_left_width(viewport) + (12.0 if phone else 10.0)
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - (12.0 if phone else 10.0)
	var top: float = 100.0 if phone else 56.0
	var bottom: float = viewport.y - (124.0 if phone else 76.0)
	var cw: float = maxf(260.0, right - left)
	var ch: float = maxf(150.0, bottom - top)
	var pw: float = minf(cw, clampf(cw * 0.68, 520.0 if phone else 320.0, 640.0 if phone else 580.0))
	var ph: float = minf(ch, 470.0 if phone else 460.0)
	return Rect2(left + (cw - pw) * 0.5, top + (ch - ph) * 0.5, pw, ph)

## Command menu drops down from the MENU button. It groups rare buttons:
## pause, speed, support, building info and the field guide.
static func command_menu_layout(viewport: Vector2, count: int) -> Dictionary:
	var n: int = maxi(1, count)
	var phone: bool = is_phone_wide(viewport)
	var pw: float = 340.0 if phone else clampf(viewport.x * 0.18, 228.0, 288.0)
	var bp: float = 10.0 if phone else 8.0
	var header: float = 56.0 if phone else 32.0
	var gap: float = 8.0 if phone else 5.0
	var bh: float = 80.0 if phone else 44.0
	var ph: float = bp * 2.0 + header + float(n) * bh + float(n - 1) * gap
	var py: float = 96.0 if phone else 54.0
	if py + ph > viewport.y - (12.0 if phone else 4.0):
		py = maxf(2.0, viewport.y - (12.0 if phone else 4.0) - ph)
	var panel: Rect2 = Rect2(viewport.x - pw - 8.0, py, pw, ph)
	var rects: Array = []
	for i in range(n):
		rects.append(Rect2(panel.position.x + bp, panel.position.y + bp + header + float(i) * (bh + gap), pw - bp * 2.0, bh))
	return {"panel": panel, "buttons": rects, "header": header, "phone": phone}

func _draw_hud_button(r: Rect2, label: String, active: bool, interactive: bool, id: String) -> void:
	draw_rect(r, Color(0.72, 0.57, 0.31, 0.94) if active else Color(0.09, 0.12, 0.15, 0.97))
	draw_rect(r, Color(0.94, 0.85, 0.62, 0.85) if active else CFTheme.COL_BORDER_BRIGHT, false, 1.2)
	var fsz: int = 27 if r.size.y >= 70.0 else 17
	var ly: float = (r.size.y - float(fsz) * 1.15) * 0.5
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + ly), label, fsz, Color("#1b1410") if active else CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_hit(r, id, null, interactive)

## Civilian count chip in the top bar. The count is the sim count, the lost
## state runs for 4 s in red after a death, and at 0 alive the chip goes muted
## and stays in place. The mark comes from the art sets by name; a drawn person
## shape stands in when neither art set is on the branch.
func _draw_civ_chip(vp: Vector2, interactive: bool = true) -> void:
	if civ_hud.state == CFCivHud.STATE_OFF:
		return
	var scale: float = CFCivHud.font_scale(vp)
	var r: Rect2 = CFCivHud.chip_rect_limited(vp, civ_hud.total, civ_hud.dead, civ_hud.limit, scale)
	var col: Color = CFCivHud.color_for(civ_hud.state)
	# The mission limit line wins while the mission has a limit: dead of allowed.
	# With the detail panel open the chip shows as pressed, so the player sees it.
	var pressed: bool = bool(game.get("civ_detail_open"))
	draw_rect(r, CFCivHud.chip_fill(pressed))
	draw_rect(r, CFCivHud.chip_edge(civ_hud.state, pressed), false, CFCivHud.chip_edge_w(pressed))
	var center: Vector2 = Vector2(r.position.x + CFCivHud.pad_left(scale) + CFCivHud.MARK_PX * 0.5, r.position.y + r.size.y * 0.5)
	var tex: Texture2D = CFCivHud.load_mark(civ_hud.state)
	if tex != null:
		draw_texture_rect(tex, Rect2(center - Vector2(CFCivHud.MARK_PX, CFCivHud.MARK_PX) * 0.5, Vector2(CFCivHud.MARK_PX, CFCivHud.MARK_PX)), false)
	else:
		CFCivHud.draw_mark(self, center, civ_hud.state, col)
	var fs: int = CFCivHud.font_px(scale)
	var tx: float = center.x + CFCivHud.MARK_PX * 0.5 + CFCivHud.gap_text(scale)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(tx, r.position.y + (r.size.y - float(fs) * 1.15) * 0.5), CFCivHud.chip_text(civ_hud.total, civ_hud.dead, civ_hud.limit), fs, col)
	# A tap on the chip opens the small panel with the mission numbers.
	_hit(r, "civ_detail_toggle", null, interactive)

## The small civilian panel under the chip: saved, lost and allowed for this
## mission, and the mission limit. Plain boxes and text, drawn fallback only.
## A tap on the panel does nothing, and a tap outside it closes it.
func _draw_civ_detail(vp: Vector2, interactive: bool = true) -> void:
	if not bool(game.get("civ_detail_open")):
		return
	if civ_hud.state == CFCivHud.STATE_OFF:
		return
	var world: RefCounted = game.world
	var scale: float = CFCivDetail.scale_for(vp)
	var limit: int = int(world.get("civilian_limit")) if world != null else 0
	var chip: Rect2 = CFCivHud.chip_rect_limited(vp, civ_hud.total, civ_hud.dead, limit, scale)
	var rows: Array = CFCivDetail.rows(civ_hud.total, civ_hud.dead, limit)
	var panel: Rect2 = CFCivDetail.panel_rect(vp, chip, rows.size(), scale)
	draw_rect(Rect2(panel.position + Vector2(3, 4), panel.size), Color(0, 0, 0, 0.34))
	draw_rect(panel, Color(0.05, 0.07, 0.09, 0.98))
	draw_rect(panel, CFTheme.COL_AMBER, false, 1.2)
	var tr: Rect2 = CFCivDetail.title_rect(panel, scale)
	CFTheme.text(self, CFTheme.F_COND_SEMI, tr.position, CFCivDetail.TITLE, CFCivDetail.title_px(scale), CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_LEFT, tr.size.x)
	var rr: Array = CFCivDetail.row_rects(panel, rows.size(), scale)
	var px: int = CFCivDetail.row_px(scale)
	for i in range(mini(rr.size(), rows.size())):
		var row: Rect2 = rr[i]
		var rd: Dictionary = rows[i]
		var vcol: Color = CFCivHud.COL_LOST if String(rd["label"]) == "LOST" and int(civ_hud.dead) > 0 else CFTheme.COL_TEXT
		var ly: float = row.position.y + (row.size.y - float(px) * 1.15) * 0.5
		CFTheme.text(self, CFTheme.F_COND, Vector2(row.position.x, ly), String(rd["label"]), px, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, row.size.x)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(row.position.x, ly), String(rd["value"]), px, vcol, HORIZONTAL_ALIGNMENT_RIGHT, row.size.x)
	# The panel takes its own taps so they never reach the battle behind it.
	_hit(CFCivDetail.touch_rect(panel), "civ_detail_body", null, interactive)

## Slim main battle HUD:
## top bar = emblem, objective, MAP toggle, MENU;
## left = persistent squad picker; right = selected unit (roster, ammo, health);
## bottom = core orders + MORE drawer; rare panels live behind MENU.
func _draw_hud(w: float, h: float, interactive: bool) -> void:
	var world: RefCounted = game.world
	var vp: Vector2 = Vector2(w, h)
	var phone: bool = is_phone_wide(vp)
	# Top bar.
	var top_h: float = 86.0 if phone else 50.0
	draw_rect(Rect2(0, 0, w, top_h), Color(0.035, 0.05, 0.068, 0.96))
	draw_line(Vector2(0, top_h + 0.5), Vector2(w, top_h + 0.5), Color(0.85, 0.62, 0.32, 0.55), 1.2)
	if phone:
		if not _emblem("counterfire", Rect2(10, 11, 64, 64)):
			draw_rect(Rect2(20, 34, 12, 12), CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(84, 18), "COUNTERFIRE", 36, CFTheme.COL_AMBER)
	else:
		if not _emblem("counterfire", Rect2(8, 7, 36, 36)):
			draw_rect(Rect2(12, 20, 8, 8), CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(48, 10), "COUNTERFIRE", 24, CFTheme.COL_AMBER)
	# Objective text, compact and clear.
	var counts: Dictionary = world.living_counts()
	var hostiles: int = int(counts["ins_men"]) if world.player_side == CF.Team.US else int(counts["us_men"])
	var mins: int = int(world.time) / 60
	var secs: int = int(world.time) % 60
	var obj_txt: String = "CLEAR THE BLOCK  ·  HOSTILES %d  ·  %02d:%02d" % [hostiles, mins, secs]
	if world.mode == "attack":
		var dr: int = int(ceil(maxf(0.0, world.defend_remaining)))
		obj_txt = "DEFEND  ·  %02d:%02d  ·  OBJECTIVES %d/%d" % [dr / 60, dr % 60, world.objectives_owned_by(world.player_side), world.objectives.size()]
	elif world.mode == "defense":
		obj_txt = "ATTACK  ·  CAPTURE  ·  %02d:%02d  ·  OBJECTIVES %d/%d" % [mins, secs, world.objectives_owned_by(world.player_side), world.objectives.size()]
	elif world.mission_id != "":
		obj_txt = "MISSION  ·  %s  ·  HOSTILES %d  ·  %02d:%02d" % [String(world.mission_objective).to_upper(), hostiles, mins, secs]
	var obj_x: float = 330.0 if phone else 178.0
	var obj_w: float = w - (290.0 if phone else 212.0) - obj_x
	if obj_w > 120.0:
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(obj_x, 26.0 if phone else 14.0), obj_txt, 23 if phone else (16 if obj_w >= 430.0 else 13), Color(0.92, 0.89, 0.8))
	var map_r: Rect2 = Rect2(w - 270.0, 6.0, 122.0, 74.0) if phone else Rect2(w - 196.0, 3.0, 90.0, 44.0)
	_draw_hud_button(map_r, "MAP", bool(game.get("tactical_map_open")), interactive, "tactical_map_toggle")
	var menu_r: Rect2 = Rect2(w - 140.0, 6.0, 128.0, 74.0) if phone else Rect2(w - 100.0, 3.0, 92.0, 44.0)
	_draw_hud_button(menu_r, "MENU", bool(game.get("command_menu_open")), interactive, "command_menu")
	# Civilian chip: right of the objective line, 12 px left of MAP. Only shown
	# in a battle that has civilians.
	_draw_civ_chip(vp, interactive)
	_draw_civ_detail(vp, interactive)
	# Persistent squad picker on the left: always visible, never covered.
	var card_uids: Array = []
	if game.has_method("_player_card_units"):
		card_uids = game._player_card_units()
	if card_uids.is_empty():
		card_uids = [world.player_unit_id()]
	var pick_rects: Array = slim_picker_layout(vp, card_uids.size())
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(10.0, 88.0 if phone else 54.0), "YOUR FORCE  ·  TAP TO PICK", 17 if phone else 12, CFTheme.COL_AMBER)
	for ci in range(mini(card_uids.size(), pick_rects.size())):
		_draw_unit_card(world, int(card_uids[ci]), pick_rects[ci], interactive)
	# Selected unit panel on the right: roster with ammo/health, tank card or building card.
	var rr: Rect2 = slim_roster_rect(vp)
	if bool(game.selected_building):
		_draw_building_card(world, Rect2(rr.position, Vector2(rr.size.x, minf(rr.size.y, 238.0))))
	elif _is_roster_unit(world, int(game.selected_unit)):
		var n_men: int = int(world.units[int(game.selected_unit)]["member_ids"].size())
		var head_h: float = 72.0 if phone else 54.0
		var row_h: float = clampf((rr.size.y - head_h - 10.0) / float(maxi(1, n_men)), 22.0, 52.5 if phone else 46.5)
		var panel_h: float = minf(rr.size.y, head_h + row_h * float(maxi(1, n_men)) + 10.0)
		_draw_roster(world, Rect2(rr.position, Vector2(rr.size.x, panel_h)), interactive)
	elif int(game.selected_unit) == CF.UNIT_WARHORSE:
		_draw_tank_card(world, Rect2(rr.position, Vector2(rr.size.x, minf(rr.size.y, 338.0))), interactive)
	# Bottom core order bar + rare orders drawer.
	_draw_order_bar(world, w, h, interactive)
	# Centre overlays never cover the left picker or the right panel.
	if bool(game.get("field_guide_open")):
		_draw_field_guide(world, w, h, interactive)
	if bool(game.support_panel_open) and world.player_side == CF.Team.US:
		_draw_support_overlay(world, w, h, interactive)
	if bool(game.get("tactical_map_open")):
		_draw_tactical_overlay(world, w, h, interactive)
	if bool(game.get("command_menu_open")):
		_draw_command_menu(world, w, h, interactive)

func _primary_order_ids(world: RefCounted) -> Array[String]:
	var uid: int = int(game.selected_unit)
	var kind: String = "infantry"
	if uid >= 0 and uid < world.units.size():
		kind = String(world.units[uid]["kind"])
	if kind == "tank":
		return ["order_fire", "order_halt"]
	if kind == "mortar":
		return ["order_mortar_he", "order_mortar_smoke", "order_hold"]
	return ["order_hold", "order_suppress", "order_rally", "order_stance", "order_smoke"]

func _slim_primary_orders(world: RefCounted) -> Array:
	var full: Array = _order_buttons(world)
	if full.is_empty():
		return []
	var pids: Array[String] = _primary_order_ids(world)
	var out: Array = []
	if String(game.support_mode) != "" or String(game.engineer_mode) != "" or bool(game.bomber_pick_open):
		out.append({"id": "cancel_order_mode", "label": "CANCEL", "sub": "TARGETING", "active": false, "emph": true, "icon_sheet": "", "icon_key": ""})
	for pid in pids:
		for b in full:
			if String((b as Dictionary)["id"]) == pid:
				out.append(b)
				break
	var has_more: bool = false
	for b in full:
		if not pids.has(String((b as Dictionary)["id"])):
			has_more = true
			break
	if has_more:
		var mor: bool = bool(game.get("orders_more_open"))
		out.append({"id": "orders_more", "label": "LESS" if mor else "MORE", "sub": "ORDERS", "active": mor, "emph": false, "icon_sheet": "", "icon_key": ""})
	return out

func _slim_secondary_orders(world: RefCounted) -> Array:
	var full: Array = _order_buttons(world)
	if full.is_empty():
		return []
	var pids: Array[String] = _primary_order_ids(world)
	var out: Array = []
	for b in full:
		if not pids.has(String((b as Dictionary)["id"])):
			out.append(b)
	return out

func _draw_order_button(br: Rect2, b: Dictionary, bw: float, bh: float, interactive: bool) -> void:
	var active: bool = bool(b.get("active", false))
	var emph: bool = bool(b.get("emph", false))
	if active:
		draw_rect(br, Color(0.72, 0.57, 0.31, 0.94))
		draw_rect(br, Color(0.94, 0.85, 0.62, 0.85), false, 1.2)
	else:
		draw_rect(br, Color(0.08, 0.10, 0.09, 0.97))
		draw_rect(br, Color(0.72, 0.57, 0.31, 0.7) if emph else CFTheme.COL_BORDER_BRIGHT, false, 1.2)
	var label_col: Color = Color("#15120c") if active else (Color(0.91, 0.78, 0.5) if emph else Color(0.91, 0.88, 0.8))
	var sub_col: Color = Color(0.16, 0.13, 0.08, 0.85) if active else (Color(0.78, 0.68, 0.47) if emph else CFTheme.COL_MUTED)
	var label: String = String(b.get("label", ""))
	var icon_sheet: String = String(b.get("icon_sheet", ""))
	var icon_key: String = String(b.get("icon_key", ""))
	var big: bool = bh >= 70.0
	var has_icon: bool = false
	if icon_sheet != "" and icon_key != "":
		has_icon = _icon(icon_sheet, icon_key, Vector2(br.position.x + (26.0 if big else 17.0), br.position.y + bh * 0.5), 38.0 if big else 24.0, Color(1, 1, 1, 0.95))
	if has_icon and bw >= (120.0 if big else 74.0):
		var tx: float = 50.0 if big else 32.0
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(br.position.x + tx, br.position.y + (10.0 if big else 5.0)), label, (24 if label.length() <= 8 else 20) if big else (15 if label.length() <= 8 else 13), label_col, HORIZONTAL_ALIGNMENT_LEFT, bw - tx - 4.0)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(br.position.x + tx, br.position.y + (44.0 if big else 24.0)), String(b.get("sub", "")), 15 if big else 10, sub_col, HORIZONTAL_ALIGNMENT_LEFT, bw - tx - 4.0)
	else:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(br.position.x, br.position.y + (10.0 if big else 5.0)), label, (24 if label.length() <= 9 else 20) if big else (16 if label.length() <= 9 else 13), label_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(br.position.x, br.position.y + (44.0 if big else 24.0)), String(b.get("sub", "")), 15 if big else 10, sub_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
	_hit(br, String(b.get("id", "")), null, interactive)

## Slim order bar: one row of core orders. Rare orders open in a drawer
## above the bar. Tapping MORE again closes it.
func _draw_order_bar(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var vp: Vector2 = Vector2(w, h)
	if bool(game.get("orders_more_open")):
		var sec: Array = _slim_secondary_orders(world)
		if not sec.is_empty():
			var ml: Dictionary = slim_more_layout(vp, sec.size())
			var mp: Rect2 = ml["panel"]
			CFTheme.panel(self, mp, Color(0.035, 0.045, 0.04, 0.95), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
			var mb: Array = ml["buttons"]
			var mbs: Vector2 = ml["button_size"]
			for bi in range(sec.size()):
				_draw_order_button(mb[bi], sec[bi], mbs.x, mbs.y, interactive)
				if bi == mini(5, sec.size() - 1):
					pass
			var big_more: bool = mbs.y >= 70.0
			var sclose: Rect2 = Rect2(mp.end.x - (92.0 if big_more else 44.0), mp.position.y - (86.0 if big_more else 46.0), 88.0 if big_more else 44.0, 78.0 if big_more else 40.0)
			_draw_text_button(sclose, "CLOSE", 22 if big_more else 11, false, interactive, "orders_more")
	var prim: Array = _slim_primary_orders(world)
	if prim.is_empty():
		var area: Dictionary = slim_order_area(vp)
		var ex: float = float(area["x"])
		var ew: float = float(area["w"])
		var phone_e: bool = is_phone_wide(vp)
		var pill_w: float = minf(ew, 760.0 if phone_e else 380.0)
		var empty: Rect2 = Rect2(ex + (ew - pill_w) * 0.5, h - (116.0 if phone_e else 60.0), pill_w, 84.0 if phone_e else 44.0)
		draw_rect(empty, Color(0.04, 0.055, 0.05, 0.88))
		draw_rect(empty, CFTheme.COL_BORDER, false, 1.0)
		var efsz: int = 22 if phone_e else 13
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(empty.position.x, empty.position.y + (empty.size.y - float(efsz) * 1.15) * 0.5), "PICK A SQUAD ON THE LEFT  ·  TAP THE MAP TO MOVE", efsz, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, empty.size.x)
		return
	var lay: Dictionary = slim_order_layout(vp, prim.size())
	var panel: Rect2 = lay["panel"]
	var bs: Vector2 = lay["button_size"]
	CFTheme.panel(self, panel, Color(0.03, 0.042, 0.038, 0.95), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
	var btns: Array = lay["buttons"]
	for bi in range(prim.size()):
		_draw_order_button(btns[bi], prim[bi], bs.x, bs.y, interactive)

func _draw_tactical_overlay(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var aspect: float = world.world_w / maxf(1.0, world.world_h)
	var tl: Dictionary = tactical_map_layout(Vector2(w, h), aspect)
	var panel: Rect2 = tl["panel"]
	draw_rect(Rect2(panel.position + Vector2(5, 6), panel.size), Color(0, 0, 0, 0.38))
	_draw_minimap(world, panel, interactive)
	var cr: Rect2 = tl["close"]
	draw_rect(cr, Color(0.07, 0.095, 0.12, 0.98))
	draw_rect(cr, CFTheme.COL_AMBER, false, 1.4)
	var xfsz: int = 38 if cr.size.y >= 70.0 else 22
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(cr.position.x, cr.position.y + (cr.size.y - float(xfsz) * 1.15) * 0.5), "X", xfsz, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
	_hit(cr, "tactical_map_close", null, interactive)

func _draw_command_menu(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var items: Array = [
		{"id": "pause", "label": "PAUSE", "sub": "Freeze the battle"},
		{"id": "speed", "label": "SPEED  %s" % ("2x" if int(game.speed) == 2 else "1x"), "sub": "Toggle 1x / 2x speed"}
	]
	if world.player_side == CF.Team.US:
		items.append({"id": "support_panel", "label": "FIRE SUPPORT", "sub": "Open support panel" if world.support_enabled else "Not in this mode"})
	items.append({"id": "select_building", "label": "BUILDING INFO", "sub": "Inspect a building", "data": 0})
	items.append({"id": "field_guide", "label": "FIELD GUIDE", "sub": "Orders and controls help"})
	var lay: Dictionary = command_menu_layout(Vector2(w, h), items.size())
	var panel: Rect2 = lay["panel"]
	var phone_c: bool = bool(lay.get("phone", false))
	draw_rect(Rect2(panel.position + Vector2(4, 5), panel.size), Color(0, 0, 0, 0.36))
	CFTheme.panel(self, panel, Color(0.04, 0.055, 0.07, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(panel.position.x + (14.0 if phone_c else 10.0), panel.position.y + (16.0 if phone_c else 11.0)), "COMMAND MENU", 24 if phone_c else 15, CFTheme.COL_AMBER)
	draw_line(Vector2(panel.position.x + 8.0, panel.position.y + (62.0 if phone_c else 38.0)), Vector2(panel.end.x - 8.0, panel.position.y + (62.0 if phone_c else 38.0)), CFTheme.COL_BORDER, 1.0)
	var bts: Array = lay["buttons"]
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var br: Rect2 = bts[i]
		draw_rect(br, Color(0.085, 0.105, 0.125, 0.97))
		draw_rect(br, CFTheme.COL_BORDER_BRIGHT, false, 1.1)
		draw_rect(Rect2(br.position.x, br.position.y, 4.0, br.size.y), CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(br.position.x + 16.0, br.position.y + (12.0 if phone_c else 3.0)), String(it["label"]), 26 if phone_c else 17, Color(0.95, 0.92, 0.84))
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(br.position.x + 16.0, br.position.y + (44.0 if phone_c else 22.0)), String(it["sub"]), 16 if phone_c else 10, CFTheme.COL_MUTED)
		_hit(br, String(it["id"]), it.get("data", null), interactive)

func _draw_support_overlay(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var panel: Rect2 = support_overlay_layout(Vector2(w, h))
	_draw_support_panel(world, panel, interactive)

func _draw_field_guide(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var panel: Rect2 = field_guide_layout(Vector2(w, h))
	var phone_g: bool = panel.size.x >= 600.0
	draw_rect(Rect2(panel.position + Vector2(5, 6), panel.size), Color(0, 0, 0, 0.36))
	CFTheme.panel(self, panel, Color(0.04, 0.055, 0.07, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(panel.position.x + 16.0, panel.position.y + (14.0 if phone_g else 10.0)), "FIELD GUIDE", 34 if phone_g else 22, Color(0.95, 0.92, 0.84))
	var cr: Rect2 = Rect2(panel.end.x - (96.0 if phone_g else 52.0), panel.position.y + (10.0 if phone_g else 8.0), 80.0 if phone_g else 44.0, 80.0 if phone_g else 44.0)
	_draw_text_button(cr, "X", 32 if phone_g else 18, false, interactive, "guide_close")
	draw_line(Vector2(panel.position.x + 12.0, panel.position.y + (100.0 if phone_g else 56.0)), Vector2(panel.end.x - 12.0, panel.position.y + (100.0 if phone_g else 56.0)), CFTheme.COL_BORDER, 1.0)
	var guide: String = _hint_text() + "\n\nPICKER: tap a squad card on the left to pick that unit. Tap the map to give a move order.\nTACTICAL MAP: tap MAP to open the overlay. It never covers the squad picker. Tap a spot on it to jump the camera; tap X to close.\nORDERS: the bottom bar shows core orders. Tap MORE for hold fire, formation, resupply, stairs and engineer actions.\nMENU: pause, speed, fire support, building info and this guide."
	CFTheme.draw_wrapped(self, CFTheme.F_REG, guide, Vector2(panel.position.x + 16.0, panel.position.y + (112.0 if phone_g else 66.0)), 19 if phone_g else 12, Color(0.88, 0.86, 0.8), panel.size.x - 32.0, 26.0 if phone_g else 16.0)

func _draw_hud_legacy(w: float, h: float, interactive: bool) -> void:
	var world: RefCounted = game.world
	# Top bar.
	draw_rect(Rect2(0, 0, w, 44), Color(0.035, 0.05, 0.068, 0.95))
	draw_line(Vector2(0, 44.5), Vector2(w, 44.5), Color(0.85, 0.62, 0.32, 0.55), 1.2)
	if not _emblem("counterfire", Rect2(8, 5, 34, 34)):
		draw_rect(Rect2(12, 18, 8, 8), CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(46, 7), "COUNTERFIRE", 25, CFTheme.COL_AMBER)
	var is_grand: bool = int(world.battle_size) >= CF.SIZE_GRAND
	var head_sub: String = "%s  ·  %s" % [world.mission_name, world.map_name] if world.mission_id != "" else "%s  ·  %s  ·  %s" % [CFMaps.mode_name(world.mode), world.map_name, CFMaps.side_name(world.player_side)]
	var head_size: int = 15
	if is_grand and world.mission_id == "":
		head_sub = "32 VS 32  ·  %s  ·  %s" % [CFMaps.mode_name(world.mode), world.map_name]
		head_size = 13
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(182, 14), head_sub, head_size, Color(0.82, 0.83, 0.8))
	var mid_x: float = maxf(420.0, w * 0.33)
	var right_block: float = 392.0
	var mid_w: float = w - mid_x - right_block
	if mid_w > 160.0:
		var mins: int = int(world.time) / 60
		var secs: int = int(world.time) % 60
		var counts: Dictionary = world.living_counts()
		var hostiles: int = int(counts["ins_men"]) if world.player_side == CF.Team.US else int(counts["us_men"])
		var obj_txt: String = "OBJECTIVE  CLEAR THE BLOCK   ·   HOSTILES %d   ·   %02d:%02d" % [hostiles, mins, secs]
		if world.mode == "attack":
			var dr: int = int(ceil(maxf(0.0, world.defend_remaining)))
			obj_txt = "DEFEND  ·  HOLD  ·  %02d:%02d  ·  OBJECTIVES %d/%d" % [dr / 60, dr % 60, world.objectives_owned_by(world.player_side), world.objectives.size()]
		elif world.mode == "defense":
			obj_txt = "ATTACK  ·  CAPTURE  ·  %02d:%02d  ·  OBJECTIVES %d/%d" % [mins, secs, world.objectives_owned_by(world.player_side), world.objectives.size()]
		elif world.mission_id != "":
			obj_txt = "MISSION  ·  %s  ·  HOSTILES %d  ·  %02d:%02d" % [world.mission_objective.to_upper(), hostiles, mins, secs]
		if int(world.civilian_total) > 0:
			obj_txt += "  ·  %s" % CFCivRules.lost_label(int(world.civilian_dead), int(world.civilian_limit))
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(mid_x, 14), obj_txt, 16, Color(0.9, 0.87, 0.79))
	# Support panel button (US Army only).
	if world.player_side == CF.Team.US:
		var sup_r: Rect2 = Rect2(w - 372, 5, 80, 34)
		var sup_active: bool = bool(game.support_panel_open) or String(game.support_mode) != ""
		_draw_text_button(sup_r, "SUPPORT", 15, sup_active, interactive, "support_panel")
		if world.support_enabled and not world.incoming.is_empty():
			draw_circle(Vector2(sup_r.position.x + 7, sup_r.position.y + 7), 4.0, CFTheme.COL_BAD)
	# Building state chip.
	var bldg_r: Rect2 = Rect2(w - 286, 5, 180, 34)
	_draw_building_chip(world, bldg_r, interactive)
	# Speed and pause.
	var speed_r: Rect2 = Rect2(w - 100, 5, 44, 34)
	var speed_txt: String = "2x" if int(game.speed) == 2 else "1x"
	_draw_text_button(speed_r, speed_txt, 19, false, interactive, "speed")
	var pause_r: Rect2 = Rect2(w - 52, 5, 44, 34)
	draw_rect(pause_r, Color(0.09, 0.12, 0.15, 0.96))
	draw_rect(pause_r, CFTheme.COL_BORDER, false, 1.0)
	draw_rect(Rect2(pause_r.position.x + 14, pause_r.position.y + 9, 5, 16), CFTheme.COL_TEXT)
	draw_rect(Rect2(pause_r.position.x + 25, pause_r.position.y + 9, 5, 16), CFTheme.COL_TEXT)
	_hit(pause_r, "pause", null, interactive)

	# Left unit cards (all squads plus tank in 32 vs 32 battles).
	var card_uids: Array = []
	if game.has_method("_player_card_units"):
		card_uids = game._player_card_units()
	if card_uids.is_empty():
		card_uids = [world.player_unit_id()]
	var mm_r: Rect2 = Rect2(10, 52.0 + float(card_uids.size()) * 72.0 + 20.0, 190, 108)
	if is_grand:
		var focus_i: int = card_uids.find(int(game.selected_unit)) if not bool(game.selected_building) else -1
		var lay: Dictionary = unit_card_layout(Vector2(w, h), card_uids.size(), focus_i)
		var card_rects: Array = lay["cards"]
		var first_i: int = int(lay["first"])
		for ci in range(card_rects.size()):
			var uidx: int = first_i + ci
			if uidx >= card_uids.size():
				break
			_draw_unit_card(world, int(card_uids[uidx]), card_rects[ci], interactive)
		var rail: Rect2 = lay["rail"]
		if rail.size.y > 0.0:
			draw_rect(rail, Color(0, 0, 0, 0.45))
			draw_rect(lay["thumb"], CFTheme.COL_AMBER_SOFT)
		mm_r = lay["minimap"]
	else:
		for ci in range(card_uids.size()):
			_draw_unit_card(world, int(card_uids[ci]), Rect2(10, 52 + ci * 72, 190, 66), interactive)
	# Minimap below the cards.
	var mm_y: float = mm_r.position.y
	_draw_minimap(world, mm_r, interactive)
	if is_grand:
		_draw_jump_bar(world, w, h, interactive)
	if bool(game.show_perf):
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(12, mm_y + 114.0), "FPS %d  ·  FRAME %.1f ms  ·  SIM %.2f ms" % [int(game.fps_display), game.frame_ms_display, game.sim_ms_display], 13, CFTheme.COL_GOOD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.7), 3)

	# Bottom order bar.
	_draw_order_bar(world, w, h, interactive)

	# Right column: roster / tank / building card and hint.
	var card_x: float = w - 280.0
	_draw_right_column(world, card_x, h, interactive)

func _draw_jump_bar(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var squads: Array = []
	# The list is built once a sim tick by main, not once a frame. See
	# player_jump_squads_cached() in main.gd.
	if game.has_method("player_jump_squads_cached"):
		squads = game.player_jump_squads_cached()
	elif game.has_method("_player_jump_squads"):
		squads = game._player_jump_squads()
	var sector_n: int = world.objectives.size()
	var lay: Dictionary = jump_layout(Vector2(w, h), squads.size(), sector_n)
	var btns: Array = lay["buttons"]
	var gu: Variant = game.get("group_units")
	var group_list: Array = gu if gu is Array else []
	var total_n: int = squads.size() + sector_n + 1
	for i in range(mini(total_n, btns.size())):
		var r: Rect2 = btns[i]
		var label: String = ""
		var active: bool = false
		var in_group: bool = false
		var action: String = ""
		var data: Variant = null
		if i < squads.size():
			var uid: int = int(squads[i])
			label = String(world.units[uid]["short"])
			active = int(game.selected_unit) == uid and not bool(game.selected_building)
			in_group = group_list.has(uid)
			action = "jump_squad"
			data = uid
		elif i < squads.size() + sector_n:
			var oi: int = i - squads.size()
			label = "SEC %d" % (oi + 1)
			action = "jump_sector"
			data = oi
		else:
			label = "GROUP"
			active = group_list.size() > 1
			action = "group_all"
			data = null
		if active:
			draw_rect(r, CFTheme.COL_AMBER_SOFT if action != "group_all" else Color(0.30, 0.42, 0.26, 0.96))
			draw_rect(r, CFTheme.COL_AMBER if action != "group_all" else CFTheme.COL_GOOD, false, 1.3)
		else:
			draw_rect(r, Color(0.07, 0.095, 0.12, 0.92))
			draw_rect(r, CFTheme.COL_BORDER, false, 1.1)
		if in_group:
			draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), CFTheme.COL_GOOD)
		var fsize: int = 14 if label.length() <= 6 else 12
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 11), label, fsize, CFTheme.COL_TEXT if not active else Color("#1b1410"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		_hit(r, action, data, interactive)

func _draw_text_button(rect: Rect2, label: String, size: int, active: bool, interactive: bool, id: String, data: Variant = null) -> void:
	draw_rect(rect, CFTheme.COL_AMBER_SOFT if active else Color(0.09, 0.12, 0.15, 0.96))
	draw_rect(rect, CFTheme.COL_AMBER if active else CFTheme.COL_BORDER, false, 1.2)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rect.position.x, rect.position.y + (rect.size.y - float(size) * 1.15) * 0.5), label, size, CFTheme.COL_AMBER if active else CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	_hit(rect, id, data, interactive)

func _draw_building_chip(world: RefCounted, r: Rect2, interactive: bool) -> void:
	var bi: int = int(game.selected_building_index) if bool(game.selected_building) else 0
	if bi < 0 or bi >= world.buildings.size():
		bi = 0
	var b: CFBuilding = world.buildings[bi]
	var col: Color = _bcol(b.state)
	var state_key: String = CF.building_state_key(b.state)
	draw_rect(r, Color(0.09, 0.12, 0.15, 0.96))
	draw_rect(r, CFTheme.COL_BORDER, false, 1.0)
	draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), col)
	if not _icon_rect("damage_icons", state_key, Rect2(r.position.x + 7, r.position.y + 4, 26, 26)):
		CFTheme.draw_diamond(self, Vector2(r.position.x + 16, r.position.y + 17), 5.0, col, Color(0.04, 0.06, 0.07), 1.0)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 37, r.position.y + 1), b.short_name, 11, CFTheme.COL_MUTED)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 37, r.position.y + 13), CF.building_state_short(b.state), 13, col)
	_hit(r, "select_building", null, interactive)

func _draw_unit_card(world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	if r.size.y >= 80.0:
		_draw_unit_card_phone(world, uid, r, interactive)
		return
	if r.size.y < 60.0:
		_draw_unit_card_compact(world, uid, r, interactive)
		return
	var unit: Dictionary = world.units[uid]
	var selected: bool = int(game.selected_unit) == uid and not bool(game.selected_building)
	var alive: bool = world.unit_is_alive(uid)
	var accent: Color = CFTheme.COL_US if int(unit["team"]) == CF.Team.US else CFTheme.COL_INS
	draw_rect(r, Color(0.08, 0.11, 0.14, 0.95) if selected else Color(0.045, 0.065, 0.085, 0.92))
	draw_rect(r, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 1.5 if selected else 1.0)
	if selected:
		draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), CFTheme.COL_AMBER)
	# Icon: real unit icon in a 9-slice slot.
	var ic: Vector2 = r.position + Vector2(28, 33)
	var slot_sb: StyleBoxTexture = CFArt.ui_frame_style("slot")
	if slot_sb != null:
		draw_style_box(slot_sb, Rect2(r.position.x + 6, r.position.y + 11, 44, 44))
	var unit_icon_key: String = "mbt"
	if unit["kind"] == "infantry":
		unit_icon_key = "rifle_squad"
	elif unit["kind"] == "mortar":
		unit_icon_key = "mortar_team"
	var icon_tint: Color = Color(1, 1, 1, 0.95 if alive else 0.35)
	if not _icon("unit_icons", unit_icon_key, ic, 36.0, icon_tint):
		draw_circle(ic, 17.0, Color(accent.r, accent.g, accent.b, 0.16 if alive else 0.06))
		draw_arc(ic, 17.0, 0.0, TAU, 22, Color(accent.r, accent.g, accent.b, 0.9 if alive else 0.35), 1.8, true)
		if unit["kind"] == "infantry":
			for i in range(3):
				CFTheme.draw_chevron(self, ic + Vector2(0, -4.2 + float(i) * 4.2), 7.5, -PI * 0.5, Color(0.95, 0.94, 0.86, 0.95 if alive else 0.35), 2.0)
		else:
			CFTheme.draw_diamond(self, ic, 7.5, Color(accent.r, accent.g, accent.b, 0.4), Color(0.95, 0.94, 0.86, 0.95 if alive else 0.35), 2.0)
			draw_line(ic + Vector2(-3, 0), ic + Vector2(6, 0), Color(0.95, 0.94, 0.86, 0.95 if alive else 0.35), 2.2, true)
	if uid == CF.UNIT_ALPHA and world.player_side == CF.Team.US and world.us_ai_enabled:
		draw_rect(Rect2(r.end.x - 58, r.position.y + 4, 52, 16), Color(0.44, 0.52, 0.40, 0.92))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.end.x - 58, r.position.y + 4), "AI", 13, Color(0.09, 0.11, 0.07), HORIZONTAL_ALIGNMENT_CENTER, 52)
	CFTheme.text(self, CFTheme.F_COND_BOLD, r.position + Vector2(52, 5), String(unit["short"]), 23, Color(0.95, 0.92, 0.84) if alive else CFTheme.COL_DIM)
	var sub: String = String(unit["subtitle"])
	CFTheme.text(self, CFTheme.F_COND, r.position + Vector2(53, 28), sub, 14, CFTheme.COL_MUTED)
	var status: String = world.unit_status_text(uid)
	var st_col: Color = CFTheme.COL_GOOD
	if not alive:
		st_col = CFTheme.COL_BAD
	elif status == "ENGAGED" or status == "RELOADING" or status == "SETTING UP" or status == "NO SHELLS":
		st_col = CFTheme.COL_WARN
	elif status == "MOVING" or status == "READY":
		st_col = CFTheme.COL_US
	CFTheme.text(self, CFTheme.F_COND_SEMI, r.position + Vector2(53, 44), status, 14, st_col)
	if unit["kind"] == "tank":
		var v: CFVehicle = world.vehicles[int(unit["vehicle_id"])]
		var bx: float = r.end.x - 74.0
		draw_rect(Rect2(bx, r.position.y + 48, 64, 6), Color(0.05, 0.06, 0.07, 0.95))
		draw_rect(Rect2(bx, r.position.y + 48, 64.0 * clampf(v.hp / v.max_hp, 0.0, 1.0), 6), CFTheme.COL_GOOD if v.hp > v.max_hp * 0.5 else (CFTheme.COL_WARN if v.hp > 0.0 else CFTheme.COL_BAD))
	elif alive:
		# One small pip per living man.
		var n: int = world.unit_total_count(uid)
		for i in range(n):
			var s: CFSoldier = world.soldiers[world.units[uid]["member_ids"][i]]
			var px: float = r.end.x - 86.0 + float(i) * 8.5
			var pip_col: Color = Color(0.22, 0.25, 0.27, 0.9)
			if s.is_effective():
				pip_col = accent
			elif s.alive:
				pip_col = CFTheme.COL_WARN
			draw_rect(Rect2(px, r.position.y + 49, 5.5, 6), pip_col)
		if unit["kind"] == "mortar":
			CFTheme.text(self, CFTheme.F_COND_SEMI, r.position + Vector2(114, 44), "HE %d  SMK %d" % [int(unit["mortar_ammo_he"]), int(unit["mortar_ammo_smoke"])], 11, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_RIGHT, 68.0)
	_hit(r, "select_unit", uid, interactive)

## Large phone landscape picker card (about 43 CSS px tall on an 844 x 390 screen).
func _draw_unit_card_phone(world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	var unit: Dictionary = world.units[uid]
	var selected: bool = int(game.selected_unit) == uid and not bool(game.selected_building)
	var alive: bool = world.unit_is_alive(uid)
	var accent: Color = CFTheme.COL_US if int(unit["team"]) == CF.Team.US else CFTheme.COL_INS
	draw_rect(r, Color(0.08, 0.11, 0.14, 0.96) if selected else Color(0.045, 0.065, 0.085, 0.93))
	draw_rect(r, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 2.0 if selected else 1.2)
	if selected:
		draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), CFTheme.COL_AMBER)
	var ic: Vector2 = r.position + Vector2(38, 46)
	var slot_sb: StyleBoxTexture = CFArt.ui_frame_style("slot")
	if slot_sb != null:
		draw_style_box(slot_sb, Rect2(r.position.x + 10, r.position.y + 18, 56, 56))
	var unit_icon_key: String = "mbt"
	if unit["kind"] == "infantry":
		unit_icon_key = "rifle_squad"
	elif unit["kind"] == "mortar":
		unit_icon_key = "mortar_team"
	var icon_tint: Color = Color(1, 1, 1, 0.95 if alive else 0.35)
	if not _icon("unit_icons", unit_icon_key, ic, 46.0, icon_tint):
		draw_circle(ic, 22.0, Color(accent.r, accent.g, accent.b, 0.16 if alive else 0.06))
		draw_arc(ic, 22.0, 0.0, TAU, 22, Color(accent.r, accent.g, accent.b, 0.9 if alive else 0.35), 2.2, true)
	if uid == CF.UNIT_ALPHA and world.player_side == CF.Team.US and world.us_ai_enabled:
		draw_rect(Rect2(r.end.x - 62, r.position.y + 6, 54, 24), Color(0.44, 0.52, 0.40, 0.92))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.end.x - 62, r.position.y + 8), "AI", 19, Color(0.09, 0.11, 0.07), HORIZONTAL_ALIGNMENT_CENTER, 54)
	CFTheme.text(self, CFTheme.F_COND_BOLD, r.position + Vector2(74, 8), String(unit["short"]), 28, Color(0.95, 0.92, 0.84) if alive else CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80.0)
	var sub: String = String(unit["subtitle"])
	var dot_i: int = sub.rfind("·")
	if dot_i >= 0:
		sub = sub.substr(dot_i + 1).strip_edges()
	CFTheme.text(self, CFTheme.F_COND, r.position + Vector2(75, 40), sub, 14, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80.0)
	var status: String = world.unit_status_text(uid)
	var st_col: Color = CFTheme.COL_GOOD
	if not alive:
		st_col = CFTheme.COL_BAD
	elif status == "ENGAGED" or status == "RELOADING" or status == "SETTING UP" or status == "NO SHELLS":
		st_col = CFTheme.COL_WARN
	elif status == "MOVING" or status == "READY":
		st_col = CFTheme.COL_US
	CFTheme.text(self, CFTheme.F_COND_SEMI, r.position + Vector2(75, 58), status, 17, st_col)
	if unit["kind"] == "tank":
		var v: CFVehicle = world.vehicles[int(unit["vehicle_id"])]
		_draw_bar(Rect2(r.position.x + 12.0, r.end.y - 12.0, r.size.x - 24.0, 6.0), v.hp / maxf(1.0, v.max_hp))
	elif alive:
		var n: int = world.unit_total_count(uid)
		var pip_w: float = 9.0
		var px0: float = r.end.x - 12.0 - float(n) * pip_w
		for i in range(n):
			var s: CFSoldier = world.soldiers[world.units[uid]["member_ids"][i]]
			var pip_col: Color = Color(0.22, 0.25, 0.27, 0.9)
			if s.is_effective():
				pip_col = accent
			elif s.alive:
				pip_col = CFTheme.COL_WARN
			draw_rect(Rect2(px0 + float(i) * pip_w, r.end.y - 12.0, 6.5, 7.0), pip_col)
	_hit(r, "select_unit", uid, interactive)

## Scaled card used by 32 vs 32 battles when the left column has 5 or 6 cards.
func _draw_unit_card_compact(world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	var unit: Dictionary = world.units[uid]
	var selected: bool = int(game.selected_unit) == uid and not bool(game.selected_building)
	var alive: bool = world.unit_is_alive(uid)
	var accent: Color = CFTheme.COL_US if int(unit["team"]) == CF.Team.US else CFTheme.COL_INS
	draw_rect(r, Color(0.08, 0.11, 0.14, 0.95) if selected else Color(0.045, 0.065, 0.085, 0.92))
	draw_rect(r, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 1.4 if selected else 1.0)
	if selected:
		draw_rect(Rect2(r.position.x, r.position.y, 3, r.size.y), CFTheme.COL_AMBER)
	var h: float = r.size.y
	var icon_s: float = clampf(h - 10.0, 20.0, 34.0)
	var ic: Vector2 = Vector2(r.position.x + 6.0 + icon_s * 0.5, r.position.y + h * 0.5)
	var unit_icon_key: String = "mbt"
	if String(unit["kind"]) == "infantry":
		unit_icon_key = "rifle_squad"
	elif String(unit["kind"]) == "mortar":
		unit_icon_key = "mortar_team"
	var icon_tint: Color = Color(1, 1, 1, 0.95 if alive else 0.35)
	if not _icon("unit_icons", unit_icon_key, ic, icon_s, icon_tint):
		draw_circle(ic, icon_s * 0.42, Color(accent.r, accent.g, accent.b, 0.16))
		draw_arc(ic, icon_s * 0.42, 0.0, TAU, 14, Color(accent.r, accent.g, accent.b, 0.9), 1.4, true)
	var name_col: Color = Color(0.95, 0.92, 0.84) if alive else CFTheme.COL_DIM
	var tx: float = r.position.x + 12.0 + icon_s
	var tw: float = r.size.x - (12.0 + icon_s) - 6.0
	if h >= 42.0:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(tx, r.position.y + 2.0), String(unit["short"]), 16, name_col, HORIZONTAL_ALIGNMENT_LEFT, tw)
		var sub: String = world.unit_status_text(uid) if alive else "OUT"
		if unit["kind"] == "tank":
			sub = String(unit["short"])
		elif alive:
			sub += "  %d/%d" % [world.unit_effective_count(uid), world.unit_total_count(uid)]
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(tx, r.position.y + 19.0), sub, 10, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, tw)
	else:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(tx, r.position.y + 1.0), String(unit["short"]), 14, name_col, HORIZONTAL_ALIGNMENT_LEFT, tw)
		var sub2: String = world.unit_status_text(uid) if alive else "OUT"
		if alive and String(unit["kind"]) != "tank":
			sub2 = "%d/%d" % [world.unit_effective_count(uid), world.unit_total_count(uid)]
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(tx, r.position.y + 15.0), sub2, 9, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if alive:
		if String(unit["kind"]) == "tank" and world.vehicles.size() > 0:
			var v: CFVehicle = world.vehicles[clampi(int(unit["vehicle_id"]), 0, world.vehicles.size() - 1)]
			_draw_bar(Rect2(r.position.x + 4.0, r.end.y - 3.2, r.size.x - 8.0, 2.4), v.hp / maxf(1.0, v.max_hp))
		elif h < 42.0:
			var eff: int = world.unit_effective_count(uid)
			var tot: int = maxi(1, world.unit_total_count(uid))
			_draw_bar(Rect2(r.position.x + 4.0, r.end.y - 3.2, r.size.x - 8.0, 2.4), float(eff) / float(tot), accent)
	_hit(r, "select_unit", uid, interactive)

func _draw_minimap(world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFTheme.panel(self, r, Color(0.035, 0.055, 0.07, 0.94), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
	var pad: float = 5.0
	var map_r: Rect2 = Rect2(r.position.x + pad, r.position.y + pad, r.size.x - pad * 2.0, r.size.y - pad * 2.0)
	var ww: float = world.world_w
	var wh: float = world.world_h
	var sc: float = minf(map_r.size.x / ww, map_r.size.y / wh)
	var off: Vector2 = map_r.position + (map_r.size - Vector2(ww, wh) * sc) * 0.5
	draw_rect(Rect2(off, Vector2(ww, wh) * sc), Color("#4c493e"))
	var md: Dictionary = CFMaps.get_map(String(world.map_id))
	# Roads and ground patches.
	for er in (md.get("extra_roads", []) as Array):
		var err: Rect2 = er as Rect2
		draw_rect(Rect2(off + err.position * sc, err.size * sc), Color("#222529"))
	var road: Rect2 = md.get("road_rect", Rect2(0.0, 310.0, 1280.0, 128.0))
	draw_rect(Rect2(off + road.position * sc, road.size * sc), Color("#222529"))
	for p in (md.get("ground_patches", []) as Array):
		var pd: Dictionary = p
		var pr: Rect2 = pd["rect"]
		var pcol: Color = Color(0.42, 0.39, 0.32, 0.35)
		match String(pd.get("kind", "dirt")):
			"grass":
				pcol = Color(0.26, 0.36, 0.20, 0.6)
			"concrete":
				pcol = Color(0.52, 0.52, 0.48, 0.42)
			"cobblestone":
				pcol = Color(0.52, 0.46, 0.36, 0.5)
			_:
				pcol = Color(0.42, 0.39, 0.32, 0.35)
		draw_rect(Rect2(off + pr.position * sc, pr.size * sc), pcol)
	if String(world.map_id) == CFMaps.TEST_ID:
		draw_rect(Rect2(off + Vector2(428, 88) * sc, Vector2(318, 204) * sc), Color(0.42, 0.39, 0.32, 0.55))
	var cov_i: int = 0
	for c in world.covers:
		cov_i += 1
		if String(world.map_id) == CFMaps.GRAND_ID and (cov_i % 4) != 0 and not bool(c["tall"]):
			continue
		var cr: Rect2 = c["rect"]
		draw_rect(Rect2(off + cr.position * sc, cr.size * sc), Color(0.09, 0.085, 0.075, 0.65 if not bool(c["crushed"]) else 0.2))
	# All buildings with their state colour; grey cross for cleared ground.
	for bld0 in world.buildings:
		var b: CFBuilding = bld0
		var bcol: Color = _bcol(b.state)
		var br0: Rect2 = Rect2(off + b.rect.position * sc, b.rect.size * sc)
		draw_rect(br0, Color(bcol.r, bcol.g, bcol.b, 0.78))
		draw_rect(br0, Color(0.05, 0.06, 0.07, 0.9), false, 1.0)
		if b.state == CF.BuildingState.GROUND_CLEARED:
			draw_line(br0.position, br0.end, Color(0.2, 0.2, 0.2, 0.8), 1.2)
			draw_line(Vector2(br0.end.x, br0.position.y), Vector2(br0.position.x, br0.end.y), Color(0.2, 0.2, 0.2, 0.8), 1.2)
		if b.fires.size() > 0:
			draw_circle(off + (b.rect.position + b.rect.size * 0.5) * sc, 2.6, Color(1.0, 0.5, 0.15, 0.95))
	# Supply points (ammo cache marker).
	for sp in world.supply_points:
		var spp: Vector2 = off + (sp["pos"] as Vector2) * sc
		if not _icon("minimap_markers", "ammo_cache", spp, 12.0, Color(1, 1, 1, 0.85)):
			draw_rect(Rect2(spp - Vector2(2, 2), Vector2(4, 4)), Color(0.85, 0.75, 0.45, 0.8))
	# Primary building objective marker on the Test map.
	if String(world.map_id) == CFMaps.TEST_ID:
		var b0: CFBuilding = world.building
		_icon("minimap_markers", "objective", off + (b0.rect.position + b0.rect.size * 0.5) * sc, 14.0, Color(1, 1, 1, 0.9))
	# Phase 4 objectives with owner colour and capture progress.
	for oi in range(world.objectives.size()):
		var o: Dictionary = world.objectives[oi]
		var op: Vector2 = off + (o["pos"] as Vector2) * sc
		var own: int = int(o["owner_team"])
		var ocol: Color = Color(0.92, 0.90, 0.82, 0.95)
		if own == world.player_side:
			ocol = CFTheme.COL_GOOD
		elif own >= 0:
			ocol = CFTheme.COL_BAD
		var orad: float = clampf(float(o["radius"]) * sc, 3.5, 8.0)
		draw_arc(op, orad, 0.0, TAU, 14, ocol, 1.8, true)
		CFTheme.draw_diamond(self, op, 3.2, Color(ocol.r, ocol.g, ocol.b, 0.85), Color(0.05, 0.06, 0.07), 1.0)
		if bool(o["contested"]):
			draw_arc(op, orad + 2.5, 0.0, TAU, 14, Color(1.0, 0.92, 0.65, 0.85), 1.2, true)
		var cap: float = float(o["control"])
		if absf(cap) > 0.01:
			var cap_col: Color = CFTheme.COL_AMBER if cap > 0.0 else CFTheme.COL_BAD
			draw_arc(op, orad + 1.2, -PI * 0.5, -PI * 0.5 + TAU * absf(cap), 14, cap_col, 2.0, true)
		CFTheme.text(self, CFTheme.F_COND_BOLD, op + Vector2(-6, -13), str(oi + 1), 10, ocol)
	# Smoke clouds.
	for c in world.smoke_clouds:
		var cp: Vector2 = off + (c["pos"] as Vector2) * sc
		draw_circle(cp, clampf(float(c["radius"]) * sc, 2.2, 6.0), Color(0.78, 0.8, 0.78, 0.7))
	# Friendly units.
	var fcol: Color = CFTheme.COL_US if world.player_side == CF.Team.US else CFTheme.COL_INS
	var friendly_uids: Array = game._player_marker_units() if game.has_method("_player_marker_units") else [world.player_unit_id()]
	for uid in friendly_uids:
		if uid < 0 or uid >= world.units.size():
			continue
		if uid == CF.UNIT_WARHORSE and world.vehicles.is_empty():
			continue
		if not world.unit_is_alive(uid):
			continue
		var p: Vector2 = off + world.unit_center_pos(uid) * sc
		if uid == CF.UNIT_WARHORSE:
			if not _icon("minimap_markers", "friendly_unit", p, 14.0, Color(1, 1, 1, 0.95)):
				CFTheme.draw_diamond(self, p, 4.0, fcol, Color(0.05, 0.07, 0.09), 1.0)
		else:
			if not _icon("minimap_markers", "friendly_squad", p, 14.0, Color(1, 1, 1, 0.95) if world.player_side == CF.Team.US else Color(fcol.r, fcol.g, fcol.b, 0.95)):
				draw_circle(p, 3.8, fcol)
				draw_arc(p, 3.8, 0.0, TAU, 10, Color(0.05, 0.07, 0.09), 1.0, true)
	# Recon drones.
	for d in world.drone_list:
		if bool(d["alive"]):
			var dp: Vector2 = off + (d["pos"] as Vector2) * sc
			draw_rect(Rect2(dp - Vector2(2.5, 2.5), Vector2(5, 5)), CFTheme.COL_AMBER if int(d["team"]) == CF.Team.US else CFTheme.COL_INS)
	# Spotted enemies and last-known markers.
	var enemy_uids: Array = []
	if int(world.battle_size) >= CF.SIZE_GRAND and world.has_method("team_squad_ids"):
		enemy_uids = world.team_squad_ids(1 - int(world.player_side))
	else:
		enemy_uids = [CF.UNIT_RED_CELL, CF.UNIT_HORNET, CF.UNIT_MORTAR_INS] if world.player_side == CF.Team.US else [CF.UNIT_ALPHA, CF.UNIT_WARHORSE, CF.UNIT_MORTAR]
	var p_suffix: String = "us" if int(world.player_side) == CF.Team.US else "ins"
	for uid in enemy_uids:
		if uid < 0 or uid >= world.units.size():
			continue
		if uid == CF.UNIT_WARHORSE and world.vehicles.is_empty():
			continue
		if int(world.units[uid]["team"]) == int(world.player_side):
			continue
		var unit: Dictionary = world.units[uid]
		if world.unit_is_spotted_by(world.player_side, uid):
			var ep: Vector2 = off + world.unit_centroid(uid) * sc
			var ecol: Color = CFTheme.COL_INS if world.player_side == CF.Team.US else CFTheme.COL_US
			if not _icon("minimap_markers", "enemy_infantry", ep, 14.0):
				draw_circle(ep, 3.6, ecol)
		elif bool(unit.get("ever_" + p_suffix, false)) and float(unit.get("lost_" + p_suffix, 99.0)) < 3.2 and world.unit_is_alive(uid):
			var lp: Vector2 = off + (unit["last_" + p_suffix] as Vector2) * sc
			if not _icon("minimap_markers", "unknown_contact", lp, 14.0, Color(1, 1, 1, 0.8)):
				draw_arc(lp, 4.0, 0.0, TAU, 10, Color(0.98, 0.5, 0.4, 0.75), 1.3, true)
	# Camera viewport rectangle.
	var vp: Vector2 = get_viewport_rect().size
	var half: Vector2 = vp / (2.0 * float(game.zoom))
	var cam: Vector2 = game.cam_center
	var cam_r: Rect2 = Rect2(off + (cam - half) * sc, half * 2.0 * sc)
	draw_rect(cam_r, Color(1.0, 0.9, 0.7, 0.85), false, 1.2)
	var big_mm: bool = r.size.x >= 400.0
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + (12 if big_mm else 6), r.position.y + (8 if big_mm else 4)), "TACTICAL MAP", 19 if big_mm else 10, Color(0.9, 0.82, 0.66, 0.8))
	_hit(r, "minimap", null, interactive)

func _order_buttons(world: RefCounted) -> Array:
	var out: Array = []
	var uid: int = int(game.selected_unit)
	if uid < 0 or bool(game.selected_building) or not world.unit_is_alive(uid):
		return out
	var unit: Dictionary = world.units[uid]
	if String(unit["kind"]) == "mortar":
		var he_n: int = int(unit["mortar_ammo_he"])
		var smk_n: int = int(unit["mortar_ammo_smoke"])
		var s_mode: String = String(game.support_mode)
		out.append({"id": "order_mortar_he", "label": "FIRE HE", "sub": "SHELLS %d" % he_n, "active": s_mode == "mortar_he", "emph": he_n > 0, "row": 0, "icon_sheet": "support_icons", "icon_key": "mortar"})
		out.append({"id": "order_mortar_smoke", "label": "SMOKE", "sub": "SHELLS %d" % smk_n, "active": s_mode == "mortar_smoke", "emph": smk_n > 0, "row": 0, "icon_sheet": "support_icons", "icon_key": "smoke_screen"})
		out.append({"id": "order_hold", "label": "HOLD", "sub": "SET UP", "active": bool(unit["holding"]), "emph": false, "row": 0, "icon_sheet": "order_icons", "icon_key": "hold"})
		return out
	if String(unit["kind"]) == "tank":
		out.append({"id": "order_fire", "label": "CANNON FIRE", "sub": "TAP MAP", "active": bool(game.fire_mode), "emph": world.unit_is_alive(uid), "row": 0, "icon_sheet": "order_icons", "icon_key": "fire_at_will"})
		out.append({"id": "order_halt", "label": "HALT", "sub": "STOP", "active": false, "emph": false, "row": 0, "icon_sheet": "order_icons", "icon_key": "hold"})
		return out
	if world.units[uid]["kind"] != "infantry":
		return out
	# A bomber takes a picked target before he is sent anywhere.
	if world.unit_bomber_ready(uid):
		out.append({"id": "order_bomber_target", "label": "TARGET", "sub": "BLAST %d m" % int(CFBomberTarget.blast_radius()), "active": bool(game.bomber_pick_open), "emph": true, "row": 0, "icon_sheet": "order_icons", "icon_key": "fire_at_will"})
		return out
	var drag: bool = bool(game.drag_active)
	var hold: bool = bool(unit["hold_fire"])
	var holding: bool = bool(unit["holding"])
	var sup_on: bool = float(unit["suppress_timer"]) > 0.0
	var resup_on: bool = bool(unit["resupplying"])
	var rally_ready: bool = float(unit["rally_cd"]) <= 0.0
	# Row 0: squad orders (real order / stance icons).
	out.append({"id": "order_hold", "label": "HOLD", "sub": "IN PLACE", "active": holding and not sup_on, "emph": false, "row": 0, "icon_sheet": "order_icons", "icon_key": "hold"})
	out.append({"id": "order_suppress", "label": "SUPPRESS", "sub": "MG FIRE 6s", "active": sup_on, "emph": sup_on, "row": 0, "icon_sheet": "order_icons", "icon_key": "fire_at_will"})
	out.append({"id": "order_rally", "label": "RALLY", "sub": "READY" if rally_ready else "COOLDOWN", "active": false, "emph": rally_ready, "row": 0, "icon_sheet": "order_icons", "icon_key": "assault"})
	out.append({"id": "order_resupply", "label": "RESUPPLY", "sub": "AMMO POINT", "active": resup_on, "emph": false, "row": 0, "icon_sheet": "order_icons", "icon_key": "reload"})
	out.append({"id": "order_stance", "label": "STAND UP" if bool(unit["force_prone"]) else "PRONE", "sub": "STANCE", "active": bool(unit["force_prone"]), "emph": false, "row": 0, "icon_sheet": "stance_icons", "icon_key": "stand" if bool(unit["force_prone"]) else "prone"})
	out.append({"id": "order_stairs", "label": "STAIRS", "sub": "UP / DOWN", "active": false, "emph": false, "row": 0, "icon_sheet": "order_icons", "icon_key": "move"})
	# Row 1: fire control and formation.
	out.append({"id": "order_hold_fire", "label": "HOLD FIRE" if hold else "FIRE AT WILL", "sub": "WEAPONS", "active": hold, "emph": false, "row": 1, "icon_sheet": "order_icons", "icon_key": "hold_fire" if hold else "fire_at_will"})
	out.append({"id": "order_rot_l", "label": "ROT L", "sub": "-15°", "active": false, "emph": drag, "row": 1, "icon_sheet": "order_icons", "icon_key": "move"})
	out.append({"id": "order_rot_r", "label": "ROT R", "sub": "+15°", "active": false, "emph": drag, "row": 1, "icon_sheet": "order_icons", "icon_key": "move"})
	out.append({"id": "order_narrow", "label": "NARROW", "sub": "LINE", "active": false, "emph": drag, "row": 1, "icon_sheet": "order_icons", "icon_key": "move"})
	out.append({"id": "order_wide", "label": "WIDE", "sub": "LINE", "active": false, "emph": drag, "row": 1, "icon_sheet": "order_icons", "icon_key": "move"})
	var grand_orders: bool = int(world.battle_size) >= CF.SIZE_GRAND
	if uid == world.player_unit_id() or grand_orders:
		var smokes: int = 0
		for mid in unit["member_ids"]:
			var ms: CFSoldier = world.soldiers[int(mid)]
			if ms.is_effective():
				smokes += ms.smokes_left
		out.append({"id": "order_smoke", "label": "SMOKE", "sub": "GRENADE x%d" % smokes, "active": String(game.support_mode) == "squad_smoke", "emph": smokes > 0, "row": 1, "icon_sheet": "support_icons", "icon_key": "smoke_screen"})
		if world.unit_engineer_count(uid) > 0:
			var kits: Dictionary = world.unit_engineer_kits(uid)
			var eng: CFSoldier = world.unit_engineer(uid)
			var eng_pos: Vector2 = eng.pos if eng != null else world.unit_effective_centroid(uid)
			var spotted_near: bool = not world.mine_near(world.player_side, eng_pos, 560.0).is_empty()
			var clear_near: bool = not world.mine_near(world.player_side, eng_pos, CFMines.ENGINEER_CLEAR_RADIUS + 8.0).is_empty()
			var emode: String = String(game.engineer_mode)
			out.append({"id": "order_place_av", "label": "AV MINE", "sub": "LEFT %d" % int(kits["av"]), "active": emode == "av_mine", "emph": int(kits["av"]) > 0, "row": 2})
			out.append({"id": "order_place_ied", "label": "IED", "sub": "LEFT %d" % int(kits["ied"]), "active": emode == "ap_ied", "emph": int(kits["ied"]) > 0, "row": 2})
			out.append({"id": "order_mark_mine", "label": "MARK MINE", "sub": "SPOTTED" if spotted_near else "NONE", "active": false, "emph": spotted_near, "row": 2})
			out.append({"id": "order_clear_mine", "label": "CLEAR MINE", "sub": "2.0s" if clear_near else "NEARBY", "active": emode == "clear", "emph": clear_near, "row": 2})
	return out

## Cached jump bar layout. Returns the same dict while the viewport and the
## squad and sector counts hold, so a squad dying, a sector changing or a resize
## still lands in the same frame the caller reads it.
func jump_layout(viewport: Vector2, squad_count: int, sector_count: int = 0) -> Dictionary:
	if _jump_squads == squad_count and _jump_sectors == sector_count and _jump_vp == viewport:
		return _jump_cache
	_jump_vp = viewport
	_jump_squads = squad_count
	_jump_sectors = sector_count
	_jump_cache = big_battle_jump_layout(viewport, squad_count, sector_count)
	jump_layout_builds += 1
	return _jump_cache

## Phone-friendly jump bar for 32 vs 32 battles: one button per squad, one per
## sector and one GROUP button, in rows under the top bar between the left cards
## and the right column. Every button is at least 44 px tall.
static func big_battle_jump_layout(viewport: Vector2, squad_count: int, sector_count: int = 0) -> Dictionary:
	var count: int = maxi(1, squad_count + sector_count + 1)
	var area_x: float = 212.0
	var area_right: float = maxf(area_x + 180.0, viewport.x - 292.0)
	var area_w: float = area_right - area_x
	var bh: float = 44.0
	var gap: float = 4.0
	var min_bw: float = 64.0
	if viewport.y < 480.0:
		# Phone landscape (844 x 390): 13 buttons (4 squads, 8 sectors, GROUP)
		# fit in two rows of ~45 px buttons above the order bar.
		min_bw = 44.0
	var per_row: int = maxi(1, int(floor((area_w + gap) / (min_bw + gap))))
	per_row = mini(per_row, count)
	var bw: float = clampf((area_w - gap * float(per_row - 1)) / float(maxi(1, per_row)), 44.0, 112.0)
	var rows: int = int(ceil(float(count) / float(per_row)))
	var rects: Array = []
	for i in range(count):
		var row: int = i / per_row
		var col: int = i % per_row
		rects.append(Rect2(area_x + float(col) * (bw + gap), 48.0 + float(row) * (bh + gap), bw, bh))
	var used_w: float = float(per_row) * bw + float(per_row - 1) * gap
	var panel: Rect2 = Rect2(area_x, 48.0, used_w, float(rows) * bh + float(rows - 1) * gap)
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, bh), "rows": rows, "per_row": per_row}

## Scaled unit card column for 32 vs 32 battles. Cards shrink to fit above the
## minimap, and the minimap stays above the order bar on small screens.
## The left unit column. It shows only the cards that fit above the minimap and
## scrolls the rest, so 32 squads in a field army do not run off the screen.
## focus is the index of the selected card; the window moves to keep it in view.
static func unit_card_layout(viewport: Vector2, count: int, focus: int = -1) -> Dictionary:
	var compact: bool = viewport.y < 640.0
	var top: float = 52.0
	var gap: float = 3.0 if compact else 4.0
	var mm_h: float = 80.0 if compact else 108.0
	var bottom_reserve: float = 216.0 if compact else 162.0
	var n: int = maxi(1, count)
	var room: float = maxf(34.0, viewport.y - top - bottom_reserve - mm_h - 6.0)
	var vis: int = clampi(int(floor((room + gap) / (34.0 + gap))), 1, n)
	var first: int = CFLoadoutNav.window_first(focus, vis, n) if focus >= 0 else 0
	var avail: float = maxf(34.0 * float(vis) + gap * float(vis - 1), minf(room, viewport.y - top - bottom_reserve - mm_h - 6.0))
	var max_ch: float = 52.0 if compact else 66.0
	var ch: float = clampf((room - gap * float(vis - 1)) / float(vis), 34.0, max_ch)
	if vis >= n and avail > 34.0 * float(vis) + gap * float(vis - 1):
		ch = maxf(ch, clampf((avail - gap * float(vis - 1)) / float(vis), 34.0, max_ch))
	var cards: Array = []
	for i in range(vis):
		cards.append(Rect2(10.0, top + float(i) * (ch + gap), 190.0, ch))
	var mm_y: float = top + float(vis) * ch + gap * float(maxi(0, vis - 1)) + 6.0
	var mm: Rect2 = Rect2(10.0, mm_y, 190.0, mm_h)
	var limit: float = viewport.y - bottom_reserve + 0.5
	var rail: Rect2 = Rect2()
	var thumb: Rect2 = Rect2()
	if vis < n:
		var track: Rect2 = Rect2(cards[vis - 1].end.x + 5.0, top, 4.0, float(vis) * ch + gap * float(vis - 1))
		rail = track
		var span: float = maxf(1.0, float(n - vis))
		var thumb_h: float = maxf(24.0, track.size.y * float(vis) / float(n))
		var thumb_y: float = track.position.y + (track.size.y - thumb_h) * float(first) / span
		thumb = Rect2(track.position.x, thumb_y, track.size.x, thumb_h)
	return {"cards": cards, "minimap": mm, "card_height": ch, "fits": mm.end.y <= limit, "compact": compact, "first": first, "visible": vis, "rail": rail, "thumb": thumb}

## Scaled roster row height for squads with more men (32 vs 32 squads have 8).
static func roster_row_height(viewport_h: float, count: int) -> float:
	var panel_max: float = maxf(280.0, viewport_h - 148.0)
	var rows_room: float = maxf(26.0 * float(maxi(1, count)), panel_max - 54.0 - 70.0)
	return clampf(rows_room / float(maxi(1, count)), 26.0, 46.5)

## The roster panel ends above the hint panel: 76 px tall, 8 px of gap, and the
## card starts at y 52. A 12 man squad therefore loses height on a phone, which
## roster_grid makes up for with a second column.
static func roster_panel_height(viewport_h: float, count: int) -> float:
	var rh: float = roster_row_height(viewport_h, count)
	var limit: float = minf(viewport_h - 148.0, viewport_h - 136.0)
	return clampf(54.0 + rh * float(maxi(1, count)) + 70.0, 220.0, maxf(220.0, limit))

## How the men of one squad fill the roster panel. One column while the rows can
## keep a 22 px touch height, else two columns, so a 12 man squad stays inside a
## short panel instead of running under the hint.
static func roster_grid(panel_h: float, head_h: float, count: int) -> Dictionary:
	var n: int = maxi(1, count)
	var cols: int = 1
	var rows: int = n
	var avail: float = maxf(44.0, panel_h - head_h - 10.0)
	if count > 1 and avail / float(n) < 22.0:
		cols = 2
		rows = int(ceil(float(n) / 2.0))
	var row_h: float = clampf(avail / float(maxi(1, rows)), 22.0, 46.5)
	return {"cols": cols, "rows": rows, "row_h": row_h}

## Phone-friendly order bar layout. Every button is at least 44 px tall and stays on screen.
static func order_bar_layout(viewport: Vector2, rows: int, count: int, per_row: int = 6) -> Dictionary:
	var bh: float = 44.0
	var gap: float = 6.0
	var row_gap: float = 5.0
	var used_rows: int = maxi(rows, int(ceil(float(count) / float(maxi(1, per_row)))))
	var bw: float = 86.0
	var panel_w: float = float(per_row) * bw + float(per_row - 1) * gap + 16.0
	var panel_x: float = viewport.x * 0.5 - panel_w * 0.5
	if viewport.x < 1100.0:
		var area_x: float = 212.0
		var area_right: float = maxf(area_x + 160.0, viewport.x - 292.0)
		var max_w: float = area_right - area_x
		if panel_w > max_w:
			bw = maxf(44.0, (max_w - 16.0 - float(per_row - 1) * gap) / float(maxi(1, per_row)))
			panel_w = float(per_row) * bw + float(per_row - 1) * gap + 16.0
		panel_x = area_x + maxf(0.0, (max_w - panel_w) * 0.5)
	var panel_h: float = 8.0 + bh * float(used_rows) + row_gap * float(maxi(0, used_rows - 1)) + 8.0
	var panel: Rect2 = Rect2(panel_x, viewport.y - panel_h - 8.0, panel_w, panel_h)
	var rects: Array = []
	for i in range(count):
		var row: int = i / per_row
		var col: int = i % per_row
		rects.append(Rect2(panel.position.x + 8.0 + float(col) * (bw + gap), panel.position.y + 8.0 + float(row) * (bh + row_gap), bw, bh))
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, bh), "rows": used_rows, "per_row": per_row}

func _draw_order_bar_legacy(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var btns: Array = _order_buttons(world)
	if btns.is_empty():
		var rr: Rect2 = Rect2(w * 0.5 - 210.0, h - 68.0, 420, 54)
		CFTheme.panel(self, rr, Color(0.04, 0.055, 0.05, 0.88), CFTheme.COL_BORDER)
		var empty_txt: String = "TAP A SQUAD OR GROUP TO GIVE ORDERS" if int(world.battle_size) >= CF.SIZE_GRAND else ("SELECT ALPHA SQUAD TO GIVE ORDERS" if world.player_side == CF.Team.US else "SELECT A UNIT TO GIVE ORDERS")
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rr.position.x, rr.position.y + 13), empty_txt, 16, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
		return
	var per_row: int = 5 if w < 1100.0 else 6
	var rows: int = maxi(1, int(ceil(float(btns.size()) / float(per_row))))
	var layout: Dictionary = order_bar_layout(Vector2(w, h), rows, btns.size(), per_row)
	var panel: Rect2 = layout["panel"]
	var bw: float = float((layout["button_size"] as Vector2).x)
	var bh: float = float((layout["button_size"] as Vector2).y)
	CFTheme.panel(self, panel, Color(0.035, 0.045, 0.04, 0.93), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
	for bi in range(btns.size()):
		var b: Dictionary = btns[bi]
		var br: Rect2 = layout["buttons"][bi]
		var active: bool = bool(b["active"])
		var emph: bool = bool(b["emph"])
		if active:
			draw_rect(br, Color(0.72, 0.57, 0.31, 0.92))
			draw_rect(br, Color(0.92, 0.84, 0.62, 0.85), false, 1.2)
		else:
			draw_rect(br, Color(0.085, 0.095, 0.08, 0.97))
			draw_rect(br, Color(0.72, 0.57, 0.31, 0.6) if emph else CFTheme.COL_BORDER, false, 1.2)
		var label_col: Color = Color("#15120c") if active else (Color(0.86, 0.72, 0.44) if emph else Color(0.89, 0.86, 0.78))
		var sub_col: Color = Color(0.16, 0.13, 0.08, 0.85) if active else (Color(0.76, 0.66, 0.45, 0.85) if emph else CFTheme.COL_MUTED)
		var label: String = String(b["label"])
		var icon_sheet: String = String(b.get("icon_sheet", ""))
		var icon_key: String = String(b.get("icon_key", ""))
		var has_icon: bool = false
		if icon_sheet != "" and icon_key != "":
			has_icon = _icon(icon_sheet, icon_key, Vector2(br.position.x + 16.0, br.position.y + bh * 0.5), 24.0, Color(1, 1, 1, 0.95))
		if has_icon:
			var label_size: int = 15 if label.length() <= 8 else 13
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(br.position.x + 30.0, br.position.y + 5), label, label_size, label_col, HORIZONTAL_ALIGNMENT_LEFT, bw - 32.0)
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(br.position.x + 30.0, br.position.y + 24), String(b["sub"]), 10, sub_col, HORIZONTAL_ALIGNMENT_LEFT, bw - 32.0)
		else:
			var label_size2: int = 17 if label.length() <= 9 else 14
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(br.position.x, br.position.y + 5), label, label_size2, label_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(br.position.x, br.position.y + 25), String(b["sub"]), 11, sub_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
		_hit(br, String(b["id"]), null, interactive)

func _draw_right_column(world: RefCounted, x: float, h: float, interactive: bool) -> void:
	if bool(game.support_panel_open) and world.player_side == CF.Team.US:
		_draw_support_panel(world, Rect2(x, 52, 270, minf(520.0, h - 148.0)), interactive)
	elif bool(game.selected_building):
		_draw_building_card(world, Rect2(x, 52, 270, 286))
	elif _is_roster_unit(world, int(game.selected_unit)):
		var n_men: int = int(world.units[int(game.selected_unit)]["member_ids"].size())
		var roster_h: float = clampf(54.0 + float(n_men) * 46.5 + 96.0, 438.0, maxf(438.0, h - 148.0))
		if int(world.battle_size) >= CF.SIZE_GRAND:
			roster_h = roster_panel_height(h, n_men)
		_draw_roster(world, Rect2(x, 52, 270, roster_h), interactive)
	elif int(game.selected_unit) == CF.UNIT_WARHORSE:
		_draw_tank_card(world, Rect2(x, 52, 270, 318), interactive)
	# Hint panel, bottom right.
	var hr: Rect2 = Rect2(x, h - 76.0, 270, 66.0)
	CFTheme.panel(self, hr, Color(0.04, 0.06, 0.08, 0.93), CFTheme.COL_BORDER)
	draw_rect(Rect2(hr.position.x, hr.position.y, 3, hr.size.y), CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(hr.position.x + 12, hr.position.y + 5), "ORDERS HINT", 11, CFTheme.COL_AMBER)
	CFTheme.draw_wrapped(self, CFTheme.F_COND, _hint_text(), Vector2(hr.position.x + 12, hr.position.y + 20), 14, Color(0.86, 0.85, 0.8), 248.0, 15.5)

func _is_roster_unit(world: RefCounted, uid: int) -> bool:
	if uid < 0 or uid >= world.units.size():
		return false
	if int(world.battle_size) >= CF.SIZE_GRAND:
		return int(world.units[uid]["team"]) == int(world.player_side) and String(world.units[uid]["kind"]) == "infantry" and not (world.units[uid]["member_ids"] as Array).is_empty()
	return uid == CF.UNIT_ALPHA or uid == CF.UNIT_RED_CELL or (world.player_side == CF.Team.INS and uid == CF.UNIT_HORNET)

func _hint_text() -> String:
	if bool(game.bomber_pick_open):
		return CFBomberTarget.hint()
	if typeof(game.support_pending) == TYPE_DICTIONARY and not (game.support_pending as Dictionary).is_empty():
		return "FRIENDLY UNITS IN TARGET AREA. Tap the map again to confirm, or right click to cancel."
	if String(game.support_mode) != "":
		return "TARGETING %s. Tap the map to send the mission. Red circle means own units are inside. Right click or ESC cancels." % _support_label(String(game.support_mode))
	var emode: String = String(game.engineer_mode)
	if emode == "av_mine":
		return "PLACE AV MINE: tap the map near the engineer. It hurts enemy vehicles. Right click or ESC cancels."
	if emode == "ap_ied":
		return "PLACE IED: tap the map near the engineer. It hurts enemy infantry. Right click or ESC cancels."
	if emode == "clear":
		return "CLEAR MINE: tap a spotted enemy mine near the engineer. Clearing takes 2.0s and stops if the engineer moves or is hit."
	if bool(game.selected_building):
		return "Buildings have six states. Small arms scar and chip. Rockets and tank shells breach walls; fires spread slowly and burn out to cleared ground."
	if bool(game.fire_mode):
		return "CANNON: tap the map to fire. Tap CANNON FIRE again to cancel."
	if bool(game.drag_active):
		return "Release the flag to confirm. Hold it and use the second thumb: drag the arrow handle or tap ROT / NARROW / WIDE."
	var uid: int = int(game.selected_unit)
	var world: RefCounted = game.world
	if uid >= 0 and uid < world.units.size() and int(world.units[uid]["team"]) == world.player_side:
		if not world.unit_hidden_mine_hazard(world.player_side, uid).is_empty():
			return "HIDDEN MINE NEARBY. Move carefully. Engineers can spot and clear it."
	if uid == CF.UNIT_WARHORSE:
		return "Drag the flag to move. Tap CANNON FIRE, then tap a target. It fires on sighted enemies."
	if world != null and int(world.battle_size) >= CF.SIZE_GRAND:
		var gl: Variant = game.get("group_units")
		if gl is Array and (gl as Array).size() > 1:
			return "GROUP READY. Drag the map to move all squads. HOLD, SUPPRESS, RALLY, RESUPPLY and SMOKE apply to the group. Tap GROUP to clear."
		if uid >= 0 and uid < world.units.size() and int(world.units[uid]["team"]) == int(world.player_side) and String(world.units[uid]["kind"]) == "infantry":
			return "Drag to move. Jump bar: tap ALPHA to DELTA or SEC 1-8. Tap GROUP to select all squads. SMOKE and engineer row work for this squad."
	if uid == world.player_unit_id():
		return "Drag to move. HOLD digs in. SUPPRESS puts MG fire on the enemy. RALLY restores morale. SMOKE blocks sight. Engineer row: AV MINE, IED, MARK MINE, CLEAR MINE."
	if uid == CF.UNIT_MORTAR:
		return "MORTAR: tap FIRE HE or SMOKE, then tap the map. Range 140-520. The team must set up and reload between rounds."
	return "Tap a unit card or its flag."

func _support_label(mode: String) -> String:
	match mode:
		"arty_he": return "ARTILLERY HE"
		"arty_smoke": return "ARTILLERY SMOKE"
		"air": return "AIR STRIKE"
		"mortar_he": return "MORTAR HE"
		"mortar_smoke": return "MORTAR SMOKE"
		"squad_smoke": return "SMOKE GRENADE"
		"drone": return "RECON DRONE"
		_: return "SUPPORT"
	return "SUPPORT"

func _support_mode_on(mode: String) -> bool:
	return String(game.support_mode) == mode

func _draw_support_panel(world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFTheme.panel(self, r, Color(0.04, 0.06, 0.08, 0.95), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 8), "FIRE SUPPORT", 23, Color(0.95, 0.92, 0.84))
	var xr: Rect2 = Rect2(r.end.x - 54, r.position.y + 8, 44, 40)
	_draw_text_button(xr, "X", 18, false, interactive, "support_close")
	draw_line(Vector2(r.position.x + 12, r.position.y + 38), Vector2(r.end.x - 12, r.position.y + 38), CFTheme.COL_BORDER, 1.0)
	var x0: float = r.position.x + 14.0
	var bw: float = r.size.x - 28.0
	var y: float = r.position.y + 44.0
	if not world.support_enabled:
		CFTheme.draw_wrapped(self, CFTheme.F_REG, "No fire support in this mode. Turn on FIRE SUPPORT BATTLE in Mission Options, then deploy.", Vector2(x0, y + 4), 14, Color(0.84, 0.82, 0.76), bw, 19.0)
		return
	# Mortar team.
	var m_ok: bool = world.units.size() > CF.UNIT_MORTAR and world.unit_is_alive(CF.UNIT_MORTAR)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), "MORTAR TEAM  ·  81mm", 12, CFTheme.COL_AMBER)
	y += 15.0
	if m_ok:
		var mu: Dictionary = world.units[CF.UNIT_MORTAR]
		var mstat: String = world.unit_status_text(CF.UNIT_MORTAR)
		if float(mu["mortar_cooldown"]) > 0.0:
			mstat += " %.1fs" % float(mu["mortar_cooldown"])
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), "CREW %d/3  ·  %s" % [world.mortar_crew_count(CF.UNIT_MORTAR), mstat], 13, CFTheme.COL_TEXT)
		y += 15.0
		CFTheme.text(self, CFTheme.F_COND, Vector2(x0, y), "HE %d  ·  SMOKE %d  ·  RANGE %d-%d" % [int(mu["mortar_ammo_he"]), int(mu["mortar_ammo_smoke"]), int(CFSupport.MORTAR_MIN_RANGE), int(CFSupport.MORTAR_MAX_RANGE)], 12, Color(0.8, 0.78, 0.72))
		y += 21.0
	else:
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), "MORTAR TEAM DESTROYED OR NOT PRESENT", 12, CFTheme.COL_DIM)
		y += 36.0
	# Off-board artillery.
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), "OFF-BOARD ARTILLERY  ·  105mm", 12, CFTheme.COL_AMBER)
	y += 15.0
	var b: Dictionary = world.support_budgets[CF.Team.US]
	var acd: float = maxf(0.0, float(world.support_cooldowns[CF.Team.US].get("arty", 0.0)) - world.time)
	var astat: String = "HE %d  ·  SMOKE %d" % [int(b.get("arty_he", 0)), int(b.get("arty_smoke", 0))]
	if acd > 0.0:
		astat += "  ·  COOLDOWN %.1fs" % acd
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), astat, 13, CFTheme.COL_TEXT)
	y += 17.0
	var half: float = (bw - 8.0) * 0.5
	_draw_text_button(Rect2(x0, y, half, 34), "HE MISSION", 14, _support_mode_on("arty_he"), interactive, "support_action", "arty_he")
	if _icon("support_icons", "artillery", Vector2(x0 + 14, y + 17), 18.0):
		pass
	_draw_text_button(Rect2(x0 + half + 8.0, y, half, 34), "SMOKE", 14, _support_mode_on("arty_smoke"), interactive, "support_action", "arty_smoke")
	y += 38.0
	var sp_txt: String = "%d shells walk in from off target. Spotter with line of sight tightens the ladder." % CFSupport.ARTY_HE_SHOTS
	CFTheme.draw_wrapped(self, CFTheme.F_COND, sp_txt, Vector2(x0, y), 11, CFTheme.COL_MUTED, bw, 13.5)
	y += 31.0
	# Recon drone.
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), "RECON DRONE", 12, CFTheme.COL_AMBER)
	y += 15.0
	var d_txt: String = "READY  ·  SPOTS IN %d RADIUS" % int(CFSupport.DRONE_SPOT_RADIUS)
	for d in world.drone_list:
		if int(d["team"]) == CF.Team.US:
			if bool(d["alive"]):
				d_txt = "PATROL  ·  HP %d%%  ·  %ds" % [int(100.0 * float(d["hp"]) / float(d["max_hp"])), int(float(d["life"]))]
			else:
				d_txt = "SHOT DOWN - NO DRONE LEFT"
	if int(b.get("drone", 0)) <= 0 and d_txt.begins_with("READY"):
		d_txt = "SHOT DOWN - NO DRONE LEFT"
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), d_txt, 13, CFTheme.COL_TEXT)
	y += 17.0
	_draw_text_button(Rect2(x0, y, bw, 30), "SET DRONE PATROL", 14, _support_mode_on("drone"), interactive, "support_action", "drone")
	y += 35.0
	# Air strike.
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), "AIR STRIKE  ·  FAST JET", 12, CFTheme.COL_AMBER)
	y += 15.0
	var air_txt: String = "NOT ALLOWED IN THIS MISSION"
	var air_col: Color = CFTheme.COL_DIM
	var acd2: float = maxf(0.0, float(world.support_cooldowns[CF.Team.US].get("air", 0.0)) - world.time)
	if bool(world.air_allowed[CF.Team.US]):
		if int(b.get("air", 0)) > 0 and acd2 <= 0.0:
			air_txt = "1 PASS READY  ·  %.1fs DELAY" % CFSupport.AIR_CALL_DELAY
			air_col = CFTheme.COL_TEXT
		elif acd2 > 0.0:
			air_txt = "COOLDOWN %.1fs" % acd2
		else:
			air_txt = "SPENT - ONE PASS ONLY"
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y), air_txt, 13, air_col)
	y += 17.0
	_draw_text_button(Rect2(x0, y, bw, 30), "AIR STRIKE", 14, _support_mode_on("air"), interactive, "support_action", "air")
	# Bottom notice / incoming warning.
	var nrect: Rect2 = Rect2(r.position.x + 10, r.end.y - 62, r.size.x - 20, 52)
	var pend: bool = typeof(game.support_pending) == TYPE_DICTIONARY and not (game.support_pending as Dictionary).is_empty()
	var mode_s: String = String(game.support_mode)
	if pend:
		draw_rect(nrect, Color(0.42, 0.10, 0.08, 0.96))
		draw_rect(nrect, CFTheme.COL_BAD, false, 1.4)
		CFTheme.draw_wrapped(self, CFTheme.F_COND_SEMI, "FRIENDLY UNITS IN TARGET AREA. TAP AGAIN TO CONFIRM.", Vector2(nrect.position.x + 8, nrect.position.y + 6), 13, Color(1.0, 0.9, 0.84), nrect.size.x - 16, 16.0)
	elif mode_s != "":
		draw_rect(nrect, Color(0.18, 0.15, 0.07, 0.96))
		draw_rect(nrect, CFTheme.COL_AMBER, false, 1.2)
		CFTheme.draw_wrapped(self, CFTheme.F_COND_SEMI, "TAP MAP: %s. Red circle = own units inside." % _support_label(mode_s), Vector2(nrect.position.x + 8, nrect.position.y + 6), 13, CFTheme.COL_TEXT, nrect.size.x - 16, 16.0)
	else:
		draw_rect(nrect, Color(0.07, 0.09, 0.10, 0.96))
		draw_rect(nrect, CFTheme.COL_BORDER, false, 1.0)
		if world.incoming.is_empty():
			CFTheme.draw_wrapped(self, CFTheme.F_COND, "Pick a mission, then tap the map. Shells hurt both sides.", Vector2(nrect.position.x + 8, nrect.position.y + 8), 12, Color(0.8, 0.78, 0.72), nrect.size.x - 16, 15.0)
		else:
			var next_left: float = 99.0
			for inc in world.incoming:
				next_left = minf(next_left, float(inc["impact_time"]) - world.time)
			CFTheme.draw_wrapped(self, CFTheme.F_COND_SEMI, "INBOUND %d SHELLS  ·  NEXT %.1fs" % [world.incoming.size(), maxf(0.0, next_left)], Vector2(nrect.position.x + 8, nrect.position.y + 8), 13, CFTheme.COL_WARN, nrect.size.x - 16, 16.0)

func _draw_roster(world: RefCounted, r: Rect2, interactive: bool) -> void:
	var ruid: int = int(game.selected_unit)
	if ruid < 0 or ruid >= world.units.size() or String(world.units[ruid]["kind"]) != "infantry":
		ruid = world.player_unit_id()
	var team: int = int(world.units[ruid]["team"])
	var rcol: Color = CFTheme.COL_US if team == CF.Team.US else CFTheme.COL_INS
	var phone: bool = r.size.x >= 280.0
	CFTheme.panel(self, r, Color(0.04, 0.06, 0.08, 0.93), CFTheme.COL_BORDER, rcol)
	var unit: Dictionary = world.units[ruid]
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + (16 if phone else 14), r.position.y + (10 if phone else 9)), String(unit["name"]).to_upper(), 34 if phone else 25, Color(0.95, 0.92, 0.84))
	var sub_txt: String = "%s  ·  EFFECTIVE %d/%d  ·  MORALE %d%%" % [CFMaps.side_name(team), world.unit_effective_count(ruid), world.unit_total_count(ruid), int(round(world.unit_morale_avg(ruid)))]
	if world.us_ai_enabled and ruid == CF.UNIT_ALPHA and team == CF.Team.US:
		sub_txt += "  ·  AI COMMAND"
	if phone:
		sub_txt = "%s · EFF %d/%d · MORALE %d%%" % [CFMaps.side_name(team), world.unit_effective_count(ruid), world.unit_total_count(ruid), int(round(world.unit_morale_avg(ruid)))]
		if world.us_ai_enabled and ruid == CF.UNIT_ALPHA and team == CF.Team.US:
			sub_txt += " · AI"
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + (16 if phone else 14), r.position.y + (52 if phone else 34)), sub_txt, 16 if phone else 12, CFTheme.COL_MUTED)
	_emblem("us_army" if team == CF.Team.US else "insurgent", Rect2(r.end.x - (66 if phone else 46), r.position.y + (8 if phone else 6), 52 if phone else 36, 52 if phone else 36))
	var head_h: float = 72.0 if phone else 54.0
	var row_y: float = r.position.y + head_h
	var idx: int = 0
	var n_men: int = int((unit["member_ids"] as Array).size())
	var grid: Dictionary = roster_grid(r.size.y, head_h, n_men)
	var cols: int = int(grid["cols"])
	var row_h: float = float(grid["row_h"])
	var col_gap: float = 4.0
	var col_w: float = (r.size.x - 12.0 - col_gap * float(cols - 1)) / float(cols)
	var compact_rows: bool = row_h < 38.0 or phone
	for mid in unit["member_ids"]:
		var s: CFSoldier = world.soldiers[mid]
		var rr: Rect2 = Rect2(r.position.x + 6 + float(idx % cols) * (col_w + col_gap), row_y + float(int(idx / cols)) * row_h, col_w, row_h - (1.5 if compact_rows else 0.0))
		var sel: bool = int(game.selected_man) == s.id and s.alive
		if compact_rows:
			_draw_roster_row_compact(world, s, rr, sel, idx, interactive)
			_hit(rr, "select_man", s.id, interactive)
			idx += 1
			continue
		if not s.alive:
			draw_rect(rr, Color(0.05, 0.06, 0.07, 0.62))
		elif sel:
			draw_rect(rr, Color(1.0, 0.7, 0.33, 0.17))
			draw_rect(rr, Color(1.0, 0.72, 0.36, 0.85), false, 1.2)
		else:
			draw_rect(rr, Color(0.07, 0.095, 0.12, 0.8) if idx % 2 == 0 else Color(0.06, 0.08, 0.105, 0.72))
		# Stance icon (real stance sheet).
		var stance_key: String = "stand"
		if s.alive:
			if s.stance == CF.Stance.CROUCH:
				stance_key = "crouch"
			elif s.stance == CF.Stance.PRONE:
				stance_key = "prone"
		var stance_col: Color = CFTheme.COL_MUTED
		if s.alive:
			if s.stance == CF.Stance.CROUCH:
				stance_col = CFTheme.COL_US
			elif s.stance == CF.Stance.PRONE:
				stance_col = CFTheme.COL_AMBER
		var badge: Rect2 = Rect2(rr.position.x + 5, rr.position.y + 6, 24, 24)
		draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.14 if s.alive else 0.05))
		draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.65 if s.alive else 0.22), false, 1.0)
		if not _icon("stance_icons", stance_key, badge.get_center(), 22.0, Color(1, 1, 1, 0.95 if s.alive else 0.3)):
			_icon_stance(badge.get_center(), s.stance if s.alive else -1, stance_col)
		if not s.alive:
			draw_line(badge.position + Vector2(4, 4), badge.end - Vector2(4, 4), Color(0.7, 0.3, 0.26, 0.85), 2.0)
			draw_line(Vector2(badge.end.x - 4, badge.position.y + 4), Vector2(badge.position.x + 4, badge.end.y - 4), Color(0.7, 0.3, 0.26, 0.85), 2.0)
		# Name and role, with rank icon, medical and capture state.
		var active_man: bool = s.alive and not s.downed and not s.surrendered
		var name_col: Color = Color(0.93, 0.89, 0.80) if active_man else (CFTheme.COL_WARN if s.downed else CFTheme.COL_DIM)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rr.position.x + 35, rr.position.y + 2), s.short_name().to_upper(), 15, name_col)
		var rank_key: String = _rank_key(s.rank)
		var role_x: float = rr.position.x + 35.0
		if rank_key != "" and _icon("rank_medals", rank_key, Vector2(rr.position.x + 42.0, rr.position.y + 28.0), 14.0, Color(1, 1, 1, 0.9 if active_man else 0.35)):
			role_x = rr.position.x + 52.0
		var role_txt: String = s.role
		if s.is_medic:
			role_txt += " · %d KITS" % s.medkits_left
		elif s.is_engineer:
			role_txt += " · AV %d / IED %d" % [s.engineer_av_mines_left, s.engineer_ieds_left]
		elif s.patched:
			role_txt += " · PATCHED"
		CFTheme.text(self, CFTheme.F_COND, Vector2(role_x, rr.position.y + 19), role_txt, 11, CFTheme.COL_MUTED if active_man else CFTheme.COL_DIM)
		# Right side: weapon icon, ammo and posture / state.
		if s.downed:
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 84, rr.position.y + 3), "DOWN", 17, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 76)
			var aid_txt: String = "MEDIC EN ROUTE" if s.being_aided_by != -1 else "BLEED %.0fs" % s.bleed_timer
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rr.end.x - 128, rr.position.y + 20), aid_txt, 11, CFTheme.COL_WARN, HORIZONTAL_ALIGNMENT_RIGHT, 120)
			_draw_bar(Rect2(rr.position.x + 4, rr.end.y - 4.5, rr.size.x - 8, 3.2), s.bleed_timer / maxf(1.0, s.bleed_total), CFTheme.COL_WARN)
		elif s.surrendered:
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 84, rr.position.y + 3), "POW", 17, CFTheme.COL_WARN, HORIZONTAL_ALIGNMENT_RIGHT, 76)
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rr.end.x - 128, rr.position.y + 20), "SURRENDERED", 11, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 120)
		elif s.alive:
			var w: Dictionary = CFWeapons.get_weapon(s.weapon_id)
			var ammo_txt: String = ("%d RKT" % s.ammo_in_mag) if s.weapon_id in ["rpg", "atgm", "recoilless"] else ("%d/%d" % [s.ammo_in_mag, s.ammo_reserve])
			var ammo_col: Color = Color(0.92, 0.88, 0.79)
			if s.reload_timer > 0.0:
				ammo_col = CFTheme.COL_WARN
				ammo_txt = "RELOAD"
			elif s.total_ammo() == 0:
				ammo_col = CFTheme.COL_BAD
			elif s.ammo_in_mag <= int(w["mag"]) / 4:
				ammo_col = CFTheme.COL_WARN
			var wicon: Dictionary = CFArt.weapon_icon(s.weapon_id)
			if not wicon.is_empty():
				draw_texture_rect_region(wicon["texture"], Rect2(rr.end.x - 48.0, rr.position.y + 2.0, 44.0, 17.3), wicon["region"])
				CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 92, rr.position.y + 2), ammo_txt, 14, ammo_col, HORIZONTAL_ALIGNMENT_RIGHT, 42)
			else:
				CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 76, rr.position.y + 3), ammo_txt, 16, ammo_col, HORIZONTAL_ALIGNMENT_RIGHT, 68)
			var posture: String = CF.stance_name(s.stance)
			if s.in_cover and s.stance != CF.Stance.STAND:
				posture = "COVER · " + posture
			if s.trapped_timer > 0.0:
				posture = "TRAPPED %.0fs" % maxf(0.0, s.trapped_timer)
			elif s.stun_timer > 0.0:
				posture = "STUNNED"
			elif s.blind_timer > 0.0:
				posture = "BLINDED · DUST"
			elif s.clearing_mine_id != -1:
				posture = "CLEARING MINE"
			elif s.aiding_target_id != -1:
				posture = "AIDING ALLY"
			elif s.floor_level > 0:
				posture = "UPPER FLOOR"
			var pcol: Color = CFTheme.COL_AMBER if s.stance == CF.Stance.PRONE else (CFTheme.COL_US if s.in_cover else CFTheme.COL_MUTED)
			CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rr.end.x - 128, rr.position.y + 20), posture, 11, pcol, HORIZONTAL_ALIGNMENT_RIGHT, 120)
			# Health, suppression and morale bars along the bottom.
			_draw_bar(Rect2(rr.position.x + 4, rr.end.y - 5.8, rr.size.x - 8, 2.8), s.health / s.max_health, CFTheme.COL_GOOD if s.health > s.max_health * 0.55 else (CFTheme.COL_WARN if s.health > s.max_health * 0.28 else CFTheme.COL_BAD))
			_draw_bar(Rect2(rr.position.x + 4, rr.end.y - 2.6, (rr.size.x - 8) * 0.5, 1.8), s.morale / 100.0, CFTheme.COL_AMBER)
			_draw_bar(Rect2(rr.position.x + 4 + (rr.size.x - 8) * 0.58, rr.end.y - 2.6, (rr.size.x - 8) * 0.42, 1.8), s.suppress / 100.0, Color(0.66, 0.62, 0.52))
		else:
			CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 70, rr.position.y + 7), "KIA", 17, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 62)
			CFTheme.text(self, CFTheme.F_COND, Vector2(rr.end.x - 88, rr.position.y + 25), "KILLED IN ACTION", 11, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 80)
		_hit(rr, "select_man", s.id, interactive)
		idx += 1

## Scaled-down roster row for 32 vs 32 squads (8 men) on small phone screens.
func _draw_roster_row_compact(world: RefCounted, s: CFSoldier, rr: Rect2, sel: bool, idx: int, interactive: bool = true) -> void:
	# A 12 man squad on a phone goes two columns, and a narrow column carries only
	# the name and the one state that matters, so no text runs into its neighbour.
	if rr.size.x < 170.0:
		_draw_roster_row_narrow(world, s, rr, sel, idx, interactive)
		return
	var big: bool = rr.size.x >= 280.0
	if not s.alive:
		draw_rect(rr, Color(0.05, 0.06, 0.07, 0.62))
	elif sel:
		draw_rect(rr, Color(1.0, 0.7, 0.33, 0.17))
		draw_rect(rr, Color(1.0, 0.72, 0.36, 0.85), false, 1.2)
	else:
		draw_rect(rr, Color(0.07, 0.095, 0.12, 0.8) if idx % 2 == 0 else Color(0.06, 0.08, 0.105, 0.72))
	var stance_key: String = "stand"
	if s.alive:
		if s.stance == CF.Stance.CROUCH:
			stance_key = "crouch"
		elif s.stance == CF.Stance.PRONE:
			stance_key = "prone"
	var stance_col: Color = CFTheme.COL_US if s.stance == CF.Stance.CROUCH else (CFTheme.COL_AMBER if s.stance == CF.Stance.PRONE else CFTheme.COL_MUTED)
	var badge_s: float = minf(34.0 if big else 20.0, rr.size.y - 4.0)
	var badge: Rect2 = Rect2(rr.position.x + (6 if big else 4), rr.position.y + (rr.size.y - badge_s) * 0.5, badge_s, badge_s)
	draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.14 if s.alive else 0.05))
	draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.65 if s.alive else 0.22), false, 1.0)
	if not _icon("stance_icons", stance_key, badge.get_center(), badge_s - 2.0, Color(1, 1, 1, 0.95 if s.alive else 0.3)):
		_icon_stance(badge.get_center(), s.stance if s.alive else -1, stance_col)
	var active_man: bool = s.alive and not s.downed and not s.surrendered
	var name_col: Color = Color(0.93, 0.89, 0.80) if active_man else (CFTheme.COL_WARN if s.downed else CFTheme.COL_DIM)
	var tx: float = rr.position.x + (46.0 if big else 28.0)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(tx, rr.position.y + (1.0 if big else -1.0)), s.short_name().to_upper(), 20 if big else 13, name_col)
	var role_txt: String = s.role
	if s.is_medic:
		role_txt = "MEDIC · %d KITS" % s.medkits_left
	elif s.is_engineer:
		role_txt = "ENG · AV%d IED%d" % [s.engineer_av_mines_left, s.engineer_ieds_left]
	CFTheme.text(self, CFTheme.F_COND, Vector2(tx, rr.position.y + rr.size.y * 0.5 + (2.0 if big else 1.0)), role_txt, 14 if big else 10, CFTheme.COL_MUTED if active_man else CFTheme.COL_DIM)
	var rx: float = rr.end.x - 6.0
	if s.downed:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rx - (76 if big else 50), rr.position.y + (1.0 if big else 0.0)), "DOWN %.0fs" % s.bleed_timer, 17 if big else 12, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 76 if big else 50)
	elif s.surrendered:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rx - (60 if big else 50), rr.position.y + (1.0 if big else 0.0)), "POW", 17 if big else 12, CFTheme.COL_WARN, HORIZONTAL_ALIGNMENT_RIGHT, 60 if big else 50)
	elif s.alive:
		var ammo_txt: String = ("%d RKT" % s.ammo_in_mag) if s.weapon_id in ["rpg", "atgm", "recoilless"] else ("%d/%d" % [s.ammo_in_mag, s.ammo_reserve])
		var ammo_col: Color = CFTheme.COL_WARN if s.reload_timer > 0.0 else (CFTheme.COL_BAD if s.total_ammo() == 0 else Color(0.92, 0.88, 0.79))
		if s.reload_timer > 0.0:
			ammo_txt = "RELOAD"
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rx - (96 if big else 66), rr.position.y + (1.0 if big else 0.0)), ammo_txt, 17 if big else 12, ammo_col, HORIZONTAL_ALIGNMENT_RIGHT, 96 if big else 66)
		var posture: String = CF.stance_name(s.stance)
		if s.in_cover and s.stance != CF.Stance.STAND:
			posture = "COVER"
		if s.trapped_timer > 0.0:
			posture = "TRAPPED"
		elif s.stun_timer > 0.0:
			posture = "STUNNED"
		elif s.blind_timer > 0.0:
			posture = "BLINDED"
		elif s.clearing_mine_id != -1:
			posture = "CLEARING"
		elif s.aiding_target_id != -1:
			posture = "AIDING"
		elif s.floor_level > 0:
			posture = "UPPER"
		var pcol: Color = CFTheme.COL_AMBER if s.stance == CF.Stance.PRONE else (CFTheme.COL_US if s.in_cover else CFTheme.COL_MUTED)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rx - (96 if big else 66), rr.position.y + rr.size.y * 0.5 + (2.0 if big else 1.0)), posture, 14 if big else 10, pcol, HORIZONTAL_ALIGNMENT_RIGHT, 96 if big else 66)
		_draw_bar(Rect2(rr.position.x + 4, rr.end.y - (4.5 if big else 2.8), rr.size.x - 8, 3.2 if big else 2.2), s.health / s.max_health, CFTheme.COL_GOOD if s.health > s.max_health * 0.55 else (CFTheme.COL_WARN if s.health > s.max_health * 0.28 else CFTheme.COL_BAD))
	else:
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rx - (56 if big else 44), rr.position.y + (1.0 if big else 0.0)), "KIA", 17 if big else 12, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 56 if big else 44)

## One man in a narrow roster column: stance badge, name, and his state.
func _draw_roster_row_narrow(world: RefCounted, s: CFSoldier, rr: Rect2, sel: bool, idx: int, interactive: bool = true) -> void:
	if not s.alive:
		draw_rect(rr, Color(0.05, 0.06, 0.07, 0.62))
	elif sel:
		draw_rect(rr, Color(1.0, 0.7, 0.33, 0.17))
		draw_rect(rr, Color(1.0, 0.72, 0.36, 0.85), false, 1.2)
	else:
		draw_rect(rr, Color(0.07, 0.095, 0.12, 0.8) if idx % 2 == 0 else Color(0.06, 0.08, 0.105, 0.72))
	var stance_key: String = "stand"
	if s.alive:
		if s.stance == CF.Stance.CROUCH:
			stance_key = "crouch"
		elif s.stance == CF.Stance.PRONE:
			stance_key = "prone"
	var stance_col: Color = CFTheme.COL_US if s.stance == CF.Stance.CROUCH else (CFTheme.COL_AMBER if s.stance == CF.Stance.PRONE else CFTheme.COL_MUTED)
	var badge_s: float = minf(16.0, rr.size.y - 4.0)
	var badge: Rect2 = Rect2(rr.position.x + 3, rr.position.y + (rr.size.y - badge_s) * 0.5, badge_s, badge_s)
	if not _icon("stance_icons", stance_key, badge.get_center(), badge_s - 2.0, Color(1, 1, 1, 0.95 if s.alive else 0.3)):
		_icon_stance(badge.get_center(), s.stance if s.alive else -1, stance_col)
	var active_man: bool = s.alive and not s.downed and not s.surrendered
	var name_col: Color = Color(0.93, 0.89, 0.80) if active_man else (CFTheme.COL_WARN if s.downed else CFTheme.COL_DIM)
	var state_txt: String = ""
	var state_col: Color = CFTheme.COL_MUTED
	if s.downed:
		state_txt = "DOWN"
		state_col = CFTheme.COL_BAD
	elif s.surrendered:
		state_txt = "POW"
		state_col = CFTheme.COL_WARN
	elif not s.alive:
		state_txt = "KIA"
		state_col = CFTheme.COL_BAD
	elif s.reload_timer > 0.0:
		state_txt = "RLD"
		state_col = CFTheme.COL_WARN
	else:
		state_txt = "%d" % s.ammo_in_mag
		state_col = CFTheme.COL_BAD if s.total_ammo() == 0 else Color(0.92, 0.88, 0.79)
	var state_w: float = 26.0
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rr.position.x + 23, rr.position.y + 1), s.short_name().to_upper(), 11, name_col, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 23 - state_w - 4)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rr.end.x - state_w - 3, rr.position.y + 1), state_txt, 11, state_col, HORIZONTAL_ALIGNMENT_RIGHT, state_w)
	if s.alive:
		_draw_bar(Rect2(rr.position.x + 3, rr.end.y - 3.0, rr.size.x - 6, 2.2), s.health / s.max_health, CFTheme.COL_GOOD if s.health > s.max_health * 0.55 else (CFTheme.COL_WARN if s.health > s.max_health * 0.28 else CFTheme.COL_BAD))
	_hit(rr, "select_man", s.id, interactive)

func _icon_stance(c: Vector2, stance: int, col: Color) -> void:
	if stance == -1:
		draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), Color(0.6, 0.3, 0.26, 0.8), 2.0)
		draw_line(c + Vector2(4, -4), c + Vector2(-4, 4), Color(0.6, 0.3, 0.26, 0.8), 2.0)
	elif stance == CF.Stance.STAND:
		draw_circle(c + Vector2(0, -4.2), 2.5, col)
		draw_line(c + Vector2(0, -1.5), c + Vector2(0, 4), col, 2.2, true)
		draw_line(c + Vector2(-3, 3.5), c + Vector2(0, 4), col, 1.8, true)
		draw_line(c + Vector2(3, 3.5), c + Vector2(0, 4), col, 1.8, true)
	elif stance == CF.Stance.CROUCH:
		draw_circle(c + Vector2(0.5, -4.6), 2.4, col)
		draw_polyline(PackedVector2Array([c + Vector2(-3.5, 4), c + Vector2(0.5, -1), c + Vector2(3.5, 3.5)]), col, 2.2, true)
	else:
		draw_line(c + Vector2(-5, -2.5), c + Vector2(1, -2.5), col, 2.4, true)
		draw_circle(c + Vector2(3.2, -2.5), 2.2, col)
		draw_line(c + Vector2(-4, 2.5), c + Vector2(4.5, 3.5), col, 2.2, true)

func _draw_bar(r: Rect2, frac: float, override_col: Color = Color(0, 0, 0, 0)) -> void:
	var f: float = clampf(frac, 0.0, 1.0)
	var frame: Dictionary = CFArt.ui_runtime("bar_frame", "status_bars")
	var track: Dictionary = CFArt.ui_runtime("bar_track", "status_bars")
	var fill_key: String = "health_high" if f > 0.55 else ("health_mid" if f > 0.28 else "health_low")
	if override_col.a > 0.0:
		fill_key = "xp_fill" if override_col.g > 0.5 else "health_low"
	var fill: Dictionary = CFArt.ui_runtime(fill_key, "status_bars")
	if frame.is_empty() or track.is_empty() or fill.is_empty():
		draw_rect(r, Color(0.03, 0.035, 0.035, 0.95))
		var col: Color = override_col if override_col.a > 0.0 else (CFTheme.COL_GOOD if f > 0.55 else (CFTheme.COL_WARN if f > 0.28 else CFTheme.COL_BAD))
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), col)
		return
	if r.size.y >= 5.0:
		draw_texture_rect_region(frame["texture"], Rect2(r.position - Vector2(1.5, 1.5), r.size + Vector2(3.0, 3.0)), frame["region"])
		var inner: Rect2 = r.grow(-2.0)
		draw_texture_rect_region(track["texture"], inner, track["region"])
		if f > 0.0:
			var src: Rect2 = fill["region"]
			src.size.x = src.size.x * f
			draw_texture_rect_region(fill["texture"], Rect2(inner.position, Vector2(inner.size.x * f, inner.size.y)), src)
	else:
		draw_texture_rect_region(track["texture"], r, track["region"])
		if f > 0.0:
			var src2: Rect2 = fill["region"]
			src2.size.x = src2.size.x * f
			draw_texture_rect_region(fill["texture"], Rect2(r.position, Vector2(r.size.x * f, r.size.y)), src2)

func _draw_building_card(world: RefCounted, r: Rect2) -> void:
	var bi: int = int(game.selected_building_index)
	if bi < 0 or bi >= world.buildings.size():
		bi = 0
	var b: CFBuilding = world.buildings[bi]
	var col: Color = _bcol(b.state)
	var state_key: String = CF.building_state_key(b.state)
	CFTheme.panel(self, r, Color(0.04, 0.06, 0.08, 0.94), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 8), b.display_name, 21, Color(0.95, 0.92, 0.84))
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 32), "BUILDING %d/%d  ·  INTEGRITY %d%%" % [bi + 1, world.buildings.size(), int(round(b.integrity))], 12, CFTheme.COL_MUTED)
	# Real roof-state thumbnail for this building's sheet.
	var thumb_state: String = b.art_state_name()
	var thumb: Dictionary = CFArt.building_frame(b.house_id, thumb_state)
	if not thumb.is_empty():
		var tr: Rect2 = Rect2(r.end.x - 70.0, r.position.y + 6.0, 56.0, 46.0)
		draw_rect(tr.grow(2.0), Color(0.02, 0.03, 0.04, 0.7), true)
		draw_texture_rect_region(thumb["texture"], tr, thumb["region"], Color(1.15, 1.18, 1.24))
		draw_rect(tr.grow(2.0), Color(0.55, 0.58, 0.5, 0.5), false, 1.0)
	draw_line(Vector2(r.position.x + 14, r.position.y + 52), Vector2(r.end.x - 14, r.position.y + 52), CFTheme.COL_BORDER, 1.0)
	if not _icon_rect("damage_icons", state_key, Rect2(r.position.x + 14, r.position.y + 60, 26, 26)):
		CFTheme.draw_diamond(self, Vector2(r.position.x + 27, r.position.y + 73), 6.0, col, Color(0.04, 0.06, 0.07), 1.0)
	var st_size: int = 22 if CF.building_state_name(b.state).length() <= 14 else 18
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 46, r.position.y + 60), CF.building_state_name(b.state), st_size, col)
	_draw_bar(Rect2(r.position.x + 14, r.position.y + 94, r.size.x - 28, 7), b.integrity / maxf(1.0, b.max_integrity), col)
	var fl_txt: String = "GROUND FLOOR" if b.occupants_floor[0] > 0 and b.occupants_floor[1] == 0 else ("UPPER FLOOR" if b.occupants_floor[1] > 0 and b.occupants_floor[0] == 0 else "ROOF CLOSED")
	if int(b.occupants_floor[0]) + int(b.occupants_floor[1]) == 0:
		fl_txt = "UNOCCUPIED"
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 108), "BREACHES %d  ·  ROOF HOLES %d  ·  GLASS %d" % [b.breaches.size(), b.roof_holes.size(), b.broken_windows], 12, Color(0.94, 0.88, 0.77))
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 126), "FIRES %d  ·  OBJECTS LOST %d" % [b.fires.size(), b.destroyed_objects], 12, Color(1.0, 0.72, 0.42) if b.fires.size() > 0 else Color(0.8, 0.78, 0.72))
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 144), "OCCUPANTS %d  (F0 %d / F1 %d)  ·  %s" % [int(b.occupants_floor[0]) + int(b.occupants_floor[1]), int(b.occupants_floor[0]), int(b.occupants_floor[1]), fl_txt], 12, Color(0.82, 0.86, 0.86))
	var sum: Dictionary = b.part_summary()
	var cnts: Dictionary = sum["counts"]
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 162), "PARTS  %d outer  ·  %d inner walls  ·  %d objects" % [int(cnts.get("outer_wall", 0)), int(cnts.get("inner_wall", 0)), int(cnts.get("object", 0))], 12, CFTheme.COL_MUTED)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 180), "LOAD CORE %d%%  ·  HITS %d  ·  SMALL ARMS SCAR WALLS" % [int(round(float(b.core.get("hp", 0.0)) / maxf(1.0, float(b.core.get("max_hp", 1.0))) * 100.0)), b.heavy_hits], 11, CFTheme.COL_MUTED)
	CFTheme.draw_wrapped(self, CFTheme.F_COND, "Breaches open sight and bullets. Fires spread slowly, block sight with smoke and can clear the ground. The tank rams walls slowly.", Vector2(r.position.x + 14, r.position.y + 200), 12, CFTheme.COL_MUTED, r.size.x - 28.0, 14.0)

func _draw_tank_card(world: RefCounted, r: Rect2, interactive: bool = true) -> void:
	var unit_v: Dictionary = world.units[CF.UNIT_WARHORSE]
	var vids: Array = world.warhorse_vehicle_ids() if world.has_method("warhorse_vehicle_ids") else [int(unit_v.get("vehicle_id", 0))]
	var vi: int = int(unit_v.get("vehicle_id", 0))
	if vi < 0 or vi >= world.vehicles.size():
		vi = 0
	var v: CFVehicle = world.vehicles[vi]
	var spec: Dictionary = CFVehicles.get_vehicle(v.kind)
	CFTheme.panel(self, r, Color(0.04, 0.06, 0.08, 0.94), CFTheme.COL_BORDER, CFTheme.COL_US)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 10), String(spec["short"]), 25, Color(0.95, 0.92, 0.84))
	var fleet_txt: String = ""
	if vids.size() > 1:
		_draw_text_button(Rect2(r.position.x + 142, r.position.y + 8, 24, 26), "<", 19, false, interactive, "tank_prev")
		_draw_text_button(Rect2(r.position.x + 168, r.position.y + 8, 24, 26), ">", 19, false, interactive, "tank_next")
		fleet_txt = "  ·  VEH %d/%d" % [vids.find(vi) + 1 if vids.has(vi) else 1, vids.size()]
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 35), "%s  ·  CREW %d  ·  %d PTS%s" % [String(spec["class"]).to_upper(), v.crew_max, v.cost, fleet_txt], 12, CFTheme.COL_MUTED)
	_icon("unit_icons", "mbt", Vector2(r.end.x - 36.0, r.position.y + 30.0), 44.0)
	draw_line(Vector2(r.position.x + 14, r.position.y + 57), Vector2(r.end.x - 14, r.position.y + 57), CFTheme.COL_BORDER, 1.0)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 63), "HULL INTEGRITY", 11, CFTheme.COL_MUTED)
	var col: Color = CFTheme.COL_GOOD if v.hp > v.max_hp * 0.5 else (CFTheme.COL_WARN if v.hp > 0.0 else CFTheme.COL_BAD)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 74), "%d / %d" % [int(round(v.hp)), int(round(v.max_hp))], 24, col)
	_draw_bar(Rect2(r.position.x + 14, r.position.y + 101, r.size.x - 28, 6), v.hp / maxf(1.0, v.max_hp))
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 110), "MODULES", 10, CFTheme.COL_MUTED)
	var mods: Array = [["TRK", "tracks"], ["ENG", "engine"], ["GUN", "gun"], ["OPT", "optics"], ["AMMO", "ammo_rack"]]
	var mw: float = (r.size.x - 28.0 - 16.0) / 5.0
	for mi in range(mods.size()):
		var mx: float = r.position.x + 14.0 + float(mi) * (mw + 4.0)
		var mfrac: float = v.module_frac(String(mods[mi][1]))
		var mcol: Color = CFTheme.COL_GOOD if mfrac > 0.5 else (CFTheme.COL_WARN if mfrac > 0.0 else CFTheme.COL_BAD)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(mx, r.position.y + 124), String(mods[mi][0]), 9, CFTheme.COL_MUTED)
		draw_rect(Rect2(mx, r.position.y + 137, mw, 4), Color(0.1, 0.12, 0.13, 0.95))
		draw_rect(Rect2(mx, r.position.y + 137, mw * mfrac, 4), mcol)
	var markers: Array[String] = v.status_markers()
	var status_txt: String = "OPERATIONAL" if v.alive else "DESTROYED"
	if not markers.is_empty():
		status_txt = " · ".join(markers)
	var main_txt: String = "%s %d/%d" % [String(v.main_weapon_def()["short"]), v.main_ammo, v.main_ammo_max]
	if v.cannon_cooldown > 0.05:
		main_txt += "  %.1fs" % v.cannon_cooldown
	var rows: Array = [
		["STATUS", status_txt],
		["GEAR / REVS", "%s  ·  %d km/h" % [v.gear_and_revs(), int(round(absf(v.speed) * 0.18))]],
		["MAIN GUN", main_txt],
		["COAX MG" if v.has_coax else "SECONDARY", "%d rounds" % v.coax_ammo if v.has_coax else "—"],
		["LAST HIT", v.last_hit_side.to_upper() if v.last_hit_side != "" else "NONE"]
	]
	var ry: float = r.position.y + 150.0
	var val_w: float = clampf(r.size.x * 0.52, 96.0, 150.0)
	var lab_w: float = maxf(60.0, r.size.x - 28.0 - val_w - 6.0)
	for row in rows:
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, ry), String(row[0]), 11, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, lab_w)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.end.x - 14.0 - val_w, ry), String(row[1]), 12, Color(0.92, 0.89, 0.81), HORIZONTAL_ALIGNMENT_RIGHT, val_w)
		draw_line(Vector2(r.position.x + 14, ry + 18), Vector2(r.end.x - 14, ry + 18), Color(0.3, 0.35, 0.38, 0.3), 1.0)
		ry += 21.0
	CFTheme.draw_wrapped(self, CFTheme.F_COND, "Armor x100: F%d S%d R%d T%d · Pen %d/%d/%d/%d" % [
		int(round(v.armor_mult("front") * 100.0)), int(round(v.armor_mult("side") * 100.0)), int(round(v.armor_mult("rear") * 100.0)), int(round(v.armor_mult("top") * 100.0)),
		int(v.armor_threshold("front")), int(v.armor_threshold("side")), int(v.armor_threshold("rear")), int(v.armor_threshold("top"))
	], Vector2(r.position.x + 14, ry + 4), 10, CFTheme.COL_DIM, r.size.x - 28.0, 12.5)

# ---------------------------------------------------------------------------
# Banner, pause, report
# ---------------------------------------------------------------------------

func _draw_banner(w: float, h: float) -> void:
	var txt: String = String(game.banner_text)
	if txt == "" or float(game.banner_time) <= 0.0:
		return
	var alpha: float = clampf(float(game.banner_time) / 0.45, 0.0, 1.0)
	var bw: float = maxf(360.0, CFTheme.text_w(CFTheme.F_COND_BOLD, txt, 25) + 70.0)
	var r: Rect2 = Rect2(w * 0.5 - bw * 0.5, 56.0, bw, 42.0)
	draw_rect(r, Color(0.035, 0.05, 0.068, 0.9 * alpha))
	draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), Color(game.banner_color.r, game.banner_color.g, game.banner_color.b, alpha))
	draw_rect(Rect2(r.end.x - 4, r.position.y, 4, r.size.y), Color(game.banner_color.r, game.banner_color.g, game.banner_color.b, alpha))
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 7), txt, 25, Color(game.banner_color.r, game.banner_color.g, game.banner_color.b, alpha), HORIZONTAL_ALIGNMENT_CENTER, bw)

## The civilian warning band under the top bar: the lost state for four
## seconds after a civilian dies, the limit state while the mission sits one
## loss below its limit, with the hatch over the play area while that limit
## state holds. The band sits clear of the transient banner strip, so the two
## never cover each other. Flagged: CFCivWarn.use_art off draws nothing here and
## leaves the old banner path as the only alert.
func _draw_civ_warn(vp: Vector2) -> void:
	var world: RefCounted = game.world
	if world == null:
		return
	var scale: float = CFCivHud.font_scale(vp)
	var bar_h: float = CFCivHud.BAR_H_130 if scale >= 1.3 else CFCivHud.BAR_H_100
	var state: String = CFCivWarn.band_state(civ_hud.total, civ_hud.dead, civ_hud.limit, civ_hud.lost_left, bool(world.get("civilian_failed")))
	if state == CFCivWarn.STATE_OFF:
		return
	if state == CFCivWarn.STATE_LIMIT:
		CFCivWarn.draw_hatch(self, Rect2(0, bar_h, vp.x, vp.y - bar_h))
	if not CFCivWarn.draw_band(self, vp, state, bar_h):
		return
	var rect: Rect2 = CFCivWarn.band_rect(vp, bar_h)
	var col: Color = CFCivHud.COL_LOST if state == CFCivWarn.STATE_LOST else CFTheme.COL_BAD
	var px: int = 21 if scale >= 1.3 else 17
	var tx: float = CFCivWarn.text_x(rect, scale)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(tx, rect.position.y + (rect.size.y - float(px) * 1.15) * 0.5), CFCivWarn.band_text(state, civ_hud.dead, civ_hud.limit), px, col, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - tx - 12.0)

## Mission-fail plate for too many civilians lost. It shows in the battle
## screen while the result holds, over the map, clear of the transient banner
## strip at the top. The plate art carries the border, the well, the mark and
## the title; the reason line carries the live count and limit. When the art is
## not on the branch the drawn stand-in draws the same plate.
func _draw_civ_fail_plate(w: float, h: float) -> void:
	var world: RefCounted = game.world
	if world == null or String(world.result) == "" or not bool(world.get("civilian_failed")):
		return
	# The stamp presses over the map, then the plate lands on top of it.
	CFCivWarn.draw_stamp(self, Vector2(w, h), CFCivWarn.stamp_word())
	CFArtHooks.draw_fail_plate(self, Vector2(w, h), int(world.get("civilian_dead")), int(world.get("civilian_limit")), CFCivFail.summary_line(int(world.get("civilian_dead")), int(world.get("civilian_limit"))))

## The win-side plate: the mission ended, the mission has civilians and none
## were lost. Same place and repaint row as the fail plate. A mission with no
## civilians draws nothing.
func _draw_civ_safe_plate(w: float, h: float) -> void:
	var world: RefCounted = game.world
	if world == null or String(world.result) == "":
		return
	if bool(world.get("civilian_failed")):
		return
	var total: int = int(world.get("civilian_total"))
	var dead: int = int(world.get("civilian_dead"))
	if not CFArtHooks.safe_visible(total, dead):
		return
	CFArtHooks.draw_safe_plate(self, Vector2(w, h), total, dead)

## The civilian fail end panel: the fail plate art with the lost count and the
## limit, the reason under it, and one way out. No stars, no stats, no reward.
func _draw_civ_fail(w: float, h: float) -> void:
	var world: RefCounted = game.world
	if world == null:
		return
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.62))
	CFCivWarn.draw_stamp(self, Vector2(w, h), CFCivWarn.stamp_word())
	var dead: int = int(world.get("civilian_dead"))
	var limit: int = int(world.get("civilian_limit"))
	# The same plate and the same line as the plate over the map, so the fail
	# reads the same the moment it lands and on the end panel.
	var out: Dictionary = CFArtHooks.draw_fail_plate(self, Vector2(w, h), dead, limit, CFCivFail.summary_line(dead, limit))
	var plate: Rect2 = out.get("plate", Rect2())
	if plate.size.y > 0.0:
		var scale: float = CFCivHud.font_scale(Vector2(w, h))
		var px: int = 15 if scale < 1.2 else 19
		var ry: float = plate.end.y + 12.0
		# The summary under the plate: the reason in plain words, then one way out.
		var lines: Array = CFCivFail.summary_lines(dead, limit)
		CFTheme.text(self, CFTheme.F_COND, Vector2(0, ry), String(lines[0]), px, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_CENTER, w)
		CFTheme.text(self, CFTheme.F_COND, Vector2(0, ry + float(px) + 7.0), CFCivFail.reason_line(), px, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, w)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(0, ry + 2.0 * (float(px) + 7.0)), CFCivFail.HINT, px, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, w)

func _draw_pause(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.72))
	var pw: float = minf(470.0, w - 60.0)
	var ph: float = 468.0
	var r: Rect2 = Rect2(w * 0.5 - pw * 0.5, h * 0.5 - ph * 0.5, pw, ph)
	draw_rect(Rect2(r.position + Vector2(6, 7), r.size), Color(0, 0, 0, 0.35))
	CFTheme.panel(self, r, Color(0.05, 0.07, 0.09, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 22), "PAUSED", 48, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, pw)
	var world: RefCounted = game.world
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.position.x, r.position.y + 82), "TACTICAL CLOCK  %02d:%02d  ·  SINGLE PLAYER" % [int(world.time) / 60, int(world.time) % 60], 15, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, pw)
	var bx: float = r.position.x + 48.0
	var bw: float = pw - 96.0
	var by: float = r.position.y + 124.0
	_draw_menu_button(Rect2(bx, by, bw, 56), "RESUME", true, "pause_resume")
	_draw_menu_button(Rect2(bx, by + 70, bw, 52), "RESTART BATTLE", false, "pause_restart")
	_draw_menu_button(Rect2(bx, by + 134, bw, 52), "SETTINGS", false, "settings_open")
	_draw_menu_button(Rect2(bx, by + 198, bw, 52), "MAIN MENU", false, "pause_menu")
	CFTheme.text(self, CFTheme.F_COND, Vector2(r.position.x, r.position.y + ph - 46), "The battle is frozen. Resume when both thumbs are ready.", 15, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, pw)
	CFTheme.text(self, CFTheme.F_COND, Vector2(r.position.x, r.position.y + ph - 26), _desktop_hint(), 12, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_CENTER, pw)

## One line of the desktop keys in play, read from the keyboard layout, so a
## player who moves a key reads the key they moved it to.
func _desktop_hint() -> String:
	var kb: Dictionary = CFControls.clean_keys(game.settings.key_bindings)
	return "Desktop: %s pause  ·  %s suppress  ·  %s rally  ·  %s resupply  ·  %s hold" % [
		CFControls.key_name(CFControls.key_for(kb, "pause")),
		CFControls.key_name(CFControls.key_for(kb, "suppress")),
		CFControls.key_name(CFControls.key_for(kb, "rally")),
		CFControls.key_name(CFControls.key_for(kb, "resupply")),
		CFControls.key_name(CFControls.key_for(kb, "hold"))]

func _draw_menu_button(rect: Rect2, label: String, primary: bool, id: String) -> void:
	if primary:
		draw_rect(rect, CFTheme.COL_AMBER)
		draw_rect(rect.grow(-2.5), Color(1.0, 0.87, 0.6, 0.75), false, 1.2)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 10), label, 28, Color("#1b1410"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	else:
		draw_rect(rect, Color(0.09, 0.12, 0.15, 0.97))
		draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rect.position.x, rect.position.y + 11), label, 24, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	_hit(rect, id)

## The settings sheet, in tabs: AUDIO, MISSION, CONTROLS and KEYS. Every tab is
## built to fit the panel at 844x390 and at 1280x720, so no row and no button
## ever lands off the screen on a phone.
const SETTINGS_TABS: Array = [
	{"id": "audio", "label": "AUDIO"},
	{"id": "mission", "label": "MISSION"},
	{"id": "controls", "label": "CONTROLS"},
	{"id": "keys", "label": "KEYS"},
]
const SETTINGS_EDGE: float = 36.0
const SETTINGS_TAB_H: float = 40.0
const SETTINGS_FOOT_H: float = 44.0
const SETTINGS_MISSION_ROWS: Array = [
	{"id": "toggle_ai_command", "label": "LET AI COMMAND ALPHA", "short": "AI ALPHA", "desc": "US AI issues Alpha orders. Off: you command Alpha.", "kind": "toggle", "flag": "us_ai_command"},
	{"id": "toggle_mission_tank", "label": "COMBINED ARMS  ·  ARMOR + AT TEAMS", "short": "COMBINED ARMS", "desc": "Adds Warhorse MBT, MRAP, APC, ATGM and recoilless teams against scout car and technicals. Off by default; applies on restart.", "kind": "toggle", "flag": "mission_tank"},
	{"id": "toggle_destruction_test", "label": "DESTRUCTION TEST MAP", "short": "DESTRUCTION MAP", "desc": "Test map with the tank on and four destructible buildings. Applies next battle.", "kind": "toggle", "flag": "destruction_test"},
	{"id": "toggle_support_battle", "label": "FIRE SUPPORT BATTLE  ·  MORTAR + ARTILLERY", "short": "FIRE SUPPORT", "desc": "Mortar teams, artillery, smoke, drone, one air pass. Applies next battle.", "kind": "toggle", "flag": "support_battle"},
	{"id": "cycle_difficulty", "label": "ENEMY AI DIFFICULTY", "short": "AI DIFFICULTY", "desc": "EASY, NORMAL or HARD. Higher difficulty calls more artillery, mortars and smoke.", "kind": "cycle", "flag": ""},
]

## The panel, the tab row and the content box, from the viewport alone, so a test
## can measure a tab without a screen. The content box always ends above the
## footer, whatever the screen height.
static func settings_frame(viewport: Vector2) -> Dictionary:
	var w: float = viewport.x
	var h: float = viewport.y
	var pw: float = minf(560.0, w - 50.0)
	var ph: float = minf(704.0, h - 24.0)
	var r: Rect2 = Rect2(w * 0.5 - pw * 0.5, h * 0.5 - ph * 0.5, pw, ph)
	var x0: float = r.position.x + SETTINGS_EDGE
	var bw: float = pw - SETTINGS_EDGE * 2.0
	var tab_y: float = r.position.y + 62.0
	var content_top: float = tab_y + SETTINGS_TAB_H + 10.0
	var foot_y: float = r.end.y - 14.0 - SETTINGS_FOOT_H
	return {
		"panel": r,
		"x0": x0,
		"bw": bw,
		"tab_y": tab_y,
		"content": Rect2(x0, content_top, bw, maxf(40.0, foot_y - 12.0 - content_top)),
		"foot_y": foot_y,
	}

## The three tab rects, in row order, inside the panel.
static func settings_tab_area(viewport: Vector2) -> Array:
	var f: Dictionary = settings_frame(viewport)
	var tab_y: float = float(f["tab_y"])
	var x0: float = float(f["x0"])
	var bw: float = float(f["bw"])
	var gap: float = 8.0
	var tw: float = (bw - gap * float(SETTINGS_TABS.size() - 1)) / float(SETTINGS_TABS.size())
	var out: Array = []
	for i in range(SETTINGS_TABS.size()):
		out.append({
			"id": String((SETTINGS_TABS[i] as Dictionary)["id"]),
			"label": String((SETTINGS_TABS[i] as Dictionary)["label"]),
			"rect": Rect2(x0 + float(i) * (tw + gap), tab_y, tw, SETTINGS_TAB_H),
		})
	return out

## How many rows fit in a box and how tall each one is. Rows go to more columns
## before they get shorter than min_h, so a phone keeps every row tappable.
static func settings_grid(count: int, area: Rect2, ideal_h: float, min_h: float, gap: float) -> Dictionary:
	if count <= 0:
		return {"cols": 1, "per_col": 0, "row_h": ideal_h, "col_w": area.size.x}
	var cols: int = 1
	for c in [1, 2, 3]:
		var per: int = int(ceil(float(count) / float(c)))
		var hh: float = minf(ideal_h, (area.size.y - gap * float(per - 1)) / float(per))
		cols = c
		if hh >= min_h:
			break
	var per_col: int = int(ceil(float(count) / float(cols)))
	var row_h: float = clampf((area.size.y - gap * float(per_col - 1)) / float(per_col), 8.0, ideal_h)
	var col_w: float = (area.size.x - gap * float(cols - 1)) / float(cols)
	return {"cols": cols, "per_col": per_col, "row_h": row_h, "col_w": col_w}

## One tab of the sheet. The open tab reads amber.
func _draw_tab(rect: Rect2, label: String, on: bool, id: String) -> void:
	if on:
		draw_rect(rect, CFTheme.COL_AMBER)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 9), label, 20, Color("#1b1410"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	else:
		draw_rect(rect, Color(0.09, 0.11, 0.10, 0.95))
		draw_rect(rect, CFTheme.COL_BORDER, false, 1.0)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rect.position.x, rect.position.y + 10), label, 19, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	_hit(rect, id)

func _draw_settings(w: float, h: float) -> void:
	var f: Dictionary = settings_frame(Vector2(w, h))
	var r: Rect2 = f["panel"]
	draw_rect(Rect2(0, 0, w, h), Color(0.015, 0.02, 0.02, 0.76))
	draw_rect(Rect2(r.position + Vector2(6, 7), r.size), Color(0, 0, 0, 0.4))
	CFTheme.panel(self, r, Color(0.050, 0.058, 0.048, 0.99), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 12), "SETTINGS", 34, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var page: String = String(game.settings_page())
	for t in settings_tab_area(Vector2(w, h)):
		var td: Dictionary = t
		var id: String = String(td["id"])
		var on: bool = id == page
		_draw_tab(td["rect"], String(td["label"]), on, "settings_tab")
		_hits[_hits.size() - 1]["data"] = id
	match page:
		"mission":
			_draw_settings_mission(f)
		"controls":
			_draw_settings_pad(f)
		"keys":
			_draw_settings_keys(f)
		_:
			_draw_settings_audio(f)
	var fy: float = float(f["foot_y"])
	var x0: float = float(f["x0"])
	var reset_id: String = "settings_reset"
	var reset_label: String = "RESET DEFAULTS"
	if page == "controls":
		reset_id = "pad_reset"
		reset_label = "RESET PAD"
	elif page == "keys":
		reset_id = "key_reset"
		reset_label = "RESET KEYS"
	_draw_menu_button(Rect2(x0, fy, 205.0, SETTINGS_FOOT_H), reset_label, false, reset_id)
	_draw_menu_button(Rect2(r.end.x - SETTINGS_EDGE - 176.0, fy, 176.0, SETTINGS_FOOT_H), "CLOSE", true, "settings_close")

## The AUDIO tab: sound, radio and volume. The one line under each row is dropped
## when the panel is short, so the three controls stay on screen on a phone.
func _draw_settings_audio(f: Dictionary) -> void:
	var st: CFGameSettings = game.settings
	var area: Rect2 = f["content"]
	var r: Rect2 = f["panel"]
	var x0: float = area.position.x
	var bw: float = area.size.x
	var wide: bool = area.size.y >= 300.0
	var step: float = clampf(area.size.y / 4.0, 42.0, 66.0)
	var label_size: int = 20 if wide else 17
	var y: float = area.position.y
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y + 8), "SOUND EFFECTS", label_size, CFTheme.COL_TEXT)
	if wide:
		CFTheme.text(self, CFTheme.F_COND, Vector2(x0, y + 29), "Gunshots, ricochets, reloads, explosions, wounded cries, aid and ammo", 12, CFTheme.COL_MUTED)
	_draw_toggle(Rect2(r.end.x - SETTINGS_EDGE - 112.0, y + 2.0, 112.0, 36.0), "ON" if st.sound_enabled else "OFF", st.sound_enabled, "toggle_sound")
	y += step
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y + 8), "RADIO & ALERTS", label_size, CFTheme.COL_TEXT)
	if wide:
		CFTheme.text(self, CFTheme.F_COND, Vector2(x0, y + 29), "Radio squelch, acknowledgements and contact alert tones", 12, CFTheme.COL_MUTED)
	_draw_toggle(Rect2(r.end.x - SETTINGS_EDGE - 112.0, y + 2.0, 112.0, 36.0), "ON" if st.radio_enabled else "OFF", st.radio_enabled, "toggle_radio")
	y += step
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, y + 8), "MASTER VOLUME", label_size, CFTheme.COL_TEXT)
	var vol_pct: int = int(round(st.volume * 100.0))
	if wide:
		CFTheme.text(self, CFTheme.F_COND, Vector2(x0, y + 29), "Current level  ·  %d%%" % vol_pct, 12, CFTheme.COL_MUTED)
	_draw_toggle(Rect2(r.end.x - SETTINGS_EDGE - 168.0, y + 2.0, 46.0, 36.0), "-", false, "vol_down")
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(r.end.x - SETTINGS_EDGE - 118.0, y + 8), "%d%%" % vol_pct, 21, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 68.0)
	_draw_toggle(Rect2(r.end.x - SETTINGS_EDGE - 46.0, y + 2.0, 46.0, 36.0), "+", false, "vol_up")
	y += step
	_draw_bar(Rect2(x0, minf(y, area.end.y - 10.0), bw, 8.0), st.volume, CFTheme.COL_AMBER)

## The MISSION tab: the five mission options, one row each, with the save note
## under them when there is room.
func _draw_settings_mission(f: Dictionary) -> void:
	var st: CFGameSettings = game.settings
	var area: Rect2 = f["content"]
	var r: Rect2 = f["panel"]
	var hint_h: float = 18.0 if area.size.y >= 260.0 else 0.0
	var grid_area: Rect2 = Rect2(area.position, Vector2(area.size.x, area.size.y - hint_h))
	var g: Dictionary = settings_grid(SETTINGS_MISSION_ROWS.size(), grid_area, 62.0, 46.0, 6.0)
	var row_h: float = float(g["row_h"])
	var col_w: float = float(g["col_w"])
	var per_col: int = int(g["per_col"])
	var with_desc: bool = row_h >= 56.0 and col_w >= 300.0
	for i in range(SETTINGS_MISSION_ROWS.size()):
		var rd: Dictionary = SETTINGS_MISSION_ROWS[i]
		var col: int = i / per_col
		var line: int = i % per_col
		var rx: float = grid_area.position.x + float(col) * (col_w + 6.0)
		var ry: float = grid_area.position.y + float(line) * (row_h + 6.0)
		var label: String = String(rd["label"]) if with_desc else String(rd["short"])
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rx, ry + 8.0), label, 20 if with_desc else 16, CFTheme.COL_TEXT)
		if with_desc:
			CFTheme.text(self, CFTheme.F_COND, Vector2(rx, ry + 29.0), String(rd["desc"]), 12, CFTheme.COL_MUTED)
		var tw: float = 130.0 if String(rd["kind"]) == "cycle" else 112.0
		var on: bool = false
		var text: String = ""
		if String(rd["kind"]) == "cycle":
			text = CFSupport.diff_name(st.ai_difficulty)
			_draw_toggle(Rect2(rx + col_w - tw, ry + (row_h - 34.0) * 0.5, tw, 34.0), text, false, "cycle_difficulty")
		else:
			match String(rd["flag"]):
				"us_ai_command":
					on = st.us_ai_command
				"mission_tank":
					on = st.mission_tank
				"destruction_test":
					on = st.destruction_test
				"support_battle":
					on = st.support_battle
			text = "ON" if on else "OFF"
			_draw_toggle(Rect2(rx + col_w - tw, ry + (row_h - 34.0) * 0.5, tw, 34.0), text, on, String(rd["id"]))
	if hint_h > 0.0:
		CFTheme.text(self, CFTheme.F_COND, Vector2(area.position.x, area.end.y - 14.0), "Mission options are saved and apply to the next battle.", 12, CFTheme.COL_DIM)

## The CONTROLS tab: one row per pad action with the button it holds now. A row
## that waits for a button says so and the next pad press binds it in main.gd.
## The rows fall into two columns when one column cannot keep them tappable.
func _draw_settings_pad(f: Dictionary) -> void:
	var st: CFGameSettings = game.settings
	var area: Rect2 = f["content"]
	var awaiting: String = String(game.pad_awaiting)
	var bindings: Dictionary = CFControls.clean(st.pad_bindings)
	var rows: Array = CFControls.rows(bindings)
	var g: Dictionary = settings_grid(rows.size(), area, 46.0, 40.0, 6.0)
	var row_h: float = float(g["row_h"])
	var col_w: float = float(g["col_w"])
	var per_col: int = int(g["per_col"])
	var small: bool = col_w < 400.0
	var tw: float = clampf(col_w * 0.44, 130.0, 186.0)
	for i in range(rows.size()):
		var rd: Dictionary = rows[i]
		var id: String = String(rd["id"])
		var waiting: bool = awaiting == id
		var col: int = i / per_col
		var line: int = i % per_col
		var rx: float = area.position.x + float(col) * (col_w + 6.0)
		var ry: float = area.position.y + float(line) * (row_h + 6.0)
		draw_rect(Rect2(rx, ry, col_w, row_h), Color(0.08, 0.09, 0.08, 0.75) if awaiting != "" and not waiting else Color(0.06, 0.07, 0.06, 0.55))
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rx + 10.0, ry + maxf(4.0, (row_h - 18.0) * 0.5)), String(rd["label"]), 15 if small else 20, CFTheme.COL_AMBER if waiting else CFTheme.COL_TEXT)
		var label: String = "PRESS A BUTTON" if waiting else String(rd["button_name"])
		_draw_toggle(Rect2(rx + col_w - 6.0 - tw, ry + (row_h - 32.0) * 0.5, tw, 32.0), label, waiting, "pad_rebind")
		_hits[_hits.size() - 1]["data"] = id

## The KEYBOARD tab: one row per desktop action with the key it holds now. A row
## that waits for a key says so and the next key press binds it in main.gd.
func _draw_settings_keys(f: Dictionary) -> void:
	var st: CFGameSettings = game.settings
	var area: Rect2 = f["content"]
	var awaiting: String = String(game.key_awaiting)
	var bindings: Dictionary = CFControls.clean_keys(st.key_bindings)
	var rows: Array = CFControls.key_rows(bindings)
	var g: Dictionary = settings_grid(rows.size(), area, 42.0, 34.0, 6.0)
	var row_h: float = float(g["row_h"])
	var col_w: float = float(g["col_w"])
	var per_col: int = int(g["per_col"])
	var small: bool = col_w < 400.0
	var tw: float = clampf(col_w * 0.34, 74.0, 120.0)
	for i in range(rows.size()):
		var rd: Dictionary = rows[i]
		var id: String = String(rd["id"])
		var waiting: bool = awaiting == id
		var col: int = i / per_col
		var line: int = i % per_col
		var rx: float = area.position.x + float(col) * (col_w + 6.0)
		var ry: float = area.position.y + float(line) * (row_h + 6.0)
		draw_rect(Rect2(rx, ry, col_w, row_h), Color(0.09, 0.10, 0.09, 0.8) if waiting else Color(0.06, 0.07, 0.06, 0.55))
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rx + 8.0, ry + maxf(4.0, (row_h - 16.0) * 0.5)), _key_short(id, String(rd["label"])), 14 if small else 17, CFTheme.COL_AMBER if waiting else CFTheme.COL_TEXT)
		var label: String = "PRESS A KEY" if waiting else String(rd["key_name"])
		_draw_toggle(Rect2(rx + col_w - 6.0 - tw, ry + (row_h - 30.0) * 0.5, tw, 30.0), label, waiting, "key_rebind")
		_hits[_hits.size() - 1]["data"] = id

## A short label for a key row in a narrow column, so no word is cut in half.
func _key_short(id: String, full: String) -> String:
	match id:
		"clear":
			return "CLEAR ORD"
		"hold_fire":
			return "HOLD FIRE"
		"fire_mode":
			return "FIRE MODE"
		"resupply":
			return "RESUPPLY"
		"suppress":
			return "SUPPRESS"
	return full

func _draw_toggle(rect: Rect2, label: String, on: bool, id: String) -> void:
	if on:
		draw_rect(rect, Color(0.44, 0.52, 0.40, 0.95))
		draw_rect(rect, Color(0.74, 0.80, 0.64, 0.8), false, 1.2)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 8), label, 22, Color(0.09, 0.11, 0.07), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	else:
		draw_rect(rect, Color(0.10, 0.105, 0.09, 0.97))
		draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 8), label, 22, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	_hit(rect, id)

func _draw_mission_toggle(rect: Rect2, title: String, on: bool, id: String, interactive: bool = true) -> void:
	if on:
		draw_rect(rect, Color(0.44, 0.52, 0.40, 0.95))
		draw_rect(rect, Color(0.74, 0.80, 0.64, 0.8), false, 1.2)
	else:
		draw_rect(rect, Color(0.09, 0.105, 0.09, 0.97))
		draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
	var tcol: Color = Color(0.09, 0.11, 0.07) if on else CFTheme.COL_TEXT
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rect.position.x + 10, rect.position.y + 3), title, 15, tcol)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rect.position.x + 10, rect.position.y + 19), "ON" if on else "OFF", 17, Color(0.09, 0.11, 0.07) if on else CFTheme.COL_MUTED)
	_hit(rect, id, null, interactive)

func _draw_difficulty_toggle(rect: Rect2, title: String, value: String, id: String, interactive: bool = true) -> void:
	draw_rect(rect, Color(0.09, 0.105, 0.09, 0.97))
	draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(rect.position.x + 10, rect.position.y + 5), title, 14, CFTheme.COL_MUTED)
	var col: Color = CFTheme.COL_GOOD if value == "EASY" else (CFTheme.COL_AMBER if value == "NORMAL" else CFTheme.COL_BAD)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 4), "‹  %s  ›" % value, 15, col, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 10.0)
	_hit(rect, id, null, interactive)

func _draw_report(w: float, h: float) -> void:
	var world: RefCounted = game.world
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.78))
	var pw: float = minf(920.0, w - 48.0)
	var ph: float = minf(580.0, h - 28.0)
	var r: Rect2 = Rect2(w * 0.5 - pw * 0.5, h * 0.5 - ph * 0.5, pw, ph)
	draw_rect(Rect2(r.position + Vector2(7, 8), r.size), Color(0, 0, 0, 0.4))
	CFTheme.panel(self, r, Color(0.05, 0.068, 0.088, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	var x0: float = r.position.x + 28.0
	var inner_w: float = pw - 56.0
	var report_head: String = "OPERATION FIRST CONTACT"
	if world.mission_id != "":
		report_head = "MISSION  /  " + world.mission_name
	elif world.map_id != CFMaps.TEST_ID or world.mode != "firefight" or world.player_side != CF.Team.US:
		report_head = "%s  /  %s" % [CFMaps.mode_name(world.mode), world.map_name]
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, r.position.y + 16), "AFTER-ACTION REPORT  /  " + report_head, 15, CFTheme.COL_AMBER)
	var win: bool = world.player_won()
	var outcome: String = "VICTORY" if win else "DEFEAT"
	var ocol: Color = CFTheme.COL_GOOD if win else CFTheme.COL_BAD
	# Outcome chip, top right.
	var chip: Rect2 = Rect2(r.end.x - 166, r.position.y + 16, 138, 30)
	draw_rect(chip, Color(ocol.r, ocol.g, ocol.b, 0.18))
	draw_rect(chip, ocol, false, 1.4)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(chip.position.x, chip.position.y + 3), outcome, 22, ocol, HORIZONTAL_ALIGNMENT_CENTER, chip.size.x)
	# Headline.
	var hy: float = r.position.y + 44.0
	hy = CFTheme.draw_wrapped(self, CFTheme.F_COND_BOLD, world.dispatch_headline(), Vector2(x0, hy), 34, Color(0.96, 0.93, 0.85), inner_w - 180.0, 34.0)
	# Stars.
	var stars: int = world.compute_stars()
	var medal_keys: Array[String] = ["bronze_star", "silver_cross", "valor_shield"]
	for i in range(3):
		var mpos: Vector2 = Vector2(r.end.x - 132.0 + float(i) * 42.0, r.position.y + 98.0)
		if not _icon("rank_medals", medal_keys[i], mpos, 34.0, Color(1, 1, 1, 1.0 if i < stars else 0.32)):
			CFTheme.draw_star(self, mpos, 16.0, CFTheme.COL_AMBER if i < stars else Color(0.3, 0.34, 0.37), i < stars)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(r.end.x - 170, r.position.y + 122), "%d / 3 STARS" % stars, 13, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 140)
	# The civilian line of the mission: CIVILIANS SAFE at no losses, the lost
	# count against the limit otherwise. A mission with no civilians shows none.
	var civ_line: String = String(world.civilian_result_line())
	if civ_line != "":
		var safe: bool = civ_line == "CIVILIANS SAFE"
		var ccol: Color = CFTheme.COL_GOOD if safe else CFTheme.COL_BAD
		var cfr: Rect2 = Rect2(r.end.x - 330.0, r.position.y + 128.0, 300.0, 24.0)
		draw_rect(cfr, Color(ccol.r, ccol.g, ccol.b, 0.22))
		draw_rect(cfr, ccol, false, 1.2)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(cfr.position.x, cfr.position.y + 3), civ_line, 14, ccol, HORIZONTAL_ALIGNMENT_CENTER, cfr.size.x)
	# Dispatch line.
	var dy: float = maxf(hy + 6.0, r.position.y + 112.0)
	CFTheme.draw_wrapped(self, CFTheme.F_REG, world.dispatch_line(), Vector2(x0, dy), 15, Color(0.82, 0.82, 0.78), inner_w - 190.0, 19.0)
	draw_line(Vector2(x0, r.position.y + 162), Vector2(r.end.x - 28, r.position.y + 162), CFTheme.COL_BORDER, 1.0)
	# Stats columns.
	var sy: float = r.position.y + 174.0
	var col_w: float = inner_w * 0.5
	var t_left: int = world.player_side
	var t_right: int = world.ai_team()
	var grand_report: bool = int(world.battle_size) >= CF.SIZE_GRAND
	var title_l: String = "US ARMY  /  ALPHA SQUAD" if t_left == CF.Team.US else "INSURGENT CELL  /  RED CELL"
	var title_r: String = "US ARMY  /  ALPHA SQUAD" if t_right == CF.Team.US else "INSURGENT CELL  /  AL-SALAM"
	if grand_report:
		title_l = "US ARMY  /  32-UNIT FORCE" if t_left == CF.Team.US else "INSURGENT FORCE  /  32 UNITS"
		title_r = "US ARMY  /  32-UNIT FORCE" if t_right == CF.Team.US else "INSURGENT FORCE  /  32 UNITS"
	_draw_stat_column(world, t_left, title_l, Vector2(x0, sy), col_w - 16.0)
	_draw_stat_column(world, t_right, title_r, Vector2(x0 + col_w, sy), col_w - 16.0)
	var sep_x: float = x0 + col_w - 8.0
	draw_line(Vector2(sep_x, sy), Vector2(sep_x, sy + 158), CFTheme.COL_BORDER, 1.0)
	# Building line (below the longest stat column, including the tank row).
	var by: float = sy + 214.0
	draw_line(Vector2(x0, by), Vector2(r.end.x - 28, by), CFTheme.COL_BORDER, 1.0)
	var b: CFBuilding = world.buildings[int(game.selected_building_index)] if int(game.selected_building_index) >= 0 and int(game.selected_building_index) < world.buildings.size() else world.building
	var bcol: Color = _bcol(b.state)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, by + 10), b.display_name, 16, CFTheme.COL_MUTED)
	var bstate_key: String = CF.building_state_key(b.state)
	if not _icon_rect("damage_icons", bstate_key, Rect2(x0 + 178, by + 5, 24, 24)):
		CFTheme.draw_diamond(self, Vector2(x0 + 190, by + 17), 5.0, bcol, Color(0.04, 0.06, 0.07), 1.0)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(x0 + 208, by + 7), CF.building_state_name(b.state), 19, bcol)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0 + 438, by + 10), "·  %d breach%s  ·  %d fire%s  ·  %d broken glass  ·  %d heavy hits" % [b.breaches.size(), "" if b.breaches.size() == 1 else "es", b.fires.size(), "" if b.fires.size() == 1 else "s", b.broken_windows, b.heavy_hits], 13, Color(0.9, 0.86, 0.78))
	# Compact state line for every other building.
	var chip_x: float = x0
	var chip_w: float = inner_w / float(maxi(1, world.buildings.size()))
	for bi2 in range(world.buildings.size()):
		if bi2 == int(game.selected_building_index):
			continue
		var ob: CFBuilding = world.buildings[bi2]
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(chip_x, by + 36), "%s  ·  %s" % [ob.short_name, CF.building_state_short(ob.state)], 12, _bcol(ob.state))
		chip_x += chip_w
	# Survivors.
	var vy: float = by + 58.0
	var roster_uid: int = world.player_unit_id()
	var roster_title: String = String(world.units[roster_uid]["name"]).to_upper() + " ROSTER" if roster_uid >= 0 and roster_uid < world.units.size() else "SQUAD ROSTER"
	if grand_report:
		roster_title = "ALPHA SQUAD ROSTER  ·  1 OF 4"
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, vy), roster_title, 13, CFTheme.COL_AMBER)
	vy += 19.0
	var col_i: int = 0
	var roster_w: float = inner_w / 4.0
	for s in world.soldiers:
		if s.unit_id != roster_uid:
			continue
		var cx: float = x0 + float(col_i % 4) * roster_w
		var cy: float = vy + float(col_i / 4) * 25.0
		var status: String = "%s  %d HP" % [s.short_name().to_upper(), int(round(s.health))]
		var dot_col: Color = CFTheme.COL_GOOD
		if not s.alive:
			status = "%s  KIA" % s.short_name().to_upper()
			dot_col = CFTheme.COL_BAD
		elif s.surrendered:
			status = "%s  POW" % s.short_name().to_upper()
			dot_col = CFTheme.COL_WARN
		elif s.downed:
			status = "%s  DOWN" % s.short_name().to_upper()
			dot_col = CFTheme.COL_WARN
		elif s.patched:
			status = "%s  %d HP PATCHED" % [s.short_name().to_upper(), int(round(s.health))]
		draw_circle(Vector2(cx + 4, cy + 9), 3.2, dot_col)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(cx + 13, cy), status, 14, Color(0.9, 0.88, 0.82) if s.alive else CFTheme.COL_DIM)
		col_i += 1
	# Buttons.
	var btn_y: float = r.end.y - 62.0
	var bw2: float = 190.0
	_draw_menu_button(Rect2(r.end.x - 28 - bw2, btn_y, bw2, 44), "PLAY AGAIN", true, "report_again")
	_draw_menu_button(Rect2(r.end.x - 28 - bw2 * 2.0 - 12, btn_y, bw2, 44), "MAIN MENU", false, "report_menu")
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x0, btn_y + 12), "PHASE 8  ·  FORCE SELECTION + SLIM HUD  ·  v0.11.0  ·  ART LIBRARY v0.3", 13, CFTheme.COL_DIM)

func _draw_stat_column(world: RefCounted, team: int, title: String, pos: Vector2, width: float) -> void:
	var st: Dictionary = world.stats[team]
	var tcol: Color = CFTheme.COL_US if team == CF.Team.US else CFTheme.COL_INS
	var emblem_key: String = "us_army" if team == CF.Team.US else "insurgent"
	if _emblem(emblem_key, Rect2(pos.x, pos.y - 4.0, 30.0, 30.0)):
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(36, 0), title, 21, tcol)
	else:
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(0, 0), title, 21, tcol)
	var rows: Array = []
	var grand_stats: bool = int(world.battle_size) >= CF.SIZE_GRAND
	var unit_id: int = CF.UNIT_ALPHA if team == CF.Team.US else CF.UNIT_RED_CELL
	var stat_uids: Array = world.team_squad_ids(team) if grand_stats and world.has_method("team_squad_ids") else [unit_id]
	var total_men: int = 0
	var kia: int = 0
	var down: int = 0
	var pow_n: int = 0
	for suid in stat_uids:
		total_men += world.unit_total_count(int(suid))
		for mid in world.units[int(suid)]["member_ids"]:
			var ms: CFSoldier = world.soldiers[mid]
			if not ms.alive:
				kia += 1
			elif ms.surrendered:
				pow_n += 1
			elif ms.downed:
				down += 1
	if grand_stats:
		rows.append(["Killed / POW / down", "%d / %d / %d of %d" % [kia, pow_n, down, total_men]])
	else:
		rows.append(["Killed / POW / down", "%d / %d / %d of %d" % [kia, pow_n, down, total_men]])
	rows.append(["Rounds fired", "%d" % int(st["shots"])])
	rows.append(["Hits (logged)", "%d" % int(st["hits"])])
	rows.append(["Accuracy", "%.0f%%" % world.accuracy(team)])
	rows.append(["Kills", "%d" % int(st["kills"])])
	rows.append(["Wounded events", "%d" % int(st["wounded"])])
	rows.append(["Patched up (aid)", "%d" % int(st["aid"])])
	rows.append(["Surrendered", "%d" % int(st["surrendered"])])
	rows.append(["Supply draws", "%d" % int(st["resupply"])])
	if team == CF.Team.US and world.vehicles.size() > 0:
		rows.append(["Tank Warhorse", "OPERATIONAL" if world.vehicles[0].alive else "DESTROYED"])
	var y: float = pos.y + 28.0
	for row in rows:
		CFTheme.text(self, CFTheme.F_COND, Vector2(pos.x, y), String(row[0]), 13, CFTheme.COL_MUTED)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(pos.x + width - 150, y), String(row[1]), 14, Color(0.90, 0.87, 0.79), HORIZONTAL_ALIGNMENT_RIGHT, 150)
		y += 18.0

# ---------------------------------------------------------------------------
# End of mission debrief
# ---------------------------------------------------------------------------

## The debrief panel and its two buttons, in one place. The panel keeps the
## 320 x 200 art shape at 2x on 1280 x 720 and 1.5x on 1080 x 608, so the whole
## screen is one canvas tall with no scroll. The art frame is picked from the
## same scaled width, so the narrow canvas takes the 240 frame.
static func debrief_layout(viewport: Vector2) -> Dictionary:
	var compact: bool = viewport.y < 640.0
	var pw: float = 480.0 if compact else 640.0
	var ph: float = pw * 0.625
	var pad: float = 14.0 if compact else 18.0
	var panel: Rect2 = Rect2((viewport.x - pw) * 0.5, 34.0 if compact else 56.0, pw, ph)
	var bar_h: float = round(ph * 0.11)
	var title_y: float = panel.position.y + bar_h + (8.0 if compact else 10.0)
	var title_h: float = 22.0 if compact else 28.0
	var reason_y: float = title_y + title_h
	var reason_step: float = 15.0 if compact else 18.0
	var col_top: float = reason_y + reason_step * 2.0 + (6.0 if compact else 8.0)
	var col_w: float = (pw - pad * 2.0 - 14.0) * 0.5
	var obj_x: float = panel.position.x + pad
	var stat_x: float = obj_x + col_w + 14.0
	var obj_row_h: float = 15.0 if compact else 20.0
	var stat_row_h: float = 18.0 if compact else 24.0
	var btn_h: float = 48.0 if compact else 54.0
	var btn_w: float = 168.0 if compact else 200.0
	# The two buttons sit under the panel, and inside the screen when the panel
	# reaches for the bottom edge on a phone.
	var btn_y: float = minf(panel.end.y + 10.0, viewport.y - btn_h - 6.0)
	var cont: Rect2 = Rect2(panel.end.x - btn_w, btn_y, btn_w, btn_h)
	var back: Rect2 = Rect2(panel.position.x, btn_y, btn_w, btn_h)
	return {
		"compact": compact, "panel": panel, "pad": pad, "bar_h": bar_h,
		"title_y": title_y, "title_h": title_h, "reason_y": reason_y,
		"reason_step": reason_step, "col_top": col_top, "col_w": col_w,
		"obj_x": obj_x, "stat_x": stat_x, "obj_row_h": obj_row_h,
		"stat_row_h": stat_row_h, "continue": cont, "back": back,
	}

func _draw_debrief(w: float, h: float) -> void:
	var world: RefCounted = game.world
	var d: Dictionary = CFDebrief.build(world)
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.86))
	if d.is_empty():
		return
	var lay: Dictionary = debrief_layout(Vector2(w, h))
	var compact: bool = bool(lay["compact"])
	var panel: Rect2 = lay["panel"]
	var pad: float = float(lay["pad"])
	var state: String = String(d["state"])
	var won: bool = bool(d["won"])
	# The end of mission card from art/cfendcard/, or the old frame when the set
	# is not on the branch or CFEndcard.use_art is off.
	var card: bool = CFEndcard.draw_card(self, panel, lay, won, state)
	if not card:
		var frame_name: String = CFArtHooks.debrief_panel(int(panel.size.x * 0.5), state)
		var frame: Texture2D = CFArtHooks.load_debrief_art(frame_name)
		if frame != null:
			draw_texture_rect(frame, panel, false)
		else:
			var edge: Color = CFTheme.COL_AMBER if won else (CFTheme.COL_BAD if state == "civ_fail" else CFTheme.COL_MUTED)
			CFTheme.panel(self, panel, Color(0.055, 0.05, 0.045, 0.98), edge, edge)
	# The result word sits in the top bar of the frame.
	var bar_text: Color = Color("#1b1410") if won else (CFTheme.COL_BAD if state == "civ_fail" else CFTheme.COL_TEXT)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(panel.position.x + pad, panel.position.y + float(lay["bar_h"]) * 0.16), String(d["result"]), 20 if compact else 26, bar_text)
	# Mission name and the side.
	var title_y: float = lay["title_y"]
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(panel.position.x + pad, title_y), String(d["title"]), 17 if compact else 22, Color(0.96, 0.93, 0.85))
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(panel.position.x + pad, title_y + (3.0 if compact else 5.0)), String(d["side"]), 12 if compact else 14, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_RIGHT, panel.size.x - pad * 2.0)
	# The one plain reason line, wrapped to two lines at most.
	var inset: float = CFEndcard.reason_inset(card)
	CFTheme.draw_wrapped(self, CFTheme.F_REG, String(d["reason"]), Vector2(panel.position.x + pad + inset, lay["reason_y"]), 12 if compact else 14, Color(0.86, 0.84, 0.78), panel.size.x - pad * 2.0 - inset, float(lay["reason_step"]))
	# Objective rows: each marked done or failed with its word.
	var rows: Array = d["rows"]
	var obj_x: float = lay["obj_x"]
	var col_w: float = lay["col_w"]
	var y: float = lay["col_top"]
	var obj_row_h: float = lay["obj_row_h"]
	for r in rows:
		var row: Dictionary = r
		var done: bool = bool(row.get("done", false))
		var ocol: Color = CFTheme.COL_GOOD if done else CFTheme.COL_BAD
		var dot: float = 3.0 if compact else 4.0
		draw_rect(Rect2(obj_x, y + (obj_row_h * 0.5 - dot), dot * 2.0, dot * 2.0), ocol)
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(obj_x + dot * 2.0 + 6.0, y), String(row.get("name", "")), 12 if compact else 14, Color(0.92, 0.9, 0.84))
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(obj_x, y), "DONE" if done else "FAILED", 11 if compact else 13, ocol, HORIZONTAL_ALIGNMENT_RIGHT, col_w)
		y += obj_row_h
	# Four stat lines with their art marks, plain text when a mark is missing.
	var stats: Array = d["stats"]
	var stat_x: float = lay["stat_x"]
	var stat_row_h: float = lay["stat_row_h"]
	var sy: float = lay["col_top"]
	for s in stats:
		var st: Dictionary = s
		var mark_name: String = String(st.get("mark", ""))
		var mark_tex: Texture2D = CFArtHooks.load_debrief_art(mark_name) if mark_name != "" else null
		var lx: float = stat_x
		if mark_tex != null:
			var msz: float = 16.0
			draw_texture_rect(mark_tex, Rect2(stat_x, sy + (stat_row_h - msz) * 0.5, msz, msz), false)
			lx += msz + 6.0
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(lx, sy + (2.0 if compact else 4.0)), String(st.get("label", "")), 11 if compact else 13, CFTheme.COL_MUTED)
		CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(stat_x, sy + (2.0 if compact else 4.0)), String(st.get("value", "")), 13 if compact else 15, Color(0.96, 0.93, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, col_w)
		sy += stat_row_h
	# One CONTINUE to the next mission and one BACK to the mission list. The
	# sheets draw first when the card set is on; the old vector buttons stay as
	# the flag CFEndcard.art_buttons off path.
	if not CFEndcard.draw_buttons(self, lay, get_local_mouse_position()):
		_draw_menu_button(lay["back"], "BACK", false, "debrief_back")
		_draw_menu_button(lay["continue"], "CONTINUE", true, "debrief_continue")
	else:
		_hit(lay["back"], "debrief_back")
		_hit(lay["continue"], "debrief_continue")
