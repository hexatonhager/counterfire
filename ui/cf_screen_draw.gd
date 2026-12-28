class_name CFScreenDraw
extends RefCounted
## The pause page, the civilian plates, the settings pages (audio, mission, pad
## and keys, with their tabs and toggles) and the debrief and report screens.
##
## Audit item C3 took these 16 draw functions out of ui/game_ui.gd. The
## behaviour is the same, the hit boxes and their order are the same, and
## ui/game_ui.gd keeps a wrapper with the old name and signature for each one.
## Every function takes the CFGameUI node as its first argument and draws
## through it. The static layout helpers stay in ui/game_ui.gd and are called
## through the same node.

static func _draw_pause(v, w: float, h: float) -> void:
	v.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.72))
	var pw: float = minf(470.0, w - 60.0)
	var ph: float = 524.0
	var r: Rect2 = Rect2(w * 0.5 - pw * 0.5, h * 0.5 - ph * 0.5, pw, ph)
	v.draw_rect(Rect2(r.position + Vector2(6, 7), r.size), Color(0, 0, 0, 0.35))
	CFTheme.panel(v, r, Color(0.05, 0.07, 0.09, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 22), "PAUSED", 48, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, pw)
	var world: RefCounted = v.game.world
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x, r.position.y + 82), "TACTICAL CLOCK  %02d:%02d  ·  SINGLE PLAYER" % [int(world.time) / 60, int(world.time) % 60], 15, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, pw)
	var bx: float = r.position.x + 48.0
	var bw: float = pw - 96.0
	var by: float = r.position.y + 124.0
	CFScreenDraw._draw_menu_button(v, Rect2(bx, by, bw, 56), "RESUME", true, "pause_resume")
	CFScreenDraw._draw_menu_button(v, Rect2(bx, by + 70, bw, 52), "RESTART BATTLE", false, "pause_restart")
	CFScreenDraw._draw_menu_button(v, Rect2(bx, by + 134, bw, 52), "SAVE FIGHT", false, "pause_save")
	CFScreenDraw._draw_menu_button(v, Rect2(bx, by + 198, bw, 52), "SETTINGS", false, "settings_open")
	CFScreenDraw._draw_menu_button(v, Rect2(bx, by + 262, bw, 52), "MAIN MENU", false, "pause_menu")
	CFTheme.text(v, CFTheme.F_COND, Vector2(r.position.x, r.position.y + ph - 46), "The battle is frozen. Resume when both thumbs are ready.", 15, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, pw)
	CFTheme.text(v, CFTheme.F_COND, Vector2(r.position.x, r.position.y + ph - 26), CFScreenDraw._desktop_hint(v), 12, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_CENTER, pw)

## One line of the desktop keys in play, read from the keyboard layout, so a
## player who rebinds a key reads the key they bound it to.

static func _desktop_hint(v) -> String:
	var kb: Dictionary = CFControls.clean_keys(v.game.settings.key_bindings)
	return "Desktop: %s pause  ·  %s suppress  ·  %s rally  ·  %s resupply  ·  %s hold" % [
		CFControls.key_name(CFControls.key_for(kb, "pause")),
		CFControls.key_name(CFControls.key_for(kb, "suppress")),
		CFControls.key_name(CFControls.key_for(kb, "rally")),
		CFControls.key_name(CFControls.key_for(kb, "resupply")),
		CFControls.key_name(CFControls.key_for(kb, "hold"))]

static func _draw_menu_button(v, rect: Rect2, label: String, primary: bool, id: String) -> void:
	if primary:
		v.draw_rect(rect, CFTheme.COL_AMBER)
		v.draw_rect(rect.grow(-2.5), Color(1.0, 0.87, 0.6, 0.75), false, 1.2)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 10), label, 28, Color("#1b1410"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	else:
		v.draw_rect(rect, Color(0.09, 0.12, 0.15, 0.97))
		v.draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rect.position.x, rect.position.y + 11), label, 24, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	v._hit(rect, id)

## The settings sheet, in tabs: AUDIO, MISSION, CONTROLS and KEYS. Every tab is
## built to fit the panel at 844x390 and at 1280x720, so no row and no button
## ever lands off the screen on a phone.

static func _draw_tab(v, rect: Rect2, label: String, on: bool, id: String) -> void:
	if on:
		v.draw_rect(rect, CFTheme.COL_AMBER)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 9), label, 20, Color("#1b1410"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	else:
		v.draw_rect(rect, Color(0.09, 0.11, 0.10, 0.95))
		v.draw_rect(rect, CFTheme.COL_BORDER, false, 1.0)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rect.position.x, rect.position.y + 10), label, 19, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	v._hit(rect, id)

static func _draw_settings(v, w: float, h: float) -> void:
	var f: Dictionary = v.settings_frame(Vector2(w, h))
	var r: Rect2 = f["panel"]
	v.draw_rect(Rect2(0, 0, w, h), Color(0.015, 0.02, 0.02, 0.76))
	v.draw_rect(Rect2(r.position + Vector2(6, 7), r.size), Color(0, 0, 0, 0.4))
	CFTheme.panel(v, r, Color(0.050, 0.058, 0.048, 0.99), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 12), "SETTINGS", 34, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var page: String = String(v.game.settings_page())
	for t in v.settings_tab_area(Vector2(w, h)):
		var td: Dictionary = t
		var id: String = String(td["id"])
		var on: bool = id == page
		CFScreenDraw._draw_tab(v, td["rect"], String(td["label"]), on, "settings_tab")
		v._hits[v._hits.size() - 1]["data"] = id
	match page:
		"mission":
			CFScreenDraw._draw_settings_mission(v, f)
		"controls":
			CFScreenDraw._draw_settings_pad(v, f)
		"keys":
			CFScreenDraw._draw_settings_keys(v, f)
		_:
			CFScreenDraw._draw_settings_audio(v, f)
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
	CFScreenDraw._draw_menu_button(v, Rect2(x0, fy, 205.0, v.SETTINGS_FOOT_H), reset_label, false, reset_id)
	CFScreenDraw._draw_menu_button(v, Rect2(r.end.x - v.SETTINGS_EDGE - 176.0, fy, 176.0, v.SETTINGS_FOOT_H), "CLOSE", true, "settings_close")

## The AUDIO tab: sound, radio and volume. The one line under each row is dropped
## when the panel is short, so the three controls stay on screen on a phone.

static func _draw_settings_audio(v, f: Dictionary) -> void:
	var st: CFGameSettings = v.game.settings
	var area: Rect2 = f["content"]
	var r: Rect2 = f["panel"]
	var x0: float = area.position.x
	var bw: float = area.size.x
	var wide: bool = area.size.y >= 300.0
	var step: float = clampf(area.size.y / 4.0, 42.0, 66.0)
	var label_size: int = 20 if wide else 17
	var y: float = area.position.y
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y + 8), "SOUND EFFECTS", label_size, CFTheme.COL_TEXT)
	if wide:
		CFTheme.text(v, CFTheme.F_COND, Vector2(x0, y + 29), "Gunshots, ricochets, reloads, explosions, wounded cries, aid and ammo", 12, CFTheme.COL_MUTED)
	CFScreenDraw._draw_toggle(v, Rect2(r.end.x - v.SETTINGS_EDGE - 112.0, y + 2.0, 112.0, 36.0), "ON" if st.sound_enabled else "OFF", st.sound_enabled, "toggle_sound")
	y += step
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y + 8), "RADIO & ALERTS", label_size, CFTheme.COL_TEXT)
	if wide:
		CFTheme.text(v, CFTheme.F_COND, Vector2(x0, y + 29), "Radio squelch, acknowledgements and contact alert tones", 12, CFTheme.COL_MUTED)
	CFScreenDraw._draw_toggle(v, Rect2(r.end.x - v.SETTINGS_EDGE - 112.0, y + 2.0, 112.0, 36.0), "ON" if st.radio_enabled else "OFF", st.radio_enabled, "toggle_radio")
	y += step
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y + 8), "MASTER VOLUME", label_size, CFTheme.COL_TEXT)
	var vol_pct: int = int(round(st.volume * 100.0))
	if wide:
		CFTheme.text(v, CFTheme.F_COND, Vector2(x0, y + 29), "Current level  ·  %d%%" % vol_pct, 12, CFTheme.COL_MUTED)
	CFScreenDraw._draw_toggle(v, Rect2(r.end.x - v.SETTINGS_EDGE - 168.0, y + 2.0, 46.0, 36.0), "-", false, "vol_down")
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.end.x - v.SETTINGS_EDGE - 118.0, y + 8), "%d%%" % vol_pct, 21, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 68.0)
	CFScreenDraw._draw_toggle(v, Rect2(r.end.x - v.SETTINGS_EDGE - 46.0, y + 2.0, 46.0, 36.0), "+", false, "vol_up")
	y += step
	CFRosterDraw._draw_bar(v, Rect2(x0, minf(y, area.end.y - 10.0), bw, 8.0), st.volume, CFTheme.COL_AMBER)

## The MISSION tab: the five mission options, one row each, with the save note
## under them when there is room.

static func _draw_settings_mission(v, f: Dictionary) -> void:
	var st: CFGameSettings = v.game.settings
	var area: Rect2 = f["content"]
	var r: Rect2 = f["panel"]
	var hint_h: float = 18.0 if area.size.y >= 260.0 else 0.0
	var grid_area: Rect2 = Rect2(area.position, Vector2(area.size.x, area.size.y - hint_h))
	var g: Dictionary = v.settings_grid(v.SETTINGS_MISSION_ROWS.size(), grid_area, 62.0, 46.0, 6.0)
	var row_h: float = float(g["row_h"])
	var col_w: float = float(g["col_w"])
	var per_col: int = int(g["per_col"])
	var with_desc: bool = row_h >= 56.0 and col_w >= 300.0
	for i in range(v.SETTINGS_MISSION_ROWS.size()):
		var rd: Dictionary = v.SETTINGS_MISSION_ROWS[i]
		var col: int = i / per_col
		var line: int = i % per_col
		var rx: float = grid_area.position.x + float(col) * (col_w + 6.0)
		var ry: float = grid_area.position.y + float(line) * (row_h + 6.0)
		var label: String = String(rd["label"]) if with_desc else String(rd["short"])
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rx, ry + 8.0), label, 20 if with_desc else 16, CFTheme.COL_TEXT)
		if with_desc:
			CFTheme.text(v, CFTheme.F_COND, Vector2(rx, ry + 29.0), String(rd["desc"]), 12, CFTheme.COL_MUTED)
		var tw: float = 130.0 if String(rd["kind"]) == "cycle" else 112.0
		var on: bool = false
		var text: String = ""
		if String(rd["kind"]) == "cycle":
			text = CFSupport.diff_name(st.ai_difficulty)
			CFScreenDraw._draw_toggle(v, Rect2(rx + col_w - tw, ry + (row_h - 34.0) * 0.5, tw, 34.0), text, false, "cycle_difficulty")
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
			CFScreenDraw._draw_toggle(v, Rect2(rx + col_w - tw, ry + (row_h - 34.0) * 0.5, tw, 34.0), text, on, String(rd["id"]))
	if hint_h > 0.0:
		CFTheme.text(v, CFTheme.F_COND, Vector2(area.position.x, area.end.y - 14.0), "Mission options are saved and apply to the next battle.", 12, CFTheme.COL_DIM)

## The CONTROLS tab: one row per pad action with the button it holds now. A row
## that waits for a button says so and the next pad press binds it in main.gd.
## The rows fall into two columns when one column cannot keep them tappable.

static func _draw_settings_pad(v, f: Dictionary) -> void:
	var st: CFGameSettings = v.game.settings
	var area: Rect2 = f["content"]
	var awaiting: String = String(v.game.pad_awaiting)
	var note: String = String(v.game.pad_swap_note)
	# One line under the rows says where a swapped button went. The rows give up
	# that strip while the line is up, so no row ever sits under the words.
	var note_h: float = 22.0 if note != "" else 0.0
	var grid_area: Rect2 = Rect2(area.position, Vector2(area.size.x, area.size.y - note_h))
	var bindings: Dictionary = CFControls.clean(st.pad_bindings)
	var rows: Array = CFControls.rows(bindings)
	var g: Dictionary = v.settings_grid(rows.size(), grid_area, 46.0, 40.0, 6.0)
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
		v.draw_rect(Rect2(rx, ry, col_w, row_h), Color(0.08, 0.09, 0.08, 0.75) if awaiting != "" and not waiting else Color(0.06, 0.07, 0.06, 0.55))
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rx + 10.0, ry + maxf(4.0, (row_h - 18.0) * 0.5)), String(rd["label"]), 15 if small else 20, CFTheme.COL_AMBER if waiting else CFTheme.COL_TEXT)
		var label: String = "PRESS A BUTTON" if waiting else String(rd["button_name"])
		CFScreenDraw._draw_toggle(v, Rect2(rx + col_w - 6.0 - tw, ry + (row_h - 32.0) * 0.5, tw, 32.0), label, waiting, "pad_rebind")
		v._hits[v._hits.size() - 1]["data"] = id
	if note_h > 0.0:
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(area.position.x, area.end.y - note_h + 1.0), note, 17, CFTheme.COL_AMBER)

## The KEYBOARD tab: one row per desktop action with the key it holds now. A row
## that waits for a key says so and the next key press binds it in main.gd.

static func _draw_settings_keys(v, f: Dictionary) -> void:
	var st: CFGameSettings = v.game.settings
	var area: Rect2 = f["content"]
	var awaiting: String = String(v.game.key_awaiting)
	var bindings: Dictionary = CFControls.clean_keys(st.key_bindings)
	var rows: Array = CFControls.key_rows(bindings)
	var g: Dictionary = v.settings_grid(rows.size(), area, 42.0, 34.0, 6.0)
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
		v.draw_rect(Rect2(rx, ry, col_w, row_h), Color(0.09, 0.10, 0.09, 0.8) if waiting else Color(0.06, 0.07, 0.06, 0.55))
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rx + 8.0, ry + maxf(4.0, (row_h - 16.0) * 0.5)), CFScreenDraw._key_short(v, id, String(rd["label"])), 14 if small else 17, CFTheme.COL_AMBER if waiting else CFTheme.COL_TEXT)
		var label: String = "PRESS A KEY" if waiting else String(rd["key_name"])
		CFScreenDraw._draw_toggle(v, Rect2(rx + col_w - 6.0 - tw, ry + (row_h - 30.0) * 0.5, tw, 30.0), label, waiting, "key_rebind")
		v._hits[v._hits.size() - 1]["data"] = id

## A short label for a key row in a narrow column, so no word is cut in half.

static func _key_short(v, id: String, full: String) -> String:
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

static func _draw_toggle(v, rect: Rect2, label: String, on: bool, id: String) -> void:
	if on:
		v.draw_rect(rect, Color(0.44, 0.52, 0.40, 0.95))
		v.draw_rect(rect, Color(0.74, 0.80, 0.64, 0.8), false, 1.2)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 8), label, 22, Color(0.09, 0.11, 0.07), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	else:
		v.draw_rect(rect, Color(0.10, 0.105, 0.09, 0.97))
		v.draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 8), label, 22, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	v._hit(rect, id)

static func _draw_mission_toggle(v, rect: Rect2, title: String, on: bool, id: String, interactive: bool = true) -> void:
	if on:
		v.draw_rect(rect, Color(0.44, 0.52, 0.40, 0.95))
		v.draw_rect(rect, Color(0.74, 0.80, 0.64, 0.8), false, 1.2)
	else:
		v.draw_rect(rect, Color(0.09, 0.105, 0.09, 0.97))
		v.draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
	var tcol: Color = Color(0.09, 0.11, 0.07) if on else CFTheme.COL_TEXT
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rect.position.x + 10, rect.position.y + 3), title, 15, tcol)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rect.position.x + 10, rect.position.y + 19), "ON" if on else "OFF", 17, Color(0.09, 0.11, 0.07) if on else CFTheme.COL_MUTED)
	v._hit(rect, id, null, interactive)

static func _draw_difficulty_toggle(v, rect: Rect2, title: String, value: String, id: String, interactive: bool = true) -> void:
	v.draw_rect(rect, Color(0.09, 0.105, 0.09, 0.97))
	v.draw_rect(rect, CFTheme.COL_BORDER, false, 1.2)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rect.position.x + 10, rect.position.y + 5), title, 14, CFTheme.COL_MUTED)
	var col: Color = CFTheme.COL_GOOD if value == "EASY" else (CFTheme.COL_AMBER if value == "NORMAL" else CFTheme.COL_BAD)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rect.position.x, rect.position.y + 4), "‹  %s  ›" % value, 15, col, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 10.0)
	v._hit(rect, id, null, interactive)

static func _draw_report(v, w: float, h: float) -> void:
	var world: RefCounted = v.game.world
	v.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.78))
	var pw: float = minf(920.0, w - 48.0)
	var ph: float = minf(580.0, h - 28.0)
	var r: Rect2 = Rect2(w * 0.5 - pw * 0.5, h * 0.5 - ph * 0.5, pw, ph)
	v.draw_rect(Rect2(r.position + Vector2(7, 8), r.size), Color(0, 0, 0, 0.4))
	CFTheme.panel(v, r, Color(0.05, 0.068, 0.088, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	var x0: float = r.position.x + 28.0
	var inner_w: float = pw - 56.0
	var report_head: String = "OPERATION FIRST CONTACT"
	if world.mission_id != "":
		report_head = "MISSION  /  " + world.mission_name
	elif world.map_id != CFMaps.TEST_ID or world.mode != "firefight" or world.player_side != CF.Team.US:
		report_head = "%s  /  %s" % [CFMaps.mode_name(world.mode), world.map_name]
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, r.position.y + 16), "AFTER-ACTION REPORT  /  " + report_head, 15, CFTheme.COL_AMBER)
	var win: bool = world.player_won()
	var outcome: String = "VICTORY" if win else "DEFEAT"
	var ocol: Color = CFTheme.COL_GOOD if win else CFTheme.COL_BAD
	# Outcome chip, top right.
	var chip: Rect2 = Rect2(r.end.x - 166, r.position.y + 16, 138, 30)
	v.draw_rect(chip, Color(ocol.r, ocol.g, ocol.b, 0.18))
	v.draw_rect(chip, ocol, false, 1.4)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(chip.position.x, chip.position.y + 3), outcome, 22, ocol, HORIZONTAL_ALIGNMENT_CENTER, chip.size.x)
	# Headline.
	var hy: float = r.position.y + 44.0
	hy = CFTheme.draw_wrapped(v, CFTheme.F_COND_BOLD, world.dispatch_headline(), Vector2(x0, hy), 34, Color(0.96, 0.93, 0.85), inner_w - 180.0, 34.0)
	# Stars.
	var stars: int = world.compute_stars()
	var medal_keys: Array[String] = ["bronze_star", "silver_cross", "valor_shield"]
	for i in range(3):
		var mpos: Vector2 = Vector2(r.end.x - 132.0 + float(i) * 42.0, r.position.y + 98.0)
		if not v._icon("rank_medals", medal_keys[i], mpos, 34.0, Color(1, 1, 1, 1.0 if i < stars else 0.32)):
			CFTheme.draw_star(v, mpos, 16.0, CFTheme.COL_AMBER if i < stars else Color(0.3, 0.34, 0.37), i < stars)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.end.x - 170, r.position.y + 122), "%d / 3 STARS" % stars, 13, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 140)
	# The civilian line of the mission: CIVILIANS SAFE at no losses, the lost
	# count against the limit otherwise. A mission with no civilians shows none.
	var civ_line: String = String(world.civilian_result_line())
	if civ_line != "":
		var safe: bool = civ_line == "CIVILIANS SAFE"
		var ccol: Color = CFTheme.COL_GOOD if safe else CFTheme.COL_BAD
		var cfr: Rect2 = Rect2(r.end.x - 330.0, r.position.y + 128.0, 300.0, 24.0)
		v.draw_rect(cfr, Color(ccol.r, ccol.g, ccol.b, 0.22))
		v.draw_rect(cfr, ccol, false, 1.2)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(cfr.position.x, cfr.position.y + 3), civ_line, 14, ccol, HORIZONTAL_ALIGNMENT_CENTER, cfr.size.x)
	# Dispatch line.
	var dy: float = maxf(hy + 6.0, r.position.y + 112.0)
	CFTheme.draw_wrapped(v, CFTheme.F_REG, world.dispatch_line(), Vector2(x0, dy), 15, Color(0.82, 0.82, 0.78), inner_w - 190.0, 19.0)
	v.draw_line(Vector2(x0, r.position.y + 162), Vector2(r.end.x - 28, r.position.y + 162), CFTheme.COL_BORDER, 1.0)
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
	CFScreenDraw._draw_stat_column(v, world, t_left, title_l, Vector2(x0, sy), col_w - 16.0)
	CFScreenDraw._draw_stat_column(v, world, t_right, title_r, Vector2(x0 + col_w, sy), col_w - 16.0)
	var sep_x: float = x0 + col_w - 8.0
	v.draw_line(Vector2(sep_x, sy), Vector2(sep_x, sy + 158), CFTheme.COL_BORDER, 1.0)
	# Building line (below the longest stat column, including the tank row).
	var by: float = sy + 214.0
	v.draw_line(Vector2(x0, by), Vector2(r.end.x - 28, by), CFTheme.COL_BORDER, 1.0)
	var b: CFBuilding = world.buildings[int(v.game.selected_building_index)] if int(v.game.selected_building_index) >= 0 and int(v.game.selected_building_index) < world.buildings.size() else world.building
	var bcol: Color = v._bcol(b.state)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, by + 10), b.display_name, 16, CFTheme.COL_MUTED)
	var bstate_key: String = CF.building_state_key(b.state)
	if not v._icon_rect("damage_icons", bstate_key, Rect2(x0 + 178, by + 5, 24, 24)):
		CFTheme.draw_diamond(v, Vector2(x0 + 190, by + 17), 5.0, bcol, Color(0.04, 0.06, 0.07), 1.0)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(x0 + 208, by + 7), CF.building_state_name(b.state), 19, bcol)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0 + 438, by + 10), "·  %d breach%s  ·  %d fire%s  ·  %d broken glass  ·  %d heavy hits" % [b.breaches.size(), "" if b.breaches.size() == 1 else "es", b.fires.size(), "" if b.fires.size() == 1 else "s", b.broken_windows, b.heavy_hits], 13, Color(0.9, 0.86, 0.78))
	# Compact state line for every other building.
	var chip_x: float = x0
	var chip_w: float = inner_w / float(maxi(1, world.buildings.size()))
	for bi2 in range(world.buildings.size()):
		if bi2 == int(v.game.selected_building_index):
			continue
		var ob: CFBuilding = world.buildings[bi2]
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(chip_x, by + 36), "%s  ·  %s" % [ob.short_name, CF.building_state_short(ob.state)], 12, v._bcol(ob.state))
		chip_x += chip_w
	# Survivors.
	var vy: float = by + 58.0
	var roster_uid: int = world.player_unit_id()
	var roster_title: String = String(world.units[roster_uid]["name"]).to_upper() + " ROSTER" if roster_uid >= 0 and roster_uid < world.units.size() else "SQUAD ROSTER"
	if grand_report:
		roster_title = "ALPHA SQUAD ROSTER  ·  1 OF 4"
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, vy), roster_title, 13, CFTheme.COL_AMBER)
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
		v.draw_circle(Vector2(cx + 4, cy + 9), 3.2, dot_col)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(cx + 13, cy), status, 14, Color(0.9, 0.88, 0.82) if s.alive else CFTheme.COL_DIM)
		col_i += 1
	# Buttons.
	var btn_y: float = r.end.y - 62.0
	var bw2: float = 190.0
	CFScreenDraw._draw_menu_button(v, Rect2(r.end.x - 28 - bw2, btn_y, bw2, 44), "PLAY AGAIN", true, "report_again")
	CFScreenDraw._draw_menu_button(v, Rect2(r.end.x - 28 - bw2 * 2.0 - 12, btn_y, bw2, 44), "MAIN MENU", false, "report_menu")
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, btn_y + 12), "PHASE 8  ·  FORCE SELECTION + SLIM HUD  ·  v0.11.0  ·  ART LIBRARY v0.3", 13, CFTheme.COL_DIM)

static func _draw_stat_column(v, world: RefCounted, team: int, title: String, pos: Vector2, width: float) -> void:
	var st: Dictionary = world.stats[team]
	var tcol: Color = CFTheme.COL_US if team == CF.Team.US else CFTheme.COL_INS
	var emblem_key: String = "us_army" if team == CF.Team.US else "insurgent"
	if team == CF.Team.US and world.has_method("faction_for_side") and CFFactions.is_modern(String(world.faction_for_side(team))):
		emblem_key = String(world.faction_for_side(team))
	if v._emblem(emblem_key, Rect2(pos.x, pos.y - 4.0, 30.0, 30.0)):
		CFTheme.text(v, CFTheme.F_COND_BOLD, pos + Vector2(36, 0), title, 21, tcol)
	else:
		CFTheme.text(v, CFTheme.F_COND_BOLD, pos + Vector2(0, 0), title, 21, tcol)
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
		CFTheme.text(v, CFTheme.F_COND, Vector2(pos.x, y), String(row[0]), 13, CFTheme.COL_MUTED)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(pos.x + width - 150, y), String(row[1]), 14, Color(0.90, 0.87, 0.79), HORIZONTAL_ALIGNMENT_RIGHT, 150)
		y += 18.0

# ---------------------------------------------------------------------------
# End of mission debrief
# ---------------------------------------------------------------------------

## The debrief panel and its two buttons, in one place. The panel keeps the
## 320 x 200 art shape at 2x on 1280 x 720 and 1.5x on 1080 x 608, so the whole
## screen is one canvas tall with no scroll. The art frame is picked from the
## same scaled width, so the narrow canvas takes the 240 frame.

static func _draw_debrief(v, w: float, h: float) -> void:
	var world: RefCounted = v.game.world
	var d: Dictionary = CFDebrief.build(world)
	v.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.86))
	if d.is_empty():
		return
	var lay: Dictionary = v.debrief_layout(Vector2(w, h))
	var compact: bool = bool(lay["compact"])
	var panel: Rect2 = lay["panel"]
	var pad: float = float(lay["pad"])
	var state: String = String(d["state"])
	var won: bool = bool(d["won"])
	# The end of mission card from art/cfendcard/, or the old frame when the set
	# is not on the branch or CFEndcard.use_art is off.
	var card: bool = CFEndcard.draw_card(v, panel, lay, won, state)
	if not card:
		var frame_name: String = CFArtHooks.debrief_panel(int(panel.size.x * 0.5), state)
		var frame: Texture2D = CFArtHooks.load_debrief_art(frame_name)
		if frame != null:
			v.draw_texture_rect(frame, panel, false)
		else:
			var edge: Color = CFTheme.COL_AMBER if won else (CFTheme.COL_BAD if state == "civ_fail" else CFTheme.COL_MUTED)
			CFTheme.panel(v, panel, Color(0.055, 0.05, 0.045, 0.98), edge, edge)
	# The result word sits in the top bar of the frame.
	var bar_text: Color = Color("#1b1410") if won else (CFTheme.COL_BAD if state == "civ_fail" else CFTheme.COL_TEXT)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(panel.position.x + pad, panel.position.y + float(lay["bar_h"]) * 0.16), String(d["result"]), 20 if compact else 26, bar_text)
	# The three medals of the rank_medals atlas in the band, beside the win-fail
	# badge: the same row, lit and dim, that the after-action report draws.
	var band: Rect2 = Rect2(panel.position.x + 12.0, panel.position.y + 10.0, panel.size.x - 24.0, float(lay["bar_h"]))
	CFEndcard.draw_stars(v, band, int(d.get("stars", 0)), bar_text, CFEndcard.badge_width(band, card))
	# Mission name and the side.
	var title_y: float = lay["title_y"]
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(panel.position.x + pad, title_y), String(d["title"]), 17 if compact else 22, Color(0.96, 0.93, 0.85))
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(panel.position.x + pad, title_y + (3.0 if compact else 5.0)), String(d["side"]), 12 if compact else 14, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_RIGHT, panel.size.x - pad * 2.0)
	# The one plain reason line, wrapped to two lines at most.
	var inset: float = CFEndcard.reason_inset(card)
	CFTheme.draw_wrapped(v, CFTheme.F_REG, String(d["reason"]), Vector2(panel.position.x + pad + inset, lay["reason_y"]), 12 if compact else 14, Color(0.86, 0.84, 0.78), panel.size.x - pad * 2.0 - inset, float(lay["reason_step"]))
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
		v.draw_rect(Rect2(obj_x, y + (obj_row_h * 0.5 - dot), dot * 2.0, dot * 2.0), ocol)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(obj_x + dot * 2.0 + 6.0, y), String(row.get("name", "")), 12 if compact else 14, Color(0.92, 0.9, 0.84))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(obj_x, y), "DONE" if done else "FAILED", 11 if compact else 13, ocol, HORIZONTAL_ALIGNMENT_RIGHT, col_w)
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
			v.draw_texture_rect(mark_tex, Rect2(stat_x, sy + (stat_row_h - msz) * 0.5, msz, msz), false)
			lx += msz + 6.0
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(lx, sy + (2.0 if compact else 4.0)), String(st.get("label", "")), 11 if compact else 13, CFTheme.COL_MUTED)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(stat_x, sy + (2.0 if compact else 4.0)), String(st.get("value", "")), 13 if compact else 15, Color(0.96, 0.93, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, col_w)
		sy += stat_row_h
	# One CONTINUE to the next mission and one BACK to the mission list. The
	# sheets draw first when the card set is on; the old vector buttons stay as
	# the flag CFEndcard.art_buttons off path.
	if not CFEndcard.draw_buttons(v, lay, v.get_local_mouse_position()):
		CFScreenDraw._draw_menu_button(v, lay["back"], "BACK", false, "debrief_back")
		CFScreenDraw._draw_menu_button(v, lay["continue"], "CONTINUE", true, "debrief_continue")
	else:
		v._hit(lay["back"], "debrief_back")
		v._hit(lay["continue"], "debrief_continue")
