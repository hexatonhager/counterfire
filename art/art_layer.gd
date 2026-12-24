class_name CFArt
extends RefCounted
## Central art layer for Counterfire.
## Reads the Counterfire art library manifest (res://art/manifest.json) and the
## game-side additions (res://art/game_manifest.json). Every visible sprite,
## sheet, tile, decal, prop, FX, icon and UI frame goes through this class.
## Missing files return null or an empty dictionary so view layers can fall back
## to their own drawn shapes. World sprites are authored at 32 px/m; the game
## world is 16 px/m, so world art is drawn at ART_SCALE (0.5). UI art is 1:1.

const MANIFEST_PATH: String = "res://art/manifest.json"
const GAME_MANIFEST_PATH: String = "res://art/game_manifest.json"
const ART_ROOT: String = "res://art/"
const ART_SCALE: float = 0.5
const DIR8_NAMES: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const DIR16_NAMES: Array[String] = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]

static var _manifest: Dictionary = {}
static var _game_manifest: Dictionary = {}
static var _loaded: bool = false
static var _cache: Dictionary = {}
static var _sheets: Dictionary = {}
static var _by_id: Dictionary = {}
static var _style_cache: Dictionary = {}

# ---------------------------------------------------------------------------
# Loading
# ---------------------------------------------------------------------------

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_manifest = _read_json(MANIFEST_PATH)
	_game_manifest = _read_json(GAME_MANIFEST_PATH)
	_sheets.clear()
	_by_id.clear()
	var list: Variant = _manifest.get("sheets", [])
	if list is Array:
		for raw in (list as Array):
			if not (raw is Dictionary):
				continue
			var s: Dictionary = raw
			var cat: String = String(s.get("category", ""))
			var sid: String = String(s.get("id", ""))
			if sid == "":
				continue
			_sheets[cat + "/" + sid] = s
			if not _by_id.has(sid):
				_by_id[sid] = s

static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

static func manifest() -> Dictionary:
	_ensure_loaded()
	return _manifest

static func game_manifest() -> Dictionary:
	_ensure_loaded()
	return _game_manifest

static func has_manifest() -> bool:
	return not manifest().is_empty()

static func reload_manifest() -> void:
	_loaded = false
	_manifest = {}
	_game_manifest = {}
	_cache.clear()
	_sheets.clear()
	_by_id.clear()
	_style_cache.clear()

# ---------------------------------------------------------------------------
# Generic lookups
# ---------------------------------------------------------------------------

## Old-style section lookup. "textures" reads the game manifest; any other
## section reads a top-level dictionary of the library manifest if present.
static func entry(section: String, name: String) -> Dictionary:
	if section == "textures":
		var gm: Dictionary = game_manifest()
		var texs: Variant = gm.get("textures", {})
		if texs is Dictionary:
			var e: Variant = (texs as Dictionary).get(name, {})
			return e if e is Dictionary else {}
		return {}
	var m: Dictionary = manifest()
	var sec: Variant = m.get(section, {})
	if sec is Dictionary:
		var e2: Variant = (sec as Dictionary).get(name, {})
		return e2 if e2 is Dictionary else {}
	return {}

static func entry_names(section: String) -> Array:
	if section == "textures":
		var gm: Dictionary = game_manifest()
		var texs: Variant = gm.get("textures", {})
		return (texs as Dictionary).keys() if texs is Dictionary else []
	var m: Dictionary = manifest()
	var sec: Variant = m.get(section, {})
	return (sec as Dictionary).keys() if sec is Dictionary else []

static func _file_exists(path: String) -> bool:
	if path == "":
		return false
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)

static func _load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _cache.has(path):
		return _cache[path]
	var tex: Texture2D = null
	if _file_exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			tex = res as Texture2D
	_cache[path] = tex
	return tex

## Load a texture by old-style section and name (textures/vignette, grain, ground_base).
static func texture(section: String, name: String) -> Texture2D:
	var e: Dictionary = entry(section, name)
	var path: String = String(e.get("file", ""))
	if path == "":
		return null
	return _load_texture(path)

static func texture_entry(section: String, name: String) -> Dictionary:
	return entry(section, name)

static func has_texture(section: String, name: String) -> bool:
	return texture(section, name) != null

## Library sheet entry by category and id (e.g. "soldier", "usa_rifleman:stand").
static func sheet(category: String, id: String) -> Dictionary:
	_ensure_loaded()
	var key: String = category + "/" + id
	if _sheets.has(key):
		return _sheets[key]
	return {}

## Library sheet entry by id only (first match).
static func sheet_by_id(id: String) -> Dictionary:
	_ensure_loaded()
	return _by_id.get(id, {})

static func sheet_texture(category: String, id: String) -> Texture2D:
	var e: Dictionary = sheet(category, id)
	var rel: String = String(e.get("file", ""))
	if rel == "":
		return null
	return _load_texture(ART_ROOT + rel)

static func has_sheet(category: String, id: String) -> bool:
	return sheet_texture(category, id) != null

# ---------------------------------------------------------------------------
# Actors (soldiers): 96x96 cells, anchor (48,48), 8 rows = N..NW clockwise,
# columns = action frames listed per stance in the sheet entry.
# ---------------------------------------------------------------------------

static func actor_sheet(actor_id: String, stance: String) -> Dictionary:
	return sheet("soldier", actor_id + ":" + stance)

static func actor_texture(actor_id: String, stance: String) -> Texture2D:
	return sheet_texture("soldier", actor_id + ":" + stance)

static func actor_action(actor_id: String, stance: String, action: String) -> Dictionary:
	var e: Dictionary = actor_sheet(actor_id, stance)
	var acts: Variant = e.get("actions", {})
	if acts is Dictionary:
		var a: Variant = (acts as Dictionary).get(action, {})
		return a if a is Dictionary else {}
	return {}

static func actor_has_action(actor_id: String, stance: String, action: String) -> bool:
	var a: Dictionary = actor_action(actor_id, stance, action)
	return not a.is_empty() and bool(a.get("available", true))

## Direction index 0..7 clockwise from north (0=N, 2=E, 4=S, 6=W).
static func dir8_row(facing: float) -> int:
	return posmod(int(round((facing + PI * 0.5) / (PI * 0.25))), 8)

static func dir8_name(facing: float) -> String:
	return DIR8_NAMES[dir8_row(facing)]

## Direction index 0..15 clockwise from north (0=N, 4=E, 8=S, 12=W).
static func dir16_col(facing: float) -> int:
	return posmod(int(round((facing + PI * 0.5) / (PI * 0.125))), 16)

static func dir16_name(facing: float) -> String:
	return DIR16_NAMES[dir16_col(facing)]

## Draw-ready actor frame. Returns {} when the sheet, stance or action is missing.
static func actor_frame(actor_id: String, stance: String, action: String, frame: int, facing: float) -> Dictionary:
	var e: Dictionary = actor_sheet(actor_id, stance)
	if e.is_empty():
		return {}
	var a: Dictionary = actor_action(actor_id, stance, action)
	if a.is_empty() or not bool(a.get("available", true)):
		return {}
	var tex: Texture2D = actor_texture(actor_id, stance)
	if tex == null:
		return {}
	var cell_raw: Array = e.get("cell_px", [96, 96])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var cols: int = maxi(1, int(e.get("columns", 1)))
	var rows: int = maxi(1, int(e.get("rows", 8)))
	var start_col: int = int(a.get("start_col", 0))
	var nframes: int = maxi(1, int(a.get("frames", 1)))
	var loop: bool = bool(a.get("loop", false))
	var f: int = posmod(frame, nframes) if loop else clampi(frame, 0, nframes - 1)
	var col: int = clampi(start_col + f, 0, cols - 1)
	var row: int = clampi(dir8_row(facing), 0, rows - 1)
	var anchor_raw: Array = e.get("anchor_px", [48, 48])
	return {
		"texture": tex,
		"region": Rect2(float(col) * cw, float(row) * ch, cw, ch),
		"cell": Vector2(cw, ch),
		"anchor": Vector2(float(anchor_raw[0]), float(anchor_raw[1])),
		"fps": float(a.get("fps", 1)),
		"frames": nframes,
		"loop": loop,
		"action": action,
		"stance": stance,
		"row": row,
		"col": col
	}

## Muzzle offset in cell pixels for a stance and facing, relative to the actor anchor.
static func actor_muzzle(actor_id: String, stance: String, facing: float) -> Vector2:
	# The full stand/crouch/prone muzzle table lives on the stand sheet.
	var e: Dictionary = actor_sheet(actor_id, stance)
	var m: Variant = e.get("muzzle_offsets_px", {})
	if not (m is Dictionary) or (m as Dictionary).is_empty():
		e = actor_sheet(actor_id, "stand")
		m = e.get("muzzle_offsets_px", {})
	if not (m is Dictionary):
		return Vector2.ZERO
	var st: Variant = (m as Dictionary).get(stance, {})
	if not (st is Dictionary):
		return Vector2.ZERO
	var off: Variant = (st as Dictionary).get(dir8_name(facing), [0.0, 0.0])
	if off is Array and (off as Array).size() >= 2:
		return Vector2(float(off[0]), float(off[1]))
	return Vector2.ZERO

# ---------------------------------------------------------------------------
# Vehicles: hull/turret/technical sheets. Cell is square; anchor is the pivot.
# Columns = rotation clockwise from N; rows = state index.
# ---------------------------------------------------------------------------

static func vehicle_sheet(vehicle_id: String, part: String) -> Dictionary:
	var sid: String = vehicle_id + ":" + part if part != "" else vehicle_id
	return sheet("vehicle", sid)

static func vehicle_texture(vehicle_id: String, part: String) -> Texture2D:
	var sid: String = vehicle_id + ":" + part if part != "" else vehicle_id
	return sheet_texture("vehicle", sid)

static func vehicle_state_row(vehicle_id: String, part: String, state_name: String) -> int:
	var e: Dictionary = vehicle_sheet(vehicle_id, part)
	var states: Variant = e.get("states", {})
	if states is Dictionary:
		return int((states as Dictionary).get(state_name, 0))
	return 0

static func vehicle_frame(vehicle_id: String, part: String, state_name: String, facing: float) -> Dictionary:
	var e: Dictionary = vehicle_sheet(vehicle_id, part)
	if e.is_empty():
		return {}
	var tex: Texture2D = vehicle_texture(vehicle_id, part)
	if tex == null:
		return {}
	var cell_raw: Array = e.get("cell_px", [224, 224])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var cols: int = maxi(1, int(e.get("columns", 8)))
	var rows: int = maxi(1, int(e.get("rows", 1)))
	var rot: int = maxi(1, int(e.get("rotations", cols)))
	var col: int = posmod(int(round((facing + PI * 0.5) / (TAU / float(rot)))), rot)
	col = clampi(col, 0, cols - 1)
	var row: int = clampi(vehicle_state_row(vehicle_id, part, state_name), 0, rows - 1)
	var anchor_raw: Array = e.get("anchor_px", [cw * 0.5, ch * 0.5])
	return {
		"texture": tex,
		"region": Rect2(float(col) * cw, float(row) * ch, cw, ch),
		"cell": Vector2(cw, ch),
		"anchor": Vector2(float(anchor_raw[0]), float(anchor_raw[1])),
		"col": col,
		"row": row,
		"rotations": rot
	}

## Turret mount offset in cell pixels, relative to the hull anchor, rotated with the hull.
static func vehicle_mount_offset(vehicle_id: String, part: String, hull_facing: float) -> Vector2:
	var e: Dictionary = vehicle_sheet(vehicle_id, part)
	var table: Variant = e.get("turret_mount_offsets_px", {})
	if not (table is Dictionary) or (table as Dictionary).is_empty():
		return Vector2.ZERO
	var rot: int = maxi(1, int(e.get("rotations", 16)))
	var col: int = posmod(int(round((hull_facing + PI * 0.5) / (TAU / float(rot)))), rot)
	var names: Array[String] = DIR16_NAMES if rot == 16 else DIR8_NAMES
	var off: Variant = (table as Dictionary).get(names[clampi(col, 0, names.size() - 1)], [0.0, 0.0])
	if off is Array and (off as Array).size() >= 2:
		return Vector2(float(off[0]), float(off[1]))
	return Vector2.ZERO

## Muzzle offset in cell pixels, relative to the turret anchor, rotated with the turret.
static func vehicle_muzzle_offset(vehicle_id: String, part: String, turret_facing: float) -> Vector2:
	var e: Dictionary = vehicle_sheet(vehicle_id, part)
	var table: Variant = e.get("muzzle_offsets_px", {})
	if not (table is Dictionary) or (table as Dictionary).is_empty():
		return Vector2.ZERO
	var rot: int = maxi(1, int(e.get("rotations", 16)))
	var col: int = posmod(int(round((turret_facing + PI * 0.5) / (TAU / float(rot)))), rot)
	var names: Array[String] = DIR16_NAMES if rot == 16 else DIR8_NAMES
	var off: Variant = (table as Dictionary).get(names[clampi(col, 0, names.size() - 1)], [0.0, 0.0])
	if off is Array and (off as Array).size() >= 2:
		return Vector2(float(off[0]), float(off[1]))
	return Vector2.ZERO

static func vehicle_crew_texture(vehicle_id: String) -> Texture2D:
	return sheet_texture("vehicle_crew_overlay", vehicle_id + ":crew_overlay")

# ---------------------------------------------------------------------------
# Buildings and environment props
# ---------------------------------------------------------------------------

static func building_sheet(house_id: String) -> Dictionary:
	return sheet("building", house_id + ":roof_states")

## Roof-state frame. States are columns: intact, scarred, damaged, partially_collapsed, ruined.
static func building_frame(house_id: String, state_name: String) -> Dictionary:
	var e: Dictionary = building_sheet(house_id)
	if e.is_empty():
		return {}
	var tex: Texture2D = sheet_texture("building", house_id + ":roof_states")
	if tex == null:
		return {}
	var cell_raw: Array = e.get("cell_px", [448, 400])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var states: Variant = e.get("states", {})
	var idx: int = 0
	if states is Dictionary:
		idx = int((states as Dictionary).get(state_name, 0))
	var cols: int = maxi(1, int(e.get("columns", 5)))
	idx = clampi(idx, 0, cols - 1)
	var anchor_raw: Array = e.get("anchor_px", [cw * 0.5, ch * 0.5])
	return {
		"texture": tex,
		"region": Rect2(float(idx) * cw, 0.0, cw, ch),
		"cell": Vector2(cw, ch),
		"anchor": Vector2(float(anchor_raw[0]), float(anchor_raw[1])),
		"state": state_name,
		"col": idx
	}

## Generated Phase 2 sheet frame (interior furniture kit, ground-cleared overlay).
## Entries live under "generated_sheets" in art/game_manifest.json.
static func generated_frame(sheet_id: String, key: String) -> Dictionary:
	var gm: Dictionary = game_manifest()
	var gs: Variant = gm.get("generated_sheets", {})
	if not (gs is Dictionary):
		return {}
	var e: Variant = (gs as Dictionary).get(sheet_id, {})
	if not (e is Dictionary):
		return {}
	var entry: Dictionary = e
	var keys: Variant = entry.get("keys", [])
	var idx: int = -1
	if keys is Array:
		idx = (keys as Array).find(key)
	if idx < 0:
		return {}
	var tex: Texture2D = _load_texture(String(entry.get("file", "")))
	if tex == null:
		return {}
	var cell_raw: Array = entry.get("cell_px", [96, 96])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var cols: int = maxi(1, int(entry.get("columns", 1)))
	return {
		"texture": tex,
		"region": Rect2(float(idx % cols) * cw, float(idx / cols) * ch, cw, ch),
		"cell": Vector2(cw, ch)
	}

## Environment or kit piece. Returns {texture, region, cell, anchor}.
static func env_piece(env_id: String, piece_key: String) -> Dictionary:
	var e: Dictionary = sheet("building_env", env_id)
	if e.is_empty():
		e = sheet("building_kit", env_id)
	if e.is_empty():
		return {}
	var pieces: Variant = e.get("pieces", {})
	var idx: int = -1
	if pieces is Dictionary:
		idx = int((pieces as Dictionary).get(piece_key, -1))
	elif pieces is Array:
		idx = (pieces as Array).find(piece_key)
	if idx < 0:
		return {}
	var cols: int = maxi(1, int(e.get("columns", 1)))
	var cell_raw: Array = e.get("cell_px", [64, 64])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var col: int = idx % cols
	var row: int = idx / cols
	var anchor_raw: Array = e.get("anchor_px", [cw * 0.5, ch * 0.5])
	var tex: Texture2D = sheet_texture("building_env", env_id)
	if tex == null:
		tex = sheet_texture("building_kit", env_id)
	if tex == null:
		return {}
	return {
		"texture": tex,
		"region": Rect2(float(col) * cw, float(row) * ch, cw, ch),
		"cell": Vector2(cw, ch),
		"anchor": Vector2(float(anchor_raw[0]), float(anchor_raw[1]))
	}

# ---------------------------------------------------------------------------
# Terrain tiles and decals
# ---------------------------------------------------------------------------

static func terrain_tile(tile_name: String) -> Texture2D:
	return sheet_texture("terrain_tile", tile_name)

static func terrain_decal(decal_id: String, frame_key: String = "") -> Dictionary:
	var e: Dictionary = sheet("terrain_decal", decal_id)
	if e.is_empty():
		return {}
	var tex: Texture2D = sheet_texture("terrain_decal", decal_id)
	if tex == null:
		return {}
	var cell_raw: Array = e.get("cell_px", [256, 256])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var frames: Variant = e.get("frames", {})
	var col: int = 0
	if frames is Dictionary and not (frames as Dictionary).is_empty():
		var key: String = frame_key
		if key == "" or not (frames as Dictionary).has(key):
			key = String((frames as Dictionary).keys()[0])
		var fr: Variant = (frames as Dictionary).get(key, {})
		if fr is Dictionary:
			col = int((fr as Dictionary).get("col", 0))
	var cols: int = maxi(1, int(e.get("columns", 1)))
	col = clampi(col, 0, cols - 1)
	var anchor_raw: Array = e.get("anchor_px", [cw * 0.5, ch * 0.5])
	return {
		"texture": tex,
		"region": Rect2(float(col) * cw, 0.0, cw, ch),
		"cell": Vector2(cw, ch),
		"anchor": Vector2(float(anchor_raw[0]), float(anchor_raw[1]))
	}

# ---------------------------------------------------------------------------
# FX sheets
# ---------------------------------------------------------------------------

static func fx_sheet(fx_id: String) -> Dictionary:
	return sheet("fx", fx_id)

static func fx_frame(fx_id: String, frame: int) -> Dictionary:
	var e: Dictionary = fx_sheet(fx_id)
	if e.is_empty():
		return {}
	var tex: Texture2D = sheet_texture("fx", fx_id)
	if tex == null:
		return {}
	var cell_raw: Array = e.get("cell_px", [64, 64])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var cols: int = maxi(1, int(e.get("columns", 1)))
	var rows: int = maxi(1, int(e.get("rows", 1)))
	var nframes: int = maxi(1, int(e.get("frames", cols * rows)))
	var f: int = clampi(frame, 0, nframes - 1)
	var col: int = f % cols
	var row: int = f / cols
	row = clampi(row, 0, rows - 1)
	var anchor_raw: Array = e.get("anchor_px", [cw * 0.5, ch * 0.5])
	return {
		"texture": tex,
		"region": Rect2(float(col) * cw, float(row) * ch, cw, ch),
		"cell": Vector2(cw, ch),
		"anchor": Vector2(float(anchor_raw[0]), float(anchor_raw[1])),
		"fps": float(e.get("fps", 12)),
		"frames": nframes,
		"loop": bool(e.get("loop", false))
	}

# ---------------------------------------------------------------------------
# UI icons, runtime pieces, emblems, weapon sprites
# ---------------------------------------------------------------------------

static func ui_sheet(sheet_id: String) -> Dictionary:
	return sheet("ui_icon_sheet", sheet_id)

## Icon frame from an icon sheet (unit_icons, weapon_icons, order_icons, ...).
static func ui_icon(sheet_id: String, icon_key: String) -> Dictionary:
	var e: Dictionary = ui_sheet(sheet_id)
	if e.is_empty():
		return {}
	var tex: Texture2D = sheet_texture("ui_icon_sheet", sheet_id)
	if tex == null:
		return {}
	var cols: int = maxi(1, int(e.get("columns", 1)))
	var cell_raw: Array = e.get("cell_px", [64, 64])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	var col: int = -1
	var row: int = -1
	var keys: Variant = e.get("keys", [])
	if keys is Array:
		var idx: int = (keys as Array).find(icon_key)
		if idx >= 0:
			col = idx % cols
			row = idx / cols
	if col < 0:
		# rank_medals has no keys array in the library manifest; use the game map.
		var gm: Dictionary = game_manifest()
		var rm: Variant = gm.get("rank_medals", {})
		if rm is Dictionary:
			var ranks: Array = (rm as Dictionary).get("ranks", [])
			var medals: Array = (rm as Dictionary).get("medals", [])
			var ri: int = ranks.find(icon_key)
			var mi: int = medals.find(icon_key)
			if ri >= 0:
				col = ri % cols
				row = ri / cols
			elif mi >= 0:
				col = mi % cols
				row = 1 + mi / cols
	if col < 0:
		return {}
	return {
		"texture": tex,
		"region": Rect2(float(col) * cw, float(row) * ch, cw, ch),
		"cell": Vector2(cw, ch)
	}

## The point a piece is drawn around. A sprite sheet piece names its own anchor,
## and a runtime ui piece has none, so its cell centre is the point. Reading the
## key straight off a runtime piece threw an error on every frame that drew a
## selected soldier, and the ring was lost.
static func ui_anchor(piece: Dictionary) -> Vector2:
	if piece.has("anchor"):
		var a: Variant = piece["anchor"]
		if a is Vector2:
			return a
	var cell: Variant = piece.get("cell", Vector2(64, 64))
	if cell is Vector2:
		return (cell as Vector2) * 0.5
	return Vector2(32, 32)

## Runtime piece (cursors, selection_rings, ui_frames_9slice, status_bars).
static func ui_runtime(piece_key: String, sheet_id: String = "") -> Dictionary:
	var candidates: Array[String] = []
	if sheet_id != "":
		candidates.append(sheet_id)
	else:
		candidates = ["selection_rings", "status_bars", "ui_frames_9slice", "cursors"]
	for sid in candidates:
		var e: Dictionary = sheet("ui_runtime", sid)
		if e.is_empty():
			continue
		var keys: Variant = e.get("keys", [])
		if not (keys is Array):
			continue
		var idx: int = (keys as Array).find(piece_key)
		if idx < 0:
			continue
		var tex: Texture2D = sheet_texture("ui_runtime", sid)
		if tex == null:
			return {}
		var cols: int = maxi(1, int(e.get("columns", 1)))
		var cell_raw: Array = e.get("cell_px", [64, 64])
		var cw: float = float(cell_raw[0])
		var ch: float = float(cell_raw[1])
		var col: int = idx % cols
		var row: int = idx / cols
		var out: Dictionary = {
			"texture": tex,
			"region": Rect2(float(col) * cw, float(row) * ch, cw, ch),
			"cell": Vector2(cw, ch),
			"sheet": sid,
			"key": piece_key
		}
		if e.has("slice_margin_px"):
			out["slice_margin"] = int(e["slice_margin_px"])
		return out
	return {}

## 9-slice StyleBoxTexture for a runtime frame piece (panel_dark, button_normal, ...).
static func ui_frame_style(piece_key: String) -> StyleBoxTexture:
	if _style_cache.has(piece_key):
		return _style_cache[piece_key]
	var p: Dictionary = ui_runtime(piece_key, "ui_frames_9slice")
	if p.is_empty():
		_style_cache[piece_key] = null
		return null
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = p["texture"]
	sb.region_rect = p["region"]
	var m: int = int(p.get("slice_margin", 12))
	sb.texture_margin_left = float(m)
	sb.texture_margin_right = float(m)
	sb.texture_margin_top = float(m)
	sb.texture_margin_bottom = float(m)
	_style_cache[piece_key] = sb
	return sb

static func emblem(faction: String) -> Texture2D:
	var key: String = "emblem_" + faction
	if not _file_exists(ART_ROOT + "ui/emblems/" + key + ".png"):
		return null
	return _load_texture(ART_ROOT + "ui/emblems/" + key + ".png")

static func weapon_icon(weapon_id: String) -> Dictionary:
	var gm: Dictionary = game_manifest()
	var map: Variant = gm.get("weapon_icons", {})
	if not (map is Dictionary):
		return {}
	var pair: Variant = (map as Dictionary).get(weapon_id, [])
	if pair is Array and (pair as Array).size() >= 2:
		return ui_icon(String(pair[0]), String(pair[1]))
	return {}

static func weapon_sprite(sprite_key: String) -> Dictionary:
	var e: Dictionary = sheet("weapon_sprite", "weapons_extra")
	if e.is_empty():
		return {}
	var tex: Texture2D = sheet_texture("weapon_sprite", "weapons_extra")
	if tex == null:
		return {}
	var keys: Variant = e.get("keys", [])
	if not (keys is Array):
		return {}
	var idx: int = (keys as Array).find(sprite_key)
	if idx < 0:
		return {}
	var cols: int = maxi(1, int(e.get("columns", 1)))
	var cell_raw: Array = e.get("cell_px", [96, 96])
	var cw: float = float(cell_raw[0])
	var ch: float = float(cell_raw[1])
	return {
		"texture": tex,
		"region": Rect2(float(idx % cols) * cw, float(idx / cols) * ch, cw, ch),
		"cell": Vector2(cw, ch)
	}

static func cover_prop(kind: String, crushed: bool) -> Dictionary:
	var gm: Dictionary = game_manifest()
	var map: Variant = gm.get("cover_props", {})
	if not (map is Dictionary):
		return {}
	var row: Variant = (map as Dictionary).get(kind, [])
	if not (row is Array) or (row as Array).size() < 2:
		return {}
	var env_id: String = String(row[0])
	var piece_key: String = String(row[2]) if crushed and (row as Array).size() >= 3 else String(row[1])
	return env_piece(env_id, piece_key)

static func actor_for_role(faction: String, role_key: String) -> String:
	var gm: Dictionary = game_manifest()
	var map: Variant = gm.get("actor_roster", {})
	if map is Dictionary:
		var fac: Variant = (map as Dictionary).get(faction, {})
		if fac is Dictionary:
			return String((fac as Dictionary).get(role_key, ""))
	return ""
