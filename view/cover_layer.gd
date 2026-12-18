extends Node2D
## Draws cover objects. Static until the tank crushes something or rubble is added.

var world: RefCounted = null
var _last_serial: int = -1
var _last_count: int = -1

func _ready() -> void:
	# Mute the drawn fallback palette to match the dark ground.
	modulate = Color(0.78, 0.75, 0.70)

func refresh(world_ref: RefCounted) -> void:
	world = world_ref
	if world.cover_serial != _last_serial or world.covers.size() != _last_count:
		_last_serial = world.cover_serial
		_last_count = world.covers.size()
		queue_redraw()

func _draw() -> void:
	if world == null:
		return
	for c in world.covers:
		_draw_cover(c)

func _draw_cover(c: Dictionary) -> void:
	var r: Rect2 = c["rect"]
	var kind: String = c["kind"]
	# Vehicle wrecks are drawn by the dynamic layer; their cover entry is invisible.
	if kind == "wreck" or bool(c.get("wreck", false)):
		return
	var crushed: bool = bool(c["crushed"])
	var tint: Color = Color(1.22, 1.26, 1.33, 1.0)
	# Real art first: wrecked technical for car covers, env pieces for the rest.
	if kind == "car":
		var vid: String = "technical_mg" if int(c.get("id", 0)) % 2 == 0 else "technical_rocket"
		var facing: float = 0.0 if int(c.get("id", 0)) % 4 < 2 else PI
		var vf: Dictionary = CFArt.vehicle_frame(vid, "", "wreck", facing)
		if not vf.is_empty():
			var center: Vector2 = r.position + r.size * 0.5
			draw_set_transform(center, 0.0, Vector2(CFArt.ART_SCALE, CFArt.ART_SCALE))
			draw_texture_rect_region(vf["texture"], Rect2(-vf["anchor"], vf["cell"]), vf["region"], tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
	var piece: Dictionary = {}
	if crushed:
		piece = CFArt.env_piece("rubble_piles", "large" if maxf(r.size.x, r.size.y) > 70.0 else "medium")
	else:
		piece = CFArt.cover_prop(kind, false)
	if not piece.is_empty():
		_draw_piece_on_rect(piece, r, kind, tint)
		return
	if crushed:
		_draw_crushed(r, kind)
		return
	# Ground shadow.
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0.08, 0.07, 0.05, 0.42))
	draw_rect(Rect2(r.position + Vector2(2, 2.5), r.size), Color(0.08, 0.07, 0.05, 0.18))
	match kind:
		"sandbags":
			_draw_sandbags(r)
		"barrier":
			_draw_barrier(r)
		"drums":
			_draw_drums(r)
		"crates":
			_draw_crates(r)
		"car":
			_draw_car(r)
		"dumpster":
			_draw_dumpster(r)
		"stall":
			_draw_stall(r)
		"low_wall":
			_draw_low_wall(r)
		"planter":
			_draw_planter(r)
		"rubble":
			_draw_rubble(r)
		"fence":
			_draw_fence(r)
		"container":
			_draw_container(r)
		"tree":
			_draw_tree(r)
		_:
			draw_rect(r, Color("#9a8c78"))
			draw_rect(r, Color("#3d352c"), false, 2.0)

func _draw_piece_on_rect(piece: Dictionary, r: Rect2, kind: String, tint: Color) -> void:
	var cell: Vector2 = piece["cell"]
	var anchor: Vector2 = piece["anchor"]
	var center: Vector2 = r.position + r.size * 0.5
	var rot: float = 0.0
	var cw: float = cell.x
	var ch: float = cell.y
	if r.size.y > r.size.x * 1.25 and cell.x > cell.y * 1.2 and kind in ["barrier", "low_wall", "sandbags", "planter", "dumpster", "stall", "fence", "container"]:
		rot = PI * 0.5
		cw = cell.y
		ch = cell.x
	var sc: float = maxf(r.size.x / cw, r.size.y / ch) * 0.92
	sc = clampf(sc, 0.34, 0.95)
	draw_set_transform(center, rot, Vector2(sc, sc))
	draw_texture_rect_region(piece["texture"], Rect2(-anchor, cell), piece["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_crushed(r: Rect2, kind: String) -> void:
	var center: Vector2 = r.position + r.size * 0.5
	draw_circle(center + Vector2(2, 3), minf(r.size.x, r.size.y) * 0.6 + 8.0, Color(0.12, 0.1, 0.08, 0.2))
	var col: Color = Color("#a9987d")
	if kind == "sandbags":
		col = Color("#a58c62")
	elif kind == "drums":
		col = Color("#6b6f6a")
	elif kind == "barrier":
		col = Color("#a39f93")
	for i in range(6):
		var a: float = float(i) * 1.07 + 0.3
		var off: Vector2 = Vector2(cos(a) * r.size.x * 0.36, sin(a) * r.size.y * 0.34)
		var s: float = 5.0 + float((i * 7) % 5)
		draw_rect(Rect2(center + off - Vector2(s, s * 0.6), Vector2(s * 2.0, s * 1.2)), col.darkened(0.08 * float(i % 3)))
		draw_rect(Rect2(center + off - Vector2(s, s * 0.6), Vector2(s * 2.0, s * 1.2)), Color(0.16, 0.13, 0.1, 0.45), false, 1.0)
	draw_line(center + Vector2(-r.size.x * 0.36, 0), center + Vector2(r.size.x * 0.36, 2), Color(0.15, 0.12, 0.09, 0.35), 2.0)

func _draw_sandbags(r: Rect2) -> void:
	var cols: int = maxi(2, int(round(r.size.x / 22.0)))
	var rows: int = maxi(1, int(round(r.size.y / 15.0)))
	var bw: float = r.size.x / float(cols)
	var bh: float = r.size.y / float(rows)
	for row in range(rows):
		for col in range(cols):
			var x: float = r.position.x + float(col) * bw + (bw * 0.5 if row % 2 == 1 else 0.0)
			var rr: Rect2 = Rect2(x - bw * 0.52, r.position.y + float(row) * bh, bw * 1.02, bh * 0.98)
			# Clamp odd-row bags back into the object rect.
			rr.position.x = clampf(rr.position.x, r.position.x, r.end.x - rr.size.x)
			var tone: float = 0.05 * float((col + row * 3) % 3)
			var colr: Color = Color(0.70 + tone, 0.60 + tone * 0.8, 0.43 + tone * 0.5)
			draw_rect(rr, colr)
			draw_rect(rr.grow(-2.0), Color(0.80, 0.70, 0.52, 0.45), false, 1.2)
			draw_line(rr.position + Vector2(rr.size.x * 0.5, 2), rr.position + Vector2(rr.size.x * 0.5, rr.size.y - 2), Color(0.32, 0.25, 0.17, 0.45), 1.0)
			draw_rect(rr, Color(0.24, 0.19, 0.13, 0.75), false, 1.0)

func _draw_barrier(r: Rect2) -> void:
	# Concrete jersey barrier with sloped ends and faded hazard paint.
	var p: PackedVector2Array
	if r.size.x >= r.size.y:
		p = PackedVector2Array([
			r.position + Vector2(5, 0), r.position + Vector2(r.size.x - 5, 0),
			r.position + Vector2(r.size.x, r.size.y), r.position + Vector2(0, r.size.y)
		])
	else:
		p = PackedVector2Array([
			r.position + Vector2(0, 5), r.position + Vector2(r.size.x, 0),
			r.position + Vector2(r.size.x, r.size.y), r.position + Vector2(0, r.size.y - 5)
		])
	draw_colored_polygon(p, Color("#b6b1a4"))
	p.append(p[0])
	draw_polyline(p, Color("#4f4b43"), 1.6, true)
	if r.size.x >= r.size.y:
		draw_rect(Rect2(r.position.x + 10, r.position.y + 3, r.size.x - 20, 5), Color(0.88, 0.63, 0.22, 0.8))
		for i in range(3):
			draw_line(r.position + Vector2(22 + i * 24, r.size.y - 3), r.position + Vector2(32 + i * 24, 3), Color(0.22, 0.20, 0.18, 0.5), 1.4)
	else:
		draw_rect(Rect2(r.position.x + 3, r.position.y + 12, 5, r.size.y - 24), Color(0.88, 0.63, 0.22, 0.8))
		for i in range(2):
			draw_line(r.position + Vector2(3, 30 + i * 26), r.position + Vector2(r.size.x - 3, 40 + i * 26), Color(0.22, 0.20, 0.18, 0.5), 1.4)
	# Highlight lip.
	if r.size.x >= r.size.y:
		draw_line(r.position + Vector2(8, 2), r.position + Vector2(r.size.x - 8, 2), Color(0.92, 0.89, 0.82, 0.55), 1.4)
	else:
		draw_line(r.position + Vector2(2, 8), r.position + Vector2(2, r.size.y - 8), Color(0.92, 0.89, 0.82, 0.55), 1.4)

func _draw_drums(r: Rect2) -> void:
	var centers: Array[Vector2] = []
	if r.size.y > r.size.x:
		centers = [r.position + Vector2(r.size.x * 0.5, r.size.y * 0.27), r.position + Vector2(r.size.x * 0.5, r.size.y * 0.74)]
	else:
		centers = [r.position + Vector2(r.size.x * 0.28, r.size.y * 0.52), r.position + Vector2(r.size.x * 0.72, r.size.y * 0.52)]
	var rad: float = minf(r.size.x, r.size.y) * 0.44
	for i in range(centers.size()):
		var c: Vector2 = centers[i]
		var body: Color = Color("#8a4b3a") if i == 0 else Color("#405d68")
		draw_circle(c, rad, body)
		draw_arc(c, rad, 0.0, TAU, 20, Color(0.13, 0.12, 0.11, 0.85), 1.8, true)
		draw_circle(c, rad * 0.68, body.lightened(0.08))
		draw_arc(c, rad * 0.68, 0.0, TAU, 16, Color(0.12, 0.11, 0.10, 0.45), 1.2, true)
		draw_circle(c + Vector2(-rad * 0.24, -rad * 0.26), rad * 0.16, body.lightened(0.32))
		draw_line(c + Vector2(-rad * 0.2, rad * 0.3), c + Vector2(rad * 0.35, -rad * 0.34), Color(0.85, 0.8, 0.67, 0.25), 1.4)

func _draw_crates(r: Rect2) -> void:
	var split_x: bool = r.size.x > 52.0
	var boxes: Array[Rect2] = []
	if split_x:
		boxes = [Rect2(r.position, Vector2(r.size.x * 0.5 - 2.0, r.size.y)), Rect2(r.position + Vector2(r.size.x * 0.5 + 2.0, 0), Vector2(r.size.x * 0.5 - 2.0, r.size.y))]
	else:
		boxes = [Rect2(r.position, Vector2(r.size.x, r.size.y * 0.52 - 2.0)), Rect2(r.position + Vector2(0, r.size.y * 0.52 + 2.0), Vector2(r.size.x, r.size.y * 0.48 - 2.0))]
	for i in range(boxes.size()):
		var b: Rect2 = boxes[i]
		var wood: Color = Color("#a67a4d") if i % 2 == 0 else Color("#91693f")
		draw_rect(b, wood)
		draw_rect(b.grow(-3.0), wood.lightened(0.08), false, 2.0)
		draw_line(b.position + Vector2(3, 3), b.end - Vector2(3, 3), Color(0.28, 0.2, 0.12, 0.55), 2.0)
		draw_line(Vector2(b.end.x - 3, b.position.y + 3), Vector2(b.position.x + 3, b.end.y - 3), Color(0.28, 0.2, 0.12, 0.55), 2.0)
		draw_rect(b, Color(0.22, 0.16, 0.10, 0.85), false, 1.4)
		# Metal corner caps.
		for cn in [b.position, Vector2(b.end.x - 5, b.position.y), Vector2(b.position.x, b.end.y - 5), b.end - Vector2(5, 5)]:
			draw_rect(Rect2(cn, Vector2(5, 5)), Color("#4d514f"))

func _draw_car(r: Rect2) -> void:
	var horiz: bool = r.size.x >= r.size.y
	# Wrecked, burnt-out sedan silhouette.
	var body: Color = Color("#544943")
	var dark: Color = Color("#2a2c2f")
	if horiz:
		draw_rect(Rect2(r.position.x + 6, r.position.y + 4, r.size.x - 12, r.size.y - 8), body)
		draw_rect(Rect2(r.position.x + 14, r.position.y + 7, r.size.x - 28, r.size.y - 14), body.lightened(0.07), false, 2.0)
		draw_rect(Rect2(r.position.x + 24, r.position.y + 8, 22, r.size.y - 16), dark)
		draw_rect(Rect2(r.position.x + r.size.x - 44, r.position.y + 8, 18, r.size.y - 16), dark)
		draw_line(r.position + Vector2(25, 9), r.position + Vector2(45, r.size.y - 9), Color(0.6, 0.72, 0.78, 0.45), 1.4)
		for wx in [r.position.x + 16.0, r.position.x + r.size.x - 22.0]:
			draw_rect(Rect2(wx, r.position.y - 2, 16, 5), Color("#1c1d1f"))
			draw_rect(Rect2(wx, r.end.y - 3, 16, 5), Color("#1c1d1f"))
		draw_circle(r.position + Vector2(r.size.x - 18, r.size.y * 0.5), 6.0, Color("#7f4a30"))
		draw_line(r.position + Vector2(8, 8), r.position + Vector2(18, r.size.y - 8), Color(0.13, 0.12, 0.11, 0.7), 2.0)
	else:
		draw_rect(Rect2(r.position.x + 4, r.position.y + 6, r.size.x - 8, r.size.y - 12), body)
		draw_rect(Rect2(r.position.x + 8, r.position.y + 24, r.size.x - 16, 22), dark)
		draw_rect(Rect2(r.position.x + 8, r.position.y + r.size.y - 44, r.size.x - 16, 18), dark)
		for wy in [r.position.y + 16.0, r.position.y + r.size.y - 22.0]:
			draw_rect(Rect2(r.position.x - 2, wy, 5, 16), Color("#1c1d1f"))
			draw_rect(Rect2(r.end.x - 3, wy, 5, 16), Color("#1c1d1f"))
		draw_circle(r.position + Vector2(r.size.x * 0.5, r.size.y - 16), 6.0, Color("#7f4a30"))
	draw_rect(r, Color(0.12, 0.11, 0.10, 0.65), false, 1.4)

func _draw_dumpster(r: Rect2) -> void:
	var body: Color = Color("#395d54")
	draw_rect(r, body)
	draw_rect(r.grow(-4.0), body.lightened(0.08), false, 2.0)
	var horiz: bool = r.size.x >= r.size.y
	if horiz:
		draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 3), Vector2(r.position.x + r.size.x * 0.5, r.end.y - 3), Color(0.1, 0.16, 0.15, 0.75), 2.0)
		draw_rect(Rect2(r.position.x + 10, r.position.y + 7, r.size.x - 20, 5), body.lightened(0.2))
		draw_rect(Rect2(r.position.x + 10, r.end.y - 12, r.size.x - 20, 5), body.darkened(0.2))
	else:
		draw_line(Vector2(r.position.x + 3, r.position.y + r.size.y * 0.5), Vector2(r.end.x - 3, r.position.y + r.size.y * 0.5), Color(0.1, 0.16, 0.15, 0.75), 2.0)
		draw_rect(Rect2(r.position.x + 7, r.position.y + 10, 5, r.size.y - 20), body.lightened(0.2))
	draw_rect(r, Color(0.09, 0.12, 0.11, 0.9), false, 1.6)
	draw_circle(r.position + Vector2(10, r.size.y - 8), 2.4, Color("#1b1d1c"))
	draw_circle(r.position + Vector2(r.size.x - 10, r.size.y - 8), 2.4, Color("#1b1d1c"))

func _draw_stall(r: Rect2) -> void:
	# Market stall: striped awning over a wooden counter.
	var stripes: int = 5
	var sw: float = r.size.x / float(stripes)
	for i in range(stripes):
		var col: Color = Color("#3d8785") if i % 2 == 0 else Color("#e3d3b0")
		draw_rect(Rect2(r.position.x + float(i) * sw, r.position.y, sw + 0.5, r.size.y - 16.0), col)
	for i in range(stripes + 1):
		draw_line(Vector2(r.position.x + float(i) * sw, r.position.y), Vector2(r.position.x + float(i) * sw, r.position.y + r.size.y - 16.0), Color(0.15, 0.2, 0.2, 0.4), 1.0)
	# Scalloped front edge.
	for i in range(stripes):
		var cx: float = r.position.x + (float(i) + 0.5) * sw
		draw_circle(Vector2(cx, r.position.y + r.size.y - 16.0), sw * 0.5, Color("#3d8785") if i % 2 == 0 else Color("#e3d3b0"))
	# Wooden counter front.
	var cr: Rect2 = Rect2(r.position.x + 3, r.end.y - 17.0, r.size.x - 6, 15.0)
	draw_rect(cr, Color("#7c5b3a"))
	draw_rect(cr, Color("#34261a"), false, 1.3)
	for i in range(3):
		draw_rect(Rect2(cr.position.x + 5 + i * 16, cr.position.y + 3, 10, 8), Color(0.68, 0.45, 0.25) if i % 2 == 0 else Color(0.36, 0.5, 0.32))
	draw_rect(r, Color(0.16, 0.15, 0.13, 0.8), false, 1.5)

func _draw_low_wall(r: Rect2) -> void:
	var base: Color = Color("#c4b08e")
	draw_rect(r, base)
	var horiz: bool = r.size.x >= r.size.y
	# Stone block lines.
	if horiz:
		draw_line(Vector2(r.position.x, r.position.y + r.size.y * 0.5), Vector2(r.end.x, r.position.y + r.size.y * 0.5), Color(0.35, 0.29, 0.22, 0.45), 1.2)
		var bx: float = r.position.x + 16.0
		while bx < r.end.x:
			draw_line(Vector2(bx, r.position.y), Vector2(bx, r.end.y), Color(0.35, 0.29, 0.22, 0.35), 1.0)
			bx += 26.0
		draw_rect(Rect2(r.position.x + 2, r.position.y + 2, r.size.x - 4, 3), Color(0.91, 0.84, 0.69, 0.55))
	else:
		draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.position.x + r.size.x * 0.5, r.end.y), Color(0.35, 0.29, 0.22, 0.45), 1.2)
		var by: float = r.position.y + 16.0
		while by < r.end.y:
			draw_line(Vector2(r.position.x, by), Vector2(r.end.x, by), Color(0.35, 0.29, 0.22, 0.35), 1.0)
			by += 26.0
		draw_rect(Rect2(r.position.x + 2, r.position.y + 2, 3, r.size.y - 4), Color(0.91, 0.84, 0.69, 0.55))
	draw_rect(r, Color(0.22, 0.18, 0.13, 0.85), false, 1.5)

func _draw_planter(r: Rect2) -> void:
	draw_rect(r, Color("#a79d8b"))
	draw_rect(r.grow(-3.0), Color("#6f6658"), true)
	draw_rect(r, Color(0.24, 0.21, 0.17, 0.8), false, 1.4)
	var cx: float = r.position.x + r.size.x * 0.5
	var cy: float = r.position.y + r.size.y * 0.5
	draw_circle(Vector2(cx - 9, cy), 8.0, Color("#50713f"))
	draw_circle(Vector2(cx + 8, cy - 2), 9.0, Color("#5f8149"))
	draw_circle(Vector2(cx, cy + 3), 7.0, Color("#456437"))
	draw_circle(Vector2(cx + 2, cy - 5), 3.0, Color(0.65, 0.78, 0.46, 0.5))

func _draw_fence(r: Rect2) -> void:
	var horiz: bool = r.size.x >= r.size.y
	var wood: Color = Color("#8b6a43")
	if horiz:
		draw_line(r.position + Vector2(2, r.size.y * 0.35), r.end - Vector2(2, r.size.y * 0.65), wood.darkened(0.18), 3.0)
		draw_line(r.position + Vector2(2, r.size.y * 0.7), r.end - Vector2(2, r.size.y * 0.3), wood.lightened(0.12), 2.4)
		var px: float = r.position.x + 6.0
		while px < r.end.x - 2.0:
			draw_rect(Rect2(px, r.position.y + 2, 6, r.size.y - 4), wood)
			draw_rect(Rect2(px, r.position.y + 2, 6, r.size.y - 4), Color(0.18, 0.13, 0.08, 0.75), false, 1.0)
			px += 22.0
	else:
		draw_line(r.position + Vector2(r.size.x * 0.35, 2), Vector2(r.end.x - r.size.x * 0.65, r.end.y - 2), wood.darkened(0.18), 3.0)
		draw_line(r.position + Vector2(r.size.x * 0.7, 2), Vector2(r.end.x - r.size.x * 0.3, r.end.y - 2), wood.lightened(0.12), 2.4)
		var py: float = r.position.y + 6.0
		while py < r.end.y - 2.0:
			draw_rect(Rect2(r.position.x + 2, py, r.size.x - 4, 6), wood)
			draw_rect(Rect2(r.position.x + 2, py, r.size.x - 4, 6), Color(0.18, 0.13, 0.08, 0.75), false, 1.0)
			py += 22.0
	draw_rect(r, Color(0.20, 0.15, 0.1, 0.65), false, 1.2)

func _draw_container(r: Rect2) -> void:
	var horiz: bool = r.size.x >= r.size.y
	var body: Color = Color("#3f6274")
	draw_rect(r, body)
	draw_rect(r.grow(-3.0), body.lightened(0.1), false, 1.6)
	if horiz:
		var cx: float = r.position.x + 8.0
		while cx < r.end.x - 4.0:
			draw_line(Vector2(cx, r.position.y + 4), Vector2(cx, r.end.y - 4), Color(0.12, 0.18, 0.22, 0.5), 1.2)
			cx += 11.0
	else:
		var cy: float = r.position.y + 8.0
		while cy < r.end.y - 4.0:
			draw_line(Vector2(r.position.x + 4, cy), Vector2(r.end.x - 4, cy), Color(0.12, 0.18, 0.22, 0.5), 1.2)
			cy += 11.0
	draw_rect(r, Color(0.07, 0.10, 0.12, 0.9), false, 1.6)

func _draw_tree(r: Rect2) -> void:
	var c: Vector2 = r.position + r.size * 0.5
	var rad: float = minf(r.size.x, r.size.y) * 0.46
	draw_circle(c + Vector2(4, 5), rad, Color(0.03, 0.04, 0.03, 0.28))
	draw_circle(c, rad, Color("#3f5a35"))
	draw_circle(c + Vector2(-rad * 0.28, -rad * 0.3), rad * 0.62, Color("#4f6d3f"))
	draw_circle(c + Vector2(rad * 0.26, rad * 0.18), rad * 0.54, Color("#344c2d"))
	draw_circle(c + Vector2(-rad * 0.08, -rad * 0.08), rad * 0.2, Color("#6a5434"))
	draw_arc(c, rad, 0.0, TAU, 18, Color(0.10, 0.14, 0.09, 0.65), 1.4, true)

func _draw_rubble(r: Rect2) -> void:
	draw_rect(r.grow(-2.0), Color(0.55, 0.47, 0.37, 0.35))
	var cx: float = r.position.x + r.size.x * 0.5
	var cy: float = r.position.y + r.size.y * 0.5
	var chunks: Array = [
		[Vector2(-0.28, 0.1), 9.0, Color("#b2a28a")], [Vector2(0.02, -0.12), 11.0, Color("#8d7c69")],
		[Vector2(0.24, 0.12), 8.0, Color("#c1ae90")], [Vector2(-0.06, 0.2), 7.0, Color("#7a6755")],
		[Vector2(0.15, -0.18), 6.0, Color("#9b8870")], [Vector2(-0.32, -0.16), 5.0, Color("#c8b596")]
	]
	for ch in chunks:
		var p: Vector2 = Vector2(cx, cy) + Vector2(float(ch[0].x) * r.size.x, float(ch[0].y) * r.size.y)
		var s: float = ch[1]
		draw_colored_polygon(PackedVector2Array([p + Vector2(-s, -s * 0.4), p + Vector2(-s * 0.2, -s), p + Vector2(s, -s * 0.3), p + Vector2(s * 0.6, s * 0.8), p + Vector2(-s * 0.7, s * 0.6)]), ch[2])
		draw_line(p + Vector2(-s, -s * 0.4), p + Vector2(-s * 0.2, -s), Color(0.2, 0.16, 0.12, 0.45), 1.0)
	draw_line(Vector2(cx - 22, cy + 8), Vector2(cx + 16, cy - 6), Color("#6b4d32"), 3.0)
	draw_line(Vector2(cx - 10, cy - 12), Vector2(cx + 20, cy + 10), Color("#7a5938"), 2.4)
