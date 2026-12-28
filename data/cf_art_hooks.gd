class_name CFArtHooks
extends RefCounted
## Art hooks for the civilian HUD chip, the deploy picker squad marks, the
## mission-fail banner plate and the mission-safe civilian plate.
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

## The win-side plate art, the first name that exists wins. The title is baked
## into the plate, so the all-kept and some-kept sets are separate files: the
## live line is the only row the code repaints.
const SAFE_PLATE_ART: Dictionary = {
	1.0: {
		"all": [
			"res://art/cfcivsafebanner/safebanner_1280_font100.png",
			"res://art/cfcivsafebanner/safebanner_1280_font100_allkept_m32.png",
		],
		"some": [
			"res://art/cfcivsafebanner/safebanner_1280_font100_somekept_m48.png",
			"res://art/cfcivsafebanner/safebanner_1280_font100_somekept_m32.png",
		],
	},
	1.3: {
		"all": [
			"res://art/cfcivsafebanner/safebanner_1080_font130.png",
			"res://art/cfcivsafebanner/safebanner_1080_font130_allkept_m32.png",
		],
		"some": [
			"res://art/cfcivsafebanner/safebanner_1080_font130_somekept_m48.png",
			"res://art/cfcivsafebanner/safebanner_1080_font130_somekept_m32.png",
		],
	},
}

## The safe plate carries its own quiet colours: a green-amber edge, a green live
## line and a green-dark well. No red anywhere. The fill is the one the art set
## baked, so a repaint of the live line cannot show as a patch.
const SAFE_FILL: Color = Color(0.05, 0.062, 0.08, 0.965)
const SAFE_EDGE: Color = Color(150.0 / 255.0, 161.0 / 255.0, 115.0 / 255.0)
const SAFE_LINE: Color = Color("#8aa37a")
const SAFE_WELL: Color = Color(14.0 / 255.0, 16.0 / 255.0, 12.0 / 255.0)
const SAFE_TITLE_ALL: String = "NO CIVILIANS LOST"
const SAFE_TITLE_SOME: String = "CIVILIANS KEPT"

## The deploy picker squad marks, keyed by side plus option id for the squad
## and leader slots, and by option id for the two special squads and the armour
## slot. special_forces and suicide_bomber carry the squad sheet mark first and
## the old flat path after it. Each card mark is a 48 canvas px box in a 56 well,
## which is 72 device px on the 1.5x phone. Every mark carries a 72 px file after
## the 48 px file, so the 1.5x stretch draws the 72 file 1:1 and the 1.0x stretch
## keeps the 48 file: never upscale. The 32 px files stay on the branch but no
## hook names them.
const SQUAD_MARK_ART: Dictionary = {
	"special_forces": [
		"res://art/cfsquadsheet/marks/special_forces_48.png",
		"res://art/cfsquadsheet/marks/special_forces_72.png",
		"res://art/cfsquadsheet/special_forces_48.png",
	],
	"suicide_bomber": [
		"res://art/cfsquadsheet/marks/suicide_bomber_48.png",
		"res://art/cfsquadsheet/marks/suicide_bomber_72.png",
		"res://art/cfsquadsheet/suicide_bomber_48.png",
	],
	"us_rifle": [
		"res://art/cfsquadsheet/slots/us_rifle_48.png",
		"res://art/cfsquadsheet/slots/us_rifle_72.png",
	],
	"us_assault": [
		"res://art/cfsquadsheet/slots/us_assault_48.png",
		"res://art/cfsquadsheet/slots/us_assault_72.png",
	],
	"us_heavy": [
		"res://art/cfsquadsheet/slots/us_heavy_48.png",
		"res://art/cfsquadsheet/slots/us_heavy_72.png",
	],
	"us_recon": [
		"res://art/cfsquadsheet/slots/us_recon_48.png",
		"res://art/cfsquadsheet/slots/us_recon_72.png",
	],
	"us_at": [
		"res://art/cfsquadsheet/slots/us_at_48.png",
		"res://art/cfsquadsheet/slots/us_at_72.png",
	],
	"ins_rifle": [
		"res://art/cfsquadsheet/slots/ins_rifle_48.png",
		"res://art/cfsquadsheet/slots/ins_rifle_72.png",
	],
	"ins_assault": [
		"res://art/cfsquadsheet/slots/ins_assault_48.png",
		"res://art/cfsquadsheet/slots/ins_assault_72.png",
	],
	"ins_heavy": [
		"res://art/cfsquadsheet/slots/ins_heavy_48.png",
		"res://art/cfsquadsheet/slots/ins_heavy_72.png",
	],
	"ins_recon": [
		"res://art/cfsquadsheet/slots/ins_recon_48.png",
		"res://art/cfsquadsheet/slots/ins_recon_72.png",
	],
	"ins_at": [
		"res://art/cfsquadsheet/slots/ins_at_48.png",
		"res://art/cfsquadsheet/slots/ins_at_72.png",
	],
	"leader_rifle": [
		"res://art/cfsquadsheet/slots/leader_rifle_48.png",
		"res://art/cfsquadsheet/slots/leader_rifle_72.png",
	],
	"leader_assault": [
		"res://art/cfsquadsheet/slots/leader_assault_48.png",
		"res://art/cfsquadsheet/slots/leader_assault_72.png",
	],
	"leader_heavy": [
		"res://art/cfsquadsheet/slots/leader_heavy_48.png",
		"res://art/cfsquadsheet/slots/leader_heavy_72.png",
	],
	"leader_marksman": [
		"res://art/cfsquadsheet/slots/leader_marksman_48.png",
		"res://art/cfsquadsheet/slots/leader_marksman_72.png",
	],
	"mrap": [
		"res://art/cfsquadsheet/marks/mrap_48.png",
		"res://art/cfsquadsheet/marks/mrap_72.png",
	],
	"light_armour": [
		"res://art/cfsquadsheet/marks/light_armour_48.png",
		"res://art/cfsquadsheet/marks/light_armour_72.png",
	],
}

## The two accepted squad badges, cut down once from the 512 px masters on
## release art-preview-cf-badges512 (sheet cf_squad_badges512.png). The picker
## draws a mark at 48 canvas px in its 56 well, which is 72 device px on the
## 1.5x phone, so each badge ships as a 48 and a 72 file and never upscales.
## Both files keep the master's alpha orange, #FF9E38, so the white tint draws
## it as it was drawn. These are the drawn mark for a special squad: a badge on
## the picker row and beside the roster readout. SQUAD_MARK_ART stays as the
## fallback, so a branch without the badge files still draws a mark.
const SQUAD_BADGE_ART: Dictionary = {
	"special_forces": [
		"res://art/cfsquadbadges/special_forces_48.png",
		"res://art/cfsquadbadges/special_forces_72.png",
	],
	"suicide_bomber": [
		"res://art/cfsquadbadges/suicide_bomber_48.png",
		"res://art/cfsquadbadges/suicide_bomber_72.png",
	],
}

## Modern faction squad marks (soviet, halberd, china, nato), kept out of the
## pinned SQUAD_MARK_ART table. 48 px first, 32 px second.
const FACTION_MARK_ART: Dictionary = {
	"halberd_team": ["res://art/cfsquadmarks_factions/halberd_team_48.png", "res://art/cfsquadmarks_factions/halberd_team_32.png"],
	"halberd_assault": ["res://art/cfsquadmarks_factions/halberd_assault_48.png", "res://art/cfsquadmarks_factions/halberd_assault_32.png"],
	"sov_rifle": ["res://art/cfsquadmarks_factions/sov_rifle_48.png", "res://art/cfsquadmarks_factions/sov_rifle_32.png"],
	"sov_assault": ["res://art/cfsquadmarks_factions/sov_assault_48.png", "res://art/cfsquadmarks_factions/sov_assault_32.png"],
	"sov_heavy": ["res://art/cfsquadmarks_factions/sov_heavy_48.png", "res://art/cfsquadmarks_factions/sov_heavy_32.png"],
	"sov_recon": ["res://art/cfsquadmarks_factions/sov_recon_48.png", "res://art/cfsquadmarks_factions/sov_recon_32.png"],
	"sov_at": ["res://art/cfsquadmarks_factions/sov_at_48.png", "res://art/cfsquadmarks_factions/sov_at_32.png"],
	"pla_rifle": ["res://art/cfsquadmarks_factions/pla_rifle_48.png", "res://art/cfsquadmarks_factions/pla_rifle_32.png"],
	"pla_assault": ["res://art/cfsquadmarks_factions/pla_assault_48.png", "res://art/cfsquadmarks_factions/pla_assault_32.png"],
	"pla_heavy": ["res://art/cfsquadmarks_factions/pla_heavy_48.png", "res://art/cfsquadmarks_factions/pla_heavy_32.png"],
	"pla_recon": ["res://art/cfsquadmarks_factions/pla_recon_48.png", "res://art/cfsquadmarks_factions/pla_recon_32.png"],
	"pla_at": ["res://art/cfsquadmarks_factions/pla_at_48.png", "res://art/cfsquadmarks_factions/pla_at_32.png"],
	"nato_rifle": ["res://art/cfsquadmarks_factions/nato_rifle_48.png", "res://art/cfsquadmarks_factions/nato_rifle_32.png"],
	"nato_assault": ["res://art/cfsquadmarks_factions/nato_assault_48.png", "res://art/cfsquadmarks_factions/nato_assault_32.png"],
	"nato_heavy": ["res://art/cfsquadmarks_factions/nato_heavy_48.png", "res://art/cfsquadmarks_factions/nato_heavy_32.png"],
	"nato_recon": ["res://art/cfsquadmarks_factions/nato_recon_48.png", "res://art/cfsquadmarks_factions/nato_recon_32.png"],
	"nato_at": ["res://art/cfsquadmarks_factions/nato_at_48.png", "res://art/cfsquadmarks_factions/nato_at_32.png"],
}

## The colour code for the six factions, applied as a modulate on the faction
## mark. The mark ink is one flat white now, so the tint comes out exactly this
## hex and not a product: white ink under a multiply tint is the tint itself.
## us_army and insurgent read their marks out of SQUAD_MARK_ART, which stays
## amber, so their two rows are the code the record keeps for them.
const FACTION_MARK_TINT: Dictionary = {
	"us_army": "#f0b64a",
	"nato": "#9ed36a",
	"soviet": "#e2603c",
	"china": "#4fd6b0",
	"halberd": "#8fb0e8",
	"insurgent": "#d8d4c8",
}

## Rocket FX sheets by hook name. gameplay-dev matched launcher speeds to the
## original, so rockets are faster and some steer; each effect is found by name
## here and the view draws it with CFArt.fx_frame().
const ROCKET_FX_ART: Dictionary = {
	"rocket_smoke_trail": ["res://art/fx/rocket_smoke_trail.png"],
	"rocket_steer_trail": ["res://art/fx/rocket_steer_trail.png"],
	"rocket_backblast": ["res://art/fx/rocket_backblast.png"],
	"rocket_arming_flash": ["res://art/fx/rocket_arming_flash.png"],
	"rocket_impact_small": ["res://art/fx/rocket_impact_small.png"],
	"rocket_impact_medium": ["res://art/fx/rocket_impact_medium.png"],
	"rocket_impact_wall": ["res://art/fx/rocket_impact_wall.png"],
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
##  "plate": Rect2, "reason": Rect2, "line": String}.
## line is the live line the plate carries; the empty string takes the plain
## reason line with the count and the limit.
static func draw_fail_plate(ci: CanvasItem, vp: Vector2, dead: int, limit: int, line: String = "") -> Dictionary:
	var scale: float = scale_for(vp)
	var paths: Array = FAIL_PLATE_ART[scale]
	if line == "":
		line = reason_line(dead, limit)
	var out: Dictionary = _draw_plate(ci, vp, scale, paths, PLATE_FILL, PLATE_EDGE, MARK_WELL, TITLE_TEXT, COL_TITLE, line, PLATE_EDGE, CFCivHud.STATE_LOST)
	out["line"] = line
	return out

## Draw the win-side plate: the mission ended, the mission has civilians and none
## were lost. Same plate, same place and the same repaint row as the fail plate,
## in the quiet green-amber colours of the art set. Returns a report like the fail
## plate one, plus "state" and "line": "none" when the plate stays hidden.
static func draw_safe_plate(ci: CanvasItem, vp: Vector2, total: int, dead: int) -> Dictionary:
	var state: String = safe_state(total, dead)
	if state == "none":
		return {"name": "", "loaded": false, "drew": "none", "plate": Rect2(), "reason": Rect2(), "state": state, "line": ""}
	var scale: float = scale_for(vp)
	var paths: Array = safe_plate_paths(scale, state == "all")
	var title: String = SAFE_TITLE_ALL if state == "all" else SAFE_TITLE_SOME
	var line: String = safe_line(total, dead)
	var out: Dictionary = _draw_plate(ci, vp, scale, paths, SAFE_FILL, SAFE_EDGE, SAFE_WELL, title, COL_TITLE, line, SAFE_LINE, CFCivHud.STATE_LIVE)
	out["state"] = state
	out["line"] = line
	return out

## The plate either draws from its art and repaints only the live line, or draws
## the whole plate in code with the same geometry and colours.
static func _draw_plate(ci: CanvasItem, vp: Vector2, scale: float, paths: Array, fill: Color, edge: Color, well_col: Color, title: String, title_col: Color, line: String, line_col: Color, mark_state: String) -> Dictionary:
	var plate: Rect2 = plate_rect(vp, scale)
	var reason_r: Rect2 = reason_rect(vp, scale)
	var tex: Texture2D = load_texture(paths)
	var node_scale: float = plate_fit(vp, scale)
	if tex != null:
		ci.draw_texture_rect(tex, plate, false)
		# The plate art carries sample numbers, so repaint that one strip in the
		# plate fill and draw the live line where the baked one sat.
		ci.draw_rect(repaint_rect(vp, scale), fill)
		_draw_line_text(ci, reason_r, scale, node_scale, line, line_col)
		return {"name": first_path(paths), "loaded": true, "drew": "art", "plate": plate, "reason": reason_r}
	# Drawn stand-in: the same plate, well, mark, title and live line.
	ci.draw_rect(plate, fill)
	ci.draw_rect(plate, edge, false, 2.0)
	var pad: float = PLATE_PAD[scale] * node_scale
	var well: float = PLATE_WELL[scale] * node_scale
	var gap: float = PLATE_TEXT_GAP[scale] * node_scale
	var inner_h: float = plate.size.y - 2.0 * pad
	var well_r: Rect2 = Rect2(plate.position.x + pad, plate.position.y + (plate.size.y - well) * 0.5, well, well)
	ci.draw_rect(well_r, well_col)
	CFCivHud.draw_mark(ci, well_r.get_center(), mark_state, edge)
	var title_px: int = maxi(10, int(round(float(PLATE_TITLE_PX[scale]) * node_scale)))
	var line_px: int = maxi(8, int(round(float(PLATE_LINE_PX[scale]) * node_scale)))
	var tx: float = well_r.end.x + gap
	var text_w: float = plate.end.x - pad - tx
	var title_h: float = CFTheme.F_COND_BOLD.get_height(title_px)
	var line_h: float = CFTheme.F_COND.get_height(line_px)
	var top: float = plate.position.y + (inner_h - (title_h + 6.0 * node_scale + line_h)) * 0.5
	CFTheme.text(ci, CFTheme.F_COND_BOLD, Vector2(tx, top), title, title_px, title_col, HORIZONTAL_ALIGNMENT_LEFT, text_w)
	CFTheme.text(ci, CFTheme.F_COND, Vector2(tx, top + title_h + 6.0 * node_scale), line, line_px, line_col, HORIZONTAL_ALIGNMENT_LEFT, text_w)
	return {"name": first_path(paths), "loaded": false, "drew": "drawn", "plate": plate, "reason": Rect2(Vector2(tx, top + title_h + 6.0 * node_scale), Vector2(text_w, line_h))}

## Draw the live line centred on the baked line box, so it lands where the art
## set it and stays inside the plate.
static func _draw_line_text(ci: CanvasItem, r: Rect2, scale: float, node_scale: float, line: String, col: Color = PLATE_EDGE) -> void:
	var px: int = maxi(8, int(round(float(PLATE_LINE_PX[scale]) * node_scale)))
	var h: float = CFTheme.F_COND.get_height(px)
	var box_center: float = r.position.y + r.size.y * 0.5 + float(LINE_INK_OFFSET[scale]) * node_scale * 0.5
	CFTheme.text(ci, CFTheme.F_COND, Vector2(r.position.x, box_center - h * 0.5), line, px, col, HORIZONTAL_ALIGNMENT_LEFT, r.size.x)

# ---------------------------------------------------------------------------
# Safe plate rules
# ---------------------------------------------------------------------------

## "none" when the mission has no civilians or any were lost, "all" when none
## were lost, "some" when the mission kept the civilians under the limit but the
## plate is shown by the end screen only for the all-kept case. The end screen
## asks for "all"; "some" keeps the art set and the drawn title ready for a
## mission that ends with lost civilians that stay under the limit.
static func safe_state(total: int, dead: int) -> String:
	if total <= 0:
		return "none"
	if dead <= 0:
		return "all"
	return "some"

## The plate shows only when the mission has civilians and none were lost.
static func safe_visible(total: int, dead: int) -> bool:
	return total > 0 and dead <= 0

## The live line: the saved count and the civilians the mission started with.
static func safe_line(total: int, dead: int) -> String:
	var t: int = maxi(0, total)
	return "%d SAVED OF %d ALLOWED" % [maxi(0, t - maxi(0, dead)), t]

## The art names for this font scale and state, first name first.
static func safe_plate_paths(scale: float, all_kept: bool) -> Array:
	var set: Dictionary = SAFE_PLATE_ART.get(scale, SAFE_PLATE_ART[1.0])
	return set["all"] if all_kept else set["some"]

# ---------------------------------------------------------------------------
# Deploy picker squad marks
# ---------------------------------------------------------------------------

## The side token for a mark key: "us" or "ins". -1 or an unknown side gives
## the empty string.
static func _mark_side_token(side: Variant) -> String:
	if side is int or side is float:
		var n: int = int(side)
		if n == CF.Team.US:
			return "us"
		if n == CF.Team.INS:
			return "ins"
		return ""
	if side is String:
		var s: String = String(side).to_lower()
		if s == "us" or s == "usa":
			return "us"
		if s == "ins" or s == "insurgent" or s == "insurgents":
			return "ins"
	return ""

## The table key for a side and an option id. special_forces, suicide_bomber,
## mrap, light_armour and an already side-keyed id resolve by option id alone.
## The five squad kinds take the side prefix, and the four leader ids keep their
## leader_* key for both sides.
static func squad_mark_key(option_id: String, side: Variant = -1, faction_id: String = "") -> String:
	if SQUAD_MARK_ART.has(option_id):
		return option_id
	if CFFactions.is_modern(faction_id):
		var ft: String = String({"soviet": "sov", "china": "pla", "nato": "nato"}.get(faction_id, ""))
		if ft != "":
			var fkey: String = ft + "_" + option_id
			if FACTION_MARK_ART.has(fkey):
				return fkey
	var sk: String = _mark_side_token(side)
	if sk != "":
		var keyed: String = sk + "_" + option_id
		if SQUAD_MARK_ART.has(keyed):
			return keyed
	return ""

## The screen stretch the picker canvas runs at: 1.5 on the 2400 x 1080 phone
## landscape canvas, 1.0 on the desktop canvas.
static func squad_mark_stretch(vp: Vector2) -> float:
	if vp.x <= 0.0 or vp.y <= 0.0:
		return 1.0
	if vp.x >= 1400.0 and vp.x / maxf(vp.y, 1.0) >= 1.95:
		return 1.5
	return 1.0

static func mark_stretch(vp: Vector2) -> float:
	return squad_mark_stretch(vp)

static func _stretch_value(stretch: Variant) -> float:
	if stretch is Vector2:
		return squad_mark_stretch(stretch)
	if stretch is bool:
		return 1.5 if bool(stretch) else 1.0
	if stretch is int or stretch is float:
		return float(stretch)
	return 1.0

## The 72 px file comes first at the phone stretch when the table carries one.
## Never upscale: mrap and light_armour use their 72 px file at 1.5x and their
## 48 px file at 1.0x.
static func _mark_paths_for_stretch(paths: Array, stretch: float) -> Array:
	if stretch < 1.5:
		return paths
	for p in paths:
		if String(p).contains("_72.png"):
			var out: Array = [p]
			for q in paths:
				if q != p:
					out.append(q)
			return out
	return paths

static func squad_mark_paths(option_id: String, side: Variant = -1, stretch: Variant = 1.0, faction_id: String = "") -> Array:
	var key: String = squad_mark_key(option_id, side, faction_id)
	if key == "":
		return []
	var table: Dictionary = SQUAD_MARK_ART if SQUAD_MARK_ART.has(key) else FACTION_MARK_ART
	return _mark_paths_for_stretch(table.get(key, []), _stretch_value(stretch))

## A faction mark by its table key. The 48 px file is first and no 72 px file
## exists, so a faction mark draws 1:1 at both stretches.
static func faction_mark_paths(faction_key: String, stretch: Variant = 1.0) -> Array:
	return _mark_paths_for_stretch(FACTION_MARK_ART.get(faction_key, []), _stretch_value(stretch))

static func load_faction_mark(faction_key: String, stretch: Variant = 1.0) -> Texture2D:
	return load_texture(faction_mark_paths(faction_key, stretch))

## The draw colour for one mark key: the faction's own hex for the seventeen
## faction marks, and plain white for every other mark, which keeps the amber
## ink of SQUAD_MARK_ART as it was drawn.
static func faction_mark_tint(key: String) -> Color:
	if not FACTION_MARK_ART.has(key):
		return Color.WHITE
	var fac: String = "halberd"
	if not key.begins_with("halberd_"):
		fac = String({"sov": "soviet", "pla": "china", "nato": "nato"}.get(String(key).split("_")[0], ""))
	return Color(String(FACTION_MARK_TINT.get(fac, "#ffffff")))

static func is_squad_mark(option_id: String, side: Variant = -1, faction_id: String = "") -> bool:
	return squad_mark_key(option_id, side, faction_id) != ""

static func load_squad_mark(option_id: String, side: Variant = -1, stretch: Variant = 1.0, faction_id: String = "") -> Texture2D:
	return load_texture(squad_mark_paths(option_id, side, stretch, faction_id))

## True when this squad has an accepted badge. Only the two special squads do.
static func has_squad_badge(option_id: String, side: Variant = -1, faction_id: String = "") -> bool:
	return SQUAD_BADGE_ART.has(squad_mark_key(option_id, side, faction_id))

## The badge files for one squad key at a stretch: the 72 px file first at the
## 1.5x phone stretch, the 48 px file first at 1.0x. Never upscale.
static func squad_badge_paths(option_id: String, stretch: Variant = 1.0, side: Variant = -1, faction_id: String = "") -> Array:
	var key: String = squad_mark_key(option_id, side, faction_id)
	if key == "":
		return []
	return _mark_paths_for_stretch(SQUAD_BADGE_ART.get(key, []), _stretch_value(stretch))

## The badge for one squad key, or null when this squad has none. This is the
## mark the picker draws: the badge when it is on the branch, the old squad sheet
## mark after it, and the drawn stand-in when neither is.
static func load_squad_badge(option_id: String, side: Variant = -1, stretch: Variant = 1.0, faction_id: String = "") -> Texture2D:
	return load_texture(squad_badge_paths(option_id, stretch, side, faction_id))

## Draw the mark and its well at the left of a picker row. Returns the x inset
## that the row text moves right by: the well plus a gap, or 0 when this option
## has no mark. vp is the canvas size, so the mrap mark takes its 72 px file on
## the 1.5x phone stretch.
static func draw_squad_mark(ci: CanvasItem, row: Rect2, option_id: String, side: Variant = -1, vp: Variant = 1.0, faction_id: String = "") -> float:
	var key: String = squad_mark_key(option_id, side, faction_id)
	if key == "":
		return 0.0
	var well: float = MARK_PX + 2.0 * MARK_WELL_PAD
	if row.size.y < well + 6.0 or row.size.x < well + 90.0:
		return 0.0
	var well_r: Rect2 = Rect2(row.position.x + 10.0, row.position.y + (row.size.y - well) * 0.5, well, well)
	ci.draw_rect(well_r, MARK_WELL)
	var tex: Texture2D = load_squad_badge(option_id, side, vp, faction_id)
	if tex == null:
		tex = load_squad_mark(option_id, side, vp, faction_id)
	var mark_r: Rect2 = Rect2(well_r.position + Vector2(MARK_WELL_PAD, MARK_WELL_PAD), Vector2(MARK_PX, MARK_PX))
	if tex != null:
		ci.draw_texture_rect(tex, mark_r, false, faction_mark_tint(key))
	else:
		_draw_squad_stand_in(ci, mark_r, key)
	return MARK_TEXT_INSET

## The badge beside the roster readout line, drawn at 48 canvas px in its 56
## well at the left of the line. Returns the x inset the readout text moves right
## by: the well plus a gap, or 0 when this squad has no badge.
const READOUT_BADGE_GAP: float = 10.0

static func draw_readout_badge(ci: CanvasItem, at: Vector2, option_id: String, side: Variant = -1, vp: Variant = 1.0, faction_id: String = "") -> float:
	var tex: Texture2D = load_squad_badge(option_id, side, vp, faction_id)
	if tex == null:
		return 0.0
	var well: float = MARK_PX + 2.0 * MARK_WELL_PAD
	var well_r: Rect2 = Rect2(at, Vector2(well, well))
	ci.draw_rect(well_r, MARK_WELL)
	var mark_r: Rect2 = Rect2(well_r.position + Vector2(MARK_WELL_PAD, MARK_WELL_PAD), Vector2(MARK_PX, MARK_PX))
	ci.draw_texture_rect(tex, mark_r, false, Color.WHITE)
	return well + READOUT_BADGE_GAP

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
# Rocket FX
# ---------------------------------------------------------------------------

static func is_rocket_fx(fx_id: String) -> bool:
	return ROCKET_FX_ART.has(fx_id)

static func rocket_fx_paths(fx_id: String) -> Array:
	return ROCKET_FX_ART.get(fx_id, [])

## The sheet for one rocket effect, or null when the art is not on this branch.
## The view falls back to its drawn trail when this is null.
static func load_rocket_fx(fx_id: String) -> Texture2D:
	return load_texture(rocket_fx_paths(fx_id))

## The effect name for a shot: a guided missile gets the heavier steering trail,
## an unguided rocket the thin one.
static func rocket_trail_for(guided: bool) -> String:
	return "rocket_steer_trail" if guided else "rocket_smoke_trail"

## The impact mark name for what the rocket hit: a building wall, a big blast or
## a small one.
static func rocket_impact_for(kind: String) -> String:
	if kind == "wall" or kind == "building":
		return "rocket_impact_wall"
	if kind == "medium" or kind == "vehicle":
		return "rocket_impact_medium"
	return "rocket_impact_small"

# ---------------------------------------------------------------------------
# Wounded and aid
# ---------------------------------------------------------------------------

## The wounded-and-aid set: the downed breathing loop, the crawl, the buddy aid
## pair, the aid marker and the three ground decals. Art pixels: the two pose
## sheets use the soldier cell 96x96 with the ground point at (48, 72), the aid
## pair uses 192x96 with both men in one cell and the wounded man's ground point
## at (144, 72), the marker is 24x24 with its tip at (12, 22).
const WOUNDED_AID_ART: Dictionary = {
	"wounded_downed": ["res://art/wounded/wounded_downed.png"],
	"wounded_crawl": ["res://art/wounded/wounded_crawl.png"],
	"wounded_buddy_aid": ["res://art/wounded/wounded_buddy_aid.png"],
	"aid_marker": ["res://art/wounded/aid_marker.png"],
	"blood_decal_small": ["res://art/wounded/blood_decal_small.png"],
	"blood_decal_medium": ["res://art/wounded/blood_decal_medium.png"],
	"blood_decal_large": ["res://art/wounded/blood_decal_large.png"],
}

## Cell size in art pixels of each sheet, so the view never has to read the
## manifest to place one.
const WOUNDED_AID_CELL: Dictionary = {
	"wounded_downed": Vector2(96, 96),
	"wounded_crawl": Vector2(96, 96),
	"wounded_buddy_aid": Vector2(192, 96),
	"aid_marker": Vector2(24, 24),
}

## The aid marker floats this far above the wounded man's ground point, in art
## pixels, so it clears his body and the fight under it.
const AID_MARKER_LIFT: float = 30.0
## In the pair sheet the wounded man's ground point sits at (144, 72); the
## helper kneels a little over one body width to his left.
const AID_PAIR_SPREAD: float = 96.0

static func is_wounded_aid(fx_id: String) -> bool:
	return WOUNDED_AID_ART.has(fx_id)

static func wounded_aid_paths(fx_id: String) -> Array:
	return WOUNDED_AID_ART.get(fx_id, [])

## One wounded-and-aid sheet, or null when the art is not on this branch. The
## view falls back to the soldier sheet's own wounded frames when this is null.
static func load_wounded_aid(fx_id: String) -> Texture2D:
	return load_texture(wounded_aid_paths(fx_id))

## The decal name for how big the mark on the ground should be.
static func blood_decal_for(size_name: String) -> String:
	if size_name == "large" or size_name == "big":
		return "blood_decal_large"
	if size_name == "medium" or size_name == "mid":
		return "blood_decal_medium"
	return "blood_decal_small"

## The cell the aid marker is drawn in, its tip on the man's ground point and
## its plate above him, in screen pixels.
static func aid_marker_rect(ground: Vector2, zoom: float) -> Rect2:
	var cell: Vector2 = Vector2(WOUNDED_AID_CELL["aid_marker"]) * zoom
	var tip: Vector2 = ground - Vector2(0.0, AID_MARKER_LIFT * zoom)
	return Rect2(tip.x - cell.x * 0.5, tip.y - cell.y, cell.x, cell.y)

# ---------------------------------------------------------------------------
# Special squads
# ---------------------------------------------------------------------------

## The special squads set: the special forces rifleman and its squad leader,
## the rebel suicide bomber, its detonation burst and scorch mark, and the two
## picker icons. Art pixels: the three unit sheets use the soldier cell 96x96
## with the ground point at (48, 72); frame 0 is the idle, frames 1 to 4 the
## walk, and the bomber's last frame puts his hand on the detonator.
const SPECIAL_SQUADS_ART: Dictionary = {
	"sf_rifleman": ["res://art/special/sf_rifleman.png"],
	"sf_squad_leader": ["res://art/special/sf_squad_leader.png"],
	"rebel_bomber": ["res://art/special/rebel_bomber.png"],
	"bomber_detonation": ["res://art/special/bomber_detonation.png"],
	"bomber_scorch": ["res://art/special/bomber_scorch.png"],
	"icon_special_forces": ["res://art/special/icon_special_forces.png"],
	"icon_suicide_bomber": ["res://art/special/icon_suicide_bomber.png"],
}

## Cell size in art pixels of each sheet, so the view never has to read the
## manifest to place one.
const SPECIAL_SQUADS_CELL: Dictionary = {
	"sf_rifleman": Vector2(96, 96),
	"sf_squad_leader": Vector2(96, 96),
	"rebel_bomber": Vector2(96, 96),
	"bomber_detonation": Vector2(96, 96),
	"bomber_scorch": Vector2(56, 40),
	"icon_special_forces": Vector2(32, 32),
	"icon_suicide_bomber": Vector2(32, 32),
}

## The bomber's walk starts at frame 1 like the other two, and his last frame
## is the beat with the hand on the detonator, played once before the burst.
const SPECIAL_SQUADS_WALK_FIRST: int = 1
const BOMBER_DETONATE_FRAME: int = 5
## The burst plays fast: the flash, the fireball, then the smoke, never looping.
const DETONATION_FPS: float = 14.0
## The scorch mark sits on the ground under the blast, centred on it.
const SCORCH_ANCHOR: Vector2 = Vector2(28, 20)

static func is_special_squad_art(art_id: String) -> bool:
	return SPECIAL_SQUADS_ART.has(art_id)

static func special_squad_paths(art_id: String) -> Array:
	return SPECIAL_SQUADS_ART.get(art_id, [])

## One special squads sheet, or null when the art is not on this branch. The
## view falls back to the regular actor sheets when this is null.
static func load_special_squad_art(art_id: String) -> Texture2D:
	return load_texture(special_squad_paths(art_id))

## The 32x32 picker icon for a squad, or an empty name when the squad carries
## none and the card keeps its plain plate.
static func squad_picker_icon(squad_id: String) -> String:
	match squad_id:
		"special_forces", "special_forces_rifleman", "special_forces_leader":
			return "icon_special_forces"
		"suicide_bomber", "bomber", "rebel_bomber":
			return "icon_suicide_bomber"
	return ""

## The scorch decal for a blast, or the empty name when the art is missing.
static func bomber_scorch_path() -> String:
	return first_path(SPECIAL_SQUADS_ART["bomber_scorch"])

# ---------------------------------------------------------------------------
# Civilians
# ---------------------------------------------------------------------------

## The civilian set: a man, a woman and an elder in street clothes, the runaway
## in flight, the person on the ground, and the two state icons. Art pixels: the
## units use the soldier cell 96x96 with the ground point at (48, 72), frame 0
## is the idle, frames 1 to 4 the walk, and the last frame has the hands up.
const CIV_ART: Dictionary = {
	"civ_man": ["res://art/civilian/civ_man.png"],
	"civ_woman": ["res://art/civilian/civ_woman.png"],
	"civ_elder": ["res://art/civilian/civ_elder.png"],
	"civ_flee": ["res://art/civilian/civ_flee.png"],
	"civ_down": ["res://art/civilian/civ_down.png"],
	"icon_civ_safe": ["res://art/civilian/icon_civ_safe.png"],
	"icon_civ_lost": ["res://art/civilian/icon_civ_lost.png"],
}

## Cell size in art pixels of each sheet, so the view never has to read the
## manifest to place one. The elder walks three frames, not four.
const CIV_CELL: Dictionary = {
	"civ_man": Vector2(96, 96),
	"civ_woman": Vector2(96, 96),
	"civ_elder": Vector2(96, 96),
	"civ_flee": Vector2(96, 96),
	"civ_down": Vector2(96, 96),
	"icon_civ_safe": Vector2(32, 32),
	"icon_civ_lost": Vector2(32, 32),
}

## Every unit sheet starts its walk on frame 1; the last frame of the three
## standing sheets is the hands up pose.
const CIV_WALK_FIRST: int = 1
## The flight is six frames: the startle, four fast steps with the head turned
## back, and the last step before the ground.
const CIV_FLEE_FRAMES: int = 6
## A person on the ground is three frames: going down, down, still.
const CIV_DOWN_FRAMES: int = 3

static func is_civ_art(art_id: String) -> bool:
	return CIV_ART.has(art_id)

static func civ_paths(art_id: String) -> Array:
	return CIV_ART.get(art_id, [])

## One civilian sheet, or null when the art is not on this branch. The view
## falls back to a plain colour box when this is null.
static func load_civ_art(art_id: String) -> Texture2D:
	return load_texture(civ_paths(art_id))

## The 32x32 icon for a civilian state: safe, or lost for anyone the player did
## not get out. An unknown state gives an empty name and the card keeps its
## plain plate.
static func civ_icon(kind: String) -> String:
	match kind:
		"safe", "kept", "alive":
			return "icon_civ_safe"
		"lost", "dead", "down":
			return "icon_civ_lost"
	return ""

# ---------------------------------------------------------------------------
# HUD status, orders and fight effects
# ---------------------------------------------------------------------------

## The squad status icons, 32x32, dark plate with the same rim as the squad
## icons. One icon per state, so a row of them reads down the squad panel.
const STATUS_ART: Dictionary = {
	"status_ok": ["res://art/hud/status_ok.png"],
	"status_pinned": ["res://art/hud/status_pinned.png"],
	"status_suppressed": ["res://art/hud/status_suppressed.png"],
	"status_wounded": ["res://art/hud/status_wounded.png"],
	"status_no_ammo": ["res://art/hud/status_no_ammo.png"],
	"status_broken": ["res://art/hud/status_broken.png"],
	"status_elite": ["res://art/hud/status_elite.png"],
}

## The five order icons, 32x32, same plate. Hold, move, fire, ambush, mount.
const ORDER_ART: Dictionary = {
	"order_hold": ["res://art/hud/order_hold.png"],
	"order_move": ["res://art/hud/order_move.png"],
	"order_fire": ["res://art/hud/order_fire.png"],
	"order_ambush": ["res://art/hud/order_ambush.png"],
	"order_mount": ["res://art/hud/order_mount.png"],
}

## The small fight effects: dust where a round strikes, the smoke ball of a
## blast, the scorch it leaves, and the tracer streak. All short loops off
## frames 0 to 3, cell 96x96, except the scorch which is one 56x40 mark.
const FX_ART: Dictionary = {
	"hit_dust": ["res://art/hud/hit_dust.png"],
	"blast_smoke": ["res://art/hud/blast_smoke.png"],
	"ground_scorch": ["res://art/hud/ground_scorch.png"],
	"tracers": ["res://art/hud/tracers.png"],
}

## Cell size in art pixels, so a view places an effect without reading the
## manifest.
const FX_CELL: Dictionary = {
	"hit_dust": Vector2(96, 96),
	"blast_smoke": Vector2(96, 96),
	"ground_scorch": Vector2(56, 40),
	"tracers": Vector2(96, 96),
}

## Frame counts of each effect. The dust and the smoke are four, the tracer
## three, and the scorch is a single still mark.
const FX_FRAMES: Dictionary = {
	"hit_dust": 4,
	"blast_smoke": 4,
	"ground_scorch": 1,
	"tracers": 3,
}

## The effects play fast: the dust and the smoke at 12 fps, the tracer at 18.
const FX_FPS: float = 12.0
const TRACER_FPS: float = 18.0

static func is_status_art(art_id: String) -> bool:
	return STATUS_ART.has(art_id)

static func is_order_art(art_id: String) -> bool:
	return ORDER_ART.has(art_id)

static func is_fx_art(art_id: String) -> bool:
	return FX_ART.has(art_id)

static func status_paths(art_id: String) -> Array:
	return STATUS_ART.get(art_id, [])

static func order_paths(art_id: String) -> Array:
	return ORDER_ART.get(art_id, [])

static func fx_paths(art_id: String) -> Array:
	return FX_ART.get(art_id, [])

## One status icon, or null when the art is not on this branch. The row falls
## back to a plain plate when this is null.
static func load_hud_art(art_id: String) -> Texture2D:
	if STATUS_ART.has(art_id):
		return load_texture(STATUS_ART[art_id])
	if ORDER_ART.has(art_id):
		return load_texture(ORDER_ART[art_id])
	if FX_ART.has(art_id):
		return load_texture(FX_ART[art_id])
	return null

## The icon name for a squad state, or the empty name when the state is none
## the HUD draws.
static func status_icon(state: String) -> String:
	var id: String = "status_" + state
	if STATUS_ART.has(id):
		return id
	return ""

## The icon name for an order, or the empty name when the order has none.
static func order_icon(order_id: String) -> String:
	var id: String = "order_" + order_id
	if ORDER_ART.has(id):
		return id
	return ""

# ---------------------------------------------------------------------------
# Point budget strip and picker icons
# ---------------------------------------------------------------------------

## The points readout under the picker head: three widths, five states. The
## art has no text; the UI sets "POINTS n OF m" over it and fills the well.
const BUDGET_ART: Dictionary = {
	"strip_96_empty": ["res://art/budget/strip_96_empty.png"],
	"strip_96_ok": ["res://art/budget/strip_96_ok.png"],
	"strip_96_near": ["res://art/budget/strip_96_near.png"],
	"strip_96_full": ["res://art/budget/strip_96_full.png"],
	"strip_96_over": ["res://art/budget/strip_96_over.png"],
	"strip_144_empty": ["res://art/budget/strip_144_empty.png"],
	"strip_144_ok": ["res://art/budget/strip_144_ok.png"],
	"strip_144_near": ["res://art/budget/strip_144_near.png"],
	"strip_144_full": ["res://art/budget/strip_144_full.png"],
	"strip_144_over": ["res://art/budget/strip_144_over.png"],
	"strip_192_empty": ["res://art/budget/strip_192_empty.png"],
	"strip_192_ok": ["res://art/budget/strip_192_ok.png"],
	"strip_192_near": ["res://art/budget/strip_192_near.png"],
	"strip_192_full": ["res://art/budget/strip_192_full.png"],
	"strip_192_over": ["res://art/budget/strip_192_over.png"],
	"budget_ok": ["res://art/budget/budget_ok.png"],
	"budget_short": ["res://art/budget/budget_short.png"],
	"budget_blocked": ["res://art/budget/budget_blocked.png"],
}

## The three strip widths the picker can pick from, and the height of all of
## them.
const BUDGET_STRIP_WIDTHS: Array = [96, 144, 192]
const BUDGET_STRIP_H: int = 32
## The bar inside the strip keeps a 4 px margin on each side and is 10 px tall.
const BUDGET_BAR_MARGIN: int = 4
const BUDGET_BAR_H: int = 10
## The fill colours and the two thresholds: below 0.6 is ok, from 0.6 to 1.0
## near, exactly 1.0 full, above 1.0 over.
const BUDGET_OK_COL: Color = Color("#8aa37a")
const BUDGET_NEAR_COL: Color = Color("#d8b26a")
const BUDGET_OVER_COL: Color = Color("#b8564a")
const BUDGET_NEAR_AT: float = 0.6

static func is_budget_art(art_id: String) -> bool:
	return BUDGET_ART.has(art_id)

static func budget_paths(art_id: String) -> Array:
	return BUDGET_ART.get(art_id, [])

## One budget sheet: a strip or a picker icon, or null when the art is not on
## this branch and the UI keeps its drawn plate.
static func load_budget_art(art_id: String) -> Texture2D:
	return load_texture(budget_paths(art_id))

## The bar state for a spend: empty at 0, ok below 0.6, near to 1.0, full at
## exactly 1.0 and over above it.
static func budget_state(spent: int, budget: int) -> String:
	if spent <= 0:
		return "empty"
	if budget <= 0:
		return "over"
	if spent > budget:
		return "over"
	if spent == budget:
		return "full"
	var r: float = float(spent) / float(budget)
	if r >= BUDGET_NEAR_AT:
		return "near"
	return "ok"

## The nearest strip width to what the picker has room for.
static func budget_strip_width(room: int) -> int:
	var best: int = BUDGET_STRIP_WIDTHS[0]
	for w in BUDGET_STRIP_WIDTHS:
		if int(w) <= room:
			best = int(w)
	return best

## Everything the picker needs to draw the points readout in one call: the art
## name and texture for the state, the well rect inside the plate, the fill
## colour and the ratio to fill to (0 to 1, clamped). An unknown state gives
## the empty strip so the readout never goes blank.
static func budget_bar(strip_width: int, state: String, fill_ratio: float) -> Dictionary:
	var w: int = strip_width
	if not BUDGET_STRIP_WIDTHS.has(w):
		w = budget_strip_width(w)
	var st: String = state
	if st != "empty" and st != "ok" and st != "near" and st != "full" and st != "over":
		st = "empty"
	var art_id: String = "strip_%d_%s" % [w, st]
	var well := Rect2(BUDGET_BAR_MARGIN, 11, w - BUDGET_BAR_MARGIN * 2, BUDGET_BAR_H)
	var col: Color = BUDGET_OK_COL
	if st == "near" or st == "full":
		col = BUDGET_NEAR_COL
	elif st == "over":
		col = BUDGET_OVER_COL
	var ratio: float = clampf(fill_ratio, 0.0, 1.0)
	return {
		"name": art_id,
		"path": first_path(budget_paths(art_id)),
		"state": st,
		"width": w,
		"height": BUDGET_STRIP_H,
		"well": well,
		"fill_col": col,
		"fill_ratio": ratio,
		"loaded": load_budget_art(art_id) != null,
	}

## The picker icon for a spend: ok when it fits, short when it is over, blocked
## when the slot cannot be paid at all. An unknown state gives the empty name.
static func budget_icon(state: String) -> String:
	match state:
		"ok", "near", "full", "fits":
			return "budget_ok"
		"over", "short":
			return "budget_short"
		"blocked", "blocked_slot":
			return "budget_blocked"
	return ""

# ---------------------------------------------------------------------------
# Attachment icons, slot frames and effect marks
# ---------------------------------------------------------------------------

## The mission planning attachment art: four scope icons and six gear icons at
## 32 and at 16, two slot frames at 96 and 128 wide, and three 16x16 effect
## marks that sit before the effect numbers. Same plate and rim as the HUD set.
const ATTACH_ART: Dictionary = {
	"scope_iron_32": ["res://art/attach/scope_iron_32.png"],
	"scope_iron_16": ["res://art/attach/scope_iron_16.png"],
	"scope_acog_32": ["res://art/attach/scope_acog_32.png"],
	"scope_acog_16": ["res://art/attach/scope_acog_16.png"],
	"scope_thermal_32": ["res://art/attach/scope_thermal_32.png"],
	"scope_thermal_16": ["res://art/attach/scope_thermal_16.png"],
	"scope_none_32": ["res://art/attach/scope_none_32.png"],
	"scope_none_16": ["res://art/attach/scope_none_16.png"],
	"gear_sling_32": ["res://art/attach/gear_sling_32.png"],
	"gear_sling_16": ["res://art/attach/gear_sling_16.png"],
	"gear_laser_32": ["res://art/attach/gear_laser_32.png"],
	"gear_laser_16": ["res://art/attach/gear_laser_16.png"],
	"gear_suppressor_32": ["res://art/attach/gear_suppressor_32.png"],
	"gear_suppressor_16": ["res://art/attach/gear_suppressor_16.png"],
	"gear_bipod_32": ["res://art/attach/gear_bipod_32.png"],
	"gear_bipod_16": ["res://art/attach/gear_bipod_16.png"],
	"gear_mount_32": ["res://art/attach/gear_mount_32.png"],
	"gear_mount_16": ["res://art/attach/gear_mount_16.png"],
	"gear_none_32": ["res://art/attach/gear_none_32.png"],
	"gear_none_16": ["res://art/attach/gear_none_16.png"],
	"slot_96_empty": ["res://art/attach/slot_96_empty.png"],
	"slot_96_filled": ["res://art/attach/slot_96_filled.png"],
	"slot_128_empty": ["res://art/attach/slot_128_empty.png"],
	"slot_128_filled": ["res://art/attach/slot_128_filled.png"],
	"eff_range": ["res://art/attach/eff_range.png"],
	"eff_accuracy": ["res://art/attach/eff_accuracy.png"],
	"eff_spot": ["res://art/attach/eff_spot.png"],
}

## The two icon sizes, the two frame widths and the frame height.
const ATTACH_SIZES: Array = [16, 32]
const ATTACH_FRAME_WIDTHS: Array = [96, 128]
const ATTACH_FRAME_H: int = 32
const EFFECT_MARKS: Array = ["eff_range", "eff_accuracy", "eff_spot"]

static func is_attach_art(art_id: String) -> bool:
	return ATTACH_ART.has(art_id)

static func attach_paths(art_id: String) -> Array:
	return ATTACH_ART.get(art_id, [])

## One attachment sheet, or null when the art is not on this branch and the UI
## keeps its drawn plate.
static func load_attach_art(art_id: String) -> Texture2D:
	return load_texture(attach_paths(art_id))

## The icon name for a slot and a choice: slot is "scope" or "gear", name is
## the choice id (iron, acog, thermal, none, sling, laser, suppressor, bipod,
## mount), size is 16 or 32. An unknown choice falls to the none icon of its
## slot, an unknown slot to the gear slot, and a size that is not 16 or 32 to
## the nearest one, so a caller always gets a name.
static func attach_icon(slot: String, name: String, size: int) -> String:
	var px_size: int = size
	if px_size != 16 and px_size != 32:
		px_size = 16 if px_size < 24 else 32
	var use_slot: String = "gear"
	if slot == "scope" or slot == "sight" or slot == "optic":
		use_slot = "scope"
	var id: String = "%s_%s_%d" % [use_slot, name, px_size]
	if ATTACH_ART.has(id):
		return id
	return "%s_none_%d" % [use_slot, px_size]

## The slot frame name for a width, empty or filled. A width that is not 96 or
## 128 takes the nearest of the two.
static func slot_frame(w: int, filled: bool) -> String:
	var width: int = 128 if w >= 112 else 96
	return "slot_%d_%s" % [width, "filled" if filled else "empty"]

## The 16x16 effect mark name for an effect kind, or the empty name when the
## kind has no mark and the row keeps its plain text.
static func effect_mark(name: String) -> String:
	if EFFECT_MARKS.has(name):
		return name
	return ""

## The mission briefing panel: three map card states at two widths, six
## objective icons at two sizes and the one points budget line icon.
const BRIEF_ART: Dictionary = {
	"frame_plain_192": ["res://art/briefing/frame_plain_192.png"],
	"frame_plain_256": ["res://art/briefing/frame_plain_256.png"],
	"frame_picked_192": ["res://art/briefing/frame_picked_192.png"],
	"frame_picked_256": ["res://art/briefing/frame_picked_256.png"],
	"frame_locked_192": ["res://art/briefing/frame_locked_192.png"],
	"frame_locked_256": ["res://art/briefing/frame_locked_256.png"],
	"obj_hold_32": ["res://art/briefing/obj_hold_32.png"],
	"obj_hold_16": ["res://art/briefing/obj_hold_16.png"],
	"obj_take_32": ["res://art/briefing/obj_take_32.png"],
	"obj_take_16": ["res://art/briefing/obj_take_16.png"],
	"obj_escort_32": ["res://art/briefing/obj_escort_32.png"],
	"obj_escort_16": ["res://art/briefing/obj_escort_16.png"],
	"obj_survive_32": ["res://art/briefing/obj_survive_32.png"],
	"obj_survive_16": ["res://art/briefing/obj_survive_16.png"],
	"obj_civ_safe_32": ["res://art/briefing/obj_civ_safe_32.png"],
	"obj_civ_safe_16": ["res://art/briefing/obj_civ_safe_16.png"],
	"obj_civ_limit_32": ["res://art/briefing/obj_civ_limit_32.png"],
	"obj_civ_limit_16": ["res://art/briefing/obj_civ_limit_16.png"],
	"budget_line": ["res://art/briefing/budget_line.png"],
}

## The two map card widths and the card states.
const BRIEF_CARD_WIDTHS: Array = [192, 256]
const BRIEF_CARD_STATES: Array = ["plain", "picked", "locked"]
## The two objective icon sizes and the six objective names.
const BRIEF_ICON_SIZES: Array = [16, 32]
const BRIEF_OBJECTIVES: Array = ["obj_hold", "obj_take", "obj_escort", "obj_survive", "obj_civ_safe", "obj_civ_limit"]

static func is_brief_art(art_id: String) -> bool:
	return BRIEF_ART.has(art_id)

static func brief_paths(art_id: String) -> Array:
	return BRIEF_ART.get(art_id, [])

## One briefing sheet, or null when the art is not on this branch and the UI
## keeps its drawn plate.
static func load_brief_art(art_id: String) -> Texture2D:
	return load_texture(brief_paths(art_id))

## The map card frame name for a width and a state. A width of 224 or more takes
## the 256 card, anything narrower the 192 one. An unknown state falls to plain,
## so a caller always gets a frame.
static func map_card(w: int, state: String) -> String:
	var width: int = 256 if w >= 224 else 192
	var use_state: String = state if BRIEF_CARD_STATES.has(state) else "plain"
	return "frame_%s_%d" % [use_state, width]

## The objective icon name for an objective and a size, or empty when the
## objective has no icon and the row keeps its plain text. A size that is not 16
## or 32 takes the nearest one.
static func objective_icon(name: String, size: int) -> String:
	var px_size: int = size
	if px_size != 16 and px_size != 32:
		px_size = 16 if px_size < 24 else 32
	if not BRIEF_OBJECTIVES.has(name):
		return ""
	return "%s_%d" % [name, px_size]

## The 24x24 points budget line icon for the briefing spend row.
static func budget_line_path() -> String:
	return "res://art/briefing/budget_line.png"

static func load_budget_line() -> Texture2D:
	return load_texture([budget_line_path()])

## The mission debrief: three panel states at two widths, ten stat marks
## and three grade stamps.
const DEBRIEF_ART: Dictionary = {
	"debrief_win_320": ["res://art/debrief/debrief_win_320.png"],
	"debrief_win_240": ["res://art/debrief/debrief_win_240.png"],
	"debrief_loss_320": ["res://art/debrief/debrief_loss_320.png"],
	"debrief_loss_240": ["res://art/debrief/debrief_loss_240.png"],
	"debrief_civ_fail_320": ["res://art/debrief/debrief_civ_fail_320.png"],
	"debrief_civ_fail_240": ["res://art/debrief/debrief_civ_fail_240.png"],
	"stat_kills": ["res://art/debrief/stat_kills.png"],
	"stat_civ": ["res://art/debrief/stat_civ.png"],
	"stat_squads": ["res://art/debrief/stat_squads.png"],
	"stat_time": ["res://art/debrief/stat_time.png"],
	"stat_points": ["res://art/debrief/stat_points.png"],
	"stat_grade_1": ["res://art/debrief/stat_grade_1.png"],
	"stat_grade_2": ["res://art/debrief/stat_grade_2.png"],
	"stat_grade_3": ["res://art/debrief/stat_grade_3.png"],
	"stat_grade_4": ["res://art/debrief/stat_grade_4.png"],
	"stat_grade_5": ["res://art/debrief/stat_grade_5.png"],
	"grade_a": ["res://art/debrief/grade_a.png"],
	"grade_b": ["res://art/debrief/grade_b.png"],
	"grade_fail": ["res://art/debrief/grade_fail.png"],
}
## The two debrief panel widths and the three panel states.
const DEBRIEF_PANEL_WIDTHS: Array = [240, 320]
const DEBRIEF_STATES: Array = ["win", "loss", "civ_fail"]
## The five plain stat marks and the five grade pip marks.
const DEBRIEF_STATS: Array = ["stat_kills", "stat_civ", "stat_squads", "stat_time", "stat_points"]
const DEBRIEF_GRADE_MARKS: Array = ["stat_grade_1", "stat_grade_2", "stat_grade_3", "stat_grade_4", "stat_grade_5"]
## The three grade stamps.
const DEBRIEF_STAMPS: Array = ["grade_a", "grade_b", "grade_fail"]

static func is_debrief_art(art_id: String) -> bool:
	return DEBRIEF_ART.has(art_id)

static func debrief_paths(art_id: String) -> Array:
	return DEBRIEF_ART.get(art_id, [])

## One debrief sheet, or null when the art is not on this branch and the UI
## keeps its drawn plate.
static func load_debrief_art(art_id: String) -> Texture2D:
	return load_texture(debrief_paths(art_id))

## The panel frame name for a width and a state. 320 or more takes the 320
## frame, anything narrower the 240 one. An unknown state falls to win, so a
## caller always gets a frame.
static func debrief_panel(w: int, state: String) -> String:
	var width: int = 320 if w >= 280 else 240
	var use_state: String = state if DEBRIEF_STATES.has(state) else "win"
	return "debrief_%s_%d" % [use_state, width]

## The 16x16 stat mark for a stat, or empty when the stat has no mark and the
## row keeps its plain text. "stat_civ_limit" is the same mark as stat_civ.
static func stat_mark(name: String) -> String:
	if DEBRIEF_STATS.has(name):
		return name
	if DEBRIEF_GRADE_MARKS.has(name):
		return name
	if name == "stat_civ_limit":
		return "stat_civ"
	return ""

## The 48x48 grade stamp for a grade: a, b or fail. An unknown grade falls to
## grade_b, the middle one.
static func grade_stamp(name: String) -> String:
	var use: String = name
	if use == "a" or use == "A" or use == "grade_a":
		return "grade_a"
	if use == "fail" or use == "f" or use == "F" or use == "grade_fail":
		return "grade_fail"
	return "grade_b"

## The grade pip mark for a 1 to 5 grade, clamped to that range.
static func grade_mark(n: int) -> String:
	var v: int = 1 if n < 1 else (5 if n > 5 else n)
	return "stat_grade_%d" % v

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
	var safe_paths: Array = safe_plate_paths(scale, true)
	out.append({"hook": "safe plate", "name": first_path(safe_paths), "loaded": load_texture(safe_paths) != null})
	out.append({"hook": "civilian chip mark", "name": CFCivHud.first_path(CFCivHud.mark_paths(CFCivHud.STATE_LIVE)), "loaded": CFCivHud.load_mark(CFCivHud.STATE_LIVE) != null})
	for id in SQUAD_MARK_ART.keys():
		out.append({"hook": "squad mark " + String(id), "name": first_path(SQUAD_MARK_ART[id]), "loaded": load_squad_mark(String(id)) != null})
	for id in SQUAD_BADGE_ART.keys():
		out.append({"hook": "squad badge " + String(id), "name": first_path(SQUAD_BADGE_ART[id]), "loaded": load_squad_badge(String(id)) != null})
	# The seventeen modern faction marks have no drawn stand-in: a missing one
	# falls to the chevron, so the report must name each one and fail on it.
	for id in FACTION_MARK_ART.keys():
		out.append({"hook": "faction mark " + String(id), "name": first_path(FACTION_MARK_ART[id]), "loaded": load_faction_mark(String(id), vp) != null})
	for id in ROCKET_FX_ART.keys():
		out.append({"hook": "rocket fx " + String(id), "name": first_path(ROCKET_FX_ART[id]), "loaded": load_rocket_fx(String(id)) != null})
	for id in WOUNDED_AID_ART.keys():
		out.append({"hook": "wounded aid " + String(id), "name": first_path(WOUNDED_AID_ART[id]), "loaded": load_wounded_aid(String(id)) != null})
	for id in SPECIAL_SQUADS_ART.keys():
		out.append({"hook": "special squad " + String(id), "name": first_path(SPECIAL_SQUADS_ART[id]), "loaded": load_special_squad_art(String(id)) != null})
	for id in CIV_ART.keys():
		out.append({"hook": "civilian " + String(id), "name": first_path(CIV_ART[id]), "loaded": load_civ_art(String(id)) != null})
	for id in STATUS_ART.keys():
		out.append({"hook": "status icon " + String(id), "name": first_path(STATUS_ART[id]), "loaded": load_hud_art(String(id)) != null})
	for id in ORDER_ART.keys():
		out.append({"hook": "order icon " + String(id), "name": first_path(ORDER_ART[id]), "loaded": load_hud_art(String(id)) != null})
	for id in FX_ART.keys():
		out.append({"hook": "hud fx " + String(id), "name": first_path(FX_ART[id]), "loaded": load_hud_art(String(id)) != null})
	for id in BUDGET_ART.keys():
		out.append({"hook": "budget " + String(id), "name": first_path(BUDGET_ART[id]), "loaded": load_budget_art(String(id)) != null})
	for id in ATTACH_ART.keys():
		out.append({"hook": "attach " + String(id), "name": first_path(ATTACH_ART[id]), "loaded": load_attach_art(String(id)) != null})
	for id in BRIEF_ART.keys():
		out.append({"hook": "brief " + String(id), "name": first_path(BRIEF_ART[id]), "loaded": load_brief_art(String(id)) != null})
	for id in DEBRIEF_ART.keys():
		out.append({"hook": "debrief " + String(id), "name": first_path(DEBRIEF_ART[id]), "loaded": load_debrief_art(String(id)) != null})
	return out
