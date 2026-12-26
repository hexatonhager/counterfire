class_name CFRosterDraw
extends RefCounted
## The roster: the solder list, its compact and narrow rows, the stance icon,
## the bar beside a row, and the building and tank cards.
##
## Audit item C3 took these 7 draw functions out of ui/game_ui.gd. The
## behaviour is the same, the hit boxes and their order are the same, and
## ui/game_ui.gd keeps a wrapper with the old name and signature for each one.
## Every function takes the CFGameUI node as its first argument and draws
## through it. The static layout helpers stay in ui/game_ui.gd and are called
## through the same node.

static func _draw_roster(v, world: RefCounted, r: Rect2, interactive: bool) -> void:
	var ruid: int = int(v.game.selected_unit)
	if ruid < 0 or ruid >= world.units.size() or String(world.units[ruid]["kind"]) != "infantry":
		ruid = world.player_unit_id()
	var team: int = int(world.units[ruid]["team"])
	var rcol: Color = CFTheme.COL_US if team == CF.Team.US else CFTheme.COL_INS
	var phone: bool = r.size.x >= 280.0
	CFTheme.panel(v, r, Color(0.04, 0.06, 0.08, 0.93), CFTheme.COL_BORDER, rcol)
	var unit: Dictionary = world.units[ruid]
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x + (16 if phone else 14), r.position.y + (10 if phone else 9)), String(unit["name"]).to_upper(), 34 if phone else 25, Color(0.95, 0.92, 0.84))
	var side_fac: String = String(world.faction_for_side(team)) if world.has_method("faction_for_side") else ""
	var side_lab: String = CFMaps.side_name(team)
	if team == CF.Team.US and CFFactions.is_modern(side_fac):
		side_lab = CFFactions.display_name(side_fac).to_upper()
	var sub_txt: String = "%s  ·  EFFECTIVE %d/%d  ·  MORALE %d%%" % [side_lab, world.unit_effective_count(ruid), world.unit_total_count(ruid), int(round(world.unit_morale_avg(ruid)))]
	if world.us_ai_enabled and ruid == CF.UNIT_ALPHA and team == CF.Team.US:
		sub_txt += "  ·  AI COMMAND"
	if phone:
		sub_txt = "%s · EFF %d/%d · MORALE %d%%" % [side_lab, world.unit_effective_count(ruid), world.unit_total_count(ruid), int(round(world.unit_morale_avg(ruid)))]
		if world.us_ai_enabled and ruid == CF.UNIT_ALPHA and team == CF.Team.US:
			sub_txt += " · AI"
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + (16 if phone else 14), r.position.y + (52 if phone else 34)), sub_txt, 16 if phone else 12, CFTheme.COL_MUTED)
	var emb_key: String = "insurgent"
	if team == CF.Team.US:
		emb_key = side_fac if side_fac != "" and CFFactions.is_modern(side_fac) else "us_army"
	v._emblem(emb_key, Rect2(r.end.x - (66 if phone else 46), r.position.y + (8 if phone else 6), 52 if phone else 36, 52 if phone else 36))
	var head_h: float = 72.0 if phone else 54.0
	var row_y: float = r.position.y + head_h
	var idx: int = 0
	var n_men: int = int((unit["member_ids"] as Array).size())
	var grid: Dictionary = v.roster_grid(r.size.y, head_h, n_men)
	var cols: int = int(grid["cols"])
	var row_h: float = float(grid["row_h"])
	var col_gap: float = 4.0
	var col_w: float = (r.size.x - 12.0 - col_gap * float(cols - 1)) / float(cols)
	var compact_rows: bool = row_h < 38.0 or phone
	for mid in unit["member_ids"]:
		var s: CFSoldier = world.soldiers[mid]
		var rr: Rect2 = Rect2(r.position.x + 6 + float(idx % cols) * (col_w + col_gap), row_y + float(int(idx / cols)) * row_h, col_w, row_h - (1.5 if compact_rows else 0.0))
		var sel: bool = int(v.game.selected_man) == s.id and s.alive
		if compact_rows:
			CFRosterDraw._draw_roster_row_compact(v, world, s, rr, sel, idx, interactive)
			v._hit(rr, "select_man", s.id, interactive)
			idx += 1
			continue
		if not s.alive:
			v.draw_rect(rr, Color(0.05, 0.06, 0.07, 0.62))
		elif sel:
			v.draw_rect(rr, Color(1.0, 0.7, 0.33, 0.17))
			v.draw_rect(rr, Color(1.0, 0.72, 0.36, 0.85), false, 1.2)
		else:
			v.draw_rect(rr, Color(0.07, 0.095, 0.12, 0.8) if idx % 2 == 0 else Color(0.06, 0.08, 0.105, 0.72))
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
		v.draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.14 if s.alive else 0.05))
		v.draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.65 if s.alive else 0.22), false, 1.0)
		if not v._icon("stance_icons", stance_key, badge.get_center(), 22.0, Color(1, 1, 1, 0.95 if s.alive else 0.3)):
			CFRosterDraw._icon_stance(v, badge.get_center(), s.stance if s.alive else -1, stance_col)
		if not s.alive:
			v.draw_line(badge.position + Vector2(4, 4), badge.end - Vector2(4, 4), Color(0.7, 0.3, 0.26, 0.85), 2.0)
			v.draw_line(Vector2(badge.end.x - 4, badge.position.y + 4), Vector2(badge.position.x + 4, badge.end.y - 4), Color(0.7, 0.3, 0.26, 0.85), 2.0)
		# Name and role, with rank icon, medical and capture state.
		var active_man: bool = s.alive and not s.downed and not s.surrendered
		var name_col: Color = Color(0.93, 0.89, 0.80) if active_man else (CFTheme.COL_WARN if s.downed else CFTheme.COL_DIM)
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rr.position.x + 35, rr.position.y + 2), s.short_name().to_upper(), 15, name_col)
		var rank_key: String = v._rank_key(s.rank)
		var role_x: float = rr.position.x + 35.0
		# 21.3 canvas = 32 device px at a 1.5 scale, so the rank reads on glass.
		if rank_key != "" and v._icon("rank_medals", rank_key, Vector2(rr.position.x + 42.0, rr.position.y + 28.0), 21.3, Color(1, 1, 1, 0.9 if active_man else 0.35)):
			role_x = rr.position.x + 55.0
		var role_txt: String = s.role
		if s.is_medic:
			role_txt += " · %d KITS" % s.medkits_left
		elif s.is_engineer:
			role_txt += " · AV %d / IED %d" % [s.engineer_av_mines_left, s.engineer_ieds_left]
		elif s.patched:
			role_txt += " · PATCHED"
		CFTheme.text(v, CFTheme.F_COND, Vector2(role_x, rr.position.y + 19), role_txt, 11, CFTheme.COL_MUTED if active_man else CFTheme.COL_DIM)
		# Right side: weapon icon, ammo and posture / state.
		if s.downed:
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 84, rr.position.y + 3), "DOWN", 17, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 76)
			var aid_txt: String = "MEDIC EN ROUTE" if s.being_aided_by != -1 else "BLEED %.0fs" % s.bleed_timer
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rr.end.x - 128, rr.position.y + 20), aid_txt, 11, CFTheme.COL_WARN, HORIZONTAL_ALIGNMENT_RIGHT, 120)
			CFRosterDraw._draw_bar(v, Rect2(rr.position.x + 4, rr.end.y - 4.5, rr.size.x - 8, 3.2), s.bleed_timer / maxf(1.0, s.bleed_total), CFTheme.COL_WARN)
		elif s.surrendered:
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 84, rr.position.y + 3), "POW", 17, CFTheme.COL_WARN, HORIZONTAL_ALIGNMENT_RIGHT, 76)
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rr.end.x - 128, rr.position.y + 20), "SURRENDERED", 11, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 120)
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
				v.draw_texture_rect_region(wicon["texture"], Rect2(rr.end.x - 48.0, rr.position.y + 2.0, 44.0, 17.3), wicon["region"])
				CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 92, rr.position.y + 2), ammo_txt, 14, ammo_col, HORIZONTAL_ALIGNMENT_RIGHT, 42)
			else:
				CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 76, rr.position.y + 3), ammo_txt, 16, ammo_col, HORIZONTAL_ALIGNMENT_RIGHT, 68)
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
			CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rr.end.x - 128, rr.position.y + 20), posture, 11, pcol, HORIZONTAL_ALIGNMENT_RIGHT, 120)
			# Health, suppression and morale bars along the bottom.
			CFRosterDraw._draw_bar(v, Rect2(rr.position.x + 4, rr.end.y - 5.8, rr.size.x - 8, 2.8), s.health / s.max_health, CFTheme.COL_GOOD if s.health > s.max_health * 0.55 else (CFTheme.COL_WARN if s.health > s.max_health * 0.28 else CFTheme.COL_BAD))
			CFRosterDraw._draw_bar(v, Rect2(rr.position.x + 4, rr.end.y - 2.6, (rr.size.x - 8) * 0.5, 1.8), s.morale / 100.0, CFTheme.COL_AMBER)
			CFRosterDraw._draw_bar(v, Rect2(rr.position.x + 4 + (rr.size.x - 8) * 0.58, rr.end.y - 2.6, (rr.size.x - 8) * 0.42, 1.8), s.suppress / 100.0, Color(0.66, 0.62, 0.52))
		else:
			CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rr.end.x - 70, rr.position.y + 7), "KIA", 17, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 62)
			CFTheme.text(v, CFTheme.F_COND, Vector2(rr.end.x - 88, rr.position.y + 25), "KILLED IN ACTION", 11, CFTheme.COL_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 80)
		v._hit(rr, "select_man", s.id, interactive)
		idx += 1

## Scaled-down roster row for 32 vs 32 squads (8 men) on small phone screens.

## Where the name, role and health bar sit in a compact roster row. The bar keeps
## its own line at the bottom, with clear space above it, so no text crosses it.
## A row only takes the big type when it is tall enough to hold all three lines.
static func roster_row_lines(rr: Rect2, wide: bool) -> Dictionary:
	var big: bool = wide and rr.size.y >= BIG_ROW_MIN_H
	var name_sz: int = 13
	var role_sz: int = 10
	var bar_h: float = 2.2
	var bar_top: float = rr.size.y - 2.8
	var name_top: float = -1.0
	var role_top: float = rr.size.y * 0.5 + 1.0
	var own_line: bool = rr.size.y >= 31.0
	if big:
		name_sz = 20
		role_sz = 14
		bar_h = 3.2
		bar_top = rr.size.y - 4.4
	elif rr.size.y >= 40.0:
		name_sz = 16
		role_sz = 12
		bar_h = 2.4
		bar_top = rr.size.y - 3.0
	elif own_line:
		role_sz = 9
		bar_h = 2.0
		bar_top = rr.size.y - 3.0
	var role_h: float = CFTheme.F_COND.get_height(role_sz)
	if own_line or big:
		# The bar keeps its own line at the bottom and the role sits above it.
		name_top = 0.0 if not big else 1.0
		role_top = bar_top - role_h - 1.5
	return {
		"big": big,
		"name_size": name_sz,
		"name_y": rr.position.y + name_top,
		"name_h": CFTheme.F_COND_SEMI.get_height(name_sz),
		"role_size": role_sz,
		"role_y": rr.position.y + role_top,
		"role_h": role_h,
		"bar": Rect2(rr.position.x + 4.0, rr.position.y + bar_top, rr.size.x - 8.0, bar_h),
	}

## A row this tall holds the big 20/14 type above its own bar line.
const BIG_ROW_MIN_H: float = 53.0

static func _draw_roster_row_compact(v, world: RefCounted, s: CFSoldier, rr: Rect2, sel: bool, idx: int, interactive: bool = true) -> void:
	# A 12 man squad on a phone goes two columns, and a narrow column carries only
	# the name and the one state that matters, so no text runs into its neighbour.
	if rr.size.x < 170.0:
		CFRosterDraw._draw_roster_row_narrow(v, world, s, rr, sel, idx, interactive)
		return
	var lines: Dictionary = CFRosterDraw.roster_row_lines(rr, rr.size.x >= 280.0)
	var big: bool = bool(lines["big"])
	if not s.alive:
		v.draw_rect(rr, Color(0.05, 0.06, 0.07, 0.62))
	elif sel:
		v.draw_rect(rr, Color(1.0, 0.7, 0.33, 0.17))
		v.draw_rect(rr, Color(1.0, 0.72, 0.36, 0.85), false, 1.2)
	else:
		v.draw_rect(rr, Color(0.07, 0.095, 0.12, 0.8) if idx % 2 == 0 else Color(0.06, 0.08, 0.105, 0.72))
	var stance_key: String = "stand"
	if s.alive:
		if s.stance == CF.Stance.CROUCH:
			stance_key = "crouch"
		elif s.stance == CF.Stance.PRONE:
			stance_key = "prone"
	var stance_col: Color = CFTheme.COL_US if s.stance == CF.Stance.CROUCH else (CFTheme.COL_AMBER if s.stance == CF.Stance.PRONE else CFTheme.COL_MUTED)
	var badge_s: float = minf(34.0 if big else 20.0, rr.size.y - 4.0)
	var badge: Rect2 = Rect2(rr.position.x + (6 if big else 4), rr.position.y + (rr.size.y - badge_s) * 0.5, badge_s, badge_s)
	v.draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.14 if s.alive else 0.05))
	v.draw_rect(badge, Color(stance_col.r, stance_col.g, stance_col.b, 0.65 if s.alive else 0.22), false, 1.0)
	if not v._icon("stance_icons", stance_key, badge.get_center(), badge_s - 2.0, Color(1, 1, 1, 0.95 if s.alive else 0.3)):
		CFRosterDraw._icon_stance(v, badge.get_center(), s.stance if s.alive else -1, stance_col)
	var active_man: bool = s.alive and not s.downed and not s.surrendered
	var name_col: Color = Color(0.93, 0.89, 0.80) if active_man else (CFTheme.COL_WARN if s.downed else CFTheme.COL_DIM)
	var tx: float = rr.position.x + (46.0 if big else 28.0)
	# Rank medal in the phone row too: 21.3 canvas = 32 device at 1.50, so a
	# sergeant reads at a glance on glass. It yields on a short row (16 men and
	# up) so it never covers the health bar, and the name and role move right
	# of it (67.3 canvas) but stay well clear of the ammo column at 206.
	var rank_key: String = v._rank_key(s.rank)
	var rank_s: float = minf(21.3, rr.size.y - 10.0)
	var rank_x: float = rr.position.x + (42.0 if big else 26.0)
	if rank_key != "" and rank_s >= 14.0 and v._icon("rank_medals", rank_key, Vector2(rank_x + rank_s * 0.5, rr.position.y + rr.size.y * 0.5), rank_s, Color(1, 1, 1, 0.9 if active_man else 0.35)):
		tx = rank_x + rank_s + 4.0
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(tx, float(lines["name_y"])), s.short_name().to_upper(), int(lines["name_size"]), name_col)
	var role_txt: String = s.role
	if s.is_medic:
		role_txt = "MEDIC · %d KITS" % s.medkits_left
	elif s.is_engineer:
		role_txt = "ENG · AV%d IED%d" % [s.engineer_av_mines_left, s.engineer_ieds_left]
	CFTheme.text(v, CFTheme.F_COND, Vector2(tx, float(lines["role_y"])), role_txt, int(lines["role_size"]), CFTheme.COL_MUTED if active_man else CFTheme.COL_DIM)
	var rx: float = rr.end.x - 6.0
	if s.downed:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rx - (76 if big else 50), float(lines["name_y"])), "DOWN %.0fs" % s.bleed_timer, 17 if big else 12, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 76 if big else 50)
	elif s.surrendered:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rx - (60 if big else 50), float(lines["name_y"])), "POW", 17 if big else 12, CFTheme.COL_WARN, HORIZONTAL_ALIGNMENT_RIGHT, 60 if big else 50)
	elif s.alive:
		var ammo_txt: String = ("%d RKT" % s.ammo_in_mag) if s.weapon_id in ["rpg", "atgm", "recoilless"] else ("%d/%d" % [s.ammo_in_mag, s.ammo_reserve])
		var ammo_col: Color = CFTheme.COL_WARN if s.reload_timer > 0.0 else (CFTheme.COL_BAD if s.total_ammo() == 0 else Color(0.92, 0.88, 0.79))
		if s.reload_timer > 0.0:
			ammo_txt = "RELOAD"
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rx - (96 if big else 66), float(lines["name_y"])), ammo_txt, 17 if big else 12, ammo_col, HORIZONTAL_ALIGNMENT_RIGHT, 96 if big else 66)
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
		CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rx - (96 if big else 66), float(lines["role_y"])), posture, int(lines["role_size"]), pcol, HORIZONTAL_ALIGNMENT_RIGHT, 96 if big else 66)
		CFRosterDraw._draw_bar(v, lines["bar"], s.health / s.max_health, CFTheme.COL_GOOD if s.health > s.max_health * 0.55 else (CFTheme.COL_WARN if s.health > s.max_health * 0.28 else CFTheme.COL_BAD))
	else:
		CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rx - (56 if big else 44), float(lines["name_y"])), "KIA", 17 if big else 12, CFTheme.COL_BAD, HORIZONTAL_ALIGNMENT_RIGHT, 56 if big else 44)

## One man in a narrow roster column: stance badge, name, and his state.

static func _draw_roster_row_narrow(v, world: RefCounted, s: CFSoldier, rr: Rect2, sel: bool, idx: int, interactive: bool = true) -> void:
	if not s.alive:
		v.draw_rect(rr, Color(0.05, 0.06, 0.07, 0.62))
	elif sel:
		v.draw_rect(rr, Color(1.0, 0.7, 0.33, 0.17))
		v.draw_rect(rr, Color(1.0, 0.72, 0.36, 0.85), false, 1.2)
	else:
		v.draw_rect(rr, Color(0.07, 0.095, 0.12, 0.8) if idx % 2 == 0 else Color(0.06, 0.08, 0.105, 0.72))
	var stance_key: String = "stand"
	if s.alive:
		if s.stance == CF.Stance.CROUCH:
			stance_key = "crouch"
		elif s.stance == CF.Stance.PRONE:
			stance_key = "prone"
	var stance_col: Color = CFTheme.COL_US if s.stance == CF.Stance.CROUCH else (CFTheme.COL_AMBER if s.stance == CF.Stance.PRONE else CFTheme.COL_MUTED)
	var badge_s: float = minf(16.0, rr.size.y - 4.0)
	var badge: Rect2 = Rect2(rr.position.x + 3, rr.position.y + (rr.size.y - badge_s) * 0.5, badge_s, badge_s)
	if not v._icon("stance_icons", stance_key, badge.get_center(), badge_s - 2.0, Color(1, 1, 1, 0.95 if s.alive else 0.3)):
		CFRosterDraw._icon_stance(v, badge.get_center(), s.stance if s.alive else -1, stance_col)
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
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(rr.position.x + 23, rr.position.y + 1), s.short_name().to_upper(), 11, name_col, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 23 - state_w - 4)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(rr.end.x - state_w - 3, rr.position.y + 1), state_txt, 11, state_col, HORIZONTAL_ALIGNMENT_RIGHT, state_w)
	if s.alive:
		CFRosterDraw._draw_bar(v, Rect2(rr.position.x + 3, rr.end.y - 3.0, rr.size.x - 6, 2.2), s.health / s.max_health, CFTheme.COL_GOOD if s.health > s.max_health * 0.55 else (CFTheme.COL_WARN if s.health > s.max_health * 0.28 else CFTheme.COL_BAD))
	v._hit(rr, "select_man", s.id, interactive)

static func _icon_stance(v, c: Vector2, stance: int, col: Color) -> void:
	if stance == -1:
		v.draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), Color(0.6, 0.3, 0.26, 0.8), 2.0)
		v.draw_line(c + Vector2(4, -4), c + Vector2(-4, 4), Color(0.6, 0.3, 0.26, 0.8), 2.0)
	elif stance == CF.Stance.STAND:
		v.draw_circle(c + Vector2(0, -4.2), 2.5, col)
		v.draw_line(c + Vector2(0, -1.5), c + Vector2(0, 4), col, 2.2, true)
		v.draw_line(c + Vector2(-3, 3.5), c + Vector2(0, 4), col, 1.8, true)
		v.draw_line(c + Vector2(3, 3.5), c + Vector2(0, 4), col, 1.8, true)
	elif stance == CF.Stance.CROUCH:
		v.draw_circle(c + Vector2(0.5, -4.6), 2.4, col)
		v.draw_polyline(PackedVector2Array([c + Vector2(-3.5, 4), c + Vector2(0.5, -1), c + Vector2(3.5, 3.5)]), col, 2.2, true)
	else:
		v.draw_line(c + Vector2(-5, -2.5), c + Vector2(1, -2.5), col, 2.4, true)
		v.draw_circle(c + Vector2(3.2, -2.5), 2.2, col)
		v.draw_line(c + Vector2(-4, 2.5), c + Vector2(4.5, 3.5), col, 2.2, true)

static func _draw_bar(v, r: Rect2, frac: float, override_col: Color = Color(0, 0, 0, 0)) -> void:
	var f: float = clampf(frac, 0.0, 1.0)
	var frame: Dictionary = CFArt.ui_runtime("bar_frame", "status_bars")
	var track: Dictionary = CFArt.ui_runtime("bar_track", "status_bars")
	var fill_key: String = "health_high" if f > 0.55 else ("health_mid" if f > 0.28 else "health_low")
	if override_col.a > 0.0:
		fill_key = "xp_fill" if override_col.g > 0.5 else "health_low"
	var fill: Dictionary = CFArt.ui_runtime(fill_key, "status_bars")
	if frame.is_empty() or track.is_empty() or fill.is_empty():
		v.draw_rect(r, Color(0.03, 0.035, 0.035, 0.95))
		var col: Color = override_col if override_col.a > 0.0 else (CFTheme.COL_GOOD if f > 0.55 else (CFTheme.COL_WARN if f > 0.28 else CFTheme.COL_BAD))
		v.draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), col)
		return
	if r.size.y >= 5.0:
		v.draw_texture_rect_region(frame["texture"], Rect2(r.position - Vector2(1.5, 1.5), r.size + Vector2(3.0, 3.0)), frame["region"])
		var inner: Rect2 = r.grow(-2.0)
		v.draw_texture_rect_region(track["texture"], inner, track["region"])
		if f > 0.0:
			var src: Rect2 = fill["region"]
			src.size.x = src.size.x * f
			v.draw_texture_rect_region(fill["texture"], Rect2(inner.position, Vector2(inner.size.x * f, inner.size.y)), src)
	else:
		v.draw_texture_rect_region(track["texture"], r, track["region"])
		if f > 0.0:
			var src2: Rect2 = fill["region"]
			src2.size.x = src2.size.x * f
			v.draw_texture_rect_region(fill["texture"], Rect2(r.position, Vector2(r.size.x * f, r.size.y)), src2)

static func _draw_building_card(v, world: RefCounted, r: Rect2) -> void:
	var bi: int = int(v.game.selected_building_index)
	if bi < 0 or bi >= world.buildings.size():
		bi = 0
	var b: CFBuilding = world.buildings[bi]
	var col: Color = v._bcol(b.state)
	var state_key: String = CF.building_state_key(b.state)
	CFTheme.panel(v, r, Color(0.04, 0.06, 0.08, 0.94), CFTheme.COL_BORDER, CFTheme.COL_AMBER)
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 8), b.display_name, 21, Color(0.95, 0.92, 0.84))
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 32), "BUILDING %d/%d  ·  INTEGRITY %d%%" % [bi + 1, world.buildings.size(), int(round(b.integrity))], 12, CFTheme.COL_MUTED)
	# Real roof-state thumbnail for this building's sheet.
	var thumb_state: String = b.art_state_name()
	var thumb: Dictionary = CFArt.building_frame(b.house_id, thumb_state)
	if not thumb.is_empty():
		var tr: Rect2 = Rect2(r.end.x - 70.0, r.position.y + 6.0, 56.0, 46.0)
		v.draw_rect(tr.grow(2.0), Color(0.02, 0.03, 0.04, 0.7), true)
		v.draw_texture_rect_region(thumb["texture"], tr, thumb["region"], Color(1.15, 1.18, 1.24))
		v.draw_rect(tr.grow(2.0), Color(0.55, 0.58, 0.5, 0.5), false, 1.0)
	v.draw_line(Vector2(r.position.x + 14, r.position.y + 52), Vector2(r.end.x - 14, r.position.y + 52), CFTheme.COL_BORDER, 1.0)
	if not v._icon_rect("damage_icons", state_key, Rect2(r.position.x + 14, r.position.y + 60, 26, 26)):
		CFTheme.draw_diamond(v, Vector2(r.position.x + 27, r.position.y + 73), 6.0, col, Color(0.04, 0.06, 0.07), 1.0)
	var st_size: int = 22 if CF.building_state_name(b.state).length() <= 14 else 18
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x + 46, r.position.y + 60), CF.building_state_name(b.state), st_size, col)
	CFRosterDraw._draw_bar(v, Rect2(r.position.x + 14, r.position.y + 94, r.size.x - 28, 7), b.integrity / maxf(1.0, b.max_integrity), col)
	var fl_txt: String = "GROUND FLOOR" if b.occupants_floor[0] > 0 and b.occupants_floor[1] == 0 else ("UPPER FLOOR" if b.occupants_floor[1] > 0 and b.occupants_floor[0] == 0 else "ROOF CLOSED")
	if int(b.occupants_floor[0]) + int(b.occupants_floor[1]) == 0:
		fl_txt = "UNOCCUPIED"
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 108), "BREACHES %d  ·  ROOF HOLES %d  ·  GLASS %d" % [b.breaches.size(), b.roof_holes.size(), b.broken_windows], 12, Color(0.94, 0.88, 0.77))
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 126), "FIRES %d  ·  OBJECTS LOST %d" % [b.fires.size(), b.destroyed_objects], 12, Color(1.0, 0.72, 0.42) if b.fires.size() > 0 else Color(0.8, 0.78, 0.72))
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 144), "OCCUPANTS %d  (F0 %d / F1 %d)  ·  %s" % [int(b.occupants_floor[0]) + int(b.occupants_floor[1]), int(b.occupants_floor[0]), int(b.occupants_floor[1]), fl_txt], 12, Color(0.82, 0.86, 0.86))
	var sum: Dictionary = b.part_summary()
	var cnts: Dictionary = sum["counts"]
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 162), "PARTS  %d outer  ·  %d inner walls  ·  %d objects" % [int(cnts.get("outer_wall", 0)), int(cnts.get("inner_wall", 0)), int(cnts.get("object", 0))], 12, CFTheme.COL_MUTED)
	CFTheme.text(v, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 180), "LOAD CORE %d%%  ·  HITS %d  ·  SMALL ARMS SCAR WALLS" % [int(round(float(b.core.get("hp", 0.0)) / maxf(1.0, float(b.core.get("max_hp", 1.0))) * 100.0)), b.heavy_hits], 11, CFTheme.COL_MUTED)
	CFTheme.draw_wrapped(v, CFTheme.F_COND, "Breaches open sight and bullets. Fires spread slowly, block sight with smoke and can clear the ground. The tank rams walls slowly.", Vector2(r.position.x + 14, r.position.y + 200), 12, CFTheme.COL_MUTED, r.size.x - 28.0, 14.0)

static func _draw_tank_card(ui, world: RefCounted, r: Rect2, interactive: bool = true) -> void:
	var unit_v: Dictionary = world.units[CF.UNIT_WARHORSE]
	var vids: Array = world.warhorse_vehicle_ids() if world.has_method("warhorse_vehicle_ids") else [int(unit_v.get("vehicle_id", 0))]
	var vi: int = int(unit_v.get("vehicle_id", 0))
	if vi < 0 or vi >= world.vehicles.size():
		vi = 0
	var v: CFVehicle = world.vehicles[vi]
	var spec: Dictionary = CFVehicles.get_vehicle(v.kind)
	CFTheme.panel(ui, r, Color(0.04, 0.06, 0.08, 0.94), CFTheme.COL_BORDER, CFTheme.COL_US)
	CFTheme.text(ui, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 10), String(spec["short"]), 25, Color(0.95, 0.92, 0.84))
	var fleet_txt: String = ""
	if vids.size() > 1:
		CFBattleDraw._draw_text_button(ui, Rect2(r.position.x + 142, r.position.y + 8, 24, 26), "<", 19, false, interactive, "tank_prev")
		CFBattleDraw._draw_text_button(ui, Rect2(r.position.x + 168, r.position.y + 8, 24, 26), ">", 19, false, interactive, "tank_next")
		fleet_txt = "  ·  VEH %d/%d" % [vids.find(vi) + 1 if vids.has(vi) else 1, vids.size()]
	CFTheme.text(ui, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 35), "%s  ·  CREW %d  ·  %d PTS%s" % [String(spec["class"]).to_upper(), v.crew_max, v.cost, fleet_txt], 12, CFTheme.COL_MUTED)
	ui._icon("unit_icons", "mbt", Vector2(r.end.x - 36.0, r.position.y + 30.0), 44.0)
	ui.draw_line(Vector2(r.position.x + 14, r.position.y + 57), Vector2(r.end.x - 14, r.position.y + 57), CFTheme.COL_BORDER, 1.0)
	CFTheme.text(ui, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 63), "HULL INTEGRITY", 11, CFTheme.COL_MUTED)
	var col: Color = CFTheme.COL_GOOD if v.hp > v.max_hp * 0.5 else (CFTheme.COL_WARN if v.hp > 0.0 else CFTheme.COL_BAD)
	CFTheme.text(ui, CFTheme.F_COND_BOLD, Vector2(r.position.x + 14, r.position.y + 74), "%d / %d" % [int(round(v.hp)), int(round(v.max_hp))], 24, col)
	CFRosterDraw._draw_bar(ui, Rect2(r.position.x + 14, r.position.y + 101, r.size.x - 28, 6), v.hp / maxf(1.0, v.max_hp))
	CFTheme.text(ui, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, r.position.y + 110), "MODULES", 10, CFTheme.COL_MUTED)
	var mods: Array = [["TRK", "tracks"], ["ENG", "engine"], ["GUN", "gun"], ["OPT", "optics"], ["AMMO", "ammo_rack"]]
	var mw: float = (r.size.x - 28.0 - 16.0) / 5.0
	for mi in range(mods.size()):
		var mx: float = r.position.x + 14.0 + float(mi) * (mw + 4.0)
		var mfrac: float = v.module_frac(String(mods[mi][1]))
		var mcol: Color = CFTheme.COL_GOOD if mfrac > 0.5 else (CFTheme.COL_WARN if mfrac > 0.0 else CFTheme.COL_BAD)
		CFTheme.text(ui, CFTheme.F_COND_SEMI, Vector2(mx, r.position.y + 124), String(mods[mi][0]), 9, CFTheme.COL_MUTED)
		ui.draw_rect(Rect2(mx, r.position.y + 137, mw, 4), Color(0.1, 0.12, 0.13, 0.95))
		ui.draw_rect(Rect2(mx, r.position.y + 137, mw * mfrac, 4), mcol)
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
		CFTheme.text(ui, CFTheme.F_COND_SEMI, Vector2(r.position.x + 14, ry), String(row[0]), 11, CFTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, lab_w)
		CFTheme.text(ui, CFTheme.F_COND_SEMI, Vector2(r.end.x - 14.0 - val_w, ry), String(row[1]), 12, Color(0.92, 0.89, 0.81), HORIZONTAL_ALIGNMENT_RIGHT, val_w)
		ui.draw_line(Vector2(r.position.x + 14, ry + 18), Vector2(r.end.x - 14, ry + 18), Color(0.3, 0.35, 0.38, 0.3), 1.0)
		ry += 21.0
	CFTheme.draw_wrapped(ui, CFTheme.F_COND, "Armor x100: F%d S%d R%d T%d · Pen %d/%d/%d/%d" % [
		int(round(v.armor_mult("front") * 100.0)), int(round(v.armor_mult("side") * 100.0)), int(round(v.armor_mult("rear") * 100.0)), int(round(v.armor_mult("top") * 100.0)),
		int(v.armor_threshold("front")), int(v.armor_threshold("side")), int(v.armor_threshold("rear")), int(v.armor_threshold("top"))
	], Vector2(r.position.x + 14, ry + 4), 10, CFTheme.COL_DIM, r.size.x - 28.0, 12.5)

# ---------------------------------------------------------------------------
# Banner, pause, report
# ---------------------------------------------------------------------------

static func _draw_banner(v, w: float, h: float) -> void:
	var txt: String = String(v.game.banner_text)
	if txt == "" or float(v.game.banner_time) <= 0.0:
		return
	var alpha: float = clampf(float(v.game.banner_time) / 0.45, 0.0, 1.0)
	var bw: float = maxf(360.0, CFTheme.text_w(CFTheme.F_COND_BOLD, txt, 25) + 70.0)
	var r: Rect2 = Rect2(w * 0.5 - bw * 0.5, 56.0, bw, 42.0)
	v.draw_rect(r, Color(0.035, 0.05, 0.068, 0.9 * alpha))
	v.draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), Color(v.game.banner_color.r, v.game.banner_color.g, v.game.banner_color.b, alpha))
	v.draw_rect(Rect2(r.end.x - 4, r.position.y, 4, r.size.y), Color(v.game.banner_color.r, v.game.banner_color.g, v.game.banner_color.b, alpha))
	CFTheme.text(v, CFTheme.F_COND_BOLD, Vector2(r.position.x, r.position.y + 7), txt, 25, Color(v.game.banner_color.r, v.game.banner_color.g, v.game.banner_color.b, alpha), HORIZONTAL_ALIGNMENT_CENTER, bw)

## The civilian warning band under the top bar: the lost state for four
## seconds after a civilian dies, the limit state while the mission sits one
## loss below its limit, with the hatch over the play area while that limit
## state holds. The band sits clear of the transient banner strip, so the two
## never cover each other. Flagged: CFCivWarn.use_art off draws nothing here and
## leaves the old banner path as the only alert.
