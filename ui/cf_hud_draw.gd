class_name CFHudDraw
extends RefCounted
## The battle HUD: its buttons, the civilian chip and detail page, the order bar
## and its buttons, the tactical and command overlays, the support overlay, the
## field guide launcher and the legacy HUD path.
##
## Audit item C3 took these 7 draw functions out of ui/game_ui.gd. The
## behaviour is the same, the hit boxes and their order are the same, and
## ui/game_ui.gd keeps a wrapper with the old name and signature for each one.
## Every function takes the CFGameUI node as its first argument and draws
## through it. The static layout helpers stay in ui/game_ui.gd and are called
## through the same node.

static func _draw_civ_chip(v, vp: Vector2, interactive: bool = true) -> void:
	if v.civ_hud.state == CFCivHud.STATE_OFF:
		return
	var scale: float = CFCivHud.font_scale(vp)
	var r: Rect2 = CFCivHud.chip_rect_limited(vp, v.civ_hud.total, v.civ_hud.dead, v.civ_hud.limit, scale)
	var col: Color = CFCivHud.color_for(v.civ_hud.state)
	# The mission limit line wins while the mission has a limit: dead of allowed.
	# With the detail panel open the chip shows as pressed, so the player sees it.
	var pressed: bool = bool(v.game.get("civ_detail_open"))
	v.draw_rect(r, CFCivHud.chip_fill(pressed))
	v.draw_rect(r, CFCivHud.chip_edge(v.civ_hud.state, pressed), false, CFCivHud.chip_edge_w(pressed))
	var center: Vector2 = Vector2(r.position.x + CFCivHud.pad_left(scale) + CFCivHud.MARK_PX * 0.5, r.position.y + r.size.y * 0.5)
	var tex: Texture2D = CFCivHud.load_mark(v.civ_hud.state)
	if tex != null:
		v.draw_texture_rect(tex, Rect2(center - Vector2(CFCivHud.MARK_PX, CFCivHud.MARK_PX) * 0.5, Vector2(CFCivHud.MARK_PX, CFCivHud.MARK_PX)), false)
	else:
		CFCivHud.draw_mark(v, center, v.civ_hud.state, col)
	var fs: int = CFCivHud.font_px(scale)
	var tx: float = center.x + CFCivHud.MARK_PX * 0.5 + CFCivHud.gap_text(scale)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(tx, r.position.y + (r.size.y - float(fs) * 1.15) * 0.5), CFCivHud.chip_text(v.civ_hud.total, v.civ_hud.dead, v.civ_hud.limit), fs, col)
	# A tap on the chip opens the small panel with the mission numbers.
	v._hit(r, "civ_detail_toggle", null, interactive)

## The small civilian panel under the chip: saved, lost and allowed for this
## mission, and the mission limit. Plain boxes and text, drawn fallback only.
## A tap on the panel does nothing, and a tap outside it closes it.

static func _draw_civ_detail(v, vp: Vector2, interactive: bool = true) -> void:
	if not bool(v.game.get("civ_detail_open")):
		return
	if v.civ_hud.state == CFCivHud.STATE_OFF:
		return
	var world: RefCounted = v.game.world
	var scale: float = CFCivDetail.scale_for(vp)
	var limit: int = int(world.get("civilian_limit")) if world != null else 0
	var chip: Rect2 = CFCivHud.chip_rect_limited(vp, v.civ_hud.total, v.civ_hud.dead, limit, scale)
	var rows: Array = CFCivDetail.rows(v.civ_hud.total, v.civ_hud.dead, limit)
	var panel: Rect2 = CFCivDetail.panel_rect(vp, chip, rows.size(), scale)
	v.draw_rect(Rect2(panel.position + Vector2(3, 4), panel.size), Color(0, 0, 0, 0.34))
	v.draw_rect(panel, Color(0.05, 0.07, 0.09, 0.98))
	v.draw_rect(panel, CFTheme.COL_AMBER, false, 1.2)
	var tr: Rect2 = CFCivDetail.title_rect(panel, scale)
	CFTheme.text(v, CFTheme.F_COND_SEMI, tr.position, CFCivDetail.TITLE, CFCivDetail.title_px(scale), CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_LEFT, tr.size.x)
	var rr: Array = CFCivDetail.row_rects(panel, rows.size(), scale)
	var px: int = CFCivDetail.row_px(scale)
	for i in range(mini(rr.size(), rows.size())):
		var row: Rect2 = rr[i]
		var rd: Dictionary = rows[i]
		var vcol: Color = CFCivHud.COL_LOST if String(rd["label"]) == "LOST" and int(v.civ_hud.dead) > 0 else CFTheme.COL_TEXT
		var ly: float = row.position.y + (row.size.y - float(px) * 1.15) * 0.5
		CFTheme.text(v, CFTheme.F_COND, Vector2(row.position.x, ly), String(rd["label"]), px, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, row.size.x)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(row.position.x, ly), String(rd["value"]), px, vcol, HORIZONTAL_ALIGNMENT_RIGHT, row.size.x)
	# The panel takes its own taps so they never reach the battle behind it.
	v._hit(CFCivDetail.touch_rect(panel), "civ_detail_body", null, interactive)

## Slim main battle HUD:
## top bar = emblem, objective, MAP toggle, MENU;
## left = persistent squad picker; right = selected unit (roster, ammo, health);
## bottom = core orders + MORE drawer; rare panels live behind MENU.

static func _draw_hud(v, w: float, h: float, interactive: bool) -> void:
	var world: RefCounted = v.game.world
	var vp: Vector2 = Vector2(w, h)
	var phone: bool = v.is_phone_wide(vp)
	# Top bar.
	var top_h: float = 86.0 if phone else 50.0
	v.draw_rect(Rect2(0, 0, w, top_h), Color(0.035, 0.05, 0.068, 0.96))
	v.draw_line(Vector2(0, top_h + 0.5), Vector2(w, top_h + 0.5), Color(0.85, 0.62, 0.32, 0.55), 1.2)
	if phone:
		if not v._emblem("counterfire", Rect2(10, 11, 64, 64)):
			v.draw_rect(Rect2(20, 34, 12, 12), CFTheme.COL_AMBER)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(84, 18), "COUNTERFIRE", 36, CFTheme.COL_AMBER)
	else:
		if not v._emblem("counterfire", Rect2(8, 7, 36, 36)):
			v.draw_rect(Rect2(12, 20, 8, 8), CFTheme.COL_AMBER)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(48, 10), "COUNTERFIRE", 24, CFTheme.COL_AMBER)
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
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(obj_x, 26.0 if phone else 14.0), obj_txt, 23 if phone else (16 if obj_w >= 430.0 else 13), Color(0.92, 0.89, 0.8))
	var map_r: Rect2 = Rect2(w - 270.0, 6.0, 122.0, 74.0) if phone else Rect2(w - 196.0, 3.0, 90.0, 44.0)
	CFBattleDraw._draw_hud_button(v, map_r, "MAP", bool(v.game.get("tactical_map_open")), interactive, "tactical_map_toggle")
	var menu_r: Rect2 = Rect2(w - 140.0, 6.0, 128.0, 74.0) if phone else Rect2(w - 100.0, 3.0, 92.0, 44.0)
	CFBattleDraw._draw_hud_button(v, menu_r, "MENU", bool(v.game.get("command_menu_open")), interactive, "command_menu")
	# Civilian chip: right of the objective line, 12 px left of MAP. Only shown
	# in a battle that has civilians.
	CFHudDraw._draw_civ_chip(v, vp, interactive)
	CFHudDraw._draw_civ_detail(v, vp, interactive)
	# Persistent squad picker on the left: always visible, never covered.
	var card_uids: Array = []
	if v.game.has_method("_player_card_units"):
		card_uids = v.game._player_card_units()
	if card_uids.is_empty():
		card_uids = [world.player_unit_id()]
	var pick_rects: Array = v.slim_picker_layout(vp, card_uids.size())
	var lab_sz: int = 17 if phone else 12
	var lab_y: float = 88.0 if phone else 54.0
	if not pick_rects.is_empty():
		lab_y = CFHudDraw.force_label_top(phone, (pick_rects[0] as Rect2).position.y)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(10.0, lab_y), "YOUR FORCE  ·  TAP TO PICK", lab_sz, CFTheme.COL_AMBER)
	for ci in range(mini(card_uids.size(), pick_rects.size())):
		CFBattleDraw._draw_unit_card(v, world, int(card_uids[ci]), pick_rects[ci], interactive)
	# Selected unit panel on the right: roster with ammo/health, tank card or building card.
	var rr: Rect2 = v.slim_roster_rect(vp)
	if bool(v.game.selected_building):
		CFRosterDraw._draw_building_card(v, world, Rect2(rr.position, Vector2(rr.size.x, minf(rr.size.y, 238.0))))
	elif CFBattleDraw._is_roster_unit(v, world, int(v.game.selected_unit)):
		var n_men: int = int(world.units[int(v.game.selected_unit)]["member_ids"].size())
		var head_h: float = 72.0 if phone else 54.0
		var row_h: float = clampf((rr.size.y - head_h - 10.0) / float(maxi(1, n_men)), 22.0, 52.5 if phone else 46.5)
		var panel_h: float = minf(rr.size.y, head_h + row_h * float(maxi(1, n_men)) + 10.0)
		CFRosterDraw._draw_roster(v, world, Rect2(rr.position, Vector2(rr.size.x, panel_h)), interactive)
	elif int(v.game.selected_unit) == CF.UNIT_WARHORSE:
		CFRosterDraw._draw_tank_card(v, world, Rect2(rr.position, Vector2(rr.size.x, minf(rr.size.y, 338.0))), interactive)
	# Bottom core order bar + rare orders drawer.
	CFHudDraw._draw_order_bar(v, world, w, h, interactive)
	# Centre overlays never cover the left picker or the right panel.
	if bool(v.game.get("field_guide_open")):
		CFHudDraw._draw_field_guide(v, world, w, h, interactive)
	if bool(v.game.support_panel_open) and world.player_side == CF.Team.US:
		CFHudDraw._draw_support_overlay(v, world, w, h, interactive)
	if bool(v.game.get("tactical_map_open")):
		CFHudDraw._draw_tactical_overlay(v, world, w, h, interactive)
	if bool(v.game.get("command_menu_open")):
		CFHudDraw._draw_command_menu(v, world, w, h, interactive)

## Top of the "YOUR FORCE  ·  TAP TO PICK" label. It sits above the first squad
## card with a clear gap, at every screen size and card height.
static func force_label_top(phone: bool, first_card_y: float) -> float:
	var lab_sz: int = 17 if phone else 12
	return maxf(2.0, first_card_y - CFTheme.F_COND_SEMI.get_height(lab_sz) - 4.0)

static func _primary_order_ids(v, world: RefCounted) -> Array[String]:
	var uid: int = int(v.game.selected_unit)
	var kind: String = "infantry"
	if uid >= 0 and uid < world.units.size():
		kind = String(world.units[uid]["kind"])
	var out: Array[String] = []
	if kind == "tank":
		out = ["order_fire", "order_halt"]
	elif kind == "mortar":
		out = ["order_mortar_he", "order_mortar_smoke", "order_hold"]
	else:
		out = ["order_hold", "order_suppress", "order_rally", "order_stance", "order_smoke"]
	# The WAVE button stays in the MORE row, so the core squad orders keep their
	# six buttons on the bar while a reserve waits (buffy, 3132 gate).
	return out

static func _slim_primary_orders(v, world: RefCounted) -> Array:
	var full: Array = CFBattleDraw._order_buttons(v, world)
	if full.is_empty():
		return []
	var pids: Array[String] = CFHudDraw._primary_order_ids(v, world)
	var out: Array = []
	if String(v.game.support_mode) != "" or String(v.game.engineer_mode) != "" or bool(v.game.bomber_pick_open):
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
		var mor: bool = bool(v.game.get("orders_more_open"))
		out.append({"id": "orders_more", "label": "LESS" if mor else "MORE", "sub": "ORDERS", "active": mor, "emph": false, "icon_sheet": "", "icon_key": ""})
	return out

static func _slim_secondary_orders(v, world: RefCounted) -> Array:
	var full: Array = CFBattleDraw._order_buttons(v, world)
	if full.is_empty():
		return []
	var pids: Array[String] = CFHudDraw._primary_order_ids(v, world)
	var out: Array = []
	for b in full:
		if not pids.has(String((b as Dictionary)["id"])):
			out.append(b)
	return out

static func _draw_order_button(v, br: Rect2, b: Dictionary, bw: float, bh: float, interactive: bool) -> void:
	var active: bool = bool(b.get("active", false))
	var emph: bool = bool(b.get("emph", false))
	if active:
		v.draw_rect(br, Color(0.72, 0.57, 0.31, 0.94))
		v.draw_rect(br, Color(0.94, 0.85, 0.62, 0.85), false, 1.2)
	else:
		v.draw_rect(br, Color(0.08, 0.10, 0.09, 0.97))
		v.draw_rect(br, Color(0.72, 0.57, 0.31, 0.7) if emph else CFTheme.COL_BORDER_BRIGHT, false, 1.2)
	var label_col: Color = Color("#15120c") if active else (Color(0.91, 0.78, 0.5) if emph else Color(0.91, 0.88, 0.8))
	var sub_col: Color = Color(0.16, 0.13, 0.08, 0.85) if active else (Color(0.78, 0.68, 0.47) if emph else CFTheme.COL_MUTED)
	var label: String = String(b.get("label", ""))
	var icon_sheet: String = String(b.get("icon_sheet", ""))
	var icon_key: String = String(b.get("icon_key", ""))
	var big: bool = bh >= 70.0
	var has_icon: bool = false
	if icon_sheet != "" and icon_key != "":
		has_icon = v._icon(icon_sheet, icon_key, Vector2(br.position.x + (26.0 if big else 17.0), br.position.y + bh * 0.5), 38.0 if big else 24.0, Color(1, 1, 1, 0.95))
	if has_icon and bw >= (120.0 if big else 74.0):
		var tx: float = 50.0 if big else 32.0
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(br.position.x + tx, br.position.y + (10.0 if big else 5.0)), label, (24 if label.length() <= 8 else 20) if big else (15 if label.length() <= 8 else 13), label_col, HORIZONTAL_ALIGNMENT_LEFT, bw - tx - 4.0)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(br.position.x + tx, br.position.y + (44.0 if big else 24.0)), String(b.get("sub", "")), 15 if big else 10, sub_col, HORIZONTAL_ALIGNMENT_LEFT, bw - tx - 4.0)
	else:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(br.position.x, br.position.y + (10.0 if big else 5.0)), label, (24 if label.length() <= 9 else 20) if big else (16 if label.length() <= 9 else 13), label_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(br.position.x, br.position.y + (44.0 if big else 24.0)), String(b.get("sub", "")), 15 if big else 10, sub_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
	v._hit(br, String(b.get("id", "")), null, interactive)

## Slim order bar: one row of core orders. Rare orders open in a drawer
## above the bar. Tapping MORE again closes it.

static func _draw_order_bar(v, world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var vp: Vector2 = Vector2(w, h)
	if bool(v.game.get("orders_more_open")):
		var sec: Array = CFHudDraw._slim_secondary_orders(v, world)
		if not sec.is_empty():
			var ml: Dictionary = v.slim_more_layout(vp, sec.size())
			var mp: Rect2 = ml["panel"]
			CFTheme.panel(v, mp, Color(0.035, 0.045, 0.04, 0.95), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
			var mb: Array = ml["buttons"]
			var mbs: Vector2 = ml["button_size"]
			for bi in range(sec.size()):
				CFHudDraw._draw_order_button(v, mb[bi], sec[bi], mbs.x, mbs.y, interactive)
				if bi == mini(5, sec.size() - 1):
					pass
			var big_more: bool = mbs.y >= 70.0
			var sclose: Rect2 = Rect2(mp.end.x - (92.0 if big_more else 44.0), mp.position.y - (86.0 if big_more else 46.0), 88.0 if big_more else 44.0, 78.0 if big_more else 40.0)
			CFBattleDraw._draw_text_button(v, sclose, "CLOSE", 22 if big_more else 11, false, interactive, "orders_more")
	var prim: Array = CFHudDraw._slim_primary_orders(v, world)
	if prim.is_empty():
		var area: Dictionary = v.slim_order_area(vp)
		var ex: float = float(area["x"])
		var ew: float = float(area["w"])
		var phone_e: bool = v.is_phone_wide(vp)
		var pill_w: float = minf(ew, 760.0 if phone_e else 380.0)
		var empty: Rect2 = Rect2(ex + (ew - pill_w) * 0.5, h - (116.0 if phone_e else 60.0), pill_w, 84.0 if phone_e else 44.0)
		v.draw_rect(empty, Color(0.04, 0.055, 0.05, 0.88))
		v.draw_rect(empty, CFTheme.COL_BORDER, false, 1.0)
		var efsz: int = 22 if phone_e else 13
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(empty.position.x, empty.position.y + (empty.size.y - float(efsz) * 1.15) * 0.5), "PICK A SQUAD ON THE LEFT  ·  TAP THE MAP TO MOVE", efsz, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, empty.size.x)
		return
	var lay: Dictionary = v.slim_order_layout(vp, prim.size())
	var panel: Rect2 = lay["panel"]
	var bs: Vector2 = lay["button_size"]
	CFTheme.panel(v, panel, Color(0.03, 0.042, 0.038, 0.95), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
	var btns: Array = lay["buttons"]
	for bi in range(prim.size()):
		CFHudDraw._draw_order_button(v, btns[bi], prim[bi], bs.x, bs.y, interactive)

static func _draw_tactical_overlay(v, world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var aspect: float = world.world_w / maxf(1.0, world.world_h)
	var tl: Dictionary = v.tactical_map_layout(Vector2(w, h), aspect)
	var panel: Rect2 = tl["panel"]
	v.draw_rect(Rect2(panel.position + Vector2(5, 6), panel.size), Color(0, 0, 0, 0.38))
	CFBattleDraw._draw_minimap(v, world, panel, interactive)
	var cr: Rect2 = tl["close"]
	v.draw_rect(cr, Color(0.07, 0.095, 0.12, 0.98))
	v.draw_rect(cr, CFTheme.COL_AMBER, false, 1.4)
	var xfsz: int = 38 if cr.size.y >= 70.0 else 22
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(cr.position.x, cr.position.y + (cr.size.y - float(xfsz) * 1.15) * 0.5), "X", xfsz, CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
	v._hit(cr, "tactical_map_close", null, interactive)

static func _draw_command_menu(v, world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var items: Array = [
		{"id": "pause", "label": "PAUSE", "sub": "Freeze the battle"},
		{"id": "speed", "label": "SPEED  %s" % ("2x" if int(v.game.speed) == 2 else "1x"), "sub": "Toggle 1x / 2x speed"}
	]
	if world.player_side == CF.Team.US:
		items.append({"id": "support_panel", "label": "FIRE SUPPORT", "sub": "Open support panel" if world.support_enabled else "Not in this mode"})
	items.append({"id": "select_building", "label": "BUILDING INFO", "sub": "Inspect a building", "data": 0})
	items.append({"id": "field_guide", "label": "FIELD GUIDE", "sub": "Orders and controls help"})
	var lay: Dictionary = v.command_menu_layout(Vector2(w, h), items.size())
	var panel: Rect2 = lay["panel"]
	var phone_c: bool = bool(lay.get("phone", false))
	v.draw_rect(Rect2(panel.position + Vector2(4, 5), panel.size), Color(0, 0, 0, 0.36))
	CFTheme.panel(v, panel, Color(0.04, 0.055, 0.07, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(panel.position.x + (14.0 if phone_c else 10.0), panel.position.y + (16.0 if phone_c else 11.0)), "COMMAND MENU", 24 if phone_c else 15, CFTheme.COL_AMBER)
	v.draw_line(Vector2(panel.position.x + 8.0, panel.position.y + (62.0 if phone_c else 38.0)), Vector2(panel.end.x - 8.0, panel.position.y + (62.0 if phone_c else 38.0)), CFTheme.COL_BORDER, 1.0)
	var bts: Array = lay["buttons"]
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var br: Rect2 = bts[i]
		v.draw_rect(br, Color(0.085, 0.105, 0.125, 0.97))
		v.draw_rect(br, CFTheme.COL_BORDER_BRIGHT, false, 1.1)
		v.draw_rect(Rect2(br.position.x, br.position.y, 4.0, br.size.y), CFTheme.COL_AMBER)
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(br.position.x + 16.0, br.position.y + (12.0 if phone_c else 3.0)), String(it["label"]), 26 if phone_c else 17, Color(0.95, 0.92, 0.84))
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(br.position.x + 16.0, br.position.y + (44.0 if phone_c else 22.0)), String(it["sub"]), 16 if phone_c else 10, CFTheme.COL_MUTED)
		v._hit(br, String(it["id"]), it.get("data", null), interactive)

static func _draw_support_overlay(v, world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var panel: Rect2 = v.support_overlay_layout(Vector2(w, h))
	CFBattleDraw._draw_support_panel(v, world, panel, interactive)

static func _draw_field_guide(v, world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var panel: Rect2 = v.field_guide_layout(Vector2(w, h))
	var phone_g: bool = panel.size.x >= 600.0
	v.draw_rect(Rect2(panel.position + Vector2(5, 6), panel.size), Color(0, 0, 0, 0.36))
	CFTheme.panel(v, panel, Color(0.04, 0.055, 0.07, 0.985), CFTheme.COL_BORDER_BRIGHT, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(panel.position.x + 16.0, panel.position.y + (14.0 if phone_g else 10.0)), "FIELD GUIDE", 34 if phone_g else 22, Color(0.95, 0.92, 0.84))
	var cr: Rect2 = Rect2(panel.end.x - (96.0 if phone_g else 52.0), panel.position.y + (10.0 if phone_g else 8.0), 80.0 if phone_g else 44.0, 80.0 if phone_g else 44.0)
	CFBattleDraw._draw_text_button(v, cr, "X", 32 if phone_g else 18, false, interactive, "guide_close")
	v.draw_line(Vector2(panel.position.x + 12.0, panel.position.y + (100.0 if phone_g else 56.0)), Vector2(panel.end.x - 12.0, panel.position.y + (100.0 if phone_g else 56.0)), CFTheme.COL_BORDER, 1.0)
	var guide: String = CFBattleDraw._hint_text(v) + "\n\nPICKER: tap a squad card on the left to pick that unit. Tap the map to give a move order.\nTACTICAL MAP: tap MAP to open the overlay. It never covers the squad picker. Tap a spot on it to jump the camera; tap X to close.\nORDERS: the bottom bar shows core orders. Tap MORE for hold fire, formation, resupply, stairs and engineer actions.\nMENU: pause, speed, fire support, building info and this guide."
	CFTheme.draw_wrapped(v, CFTheme.F_REG, guide, Vector2(panel.position.x + 16.0, panel.position.y + (112.0 if phone_g else 66.0)), 19 if phone_g else 12, Color(0.88, 0.86, 0.8), panel.size.x - 32.0, 26.0 if phone_g else 16.0)

static func _draw_hud_legacy(v, w: float, h: float, interactive: bool) -> void:
	var world: RefCounted = v.game.world
	# Top bar.
	v.draw_rect(Rect2(0, 0, w, 44), Color(0.035, 0.05, 0.068, 0.95))
	v.draw_line(Vector2(0, 44.5), Vector2(w, 44.5), Color(0.85, 0.62, 0.32, 0.55), 1.2)
	if not v._emblem("counterfire", Rect2(8, 5, 34, 34)):
		v.draw_rect(Rect2(12, 18, 8, 8), CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(46, 7), "COUNTERFIRE", 25, CFTheme.COL_AMBER)
	var is_grand: bool = int(world.battle_size) >= CF.SIZE_GRAND
	var head_sub: String = "%s  ·  %s" % [world.mission_name, world.map_name] if world.mission_id != "" else "%s  ·  %s  ·  %s" % [CFMaps.mode_name(world.mode), world.map_name, CFMaps.side_name(world.player_side)]
	var head_size: int = 15
	if is_grand and world.mission_id == "":
		head_sub = "32 VS 32  ·  %s  ·  %s" % [CFMaps.mode_name(world.mode), world.map_name]
		head_size = 13
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(182, 14), head_sub, head_size, Color(0.82, 0.83, 0.8))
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
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(mid_x, 14), obj_txt, 16, Color(0.9, 0.87, 0.79))
	# Support panel button (US Army only).
	if world.player_side == CF.Team.US:
		var sup_r: Rect2 = Rect2(w - 372, 5, 80, 34)
		var sup_active: bool = bool(v.game.support_panel_open) or String(v.game.support_mode) != ""
		CFBattleDraw._draw_text_button(v, sup_r, "SUPPORT", 15, sup_active, interactive, "support_panel")
		if world.support_enabled and not world.incoming.is_empty():
			v.draw_circle(Vector2(sup_r.position.x + 7, sup_r.position.y + 7), 4.0, CFTheme.COL_BAD)
	# Building state chip.
	var bldg_r: Rect2 = Rect2(w - 286, 5, 180, 34)
	CFBattleDraw._draw_building_chip(v, world, bldg_r, interactive)
	# Speed and pause.
	var speed_r: Rect2 = Rect2(w - 100, 5, 44, 34)
	var speed_txt: String = "2x" if int(v.game.speed) == 2 else "1x"
	CFBattleDraw._draw_text_button(v, speed_r, speed_txt, 19, false, interactive, "speed")
	var pause_r: Rect2 = Rect2(w - 52, 5, 44, 34)
	v.draw_rect(pause_r, Color(0.09, 0.12, 0.15, 0.96))
	v.draw_rect(pause_r, CFTheme.COL_BORDER, false, 1.0)
	v.draw_rect(Rect2(pause_r.position.x + 14, pause_r.position.y + 9, 5, 16), CFTheme.COL_TEXT)
	v.draw_rect(Rect2(pause_r.position.x + 25, pause_r.position.y + 9, 5, 16), CFTheme.COL_TEXT)
	v._hit(pause_r, "pause", null, interactive)

	# Left unit cards (all squads plus tank in 32 vs 32 battles).
	var card_uids: Array = []
	if v.game.has_method("_player_card_units"):
		card_uids = v.game._player_card_units()
	if card_uids.is_empty():
		card_uids = [world.player_unit_id()]
	var mm_r: Rect2 = Rect2(10, 52.0 + float(card_uids.size()) * 72.0 + 20.0, 190, 108)
	if is_grand:
		var focus_i: int = card_uids.find(int(v.game.selected_unit)) if not bool(v.game.selected_building) else -1
		var lay: Dictionary = v.unit_card_layout(Vector2(w, h), card_uids.size(), focus_i)
		var card_rects: Array = lay["cards"]
		var first_i: int = int(lay["first"])
		for ci in range(card_rects.size()):
			var uidx: int = first_i + ci
			if uidx >= card_uids.size():
				break
			CFBattleDraw._draw_unit_card(v, world, int(card_uids[uidx]), card_rects[ci], interactive)
		var rail: Rect2 = lay["rail"]
		if rail.size.y > 0.0:
			v.draw_rect(rail, Color(0, 0, 0, 0.45))
			v.draw_rect(lay["thumb"], CFTheme.COL_AMBER_SOFT)
		mm_r = lay["minimap"]
	else:
		for ci in range(card_uids.size()):
			CFBattleDraw._draw_unit_card(v, world, int(card_uids[ci]), Rect2(10, 52 + ci * 72, 190, 66), interactive)
	# Minimap below the cards.
	var mm_y: float = mm_r.position.y
	CFBattleDraw._draw_minimap(v, world, mm_r, interactive)
	if is_grand:
		CFHudDraw._draw_jump_bar(v, world, w, h, interactive)
	if bool(v.game.show_perf):
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(12, mm_y + 114.0), "FPS %d  ·  FRAME %.1f ms  ·  SIM %.2f ms" % [int(v.game.fps_display), v.game.frame_ms_display, v.game.sim_ms_display], 13, CFTheme.COL_GOOD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.7), 3)

	# Bottom order bar.
	CFHudDraw._draw_order_bar(v, world, w, h, interactive)

	# Right column: roster / tank / building card and hint.
	var card_x: float = w - 280.0
	CFBattleDraw._draw_right_column(v, world, card_x, h, interactive)

static func _draw_jump_bar(v, world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var squads: Array = []
	# The list is built once a sim tick by main, not once a frame. See
	# player_jump_squads_cached() in main.gd.
	if v.game.has_method("player_jump_squads_cached"):
		squads = v.game.player_jump_squads_cached()
	elif v.game.has_method("_player_jump_squads"):
		squads = v.game._player_jump_squads()
	var sector_n: int = world.objectives.size()
	var lay: Dictionary = v.jump_layout(Vector2(w, h), squads.size(), sector_n)
	var btns: Array = lay["buttons"]
	var gu: Variant = v.game.get("group_units")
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
			active = int(v.game.selected_unit) == uid and not bool(v.game.selected_building)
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
			v.draw_rect(r, CFTheme.COL_AMBER_SOFT if action != "group_all" else Color(0.30, 0.42, 0.26, 0.96))
			v.draw_rect(r, CFTheme.COL_AMBER if action != "group_all" else CFTheme.COL_GOOD, false, 1.3)
		else:
			v.draw_rect(r, Color(0.07, 0.095, 0.12, 0.92))
			v.draw_rect(r, CFTheme.COL_BORDER, false, 1.1)
		if in_group:
			v.draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), CFTheme.COL_GOOD)
		var fsize: int = 14 if label.length() <= 6 else 12
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 11), label, fsize, CFTheme.COL_TEXT if not active else Color("#1b1410"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		v._hit(r, action, data, interactive)
