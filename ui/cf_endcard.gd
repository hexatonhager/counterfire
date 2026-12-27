class_name CFEndcard
extends RefCounted
## The end of mission card, drawn from the art set in art/cfendcard/
## (artist's freebuff/art-cf-endcard 9336977). This file draws only: it reads
## the same CFDebrief dictionary and the same debrief_layout() rects the old
## vector plate used, so the layout, the hit boxes and the words do not move.
##
## Two switches, so a pad run can put the old screen back without a code change:
## use_art draws the card and the bands, art_buttons draws the button sheets
## instead of the old vector buttons.

const DIR: String = "res://art/cfendcard/"

const PANEL: String = "endcard_panel_9slice_384x384.png"
const BAND_WIN: String = "endcard_band_win_9slice_640x96.png"
const BAND_FAIL: String = "endcard_band_fail_9slice_640x96.png"
const RULE: String = "endcard_rule_512x8.png"
const REASON: String = "endcard_reason_9slice_512x112.png"
const PAY: String = "endcard_pay_9slice_448x64.png"
const BTN: String = "endcard_button_9slice_256x72.png"
const BTN_HOVER: String = "endcard_button_hover_9slice_256x72.png"
const BTN2: String = "endcard_button_secondary_9slice_256x72.png"
const BTN2_HOVER: String = "endcard_button_secondary_hover_9slice_256x72.png"

## The three medal marks of the rank_medals atlas, in the order the
## after-action report draws them. An earned medal draws at full strength, an
## unearned one dim, the same rule the report's star row uses.
const STAR_MARKS: Array[String] = ["bronze_star", "silver_cross", "valor_shield"]
const STAR_SHEET: String = "rank_medals"
## 21.3 canvas px is 32 device px on a 2400 x 1080 phone at the 1.5 stretch, so
## the 64 px atlas cell draws at 0.5x: never an upscale. Same size as the
## roster medal.
const STAR_PX: float = 21.3
const STAR_GAP: float = 4.0
const STAR_DIM: float = 0.34
## The medals draw at white, so the atlas metal reads on the win band and on
## the fail band the same way.
const STAR_INK: Color = Color(1.0, 1.0, 1.0)

## 9-slice borders, as art/cf-endcard-manifest.json lists them.
const M_PANEL: float = 40.0
const M_BAND: float = 28.0
const M_REASON: float = 20.0
const M_PAY: float = 14.0
const M_BTN: float = 16.0

static var use_art: bool = true
static var art_buttons: bool = true

static var _tex: Dictionary = {}
static var _box: Dictionary = {}


static func texture(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name]
	var path: String = DIR + name
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex[name] = tex
	return tex


static func nine(name: String, margin: float) -> StyleBoxTexture:
	var key: String = name
	if _box.has(key):
		return _box[key]
	var tex: Texture2D = texture(name)
	if tex == null:
		_box[key] = null
		return null
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	_box[key] = sb
	return sb


static func draw_nine(ci: CanvasItem, name: String, rect: Rect2, margin: float) -> bool:
	var sb: StyleBoxTexture = nine(name, margin)
	if sb == null:
		return false
	sb.draw(ci.get_canvas_item(), rect)
	return true


## The win band for a win, the fail band for a loss or a civilian fail.
static func band_name(won: bool, state: String) -> String:
	return BAND_WIN if won and state != "civ_fail" else BAND_FAIL


static func badge_name(won: bool, state: String, size: int) -> String:
	var kind: String = "win" if won and state != "civ_fail" else "fail"
	return "endcard_badge_%s_%d.png" % [kind, size]


## Draws the card under the words. Returns false when the set is not on the
## branch or the switch is off, so the caller keeps its old plate.
static func draw_card(ci: CanvasItem, panel: Rect2, lay: Dictionary, won: bool, state: String) -> bool:
	if not use_art:
		return false
	if not draw_nine(ci, PANEL, panel, M_PANEL):
		return false
	var pad: float = float(lay["pad"])
	var bar_h: float = float(lay["bar_h"])
	var band: Rect2 = Rect2(panel.position.x + 12.0, panel.position.y + 10.0, panel.size.x - 24.0, bar_h)
	draw_nine(ci, band_name(won, state), band, M_BAND)
	var badge: int = 64
	var badge_tex: Texture2D = texture(badge_name(won, state, badge))
	if badge_tex != null:
		var bsz: float = minf(float(badge), band.size.y - 8.0)
		var brect: Rect2 = Rect2(band.end.x - bsz - 10.0, band.position.y + (band.size.y - bsz) * 0.5, bsz, bsz)
		ci.draw_texture_rect(badge_tex, brect, false)
	# A hairline rule under the band, then the well the reason line sits in.
	var rule_tex: Texture2D = texture(RULE)
	if rule_tex != null:
		var ry: float = band.end.y + 6.0
		ci.draw_texture_rect_region(rule_tex, Rect2(panel.position.x + pad, ry, panel.size.x - pad * 2.0, 4.0), Rect2(0, 0, rule_tex.get_width(), rule_tex.get_height()))
	var reason_step: float = float(lay["reason_step"])
	var well: Rect2 = Rect2(panel.position.x + pad - 6.0, float(lay["reason_y"]) - 6.0, panel.size.x - pad * 2.0 + 12.0, reason_step * 2.0 + 12.0)
	draw_nine(ci, REASON, well, M_REASON)
	return true


## The three medals, right to left from the right end of the band, so the row
## sits inside the bar next to the win-fail badge. badge_w is the badge the
## card drew at the far end of the band, 0 when no card was drawn. tint gives
## the row's alpha only: the medal art draws at white, because the atlas cells
## are the metal itself and the result word's dark tint crushed them to near
## black on a win band. The lit and dim step stays on the alpha.
## Returns how many medals were drawn, 0 when the atlas is missing.
static func draw_stars(ci, band: Rect2, stars: int, tint: Color, badge_w: float) -> int:
	if band.size.y < STAR_PX + 4.0:
		return 0
	var x: float = band.end.x - 12.0 - (badge_w + 8.0 if badge_w > 0.0 else 0.0)
	var y: float = band.position.y + band.size.y * 0.5
	var n: int = 0
	for i in range(STAR_MARKS.size()):
		var c: Color = STAR_INK
		c.a = tint.a * (1.0 if i < stars else STAR_DIM)
		var cx: float = x - STAR_PX * 0.5
		if ci._icon(STAR_SHEET, STAR_MARKS[i], Vector2(cx, y), STAR_PX, c):
			n += 1
		x = cx - STAR_PX * 0.5 - STAR_GAP
	return n

## The width of the badge the card draws at the right end of the band, 0 when
## no card is drawn.
static func badge_width(band: Rect2, card: bool) -> float:
	if not card:
		return 0.0
	var badge: int = 64
	return minf(float(badge), band.size.y - 8.0)


## The reason line's left inset, so it clears the well's muted bar.
static func reason_inset(ci_card: bool) -> float:
	return 24.0 if ci_card else 0.0


## The two buttons from the sheets, with the hover sheet on focus. Lays them
## on the same rects debrief_layout() gives, so the hit boxes do not move.
static func draw_buttons(ci: CanvasItem, lay: Dictionary, mouse: Vector2) -> bool:
	if not use_art or not art_buttons:
		return false
	var cont: Rect2 = lay["continue"]
	var back: Rect2 = lay["back"]
	if not draw_button(ci, back, false, back.has_point(mouse)):
		return false
	return draw_button(ci, cont, true, cont.has_point(mouse))


static func draw_button(ci: CanvasItem, rect: Rect2, primary: bool, hover: bool) -> bool:
	var name: String = BTN if primary else BTN2
	if hover:
		name = BTN_HOVER if primary else BTN2_HOVER
	return draw_nine(ci, name, rect, M_BTN)
