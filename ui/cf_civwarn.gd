class_name CFCivWarn
extends RefCounted
## The civilian and collateral warning, drawn from the art set in
## art/cfcivwarn/ (artist's freebuff/art-cf-civwarn 10e69a0) and the layout in
## docs/art-cf-civwarn.md. This file draws only: the counts, the limit and the
## reason all come from the sim and from CFCivHud and CFCivFail.
##
## Two pieces:
##   the brief band   a strip under the top bar, four seconds after a civilian
##                    is lost, and again while the mission sits one loss below
##                    its limit
##   the failure stamp  a worn red stamp over the play area once the limit is
##                    passed, with the mission's own word drawn inside it
##
## The art set carries no text. The band line, the count and the stamp word are
## drawn here, so the words stay the game's own and never a baked picture.
##
## Two switches, so a pad run can put the old screen back without a code change:
## use_art draws both band states, art_stamp draws the stamp.

const DIR: String = "res://art/cfcivwarn/"

const BAND_LOST: String = "civwarn_band_9slice_640x72.png"
const BAND_LIMIT: String = "civwarn_band_limit_9slice_640x72.png"
const STAMP: String = "civwarn_stamp_9slice_512x160.png"
const HATCH: String = "civwarn_hatch_64x64.png"
const RULE: String = "civwarn_rule_512x8.png"

## 9-slice borders, as art/cfcivwarn/civwarn_manifest.json lists them.
const M_BAND: float = 24.0
const M_STAMP: float = 32.0

const STATE_OFF: String = "off"
const STATE_LOST: String = "lost"
const STATE_LIMIT: String = "limit"

## How long the band stays up after a civilian is lost. The chip in the top bar
## holds the same four seconds, so the two alerts start and end together.
const HOLD_S: float = 4.0

## Band geometry, from docs/art-cf-civwarn.md. The band sits inside the play
## area, 24 px from the left edge and under the top bar.
const BAND_H: float = 72.0
const BAND_MAX_W: float = 640.0
const BAND_X: float = 24.0
const BAND_GAP_BAR: float = 8.0
## The top clear line: the transient banner strip runs 56 to 98 at both
## layouts, so the band never sits under it.
const BAND_TOP_CLEAR: float = 104.0
const MARK_100: float = 32.0
const MARK_130: float = 40.0
const MARK_INSET: float = 12.0
const TEXT_GAP: float = 8.0

## Stamp geometry. The stamp turns a few degrees, the way a hand press lands
## off square, and the word keeps a 40 px inset from the rim.
const STAMP_W: float = 512.0
const STAMP_H: float = 160.0
const STAMP_TURN_DEG: float = 4.0
const STAMP_INSET: float = 40.0
const STAMP_PX_100: int = 40
const STAMP_PX_130: int = 48

## The hatch over the play area while the limit state is live, at low alpha.
const HATCH_PX: float = 64.0
const HATCH_ALPHA: float = 0.10

static var use_art: bool = true
static var art_stamp: bool = true

## A mission can put its own word in the stamp. Empty means the fail word from
## the game's own fail title, so the stamp follows CFCivFail.TITLE.
static var word_override: String = ""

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
	if _box.has(name):
		return _box[name]
	var tex: Texture2D = texture(name)
	if tex == null:
		_box[name] = null
		return null
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	_box[name] = sb
	return sb


static func draw_nine(ci: CanvasItem, name: String, rect: Rect2, margin: float) -> bool:
	var sb: StyleBoxTexture = nine(name, margin)
	if sb == null:
		return false
	sb.draw(ci.get_canvas_item(), rect)
	return true


# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

## The band state for these counts, this limit and this much lost-hold time
## left. Off when the battle has no civilians, off when the limit is already
## passed because the plate and the stamp take over there, lost while the hold
## runs, limit while the mission sits one loss below its limit.
static func band_state(total: int, dead: int, limit: int, lost_left: float, failed: bool = false) -> String:
	if total <= 0:
		return STATE_OFF
	if failed or (limit > 0 and dead >= limit):
		return STATE_OFF
	if lost_left > 0.0:
		return STATE_LOST
	if limit > 0 and dead == limit - 1:
		return STATE_LIMIT
	return STATE_OFF


static func band_name(state: String) -> String:
	return BAND_LIMIT if state == STATE_LIMIT else BAND_LOST


## The one line the band carries: the lost count against the limit, then the
## state in plain words. The count comes from the sim, never from the UI.
static func band_text(state: String, dead: int, limit: int) -> String:
	if state == STATE_LIMIT:
		return "ONE MORE LOST FAILS THE MISSION  ·  %d OF %d" % [maxi(0, dead), maxi(0, limit)]
	return "CIVILIAN LOST  ·  %d OF %d" % [maxi(0, dead), maxi(0, limit)]


## The mark size in the band at this font scale.
static func mark_px(scale: float) -> float:
	return MARK_130 if scale >= 1.3 else MARK_100


## The set carries each mark at 64, 96 and 128. The band draws the 64 at the
## size the layout asks for, so nothing is stretched past its ink.
static func mark_name(state: String, size: int) -> String:
	var kind: String = "limit" if state == STATE_LIMIT else "lost"
	if size != 96 and size != 128:
		size = 64
	return "civwarn_mark_%s_%d.png" % [kind, size]


## The band rect for this viewport. It stays 72 px tall at both layouts and
## never runs wider than 640, so the border centre carries any extra width.
static func band_rect(vp: Vector2, bar_h: float) -> Rect2:
	var w: float = minf(BAND_MAX_W, maxf(200.0, vp.x - BAND_X * 2.0))
	var y: float = maxf(bar_h + BAND_GAP_BAR, BAND_TOP_CLEAR)
	return Rect2(BAND_X, y, w, BAND_H)


## Where the band's words start, clear of the mark.
static func text_x(rect: Rect2, scale: float) -> float:
	return rect.position.x + MARK_INSET + mark_px(scale) + TEXT_GAP


## The stamp stays 512 by 160 and sits in the middle of the play area, a little
## above the centre so the fail plate under it keeps clear.
static func stamp_rect(vp: Vector2) -> Rect2:
	var w: float = minf(STAMP_W, maxf(240.0, vp.x - 96.0))
	var h: float = w * (STAMP_H / STAMP_W)
	return Rect2((vp.x - w) * 0.5, vp.y * 0.5 - h * 0.62, w, h)


## The word the stamp carries: the mission's own, else the fail word of the
## game's fail title, so the stamp and the plate never disagree.
static func stamp_word() -> String:
	if word_override != "":
		return word_override
	var words: PackedStringArray = CFCivFail.TITLE.split(" ", false)
	if words.size() == 0:
		return "FAILED"
	return words[words.size() - 1]


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

## The band, its mark and the rule under it. Returns false when the set is not
## on the branch or the switch is off, so the caller keeps its old banner.
static func draw_band(ci: CanvasItem, vp: Vector2, state: String, bar_h: float) -> bool:
	if not use_art:
		return false
	if state == STATE_OFF:
		return false
	var rect: Rect2 = band_rect(vp, bar_h)
	if not draw_nine(ci, band_name(state), rect, M_BAND):
		return false
	var scale: float = CFCivHud.font_scale(vp)
	# The set carries the marks at 64, 96 and 128; 64 is drawn into the band at
	# the size the layout asks for.
	var tex: Texture2D = texture(mark_name(state, 64))
	if tex != null:
		var px: float = mark_px(scale)
		var mark: Rect2 = Rect2(rect.position.x + MARK_INSET, rect.position.y + (rect.size.y - px) * 0.5, px, px)
		ci.draw_texture_rect(tex, mark, false)
	var rule_tex: Texture2D = texture(RULE)
	if rule_tex != null:
		ci.draw_texture_rect_region(rule_tex, Rect2(rect.position.x, rect.end.y + 3.0, rect.size.x, 4.0), Rect2(0, 0, rule_tex.get_width(), rule_tex.get_height()))
	return true


## The danger hatch over a rect, tiled at 64 px and seamless on both axes. Used
## while the limit state is live, over the play area only.
static func draw_hatch(ci: CanvasItem, rect: Rect2, alpha: float = HATCH_ALPHA) -> bool:
	var tex: Texture2D = texture(HATCH)
	if tex == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return false
	var cols: int = int(ceil(rect.size.x / HATCH_PX))
	var rows: int = int(ceil(rect.size.y / HATCH_PX))
	var col: Color = Color(1, 1, 1, alpha)
	for ry in range(rows):
		for rx in range(cols):
			var cell: Rect2 = Rect2(rect.position.x + float(rx) * HATCH_PX, rect.position.y + float(ry) * HATCH_PX, HATCH_PX, HATCH_PX)
			ci.draw_texture_rect(tex, cell.intersection(rect), false, col)
	return true


## The stamp over the play area, turned a few degrees, with the word inside it.
## The turn happens on the canvas item, so the rim and the word turn together.
static func draw_stamp(ci: CanvasItem, vp: Vector2, word: String) -> bool:
	if not art_stamp:
		return false
	var rect: Rect2 = stamp_rect(vp)
	var tex: Texture2D = texture(STAMP)
	if tex == null:
		return false
	var turn: float = deg_to_rad(STAMP_TURN_DEG)
	var origin: Vector2 = rect.position + rect.size * 0.5
	ci.draw_set_transform(origin, turn, Vector2.ONE)
	var local: Rect2 = Rect2(-rect.size * 0.5, rect.size)
	draw_nine(ci, STAMP, local, M_STAMP)
	var scale: float = CFCivHud.font_scale(vp)
	var px: int = STAMP_PX_130 if scale >= 1.3 else STAMP_PX_100
	var inner: float = local.size.x - STAMP_INSET * 2.0
	while px > 12 and CFTheme.text_w(CFTheme.F_COND_BOLD, word, px) > inner:
		px -= 2
	CFTheme.text(ci, CFTheme.F_COND_BOLD, Vector2(local.position.x + STAMP_INSET, -float(px) * 0.62), word, px, Color(0.66, 0.24, 0.17), HORIZONTAL_ALIGNMENT_CENTER, inner)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
