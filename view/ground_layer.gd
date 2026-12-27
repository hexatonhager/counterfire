extends Node2D
## Static ground. Real terrain tiles and decals from the art library are drawn
## first (paving, asphalt road, concrete bakery lot, dirt yard, sand lot, crater,
## scorch, tracks, casings, debris). Palms and street props are real env pieces.
## If the tiles are missing, the old generated ground image or a vector fallback
## is drawn instead.

const TILE: float = 128.0

var world: RefCounted = null
var _drawn_map: String = ""

func _ready() -> void:
	queue_redraw()

func refresh(world_ref: RefCounted) -> void:
	world = world_ref
	if world == null:
		return
	var mid: String = String(world.map_id)
	if mid != _drawn_map:
		_drawn_map = mid
		queue_redraw()

func _draw() -> void:
	if world != null and String(world.map_id) != CFMaps.TEST_ID:
		_draw_large_map(world)
		return
	var paving: Texture2D = CFArt.terrain_tile("paving")
	if paving != null:
		_draw_tiled_ground()
		_draw_ground_wash()
		_draw_static_decals()
		_draw_street_dressing()
	else:
		var tex: Texture2D = CFArt.texture("textures", "ground_base")
		if tex != null:
			var e: Dictionary = CFArt.texture_entry("textures", "ground_base")
			var origin_raw: Array = e.get("world_origin", [-64, -64])
			var size_raw: Array = e.get("size", [1408, 848])
			var dest: Rect2 = Rect2(float(origin_raw[0]), float(origin_raw[1]), float(size_raw[0]), float(size_raw[1]))
			draw_texture_rect(tex, dest, false)
			_draw_ground_wash()
		else:
			_draw_fallback_ground()
		_draw_street_dressing()

# ---------------------------------------------------------------------------
# Real tiles
# ---------------------------------------------------------------------------

func _tile_rect(tile_name: String, x: float, y: float, w: float = TILE, h: float = TILE, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = CFArt.terrain_tile(tile_name)
	if tex == null:
		return
	draw_texture_rect(tex, Rect2(x, y, w, h), false, tint)

func _draw_tiled_ground() -> void:
	# Base: paving everywhere.
	for ty in range(-1, 7):
		for tx in range(-1, 11):
			_tile_rect("paving", float(tx) * TILE, float(ty) * TILE)
	# Road band: asphalt, one tile high, aligned to the road edges.
	for tx in range(-1, 11):
		_tile_rect("asphalt", float(tx) * TILE, 310.0)
	# Bakery lot: concrete 3x2 tiles around the building.
	for ty in range(0, 2):
		for tx in range(3, 6):
			_tile_rect("concrete", float(tx) * TILE, 64.0 + float(ty) * TILE)
	# US staging yard: dirt 4x2 tiles.
	for ty in range(0, 2):
		for tx in range(0, 4):
			_tile_rect("dirt", float(tx) * TILE, 448.0 + float(ty) * TILE)
	# Insurgent side: sand 2x2 tiles.
	for ty in range(0, 2):
		for tx in range(7, 9):
			_tile_rect("sand", float(tx) * TILE, 384.0 + float(ty) * TILE)
	# North-east alley: dirt strip.
	for tx in range(6, 8):
		_tile_rect("dirt", float(tx) * TILE, 64.0)
	# Curb lines and lot edges.
	draw_line(Vector2(-64, 310), Vector2(1344, 310), Color(0.05, 0.055, 0.06, 0.75), 2.0)
	draw_line(Vector2(-64, 438), Vector2(1344, 438), Color(0.05, 0.055, 0.06, 0.75), 2.0)
	draw_line(Vector2(-64, 312.5), Vector2(1344, 312.5), Color(0.62, 0.60, 0.54, 0.18), 1.0)
	draw_line(Vector2(-64, 435.5), Vector2(1344, 435.5), Color(0.62, 0.60, 0.54, 0.18), 1.0)
	draw_rect(Rect2(384, 64, 384, 256), Color(0.04, 0.04, 0.035, 0.22), false, 2.0)
	draw_rect(Rect2(0, 448, 512, 256), Color(0.04, 0.04, 0.035, 0.20), false, 2.0)
	draw_rect(Rect2(896, 384, 256, 256), Color(0.04, 0.04, 0.035, 0.18), false, 2.0)
	# Worn street name on the asphalt.
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(520, 398), "M A N S O U R   S T R E E T", 22, Color(0.78, 0.74, 0.62, 0.20))

func _decal_rect(decal_id: String, frame_key: String, center: Vector2, size: Vector2, rot: float = 0.0, tint: Color = Color.WHITE) -> void:
	var d: Dictionary = CFArt.terrain_decal(decal_id, frame_key)
	if d.is_empty():
		return
	draw_set_transform(center, rot, Vector2.ONE)
	draw_texture_rect_region(d["texture"], Rect2(-size * 0.5, size), d["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_static_decals() -> void:
	# Shell crater and scorch marks on the road.
	_decal_rect("crater", "artillery_crater", Vector2(470, 392), Vector2(116, 116), 0.0, Color(1, 1, 1, 0.92))
	_decal_rect("decals_scorch", "round", Vector2(700, 356), Vector2(92, 92), 0.0, Color(1, 1, 1, 0.72))
	_decal_rect("decals_scorch", "directional", Vector2(902, 420), Vector2(88, 88), 0.6, Color(1, 1, 1, 0.68))
	_decal_rect("decals_scorch", "burst", Vector2(304, 382), Vector2(84, 84), 1.2, Color(1, 1, 1, 0.62))
	_decal_rect("decals_scorch", "round", Vector2(612, 300), Vector2(70, 70), 0.0, Color(1, 1, 1, 0.55))
	# Tyre tracks along the road.
	_decal_rect("decals_tracks", "tire_tracks", Vector2(210, 374), Vector2(128, 64), 0.0, Color(1, 1, 1, 0.55))
	_decal_rect("decals_tracks", "tire_tracks", Vector2(1010, 374), Vector2(128, 64), 0.0, Color(1, 1, 1, 0.5))
	# Debris around the bakery and the market.
	_decal_rect("decals_debris", "concrete_chunks", Vector2(462, 286), Vector2(62, 62), 0.3, Color(1, 1, 1, 0.85))
	_decal_rect("decals_debris", "brick_rubble", Vector2(712, 286), Vector2(62, 62), -0.4, Color(1, 1, 1, 0.85))
	_decal_rect("decals_debris", "glass_shards", Vector2(486, 112), Vector2(46, 46), 0.0, Color(1, 1, 1, 0.8))
	_decal_rect("decals_debris", "wood_splinters", Vector2(842, 286), Vector2(54, 54), 0.8, Color(1, 1, 1, 0.75))
	# Spent casings near the start positions.
	_decal_rect("decals_casings", "loose_cluster", Vector2(232, 606), Vector2(26, 26), 0.0, Color(1, 1, 1, 0.9))
	_decal_rect("decals_casings", "scattered_mix", Vector2(824, 398), Vector2(26, 26), 0.5, Color(1, 1, 1, 0.9))
	_decal_rect("decals_casings", "linked_belt", Vector2(300, 540), Vector2(26, 26), 0.2, Color(1, 1, 1, 0.8))

# ---------------------------------------------------------------------------
# Phase 4 larger maps (Old District and Twin Valley)
# ---------------------------------------------------------------------------

func _draw_large_map(w: RefCounted) -> void:
	var md: Dictionary = CFMaps.get_map(String(w.map_id))
	var ww: float = float(md["width"])
	var wh: float = float(md["height"])
	var cols: int = int(ceil(ww / TILE)) + 1
	var rows: int = int(ceil(wh / TILE)) + 1
	for ty in range(-1, rows):
		for tx in range(-1, cols):
			_tile_rect("paving", float(tx) * TILE, float(ty) * TILE)
	# Ground patches (dirt, sand, concrete lots around buildings).
	for p in (md.get("ground_patches", []) as Array):
		var pd: Dictionary = p
		var pr: Rect2 = pd["rect"]
		var ptex: Texture2D = CFArt.terrain_tile(String(pd["kind"]))
		if ptex != null:
			draw_texture_rect(ptex, pr, true, Color(1.0, 1.0, 1.0, 0.92))
		else:
			draw_rect(pr, Color(0.38, 0.33, 0.25, 0.8))
		draw_rect(pr, Color(0.04, 0.04, 0.035, 0.20), false, 2.0)
	# Terrain hills: two ridges, the off-centre saddle and the high spawn shelf.
	for hp in (md.get("hills", []) as Array):
		var hd: Dictionary = hp as Dictionary
		var hr: Rect2 = hd["rect"]
		var hk: String = String(hd.get("kind", "ridge"))
		match hk:
			"ridge":
				draw_rect(hr, Color(0.33, 0.31, 0.20, 0.72), true)
				for ci in range(1, 5):
					var hy: float = hr.position.y + hr.size.y * float(ci) / 5.0
					draw_line(Vector2(hr.position.x, hy), Vector2(hr.end.x, hy), Color(0.15, 0.14, 0.09, 0.30), 2.0)
			"shelf":
				draw_rect(hr, Color(0.46, 0.36, 0.23, 0.66), true)
			"saddle":
				draw_rect(hr, Color(0.56, 0.47, 0.30, 0.55), true)
		draw_rect(hr, Color(0.10, 0.09, 0.07, 0.55), false, 3.0)
	for rb in (md.get("ridge_barriers", []) as Array):
		draw_rect(rb as Rect2, Color(0.20, 0.17, 0.13, 0.85), true)
	# Crossing approach aprons, drawn under every road so the asphalt runs through them.
	for cr in (md.get("crossings", []) as Array):
		var cap0: Dictionary = cr as Dictionary
		var ckind0: String = String(cap0["kind"])
		# Approach aprons. Drawn before the roads, so no apron paints over a road band.
		for ak in ["west_approach", "east_approach"]:
			# Clipped at the bank edge so the sand bank and its lip line run whole.
			var apr: Rect2 = _clip_apron(cap0[ak] as Rect2, _river_corridor(md))
			if apr.size.x < 1.0:
				continue
			if ckind0 == "collapsed_bank":
				draw_rect(apr, Color(0.37, 0.31, 0.23, 0.85))
				draw_rect(apr, Color(0.08, 0.07, 0.05, 0.45), false, 3.0)
			elif ckind0 == "footbridge":
				draw_rect(apr, Color(0.27, 0.28, 0.29, 0.85))
				draw_rect(apr, Color(0.07, 0.07, 0.06, 0.45), false, 3.0)
			else:
				draw_rect(apr, Color(0.23, 0.24, 0.26, 0.90))
				draw_rect(apr, Color(0.06, 0.07, 0.08, 0.50), false, 4.0)
	# Secondary roads: vertical main street and side lanes under the main road.
	for er in (md.get("extra_roads", []) as Array):
		_draw_extra_road(er as Rect2)
	# Main road: tiled asphalt band with curbs and shoulder lines.
	var road: Rect2 = md["road_rect"]
	var atex: Texture2D = CFArt.terrain_tile("asphalt")
	if atex != null:
		draw_texture_rect(atex, road, true)
	else:
		draw_rect(road, Color(0.205, 0.21, 0.225))
	draw_line(Vector2(0.0, road.position.y), Vector2(ww, road.position.y), Color(0.05, 0.055, 0.06, 0.75), 2.0)
	draw_line(Vector2(0.0, road.end.y), Vector2(ww, road.end.y), Color(0.05, 0.055, 0.06, 0.75), 2.0)
	draw_line(Vector2(0.0, road.position.y + 2.5), Vector2(ww, road.position.y + 2.5), Color(0.62, 0.60, 0.54, 0.18), 1.0)
	draw_line(Vector2(0.0, road.end.y - 2.5), Vector2(ww, road.end.y - 2.5), Color(0.62, 0.60, 0.54, 0.18), 1.0)
	var dash_x: float = 80.0
	while dash_x < ww - 60.0:
		draw_line(Vector2(dash_x, road.position.y + road.size.y * 0.5), Vector2(dash_x + 42.0, road.position.y + road.size.y * 0.5), Color(0.60, 0.54, 0.36, 0.42), 3.0)
		dash_x += 120.0
	var title: String = String(md.get("subtitle", ""))
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(ww * 0.5 - 260.0, road.position.y + road.size.y * 0.5 + 8.0), title, 24, Color(0.78, 0.74, 0.62, 0.20))
	# Static decals spread along the road and yards.
	for i in range(9):
		var dx: float = ww * (0.10 + 0.10 * float(i)) + 26.0 * float(i % 3)
		var dy: float = road.position.y + 40.0 + 44.0 * float((i * 2) % 3)
		# No decal is painted inside the river corridor: the water covers it.
		if _in_river(md, Vector2(dx, dy)):
			continue
		match i % 4:
			0:
				_decal_rect("crater", "artillery_crater", Vector2(dx, dy), Vector2(96, 96), float(i) * 0.4, Color(1, 1, 1, 0.86))
			1:
				_decal_rect("decals_scorch", "round", Vector2(dx, dy), Vector2(82, 82), 0.0, Color(1, 1, 1, 0.64))
			2:
				_decal_rect("decals_tracks", "tire_tracks", Vector2(dx, road.position.y + 34.0), Vector2(128, 64), 0.0, Color(1, 1, 1, 0.5))
			_:
				_decal_rect("decals_scorch", "directional", Vector2(dx, dy), Vector2(78, 78), 0.6, Color(1, 1, 1, 0.6))
	for i in range((md.get("buildings", []) as Array).size()):
		var be: Dictionary = md["buildings"][i]
		var br: Rect2 = be["rect"]
		var rp: Vector2 = br.position + Vector2(br.size.x * 0.5, br.size.y + 14.0)
		match i % 3:
			0:
				_decal_rect("decals_debris", "concrete_chunks", rp, Vector2(62, 62), 0.3, Color(1, 1, 1, 0.82))
			1:
				_decal_rect("decals_debris", "brick_rubble", rp, Vector2(62, 62), -0.4, Color(1, 1, 1, 0.82))
			_:
				_decal_rect("decals_debris", "glass_shards", rp, Vector2(46, 46), 0.0, Color(1, 1, 1, 0.78))
	# Step 5 river, banks, crossing approaches and crossing decks.
	var rv: Dictionary = md.get("river", {}) as Dictionary
	if not rv.is_empty():
		var wr: Rect2 = rv["water"] as Rect2
		_river_banks(rv.get("banks", []) as Array, wr)
		_river_water(wr)
		_river_shore(wr)
		_river_ends(wr)
		for cr in (md.get("crossings", []) as Array):
			var cd: Dictionary = cr as Dictionary
			var ckind: String = String(cd["kind"])
			var deck: Rect2 = cd["deck"] as Rect2
			if ckind == "road_bridge":
				draw_rect(deck, Color(0.25, 0.27, 0.30, 0.98))
				draw_line(Vector2(deck.position.x, deck.position.y), Vector2(deck.end.x, deck.position.y), Color(0.72, 0.72, 0.68, 0.8), 5.0)
				draw_line(Vector2(deck.position.x, deck.end.y), Vector2(deck.end.x, deck.end.y), Color(0.72, 0.72, 0.68, 0.8), 5.0)
				var rdx: float = deck.position.x + 16.0
				while rdx < deck.end.x - 20.0:
					draw_line(Vector2(rdx, deck.position.y + deck.size.y * 0.5), Vector2(rdx + 38.0, deck.position.y + deck.size.y * 0.5), Color(0.72, 0.64, 0.40, 0.65), 3.0)
					rdx += 90.0
			elif ckind == "footbridge":
				draw_rect(deck, Color(0.43, 0.34, 0.23, 0.98))
				draw_line(Vector2(deck.position.x, deck.position.y), Vector2(deck.end.x, deck.position.y), Color(0.70, 0.64, 0.50, 0.85), 3.0)
				draw_line(Vector2(deck.position.x, deck.end.y), Vector2(deck.end.x, deck.end.y), Color(0.70, 0.64, 0.50, 0.85), 3.0)
			elif ckind == "ford":
				draw_rect(deck, Color(0.16, 0.33, 0.37, 0.96))
				draw_rect(deck.grow(-24.0), Color(0.42, 0.39, 0.28, 0.45), false, 6.0)
				for fy in range(2):
					var ty: float = deck.position.y + 38.0 + float(fy) * 82.0
					draw_line(Vector2(deck.position.x + 14.0, ty), Vector2(deck.end.x - 14.0, ty), Color(0.75, 0.72, 0.56, 0.42), 3.0)
			elif ckind == "collapsed_bank":
				draw_rect(deck, Color(0.39, 0.33, 0.24, 0.98))
				for bx in range(5):
					var px: float = deck.position.x + 30.0 + float(bx) * 88.0
					draw_line(Vector2(px, deck.position.y + 3.0), Vector2(px + 12.0, deck.end.y - 3.0), Color(0.20, 0.17, 0.12, 0.8), 3.0)
	# Palms from the map table.
	var palms: Array = md.get("palms", [])
	for i in range(palms.size()):
		var palm: Dictionary = palms[i]
		var piece: Dictionary = CFArt.env_piece("palms", "palm_a" if i % 2 == 0 else "palm_b")
		if piece.is_empty():
			_draw_palm(palm["pos"], float(palm["scale"]))
			continue
		var sc: float = CFArt.ART_SCALE * float(palm["scale"])
		draw_set_transform(palm["pos"], 0.0, Vector2(sc, sc))
		draw_texture_rect_region(piece["texture"], Rect2(-piece["anchor"], piece["cell"]), piece["region"])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Decorative trees (real env sheet) around yards and edges.
	var trees: Array = md.get("trees", [])
	for i in range(trees.size()):
		var td: Dictionary = trees[i]
		var tpiece: Dictionary = CFArt.env_piece("trees", "tree_a" if i % 2 == 0 else "tree_b")
		if tpiece.is_empty():
			_draw_tree_vector(td["pos"], float(td["scale"]))
			continue
		var tsc: float = CFArt.ART_SCALE * float(td["scale"])
		draw_set_transform(td["pos"], 0.0, Vector2(tsc, tsc))
		draw_texture_rect_region(tpiece["texture"], Rect2(-tpiece["anchor"], tpiece["cell"]), tpiece["region"])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Extra env props (booth, signs, bus stop, antennas, clutter).
	for ep in (md.get("env_props", []) as Array):
		var e: Dictionary = ep
		_draw_env_rot(String(e.get("sheet", "")), String(e.get("key", "")), e["pos"], float(e.get("scale", 0.5)), float(e.get("rot", 0.0)))
	# Sector names draw on their own layer above the buildings (view/label_layer.gd).
	# Street props along the road.
	var prop_x: float = 180.0
	var pi: int = 0
	var cor: Rect2 = _river_corridor(md)
	while prop_x < ww - 120.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Street props skip the river corridor, so no lamp, light or tire stands in water.
		var lamp_n: Vector2 = Vector2(prop_x, road.position.y - 8.0)
		if not cor.has_point(lamp_n):
			_draw_env("street_furniture", "street_lamp_lit", lamp_n, 0.5)
		var lamp_s: Vector2 = Vector2(prop_x + 160.0, road.end.y + 12.0)
		if not cor.has_point(lamp_s):
			_draw_env("street_furniture", "street_lamp_lit", lamp_s, 0.5)
		if pi % 2 == 0:
			var light: Vector2 = Vector2(prop_x - 40.0, road.position.y - 4.0)
			if not cor.has_point(light):
				_draw_env("traffic_controls", "traffic_light_intact" if pi % 4 == 0 else "traffic_light_damaged", light, 0.5)
		if pi % 3 == 1:
			var clutter: Vector2 = Vector2(prop_x + 60.0, road.position.y - 10.0)
			if not cor.has_point(clutter):
				_draw_env("street_clutter", "trash_bags" if pi % 2 == 0 else "tire", clutter, 0.5)
		prop_x += 280.0
		pi += 1
	# Ground wash and border vignette sized to the map.
	draw_rect(Rect2(0, 0, ww, wh), Color(0.035, 0.045, 0.055, 0.14))
	var edge: Color = Color(0.025, 0.03, 0.035, 0.50)
	draw_rect(Rect2(0, 0, ww, 42.0), edge)
	draw_rect(Rect2(0, wh - 42.0, ww, 42.0), edge)
	draw_rect(Rect2(0, 0, 42.0, wh), edge)
	draw_rect(Rect2(ww - 42.0, 0, 42.0, wh), edge)

# ---------------------------------------------------------------------------
# River art. The water, both banks and both ends are drawn from the terrain
# library (the water tile is registered as terrain_tile "water") instead of
# flat fills, so the river reads as ground and not as a cut canal.
# ---------------------------------------------------------------------------

const RIVER_CELL: float = 128.0

## Tiles one terrain tile over dst at 128 world px a cell, cropping the source
## region at the right and bottom edges so nothing spills outside dst.
func _tile_crop(tex: Texture2D, dst: Rect2, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	var cols: int = int(ceil(dst.size.x / RIVER_CELL))
	var rows: int = int(ceil(dst.size.y / RIVER_CELL))
	for ty in range(rows):
		var y: float = dst.position.y + float(ty) * RIVER_CELL
		var h: float = minf(RIVER_CELL, dst.end.y - y)
		if h < 0.5:
			continue
		for tx in range(cols):
			var x: float = dst.position.x + float(tx) * RIVER_CELL
			var w: float = minf(RIVER_CELL, dst.end.x - x)
			if w < 0.5:
				continue
			var rw: float = w / RIVER_CELL * tw
			var rh: float = h / RIVER_CELL * th
			var ox: float = fposmod(float(tx) * 53.0 + float(ty) * 31.0, maxf(1.0, tw - rw))
			var oy: float = fposmod(float(ty) * 67.0, maxf(1.0, th - rh))
			draw_texture_rect_region(tex, Rect2(x, y, w, h), Rect2(ox, oy, rw, rh), tint)

## The river corridor: the water rect plus both banks, side by side. Empty when
## the map has no river.
func _river_corridor(md: Dictionary) -> Rect2:
	var rv: Dictionary = md.get("river", {}) as Dictionary
	if rv.is_empty():
		return Rect2()
	var wr: Rect2 = rv["water"] as Rect2
	var x0: float = wr.position.x
	var x1: float = wr.end.x
	for bk in (rv.get("banks", []) as Array):
		var br: Rect2 = bk as Rect2
		x0 = minf(x0, br.position.x)
		x1 = maxf(x1, br.end.x)
	return Rect2(x0, wr.position.y, x1 - x0, wr.size.y)

## True when a point sits inside the river corridor, water or bank.
func _in_river(md: Dictionary, p: Vector2) -> bool:
	return _river_corridor(md).has_point(p)

## Pull an apron back to the bank edge, so it never paints over the sand bank.
func _clip_apron(apr: Rect2, cor: Rect2) -> Rect2:
	if cor.size.x <= 0.0:
		return apr
	if apr.position.x < cor.position.x and apr.end.x > cor.position.x:
		return Rect2(apr.position, Vector2(cor.position.x - apr.position.x, apr.size.y))
	if apr.position.x < cor.end.x and apr.end.x > cor.end.x:
		return Rect2(Vector2(cor.end.x, apr.position.y), Vector2(apr.end.x - cor.end.x, apr.size.y))
	if apr.position.x >= cor.position.x and apr.end.x <= cor.end.x:
		return Rect2()
	return apr

## Both banks: sand ground from the tile library, a lip on the outer edge and a
## silt edge on the water side.
func _river_banks(banks: Array, wr: Rect2) -> void:
	var sand: Texture2D = CFArt.terrain_tile("sand")
	for bk in banks:
		var br: Rect2 = bk as Rect2
		draw_rect(br, Color(0.36, 0.31, 0.20, 0.98))
		_tile_crop(sand, br, Color(0.66, 0.62, 0.52, 1.0))
		var west: bool = br.position.x + br.size.x * 0.5 < wr.position.x + wr.size.x * 0.5
		var outer: float = br.position.x if west else br.end.x
		var inner: float = br.end.x if west else br.position.x
		# Lip: a shadow line on the paving side and a light top on the bank.
		draw_line(Vector2(outer, br.position.y), Vector2(outer, br.end.y), Color(0.14, 0.11, 0.07, 0.80), 3.0)
		draw_line(Vector2(outer + (5.0 if west else -5.0), br.position.y), Vector2(outer + (5.0 if west else -5.0), br.end.y), Color(0.62, 0.57, 0.44, 0.35), 2.0)
		# Silt edge where the bank meets the water.
		draw_line(Vector2(inner, br.position.y), Vector2(inner, br.end.y), Color(0.12, 0.10, 0.07, 0.55), 2.0)

## The river fill: the water tile, a depth wash and a lighter shallow edge.
func _river_water(wr: Rect2) -> void:
	draw_rect(wr, Color(0.09, 0.23, 0.31, 1.0))
	var tex: Texture2D = CFArt.terrain_tile("water")
	if tex == null:
		return
	_tile_crop(tex, wr, Color(0.86, 0.95, 1.0, 1.0))
	# Deep channel in the middle, shallow water near both banks.
	draw_rect(wr.grow(-70.0), Color(0.04, 0.15, 0.21, 0.30))
	draw_rect(Rect2(wr.position.x, wr.position.y, 22.0, wr.size.y), Color(0.55, 0.78, 0.76, 0.10))
	draw_rect(Rect2(wr.end.x - 22.0, wr.position.y, 22.0, wr.size.y), Color(0.55, 0.78, 0.76, 0.10))

## Wet edge, waterline and short foam strokes along both shores.
func _river_shore(wr: Rect2) -> void:
	var wet: float = 16.0
	draw_rect(Rect2(wr.position.x - wet, wr.position.y, wet, wr.size.y), Color(0.30, 0.26, 0.18, 0.78))
	draw_rect(Rect2(wr.end.x, wr.position.y, wet, wr.size.y), Color(0.30, 0.26, 0.18, 0.78))
	draw_rect(Rect2(wr.position.x, wr.position.y, 4.0, wr.size.y), Color(0.05, 0.13, 0.15, 0.50))
	draw_rect(Rect2(wr.end.x - 4.0, wr.position.y, 4.0, wr.size.y), Color(0.05, 0.13, 0.15, 0.50))
	draw_line(Vector2(wr.position.x + 2.0, wr.position.y), Vector2(wr.position.x + 2.0, wr.end.y), Color(0.62, 0.80, 0.82, 0.30), 2.0)
	draw_line(Vector2(wr.end.x - 2.0, wr.position.y), Vector2(wr.end.x - 2.0, wr.end.y), Color(0.62, 0.80, 0.82, 0.24), 2.0)
	var y: float = wr.position.y + 24.0
	var i: int = 0
	while y < wr.end.y - 12.0:
		var l1: float = 26.0 + float((i * 37) % 34)
		draw_line(Vector2(wr.position.x + 8.0, y), Vector2(wr.position.x + 8.0 + l1, y + 3.0), Color(0.66, 0.84, 0.86, 0.26), 2.0)
		var l2: float = 22.0 + float((i * 53) % 30)
		draw_line(Vector2(wr.end.x - 10.0 - l2, y + 47.0), Vector2(wr.end.x - 10.0, y + 44.0), Color(0.66, 0.84, 0.86, 0.22), 2.0)
		y += 128.0
		i += 1

## Both ends: a bank band across the water with a stone lip and a shadow, so
## the river closes at the map border instead of cutting off square.
func _river_ends(wr: Rect2) -> void:
	var sand: Texture2D = CFArt.terrain_tile("sand")
	var depth: float = 44.0
	for top in [true, false]:
		var band: Rect2 = Rect2(wr.position.x, wr.position.y, wr.size.x, depth) if top else Rect2(wr.position.x, wr.end.y - depth, wr.size.x, depth)
		draw_rect(band, Color(0.36, 0.31, 0.20, 0.98))
		_tile_crop(sand, band, Color(0.66, 0.62, 0.52, 1.0))
		var lip_y: float = band.end.y if top else band.position.y
		draw_line(Vector2(band.position.x, lip_y), Vector2(band.end.x, lip_y), Color(0.16, 0.13, 0.09, 0.85), 4.0)
		for s in range(6):
			var a: float = 0.24 - 0.035 * float(s)
			var yy: float = (lip_y + 4.0 + float(s) * 6.0) if top else (lip_y - 3.0 - float(s) * 6.0)
			draw_line(Vector2(band.position.x, yy), Vector2(band.end.x, yy), Color(0.03, 0.09, 0.11, a), 7.0)

# ---------------------------------------------------------------------------
# Fallback ground (used only when the terrain tiles are missing)
# ---------------------------------------------------------------------------

func _draw_fallback_ground() -> void:
	draw_rect(Rect2(-520, -300, 2320, 1320), Color(0.20, 0.185, 0.16))
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.33, 0.30, 0.25))
	draw_rect(Rect2(-420, 310, 2140, 128), Color(0.205, 0.21, 0.225))
	draw_rect(Rect2(-420, 292, 2140, 18), Color(0.34, 0.32, 0.28))
	draw_rect(Rect2(-420, 438, 2140, 18), Color(0.34, 0.32, 0.28))
	draw_rect(Rect2(-420, 310, 2140, 2), Color(0.12, 0.125, 0.135))
	draw_rect(Rect2(-420, 436, 2140, 2), Color(0.12, 0.125, 0.135))
	var dx: float = -390.0
	while dx < 1680.0:
		draw_line(Vector2(dx, 374), Vector2(dx + 36, 374), Color(0.55, 0.48, 0.30, 0.55), 3.0)
		dx += 66.0
	for i in range(7):
		draw_rect(Rect2(416, 320.0 + float(i) * 16.5, 44, 9), Color(0.55, 0.52, 0.44, 0.45))
	draw_rect(Rect2(428, 88, 318, 204), Color(0.36, 0.33, 0.28, 0.8))
	draw_rect(Rect2(20, 476, 372, 216), Color(0.28, 0.27, 0.235, 0.65))
	draw_rect(Rect2(818, 430, 250, 230), Color(0.31, 0.29, 0.25, 0.5))
	draw_rect(Rect2(-360, 40, 330, 246), Color(0.17, 0.155, 0.135, 0.85))
	draw_rect(Rect2(-360, 470, 330, 240), Color(0.17, 0.155, 0.135, 0.85))
	draw_rect(Rect2(1310, 38, 350, 248), Color(0.17, 0.155, 0.135, 0.85))
	draw_rect(Rect2(1310, 468, 350, 250), Color(0.17, 0.155, 0.135, 0.85))
	CFTheme.text(self, CFTheme.F_COND_BOLD, Vector2(520, 398), "M A N S O U R   S T R E E T", 22, Color(0.66, 0.63, 0.54, 0.22))

func _draw_ground_wash() -> void:
	# Soft directional shading: darker toward the lower right, faint warm wash upper left.
	draw_colored_polygon(PackedVector2Array([Vector2(-64, -64), Vector2(1344, -64), Vector2(1344, 240), Vector2(-64, 520)]), Color(0.96, 0.86, 0.70, 0.035))
	draw_colored_polygon(PackedVector2Array([Vector2(-64, 470), Vector2(1344, 240), Vector2(1344, 784), Vector2(-64, 784)]), Color(0.03, 0.035, 0.045, 0.12))
	# Dark gritty wash over the whole play field.
	draw_rect(Rect2(-64, -64, 1408, 848), Color(0.035, 0.045, 0.055, 0.16))
	# Dark vignette strips along the world border so the play area sits in its frame.
	var edge: Color = Color(0.025, 0.03, 0.035, 0.55)
	draw_rect(Rect2(-64, -64, 1408, 74), edge)
	draw_rect(Rect2(-64, 710, 1408, 74), edge)
	draw_rect(Rect2(-64, 0, 74, 720), edge)
	draw_rect(Rect2(1270, 0, 74, 720), edge)

func _draw_street_dressing() -> void:
	# Real palm trees at the scenario positions.
	var palms: Array = CFFirstContact.palms()
	for i in range(palms.size()):
		var palm: Dictionary = palms[i]
		var piece: Dictionary = CFArt.env_piece("palms", "palm_a" if i % 2 == 0 else "palm_b")
		if piece.is_empty():
			_draw_palm(palm["pos"], float(palm["scale"]))
			continue
		var sc: float = CFArt.ART_SCALE * float(palm["scale"])
		draw_set_transform(palm["pos"], 0.0, Vector2(sc, sc))
		draw_texture_rect_region(piece["texture"], Rect2(-piece["anchor"], piece["cell"]), piece["region"])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Real street props (decorative, drawn under units).
	_draw_env("traffic_controls", "traffic_light_intact", Vector2(420, 298), 0.5)
	_draw_env("traffic_controls", "traffic_light_damaged", Vector2(862, 444), 0.5)
	_draw_env("street_furniture", "street_lamp_lit", Vector2(64, 300), 0.5)
	_draw_env("street_furniture", "street_lamp_lit", Vector2(1204, 452), 0.5)
	_draw_env("street_clutter", "trash_bags", Vector2(700, 300), 0.5)
	_draw_env("street_clutter", "tire", Vector2(1184, 300), 0.5)
	_draw_env("street_clutter", "bench", Vector2(60, 472), 0.5)
	_draw_env("street_clutter", "gas_cylinder", Vector2(1206, 676), 0.5)
	_draw_env("street_clutter", "cart", Vector2(700, 690), 0.5)
	# Subtle road cracks and utility covers.
	for i in range(4):
		draw_line(Vector2(120 + i * 12, 344), Vector2(370 + i * 12, 340), Color(0.03, 0.035, 0.04, 0.16), 3.0)
	for uc in [Vector2(478, 394), Vector2(826, 350)]:
		draw_circle(uc, 9.0, Color(0.07, 0.075, 0.08, 0.55))
		draw_arc(uc, 9.0, 0.0, TAU, 18, Color(0.04, 0.04, 0.045, 0.7), 1.6, true)

func _draw_extra_road(er: Rect2) -> void:
	var atex: Texture2D = CFArt.terrain_tile("asphalt")
	if atex != null:
		draw_texture_rect(atex, er, true)
	else:
		draw_rect(er, Color(0.205, 0.21, 0.225))
	draw_rect(er, Color(0.05, 0.055, 0.06, 0.75), false, 2.0)
	var horiz: bool = er.size.x >= er.size.y
	if horiz:
		draw_line(er.position + Vector2(0, 2.5), Vector2(er.end.x, er.position.y + 2.5), Color(0.62, 0.60, 0.54, 0.16), 1.0)
		draw_line(Vector2(er.position.x, er.end.y - 2.5), er.end - Vector2(0, 2.5), Color(0.62, 0.60, 0.54, 0.16), 1.0)
		if er.size.x > 500.0:
			var dx: float = er.position.x + 50.0
			while dx < er.end.x - 40.0:
				draw_line(Vector2(dx, er.position.y + er.size.y * 0.5), Vector2(dx + 32.0, er.position.y + er.size.y * 0.5), Color(0.60, 0.54, 0.36, 0.30), 2.4)
				dx += 110.0
	else:
		draw_line(er.position + Vector2(2.5, 0), Vector2(er.position.x + 2.5, er.end.y), Color(0.62, 0.60, 0.54, 0.16), 1.0)
		draw_line(Vector2(er.end.x - 2.5, er.position.y), er.end - Vector2(2.5, 0), Color(0.62, 0.60, 0.54, 0.16), 1.0)
		if er.size.y > 500.0:
			var dy: float = er.position.y + 50.0
			while dy < er.end.y - 40.0:
				draw_line(Vector2(er.position.x + er.size.x * 0.5, dy), Vector2(er.position.x + er.size.x * 0.5, dy + 32.0), Color(0.60, 0.54, 0.36, 0.30), 2.4)
				dy += 110.0

func _draw_tree_vector(pos: Vector2, sc: float) -> void:
	draw_circle(pos + Vector2(5, 6) * sc, 34.0 * sc, Color(0.02, 0.025, 0.02, 0.28))
	draw_circle(pos, 32.0 * sc, Color(0.24, 0.34, 0.20))
	draw_circle(pos + Vector2(-9, -9) * sc, 20.0 * sc, Color(0.30, 0.41, 0.24))
	draw_circle(pos + Vector2(8, 6) * sc, 17.0 * sc, Color(0.20, 0.29, 0.17))
	draw_circle(pos, 6.0 * sc, Color(0.42, 0.33, 0.21))

func _draw_env_rot(env_id: String, piece_key: String, pos: Vector2, sc: float, rot: float = 0.0) -> void:
	var piece: Dictionary = CFArt.env_piece(env_id, piece_key)
	if piece.is_empty():
		return
	draw_set_transform(pos, rot, Vector2(sc, sc))
	draw_texture_rect_region(piece["texture"], Rect2(-piece["anchor"], piece["cell"]), piece["region"])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_env(env_id: String, piece_key: String, pos: Vector2, sc: float) -> void:
	_draw_env_rot(env_id, piece_key, pos, sc, 0.0)

func _draw_palm(pos: Vector2, sc: float) -> void:
	# Vector fallback palm, used only when the palms sheet is missing.
	draw_set_transform(pos + Vector2(22, 24) * sc, 0.35, Vector2(1.35, 0.78))
	draw_circle(Vector2.ZERO, 30.0 * sc, Color(0.02, 0.025, 0.02, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(11):
		var ang: float = float(i) * TAU / 11.0 + 0.18
		var dir: Vector2 = Vector2.from_angle(ang)
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var len_f: float = (42.0 + 5.0 * float(i % 3)) * sc
		var tip: Vector2 = pos + dir * len_f
		var mid: Vector2 = pos + dir * len_f * 0.55
		var col: Color = Color(0.16, 0.21, 0.13) if i % 2 == 0 else Color(0.21, 0.25, 0.15)
		draw_colored_polygon(PackedVector2Array([pos, mid + perp * 8.5 * sc, tip, mid - perp * 8.5 * sc]), col)
		draw_line(pos, tip, Color(0.08, 0.11, 0.07, 0.8), 1.2 * sc)
		draw_line(mid, mid + perp * 7.0 * sc + dir * 5.0 * sc, Color(0.07, 0.09, 0.06, 0.6), 1.0)
		draw_line(mid, mid - perp * 7.0 * sc + dir * 5.0 * sc, Color(0.07, 0.09, 0.06, 0.6), 1.0)
	draw_circle(pos, 8.0 * sc, Color(0.24, 0.19, 0.13))
	draw_circle(pos + Vector2(-1.8, -1.8) * sc, 4.2 * sc, Color(0.34, 0.27, 0.18))
	draw_circle(pos + Vector2(-2.8, -2.8) * sc, 1.8 * sc, Color(0.42, 0.34, 0.23))
