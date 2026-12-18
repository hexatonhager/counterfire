extends Node2D
## Phase 2 building layer: 10-building roof-state art, cutaway interiors when men are
## inside, local breaches, broken glass, roof holes, rubble, scorched cleared ground and
## a damage icon + state label for every damaged or selected building.

const STATE_COLORS: Dictionary = {
	CF.BuildingState.INTACT: Color(0.62, 0.86, 0.55),
	CF.BuildingState.SCARRED: Color(0.90, 0.80, 0.42),
	CF.BuildingState.DAMAGED: Color(0.98, 0.66, 0.26),
	CF.BuildingState.PARTIALLY_COLLAPSED: Color(1.0, 0.48, 0.22),
	CF.BuildingState.RUINED: Color(0.94, 0.34, 0.28),
	CF.BuildingState.GROUND_CLEARED: Color(0.62, 0.60, 0.56)
}

const MATERIAL_TINTS: Dictionary = {
	"brick": Color(0.78, 0.62, 0.52),
	"concrete": Color(0.74, 0.74, 0.72),
	"timber": Color(0.72, 0.56, 0.40),
	"plaster": Color(0.86, 0.80, 0.68),
	"corrugated": Color(0.62, 0.70, 0.74),
	"glass": Color(0.62, 0.80, 0.86)
}

var world: RefCounted = null
var _selected_index: int = -1
var _last_sig: String = ""

func _ready() -> void:
	pass

func refresh(world_ref: RefCounted, selected_index: int = -1) -> void:
	world = world_ref
	_selected_index = selected_index
	if world == null:
		return
	var sig: String = "sel:%d" % selected_index
	for i in range(world.buildings.size()):
		var b: CFBuilding = world.buildings[i]
		sig += "|%d:%d:%d:%d:%d:%d" % [b.state, b.serial, b.reveal_serial, b.wall_serial, b.fires.size(), b.breaches.size()]
	if sig != _last_sig:
		_last_sig = sig
		queue_redraw()

func _draw() -> void:
	if world == null:
		return
	for i in range(world.buildings.size()):
		_draw_building(world.buildings[i], i)

func _draw_building(b: CFBuilding, index: int) -> void:
	var r: Rect2 = b.rect
	var revealed: bool = false
	var reveal_floor: int = 0
	if b.state < CF.BuildingState.RUINED:
		if int(b.occupants_floor[1]) > 0 and int(b.occupants_floor[0]) == 0:
			reveal_floor = 1
			revealed = true
		elif int(b.occupants_floor[0]) > 0:
			reveal_floor = 0
			revealed = true
	# Drop shadow.
	draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0.02, 0.02, 0.025, 0.42))
	if revealed:
		_draw_interior(b, r, reveal_floor)
	else:
		_draw_exterior(b, r)
	_draw_breach_rubble(b)
	_draw_roof_holes(b)
	_draw_scars(b)
	if index == _selected_index:
		_draw_selection(r)
	if index == 0 or index == _selected_index or b.state != CF.BuildingState.INTACT:
		_draw_state_badge(b, index)

func _draw_exterior(b: CFBuilding, r: Rect2) -> void:
	var state_name: String = b.art_state_name()
	var bf: Dictionary = CFArt.building_frame(b.house_id, state_name)
	if not bf.is_empty():
		var center: Vector2 = r.position + r.size * 0.5
		var cell: Vector2 = bf["cell"]
		var sx: float = (r.size.x * 1.03) / (cell.x * CFArt.ART_SCALE)
		var sy: float = (r.size.y * 1.03) / (cell.y * CFArt.ART_SCALE)
		draw_set_transform(center, 0.0, Vector2(CFArt.ART_SCALE * sx, CFArt.ART_SCALE * sy))
		var tint: Color = Color(1.16, 1.20, 1.28, 1.0) if b.state != CF.BuildingState.GROUND_CLEARED else Color(0.9, 0.88, 0.84, 1.0)
		draw_texture_rect_region(bf["texture"], Rect2(-bf["anchor"], cell), bf["region"], tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if b.state == CF.BuildingState.GROUND_CLEARED:
			_draw_ground_cleared(r)
		# Breach gaps on the outer walls.
		for br in b.breaches:
			if int(br.get("wall", -1)) >= 0:
				_draw_wall_gap(br, r, 0.9)
		return
	# Fallback drawn footprint when roof art is missing.
	var fill: Color = Color(0.72, 0.56, 0.42)
	if b.state >= CF.BuildingState.RUINED:
		fill = Color(0.38, 0.33, 0.29)
	elif b.state >= CF.BuildingState.PARTIALLY_COLLAPSED:
		fill = Color(0.55, 0.45, 0.37)
	draw_rect(r, fill)
	draw_rect(r.grow(-5.0), Color(0.28, 0.22, 0.18, 0.55))
	draw_rect(r, Color(0.15, 0.12, 0.1), false, 2.0)

func _draw_ground_cleared(r: Rect2) -> void:
	var gf: Dictionary = CFArt.generated_frame("ground_cleared", "ground_cleared")
	if gf.is_empty():
		draw_rect(r, Color(0.24, 0.22, 0.20, 0.85))
		return
	draw_texture_rect_region(gf["texture"], r.grow(2.0), gf["region"], Color(1.0, 0.96, 0.9, 0.96))

func _draw_interior(b: CFBuilding, r: Rect2, floor: int) -> void:
	# Base floor slab.
	draw_rect(r, Color(0.18, 0.16, 0.15))
	for rm in b.rooms:
		if int(rm["floor"]) != floor:
			continue
		var rr: Rect2 = rm["rect"]
		var fkey: String = "wood" if floor == 1 else "concrete"
		if floor == 0:
			var rk: String = String(rm["key"])
			if rk == "kitchen":
				fkey = "ceramic"
			elif rk == "shop_floor" or rk == "hall":
				fkey = "ceramic" if rk == "hall" else "concrete"
		var ff: Dictionary = CFArt.env_piece("floors", fkey)
		if not ff.is_empty():
			draw_texture_rect_region(ff["texture"], rr.grow(-1.0), ff["region"], Color(0.68, 0.64, 0.60, 1.0))
		else:
			draw_rect(rr.grow(-1.0), Color(0.42, 0.37, 0.32) if floor == 0 else Color(0.36, 0.29, 0.22))
		draw_rect(rr.grow(-1.0), Color(0.09, 0.08, 0.07, 0.55), false, 1.0)
	# Walls, windows, core and doors.
	for p in b.parts:
		var k: String = String(p["kind"])
		if k == "wall" or k == "core":
			if int(p["floor"]) != floor and floor != 0 and not bool(p["outer"]):
				continue
			if bool(p["breached"]) and k == "wall":
				continue
			_draw_wall_part(p)
		elif k == "window":
			if int(p["floor"]) != floor and not bool(p["outer"]):
				continue
			_draw_window_part(p)
		elif k == "stairs" and floor == 0:
			_draw_stairs_part(p)
	for d in b.doors:
		if int(d.get("floor", 0)) == floor:
			_draw_door_part(d)
	# Large objects / furniture from the generated interior kit.
	for o in b.objects:
		if int(o["floor"]) != floor:
			continue
		_draw_object(o)
	# Open breaches in the walls of this floor.
	for br in b.breaches:
		if int(br.get("wall", -1)) >= 0:
			_draw_wall_gap(br, r, 0.9)
		elif floor == 0:
			var bp: Vector2 = br["pos"]
			draw_rect(Rect2(bp - Vector2(9, 8), Vector2(18, 16)), Color(0.10, 0.08, 0.07, 0.85))
	draw_rect(r, Color(0.10, 0.09, 0.08, 0.75), false, 2.0)

func _wall_piece_key_for(p: Dictionary) -> String:
	var k: String = String(p["kind"])
	if k == "core":
		return "solid"
	if bool(p["outer"]):
		return "solid"
	return "solid"

func _draw_wall_part(p: Dictionary) -> void:
	var pr: Rect2 = p["rect"]
	var mat: String = String(p["material"])
	var tint: Color = MATERIAL_TINTS.get(mat, Color(0.75, 0.72, 0.68))
	if String(p["kind"]) == "core":
		draw_rect(pr.grow(1.0), Color(0.20, 0.20, 0.21))
		draw_rect(pr, Color(0.46, 0.46, 0.47))
		draw_rect(pr, Color(0.16, 0.16, 0.17), false, 1.4)
		draw_line(pr.position + Vector2(2, 2), pr.end - Vector2(2, 2), Color(0.68, 0.68, 0.66, 0.45), 1.2)
		return
	var horiz: bool = pr.size.x >= pr.size.y
	var env_id: String = "wall_outer_h" if horiz else "wall_outer_v"
	if not bool(p["outer"]):
		env_id = "wall_inner_h" if horiz else "wall_inner_v"
	var piece: Dictionary = CFArt.env_piece(env_id, "solid")
	if not piece.is_empty():
		draw_texture_rect_region(piece["texture"], pr.grow(0.6), piece["region"], tint)
	else:
		draw_rect(pr, tint)
	draw_rect(pr, Color(0.08, 0.07, 0.06, 0.45), false, 0.8)

func _draw_window_part(p: Dictionary) -> void:
	var pr: Rect2 = p["rect"]
	var key: String = "broken" if bool(p["broken"]) else "intact"
	var piece: Dictionary = CFArt.env_piece("windows", key)
	if not piece.is_empty():
		draw_texture_rect_region(piece["texture"], pr.grow(0.5), piece["region"], Color(1, 1, 1, 0.95) if key == "intact" else Color(0.8, 0.78, 0.75, 0.85))
	else:
		draw_rect(pr, Color(0.35, 0.55, 0.62) if key == "intact" else Color(0.12, 0.11, 0.10))
	if key == "broken":
		draw_line(pr.position + pr.size * 0.2, pr.position + pr.size * 0.75, Color(0.90, 0.95, 0.97, 0.55), 1.0)

func _draw_stairs_part(p: Dictionary) -> void:
	var pr: Rect2 = p["rect"]
	var piece: Dictionary = CFArt.env_piece("stairs_straight", "intact")
	if not piece.is_empty():
		draw_texture_rect_region(piece["texture"], pr.grow(1.0), piece["region"], Color(0.88, 0.82, 0.72))
	else:
		draw_rect(pr, Color(0.55, 0.45, 0.34))
		for i in range(5):
			var y: float = pr.position.y + pr.size.y * float(i + 1) / 6.0
			draw_line(Vector2(pr.position.x + 2, y), Vector2(pr.end.x - 2, y), Color(0.15, 0.12, 0.09, 0.8), 1.2)
	draw_rect(pr, Color(0.12, 0.10, 0.08, 0.6), false, 1.0)

func _draw_door_part(d: Dictionary) -> void:
	var pr: Rect2 = d["rect"]
	var piece: Dictionary = CFArt.env_piece("doors", "open_swing")
	if not piece.is_empty():
		draw_texture_rect_region(piece["texture"], pr.grow(1.5), piece["region"], Color(0.88, 0.80, 0.68))
	else:
		draw_rect(pr, Color(0.30, 0.22, 0.15))

func _draw_object(o: Dictionary) -> void:
	var orr: Rect2 = o["rect"]
	if bool(o.get("destroyed", false)):
		draw_rect(orr.grow(-2.0), Color(0.13, 0.11, 0.10, 0.7))
		draw_line(orr.position, orr.end, Color(0.32, 0.26, 0.20, 0.7), 1.5)
		return
	var type_key: String = String(o["type"])
	var gf: Dictionary = CFArt.generated_frame("interior_kit", type_key)
	if not gf.is_empty() and bool(o.get("solid", false)):
		var center: Vector2 = orr.position + orr.size * 0.5
		var cell: Vector2 = gf["cell"]
		draw_texture_rect_region(gf["texture"], Rect2(center - cell * 0.5, cell), gf["region"], Color(1.0, 0.96, 0.9, 0.96))
	elif bool(o.get("solid", false)):
		draw_rect(orr, Color(0.46, 0.36, 0.26))
		draw_rect(orr, Color(0.15, 0.11, 0.08), false, 1.2)
	if bool(o.get("solid", false)):
		draw_rect(orr, Color(0.08, 0.07, 0.06, 0.35), false, 0.8)

func _draw_wall_gap(br: Dictionary, r: Rect2, alpha: float) -> void:
	var wall: int = int(br["wall"])
	var half: float = float(br["half_width"])
	var p: Vector2 = br["pos"]
	var t: float = CF.BUILDING_WALL
	if wall == CFBuilding.WALL_S or wall == CFBuilding.WALL_N:
		var gy: float = r.position.y if wall == CFBuilding.WALL_N else r.end.y - t
		var gap: Rect2 = Rect2(p.x - half, gy, half * 2.0, t)
		draw_rect(gap, Color(0.10, 0.08, 0.07, 0.95 * alpha))
		draw_rect(gap.grow(-2.0), Color(0.24, 0.19, 0.16, alpha))
		draw_line(gap.position, gap.position + Vector2(0, t), Color(0.72, 0.64, 0.54, alpha), 1.4)
		draw_line(Vector2(gap.end.x, gap.position.y), gap.end, Color(0.72, 0.64, 0.54, alpha), 1.4)
	else:
		var gx: float = r.position.x if wall == CFBuilding.WALL_W else r.end.x - t
		var gap2: Rect2 = Rect2(gx, p.y - half, t, half * 2.0)
		draw_rect(gap2, Color(0.10, 0.08, 0.07, 0.95 * alpha))
		draw_rect(gap2.grow(-2.0), Color(0.24, 0.19, 0.16, alpha))
		draw_line(gap2.position, gap2.position + Vector2(t, 0), Color(0.72, 0.64, 0.54, alpha), 1.4)
		draw_line(Vector2(gap2.position.x, gap2.end.y), gap2.end, Color(0.72, 0.64, 0.54, alpha), 1.4)

func _draw_breach_rubble(b: CFBuilding) -> void:
	if b.breaches.is_empty():
		return
	for br in b.breaches:
		var p: Vector2 = br["pos"]
		var piece: Dictionary = {}
		if b.house_id == "house_01":
			piece = CFArt.env_piece("house_01_breach_rubble", "house_wall_breach")
		if piece.is_empty():
			piece = CFArt.env_piece("breach_pieces", "breach_large" if not bool(br.get("inner", false)) else "breach_small")
		if piece.is_empty():
			draw_circle(p, 10.0, Color(0.38, 0.32, 0.27, 0.85))
			continue
		var cell: Vector2 = piece["cell"]
		var target: Vector2 = Vector2(30.0, 30.0)
		draw_set_transform(p, 0.0, Vector2(target.x / cell.x, target.y / cell.y))
		draw_texture_rect_region(piece["texture"], Rect2(-piece["anchor"], cell), piece["region"], Color(1.05, 1.0, 0.95, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_roof_holes(b: CFBuilding) -> void:
	if b.state >= CF.BuildingState.RUINED and b.state != CF.BuildingState.GROUND_CLEARED:
		pass
	for h in b.roof_holes:
		var p: Vector2 = h["pos"]
		var rad: float = float(h["radius"])
		var pts: PackedVector2Array = PackedVector2Array()
		var seed_i: int = int(p.x * 3.0 + p.y * 7.0)
		for i in range(9):
			var ang: float = float(i) * TAU / 9.0
			var rr: float = rad * (0.72 + 0.28 * float((seed_i + i * 37) % 10) / 10.0)
			pts.append(p + Vector2(cos(ang), sin(ang)) * rr)
		draw_colored_polygon(pts, Color(0.08, 0.065, 0.055, 0.94))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.62, 0.48, 0.36, 0.9), 2.0, true)
		draw_circle(p + Vector2(2, 2), rad * 0.45, Color(0.24, 0.18, 0.14, 0.8))

func _draw_scars(b: CFBuilding) -> void:
	for sc in b.scars:
		var p: Vector2 = sc["pos"]
		draw_circle(p, float(sc["r"]) + 1.0, Color(0.12, 0.10, 0.08, 0.72))
		draw_circle(p, float(sc["r"]) * 0.6, Color(0.05, 0.04, 0.04, 0.88))

func _draw_state_badge(b: CFBuilding, index: int) -> void:
	var r: Rect2 = b.rect
	var col: Color = STATE_COLORS.get(b.state, Color(0.85, 0.8, 0.7))
	var w: float = 176.0
	var h: float = 36.0
	var ww: float = world.world_w if world != null else CF.WORLD_W
	var x: float = clampf(r.position.x, 4.0, ww - w - 4.0)
	var y: float = r.position.y - h - 5.0
	if y < 4.0:
		y = r.position.y + 5.0
	var br: Rect2 = Rect2(x, y, w, h)
	draw_rect(br, Color(0.03, 0.045, 0.058, 0.93))
	draw_rect(br, Color(col.r, col.g, col.b, 0.85), false, 1.4)
	if index == _selected_index:
		draw_rect(br.grow(2.0), Color(1.0, 0.78, 0.38, 0.65), false, 1.2)
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(x + 5.0, y + 2.5), b.short_name, 11, Color(0.90, 0.86, 0.78, 0.95))
	var icon_key: String = CF.building_state_key(b.state)
	var icon: Dictionary = CFArt.ui_icon("damage_icons", icon_key)
	if not icon.is_empty():
		draw_texture_rect_region(icon["texture"], Rect2(x + 3.0, y + 14.0, 19.0, 19.0), icon["region"], Color(1, 1, 1, 1) if index == _selected_index or b.state != CF.BuildingState.INTACT else Color(0.85, 0.85, 0.85, 0.9))
	else:
		draw_circle(Vector2(x + 12.5, y + 23.5), 6.0, col)
	CFTheme.text(self, CFTheme.F_COND_SEMI, Vector2(x + 26.0, y + 16.5), CF.building_state_short(b.state), 11, col)
	# Small local-damage pips: breaches, fires, broken glass.
	var px: float = x + w - 5.0
	if b.broken_windows > 0:
		draw_circle(Vector2(px - 4.0, y + 24.0), 3.0, Color(0.62, 0.86, 0.94))
		px -= 10.0
	if b.fires.size() > 0:
		draw_circle(Vector2(px - 4.0, y + 24.0), 3.2, Color(1.0, 0.52, 0.18))
		px -= 10.0
	if b.breaches.size() > 0:
		draw_rect(Rect2(px - 7.0, y + 21.0, 6.0, 6.0), Color(0.82, 0.72, 0.58))
		px -= 10.0

func _draw_selection(r: Rect2) -> void:
	var g: Rect2 = r.grow(14.0)
	var col: Color = CFTheme.COL_AMBER
	var L: float = 20.0
	draw_line(g.position, g.position + Vector2(L, 0), col, 2.6, true)
	draw_line(g.position, g.position + Vector2(0, L), col, 2.6, true)
	draw_line(Vector2(g.end.x, g.position.y), Vector2(g.end.x - L, g.position.y), col, 2.6, true)
	draw_line(Vector2(g.end.x, g.position.y), Vector2(g.end.x, g.position.y + L), col, 2.6, true)
	draw_line(Vector2(g.position.x, g.end.y), Vector2(g.position.x + L, g.end.y), col, 2.6, true)
	draw_line(Vector2(g.position.x, g.end.y), Vector2(g.position.x, g.end.y - L), col, 2.6, true)
	draw_line(g.end, g.end - Vector2(L, 0), col, 2.6, true)
	draw_line(g.end, g.end - Vector2(0, L), col, 2.6, true)
