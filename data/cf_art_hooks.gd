class_name CFArtHooks
extends RefCounted
## Art hooks for the civilian HUD chip, the deploy picker squad marks and the
## mission-fail banner plate.
##
## Each hook loads the art by name and falls back to a drawn stand-in when the
## art is not on the branch. The art sets are built on their own branches
## (art/cfcivilhud, art/cfcivilmarker, art/cfsquadsheet, art/cfcivfailbanner), so
## the game has to work with any mix of them present or missing.
##
## The plate numbers come from the art set `art/cfcivfailbanner` and its doc
## docs/art-cf-civ-fail-banner.md: an 880 wide plate, 98 tall at font 1.0 and 127
## at font 1.3, a civilian lost mark at 48 in a well, a 26 or 34 px title and a
## 15 or 20 px reason line. The plate art carries the border, the fill, the well,
## the mark and the title. The reason line carries live numbers, so the code
## repaints that one strip of the plate and draws the live line in its place.

## Measured plate fill of the art PNG, so the repainted strip matches it exactly.
const PLATE_FILL: Color = Color(10.0 / 255.0, 13.0 / 255.0, 17.0 / 255.0)
## The 2 px plate border and the reason line, the HUD lost red.
const PLATE_EDGE: Color = Color("#c96a5c")
const COL_TITLE: Color = Color("#f2ebd6")

## Where the plate sits: centred on 30 per cent of the screen height, which is
## above the map the battle shows and clear of the transient banner strip at the
## top of the battle screen (that strip runs from y 56 to y 98).
const PLATE_TOP_FRACTION: float = 0.30
const BANNER_STRIP_BOTTOM: float = 98.0
const PLATE_MARGIN: float = 16.0
const PLATE_GAP_UNDER_STRIP: float = 6.0

## Plate size in art pixels at each font scale.
const PLATE_SIZE: Dictionary = {
	1.0: Vector2(880.0, 98.0),
	1.3: Vector2(880.0, 127.0),
}
## The baked reason line in the plate art, in art pixels from the plate corner.
## The code repaints this strip and draws the live line over it.
const PLATE_LINE_BOX: Dictionary = {
	1.0: Rect2(362.0, 63.0, 224.0, 11.0),
	1.3: Rect2(329.0, 82.0, 297.0, 16.0),
}
const PLATE_TITLE_PX: Dictionary = {1.0: 26, 1.3: 34}
const PLATE_LINE_PX: Dictionary = {1.0: 15, 1.3: 20}
const PLATE_PAD: Dictionary = {1.0: 20.0, 1.3: 26.0}
const PLATE_WELL: Dictionary = {1.0: 56.0, 1.3: 58.0}
const PLATE_TEXT_GAP: Dictionary = {1.0: 14.0, 1.3: 18.0}
const PLATE_MARK_PX: Dictionary = {1.0: 48.0, 1.3: 48.0}
## Distance from the top of the line box to where the glyph ink starts, for the
## condensed regular font: the drawn line lands where the baked one sat.
const LINE_INK_OFFSET: Dictionary = {1.0: 9.0, 1.3: 12.0}

const TITLE_TEXT: String = "MISSION FAILED"

## The fail plate art, the first name that exists wins.
const FAIL_PLATE_ART: Dictionary = {
	1.0: [
		"res://art/cfcivfailbanner/failbanner_1280_font100_m48.png",
		"res://art/cfcivfailbanner/failbanner_1280_font100_m32.png",
	],
	1.3: [
		"res://art/cfcivfailbanner/failbanner_1080_font130_m48.png",
		"res://art/cfcivfailbanner/failbanner_1080_font130_m32.png",
	],
}

## The deploy picker squad marks at 48, by option id.
const SQUAD_MARK_ART: Dictionary = {
	"special_forces": [
		"res://art/cfsquadsheet/marks/special_forces_48.png",
		"res://art/cfsquadsheet/special_forces_48.png",
	],
	"suicide_bomber": [
		"res://art/cfsquadsheet/marks/suicide_bomber_48.png",
		"res://art/cfsquadsheet/suicide_bomber_48.png",
	],
}

## The well colour the art uses behind each squad mark.
const MARK_WELL: Color = Color(16.0 / 255.0, 12.0 / 255.0, 12.0 / 255.0)
const MARK_WELL_PAD: float = 4.0
const MARK_PX: float = 48.0
const MARK_TEXT_INSET: float = 76.0

# ---------------------------------------------------------------------------
# Loading art by name
# ---------------------------------------------------------------------------

## The first texture of these paths that exists, else null. Imported res:// art
## loads through ResourceLoader; a plain PNG on disk loads as an image, so the
## lookup also works for art that is not imported yet.
static func load_texture(paths: Array) -> Texture2D:
	for p in paths:
		var path: String = String(p)
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res is Texture2D:
				return res as Texture2D
		elif FileAccess.file_exists(path):
			var img: Image = Image.load_from_file(path)
			if img != null and not img.is_empty():
				return ImageTexture.create_from_image(img)
	return null

## The first name the hook tries, whether it loaded or not.
static func first_path(paths: Array) -> String:
	return "" if paths.is_empty() else String(paths[0])

static func scale_for(vp: Vector2) -> float:
	return CFCivHud.font_scale(vp)

# ---------------------------------------------------------------------------
# Fail plate layout
# ---------------------------------------------------------------------------

## Art pixels shrink to fit a narrow screen, and never grow past 1.
static func plate_fit(vp: Vector2, scale: float) -> float:
	var size: Vector2 = Vector2(PLATE_SIZE[scale])
	var room: float = maxf(120.0, vp.x - 2.0 * PLATE_MARGIN)
	var fit: float = minf(1.0, room / size.x)
	if vp.y > 0.0:
		# Keep the plate above the bottom edge and under the banner strip.
		var room_h: float = maxf(60.0, vp.y - BANNER_STRIP_BOTTOM - PLATE_GAP_UNDER_STRIP - 8.0)
		fit = minf(fit, room_h / size.y)
	return maxf(0.35, fit)

static func plate_size(vp: Vector2, scale: float) -> Vector2:
	return Vector2(PLATE_SIZE[scale]) * plate_fit(vp, scale)

## Centred across the screen, on 30 per cent of the height, and never on the
## transient banner strip or off the bottom edge.
static func plate_rect(vp: Vector2, scale: float) -> Rect2:
	var s: Vector2 = plate_size(vp, scale)
	var y: float = vp.y * PLATE_TOP_FRACTION - s.y * 0.5
	y = maxf(y, BANNER_STRIP_BOTTOM + PLATE_GAP_UNDER_STRIP)
	y = minf(y, maxf(BANNER_STRIP_BOTTOM + PLATE_GAP_UNDER_STRIP, vp.y - s.y - 8.0))
	return Rect2((vp.x - s.x) * 0.5, y, s.x, s.y)

## Where the live reason line goes, in screen pixels.
static func reason_rect(vp: Vector2, scale: float) -> Rect2:
	var plate: Rect2 = plate_rect(vp, scale)
	var fit: float = plate_fit(vp, scale)
	var box: Rect2 = PLATE_LINE_BOX[scale]
	return Rect2(plate.position + box.position * fit, box.size * fit)

## The strip of the plate art the code repaints before it draws the live line:
## the baked reason row, from just under the title to the foot of the text,
## and never over the plate border.
static func repaint_rect(vp: Vector2, scale: float) -> Rect2:
	var plate: Rect2 = plate_rect(vp, scale)
	var fit: float = plate_fit(vp, scale)
	var box: Rect2 = PLATE_LINE_BOX[scale]
	var x: float = plate.position.x + box.position.x * fit - 5.0 * fit
	var y: float = plate.position.y + box.position.y * fit - 6.0 * fit
	var right: float = plate.end.x - (PLATE_PAD[scale] - 4.0) * fit
	var bottom: float = plate.position.y + box.position.y * fit + box.size.y * fit + 12.0 * fit
	return Rect2(x, y, maxf(20.0, right - x), maxf(6.0, bottom - y))

## The one reason line, in plain words, with the live count and the limit.
static func reason_line(dead: int, limit: int) -> String:
	return "TOO MANY CIVILIANS DIED  ·  %d LOST, LIMIT %d" % [maxi(0, dead), maxi(0, limit)]

# ---------------------------------------------------------------------------
# Drawing the fail plate
# ---------------------------------------------------------------------------

## Draw the fail plate. Returns a small report of what it drew:
## {"name": the first art name it tried, "loaded": bool, "drew": "art" or "drawn",
##  "plate": Rect2, "reason": Rect2}.
static func draw_fail_plate(ci: CanvasItem, vp: Vector2, dead: int, limit: int) -> Dictionary:
	var scale: float = scale_for(vp)
	var plate: Rect2 = plate_rect(vp, scale)
	var reason_r: Rect2 = reason_rect(vp, scale)
	var paths: Array = FAIL_PLATE_ART[scale]
	var tex: Texture2D = load_texture(paths)
	var line: String = reason_line(dead, limit)
	var node_scale: float = plate_fit(vp, scale)
	if tex != null:
		ci.draw_texture_rect(tex, plate, false)
		# The plate art carries sample numbers, so repaint that one strip in the
		# plate fill and draw the live line where the baked one sat.
		ci.draw_rect(repaint_rect(vp, scale), PLATE_FILL)
		_draw_line_text(ci, reason_r, scale, node_scale, line)
		return {"name": first_path(paths), "loaded": true, "drew": "art", "plate": plate, "reason": reason_r}
	# Drawn stand-in: the same plate, well, mark, title and reason line.
	ci.draw_rect(plate, PLATE_FILL)
	ci.draw_rect(plate, PLATE_EDGE, false, 2.0)
	var pad: float = PLATE_PAD[scale] * node_scale
	var well: float = PLATE_WELL[scale] * node_scale
	var gap: float = PLATE_TEXT_GAP[scale] * node_scale
	var mark: float = PLATE_MARK_PX[scale] * node_scale
	var inner_h: float = plate.size.y - 2.0 * pad
	var well_r: Rect2 = Rect2(plate.position.x + pad, plate.position.y + (plate.size.y - well) * 0.5, well, well)
	ci.draw_rect(well_r, MARK_WELL)
	CFCivHud.draw_mark(ci, well_r.get_center(), CFCivHud.STATE_LOST, PLATE_EDGE)
	var title_px: int = maxi(10, int(round(float(PLATE_TITLE_PX[scale]) * node_scale)))
	var line_px: int = maxi(8, int(round(float(PLATE_LINE_PX[scale]) * node_scale)))
	var tx: float = well_r.end.x + gap
	var text_w: float = plate.end.x - pad - tx
	var title_h: float = CFTheme.F_COND_BOLD.get_height(title_px)
	var line_h: float = CFTheme.F_COND.get_height(line_px)
	var top: float = plate.position.y + (inner_h - (title_h + 6.0 * node_scale + line_h)) * 0.5
	CFTheme.text(ci, CFTheme.F_COND_BOLD, Vector2(tx, top), TITLE_TEXT, title_px, COL_TITLE, HORIZONTAL_ALIGNMENT_LEFT, text_w)
	CFTheme.text(ci, CFTheme.F_COND, Vector2(tx, top + title_h + 6.0 * node_scale), line, line_px, PLATE_EDGE, HORIZONTAL_ALIGNMENT_LEFT, text_w)
	return {"name": first_path(paths), "loaded": false, "drew": "drawn", "plate": plate, "reason": Rect2(Vector2(tx, top + title_h + 6.0 * node_scale), Vector2(text_w, line_h))}

## Draw the live reason line centred on the baked line box, so it lands where
## the art set it and stays inside the plate.
static func _draw_line_text(ci: CanvasItem, r: Rect2, scale: float, node_scale: float, line: String) -> void:
	var px: int = maxi(8, int(round(float(PLATE_LINE_PX[scale]) * node_scale)))
	var h: float = CFTheme.F_COND.get_height(px)
	var box_center: float = r.position.y + r.size.y * 0.5 + float(LINE_INK_OFFSET[scale]) * node_scale * 0.5
	CFTheme.text(ci, CFTheme.F_COND, Vector2(r.position.x, box_center - h * 0.5), line, px, PLATE_EDGE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x)

# ---------------------------------------------------------------------------
# Deploy picker squad marks
# ---------------------------------------------------------------------------

static func squad_mark_paths(option_id: String) -> Array:
	return SQUAD_MARK_ART.get(option_id, [])

static func is_squad_mark(option_id: String) -> bool:
	return SQUAD_MARK_ART.has(option_id)

static func load_squad_mark(option_id: String) -> Texture2D:
	return load_texture(squad_mark_paths(option_id))

## Draw the mark and its well at the left of a picker row. Returns the x inset
## that the row text moves right by: the well plus a gap, or 0 when this option
## has no mark.
static func draw_squad_mark(ci: CanvasItem, row: Rect2, option_id: String) -> float:
	if not is_squad_mark(option_id):
		return 0.0
	var well: float = MARK_PX + 2.0 * MARK_WELL_PAD
	if row.size.y < well + 6.0 or row.size.x < well + 90.0:
		return 0.0
	var well_r: Rect2 = Rect2(row.position.x + 10.0, row.position.y + (row.size.y - well) * 0.5, well, well)
	ci.draw_rect(well_r, MARK_WELL)
	var tex: Texture2D = load_squad_mark(option_id)
	var mark_r: Rect2 = Rect2(well_r.position + Vector2(MARK_WELL_PAD, MARK_WELL_PAD), Vector2(MARK_PX, MARK_PX))
	if tex != null:
		ci.draw_texture_rect(tex, mark_r, false)
	else:
		_draw_squad_stand_in(ci, mark_r, option_id)
	return MARK_TEXT_INSET

## Drawn stand-in for a missing squad mark: two chevrons for the special forces
## and a charge block with a fuse line for the suicide bomber.
static func _draw_squad_stand_in(ci: CanvasItem, r: Rect2, option_id: String) -> void:
	var ink: Color = COL_TITLE
	if option_id == "suicide_bomber":
		var body: Rect2 = Rect2(r.position + Vector2(r.size.x * 0.22, r.size.y * 0.42), Vector2(r.size.x * 0.56, r.size.y * 0.44))
		ci.draw_rect(body, Color("#d8b25f"))
		ci.draw_line(Vector2(body.end.x - 4.0, body.position.y), Vector2(r.position.x + r.size.x * 0.82, r.position.y + r.size.y * 0.14), ink, 3.0, true)
		return
	var w: float = r.size.x * 0.62
	var x0: float = r.position.x + (r.size.x - w) * 0.5
	for i in range(2):
		var y: float = r.position.y + r.size.y * (0.34 + 0.26 * float(i))
		ci.draw_line(Vector2(x0, y + r.size.y * 0.16), Vector2(x0 + w * 0.5, y), ink, 5.0, true)
		ci.draw_line(Vector2(x0 + w * 0.5, y), Vector2(x0 + w, y + r.size.y * 0.16), ink, 5.0, true)

# ---------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------

## What each hook tries and whether the art is on this branch. The doc and the
## tests read this.
static func hook_report(vp: Vector2 = Vector2(1280, 720)) -> Array:
	var scale: float = scale_for(vp)
	var out: Array = []
	var plate_paths: Array = FAIL_PLATE_ART[scale]
	out.append({"hook": "fail plate", "name": first_path(plate_paths), "loaded": load_texture(plate_paths) != null})
	out.append({"hook": "civilian chip mark", "name": CFCivHud.first_path(CFCivHud.mark_paths(CFCivHud.STATE_LIVE)), "loaded": CFCivHud.load_mark(CFCivHud.STATE_LIVE) != null})
	for id in SQUAD_MARK_ART.keys():
		out.append({"hook": "squad mark " + String(id), "name": first_path(SQUAD_MARK_ART[id]), "loaded": load_squad_mark(String(id)) != null})
	return out
