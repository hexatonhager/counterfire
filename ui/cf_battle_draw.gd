class_name CFBattleDraw
extends RefCounted
## The battle field draw: the HUD and order buttons, the unit cards in their
## three sizes, the minimap, the order buttons list, the right column, the
## support panel and the civilian warn and fail plates.
##
## Audit item C3 took these 19 functions out of ui/game_ui.gd. The behaviour is
## the same, the hit boxes and their order are the same, and ui/game_ui.gd keeps
## a wrapper with the old name and signature for each one. Every function takes
## the CFGameUI node as its first argument and draws through it. The static
## layout helpers stay in ui/game_ui.gd and are called through the same node.

static func _draw_hud_button(v, r: Rect2, label: String, active: bool, interactive: bool, id: String) -> void:
	v.draw_rect(r, Color(0.72, 0.57, 0.31, 0.94) if active else Color(0.09, 0.12, 0.15, 0.97))
	v.draw_rect(r, Color(0.94, 0.85, 0.62, 0.85) if active else CFTheme.COL_BORDER_BRIGHT, false, 1.2)
	var fsz: int = 27 if r.size.y >= 70.0 else 17
	var ly: float = (r.size.y - float(fsz) * 1.15) * 0.5
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + ly), label, fsz, Color("#1b1410") if active else CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	v._hit(r, id, null, interactive)

## Civilian count chip in the top bar. The count is the sim count, the lost
## state runs for 4 s in red after a death, and at 0 alive the chip goes muted
## and stays in place. The mark comes from the art sets by name; a drawn person
## shape stands in when neither art set is on the branch.

static func _draw_text_button(v, rect: Rect2, label: String, size: int, active: bool, interactive: bool, id: String, data: Variant = null) -> void:
	v.draw_rect(rect, CFTheme.COL_AMBER_SOFT if active else Color(0.09, 0.12, 0.15, 0.96))
	v.draw_rect(rect, CFTheme.COL_AMBER if active else CFTheme.COL_BORDER, false, 1.2)
	# The font size is the function's own size argument. The node is v, so a
	# bare size here is the parameter and never the node's own size.
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rect.position.x, rect.position.y + (rect.size.y - float(size) * 1.15) * 0.5), label, size, CFTheme.COL_AMBER if active else CFTheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	v._hit(rect, id, data, interactive)

static func _draw_building_chip(v, world: RefCounted, r: Rect2, interactive: bool) -> void:
	var bi: int = int(v.game.selected_building_index) if bool(v.game.selected_building) else 0
	if bi < 0 or bi >= world.buildings.size():
		bi = 0
	var b: CFBuilding = world.buildings[bi]
	var col: Color = v._bcol(b.state)
	var state_key: String = CF.building_state_key(b.state)
	v.draw_rect(r, Color(0.09, 0.12, 0.15, 0.96))
	v.draw_rect(r, CFTheme.COL_BORDER, false, 1.0)
	v.draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), col)
	if not v._icon_rect("damage_icons", state_key, Rect2(r.position.x + 7, r.position.y + 4, 26, 26)):
		CFTheme.draw_diamond(v, Vector2(r.position.x + 16, r.position.y + 17), 5.0, col, Color(0.04, 0.06, 0.07), 1.0)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 37, r.position.y + 1), b.short_name, 11, CFTheme.COL_MUTED)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x + 37, r.position.y + 13), CF.building_state_short(b.state), 13, col)
	v._hit(r, "select_building", null, interactive)

static func _draw_unit_card(v, world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	if r.size.y >= 80.0:
		CFBattleDraw._draw_unit_card_phone(v, world, uid, r, interactive)
		return
	if r.size.y < 60.0:
		CFBattleDraw._draw_unit_card_compact(v, world, uid, r, interactive)
		return
	var unit: Dictionary = world.units[uid]
	var selected: bool = int(v.game.selected_unit) == uid and not bool(v.game.selected_building)
	var alive: bool = world.unit_is_alive(uid)
	var accent: Color = CFTheme.COL_US if int(unit["team"]) == CF.Team.US else CFTheme.COL_INS
	v.draw_rect(r, Color(0.08, 0.11, 0.14, 0.95) if selected else Color(0.045, 0.065, 0.085, 0.92))
	v.draw_rect(r, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 1.5 if selected else 1.0)
	if selected:
		v.draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), CFTheme.COL_AMBER)
	# Icon: real unit icon in a 9-slice slot.
	var ic: Vector2 = r.position + Vector2(28, 33)
	var slot_sb: StyleBoxTexture = CFArt.ui_frame_style("slot")
	if slot_sb != null:
		v.draw_style_box(slot_sb, Rect2(r.position.x + 6, r.position.y + 11, 44, 44))
	var unit_icon_key: String = "mbt"
	if unit["kind"] == "infantry":
		unit_icon_key = "rifle_squad"
	elif unit["kind"] == "mortar":
		unit_icon_key = "mortar_team"
	var icon_tint: Color = Color(1, 1, 1, 0.95 if alive else 0.35)
	if not v._icon("unit_icons", unit_icon_key, ic, 36.0, icon_tint):
		v.draw_circle(ic, 17.0, Color(accent.r, accent.g, accent.b, 0.16 if alive else 0.06))
		v.draw_arc(ic, 17.0, 0.0, TAU, 22, Color(accent.r, accent.g, accent.b, 0.9 if alive else 0.35), 1.8, true)
		if unit["kind"] == "infantry":
			for i in range(3):
				CFTheme.draw_chevron(v, ic + Vector2(0, -4.2 + float(i) * 4.2), 7.5, -PI * 0.5, Color(0.95, 0.94, 0.86, 0.95 if alive else 0.35), 2.0)
		else:
			CFTheme.draw_diamond(v, ic, 7.5, Color(accent.r, accent.g, accent.b, 0.4), Color(0.95, 0.94, 0.86, 0.95 if alive else 0.35), 2.0)
			v.draw_line(ic + Vector2(-3, 0), ic + Vector2(6, 0), Color(0.95, 0.94, 0.86, 0.95 if alive else 0.35), 2.2, true)
	if uid == CF.UNIT_ALPHA and world.player_side == CF.Team.US and world.us_ai_enabled:
		v.draw_rect(Rect2(r.end.x - 58, r.position.y + 4, 52, 16), Color(0.44, 0.52, 0.40, 0.92))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.end.x - 58, r.position.y + 4), "AI", 13, Color(0.09, 0.11, 0.07), HORIZONTAL_ALIGNMENT_CENTER, 52)
	CFTheme.text(v, CFTheme.F_COND_BOLD, r.position + Vector2(52, 5), String(unit["short"]), 23, Color(0.95, 0.92, 0.84) if alive else CFTheme.COL_DIM)
	var sub: String = String(unit["subtitle"])
	CFTheme.text(v, CFTheme.F_COND, r.position + Vector2(53, 28), sub, 14, CFTheme.COL_MUTED)
	var status: String = world.unit_status_text(uid)
	var st_col: Color = CFTheme.COL_GOOD
	if not alive:
		st_col = CFTheme.COL_BAD
	elif status == "ENGAGED" or status == "RELOADING" or status == "SETTING UP" or status == "NO SHELLS":
		st_col = CFTheme.COL_WARN
	elif status == "MOVING" or status == "READY":
		st_col = CFTheme.COL_US
	CFTheme.text(v, CFTheme.F_COND_SEMI, r.position + Vector2(53, 44), status, 14, st_col)
	if unit["kind"] == "tank":
		var veh: CFVehicle = world.vehicles[int(unit["vehicle_id"])]
		var bx: float = r.end.x - 74.0
		v.draw_rect(Rect2(bx, r.position.y + 48, 64, 6), Color(0.05, 0.06, 0.07, 0.95))
		v.draw_rect(Rect2(bx, r.position.y + 48, 64.0 * clampf(veh.hp / veh.max_hp, 0.0, 1.0), 6), CFTheme.COL_GOOD if veh.hp > veh.max_hp * 0.5 else (CFTheme.COL_WARN if veh.hp > 0.0 else CFTheme.COL_BAD))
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
			v.draw_rect(Rect2(px, r.position.y + 49, 5.5, 6), pip_col)
		if unit["kind"] == "mortar":
			CFTheme.text(v, CFTheme.F_COND_SEMI, r.position + Vector2(114, 44), "HE %d  SMK %d" % [int(unit["mortar_ammo_he"]), int(unit["mortar_ammo_smoke"])], 11, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_RIGHT, 68.0)
	v._hit(r, "select_unit", uid, interactive)

## Large phone landscape picker card (about 43 CSS px tall on an 844 x 390 screen).

static func _draw_unit_card_phone(v, world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	var unit: Dictionary = world.units[uid]
	var selected: bool = int(v.game.selected_unit) == uid and not bool(v.game.selected_building)
	var alive: bool = world.unit_is_alive(uid)
	var accent: Color = CFTheme.COL_US if int(unit["team"]) == CF.Team.US else CFTheme.COL_INS
	v.draw_rect(r, Color(0.08, 0.11, 0.14, 0.96) if selected else Color(0.045, 0.065, 0.085, 0.93))
	v.draw_rect(r, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 2.0 if selected else 1.2)
	if selected:
		v.draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), CFTheme.COL_AMBER)
	var ic: Vector2 = r.position + Vector2(38, 46)
	var slot_sb: StyleBoxTexture = CFArt.ui_frame_style("slot")
	if slot_sb != null:
		v.draw_style_box(slot_sb, Rect2(r.position.x + 10, r.position.y + 18, 56, 56))
	var unit_icon_key: String = "mbt"
	if unit["kind"] == "infantry":
		unit_icon_key = "rifle_squad"
	elif unit["kind"] == "mortar":
		unit_icon_key = "mortar_team"
	var icon_tint: Color = Color(1, 1, 1, 0.95 if alive else 0.35)
	if not v._icon("unit_icons", unit_icon_key, ic, 46.0, icon_tint):
		v.draw_circle(ic, 22.0, Color(accent.r, accent.g, accent.b, 0.16 if alive else 0.06))
		v.draw_arc(ic, 22.0, 0.0, TAU, 22, Color(accent.r, accent.g, accent.b, 0.9 if alive else 0.35), 2.2, true)
	if uid == CF.UNIT_ALPHA and world.player_side == CF.Team.US and world.us_ai_enabled:
		v.draw_rect(Rect2(r.end.x - 62, r.position.y + 6, 54, 24), Color(0.44, 0.52, 0.40, 0.92))
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.end.x - 62, r.position.y + 8), "AI", 19, Color(0.09, 0.11, 0.07), HORIZONTAL_ALIGNMENT_CENTER, 54)
	CFTheme.text(v, CFTheme.F_COND_BOLD, r.position + Vector2(74, 8), String(unit["short"]), 28, Color(0.95, 0.92, 0.84) if alive else CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80.0)
	var sub: String = String(unit["subtitle"])
	var dot_i: int = sub.rfind("·")
	if dot_i >= 0:
		sub = sub.substr(dot_i + 1).strip_edges()
	CFTheme.text(v, CFTheme.F_COND, r.position + Vector2(75, 40), sub, 14, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80.0)
	var status: String = world.unit_status_text(uid)
	var st_col: Color = CFTheme.COL_GOOD
	if not alive:
		st_col = CFTheme.COL_BAD
	elif status == "ENGAGED" or status == "RELOADING" or status == "SETTING UP" or status == "NO SHELLS":
		st_col = CFTheme.COL_WARN
	elif status == "MOVING" or status == "READY":
		st_col = CFTheme.COL_US
	CFTheme.text(v, CFTheme.F_COND_SEMI, r.position + Vector2(75, 58), status, 17, st_col)
	if unit["kind"] == "tank":
		var veh: CFVehicle = world.vehicles[int(unit["vehicle_id"])]
		CFRosterDraw._draw_bar(v, Rect2(r.position.x + 12.0, r.end.y - 12.0, r.size.x - 24.0, 6.0), veh.hp / maxf(1.0, veh.max_hp))
	elif alive:
		var n: int = world.unit_total_count(uid)
		# 8 canvas px pips with a 1.5 canvas gap: 12 device px at the 1.50 phone scale.
		var pip_s: float = 8.0
		var pip_w: float = pip_s + 1.5
		var px0: float = r.end.x - 12.0 - (float(n) * pip_w - 1.5)
		for i in range(n):
			var s: CFSoldier = world.soldiers[world.units[uid]["member_ids"][i]]
			var pip_col: Color = Color(0.22, 0.25, 0.27, 0.9)
			if s.is_effective():
				pip_col = accent
			elif s.alive:
				pip_col = CFTheme.COL_WARN
			v.draw_rect(Rect2(px0 + float(i) * pip_w, r.end.y - 13.0, pip_s, pip_s), pip_col)
	v._hit(r, "select_unit", uid, interactive)

## Scaled card used by 32 vs 32 battles when the left column has 5 or 6 cards.

static func _draw_unit_card_compact(v, world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	var unit: Dictionary = world.units[uid]
	var selected: bool = int(v.game.selected_unit) == uid and not bool(v.game.selected_building)
	var alive: bool = world.unit_is_alive(uid)
	var accent: Color = CFTheme.COL_US if int(unit["team"]) == CF.Team.US else CFTheme.COL_INS
	v.draw_rect(r, Color(0.08, 0.11, 0.14, 0.95) if selected else Color(0.045, 0.065, 0.085, 0.92))
	v.draw_rect(r, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 1.4 if selected else 1.0)
	if selected:
		v.draw_rect(Rect2(r.position.x, r.position.y, 3, r.size.y), CFTheme.COL_AMBER)
	var h: float = r.size.y
	var icon_s: float = clampf(h - 10.0, 20.0, 34.0)
	var ic: Vector2 = Vector2(r.position.x + 6.0 + icon_s * 0.5, r.position.y + h * 0.5)
	var unit_icon_key: String = "mbt"
	if String(unit["kind"]) == "infantry":
		unit_icon_key = "rifle_squad"
	elif String(unit["kind"]) == "mortar":
		unit_icon_key = "mortar_team"
	var icon_tint: Color = Color(1, 1, 1, 0.95 if alive else 0.35)
	if not v._icon("unit_icons", unit_icon_key, ic, icon_s, icon_tint):
		v.draw_circle(ic, icon_s * 0.42, Color(accent.r, accent.g, accent.b, 0.16))
		v.draw_arc(ic, icon_s * 0.42, 0.0, TAU, 14, Color(accent.r, accent.g, accent.b, 0.9), 1.4, true)
	var name_col: Color = Color(0.95, 0.92, 0.84) if alive else CFTheme.COL_DIM
	var tx: float = r.position.x + 12.0 + icon_s
	var tw: float = r.size.x - (12.0 + icon_s) - 6.0
	if h >= 42.0:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(tx, r.position.y + 2.0), String(unit["short"]), 16, name_col, HORIZONTAL_ALIGNMENT_LEFT, tw)
		var sub: String = world.unit_status_text(uid) if alive else "OUT"
		if unit["kind"] == "tank":
			sub = String(unit["short"])
		elif alive:
			sub += "  %d/%d" % [world.unit_effective_count(uid), world.unit_total_count(uid)]
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(tx, r.position.y + 19.0), sub, 10, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, tw)
	else:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(tx, r.position.y + 1.0), String(unit["short"]), 14, name_col, HORIZONTAL_ALIGNMENT_LEFT, tw)
		var sub2: String = world.unit_status_text(uid) if alive else "OUT"
		if alive and String(unit["kind"]) != "tank":
			sub2 = "%d/%d" % [world.unit_effective_count(uid), world.unit_total_count(uid)]
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(tx, r.position.y + 15.0), sub2, 9, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if alive:
		if String(unit["kind"]) == "tank" and world.vehicles.size() > 0:
			var veh: CFVehicle = world.vehicles[clampi(int(unit["vehicle_id"]), 0, world.vehicles.size() - 1)]
			CFRosterDraw._draw_bar(v, Rect2(r.position.x + 4.0, r.end.y - 3.2, r.size.x - 8.0, 2.4), veh.hp / maxf(1.0, veh.max_hp))
		elif h < 42.0:
			var eff: int = world.unit_effective_count(uid)
			var tot: int = maxi(1, world.unit_total_count(uid))
			CFRosterDraw._draw_bar(v, Rect2(r.position.x + 4.0, r.end.y - 3.2, r.size.x - 8.0, 2.4), float(eff) / float(tot), accent)
	v._hit(r, "select_unit", uid, interactive)

static func _draw_minimap(v, world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFTheme.panel(v, r, Color(0.035, 0.055, 0.07, 0.94), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
	var pad: float = 5.0
	var map_r: Rect2 = Rect2(r.position.x + pad, r.position.y + pad, r.size.x - pad * 2.0, r.size.y - pad * 2.0)
	var ww: float = world.world_w
	var wh: float = world.world_h
	var sc: float = minf(map_r.size.x / ww, map_r.size.y / wh)
	var off: Vector2 = map_r.position + (map_r.size - Vector2(ww, wh) * sc) * 0.5
	v.draw_rect(Rect2(off, Vector2(ww, wh) * sc), Color("#4c493e"))
	var md: Dictionary = CFMaps.get_map(String(world.map_id))
	# Roads and ground patches.
	for er in (md.get("extra_roads", []) as Array):
		var err: Rect2 = er as Rect2
		v.draw_rect(Rect2(off + err.position * sc, err.size * sc), Color("#222529"))
	var road: Rect2 = md.get("road_rect", Rect2(0.0, 310.0, 1280.0, 128.0))
	v.draw_rect(Rect2(off + road.position * sc, road.size * sc), Color("#222529"))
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
		v.draw_rect(Rect2(off + pr.position * sc, pr.size * sc), pcol)
	if String(world.map_id) == CFMaps.TEST_ID:
		v.draw_rect(Rect2(off + Vector2(428, 88) * sc, Vector2(318, 204) * sc), Color(0.42, 0.39, 0.32, 0.55))
	var cov_i: int = 0
	for c in world.covers:
		cov_i += 1
		if String(world.map_id) == CFMaps.GRAND_ID and (cov_i % 4) != 0 and not bool(c["tall"]):
			continue
		var cr: Rect2 = c["rect"]
		v.draw_rect(Rect2(off + cr.position * sc, cr.size * sc), Color(0.09, 0.085, 0.075, 0.65 if not bool(c["crushed"]) else 0.2))
	# All buildings with their state colour; grey cross for cleared ground.
	for bld0 in world.buildings:
		var b: CFBuilding = bld0
		var bcol: Color = v._bcol(b.state)
		var br0: Rect2 = Rect2(off + b.rect.position * sc, b.rect.size * sc)
		v.draw_rect(br0, Color(bcol.r, bcol.g, bcol.b, 0.78))
		v.draw_rect(br0, Color(0.05, 0.06, 0.07, 0.9), false, 1.0)
		if b.state == CF.BuildingState.GROUND_CLEARED:
			v.draw_line(br0.position, br0.end, Color(0.2, 0.2, 0.2, 0.8), 1.2)
			v.draw_line(Vector2(br0.end.x, br0.position.y), Vector2(br0.position.x, br0.end.y), Color(0.2, 0.2, 0.2, 0.8), 1.2)
		if b.fires.size() > 0:
			v.draw_circle(off + (b.rect.position + b.rect.size * 0.5) * sc, 2.6, Color(1.0, 0.5, 0.15, 0.95))
	# Supply points (ammo cache marker).
	for sp in world.supply_points:
		var spp: Vector2 = off + (sp["pos"] as Vector2) * sc
		if not v._icon("minimap_markers", "ammo_cache", spp, 12.0, Color(1, 1, 1, 0.85)):
			v.draw_rect(Rect2(spp - Vector2(2, 2), Vector2(4, 4)), Color(0.85, 0.75, 0.45, 0.8))
	# Primary building objective marker on the Test map.
	if String(world.map_id) == CFMaps.TEST_ID:
		var b0: CFBuilding = world.building
		v._icon("minimap_markers", "objective", off + (b0.rect.position + b0.rect.size * 0.5) * sc, 18.0, Color(1, 1, 1, 0.9))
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
		v.draw_arc(op, orad, 0.0, TAU, 14, ocol, 1.8, true)
		CFTheme.draw_diamond(v, op, 3.2, Color(ocol.r, ocol.g, ocol.b, 0.85), Color(0.05, 0.06, 0.07), 1.0)
		if bool(o["contested"]):
			v.draw_arc(op, orad + 2.5, 0.0, TAU, 14, Color(1.0, 0.92, 0.65, 0.85), 1.2, true)
		var cap: float = float(o["control"])
		if absf(cap) > 0.01:
			var cap_col: Color = CFTheme.COL_AMBER if cap > 0.0 else CFTheme.COL_BAD
			v.draw_arc(op, orad + 1.2, -PI * 0.5, -PI * 0.5 + TAU * absf(cap), 14, cap_col, 2.0, true)
		CFTheme.text(v, CFTheme.F_COND_BOLD, op + Vector2(-6, -13), str(oi + 1), 10, ocol)
	# Smoke clouds.
	for c in world.smoke_clouds:
		var cp: Vector2 = off + (c["pos"] as Vector2) * sc
		v.draw_circle(cp, clampf(float(c["radius"]) * sc, 2.2, 6.0), Color(0.78, 0.8, 0.78, 0.7))
	# Friendly units.
	var fcol: Color = CFTheme.COL_US if world.player_side == CF.Team.US else CFTheme.COL_INS
	var friendly_uids: Array = v.game._player_marker_units() if v.game.has_method("_player_marker_units") else [world.player_unit_id()]
	for uid in friendly_uids:
		if uid < 0 or uid >= world.units.size():
			continue
		if uid == CF.UNIT_WARHORSE and world.vehicles.is_empty():
			continue
		if not world.unit_is_alive(uid):
			continue
		var p: Vector2 = off + world.unit_center_pos(uid) * sc
		if uid == CF.UNIT_WARHORSE:
			if not v._icon("minimap_markers", "friendly_unit", p, 18.0, Color(1, 1, 1, 0.95)):
				CFTheme.draw_diamond(v, p, 4.0, fcol, Color(0.05, 0.07, 0.09), 1.0)
		else:
			if not v._icon("minimap_markers", "friendly_squad", p, 18.0, Color(1, 1, 1, 0.95) if world.player_side == CF.Team.US else Color(fcol.r, fcol.g, fcol.b, 0.95)):
				v.draw_circle(p, 3.8, fcol)
				v.draw_arc(p, 3.8, 0.0, TAU, 10, Color(0.05, 0.07, 0.09), 1.0, true)
	# Recon drones.
	for d in world.drone_list:
		if bool(d["alive"]):
			var dp: Vector2 = off + (d["pos"] as Vector2) * sc
			v.draw_rect(Rect2(dp - Vector2(2.5, 2.5), Vector2(5, 5)), CFTheme.COL_AMBER if int(d["team"]) == CF.Team.US else CFTheme.COL_INS)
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
			if not v._icon("minimap_markers", "enemy_infantry", ep, 18.0):
				v.draw_circle(ep, 3.6, ecol)
		elif bool(unit.get("ever_" + p_suffix, false)) and float(unit.get("lost_" + p_suffix, 99.0)) < 3.2 and world.unit_is_alive(uid):
			var lp: Vector2 = off + (unit["last_" + p_suffix] as Vector2) * sc
			if not v._icon("minimap_markers", "unknown_contact", lp, 18.0, Color(1, 1, 1, 0.8)):
				v.draw_arc(lp, 4.0, 0.0, TAU, 10, Color(0.98, 0.5, 0.4, 0.75), 1.3, true)
	# Camera viewport rectangle.
	var vp: Vector2 = v.get_viewport_rect().size
	var half: Vector2 = vp / (2.0 * float(v.game.zoom))
	var cam: Vector2 = v.game.cam_center
	var cam_r: Rect2 = Rect2(off + (cam - half) * sc, half * 2.0 * sc)
	v.draw_rect(cam_r, Color(1.0, 0.9, 0.7, 0.85), false, 1.2)
	var big_mm: bool = r.size.x >= 400.0
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + (12 if big_mm else 6), r.position.y + (8 if big_mm else 4)), "TACTICAL MAP", 19 if big_mm else 10, Color(0.9, 0.82, 0.66, 0.8))
	v._hit(r, "minimap", null, interactive)

## The WAVE button (buffy, 3120). It only shows when the shelf gives the player
## a reserve, and it sends the player's held men in as new men.
static func _wave_button(world: RefCounted) -> Dictionary:
	if not world.has_method("wave_player_held"):
		return {}
	var held: int = int(world.wave_player_held())
	if held <= 0:
		return {}
	return {"id": "order_wave", "label": "WAVE", "sub": "%d READY" % held, "active": false, "emph": true, "row": 0, "icon_sheet": "order_icons", "icon_key": "wave"}

static func _order_buttons(v, world: RefCounted) -> Array:
	var out: Array = CFBattleDraw._order_buttons_base(v, world)
	var wave: Dictionary = CFBattleDraw._wave_button(world)
	if not wave.is_empty():
		out.append(wave)
	return out

static func _order_buttons_base(v, world: RefCounted) -> Array:
	var out: Array = []
	var uid: int = int(v.game.selected_unit)
	if uid < 0 or bool(v.game.selected_building) or not world.unit_is_alive(uid):
		return out
	var unit: Dictionary = world.units[uid]
	if String(unit["kind"]) == "mortar":
		var he_n: int = int(unit["mortar_ammo_he"])
		var smk_n: int = int(unit["mortar_ammo_smoke"])
		var s_mode: String = String(v.game.support_mode)
		out.append({"id": "order_mortar_he", "label": "FIRE HE", "sub": "SHELLS %d" % he_n, "active": s_mode == "mortar_he", "emph": he_n > 0, "row": 0, "icon_sheet": "support_icons", "icon_key": "mortar"})
		out.append({"id": "order_mortar_smoke", "label": "SMOKE", "sub": "SHELLS %d" % smk_n, "active": s_mode == "mortar_smoke", "emph": smk_n > 0, "row": 0, "icon_sheet": "support_icons", "icon_key": "smoke_screen"})
		out.append({"id": "order_hold", "label": "HOLD", "sub": "SET UP", "active": bool(unit["holding"]), "emph": false, "row": 0, "icon_sheet": "order_icons", "icon_key": "hold"})
		return out
	if String(unit["kind"]) == "tank":
		out.append({"id": "order_fire", "label": "CANNON FIRE", "sub": "TAP MAP", "active": bool(v.game.fire_mode), "emph": world.unit_is_alive(uid), "row": 0, "icon_sheet": "order_icons", "icon_key": "fire_at_will"})
		out.append({"id": "order_halt", "label": "HALT", "sub": "STOP", "active": false, "emph": false, "row": 0, "icon_sheet": "order_icons", "icon_key": "hold"})
		return out
	if world.units[uid]["kind"] != "infantry":
		return out
	# A bomber takes a picked target before he is sent anywhere.
	if world.unit_bomber_ready(uid):
		out.append({"id": "order_bomber_target", "label": "TARGET", "sub": "BLAST %d m" % int(CFBomberTarget.blast_radius()), "active": bool(v.game.bomber_pick_open), "emph": true, "row": 0, "icon_sheet": "order_icons", "icon_key": "fire_at_will"})
		return out
	var drag: bool = bool(v.game.drag_active)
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
		out.append({"id": "order_smoke", "label": "SMOKE", "sub": "GRENADE x%d" % smokes, "active": String(v.game.support_mode) == "squad_smoke", "emph": smokes > 0, "row": 1, "icon_sheet": "support_icons", "icon_key": "smoke_screen"})
		if world.unit_engineer_count(uid) > 0:
			var kits: Dictionary = world.unit_engineer_kits(uid)
			var eng: CFSoldier = world.unit_engineer(uid)
			var eng_pos: Vector2 = eng.pos if eng != null else world.unit_effective_centroid(uid)
			var spotted_near: bool = not world.mine_near(world.player_side, eng_pos, 560.0).is_empty()
			var clear_near: bool = not world.mine_near(world.player_side, eng_pos, CFMines.ENGINEER_CLEAR_RADIUS + 8.0).is_empty()
			var emode: String = String(v.game.engineer_mode)
			out.append({"id": "order_place_av", "label": "AV MINE", "sub": "LEFT %d" % int(kits["av"]), "active": emode == "av_mine", "emph": int(kits["av"]) > 0, "row": 2})
			out.append({"id": "order_place_ied", "label": "IED", "sub": "LEFT %d" % int(kits["ied"]), "active": emode == "ap_ied", "emph": int(kits["ied"]) > 0, "row": 2})
			out.append({"id": "order_mark_mine", "label": "MARK MINE", "sub": "SPOTTED" if spotted_near else "NONE", "active": false, "emph": spotted_near, "row": 2})
			out.append({"id": "order_clear_mine", "label": "CLEAR MINE", "sub": "2.0s" if clear_near else "NEARBY", "active": emode == "clear", "emph": clear_near, "row": 2})
	return out

## Cached jump bar layout. Returns the same dict while the viewport and the
## squad and sector counts hold, so a squad dying, a sector changing or a resize
## still lands in the same frame the caller reads it.

static func _draw_order_bar_legacy(v, world: RefCounted, w: float, h: float, interactive: bool) -> void:
	var btns: Array = CFBattleDraw._order_buttons(v, world)
	if btns.is_empty():
		var rr: Rect2 = Rect2(w * 0.5 - 210.0, h - 68.0, 420, 54)
		CFTheme.panel(v, rr, Color(0.04, 0.055, 0.05, 0.88), CFTheme.COL_BORDER)
		var empty_txt: String = "TAP A SQUAD OR GROUP TO GIVE ORDERS" if int(world.battle_size) >= CF.SIZE_GRAND else ("SELECT ALPHA SQUAD TO GIVE ORDERS" if world.player_side == CF.Team.US else "SELECT A UNIT TO GIVE ORDERS")
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rr.position.x, rr.position.y + 13), empty_txt, 16, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
		return
	var per_row: int = 5 if w < 1100.0 else 6
	var rows: int = maxi(1, int(ceil(float(btns.size()) / float(per_row))))
	var layout: Dictionary = v.order_bar_layout(Vector2(w, h), rows, btns.size(), per_row)
	var panel: Rect2 = layout["panel"]
	var bw: float = float((layout["button_size"] as Vector2).x)
	var bh: float = float((layout["button_size"] as Vector2).y)
	CFTheme.panel(v, panel, Color(0.035, 0.045, 0.04, 0.93), CFTheme.COL_BORDER, CFTheme.COL_AMBER_DARK)
	for bi in range(btns.size()):
		var b: Dictionary = btns[bi]
		var br: Rect2 = layout["buttons"][bi]
		var active: bool = bool(b["active"])
		var emph: bool = bool(b["emph"])
		if active:
			v.draw_rect(br, Color(0.72, 0.57, 0.31, 0.92))
			v.draw_rect(br, Color(0.92, 0.84, 0.62, 0.85), false, 1.2)
		else:
			v.draw_rect(br, Color(0.085, 0.095, 0.08, 0.97))
			v.draw_rect(br, Color(0.72, 0.57, 0.31, 0.6) if emph else CFTheme.COL_BORDER, false, 1.2)
		var label_col: Color = Color("#15120c") if active else (Color(0.86, 0.72, 0.44) if emph else Color(0.89, 0.86, 0.78))
		var sub_col: Color = Color(0.16, 0.13, 0.08, 0.85) if active else (Color(0.76, 0.66, 0.45, 0.85) if emph else CFTheme.COL_MUTED)
		var label: String = String(b["label"])
		var icon_sheet: String = String(b.get("icon_sheet", ""))
		var icon_key: String = String(b.get("icon_key", ""))
		var has_icon: bool = false
		if icon_sheet != "" and icon_key != "":
			has_icon = v._icon(icon_sheet, icon_key, Vector2(br.position.x + 16.0, br.position.y + bh * 0.5), 24.0, Color(1, 1, 1, 0.95))
		if has_icon:
			var label_size: int = 15 if label.length() <= 8 else 13
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(br.position.x + 30.0, br.position.y + 5), label, label_size, label_col, HORIZONTAL_ALIGNMENT_LEFT, bw - 32.0)
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(br.position.x + 30.0, br.position.y + 24), String(b["sub"]), 10, sub_col, HORIZONTAL_ALIGNMENT_LEFT, bw - 32.0)
		else:
			var label_size2: int = 17 if label.length() <= 9 else 14
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(br.position.x, br.position.y + 5), label, label_size2, label_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(br.position.x, br.position.y + 25), String(b["sub"]), 11, sub_col, HORIZONTAL_ALIGNMENT_CENTER, bw)
		v._hit(br, String(b["id"]), null, interactive)

static func _draw_right_column(v, world: RefCounted, x: float, h: float, interactive: bool) -> void:
	if bool(v.game.support_panel_open) and world.player_side == CF.Team.US:
		CFBattleDraw._draw_support_panel(v, world, Rect2(x, 52, 270, minf(520.0, h - 148.0)), interactive)
	elif bool(v.game.selected_building):
		CFRosterDraw._draw_building_card(v, world, Rect2(x, 52, 270, 286))
	elif CFBattleDraw._is_roster_unit(v, world, int(v.game.selected_unit)):
		var n_men: int = int(world.units[int(v.game.selected_unit)]["member_ids"].size())
		var roster_h: float = clampf(54.0 + float(n_men) * 46.5 + 96.0, 438.0, maxf(438.0, h - 148.0))
		if int(world.battle_size) >= CF.SIZE_GRAND:
			roster_h = v.roster_panel_height(h, n_men)
		CFRosterDraw._draw_roster(v, world, Rect2(x, 52, 270, roster_h), interactive)
	elif int(v.game.selected_unit) == CF.UNIT_WARHORSE:
		CFRosterDraw._draw_tank_card(v, world, Rect2(x, 52, 270, 318), interactive)
	# Hint panel, bottom right.
	var hr: Rect2 = Rect2(x, h - 76.0, 270, 66.0)
	CFTheme.panel(v, hr, Color(0.04, 0.06, 0.08, 0.93), CFTheme.COL_BORDER)
	v.draw_rect(Rect2(hr.position.x, hr.position.y, 3, hr.size.y), CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(hr.position.x + 12, hr.position.y + 5), "ORDERS HINT", 11, CFTheme.COL_AMBER)
	CFTheme.draw_wrapped(v, CFTheme.F_COND, CFBattleDraw._hint_text(v), Vector2(hr.position.x + 12, hr.position.y + 20), 14, Color(0.86, 0.85, 0.8), 248.0, 15.5)

static func _is_roster_unit(v, world: RefCounted, uid: int) -> bool:
	if uid < 0 or uid >= world.units.size():
		return false
	if int(world.battle_size) >= CF.SIZE_GRAND:
		return int(world.units[uid]["team"]) == int(world.player_side) and String(world.units[uid]["kind"]) == "infantry" and not (world.units[uid]["member_ids"] as Array).is_empty()
	return uid == CF.UNIT_ALPHA or uid == CF.UNIT_RED_CELL or (world.player_side == CF.Team.INS and uid == CF.UNIT_HORNET)

static func _hint_text(v) -> String:
	if bool(v.game.bomber_pick_open):
		return CFBomberTarget.hint()
	if typeof(v.game.support_pending) == TYPE_DICTIONARY and not (v.game.support_pending as Dictionary).is_empty():
		return "FRIENDLY UNITS IN TARGET AREA. Tap the map again to confirm, or right click to cancel."
	if String(v.game.support_mode) != "":
		return "TARGETING %s. Tap the map to send the mission. Red circle means own units are inside. Right click or ESC cancels." % CFBattleDraw._support_label(v, String(v.game.support_mode))
	var emode: String = String(v.game.engineer_mode)
	if emode == "av_mine":
		return "PLACE AV MINE: tap the map near the engineer. It hurts enemy vehicles. Right click or ESC cancels."
	if emode == "ap_ied":
		return "PLACE IED: tap the map near the engineer. It hurts enemy infantry. Right click or ESC cancels."
	if emode == "clear":
		return "CLEAR MINE: tap a spotted enemy mine near the engineer. Clearing takes 2.0s and stops if the engineer moves or is hit."
	if bool(v.game.selected_building):
		return "Buildings have six states. Small arms scar and chip. Rockets and tank shells breach walls; fires spread slowly and burn out to cleared ground."
	if bool(v.game.fire_mode):
		return "CANNON: tap the map to fire. Tap CANNON FIRE again to cancel."
	if bool(v.game.drag_active):
		return "Release the flag to confirm. Hold it and use the second thumb: drag the arrow handle or tap ROT / NARROW / WIDE."
	var uid: int = int(v.game.selected_unit)
	var world: RefCounted = v.game.world
	if uid >= 0 and uid < world.units.size() and int(world.units[uid]["team"]) == world.player_side:
		if not world.unit_hidden_mine_hazard(world.player_side, uid).is_empty():
			return "HIDDEN MINE NEARBY. Move carefully. Engineers can spot and clear it."
	if uid == CF.UNIT_WARHORSE:
		return "Drag the flag to move. Tap CANNON FIRE, then tap a target. It fires on sighted enemies."
	if world != null and int(world.battle_size) >= CF.SIZE_GRAND:
		var gl: Variant = v.game.get("group_units")
		if gl is Array and (gl as Array).size() > 1:
			return "GROUP READY. Drag the map to move all squads. HOLD, SUPPRESS, RALLY, RESUPPLY and SMOKE apply to the group. Tap GROUP to clear."
		if uid >= 0 and uid < world.units.size() and int(world.units[uid]["team"]) == int(world.player_side) and String(world.units[uid]["kind"]) == "infantry":
			return "Drag to move. Jump bar: tap ALPHA to DELTA or SEC 1-8. Tap GROUP to select all squads. SMOKE and engineer row work for this squad."
	if uid == world.player_unit_id():
		return "Drag to move. HOLD digs in. SUPPRESS puts MG fire on the enemy. RALLY restores morale. SMOKE blocks sight. Engineer row: AV MINE, IED, MARK MINE, CLEAR MINE."
	if uid == CF.UNIT_MORTAR:
		return "MORTAR: tap FIRE HE or SMOKE, then tap the map. Range 140-520. The team must set up and reload between rounds."
	return "Tap a unit card or its flag."

static func _support_label(v, mode: String) -> String:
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

static func _support_mode_on(v, mode: String) -> bool:
	return String(v.game.support_mode) == mode

static func _draw_support_panel(v, world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFTheme.panel(v, r, Color(0.04, 0.06, 0.08, 0.95), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 8), "FIRE SUPPORT", 23, Color(0.95, 0.92, 0.84))
	var xr: Rect2 = Rect2(r.end.x - 54, r.position.y + 8, 44, 40)
	CFBattleDraw._draw_text_button(v, xr, "X", 18, false, interactive, "support_close")
	v.draw_line(Vector2(r.position.x + 12, r.position.y + 38), Vector2(r.end.x - 12, r.position.y + 38), CFTheme.COL_BORDER, 1.0)
	var x0: float = r.position.x + 14.0
	var bw: float = r.size.x - 28.0
	var y: float = r.position.y + 44.0
	if not world.support_enabled:
		CFTheme.draw_wrapped(v, CFTheme.F_REG, "No fire support in this mode. Turn on FIRE SUPPORT BATTLE in Mission Options, then deploy.", Vector2(x0, y + 4), 14, Color(0.84, 0.82, 0.76), bw, 19.0)
		return
	# Mortar team.
	var m_ok: bool = world.units.size() > CF.UNIT_MORTAR and world.unit_is_alive(CF.UNIT_MORTAR)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), "MORTAR TEAM  ·  81mm", 12, CFTheme.COL_AMBER)
	y += 15.0
	if m_ok:
		var mu: Dictionary = world.units[CF.UNIT_MORTAR]
		var mstat: String = world.unit_status_text(CF.UNIT_MORTAR)
		if float(mu["mortar_cooldown"]) > 0.0:
			mstat += " %.1fs" % float(mu["mortar_cooldown"])
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), "CREW %d/3  ·  %s" % [world.mortar_crew_count(CF.UNIT_MORTAR), mstat], 13, CFTheme.COL_TEXT)
		y += 15.0
		CFTheme.text(v, CFTheme.F_COND, Vector2(x0, y), "HE %d  ·  SMOKE %d  ·  RANGE %d-%d" % [int(mu["mortar_ammo_he"]), int(mu["mortar_ammo_smoke"]), int(CFSupport.MORTAR_MIN_RANGE), int(CFSupport.MORTAR_MAX_RANGE)], 12, Color(0.8, 0.78, 0.72))
		y += 21.0
	else:
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), "MORTAR TEAM DESTROYED OR NOT PRESENT", 12, CFTheme.COL_DIM)
		y += 36.0
	# Off-board artillery.
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), "OFF-BOARD ARTILLERY  ·  105mm", 12, CFTheme.COL_AMBER)
	y += 15.0
	var b: Dictionary = world.support_budgets[CF.Team.US]
	var acd: float = maxf(0.0, float(world.support_cooldowns[CF.Team.US].get("arty", 0.0)) - world.time)
	var astat: String = "HE %d  ·  SMOKE %d" % [int(b.get("arty_he", 0)), int(b.get("arty_smoke", 0))]
	if acd > 0.0:
		astat += "  ·  COOLDOWN %.1fs" % acd
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), astat, 13, CFTheme.COL_TEXT)
	y += 17.0
	var half: float = (bw - 8.0) * 0.5
	CFBattleDraw._draw_text_button(v, Rect2(x0, y, half, 34), "HE MISSION", 14, CFBattleDraw._support_mode_on(v, "arty_he"), interactive, "support_action", "arty_he")
	if v._icon("support_icons", "artillery", Vector2(x0 + 14, y + 17), 18.0):
		pass
	CFBattleDraw._draw_text_button(v, Rect2(x0 + half + 8.0, y, half, 34), "SMOKE", 14, CFBattleDraw._support_mode_on(v, "arty_smoke"), interactive, "support_action", "arty_smoke")
	y += 38.0
	var sp_txt: String = "%d shells walk in from off target. Spotter with line of sight tightens the ladder." % CFSupport.ARTY_HE_SHOTS
	CFTheme.draw_wrapped(v, CFTheme.F_COND, sp_txt, Vector2(x0, y), 11, CFTheme.COL_MUTED, bw, 13.5)
	y += 31.0
	# Recon drone.
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), "RECON DRONE", 12, CFTheme.COL_AMBER)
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
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), d_txt, 13, CFTheme.COL_TEXT)
	y += 17.0
	CFBattleDraw._draw_text_button(v, Rect2(x0, y, bw, 30), "SET DRONE PATROL", 14, CFBattleDraw._support_mode_on(v, "drone"), interactive, "support_action", "drone")
	y += 35.0
	# Air strike.
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), "AIR STRIKE  ·  FAST JET", 12, CFTheme.COL_AMBER)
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
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(x0, y), air_txt, 13, air_col)
	y += 17.0
	CFBattleDraw._draw_text_button(v, Rect2(x0, y, bw, 30), "AIR STRIKE", 14, CFBattleDraw._support_mode_on(v, "air"), interactive, "support_action", "air")
	# Bottom notice / incoming warning.
	var nrect: Rect2 = Rect2(r.position.x + 10, r.end.y - 62, r.size.x - 20, 52)
	var pend: bool = typeof(v.game.support_pending) == TYPE_DICTIONARY and not (v.game.support_pending as Dictionary).is_empty()
	var mode_s: String = String(v.game.support_mode)
	if pend:
		v.draw_rect(nrect, Color(0.42, 0.10, 0.08, 0.96))
		v.draw_rect(nrect, CFTheme.COL_BAD, false, 1.4)
		CFTheme.draw_wrapped(v, CFTheme.F_COND_SEMI, "FRIENDLY UNITS IN TARGET AREA. TAP AGAIN TO CONFIRM.", Vector2(nrect.position.x + 8, nrect.position.y + 6), 13, Color(1.0, 0.9, 0.84), nrect.size.x - 16, 16.0)
	elif mode_s != "":
		v.draw_rect(nrect, Color(0.18, 0.15, 0.07, 0.96))
		v.draw_rect(nrect, CFTheme.COL_AMBER, false, 1.2)
		CFTheme.draw_wrapped(v, CFTheme.F_COND_SEMI, "TAP MAP: %s. Red circle = own units inside." % CFBattleDraw._support_label(v, mode_s), Vector2(nrect.position.x + 8, nrect.position.y + 6), 13, CFTheme.COL_TEXT, nrect.size.x - 16, 16.0)
	else:
		v.draw_rect(nrect, Color(0.07, 0.09, 0.10, 0.96))
		v.draw_rect(nrect, CFTheme.COL_BORDER, false, 1.0)
		if world.incoming.is_empty():
			CFTheme.draw_wrapped(v, CFTheme.F_COND, "Pick a mission, then tap the map. Shells hurt both sides.", Vector2(nrect.position.x + 8, nrect.position.y + 8), 12, Color(0.8, 0.78, 0.72), nrect.size.x - 16, 15.0)
		else:
			var next_left: float = 99.0
			for inc in world.incoming:
				next_left = minf(next_left, float(inc["impact_time"]) - world.time)
			CFTheme.draw_wrapped(v, CFTheme.F_COND_SEMI, "INBOUND %d SHELLS  ·  NEXT %.1fs" % [world.incoming.size(), maxf(0.0, next_left)], Vector2(nrect.position.x + 8, nrect.position.y + 8), 13, CFTheme.COL_WARN, nrect.size.x - 16, 16.0)

static func _draw_civ_warn(v, vp: Vector2) -> void:
	var world: RefCounted = v.game.world
	if world == null:
		return
	var scale: float = CFCivHud.font_scale(vp)
	var bar_h: float = CFCivHud.BAR_H_130 if scale >= 1.3 else CFCivHud.BAR_H_100
	var state: String = CFCivWarn.band_state(v.civ_hud.total, v.civ_hud.dead, v.civ_hud.limit, v.civ_hud.lost_left, bool(world.get("civilian_failed")))
	if state == CFCivWarn.STATE_OFF:
		return
	if state == CFCivWarn.STATE_LIMIT:
		CFCivWarn.draw_hatch(v, Rect2(0, bar_h, vp.x, vp.y - bar_h))
	if not CFCivWarn.draw_band(v, vp, state, bar_h):
		return
	var rect: Rect2 = CFCivWarn.band_rect(vp, bar_h)
	var col: Color = CFCivHud.COL_LOST if state == CFCivWarn.STATE_LOST else CFTheme.COL_BAD
	var px: int = 21 if scale >= 1.3 else 17
	var tx: float = CFCivWarn.text_x(rect, scale)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(tx, rect.position.y + (rect.size.y - float(px) * 1.15) * 0.5), CFCivWarn.band_text(state, v.civ_hud.dead, v.civ_hud.limit), px, col, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - tx - 12.0)

## Mission-fail plate for too many civilians lost. It shows in the battle
## screen while the result holds, over the map, clear of the transient banner
## strip at the top. The plate art carries the border, the well, the mark and
## the title; the reason line carries the live count and limit. When the art is
## not on the branch the drawn stand-in draws the same plate.

static func _draw_civ_fail_plate(v, w: float, h: float) -> void:
	var world: RefCounted = v.game.world
	if world == null or String(world.result) == "" or not bool(world.get("civilian_failed")):
		return
	# The stamp presses over the map, then the plate lands on top of it.
	CFCivWarn.draw_stamp(v, Vector2(w, h), CFCivWarn.stamp_word())
	CFArtHooks.draw_fail_plate(v, Vector2(w, h), int(world.get("civilian_dead")), int(world.get("civilian_limit")), CFCivFail.summary_line(int(world.get("civilian_dead")), int(world.get("civilian_limit"))))

## The win-side plate: the mission ended, the mission has civilians and none
## were lost. Same place and repaint row as the fail plate. A mission with no
## civilians draws nothing.

static func _draw_civ_safe_plate(v, w: float, h: float) -> void:
	var world: RefCounted = v.game.world
	if world == null or String(world.result) == "":
		return
	if bool(world.get("civilian_failed")):
		return
	var total: int = int(world.get("civilian_total"))
	var dead: int = int(world.get("civilian_dead"))
	if not CFArtHooks.safe_visible(total, dead):
		return
	CFArtHooks.draw_safe_plate(v, Vector2(w, h), total, dead)

## The civilian fail end panel: the fail plate art with the lost count and the
## limit, the reason under it, and one way out. No stars, no stats, no reward.

static func _draw_civ_fail(v, w: float, h: float) -> void:
	var world: RefCounted = v.game.world
	if world == null:
		return
	v.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.62))
	CFCivWarn.draw_stamp(v, Vector2(w, h), CFCivWarn.stamp_word())
	var dead: int = int(world.get("civilian_dead"))
	var limit: int = int(world.get("civilian_limit"))
	# The same plate and the same line as the plate over the map, so the fail
	# reads the same the moment it lands and on the end panel.
	var out: Dictionary = CFArtHooks.draw_fail_plate(v, Vector2(w, h), dead, limit, CFCivFail.summary_line(dead, limit))
	var plate: Rect2 = out.get("plate", Rect2())
	if plate.size.y > 0.0:
		var scale: float = CFCivHud.font_scale(Vector2(w, h))
		var px: int = 15 if scale < 1.2 else 19
		var ry: float = plate.end.y + 12.0
		# The summary under the plate: the reason in plain words, then one way out.
		var lines: Array = CFCivFail.summary_lines(dead, limit)
		CFTheme.text(v, CFTheme.F_COND, Vector2(0, ry), String(lines[0]), px, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_CENTER, w)
		CFTheme.text(v, CFTheme.F_COND, Vector2(0, ry + float(px) + 7.0), CFCivFail.reason_line(), px, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, w)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(0, ry + 2.0 * (float(px) + 7.0)), CFCivFail.HINT, px, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, w)
