extends Node2D
## Draws everything that moves: soldiers, bullets, tank, effects, markers and the order ghost.

var world: RefCounted = null
var overlay: Dictionary = {}
var anim_t: float = 0.0

func set_data(world_ref: RefCounted, p_overlay: Dictionary, p_anim_t: float) -> void:
	world = world_ref
	overlay = p_overlay
	anim_t = p_anim_t
	queue_redraw()

func _is_selected_unit(uid: int) -> bool:
	return int(overlay.get("selected_unit", -1)) == uid

func _selected_man() -> int:
	return int(overlay.get("selected_man", -1))

func _selected_building() -> bool:
	return bool(overlay.get("selected_building", false))

func _reveal_all() -> bool:
	return bool(overlay.get("reveal_all", false))

func _menu_mode() -> bool:
	return bool(overlay.get("menu_mode", false))

func _draw() -> void:
	if world == null:
		return
	_draw_decals()
	_draw_building_fires()
	_draw_dead()
	_draw_shadows_and_cover_arcs()
	_draw_tank()
	_draw_mortar_tubes()
	_draw_mines()
	_draw_soldiers()
	_draw_projectiles()
	_draw_effects()
	if not _menu_mode():
		_draw_support_overlays()
		_draw_bomber_pick()
		_draw_aim_lines()
		_draw_markers()
		_draw_enemy_hidden_markers()
		_draw_engineer_overlays()
		if bool(overlay.get("drag_active", false)):
			_draw_order_ghost()

# ---------------------------------------------------------------------------
# Decals
# ---------------------------------------------------------------------------

func _draw_decal(decal_id: String, frame_key: String, center: Vector2, size: Vector2, rot: float = 0.0, tint: Color = Color.WHITE) -> bool:
	var d: Dictionary = CFArt.terrain_decal(decal_id, frame_key)
	if d.is_empty():
		return false
	draw_set_transform(center, rot, Vector2.ONE)
	draw_texture_rect_region(d["texture"], Rect2(-size * 0.5, size), d["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _draw_decals() -> void:
	for d in world.decals:
		var p: Vector2 = d["pos"]
		var h: int = int(absf(p.x * 7.13 + p.y * 13.7))
		match String(d["type"]):
			"track":
				var ang: float = float(d["angle"])
				if not _draw_decal("decals_tracks", "tire_tracks", p, Vector2(64, 32), ang, Color(1, 1, 1, 0.5)):
					var dir: Vector2 = Vector2.from_angle(ang)
					draw_line(p - dir * 5.0, p + dir * 5.0, Color(0.16, 0.13, 0.1, 0.35), 5.5, true)
					draw_line(p - dir * 4.0, p + dir * 3.0, Color(0.36, 0.3, 0.23, 0.28), 2.0)
			"scorch":
				var rad: float = float(d.get("radius", 24.0))
				var size: float = clampf(rad * 3.2, 30.0, 150.0)
				var keys: Array[String] = ["round", "directional", "burst"]
				if not _draw_decal("decals_scorch", keys[h % 3], p, Vector2(size, size), 0.0, Color(1, 1, 1, 0.72)):
					for i in range(4):
						var off: Vector2 = Vector2(cos(float(i) * 1.7), sin(float(i) * 1.7)) * rad * 0.28
						draw_circle(p + off, rad * (0.62 - 0.08 * float(i)), Color(0.07, 0.06, 0.055, 0.42))
					draw_circle(p, rad * 0.34, Color(0.05, 0.045, 0.04, 0.55))
			"crater":
				var cr: float = float(d.get("radius", 20.0))
				var size2: float = clampf(cr * 4.4, 44.0, 190.0)
				if not _draw_decal("crater", "artillery_crater", p, Vector2(size2, size2), 0.0, Color(1, 1, 1, 0.9)):
					draw_circle(p, cr, Color(0.1, 0.09, 0.08, 0.5))
					draw_circle(p + Vector2(1.5, 1.5), cr * 0.68, Color(0.25, 0.21, 0.17, 0.65))
					draw_arc(p, cr, 0.0, TAU, 16, Color(0.42, 0.34, 0.25, 0.5), 2.0, true)
					draw_arc(p, cr * 0.55, 0.2, 2.6, 10, Color(0.08, 0.07, 0.06, 0.6), 1.5)
			"blood":
				var br: float = float(d.get("radius", 4.0))
				var size3: float = clampf(br * 6.5, 18.0, 62.0)
				var bkeys: Array[String] = ["pool_fresh", "pool_dried", "splatter", "spray", "drag_smear", "drops"]
				if not _draw_decal("decals_blood", bkeys[h % 6], p, Vector2(size3, size3), 0.0, Color(1, 1, 1, 0.88)):
					draw_circle(p, br, Color(0.32, 0.07, 0.06, 0.55))
					draw_circle(p + Vector2(br * 0.7, -br * 0.35), br * 0.45, Color(0.32, 0.07, 0.06, 0.45))
					draw_circle(p + Vector2(-br * 0.6, br * 0.3), br * 0.35, Color(0.32, 0.07, 0.06, 0.4))

func _draw_dead() -> void:
	for s in world.soldiers:
		if s.alive:
			continue
		if s.team == CF.Team.INS and not (s.discovered_by_us or _reveal_all()):
			continue
		_draw_corpse(s)

func _draw_corpse(s: CFSoldier) -> void:
	var pos: Vector2 = s.death_pos
	var ang: float = s.death_facing
	# Blood pool decal under the body.
	if not _draw_decal("decals_blood", "pool_dried", pos + Vector2(1, 2), Vector2(36, 36), 0.0, Color(1, 1, 1, 0.8)):
		draw_circle(pos + Vector2(2, 2), 13.5, Color(0.16, 0.03, 0.03, 0.46))
		draw_circle(pos + Vector2(-3, 1), 8.0, Color(0.13, 0.025, 0.025, 0.36))
	# Real actor dead frame first.
	if s.actor != "":
		var f: Dictionary = CFArt.actor_frame(s.actor, "stand", "dead", 0, ang)
		if f.is_empty():
			f = CFArt.actor_frame(s.actor, "prone", "dead", 0, ang)
		if not f.is_empty():
			draw_set_transform(pos, 0.0, Vector2(CFArt.ART_SCALE, CFArt.ART_SCALE))
			draw_texture_rect_region(f["texture"], Rect2(-f["anchor"], f["cell"]), f["region"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
	draw_set_transform(pos, ang, Vector2.ONE)
	var body: Color = Color("#3e4737") if s.team == CF.Team.US else Color("#44392f")
	var dark: Color = Color(0.07, 0.07, 0.06, 0.78)
	# Fallen limbs and torso.
	draw_line(Vector2(-10, 0), Vector2(-22, 6), body.darkened(0.15), 5.0, true)
	draw_line(Vector2(-8, 2), Vector2(-19, -5), body.darkened(0.25), 4.4, true)
	draw_colored_polygon(_ellipse(Vector2(0, 0), 12.0, 6.0, 12), body)
	draw_arc(Vector2(0, 0), 12.0, 0.0, TAU, 14, dark, 1.4, true)
	draw_circle(Vector2(8, 1.5), 4.0, Color("#726b5a") if s.team == CF.Team.US else Color("#282626"))
	draw_line(Vector2(2, -6), Vector2(17, -12), Color("#1c1f21"), 2.4, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------------------
# Living soldiers
# ---------------------------------------------------------------------------

func _draw_shadows_and_cover_arcs() -> void:
	for s in world.soldiers:
		if not s.alive:
			continue
		var pteam_shadow: int = int(world.player_side) if world != null else CF.Team.US
		if s.team != pteam_shadow and not _visible_enemy(s):
			continue
		var shadow_r: float = 7.5 if s.stance != CF.Stance.PRONE else 5.0
		if s.downed:
			shadow_r = 10.0
		elif s.stance == CF.Stance.CROUCH:
			shadow_r = 8.8
		draw_set_transform(s.pos + Vector2(3.4, 4.0), s.facing, Vector2(1.28, 0.86))
		draw_circle(Vector2.ZERO, shadow_r, Color(0.02, 0.02, 0.02, 0.46))
		draw_set_transform(s.pos + Vector2(1.8, 2.2), s.facing, Vector2(1.16, 0.82))
		draw_circle(Vector2.ZERO, shadow_r * 0.86, Color(0.02, 0.02, 0.02, 0.24))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if s.team == pteam_shadow and s.in_cover and not s.downed and not s.surrendered and not _menu_mode():
			draw_arc(s.pos, 13.5, s.facing + 2.15, s.facing + 3.98, 8, Color(0.48, 0.70, 0.76, 0.42), 1.6, true)
			draw_arc(s.pos, 13.5, s.facing - 0.87, s.facing + 0.98, 8, Color(0.48, 0.70, 0.76, 0.42), 1.6, true)

func _visible_enemy(s: CFSoldier) -> bool:
	if _reveal_all():
		return s.alive or s.discovered_by_us
	if _menu_mode():
		return false
	return s.spot_timer(int(world.player_side)) > 0.001

func _draw_soldiers() -> void:
	for s in world.soldiers:
		if not s.alive:
			continue
		var enemy: bool = s.team != int(world.player_side)
		if enemy and not _visible_enemy(s):
			continue
		_draw_soldier(s, enemy)

func _stance_name(s: CFSoldier) -> String:
	if s.stance == CF.Stance.CROUCH:
		return "crouch"
	if s.stance == CF.Stance.PRONE:
		return "prone"
	return "stand"

func _soldier_anim(s: CFSoldier) -> Array:
	# Returns [stance, action, frame] for the art-layer actor sheet.
	if s.downed:
		if s.moving:
			return ["prone", "wounded_crawl", int(s.walk_phase * 1.4 + float(s.id)) % 6]
		return ["prone", "wounded_idle", 0]
	if s.surrendered:
		return ["stand", "surrender", int(anim_t * 3.0 + float(s.id)) % 2]
	if s.aiding_target_id != -1 or (s.being_aided_by != -1 and s.action_anim_timer > 0.0):
		return [_stance_name(s), "idle", 0]
	var st: String = _stance_name(s)
	if s.unit_id >= 0 and s.unit_id < world.units.size() and String(world.units[s.unit_id]["kind"]) == "mortar" and not s.moving:
		st = "crouch"
	if s.reload_total > 0.0 and s.reload_timer > 0.0:
		var frac: float = 1.0 - s.reload_timer / maxf(0.01, s.reload_total)
		return [st, "reload", clampi(int(frac * 6.0), 0, 5)]
	if s.shoot_anim_timer > 0.0 and s.reload_timer <= 0.0:
		var f: int = clampi(int((1.0 - s.shoot_anim_timer / 0.16) * 12.0), 0, 1)
		return [st, "fire", f]
	if s.moving:
		if s.stance == CF.Stance.PRONE:
			return ["prone", "crawl", int(s.walk_phase * 1.6) % 6]
		return [st, "walk", int(s.walk_phase * 1.8) % 8]
	return [st, "idle", 0]

func _actor_frame_fallback(actor_id: String, stance: String, action: String, frame: int, facing: float) -> Dictionary:
	var f: Dictionary = CFArt.actor_frame(actor_id, stance, action, frame, facing)
	if not f.is_empty():
		return f
	if stance != "stand":
		f = CFArt.actor_frame(actor_id, "stand", action, frame, facing)
		if not f.is_empty():
			return f
	if action != "idle":
		f = CFArt.actor_frame(actor_id, stance, "idle", 0, facing)
		if not f.is_empty():
			return f
	if stance != "stand":
		f = CFArt.actor_frame(actor_id, "stand", "idle", 0, facing)
	return f

func _draw_soldier_sprite(s: CFSoldier, enemy: bool, pos: Vector2) -> bool:
	if s.actor == "":
		return false
	var st: Array = _soldier_anim(s)
	var f: Dictionary = _actor_frame_fallback(s.actor, String(st[0]), String(st[1]), int(st[2]), s.facing)
	if f.is_empty():
		return false
	draw_set_transform(pos, 0.0, Vector2(CFArt.ART_SCALE, CFArt.ART_SCALE))
	draw_texture_rect_region(f["texture"], Rect2(-f["anchor"], f["cell"]), f["region"])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _draw_fx(fx_id: String, frame: int, pos: Vector2, rot: float, sc: float, tint: Color = Color.WHITE) -> bool:
	var f: Dictionary = CFArt.fx_frame(fx_id, frame)
	if f.is_empty():
		return false
	draw_set_transform(pos, rot, Vector2(sc, sc))
	draw_texture_rect_region(f["texture"], Rect2(-f["anchor"], f["cell"]), f["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _draw_ring(piece_key: String, pos: Vector2, sc: float, rot: float = 0.0, tint: Color = Color.WHITE) -> bool:
	var p: Dictionary = CFArt.ui_runtime(piece_key, "selection_rings")
	if p.is_empty() or not p.has("texture"):
		return false
	draw_set_transform(pos, rot, Vector2(sc, sc))
	draw_texture_rect_region(p["texture"], Rect2(-CFArt.ui_anchor(p), p["cell"]), p["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _draw_soldier_muzzle(s: CFSoldier, pos: Vector2) -> void:
	var stance_name: String = _stance_name(s)
	var off: Vector2 = CFArt.actor_muzzle(s.actor, stance_name, s.facing)
	if off == Vector2.ZERO:
		off = Vector2(24.0, 0.0).rotated(s.facing)
	var mpos: Vector2 = pos + off * CFArt.ART_SCALE
	var fx_id: String = "muzzle_flash_rifle"
	var sc: float = CFArt.ART_SCALE
	if s.weapon_class() == "lmg":
		fx_id = "muzzle_flash_mg"
	elif s.weapon_id == "rpg":
		fx_id = "muzzle_flash_large"
		sc = 0.34
	var frame: int = clampi(int((1.0 - s.muzzle_timer / 0.07) * 4.0), 0, 3)
	if _draw_fx(fx_id, frame, mpos, s.facing + PI * 0.5, sc):
		return
	var dir: Vector2 = Vector2.from_angle(s.facing)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var rad: float = 10.0 if s.weapon_id == "rpg" else 7.5
	draw_colored_polygon(PackedVector2Array([mpos, mpos + dir * rad * 1.2 + perp * rad * 0.45, mpos + dir * rad * 0.7, mpos + dir * rad * 1.2 - perp * rad * 0.45]), Color(1.0, 0.84, 0.42, 0.9))
	draw_circle(mpos + dir * rad * 0.3, rad * 0.3 + 1.0, Color(1.0, 0.98, 0.88, 0.9))

func _draw_down_figure(s: CFSoldier, pos: Vector2, enemy: bool) -> void:
	var body: Color = Color("#4c5541") if not enemy else Color("#51423a")
	var dark: Color = Color(0.08, 0.08, 0.07, 0.78)
	var helmet: Color = Color("#77705d") if not enemy else Color("#2b2929")
	# Fresh blood under the man.
	draw_circle(pos + Vector2(1.5, 2.0), 13.0, Color(0.20, 0.035, 0.03, 0.42))
	draw_circle(pos + Vector2(-4.0, 1.0), 8.0, Color(0.16, 0.03, 0.025, 0.36))
	draw_set_transform(pos, s.facing + 0.55, Vector2.ONE)
	# Sprawled legs and torso.
	draw_line(Vector2(-8, 1), Vector2(-21, 6), body.darkened(0.18), 5.2, true)
	draw_line(Vector2(-8, -1), Vector2(-19, -6), body.darkened(0.26), 4.6, true)
	draw_colored_polygon(_ellipse(Vector2(-1, 0), 10.6, 5.6, 14), body)
	draw_polyline(_ellipse(Vector2(-1, 0), 10.6, 5.6, 15), dark, 1.3, true)
	draw_rect(Rect2(-9.5, -4.0, 4.6, 8.0), body.darkened(0.22))
	# One arm flung out, the rifle dropped beside him.
	draw_line(Vector2(1, 3), Vector2(11, 10), body.darkened(0.1), 3.4, true)
	draw_circle(Vector2(6.4, 0.6), 3.9, helmet)
	draw_arc(Vector2(6.4, 0.6), 3.9, 0.0, TAU, 14, Color(0.07, 0.06, 0.05, 0.8), 1.2, true)
	draw_line(Vector2(4, -10), Vector2(19, -14), Color("#1b1e21"), 2.2, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Bleed timer ring.
	var frac: float = clampf(s.bleed_timer / maxf(1.0, s.bleed_total), 0.0, 1.0)
	draw_arc(pos, 15.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 20, Color(0.86, 0.36, 0.26, 0.85), 2.0, true)
	if s.being_aided_by != -1:
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-26, -24), "AID", 12, CFTheme.COL_GOOD, HORIZONTAL_ALIGNMENT_CENTER, 52, true, Color(0, 0, 0, 0.85), 3)

func _draw_surrendered_figure(s: CFSoldier, pos: Vector2, enemy: bool) -> void:
	var body: Color = Color("#555a4b") if not enemy else Color("#57483e")
	var dark: Color = Color(0.07, 0.07, 0.06, 0.8)
	var helmet: Color = Color("#77705d") if not enemy else Color("#2b2929")
	draw_set_transform(pos, s.facing, Vector2.ONE)
	# Kneeling silhouette with hands raised.
	draw_circle(Vector2(-1.5, 0), 7.6, body.darkened(0.2))
	draw_circle(Vector2(0.0, 0), 6.0, body)
	draw_arc(Vector2(0.0, 0), 6.0, 0.0, TAU, 16, dark, 1.3, true)
	draw_line(Vector2(1, -4.5), Vector2(8, -9), body.lightened(0.12), 2.6, true)
	draw_line(Vector2(1, 4.5), Vector2(8, 9), body.lightened(0.12), 2.6, true)
	draw_circle(Vector2(8.5, -9), 2.2, Color("#a38363"))
	draw_circle(Vector2(8.5, 9), 2.2, Color("#a38363"))
	draw_circle(Vector2(1.6, 0.0), 3.8, helmet)
	draw_arc(Vector2(1.6, 0.0), 3.8, 0.0, TAU, 14, dark, 1.1, true)
	# Weapon on the ground in front.
	draw_line(Vector2(11, -13), Vector2(22, -10), Color("#1b1e21"), 2.0, true)
	# Raised white rag.
	draw_line(Vector2(-2, -6), Vector2(-5, -15), Color("#8b8272"), 1.4, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -15), Vector2(-12, -17), Vector2(-11, -12.5), Vector2(-5, -13)]), Color(0.80, 0.78, 0.72, 0.88))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-26, -27), "SURRENDERED", 11, Color(0.86, 0.84, 0.78, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 52, true, Color(0, 0, 0, 0.85), 3)

func _draw_building_fires() -> void:
	# Fire glow and flames from every burning building room (drawn above the roof).
	for b in world.buildings:
		var bld: CFBuilding = b
		for f in bld.fires:
			var fp: Vector2 = f["pos"]
			var pulse: float = 0.84 + 0.16 * sin(anim_t * 9.0 + fp.x * 0.13 + fp.y * 0.07)
			draw_circle(fp, 36.0 * pulse, Color(1.0, 0.36, 0.08, 0.16))
			draw_circle(fp, 23.0 * pulse, Color(1.0, 0.50, 0.14, 0.24))
			draw_circle(fp, 12.0 * pulse, Color(1.0, 0.72, 0.28, 0.34))
			_draw_fx("fire_loop", int(anim_t * 11.0 + fp.x * 0.1) % 8, fp, 0.0, 0.58, Color(1, 1, 1, 0.95))
			if int(anim_t * 7.0 + fp.y * 0.2) % 5 == 0:
				draw_circle(fp + Vector2(-4.0 + 8.0 * sin(anim_t * 5.0 + fp.x), -14.0), 2.2, Color(1.0, 0.62, 0.22, 0.8))

func _draw_fire_smoke() -> void:
	# Thick dark smoke over active fires; its radius matches the LOS smoke block.
	for b in world.buildings:
		var bld: CFBuilding = b
		for f in bld.fires:
			var fp: Vector2 = f["pos"]
			for i in range(3):
				var ph: float = anim_t * 0.35 + float(i) * 2.1 + fp.x * 0.02
				var off: Vector2 = Vector2(cos(ph) * 10.0, -6.0 - float(i) * 9.0 + sin(ph * 1.3) * 4.0)
				draw_circle(fp + off, 27.0 - float(i) * 4.0, Color(0.10, 0.095, 0.09, 0.26 - float(i) * 0.04))
			_draw_fx("smoke_column", int(anim_t * 6.0 + fp.y * 0.05) % 6, fp + Vector2(0, -10), 0.0, 0.55, Color(0.85, 0.82, 0.78, 0.62))

func _draw_soldier_status_markers(s: CFSoldier, pos: Vector2) -> void:
	if s.trapped_timer > 0.0:
		var tcol: Color = Color(1.0, 0.74, 0.32) if s.trapped_kind == "crawl" else Color(1.0, 0.42, 0.32)
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-30, -39), "TRAPPED %.0fs" % maxf(0.0, s.trapped_timer), 11, tcol, HORIZONTAL_ALIGNMENT_CENTER, 60, true, Color(0, 0, 0, 0.85), 3)
	elif s.stun_timer > 0.0:
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-24, -39), "STUNNED", 11, Color(1.0, 0.82, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 48, true, Color(0, 0, 0, 0.85), 3)
	if not _menu_mode() and s.is_effective():
		if s.blind_timer > 0.0:
			CFTheme.text(self, CFTheme.F_COND_SEMI, pos + Vector2(-22, -49), "DUST", 10, Color(0.82, 0.78, 0.66), HORIZONTAL_ALIGNMENT_CENTER, 44, true, Color(0, 0, 0, 0.8), 2)
		if s.floor_level > 0:
			CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(11, -24), "UP", 10, Color(0.68, 0.86, 0.96), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.85), 3)
		elif world != null and world._building_at_point(pos, 3.0) != null:
			CFTheme.text(self, CFTheme.F_COND_SEMI, pos + Vector2(11, -24), "IN", 10, Color(0.86, 0.80, 0.62), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.85), 3)
	if s.aiding_target_id != -1 or s.treat_timer > 0.0:
		draw_rect(Rect2(pos + Vector2(-3.2, -27.5), Vector2(6.4, 2.2)), Color(0.86, 0.90, 0.84, 0.95))
		draw_rect(Rect2(pos + Vector2(-1.1, -29.6), Vector2(2.2, 6.4)), Color(0.86, 0.90, 0.84, 0.95))
		if s.treat_timer > 0.0 and s.treat_total > 0.0:
			_draw_treat_ring(pos, 1.0 - s.treat_timer / maxf(0.01, s.treat_total))
	elif s.patched:
		_draw_health_bar(pos + Vector2(-13.0, -20.0), 26.0, s.health / s.max_health, 2.6)
	if s.downed:
		_draw_health_bar(pos + Vector2(-13.0, -21.0), 26.0, s.bleed_timer / maxf(1.0, s.bleed_total), 3.0, Color(0.86, 0.36, 0.26))
	if not _menu_mode():
		var show_bar: bool = false
		if s.team == int(world.player_side) and _is_selected_unit(s.unit_id):
			show_bar = true
		if s.health < s.max_health * 0.999:
			show_bar = true
		if s.suppress >= 45.0:
			show_bar = true
		if show_bar:
			_draw_health_bar(pos + Vector2(-13.0, -20.0), 26.0, s.health / s.max_health, 3.0)
			if s.suppress >= 30.0:
				_draw_health_bar(pos + Vector2(-13.0, -16.2), 26.0, s.suppress / 100.0, 1.8, Color(0.82, 0.72, 0.42))
			if s.morale < 35.0:
				_draw_health_bar(pos + Vector2(-13.0, -13.6), 26.0, s.morale / 100.0, 1.4, Color(0.80, 0.40, 0.34))
		if s.being_aided_by != -1:
			_draw_health_bar(pos + Vector2(-13.0, -22.0), 26.0, 1.0 - (s.bleed_total - s.bleed_timer) / maxf(1.0, s.bleed_total), 2.0, Color(0.84, 0.36, 0.28))

func _draw_soldier(s: CFSoldier, enemy: bool) -> void:
	var pos: Vector2 = s.pos
	var sel_man: bool = (not enemy) and _selected_man() == s.id
	if sel_man and not _menu_mode():
		if not _draw_ring("selected", pos, 0.42, 0.0, Color(1, 1, 1, 0.92)):
			draw_arc(pos, 15.5, 0.0, TAU, 20, CFTheme.COL_AMBER, 2.0, true)
			draw_arc(pos, 18.5 + sin(anim_t * 4.0) * 1.4, 0.0, TAU, 22, Color(1.0, 0.75, 0.4, 0.30), 1.2, true)
	# Art layer actor sheet first; vector fallback below.
	if _draw_soldier_sprite(s, enemy, pos):
		if s.muzzle_timer > 0.0 and not s.downed and not s.surrendered:
			_draw_soldier_muzzle(s, pos)
		if s.hit_flash > 0.0:
			draw_circle(pos, 8.2, Color(1.0, 0.86, 0.76, clampf(s.hit_flash / 0.14, 0.0, 1.0) * 0.5))
		_draw_soldier_status_markers(s, pos)
		return
	if s.downed:
		_draw_down_figure(s, pos, enemy)
		return
	if s.surrendered:
		_draw_surrendered_figure(s, pos, enemy)
		return
	var body: Color = Color("#59614a") if not enemy else Color("#5e4c40")
	var body_dark: Color = Color("#383f2f") if not enemy else Color("#3b3029")
	var helmet: Color = Color("#948a6f") if not enemy else Color("#2a2829")
	var accent: Color = CFTheme.COL_US if not enemy else CFTheme.COL_INS
	var weapon_col: Color = Color("#1b1e21")
	var w: Dictionary = CFWeapons.get_weapon(s.weapon_id)
	var is_rpg: bool = s.weapon_id == "rpg"
	var wlen: float = 24.0 if is_rpg else (18.5 if s.weapon_id in ["saw", "rpk", "pkm"] else 15.5)
	if s.stance == CF.Stance.CROUCH:
		wlen -= 2.0
	elif s.stance == CF.Stance.PRONE:
		wlen += 3.0
	draw_set_transform(pos, s.facing, Vector2.ONE)
	if s.stance == CF.Stance.STAND:
		# Backpack and torso.
		draw_rect(Rect2(-9.5, -4.4, 5.0, 8.8), body_dark)
		draw_circle(Vector2(-0.3, 0.0), 6.4, body)
		draw_arc(Vector2(-0.3, 0.0), 6.4, 0.0, TAU, 18, Color(0.08, 0.1, 0.07, 0.75), 1.4, true)
		draw_arc(Vector2(-0.3, 0.0), 5.1, -0.9, -0.15, 5, accent, 1.6, true)
		# Arms / weapon.
		_draw_weapon_local(wlen, is_rpg, weapon_col, body)
		# Helmet.
		draw_circle(Vector2(1.7, 0.0), 4.1, helmet)
		draw_arc(Vector2(1.7, 0.0), 4.1, 0.0, TAU, 16, Color(0.1, 0.09, 0.07, 0.72), 1.2, true)
		draw_arc(Vector2(1.7, 0.0), 3.5, 2.1, 4.2, 6, accent, 1.4, true)
		if s.is_leader:
			draw_line(Vector2(1.0, -2.8), Vector2(1.0, 2.8), Color("#3a3a36"), 1.2)
			draw_line(Vector2(1.0, -2.8), Vector2(3.8, -2.8), Color("#3a3a36"), 1.2)
	elif s.stance == CF.Stance.CROUCH:
		# Dark kneeling ring behind the torso.
		draw_circle(Vector2(-0.8, 0.0), 8.2, body_dark)
		draw_arc(Vector2(-0.8, 0.0), 8.2, 1.8, 4.5, 10, Color(0.08, 0.1, 0.07, 0.65), 1.4, true)
		draw_rect(Rect2(-9.0, -4.0, 4.4, 8.0), body_dark)
		draw_circle(Vector2(0.2, 0.0), 5.8, body)
		draw_arc(Vector2(0.2, 0.0), 5.8, 0.0, TAU, 16, Color(0.08, 0.1, 0.07, 0.75), 1.3, true)
		draw_arc(Vector2(0.2, 0.0), 4.6, -0.9, -0.15, 5, accent, 1.4, true)
		_draw_weapon_local(wlen, is_rpg, weapon_col, body)
		draw_circle(Vector2(1.8, 0.0), 3.7, helmet)
		draw_arc(Vector2(1.8, 0.0), 3.7, 0.0, TAU, 14, Color(0.1, 0.09, 0.07, 0.72), 1.1, true)
		draw_arc(Vector2(1.8, 0.0), 3.1, 2.1, 4.2, 6, accent, 1.3, true)
		if s.is_leader:
			draw_line(Vector2(1.0, -2.4), Vector2(1.0, 2.4), Color("#3a3a36"), 1.1)
			draw_line(Vector2(1.0, -2.4), Vector2(3.4, -2.4), Color("#3a3a36"), 1.1)
	else:
		# Prone silhouette: narrow, elongated, weapon forward.
		draw_line(Vector2(-11, -2), Vector2(-19, -4.2), body_dark, 3.4, true)
		draw_line(Vector2(-11, 2), Vector2(-19, 4.2), body_dark, 3.4, true)
		draw_colored_polygon(_ellipse(Vector2(-0.5, 0.0), 10.4, 4.9, 14), body)
		draw_polyline(_ellipse(Vector2(-0.5, 0.0), 10.4, 4.9, 15), Color(0.08, 0.1, 0.07, 0.78), 1.3, true)
		draw_rect(Rect2(-10.0, -3.0, 4.0, 6.0), body_dark)
		draw_line(Vector2(3.0, 1.0), Vector2(4.0, -3.6), accent, 1.5, true)
		_draw_weapon_local(wlen, is_rpg, weapon_col, body)
		draw_circle(Vector2(7.2, 0.0), 3.5, helmet)
		draw_arc(Vector2(7.2, 0.0), 3.5, 0.0, TAU, 14, Color(0.1, 0.09, 0.07, 0.72), 1.1, true)
		draw_arc(Vector2(7.2, 0.0), 2.9, 2.1, 4.2, 6, accent, 1.4, true)
	# Muzzle flash local.
	if s.muzzle_timer > 0.0 and wlen > 0.0:
		var mx: float = wlen + 3.0
		var k: float = clampf(s.muzzle_timer / 0.07, 0.0, 1.0)
		var r: float = (10.0 if is_rpg else 7.5) * (0.65 + 0.35 * k)
		draw_colored_polygon(PackedVector2Array([
			Vector2(mx, 1.6), Vector2(mx + r * 0.55, 1.6 - r * 0.28), Vector2(mx + r, 1.6),
			Vector2(mx + r * 0.55, 1.6 + r * 0.28)
		]), Color(1.0, 0.86, 0.45, 0.95))
		draw_circle(Vector2(mx + 1.0, 1.6), r * 0.26, Color(1.0, 0.98, 0.85, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if s.hit_flash > 0.0:
		draw_circle(pos, 8.2, Color(1.0, 0.86, 0.76, clampf(s.hit_flash / 0.14, 0.0, 1.0) * 0.5))
	_draw_soldier_status_markers(s, pos)

func _draw_weapon_local(wlen: float, is_rpg: bool, weapon_col: Color, body: Color) -> void:
	if is_rpg:
		# Launcher tube across the shoulder with a cone warhead.
		draw_line(Vector2(-8.0, 3.4), Vector2(wlen, 3.4), Color("#8b815d"), 4.4, true)
		draw_line(Vector2(-7.0, 3.0), Vector2(wlen, 3.0), Color("#b8ac80"), 1.3, true)
		draw_colored_polygon(PackedVector2Array([Vector2(wlen, 0.0), Vector2(wlen + 6.5, 3.4), Vector2(wlen, 6.8)]), Color("#7b4a35"))
		draw_circle(Vector2(2.0, 6.0), 2.0, Color("#bd9f7e"))
		draw_circle(Vector2(12.0, 6.0), 2.0, Color("#bd9f7e"))
	else:
		draw_line(Vector2(1.0, 3.2), Vector2(wlen, 1.7), weapon_col, 2.7, true)
		draw_line(Vector2(1.0, 2.3), Vector2(wlen - 2.0, 1.2), weapon_col.lightened(0.25), 0.9, true)
		# Magazine and stock.
		draw_line(Vector2(4.0, 3.8), Vector2(5.8, 6.2), weapon_col, 2.0)
		draw_line(Vector2(-2.5, 3.6), Vector2(1.5, 3.2), weapon_col, 3.2)
		draw_circle(Vector2(wlen - 4.0, 3.6), 2.1, Color("#c2a17f"))
		draw_circle(Vector2(6.5, 4.0), 2.0, body.lightened(0.08))

func _ellipse(center: Vector2, rx: float, ry: float, n: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(n):
		var a: float = float(i) * TAU / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

## A revive in progress: one ring over the man, filled clockwise from the top
## as the medic works. The ring is 22 px wide so it reads on a 720 phone.
func _draw_treat_ring(pos: Vector2, frac: float) -> void:
	var f: float = clampf(frac, 0.0, 1.0)
	var c: Vector2 = pos + Vector2(0.0, -34.0)
	draw_arc(c, 11.0, 0.0, TAU, 24, Color(0.04, 0.05, 0.055, 0.85), 4.2, true)
	draw_arc(c, 11.0, 0.0, TAU, 24, Color(0.72, 0.77, 0.71, 0.55), 1.4, true)
	if f > 0.0:
		draw_arc(c, 11.0, -PI * 0.5, -PI * 0.5 + TAU * f, 24, Color(0.86, 0.90, 0.84, 0.98), 3.0, true)

func _draw_health_bar(pos: Vector2, width: float, frac: float, height: float, override_col: Color = Color(0, 0, 0, 0)) -> void:
	var f: float = clampf(frac, 0.0, 1.0)
	var frame: Dictionary = CFArt.ui_runtime("bar_frame", "status_bars")
	var track: Dictionary = CFArt.ui_runtime("bar_track", "status_bars")
	var fill_key: String = "health_high" if f > 0.55 else ("health_mid" if f > 0.28 else "health_low")
	if override_col.a > 0.0:
		fill_key = "xp_fill" if override_col.g > 0.5 else "health_low"
	var fill: Dictionary = CFArt.ui_runtime(fill_key, "status_bars")
	if frame.is_empty() or track.is_empty() or fill.is_empty():
		draw_rect(Rect2(pos - Vector2(1, 1), Vector2(width + 2, height + 2)), Color(0.02, 0.03, 0.035, 0.88))
		draw_rect(Rect2(pos, Vector2(width, height)), Color(0.15, 0.17, 0.18, 0.9))
		var col: Color = override_col if override_col.a > 0.0 else (CFTheme.COL_GOOD if f > 0.55 else (CFTheme.COL_WARN if f > 0.28 else CFTheme.COL_BAD))
		draw_rect(Rect2(pos, Vector2(width * f, height)), col)
		return
	if height >= 4.0:
		draw_texture_rect_region(frame["texture"], Rect2(pos - Vector2(1.5, 1.5), Vector2(width + 3.0, height + 3.0)), frame["region"])
	draw_texture_rect_region(track["texture"], Rect2(pos, Vector2(width, height)), track["region"])
	if f > 0.0:
		var src: Rect2 = fill["region"]
		src.size.x = src.size.x * f
		draw_texture_rect_region(fill["texture"], Rect2(pos, Vector2(width * f, height)), src)

# ---------------------------------------------------------------------------
# Tank
# ---------------------------------------------------------------------------

func _draw_tank() -> void:
	for v in world.vehicles:
		if v.team != int(world.player_side) and not _reveal_all():
			if v.spot_timer(int(world.player_side)) <= 0.001:
				continue
		_draw_vehicle(v)

func _active_vehicle(v: CFVehicle) -> bool:
	if v.unit_id == CF.UNIT_WARHORSE:
		return int(world.units[CF.UNIT_WARHORSE].get("vehicle_id", v.id)) == v.id
	return true

func _draw_vehicle(v: CFVehicle) -> void:
	var selected: bool = _is_selected_unit(v.unit_id) and not _menu_mode() and _active_vehicle(v)
	if v.kind != "mbt":
		_draw_generic_vehicle(v, selected)
		return
	var hull_state: String = "wreck"
	var turret_state: String = "destroyed"
	if v.alive:
		if v.hp > v.max_hp * 0.6:
			hull_state = "intact"
			turret_state = "intact"
		else:
			hull_state = "scarred"
			turret_state = "damaged_open_hatch"
	var hull: Dictionary = CFArt.vehicle_frame("mbt_vanguard", "hull", hull_state, v.hull_facing)
	var turret: Dictionary = CFArt.vehicle_frame("mbt_vanguard", "turret", turret_state, v.turret_facing)
	if not hull.is_empty() and not turret.is_empty():
		if selected:
			if not _draw_ring("selected", v.pos, 1.05, 0.0, Color(1, 1, 1, 0.9)):
				draw_arc(v.pos, 43.0, 0.0, TAU, 34, Color(1.0, 0.7, 0.33, 0.75), 2.0, true)
				draw_arc(v.pos, 48.0 + sin(anim_t * 3.6) * 2.0, 0.0, TAU, 36, Color(1.0, 0.7, 0.33, 0.24), 1.3, true)
		# Hull: 352x352 cell, anchor (176,176), 16 rotations, states as rows.
		draw_set_transform(v.pos, v.hull_facing, Vector2(CFArt.ART_SCALE, CFArt.ART_SCALE))
		draw_texture_rect_region(hull["texture"], Rect2(-hull["anchor"], hull["cell"]), hull["region"])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Turret: 416x416 cell, anchor (208,208), mounted at the hull mount offset.
		var mount: Vector2 = CFArt.vehicle_mount_offset("mbt_vanguard", "turret", v.hull_facing) * CFArt.ART_SCALE
		var tpos: Vector2 = v.pos + mount
		var trot: float = v.turret_facing
		if not v.alive:
			trot += 0.45
			tpos += Vector2(3, 2)
		draw_set_transform(tpos, trot, Vector2(CFArt.ART_SCALE, CFArt.ART_SCALE))
		draw_texture_rect_region(turret["texture"], Rect2(-turret["anchor"], turret["cell"]), turret["region"])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if not v.alive:
			_draw_fx("wreck_smoke", int(anim_t * 8.0) % 8, v.pos + Vector2(0, -6), 0.0, 0.55, Color(1, 1, 1, 0.85))
			_draw_fx("fire_loop", int(anim_t * 10.0 + 2.0) % 8, v.pos + Vector2(-4, 4), 0.0, 0.5, Color(1, 1, 1, 0.9))
		if v.muzzle_timer > 0.0 and v.alive:
			var moff: Vector2 = CFArt.vehicle_muzzle_offset("mbt_vanguard", "turret", v.turret_facing) * CFArt.ART_SCALE
			var mpos: Vector2 = tpos + moff
			var frame: int = clampi(int((1.0 - v.muzzle_timer / 0.11) * 4.0), 0, 3)
			if not _draw_fx("muzzle_flash_large", frame, mpos, v.turret_facing + PI * 0.5, 0.42):
				draw_circle(mpos, 12.0, Color(1.0, 0.86, 0.45, 0.9))
		if v.hit_flash > 0.0:
			draw_circle(v.pos, 24.0, Color(1.0, 0.88, 0.76, clampf(v.hit_flash / 0.16, 0.0, 1.0) * 0.42))
		_draw_vehicle_overlay(v, selected, v.pos + Vector2(-30.0, -46.0), 60.0)
		return
	var col_hull: Color = Color("#7b8164") if v.alive else Color("#3e3a36")
	var col_track: Color = Color("#282a27") if v.alive else Color("#1e1c1b")
	# Ground shadow.
	draw_set_transform(v.pos + Vector2(4, 5), v.hull_facing, Vector2.ONE)
	draw_colored_polygon(_ellipse(Vector2(0, 0), 35.0, 22.0, 18), Color(0.04, 0.035, 0.03, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if selected:
		draw_arc(v.pos, 43.0, 0.0, TAU, 34, Color(1.0, 0.7, 0.33, 0.75), 2.0, true)
		draw_arc(v.pos, 48.0 + sin(anim_t * 3.6) * 2.0, 0.0, TAU, 36, Color(1.0, 0.7, 0.33, 0.24), 1.3, true)
	# Hull.
	draw_set_transform(v.pos, v.hull_facing, Vector2.ONE)
	# Tracks.
	for side in [-1.0, 1.0]:
		var ty: float = 15.6 * side
		draw_rect(Rect2(-33, ty - 5.6, 66, 11.2), col_track)
		draw_rect(Rect2(-33, ty - 5.6, 66, 11.2), Color(0.09, 0.09, 0.08, 0.9), false, 1.2)
		var tx: float = -29.0
		while tx < 31.0:
			draw_line(Vector2(tx, ty - 5.2), Vector2(tx + 1.8, ty + 5.2), Color(0.38, 0.38, 0.34, 0.55) if v.alive else Color(0.2, 0.2, 0.18, 0.5), 1.6)
			tx += 6.8
	# Hull body polygon with sloped glacis.
	var hull_pts: PackedVector2Array = PackedVector2Array([
		Vector2(-31, -14), Vector2(17, -14), Vector2(33, -8.5), Vector2(35, 0),
		Vector2(33, 8.5), Vector2(17, 14), Vector2(-31, 14), Vector2(-34, 8), Vector2(-34, -8)
	])
	draw_colored_polygon(hull_pts, col_hull)
	hull_pts.append(hull_pts[0])
	draw_polyline(hull_pts, Color(0.12, 0.13, 0.1, 0.9), 2.0, true)
	if v.alive:
		# Side skirts, engine deck and stowage.
		draw_line(Vector2(-30, -10.5), Vector2(14, -10.5), Color(0.85, 0.86, 0.76, 0.35), 1.2)
		draw_line(Vector2(-30, 10.5), Vector2(14, 10.5), Color(0.85, 0.86, 0.76, 0.35), 1.2)
		draw_rect(Rect2(-29, -7.5, 16, 15), col_hull.darkened(0.18))
		for i in range(4):
			draw_line(Vector2(-26.5 + i * 3.6, -6.2), Vector2(-26.5 + i * 3.6, 6.2), Color(0.12, 0.13, 0.1, 0.65), 1.3)
		draw_rect(Rect2(-11, -11.5, 14, 5), Color("#5b5f49"))
		draw_rect(Rect2(-11, 6.5, 14, 5), Color("#5b5f49"))
		# Original US marking: sky-blue shield stripe with white chevron.
		draw_colored_polygon(PackedVector2Array([Vector2(18, -7.5), Vector2(27, -4.2), Vector2(29, 0), Vector2(27, 4.2), Vector2(18, 7.5)]), Color(0.91, 0.9, 0.82, 0.9))
		CFTheme.draw_chevron(self, Vector2(23.5, 0.0), 7.5, 0.0, Color("#1f6a82"), 2.0)
		# Headlights.
		draw_circle(Vector2(31.2, -6.8), 2.0, Color("#f1dfae"))
		draw_circle(Vector2(31.2, 6.8), 2.0, Color("#f1dfae"))
		# Exhaust grille.
		draw_rect(Rect2(-33.5, -4, 2.5, 8), Color("#2b2d28"))
	else:
		# Burnt wreck details.
		draw_circle(Vector2(-8, 4), 13.0, Color(0.08, 0.07, 0.06, 0.55))
		draw_line(Vector2(-28, -9), Vector2(8, 6), Color(0.08, 0.07, 0.06, 0.7), 2.6)
		draw_line(Vector2(22, -9), Vector2(29, 2), Color(0.08, 0.07, 0.06, 0.7), 2.0)
	# Turret, separate rotation.
	var turret_ang: float = v.turret_facing
	if not v.alive:
		draw_set_transform(v.pos + Vector2(3, 2), turret_ang + 0.45, Vector2.ONE)
	else:
		draw_set_transform(v.pos, turret_ang, Vector2.ONE)
	# Turret body.
	var turret_col: Color = Color("#8b9172") if v.alive else Color("#34312e")
	draw_colored_polygon(PackedVector2Array([
		Vector2(-19, -9.5), Vector2(5, -12), Vector2(15, -8.5), Vector2(17, 0),
		Vector2(15, 8.5), Vector2(5, 12), Vector2(-19, 9.0), Vector2(-23, 0)
	]), turret_col)
	draw_polyline(PackedVector2Array([
		Vector2(-19, -9.5), Vector2(5, -12), Vector2(15, -8.5), Vector2(17, 0),
		Vector2(15, 8.5), Vector2(5, 12), Vector2(-19, 9.0), Vector2(-23, 0), Vector2(-19, -9.5)
	]), Color(0.11, 0.12, 0.1, 0.9), 1.8, true)
	# Main gun barrel.
	draw_line(Vector2(10, 0), Vector2(59, 0), Color("#4a4d40") if v.alive else Color("#262422"), 5.8, true)
	draw_line(Vector2(10, -0.8), Vector2(58, -0.8), Color(0.7, 0.72, 0.61, 0.45) if v.alive else Color(0.25, 0.24, 0.22, 0.5), 1.4, true)
	if v.alive:
		draw_rect(Rect2(55, -4.2, 6.5, 8.4), Color("#3c3f35"))
		draw_rect(Rect2(55, -4.2, 6.5, 8.4), Color(0.1, 0.1, 0.09, 0.8), false, 1.0)
		# Mantlet and hatches.
		draw_circle(Vector2(12, 0), 7.0, turret_col.darkened(0.12))
		draw_arc(Vector2(12, 0), 7.0, 0.0, TAU, 14, Color(0.12, 0.13, 0.1, 0.8), 1.4, true)
		draw_circle(Vector2(-3, -5.2), 4.6, col_hull.lightened(0.08))
		draw_arc(Vector2(-3, -5.2), 4.6, 0.0, TAU, 12, Color(0.12, 0.13, 0.1, 0.7), 1.2, true)
		draw_circle(Vector2(-9, 4.5), 3.6, col_hull.lightened(0.04))
		draw_arc(Vector2(-9, 4.5), 3.6, 0.0, TAU, 10, Color(0.12, 0.13, 0.1, 0.7), 1.0, true)
		# Commander's machine gun and antenna.
		draw_line(Vector2(-2, -8.5), Vector2(15, -9.5), Color("#262a2b"), 2.0, true)
		draw_line(Vector2(-17, -6), Vector2(-29, -15), Color(0.14, 0.14, 0.12, 0.8), 1.1, true)
		# Muzzle flash.
		if v.muzzle_timer > 0.0:
			var r: float = 25.0 * clampf(v.muzzle_timer / 0.11, 0.0, 1.0) + 8.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(62, 0), Vector2(62 + r * 0.5, -r * 0.28), Vector2(62 + r * 1.3, 0),
				Vector2(62 + r * 0.5, r * 0.28)
			]), Color(1.0, 0.86, 0.45, 0.95))
			draw_circle(Vector2(64, 0), r * 0.28, Color(1.0, 0.97, 0.82, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if v.hit_flash > 0.0:
		draw_circle(v.pos, 24.0, Color(1.0, 0.88, 0.76, clampf(v.hit_flash / 0.16, 0.0, 1.0) * 0.42))
	if not _menu_mode() and (v.hp < v.max_hp - 0.5 or selected):
		_draw_health_bar(v.pos + Vector2(-30.0, -42.0), 60.0, v.hp / v.max_hp, 4.0)
		CFTheme.text(self, CFTheme.F_COND_SEMI, v.pos + Vector2(-30.0, -57.0), "WARHORSE", 13, CFTheme.COL_US, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.75), 3)

func _draw_generic_vehicle(v: CFVehicle, selected: bool) -> void:
	var spec: Dictionary = CFVehicles.get_vehicle(v.kind)
	var vid: String = String(spec["sprite"])
	var state: String = v.state_name()
	var frame: Dictionary = CFArt.vehicle_frame(vid, "", state, v.hull_facing)
	if selected:
		if not _draw_ring("selected", v.pos, 1.0, 0.0, Color(1, 1, 1, 0.9)):
			draw_arc(v.pos, v.radius + 10.0, 0.0, TAU, 32, Color(1.0, 0.7, 0.33, 0.75), 2.0, true)
			draw_arc(v.pos, v.radius + 15.0 + sin(anim_t * 3.6) * 2.0, 0.0, TAU, 34, Color(1.0, 0.7, 0.33, 0.24), 1.3, true)
	if not frame.is_empty():
		draw_set_transform(v.pos, 0.0, Vector2(CFArt.ART_SCALE, CFArt.ART_SCALE))
		var tint: Color = Color(1, 1, 1, 0.96)
		if v.team == CF.Team.INS and not _menu_mode():
			tint = Color(1.0, 0.94, 0.88, 0.96)
		draw_texture_rect_region(frame["texture"], Rect2(-frame["anchor"], frame["cell"]), frame["region"], tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# Vector fallback if the sheet is missing.
		draw_set_transform(v.pos, v.hull_facing, Vector2.ONE)
		draw_rect(Rect2(-v.radius * 0.7, -v.radius * 0.5, v.radius * 1.4, v.radius), Color("#6f7357") if v.alive else Color("#37332f"))
		draw_line(Vector2(0, 0), Vector2.from_angle(v.turret_facing - v.hull_facing) * (v.radius + 10.0), Color("#30332c"), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if v.alive and v.muzzle_timer > 0.0:
		var mdir: Vector2 = Vector2.from_angle(v.turret_facing)
		var mpos: Vector2 = v.pos + mdir * (v.radius + 7.0)
		if not _draw_fx("muzzle_flash_large", clampi(int((1.0 - v.muzzle_timer / 0.11) * 4.0), 0, 3), mpos, v.turret_facing + PI * 0.5, 0.26):
			draw_circle(mpos, 8.0, Color(1.0, 0.86, 0.45, 0.9))
	if not v.alive:
		_draw_fx("wreck_smoke", int(anim_t * 8.0 + float(v.id)) % 8, v.pos + Vector2(0, -5), 0.0, 0.42, Color(1, 1, 1, 0.8))
		_draw_fx("fire_loop", int(anim_t * 10.0 + float(v.id) * 2.0) % 8, v.pos + Vector2(-3, 3), 0.0, 0.34, Color(1, 1, 1, 0.85))
	elif v.burning:
		_draw_fx("fire_loop", int(anim_t * 10.0 + float(v.id)) % 8, v.pos + Vector2(0, -2), 0.0, 0.42, Color(1, 1, 1, 0.95))
		_draw_fx("wreck_smoke", int(anim_t * 8.0) % 8, v.pos + Vector2(0, -9), 0.0, 0.34, Color(1, 1, 1, 0.7))
	if v.hit_flash > 0.0:
		draw_circle(v.pos, v.radius + 2.0, Color(1.0, 0.88, 0.76, clampf(v.hit_flash / 0.16, 0.0, 1.0) * 0.42))
	_draw_vehicle_overlay(v, selected, v.pos + Vector2(-30.0, -(v.radius + 22.0)), 60.0)

func _draw_vehicle_overlay(v: CFVehicle, selected: bool, bar_pos: Vector2, bar_w: float) -> void:
	if _menu_mode():
		return
	var markers: Array[String] = v.status_markers()
	var show: bool = selected or v.hp < v.max_hp - 0.5 or not markers.is_empty() or v.module_flash_timer > 0.0 or v.team == int(world.player_side)
	if not show:
		return
	var spec: Dictionary = CFVehicles.get_vehicle(v.kind)
	var col: Color = CFTheme.COL_US if v.team == CF.Team.US else CFTheme.COL_INS
	if v.alive or selected:
		_draw_health_bar(bar_pos, bar_w, clampf(v.hp / maxf(1.0, v.max_hp), 0.0, 1.0), 5.0)
	var title: String = String(spec["short"])
	if v.alive:
		if selected:
			title += "  G%s %d%%  %d km/h" % [v.gear_label(), int(round(v.rpm * 100.0)), int(round(absf(v.speed) * 0.18))]
	else:
		title += "  WRECK"
	CFTheme.text(self, CFTheme.F_COND_SEMI, bar_pos + Vector2(0.0, -3.0), title, 12, col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.85), 3)
	var ly: float = bar_pos.y - 16.0
	if v.alive and not markers.is_empty():
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(bar_pos.x, ly), " · ".join(markers), 12, Color(1.0, 0.72, 0.36), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.9), 3)
		ly -= 13.0
	if v.alive and (selected or v.module_flash_timer > 0.0):
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(bar_pos.x, ly), v.module_status_text(), 10, Color(0.93, 0.9, 0.82), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.9), 3)
		ly -= 12.0
	if v.alive and selected:
		CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(bar_pos.x, ly), v.ammo_label(), 11, Color(1.0, 0.9, 0.66), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true, Color(0, 0, 0, 0.9), 3)

# ---------------------------------------------------------------------------
# Projectiles
# ---------------------------------------------------------------------------

func _draw_projectiles() -> void:
	for p in world.projectiles:
		if not p.alive:
			continue
		var dir: Vector2 = p.dir
		match p.kind:
			"bullet", "coax":
				var ang: float = dir.angle()
				var frame: int = int(anim_t * 60.0 + float(p.id)) % 4
				var sc: float = 0.5 if p.kind == "bullet" else 0.62
				var tint: Color = Color(1.0, 0.95, 0.8, 0.95) if p.team == CF.Team.US else Color(1.0, 0.78, 0.6, 0.95)
				if not _draw_fx("tracers", frame, p.pos, ang, sc, tint):
					var tail: float = minf(28.0, p.total_range - p.remaining + 8.0)
					var col: Color = Color(1.0, 0.92, 0.62, 0.9) if p.team == CF.Team.US else Color(1.0, 0.62, 0.38, 0.9)
					if p.kind == "coax":
						col = Color(1.0, 0.78, 0.48, 0.92)
					draw_line(p.pos - dir * tail, p.pos, Color(col.r, col.g, col.b, 0.24), 3.4, true)
					draw_line(p.pos - dir * tail * 0.7, p.pos, col, 1.6, true)
					draw_circle(p.pos, 1.7, Color(1.0, 0.97, 0.85, 0.95))
			"rocket":
				var ang2: float = dir.angle()
				var frame2: int = int(anim_t * 24.0 + float(p.id)) % 4
				if not _draw_fx("rocket_trail", frame2, p.pos - dir * 10.0, ang2, 0.5, Color(1, 1, 1, 0.9)):
					draw_line(p.pos - dir * 18.0, p.pos - dir * 9.0, Color(0.75, 0.7, 0.6, 0.35), 5.0, true)
				draw_line(p.pos - dir * 8.0, p.pos + dir * 3.0, Color("#6d6a54"), 3.8, true)
				draw_colored_polygon(PackedVector2Array([p.pos + dir * 2.0 + Vector2(-dir.y, dir.x) * 2.8, p.pos + dir * 9.5, p.pos + dir * 2.0 - Vector2(-dir.y, dir.x) * 2.8]), Color("#8b4a35"))
				draw_colored_polygon(PackedVector2Array([p.pos - dir * 8.0 + Vector2(-dir.y, dir.x) * 2.2, p.pos - dir * 16.0, p.pos - dir * 8.0 - Vector2(-dir.y, dir.x) * 2.2]), Color(1.0, 0.66, 0.28, 0.9))
			"atgm":
				var ang4: float = dir.angle()
				var perp4: Vector2 = Vector2(-dir.y, dir.x)
				draw_line(p.pos - dir * 44.0, p.pos - dir * 10.0, Color(0.86, 0.84, 0.78, 0.34), 6.0, true)
				draw_line(p.pos - dir * 24.0, p.pos - dir * 8.0, Color(0.95, 0.93, 0.86, 0.42), 3.0, true)
				draw_line(p.pos - dir * 20.0, p.pos, Color(1.0, 0.66, 0.28, 0.8), 2.4, true)
				draw_colored_polygon(PackedVector2Array([p.pos - dir * 7.0 + perp4 * 2.6, p.pos + dir * 6.0, p.pos - dir * 7.0 - perp4 * 2.6, p.pos - dir * 10.0]), Color("#56623d"))
				draw_colored_polygon(PackedVector2Array([p.pos + dir * 7.0 + perp4 * 2.2, p.pos + dir * 14.0, p.pos + dir * 7.0 - perp4 * 2.2]), Color("#b08c52"))
				draw_circle(p.pos - dir * 9.0, 3.0, Color(1.0, 0.82, 0.45, 0.95))
			"grenade", "molotov":
				draw_circle(p.pos, 3.2 if p.kind == "grenade" else 4.0, Color("#454f3a") if p.kind == "grenade" else Color("#6f8345"))
				draw_arc(p.pos, 3.2 if p.kind == "grenade" else 4.0, 0.0, TAU, 8, Color(0.1, 0.1, 0.08, 0.8), 1.0, true)
				if p.kind == "molotov":
					draw_circle(p.pos - p.dir * 6.0, 2.4, Color(1.0, 0.72, 0.3, 0.95))
					draw_line(p.pos - p.dir * 12.0, p.pos - p.dir * 5.0, Color(1.0, 0.55, 0.2, 0.35), 2.5, true)
			"smoke_grenade":
				draw_circle(p.pos - p.dir * 6.0, 4.6, Color(0.72, 0.75, 0.7, 0.25))
				draw_line(p.pos - p.dir * 16.0, p.pos - p.dir * 4.0, Color(0.84, 0.85, 0.8, 0.55), 5.0, true)
				draw_circle(p.pos, 4.0, Color("#5c6b52"))
				draw_arc(p.pos, 4.0, 0.0, TAU, 10, Color(0.16, 0.19, 0.14, 0.9), 1.2, true)
				draw_line(p.pos + Vector2(-2, -2), p.pos + Vector2(2, 2), Color("#d9d4be"), 1.6)
				draw_line(p.pos + Vector2(-2, 2), p.pos + Vector2(2, -2), Color("#58b0b8"), 1.6)
			"shell":
				var ang3: float = dir.angle()
				if not _draw_fx("tracers", int(anim_t * 60.0) % 4, p.pos, ang3, 1.0, Color(1.0, 0.9, 0.65, 0.95)):
					draw_line(p.pos - dir * 34.0, p.pos, Color(1.0, 0.82, 0.42, 0.22), 6.5, true)
					draw_line(p.pos - dir * 26.0, p.pos, Color(1.0, 0.94, 0.72, 0.95), 2.6, true)
				draw_circle(p.pos + dir * 1.5, 2.4, Color(1.0, 0.98, 0.88, 0.95))

# ---------------------------------------------------------------------------
# Effects
# ---------------------------------------------------------------------------

func _draw_effects() -> void:
	# Thick fire smoke sits above the scene and blocks sight through its volume.
	_draw_fire_smoke()
	_draw_smoke_clouds()
	# Smoke and dust first (soft), then bright effects.
	for e in world.effects:
		var t: String = String(e["type"])
		if t == "smoke" or t == "dust" or t == "exhaust" or t == "step_dust" or t == "backblast":
			_draw_soft_effect(e)
	for e in world.effects:
		var t2: String = String(e["type"])
		if t2 == "explosion":
			_draw_explosion(e)
		elif t2 == "muzzle":
			# Coax flashes (radius <= 8.5) are drawn here; soldier and main-gun flashes
			# are drawn at the manifest muzzle offsets from muzzle_timer.
			if float(e["radius"]) <= 8.5:
				_draw_muzzle_effect(e)
		elif t2 == "debris":
			_draw_debris(e)
		elif t2 == "spark" or t2 == "impact" or t2 == "hit":
			_draw_spark(e)
		elif t2 == "ember":
			var lf: float = clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
			draw_circle(e["pos"], float(e["radius"]), Color(1.0, 0.55, 0.2, lf * 0.9))
			draw_circle(e["pos"], float(e["radius"]) * 0.45, Color(1.0, 0.9, 0.6, lf * 0.85))
		elif t2 == "fire":
			var lf2: float = clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
			var fr: float = float(e["radius"]) * (0.7 + (1.0 - lf2) * 0.7)
			if not _draw_fx("fire_loop", int(anim_t * 12.0 + float(e.get("seed", 0))) % 8, e["pos"], 0.0, clampf(fr / 18.0, 0.25, 0.9), Color(1, 1, 1, lf2)):
				draw_circle(e["pos"], fr, Color(1.0, 0.5, 0.16, lf2 * 0.85))
				draw_circle(e["pos"] + Vector2(0, -fr * 0.2), fr * 0.5, Color(1.0, 0.88, 0.5, lf2 * 0.9))

func _draw_soft_effect(e: Dictionary) -> void:
	var t: String = String(e["type"])
	var lf: float = clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
	var age_f: float = 1.0 - lf
	var pos: Vector2 = e["pos"]
	var seed_i: int = int(e.get("seed", 0))
	var rad: float = float(e["radius"])
	match t:
		"smoke":
			var fx_id: String = "smoke_column" if rad >= 20.0 else "smoke_puff"
			var nframes: int = 6 if fx_id == "smoke_column" else 8
			var sc: float = clampf(rad / 22.0, 0.45, 1.6) * CFArt.ART_SCALE
			var tint: Color = Color(1, 1, 1, clampf(lf * 1.4, 0.0, 0.85))
			if _draw_fx(fx_id, clampi(int(age_f * float(nframes)), 0, nframes - 1), pos, 0.0, sc, tint):
				return
			var r: float = rad * (0.9 + age_f * 1.2)
			var alpha: float = lf * 0.42
			for i in range(3):
				var off: Vector2 = Vector2(cos(float(seed_i) * 0.7 + float(i) * 2.1), sin(float(seed_i) * 0.5 + float(i) * 1.7)) * r * 0.33
				draw_circle(pos + off, r * (0.72 + 0.12 * float(i)), Color(0.16, 0.15, 0.14, alpha * (1.0 - 0.18 * float(i))))
			draw_circle(pos + Vector2(-r * 0.2, -r * 0.2), r * 0.42, Color(0.36, 0.33, 0.29, alpha * 0.6))
		"dust":
			var sc2: float = clampf(rad / 20.0, 0.5, 1.8) * CFArt.ART_SCALE
			var tint2: Color = Color(1, 1, 1, clampf(lf * 1.6, 0.0, 0.85))
			if _draw_fx("dust_cloud", clampi(int(age_f * 6.0), 0, 5), pos, 0.0, sc2, tint2):
				return
			var r2: float = rad * (0.8 + age_f * 1.15)
			var alpha2: float = minf(1.0, lf * 1.6) * 0.38
			for i in range(3):
				var off2: Vector2 = Vector2(cos(float(seed_i) * 0.9 + float(i) * 2.4), sin(float(seed_i) * 0.8 + float(i) * 1.9)) * r2 * 0.34
				draw_circle(pos + off2, r2 * (0.7 + 0.15 * float(i)), Color(0.74, 0.63, 0.45, alpha2 * (1.0 - 0.2 * float(i))))
		"exhaust":
			if _draw_fx("smoke_puff", clampi(int(age_f * 8.0), 0, 7), pos, 0.0, 0.32, Color(1, 1, 1, lf * 0.6)):
				return
			draw_circle(pos, rad * (0.7 + age_f * 1.4), Color(0.25, 0.24, 0.22, lf * 0.26))
		"backblast":
			var vel: Vector2 = e.get("vel", Vector2.ZERO)
			var ang: float = vel.angle() if vel.length() > 0.1 else 0.0
			if _draw_fx("rpg_backblast", clampi(int(age_f * 5.0), 0, 4), pos, ang, 0.5, Color(1, 1, 1, clampf(lf * 1.5, 0.0, 0.9))):
				return
			draw_circle(pos, rad * (0.8 + age_f * 1.4), Color(0.72, 0.69, 0.62, lf * 0.3))
		"step_dust":
			if _draw_fx("dust_cloud", clampi(int(age_f * 6.0), 0, 5), pos, 0.0, 0.22, Color(1, 1, 1, lf * 0.55)):
				return
			draw_circle(pos, rad * (1.0 + age_f * 1.1), Color(0.72, 0.62, 0.46, lf * 0.3))

func _draw_explosion(e: Dictionary) -> void:
	var lf: float = clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
	var age: float = 1.0 - lf
	var pos: Vector2 = e["pos"]
	var rad: float = float(e["radius"])
	var fx_id: String = "explosion_large" if rad >= 42.0 else "explosion_small"
	var nframes: int = 8 if fx_id == "explosion_large" else 6
	var sc: float = clampf(rad / (70.0 if fx_id == "explosion_large" else 34.0), 0.6, 1.8) * CFArt.ART_SCALE
	if _draw_fx(fx_id, clampi(int(age * float(nframes)), 0, nframes - 1), pos, 0.0, sc, Color(1, 1, 1, clampf(lf * 1.8, 0.0, 1.0))):
		return
	# Shock ring.
	var ring_r: float = rad * (0.35 + age * 0.9)
	draw_arc(pos, ring_r, 0.0, TAU, 26, Color(1.0, 0.85, 0.6, lf * 0.45), 2.2 + (1.0 - lf) * 2.5, true)
	var r1: float = rad * (0.9 - 0.35 * age) * (0.55 + 0.45 * lf)
	draw_circle(pos, r1, Color(1.0, 0.45, 0.12, lf * 0.5))
	var r2: float = r1 * 0.68
	draw_circle(pos, r2, Color(1.0, 0.68, 0.24, lf * 0.85))
	var r3: float = r1 * 0.4
	draw_circle(pos + Vector2(-r3 * 0.15, -r3 * 0.15), r3, Color(1.0, 0.94, 0.76, minf(1.0, lf * 1.7)))
	# Radial flash spikes at start.
	if age < 0.45:
		for i in range(8):
			var a: float = float(i) * TAU / 8.0 + 0.3
			var d: Vector2 = Vector2.from_angle(a)
			draw_line(pos + d * r1 * 0.5, pos + d * (r1 + rad * 0.35 * lf), Color(1.0, 0.75, 0.35, lf * 0.7), 3.0, true)

func _draw_muzzle_effect(e: Dictionary) -> void:
	var lf: float = clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
	var pos: Vector2 = e["pos"]
	var ang: float = float(e.get("angle", 0.0))
	var rad: float = float(e["radius"])
	var fx_id: String = "muzzle_flash_rifle"
	var sc: float = CFArt.ART_SCALE
	if rad >= 16.0:
		fx_id = "muzzle_flash_large"
		sc = 0.42
	elif rad >= 9.0:
		fx_id = "muzzle_flash_mg"
	var frame: int = clampi(int((1.0 - lf) * 4.0), 0, 3)
	if _draw_fx(fx_id, frame, pos, ang + PI * 0.5, sc, Color(1, 1, 1, clampf(lf * 1.5, 0.0, 1.0))):
		return
	var dir: Vector2 = Vector2.from_angle(ang)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([pos, pos + dir * rad * 1.2 * lf + perp * rad * 0.45, pos + dir * rad * 0.7, pos + dir * rad * 1.2 * lf - perp * rad * 0.45]), Color(1.0, 0.84, 0.42, lf * 0.9))
	draw_circle(pos + dir * rad * 0.3, rad * 0.3 * lf + 1.0, Color(1.0, 0.98, 0.88, lf * 0.9))

func _draw_debris(e: Dictionary) -> void:
	var lf: float = clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
	var pos: Vector2 = e["pos"]
	var s: float = float(e["radius"])
	var seed_i: int = int(e.get("seed", 0))
	var frame: int = clampi(int((1.0 - lf) * 8.0), 0, 7)
	if _draw_fx("debris_particles", frame, pos, float(seed_i) * 0.7, clampf(s / 8.0, 0.3, 0.7), Color(1, 1, 1, minf(1.0, lf * 2.0))):
		return
	var col: Color = Color("#b5a187") if seed_i % 2 == 0 else Color("#776657")
	draw_set_transform(pos, float(seed_i) * 0.7 + (1.0 - lf) * 3.0, Vector2.ONE)
	draw_rect(Rect2(-s, -s * 0.55, s * 2.0, s * 1.1), Color(col.r, col.g, col.b, minf(1.0, lf * 2.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_spark(e: Dictionary) -> void:
	var lf: float = clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
	var pos: Vector2 = e["pos"]
	var vel: Vector2 = e["vel"]
	var t: String = String(e["type"])
	var age: float = 1.0 - lf
	var fx_id: String = "blood_hit" if t == "hit" else "impact_sparks"
	var sc: float = 0.5 if t != "spark" else 0.45
	if _draw_fx(fx_id, clampi(int(age * 6.0), 0, 5), pos, 0.0, sc, Color(1, 1, 1, clampf(lf * 1.6, 0.0, 1.0))):
		return
	var col: Color = Color(1.0, 0.62, 0.25, lf) if t != "hit" else Color(0.9, 0.24, 0.18, lf)
	var tail: Vector2 = vel.normalized() * (9.0 + 8.0 * lf)
	draw_line(pos - tail, pos, col, 2.4, true)
	draw_circle(pos, 2.2 * lf + 0.8, Color(1.0, 0.9, 0.7, lf))

# ---------------------------------------------------------------------------
# Aim lines, markers, ghost
# ---------------------------------------------------------------------------

func _draw_aim_lines() -> void:
	for v in world.vehicles:
		if not v.alive or v.team != int(world.player_side):
			continue
		var selected: bool = _is_selected_unit(v.unit_id)
		if v.manual_fire_active:
			var tgt: Vector2 = v.manual_fire_target
			_draw_dashed_line(v.pos, tgt, Color(1.0, 0.46, 0.34, 0.55), 1.6, 10.0, 7.0)
			var pulse: float = 1.0 + sin(anim_t * 6.0) * 0.12
			CFTheme.draw_crosshair(self, tgt, 14.0 * pulse, Color(1.0, 0.46, 0.34, 0.9), 2.0)
			CFTheme.text(self, CFTheme.F_COND_SEMI, tgt + Vector2(-34, -34), "CANNON TARGET", 13, Color(1.0, 0.62, 0.48, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 68.0, true, Color(0, 0, 0, 0.8), 3)
		elif selected and v.has_aim_target and v.auto_target_id != -1:
			_draw_dashed_line(v.pos, v.aim_point, Color(1.0, 0.72, 0.36, 0.26), 1.3, 8.0, 7.0)
			CFTheme.draw_crosshair(self, v.aim_point, 9.0, Color(1.0, 0.72, 0.36, 0.42), 1.4)

func _draw_markers() -> void:
	var pteam: int = int(world.player_side)
	var group_raw: Variant = overlay.get("group_units", [])
	var group_uids: Array = group_raw if group_raw is Array else []
	for unit in world.units:
		if int(unit["team"]) != pteam:
			continue
		if String(unit["kind"]) == "tank" and not _active_vehicle_unit(int(unit["id"])):
			continue
		var uid: int = int(unit["id"])
		if not world.unit_is_alive(uid):
			continue
		if bool(overlay.get("drag_active", false)) and int(overlay.get("drag_unit", -1)) == uid:
			continue
		var selected: bool = _is_selected_unit(uid)
		var pos: Vector2 = world.unit_marker_pos(uid)
		if group_uids.has(uid):
			draw_arc(pos, 20.5, 0.0, TAU, 26, Color(0.52, 0.90, 0.56, 0.92), 2.6, true)
			draw_arc(pos, 23.0, 0.0, TAU, 26, Color(0.52, 0.90, 0.56, 0.28), 1.4, true)
		_draw_unit_marker(uid, pos, selected, unit, 0.0)

func _active_vehicle_unit(uid: int) -> bool:
	if uid < 0 or uid >= world.units.size():
		return false
	if not world.units[uid].has("vehicle_id"):
		return true
	if String(world.units[uid]["kind"]) != "tank":
		return true
	for v in world.vehicles:
		if v.unit_id == uid:
			return true
	return uid == CF.UNIT_WARHORSE and world.vehicles.size() > 0

func _draw_unit_marker(uid: int, pos: Vector2, selected: bool, unit: Dictionary, alpha: float) -> void:
	var r: float = 19.0 if selected else 14.0
	var accent: Color = CFTheme.COL_US if int(unit.get("team", CF.Team.US)) == CF.Team.US else CFTheme.COL_INS
	if selected and alpha >= 0.99:
		var pulse: float = 1.0 + sin(anim_t * 4.2) * 0.07
		if not _draw_ring("squad_selected", pos, 0.62 * pulse, 0.0, Color(1, 1, 1, 0.9)):
			draw_arc(pos, (r + 8.0) * pulse, 0.0, TAU, 30, Color(1.0, 0.72, 0.35, 0.52), 1.8, true)
			draw_arc(pos, r + 3.0, 0.0, TAU, 28, Color(1.0, 0.72, 0.35, 0.9), 2.4, true)
	# Facing arrow from the marker.
	var unit_dict: Dictionary = unit
	var fang: float = float(unit_dict["order_facing"])
	var dir: Vector2 = Vector2.from_angle(fang)
	var arrow_len: float = (35.0 if selected else 24.0)
	var a0: Vector2 = pos + dir * (r + 5.0)
	var a1: Vector2 = pos + dir * (r + 5.0 + arrow_len)
	draw_line(a0, a1, Color(1.0, 0.84, 0.55, 0.9 * alpha), 2.6 if selected else 2.0, true)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([a1 + dir * 7.0, a1 + perp * 5.0, a1 - perp * 5.0]), Color(1.0, 0.84, 0.55, 0.95 * alpha))
	# Marker body.
	draw_circle(pos + Vector2(1.5, 2.5), r, Color(0.02, 0.03, 0.04, 0.35 * alpha))
	draw_circle(pos, r, Color(0.055, 0.09, 0.115, 0.96 * alpha))
	draw_arc(pos, r, 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, alpha), 2.6, true)
	draw_circle(pos, r - 4.4, Color(accent.r, accent.g, accent.b, 0.24 * alpha))
	if unit_dict["kind"] == "infantry":
		for i in range(3):
			CFTheme.draw_chevron(self, pos + Vector2(0, -4.5 + float(i) * 4.4), 7.5, -PI * 0.5, Color(0.96, 0.95, 0.88, alpha), 2.1)
	elif String(unit_dict["kind"]) == "mortar":
		draw_line(pos + Vector2(-5, 5), pos + Vector2(5, -6), Color(0.96, 0.95, 0.88, alpha), 2.6, true)
		draw_arc(pos + Vector2(-2, 2), 5.5, 0.2, 2.6, 8, Color(0.96, 0.95, 0.88, alpha), 1.8, true)
	else:
		# Armour marker: small diamond with a barrel.
		CFTheme.draw_diamond(self, pos, 7.6, Color(accent.r, accent.g, accent.b, 0.35 * alpha), Color(0.96, 0.95, 0.88, alpha), 2.0)
		draw_line(pos + Vector2(-3, 0), pos + Vector2(6, 0), Color(0.96, 0.95, 0.88, alpha), 2.2, true)
	# Tiny unit tag when selected.
	if selected and alpha >= 0.99:
		CFTheme.text(self, CFTheme.F_COND_SEMI, pos + Vector2(-36.0, -r - 21.0), String(unit_dict["short"]), 14, CFTheme.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, 72.0, true, Color(0, 0, 0, 0.8), 3)

func _draw_enemy_hidden_markers() -> void:
	var pteam: int = int(world.player_side)
	var eteam: int = 1 - pteam
	var enemy_uids: Array = []
	if int(world.battle_size) >= CF.SIZE_GRAND and world.has_method("team_squad_ids"):
		enemy_uids = world.team_squad_ids(eteam)
	elif pteam == CF.Team.US:
		enemy_uids = [CF.UNIT_RED_CELL, CF.UNIT_HORNET, CF.UNIT_MORTAR_INS]
	else:
		enemy_uids = [CF.UNIT_ALPHA, CF.UNIT_WARHORSE, CF.UNIT_MORTAR]
	var suffix: String = "us" if pteam == CF.Team.US else "ins"
	for uid in enemy_uids:
		if uid < 0 or uid >= world.units.size():
			continue
		if int(world.units[uid]["team"]) == pteam:
			continue
		var unit: Dictionary = world.units[uid]
		if world.unit_is_spotted_by(pteam, uid):
			var p: Vector2 = world.unit_centroid(uid) + Vector2(0, -30.0)
			CFTheme.draw_diamond(self, p, 8.0, Color(0.91, 0.38, 0.30, 0.86), Color(1.0, 0.9, 0.82, 0.9), 1.5)
			CFTheme.text(self, CFTheme.F_COND_SEMI, p + Vector2(-52, -20), String(unit["short"]), 13, Color(1.0, 0.68, 0.58, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 104.0, true, Color(0, 0, 0, 0.8), 3)
		else:
			var lost_key: String = "lost_" + suffix
			var lost: float = float(unit.get(lost_key, 99.0))
			if bool(unit.get("ever_" + suffix, false)) and lost < 3.2 and world.unit_is_alive(uid):
				var a: float = clampf(1.0 - lost / 3.2, 0.0, 1.0) * 0.75
				var lp: Vector2 = unit.get("last_" + suffix, world.unit_centroid(uid))
				_draw_dashed_ring(lp, 15.0, Color(1.0, 0.55, 0.42, a), 1.8)
				CFTheme.text(self, CFTheme.F_COND_BOLD, lp + Vector2(-10, -9), "?", 18, Color(1.0, 0.55, 0.42, a), HORIZONTAL_ALIGNMENT_CENTER, 20.0, false)
				CFTheme.text(self, CFTheme.F_COND_SEMI, lp + Vector2(-46, 18), "LAST SEEN", 11, Color(1.0, 0.6, 0.48, a * 0.85), HORIZONTAL_ALIGNMENT_CENTER, 92.0, true, Color(0, 0, 0, 0.7), 2)

func _draw_order_ghost() -> void:
	var uid: int = int(overlay.get("drag_unit", -1))
	if uid < 0:
		return
	var target: Vector2 = overlay.get("drag_target", Vector2.ZERO)
	var facing: float = float(overlay.get("drag_facing", 0.0))
	var frontage: float = float(overlay.get("drag_frontage", 1.0))
	var unit: Dictionary = world.units[uid]
	var dir: Vector2 = Vector2.from_angle(facing)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	# Route line from the unit to the target.
	_draw_dashed_line(world.unit_center_pos(uid), target, Color(1.0, 0.82, 0.5, 0.26), 1.6, 10.0, 8.0)
	# Formation preview.
	if unit["kind"] == "infantry":
		var living: Array = []
		for mid in unit["member_ids"]:
			if world.soldiers[mid].alive:
				living.append(mid)
		var n: int = living.size()
		var spacing: float = 27.0 * frontage
		if n > 1:
			var a: Vector2 = target + perp * (-float(n - 1) * 0.5 * spacing)
			var b: Vector2 = target + perp * (float(n - 1) * 0.5 * spacing)
			draw_line(a, b, Color(1.0, 0.8, 0.47, 0.55), 2.0, true)
		for i in range(n):
			var slot: Vector2 = target + perp * ((float(i) - float(n - 1) * 0.5) * spacing)
			draw_circle(slot, 5.6, Color(0.05, 0.07, 0.09, 0.78))
			draw_arc(slot, 5.6, 0.0, TAU, 14, Color(1.0, 0.8, 0.47, 0.92), 1.8, true)
			draw_circle(slot, 2.0, Color(1.0, 0.88, 0.62, 0.9))
	else:
		# Tank: final hull heading ticks.
		var c: Vector2 = target
		draw_set_transform(c, facing, Vector2.ONE)
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 26, Color(1.0, 0.8, 0.47, 0.55), 1.6, true)
		draw_line(Vector2(0, -22), Vector2(0, 22), Color(1.0, 0.8, 0.47, 0.45), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Ghost marker with the real waypoint ring.
	if not _draw_ring("waypoint", target, 0.5, 0.0, Color(1, 1, 1, 0.9)):
		draw_circle(target + Vector2(2, 2), 19.0, Color(0.02, 0.03, 0.04, 0.35))
		draw_circle(target, 18.0, Color(0.11, 0.09, 0.055, 0.9))
		draw_arc(target, 18.0, 0.0, TAU, 28, CFTheme.COL_AMBER, 2.4, true)
	if unit["kind"] == "infantry":
		for i in range(3):
			CFTheme.draw_chevron(self, target + Vector2(0, -4.5 + float(i) * 4.4), 7.5, -PI * 0.5, CFTheme.COL_AMBER, 2.1)
	else:
		CFTheme.draw_diamond(self, target, 7.6, Color(1.0, 0.7, 0.33, 0.28), CFTheme.COL_AMBER, 2.0)
	# Facing arrow with rotate handle.
	var tip: Vector2 = target + dir * 74.0
	draw_line(target + dir * 21.0, tip, Color(1.0, 0.84, 0.5, 0.95), 3.4, true)
	draw_colored_polygon(PackedVector2Array([tip + dir * 11.0, tip + perp * 8.0, tip - perp * 8.0]), CFTheme.COL_AMBER)
	var handle: Vector2 = target + dir * 74.0
	draw_circle(handle, 14.0, Color(0.08, 0.07, 0.055, 0.95))
	draw_arc(handle, 14.0, 0.0, TAU, 22, CFTheme.COL_AMBER, 2.2, true)
	# Rotate glyph.
	draw_arc(handle, 6.5, -2.4, 1.8, 12, CFTheme.COL_AMBER, 1.8, true)
	draw_colored_polygon(PackedVector2Array([handle + Vector2(3.8, -6.2), handle + Vector2(8.8, -2.6), handle + Vector2(3.2, -1.4)]), CFTheme.COL_AMBER)
	# Extra caption for facing / frontage.
	var fdeg: int = int(round(rad_to_deg(facing)))
	if fdeg < 0:
		fdeg += 360
	var cap: String = "FACING %03d°" % fdeg
	if unit["kind"] == "infantry":
		cap += "   ·   FRONT %d%%" % int(round(frontage * 100.0))
	CFTheme.text(self, CFTheme.F_COND_SEMI, target + Vector2(-90, 92), cap, 14, Color(1.0, 0.86, 0.6, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 180.0, true, Color(0, 0, 0, 0.82), 3)

func _draw_dashed_line(a: Vector2, b: Vector2, col: Color, width: float, dash: float, gap: float) -> void:
	var total: float = a.distance_to(b)
	if total < 1.0:
		return
	var dir: Vector2 = (b - a) / total
	var d: float = 0.0
	while d < total:
		var e: float = minf(total, d + dash)
		draw_line(a + dir * d, a + dir * e, col, width, true)
		d += dash + gap

func _draw_dashed_ring(center: Vector2, r: float, col: Color, width: float) -> void:
	var segs: int = 12
	for i in range(segs):
		if i % 2 == 0:
			var a0: float = float(i) * TAU / float(segs)
			draw_arc(center, r, a0, a0 + TAU / float(segs), 5, col, width, true)
# ---------------------------------------------------------------------------
# Phase 3B: support visuals (mortar team, smoke, warnings, drone, aircraft)
# ---------------------------------------------------------------------------

func _draw_gen_sheet(key: String, pos: Vector2, rot: float, sc: float, tint: Color = Color.WHITE) -> bool:
	var f: Dictionary = CFArt.generated_frame("phase3b_support", key)
	if f.is_empty():
		return false
	var cell: Vector2 = f["cell"]
	draw_set_transform(pos, rot, Vector2(sc, sc))
	draw_texture_rect_region(f["texture"], Rect2(-cell * 0.5, cell), f["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _draw_mortar_tubes() -> void:
	for uid in [CF.UNIT_MORTAR, CF.UNIT_MORTAR_INS]:
		if uid >= world.units.size() or world.mortar_crew_count(uid) <= 0:
			continue
		var unit: Dictionary = world.units[uid]
		var team: int = int(unit["team"])
		var c: Vector2 = world.unit_effective_centroid(uid)
		var facing: float = 0.0 if team == CF.Team.US else PI
		var tube_pos: Vector2 = c + Vector2(19.0, 2.0) * (1.0 if team == CF.Team.US else -1.0)
		var selected: bool = _is_selected_unit(uid)
		var accent: Color = CFTheme.COL_US if team == CF.Team.US else CFTheme.COL_INS
		if selected:
			draw_arc(tube_pos, 27.0 + sin(anim_t * 4.0) * 1.5, 0.0, TAU, 28, Color(1.0, 0.74, 0.38, 0.85), 2.0, true)
		draw_circle(tube_pos + Vector2(3.0, 4.0), 21.0, Color(0.02, 0.03, 0.03, 0.28))
		# Ammo crate beside the tube.
		var crate: Vector2 = c + Vector2(-13.0, 14.0) * (1.0 if team == CF.Team.US else -1.0)
		draw_rect(Rect2(crate - Vector2(8, 5), Vector2(16, 10)), Color("#4a4f3a"))
		draw_rect(Rect2(crate - Vector2(8, 5), Vector2(16, 10)), Color(0.13, 0.14, 0.1, 0.9), false, 1.0)
		draw_line(crate + Vector2(-6, 0), crate + Vector2(6, 0), Color("#7f845f"), 1.4)
		if not _draw_gen_sheet("mortar_tube", tube_pos, facing, 0.48):
			draw_line(tube_pos - Vector2(8, 6), tube_pos + Vector2(10, -12), Color("#5a604b"), 6.0, true)
			draw_circle(tube_pos + Vector2(10, -12), 5.0, Color("#23261f"))
		# Setup / reload ring and label.
		var setup_f: float = clampf(float(unit["mortar_setup"]) / CFSupport.MORTAR_SETUP_TIME, 0.0, 1.0)
		var label: String = ""
		if not bool(unit["mortar_ready"]):
			label = "SETTING UP"
			draw_arc(tube_pos, 23.0, -PI * 0.5, -PI * 0.5 + TAU * setup_f, 24, Color(accent.r, accent.g, accent.b, 0.9), 3.0, true)
		elif float(unit["mortar_cooldown"]) > 0.0:
			var cd_f: float = 1.0 - clampf(float(unit["mortar_cooldown"]) / CFSupport.MORTAR_RELOAD_TIME, 0.0, 1.0)
			label = "RELOAD %.1fs" % float(unit["mortar_cooldown"])
			draw_arc(tube_pos, 23.0, -PI * 0.5, -PI * 0.5 + TAU * cd_f, 24, Color(1.0, 0.76, 0.4, 0.9), 2.4, true)
		if label != "":
			CFTheme.text(self, CFTheme.F_COND_SEMI, tube_pos + Vector2(-48, -42), label, 11, Color(1.0, 0.86, 0.62), HORIZONTAL_ALIGNMENT_CENTER, 96.0, true, Color(0, 0, 0, 0.85), 3)

# Phase 3C: mines, IEDs, engineer rings and hidden-mine warnings
func _draw_mines() -> void:
	if world.mines.is_empty():
		return
	var pteam_m: int = int(world.player_side)
	var mark_key: String = "marked_us" if pteam_m == CF.Team.US else "marked_ins"
	for m in world.mines:
		var team: int = int(m["team"])
		if not _reveal_all() and not world.mine_visible_to(m, pteam_m):
			continue
		var pos: Vector2 = m["pos"]
		var enemy: bool = team != pteam_m
		var kind: String = String(m["kind"])
		var col: Color = CFTheme.COL_INS if enemy else CFTheme.COL_US
		var marked: bool = bool(m.get(mark_key, false))
		draw_circle(pos + Vector2(2.0, 3.0), 10.0, Color(0.0, 0.0, 0.0, 0.26))
		if kind == CFMines.KIND_AV:
			draw_circle(pos, 9.0, Color(0.12, 0.13, 0.12, 0.96))
			draw_arc(pos, 9.0, 0.0, TAU, 18, col, 2.0, true)
			for i in range(6):
				var a: float = TAU * float(i) / 6.0
				var d: Vector2 = Vector2.from_angle(a)
				draw_line(pos + d * 5.0, pos + d * 11.0, col, 1.6, true)
			draw_circle(pos, 3.0, col)
		else:
			var pts: PackedVector2Array = PackedVector2Array([pos + Vector2(0, -10), pos + Vector2(10, 0), pos + Vector2(0, 10), pos + Vector2(-10, 0)])
			draw_colored_polygon(pts, Color(0.16, 0.12, 0.08, 0.96))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), col, 2.0, true)
			draw_circle(pos, 3.2, Color(0.95, 0.72, 0.32))
		if enemy:
			var pulse: float = 0.75 + 0.25 * sin(anim_t * 5.0 + pos.x * 0.05)
			draw_arc(pos, 15.0 + sin(anim_t * 5.0) * 1.5, 0.0, TAU, 20, Color(col.r, col.g, col.b, 0.75 * pulse), 1.8, true)
			CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-30.0, -38.0), "!", 18, Color(1.0, 0.86, 0.6, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 60.0, true, Color(0, 0, 0, 0.9), 3)
			CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-40.0, 14.0), CFMines.kind_short(kind), 10, col, HORIZONTAL_ALIGNMENT_CENTER, 80.0, true, Color(0, 0, 0, 0.9), 3)
		else:
			draw_arc(pos, 13.0, 0.0, TAU, 18, Color(col.r, col.g, col.b, 0.55), 1.4, true)
			CFTheme.text(self, CFTheme.F_COND_SEMI, pos + Vector2(-36.0, 14.0), CFMines.kind_short(kind), 10, col, HORIZONTAL_ALIGNMENT_CENTER, 72.0, true, Color(0, 0, 0, 0.9), 3)
		if marked:
			draw_arc(pos, 19.0, 0.0, TAU, 22, Color(1.0, 0.82, 0.35, 0.9), 2.2, true)
			CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-40.0, -54.0), "MARKED", 10, Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 80.0, true, Color(0, 0, 0, 0.9), 3)
		if int(m.get("clearing_by", -1)) != -1:
			var prog: float = clampf(float(m.get("clear_progress", 0.0)), 0.0, 1.0)
			draw_arc(pos, 22.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 24, Color(0.55, 0.95, 0.65, 0.95), 3.0, true)
			CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-50.0, -68.0), "CLEARING", 10, Color(0.7, 1.0, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 100.0, true, Color(0, 0, 0, 0.9), 3)

func _draw_engineer_overlays() -> void:
	if _menu_mode():
		return
	var emode: String = String(overlay.get("engineer_mode", ""))
	var pteam: int = int(world.player_side)
	var eng_uids: Array = world.player_squad_ids() if (int(world.battle_size) >= CF.SIZE_GRAND and world.has_method("player_squad_ids")) else [CF.UNIT_ALPHA]
	if pteam == CF.Team.INS and int(world.battle_size) < CF.SIZE_GRAND:
		eng_uids = [CF.UNIT_RED_CELL]
	for euid in eng_uids:
		var eng_s: CFSoldier = world.unit_engineer(int(euid))
		if eng_s == null:
			continue
		CFTheme.text(self, CFTheme.F_COND_BOLD, eng_s.pos + Vector2(-24.0, -34.0), "ENG", 10, CFTheme.COL_US if pteam == CF.Team.US else CFTheme.COL_INS, HORIZONTAL_ALIGNMENT_CENTER, 48.0, true, Color(0, 0, 0, 0.9), 3)
		if emode != "" or _is_selected_unit(int(euid)):
			_draw_dashed_ring(eng_s.pos, CFMines.ENGINEER_DETECT_RADIUS, Color(0.55, 0.85, 0.95, 0.30 if emode == "" else 0.55), 1.4)
		if emode == "av_mine" or emode == "ap_ied":
			_draw_dashed_ring(eng_s.pos, CFMines.PLACE_RANGE, Color(0.55, 0.88, 0.98, 0.85), 2.0)
		elif emode == "clear":
			_draw_dashed_ring(eng_s.pos, CFMines.ENGINEER_CLEAR_RADIUS, Color(0.65, 0.95, 0.72, 0.9), 2.0)
	# Short warning mark above any friendly unit close to a hidden enemy mine.
	for s in world.soldiers:
		if not s.is_effective() or s.team != pteam:
			continue
		if not world.nearby_hidden_enemy_mine(pteam, s.pos, CFMines.HINT_RADIUS).is_empty():
			var bob: float = sin(anim_t * 6.0 + float(s.id)) * 2.0
			CFTheme.text(self, CFTheme.F_COND_BOLD, s.pos + Vector2(-16.0, -40.0 + bob), "!", 18, Color(1.0, 0.55, 0.35, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 32.0, true, Color(0, 0, 0, 0.9), 3)
	for v in world.vehicles:
		if not v.alive or v.team != pteam:
			continue
		if not world.nearby_hidden_enemy_mine(pteam, v.pos, CFMines.HINT_RADIUS).is_empty():
			CFTheme.text(self, CFTheme.F_COND_BOLD, v.pos + Vector2(-16.0, -v.radius - 26.0), "!", 18, Color(1.0, 0.55, 0.35, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 32.0, true, Color(0, 0, 0, 0.9), 3)

func _draw_smoke_clouds() -> void:
	if world.smoke_clouds.is_empty():
		return
	for c in world.smoke_clouds:
		var life: float = float(c["life"])
		var max_life: float = maxf(0.1, float(c["max_life"]))
		var age: float = float(c["age"])
		var grow: float = clampf(age / 0.55, 0.45, 1.0)
		var fade: float = clampf(life / 2.6, 0.0, 1.0)
		var alpha: float = clampf(life / 0.9, 0.0, 1.0) * (0.62 + 0.34 * fade)
		var rad: float = float(c["radius"]) * grow
		var pos: Vector2 = c["pos"]
		var seed_i: int = int(c.get("seed", 0))
		# Ground shadow under the cloud.
		draw_circle(pos + Vector2(6.0, 10.0), rad * 0.92, Color(0.02, 0.025, 0.03, 0.20 * alpha))
		# Layered generated billows, slowly rotating and drifting.
		var sc: float = rad * 2.62 / 128.0
		var tint: Color = Color(0.93, 0.94, 0.93, alpha * 0.92)
		var rot: float = float(seed_i % 360) * 0.01 + anim_t * 0.035
		_draw_gen_sheet("smoke_cloud", pos, rot, sc, tint)
		_draw_gen_sheet("smoke_cloud", pos + Vector2(cos(rot * 1.7), sin(rot * 1.3)) * rad * 0.22, rot + 2.1, sc * 0.84, Color(0.86, 0.88, 0.88, alpha * 0.75))
		# Soft procedural puffs make the edge ragged and give the cloud volume.
		for i in range(7):
			var a: float = float(seed_i % 17) * 0.37 + float(i) * TAU / 7.0 + sin(anim_t * 0.4 + float(i)) * 0.12
			var rr: float = rad * (0.30 + 0.12 * sin(float(i) * 2.3 + float(seed_i)))
			var off: Vector2 = Vector2(cos(a), sin(a)) * rad * (0.42 + 0.14 * cos(float(i) * 1.7))
			var shade: Color = Color(0.34, 0.34, 0.32, 0.24 * alpha) if i % 2 == 0 else Color(0.88, 0.88, 0.84, 0.36 * alpha)
			draw_circle(pos + off, rr, shade)
			draw_circle(pos + off + Vector2(-rr * 0.2, -rr * 0.28), rr * 0.58, Color(0.95, 0.95, 0.92, 0.26 * alpha))
		if life < 1.2:
			draw_arc(pos, rad, 0.0, TAU, 26, Color(0.8, 0.82, 0.8, 0.18 * alpha), 1.4, true)

func _support_radius_for(mode: String) -> float:
	match mode:
		"arty_he": return CFSupport.ARTY_HE_RADIUS
		"arty_smoke": return CFSupport.ARTY_SMOKE_RADIUS
		"air": return CFSupport.AIR_IMPACT_RADIUS
		"mortar_he": return CFSupport.MORTAR_HE_RADIUS
		"mortar_smoke": return CFSupport.MORTAR_SMOKE_RADIUS
		"squad_smoke": return CFSupport.SMOKE_GRENADE_RADIUS
		"drone": return CFSupport.DRONE_PATROL_RADIUS
		_: return 0.0
	return 0.0

func _support_hurts(mode: String) -> bool:
	return mode == "arty_he" or mode == "air" or mode == "mortar_he"

func _support_label_for(mode: String) -> String:
	match mode:
		"arty_he": return "ARTILLERY HE"
		"arty_smoke": return "ARTILLERY SMOKE"
		"air": return "AIR STRIKE"
		"mortar_he": return "MORTAR HE"
		"mortar_smoke": return "MORTAR SMOKE"
		"squad_smoke": return "SMOKE GRENADE"
		"drone": return "DRONE PATROL"
		_: return "SUPPORT"
	return "SUPPORT"

## Bomber target pick: the whole cell as a square, the blast as the circle the
## sim uses, and the count of own men inside it.
func _draw_bomber_pick() -> void:
	if not bool(overlay.get("bomber_pick_open", false)):
		return
	var pos: Vector2 = overlay.get("bomber_pick_pos", Vector2.ZERO)
	var cell: Rect2 = overlay.get("bomber_pick_cell", Rect2())
	var rad: float = float(overlay.get("bomber_pick_blast", CFBomberTarget.BOMBER_BLAST_RADIUS_DEFAULT))
	var own: int = 0
	if world != null:
		own = world.friendly_in_area(world.player_side, pos, rad + 10.0)
	var col: Color = Color(1.0, 0.72, 0.32, 0.95)
	if own > 0:
		col = Color(1.0, 0.34, 0.24, 0.98)
	# The blast, the same radius the charge uses.
	draw_circle(pos, rad, Color(col.r, col.g, col.b, 0.10))
	_draw_dashed_ring(pos, rad, col, 2.2)
	# The whole cell, not just the point.
	if cell.size.x > 0.0 and cell.size.y > 0.0:
		draw_rect(cell, Color(col.r, col.g, col.b, 0.30), true)
		draw_rect(cell, col, false, 2.0)
	draw_line(pos + Vector2(-14, 0), pos + Vector2(14, 0), col, 1.8, true)
	draw_line(pos + Vector2(0, -14), pos + Vector2(0, 14), col, 1.8, true)
	var label: String = "%s  ·  R %d" % [CFBomberTarget.LABEL, int(rad)]
	CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-110.0, -rad - 25.0), label, 13, Color(col.r, col.g, col.b, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 220.0, true, Color(0, 0, 0, 0.9), 4)
	if own > 0:
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-120.0, 16.0), "OWN UNITS IN BLAST: %d" % own, 12, Color(1.0, 0.5, 0.4, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 240.0, true, Color(0, 0, 0, 0.92), 4)

func _draw_support_overlays() -> void:
	_draw_mission_circles()
	_draw_incoming_shells()
	_draw_aircraft()
	_draw_drones()
	_draw_support_cursor()

func _draw_mission_circles() -> void:
	for m in world.support_missions:
		if bool(m.get("done", false)):
			continue
		var mtype: String = String(m["type"])
		var kind: String = String(m["kind"])
		var mode: String = ("arty_" + kind) if mtype == "artillery" else (mtype + "_" + kind if mtype == "mortar" else "air")
		var rad: float = _support_radius_for(mode)
		if rad <= 0.0:
			continue
		var pos: Vector2 = m["target"]
		var left: float = maxf(0.0, float(m["call_time"]) + float(m["delay"]) - world.time)
		var team: int = int(m["team"])
		var us: bool = team == CF.Team.US
		var col: Color = Color(1.0, 0.74, 0.34, 0.78) if kind == "he" else Color(0.66, 0.86, 0.92, 0.72)
		if not us and kind == "he":
			col = Color(1.0, 0.46, 0.34, 0.8)
		if not _menu_mode():
			_draw_dashed_ring(pos, rad, Color(col.r, col.g, col.b, 0.58), 1.8)
			draw_arc(pos, rad, -anim_t * 0.7, -anim_t * 0.7 + 0.7, 8, Color(col.r, col.g, col.b, 0.9), 2.4, true)
			draw_arc(pos, rad, PI - anim_t * 0.7, PI - anim_t * 0.7 + 0.7, 8, Color(col.r, col.g, col.b, 0.9), 2.4, true)
		var tag: String = ""
		if mtype == "artillery":
			tag = ("%s ARTILLERY %s" % ["US" if us else "ENEMY", "HE" if kind == "he" else "SMOKE"])
		elif mtype == "mortar":
			tag = ("%s MORTAR %s" % ["US" if us else "ENEMY", "HE" if kind == "he" else "SMOKE"])
		else:
			tag = "AIR STRIKE - ONE PASS" if us else "ENEMY AIR STRIKE"
		var txt: String = "%s  %.1fs" % [tag, left]
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-110.0, -rad - 24.0), txt, 13, Color(col.r, col.g, col.b, 0.98), HORIZONTAL_ALIGNMENT_CENTER, 220.0, true, Color(0.02, 0.02, 0.02, 0.9), 4)

func _draw_incoming_shells() -> void:
	for e in world.incoming:
		var left: float = float(e["impact_time"]) - world.time
		var pos: Vector2 = e["pos"]
		var origin: Vector2 = e["origin"]
		var flight: float = maxf(0.05, float(e["flight"]))
		var kind: String = String(e["kind"])
		var source: String = String(e["source"])
		var smoke: bool = kind.ends_with("smoke")
		var team: int = int(e["team"])
		var rad: float = float(e["radius"])
		# Arc / descent trail.
		if left <= flight + 0.35:
			var tt: float = clampf(1.0 - left / flight, 0.0, 1.0)
			var arc_h: float = 96.0 if source == "mortar" else 130.0
			var prev_p: Vector2 = origin
			var pts: Array = []
			for i in range(1, 15):
				var u: float = float(i) / 14.0
				var q: Vector2 = origin.lerp(pos, u) + Vector2(0.0, -sin(u * PI) * arc_h)
				pts.append(q)
			for i in range(1, pts.size()):
				if i % 2 == 0:
					draw_line(pts[i - 1], pts[i], Color(1.0, 0.86, 0.62, 0.28), 1.6, true)
			var sh_pos: Vector2 = origin.lerp(pos, tt)
			var shell_pos: Vector2 = sh_pos + Vector2(0.0, -sin(tt * PI) * arc_h)
			if tt < 0.999:
				draw_circle(sh_pos + Vector2(3.0, 4.0), 5.0, Color(0.02, 0.02, 0.02, 0.30))
				if not smoke:
					var vel: Vector2 = (pos - origin).normalized()
					draw_line(shell_pos - vel * 9.0, shell_pos + vel * 5.0, Color(1.0, 0.82, 0.45, 0.55), 5.0, true)
					draw_line(shell_pos - vel * 7.0, shell_pos + vel * 4.0, Color(1.0, 0.95, 0.78, 0.98), 2.4, true)
					draw_circle(shell_pos + vel * 4.0, 1.8, Color(1.0, 0.99, 0.9, 1.0))
				else:
					draw_circle(shell_pos, 4.2, Color(0.78, 0.82, 0.8, 0.95))
					draw_circle(shell_pos + Vector2(-1.2, -1.2), 1.6, Color(0.95, 0.97, 0.95, 0.9))
		# Warning marker on the ground in the last seconds.
		var warn_lead: float = CFSupport.WARN_LEAD if source != "air" else 2.4
		if left > warn_lead:
			continue
		var pulse: float = 0.85 + 0.15 * sin(anim_t * 11.0 + pos.x * 0.07)
		if smoke:
			_draw_dashed_ring(pos, rad * 0.82, Color(0.72, 0.9, 0.95, 0.85 * pulse), 2.2)
			if not _draw_gen_sheet("smoke_grenade", pos, 0.4, 0.26, Color(1, 1, 1, 0.95)):
				draw_circle(pos, 8.0, Color(0.8, 0.84, 0.82, 0.9))
			CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-54.0, 24.0), "SMOKE %.1fs" % maxf(0.0, left), 12, Color(0.78, 0.92, 0.96), HORIZONTAL_ALIGNMENT_CENTER, 108.0, true, Color(0, 0, 0, 0.9), 3)
			continue
		var warn_col: Color = Color(1.0, 0.36, 0.26, 0.95 * pulse)
		_draw_dashed_ring(pos, rad * 0.86, warn_col, 2.4)
		draw_arc(pos, rad * 0.86, anim_t * 2.2, anim_t * 2.2 + 0.9, 10, Color(1.0, 0.86, 0.7, 0.9), 2.4, true)
		var bob: float = sin(anim_t * 9.0 + pos.y * 0.05) * 3.0
		var mscale: float = 0.34 if source != "air" else 0.25
		if not _draw_gen_sheet("shell_marker", pos + Vector2(0.0, -12.0 + bob), 0.0, mscale, Color(1, 1, 1, 0.97)):
			CFTheme.draw_diamond(self, pos + Vector2(0, -12), 11.0, Color(0.78, 0.24, 0.18, 0.95), Color(1.0, 0.9, 0.78), 1.8)
			CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-8, -20), "!", 20, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 16.0)
		var lbl: String = "SHELL %.1fs" % maxf(0.0, left)
		if kind == "air":
			lbl = "AIR %.1fs" % maxf(0.0, left)
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-64.0, 22.0), lbl, 12, Color(1.0, 0.74, 0.62), HORIZONTAL_ALIGNMENT_CENTER, 128.0, true, Color(0, 0, 0, 0.9), 3)

func _draw_drones() -> void:
	for d in world.drone_list:
		if not bool(d["alive"]):
			continue
		var team: int = int(d["team"])
		var us: bool = team == CF.Team.US
		var pos: Vector2 = d["pos"]
		var ctr: Vector2 = d["patrol_center"]
		var accent: Color = CFTheme.COL_US if us else CFTheme.COL_INS
		var hover: Vector2 = pos + Vector2(0.0, -5.0 + sin(anim_t * 2.6 + float(int(d["id"])) * 0.7) * 2.0)
		# Patrol ring and spot radius.
		_draw_dashed_ring(ctr, float(d["patrol_radius"]), Color(accent.r, accent.g, accent.b, 0.55), 1.6)
		_draw_dashed_ring(ctr, float(d["spot_radius"]), Color(accent.r, accent.g, accent.b, 0.20), 1.4)
		draw_arc(ctr, float(d["spot_radius"]), anim_t * 0.6, anim_t * 0.6 + 0.5, 8, Color(accent.r, accent.g, accent.b, 0.42), 2.0, true)
		# Shadow and scan beam toward the ground.
		draw_circle(pos + Vector2(5.0, 9.0), 14.0, Color(0.02, 0.03, 0.04, 0.24))
		draw_line(pos, hover, Color(accent.r, accent.g, accent.b, 0.45), 1.4, true)
		draw_arc(pos, 18.0 + sin(anim_t * 5.0) * 2.0, 0.0, TAU, 22, Color(accent.r, accent.g, accent.b, 0.32), 1.4, true)
		var rot: float = anim_t * 0.18 + float(int(d["id"])) * 0.9
		if not _draw_gen_sheet("recon_drone", hover, rot, 0.44):
			draw_circle(hover, 13.0, Color("#3d4639"))
			for k in range(4):
				var a: float = rot + float(k) * PI * 0.5 + PI * 0.25
				draw_line(hover, hover + Vector2(cos(a), sin(a)) * 20.0, Color("#262b26"), 3.0, true)
				draw_circle(hover + Vector2(cos(a), sin(a)) * 20.0, 8.0, Color(0.7, 0.74, 0.7, 0.3))
			draw_circle(hover, 5.0, Color("#7fb6c8"))
		if float(d["damage_flash"]) > 0.0:
			draw_circle(hover, 16.0, Color(1.0, 0.55, 0.35, clampf(float(d["damage_flash"]) / 0.22, 0.0, 1.0) * 0.7))
		# Label and health bar.
		var hp_f: float = clampf(float(d["hp"]) / float(d["max_hp"]), 0.0, 1.0)
		var tag: String = "RECON DRONE" if us else "ENEMY DRONE"
		CFTheme.text(self, CFTheme.F_COND_SEMI, hover + Vector2(-66.0, -39.0), "%s  %d%%" % [tag, int(hp_f * 100.0)], 11, Color(accent.r * 1.15, accent.g * 1.15, accent.b * 1.15, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 132.0, true, Color(0, 0, 0, 0.9), 3)
		draw_rect(Rect2(hover + Vector2(-23.0, -25.0), Vector2(46.0, 4.0)), Color(0.04, 0.06, 0.07, 0.9))
		draw_rect(Rect2(hover + Vector2(-23.0, -25.0), Vector2(46.0 * hp_f, 4.0)), CFTheme.COL_GOOD if hp_f > 0.5 else CFTheme.COL_WARN)

func _draw_aircraft() -> void:
	if world.aircraft.is_empty() or not bool(world.aircraft.get("active", false)):
		return
	var pos: Vector2 = world.aircraft["pos"]
	var dir: Vector2 = world.aircraft["dir"]
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var team: int = int(world.aircraft.get("team", CF.Team.US))
	var us: bool = team == CF.Team.US
	var ang: float = dir.angle() + PI * 0.5
	# Exhaust and wingtip trails behind the jet.
	for i in range(5):
		var back: Vector2 = pos - dir * (26.0 + float(i) * 22.0)
		var a: float = 0.5 * (1.0 - float(i) / 5.0)
		draw_circle(back, 7.0 + float(i) * 2.6, Color(0.82, 0.82, 0.78, a * 0.55))
		draw_circle(back + perp * 3.0, 5.0 + float(i) * 2.0, Color(0.7, 0.7, 0.68, a * 0.4))
	# Ground shadow.
	if not _draw_gen_sheet("attack_jet", pos + Vector2(18.0, 30.0), ang, 0.68, Color(0.02, 0.025, 0.03, 0.34)):
		draw_circle(pos + Vector2(18.0, 30.0), 24.0, Color(0, 0, 0, 0.25))
	# Afterburner glow.
	for ex in [-6.0, 6.0]:
		var ep: Vector2 = pos - dir * 19.0 + perp * ex
		draw_circle(ep - dir * 5.0, 5.2, Color(1.0, 0.62, 0.26, 0.75))
		draw_circle(ep - dir * 8.0, 3.0, Color(1.0, 0.9, 0.6, 0.95))
	if not _draw_gen_sheet("attack_jet", pos, ang, 0.68, Color(1, 1, 1, 1)):
		draw_circle(pos, 18.0, Color("#6d776f"))
		draw_line(pos - dir * 10.0, pos + dir * 26.0, Color("#8d978e"), 8.0, true)
	# Firing tracers from the wings toward the target area.
	var tgt: Vector2 = world.aircraft.get("target", pos)
	var to_t: Vector2 = tgt - pos
	if to_t.length() < 520.0 and to_t.length() > 30.0:
		for k in range(3):
			var from: Vector2 = pos + perp * (float(k) - 1.0) * 7.0 + dir * 8.0
			var tp: Vector2 = tgt + perp * (float(k) - 1.0) * 16.0 + dir * sin(anim_t * 20.0 + float(k)) * 8.0
			draw_line(from, tp, Color(1.0, 0.82, 0.5, 0.32), 2.0, true)
	var tag: String = "AIR STRIKE - ONE PASS" if us else "ENEMY AIR STRIKE"
	CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-92.0, -42.0), tag, 12, Color(1.0, 0.82, 0.62) if us else Color(1.0, 0.55, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 184.0, true, Color(0, 0, 0, 0.9), 3)

func _draw_support_cursor() -> void:
	if _menu_mode():
		return
	var mode: String = String(overlay.get("support_mode", ""))
	if mode == "":
		return
	var pos: Vector2 = overlay.get("support_hover", Vector2.ZERO)
	var own: int = int(overlay.get("support_hover_own", 0))
	var rad: float = _support_radius_for(mode)
	var hurts: bool = _support_hurts(mode)
	var col: Color = Color(1.0, 0.74, 0.34, 0.95)
	if hurts:
		col = Color(1.0, 0.34, 0.24, 0.98) if own > 0 else Color(1.0, 0.72, 0.32, 0.95)
	else:
		col = Color(0.68, 0.88, 0.94, 0.92)
	if mode == "drone":
		_draw_dashed_ring(pos, CFSupport.DRONE_SPOT_RADIUS, Color(0.6, 0.86, 0.94, 0.35), 1.4)
		draw_arc(pos, rad, 0.0, TAU, 20, Color(0.7, 0.9, 0.95, 0.9), 2.0, true)
	else:
		draw_circle(pos, rad, Color(col.r, col.g, col.b, 0.10))
		_draw_dashed_ring(pos, rad, col, 2.2)
		draw_arc(pos, rad, -anim_t * 0.8, -anim_t * 0.8 + 0.75, 9, col, 2.8, true)
		draw_arc(pos, rad, PI - anim_t * 0.8, PI - anim_t * 0.8 + 0.75, 9, col, 2.8, true)
	# Crosshair.
	draw_line(pos + Vector2(-14, 0), pos + Vector2(14, 0), col, 1.8, true)
	draw_line(pos + Vector2(0, -14), pos + Vector2(0, 14), col, 1.8, true)
	draw_circle(pos, 3.0, col)
	# Label with radius and friendly count.
	var label: String = "%s  ·  R %d" % [_support_label_for(mode), int(rad)]
	CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-100.0, -rad - 25.0), label, 13, Color(col.r, col.g, col.b, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 200.0, true, Color(0, 0, 0, 0.9), 4)
	if hurts and own > 0:
		CFTheme.text(self, CFTheme.F_COND_BOLD, pos + Vector2(-110.0, 16.0), "OWN UNITS IN AREA: %d - TAP AGAIN TO CONFIRM" % own, 12, Color(1.0, 0.5, 0.4, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 220.0, true, Color(0, 0, 0, 0.92), 4)
