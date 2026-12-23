class_name CFCivHud
extends RefCounted
## The civilian chip in the mission HUD top bar.
##
## The count comes from the sim (`SimWorld.civilian_total` and
## `SimWorld.civilian_dead`), never from the UI\'s own tally. The chip has four
## states:
##   off   the battle has no civilians, so nothing is drawn
##   live  the plain count in the top bar text colour
##   lost  red for 4 s after a civilian dies, with the lost mark
##   zero  muted at 0 alive, so the player sees the rule reached
##
## The layout and the colours are the ones the art set `art/cfcivilhud`
## (commit e5e8f6f) measured in `docs/art-cf-civil-hud.md`: a plate in the top
## bar, the mark at 32, then the count in one string, right aligned 12 px left
## of the MAP button.

const STATE_OFF: String = "off"
const STATE_LIVE: String = "live"
const STATE_LOST: String = "lost"
const STATE_ZERO: String = "zero"

## How long the lost state stays after a civilian dies.
const LOST_HOLD_S: float = 4.0

## Chip colours. Live is CFTheme.COL_TEXT, zero is CFTheme.COL_MUTED.
const COL_LIVE: Color = Color("#e2dccb")
const COL_LOST: Color = Color("#c96a5c")
const COL_ZERO: Color = Color("#948f7e")

## Chip geometry at font scale 1.0 and 1.3, from the art doc.
const CHIP_H_100: float = 40.0
const CHIP_H_130: float = 42.0
const CHIP_W_100: float = 119.0
const CHIP_W_130: float = 146.0
const DIGIT_W_100: float = 7.0
const DIGIT_W_130: float = 9.0
const PAD_LEFT_100: float = 10.0
const PAD_LEFT_130: float = 13.0
const GAP_TEXT_100: float = 6.0
const GAP_TEXT_130: float = 8.0
const MARK_PX: float = 32.0
const GAP_TO_MAP: float = 12.0
## Top bar height and the MAP button x offset, as `_draw_hud` lays them out.
const BAR_H_100: float = 50.0
const BAR_H_130: float = 86.0
const MAP_X_FROM_END_100: float = 196.0
const MAP_X_FROM_END_130: float = 270.0

## The mark art, loaded by name. The first path that exists wins. Both the chip
## set (e5e8f6f) and the map marker set (68adeb7) carry the same two files, so
## the chip works with either branch merged and falls back to a drawn mark when
## neither is on the branch.
const MARK_ART: Dictionary = {
	"live": ["res://art/cfcivilhud/civilian_32.png", "res://art/cfcivilmarker/civilian_32.png"],
	"zero": ["res://art/cfcivilhud/civilian_32.png", "res://art/cfcivilmarker/civilian_32.png"],
	"lost": ["res://art/cfcivilhud/civilian_lost_32.png", "res://art/cfcivilmarker/civilian_lost_32.png"],
}

## The still chip plates, kept here as the size reference for the two scales.
const CHIP_ART: Dictionary = {
	"live": ["res://art/cfcivilhud/chip_live_100.png", "res://art/cfcivilhud/chip_live_130.png"],
	"lost": ["res://art/cfcivilhud/chip_lost_100.png", "res://art/cfcivilhud/chip_lost_130.png"],
	"zero": ["res://art/cfcivilhud/chip_zero_100.png", "res://art/cfcivilhud/chip_zero_130.png"],
}

# ---------------------------------------------------------------------------
# Counts and states
# ---------------------------------------------------------------------------

static func alive(total: int, dead: int) -> int:
	return maxi(0, total - dead)

## The one string the chip shows.
static func label(total: int, dead: int) -> String:
	return "CIVILIANS %d" % alive(total, dead)

## The mission-limit line: how many are lost against the allowed limit.
static func lost_label(dead: int, limit: int) -> String:
	return CFCivRules.lost_label(dead, limit)

## What the chip says: the lost counter against the mission limit when the
## mission has a limit, else the live count.
static func chip_text(total: int, dead: int, limit: int = 0) -> String:
	if limit > 0:
		return lost_label(dead, limit)
	return label(total, dead)

## The width of the chip text, measured from the still plate: the plate carries
## one digit of the old count, and every other character adds its own width.
static func text_width(text: String, scale: float) -> float:
	var base: float = CHIP_W_130 if scale >= 1.3 else CHIP_W_100
	var per_char: float = 7.9 if scale >= 1.3 else 6.3
	return base + float(maxi(0, text.length() - TEXT_CHARS)) * per_char

## The state for these counts and this much lost-hold time left.
static func state_for(total: int, dead: int, lost_left: float) -> String:
	if total <= 0:
		return STATE_OFF
	if alive(total, dead) <= 0:
		return STATE_ZERO
	if lost_left > 0.0:
		return STATE_LOST
	return STATE_LIVE

static func color_for(state: String) -> Color:
	match state:
		STATE_LOST:
			return COL_LOST
		STATE_ZERO:
			return COL_ZERO
		STATE_LIVE:
			return COL_LIVE
	return COL_ZERO

## The lost state carries a full red edge, the other two a quiet one.
static func border_for(state: String) -> Color:
	if state == STATE_LOST:
		return COL_LOST
	return Color(0.43, 0.42, 0.34, 0.59)

## While the civilian panel is open the chip reads as pressed: a deeper fill and
## the amber edge, so the player sees which chip the panel belongs to.
const COL_PRESSED_FILL: Color = Color(0.16, 0.12, 0.07, 0.99)
const COL_PRESSED_EDGE: Color = Color("#c9a25a")

static func chip_fill(pressed: bool) -> Color:
	return COL_PRESSED_FILL if pressed else Color(0.062, 0.070, 0.058, 0.86)

static func chip_edge(state: String, pressed: bool) -> Color:
	return COL_PRESSED_EDGE if pressed else border_for(state)

static func chip_edge_w(pressed: bool) -> float:
	return 1.4 if pressed else 1.0

static func uses_art(state: String) -> bool:
	return state == STATE_LIVE or state == STATE_LOST or state == STATE_ZERO

## Font scale: the phone-wide HUD draws the chip at 1.3, the desktop bar at 1.0.
## The test is the same one `CFGameUI.is_phone_wide` uses.
static func font_scale(viewport: Vector2) -> float:
	if viewport.x >= 1400.0 and viewport.y <= 760.0 and viewport.x / maxf(viewport.y, 1.0) >= 1.95:
		return 1.3
	return 1.0

static func pad_left(scale: float) -> float:
	return PAD_LEFT_130 if scale >= 1.3 else PAD_LEFT_100

static func gap_text(scale: float) -> float:
	return GAP_TEXT_130 if scale >= 1.3 else GAP_TEXT_100

static func font_px(scale: float) -> int:
	return 20 if scale >= 1.3 else 15

## Characters in the still plate's own count text, "CIVILIANS 6".
const TEXT_CHARS: int = 11

## The plate is as wide as the count needs: the still plates carry one digit,
## and each extra digit adds its own width.
static func chip_size(total: int, dead: int, scale: float) -> Vector2:
	var base: float = CHIP_W_130 if scale >= 1.3 else CHIP_W_100
	var extra_digit: float = DIGIT_W_130 if scale >= 1.3 else DIGIT_W_100
	var digits: int = str(alive(total, dead)).length()
	var h: float = CHIP_H_130 if scale >= 1.3 else CHIP_H_100
	return Vector2(base + float(maxi(0, digits - 1)) * extra_digit, h)

static func bar_height(scale: float) -> float:
	return BAR_H_130 if scale >= 1.3 else BAR_H_100

static func map_x(viewport: Vector2, scale: float) -> float:
	return viewport.x - (MAP_X_FROM_END_130 if scale >= 1.3 else MAP_X_FROM_END_100)

## Right aligned 12 px left of the MAP button, centred in the top bar.
static func chip_rect(viewport: Vector2, total: int, dead: int, scale: float) -> Rect2:
	var s: Vector2 = chip_size(total, dead, scale)
	var bar: float = bar_height(scale)
	return Rect2(map_x(viewport, scale) - GAP_TO_MAP - s.x, (bar - s.y) * 0.5, s.x, s.y)

## The chip rect for a mission with a civilian limit: as wide as the lost
## counter needs, still right aligned 12 px left of the MAP button.
static func chip_rect_limited(viewport: Vector2, total: int, dead: int, limit: int, scale: float) -> Rect2:
	if limit <= 0:
		return chip_rect(viewport, total, dead, scale)
	var w: float = text_width(chip_text(total, dead, limit), scale)
	var h: float = CHIP_H_130 if scale >= 1.3 else CHIP_H_100
	var bar: float = bar_height(scale)
	return Rect2(map_x(viewport, scale) - GAP_TO_MAP - w, (bar - h) * 0.5, w, h)

# ---------------------------------------------------------------------------
# Art, loaded by name
# ---------------------------------------------------------------------------

## The first name the mark hook tries, whether it loaded or not.
static func first_path(paths: Array) -> String:
	return "" if paths.is_empty() else String(paths[0])

static func mark_paths(state: String) -> Array:
	return MARK_ART.get(state, [])

static func chip_paths(state: String) -> Array:
	return CHIP_ART.get(state, [])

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

static func load_mark(state: String) -> Texture2D:
	return load_texture(mark_paths(state))

static func load_chip(state: String) -> Texture2D:
	return load_texture(chip_paths(state))

## The drawn stand-in for the art: the same person shape as the marker, a head
## over shoulders, and a cut across the body when the civilian is lost. It is
## used when neither art set is on the branch, so the chip never goes missing.
static func draw_mark(ci: CanvasItem, center: Vector2, state: String, tint: Color) -> void:
	var body: Color = tint
	var key: Color = Color(0.94, 0.91, 0.83, 0.9)
	if state == STATE_LOST:
		body = COL_LOST
	elif state == STATE_ZERO:
		body = COL_ZERO
	ci.draw_circle(center + Vector2(0.0, -7.0), 4.2, key)
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-7.0, 12.0),
		center + Vector2(-5.0, 0.0),
		center + Vector2(5.0, 0.0),
		center + Vector2(7.0, 12.0),
	]), body)
	if state == STATE_LOST:
		ci.draw_line(center + Vector2(-8.0, 12.0), center + Vector2(-2.0, -2.0), key, 2.0, true)

# ---------------------------------------------------------------------------
# Runtime tracker
# ---------------------------------------------------------------------------

## The count and the hold the HUD draws from. Feed it the sim counts each frame.
var total: int = 0
var dead: int = 0
var limit: int = 0
var lost_left: float = 0.0
var state: String = STATE_OFF
var _seen_dead: int = 0

func reset() -> void:
	total = 0
	dead = 0
	limit = 0
	lost_left = 0.0
	state = STATE_OFF
	_seen_dead = 0

## Take the counts from the sim. A rise in the dead count starts the lost hold.
func observe(total_now: int, dead_now: int, limit_now: int = 0) -> void:
	limit = limit_now
	if total_now != total:
		total = total_now
		_seen_dead = dead_now
		dead = dead_now
		lost_left = 0.0
		state = state_for(total, dead, lost_left)
		return
	dead = dead_now
	if dead > _seen_dead:
		_seen_dead = dead
		lost_left = LOST_HOLD_S
	elif dead < _seen_dead:
		# The dead count can only fall when a new battle starts, so the hold goes.
		_seen_dead = dead
		lost_left = 0.0
	state = state_for(total, dead, lost_left)

## Run the hold down, then pick the state.
func tick(dt: float) -> void:
	if lost_left > 0.0:
		lost_left = maxf(0.0, lost_left - maxf(0.0, dt))
	state = state_for(total, dead, lost_left)
	# At zero there is no live count left to flag, so the hold is done.
	if state == STATE_ZERO:
		lost_left = 0.0

## Observe and tick in one call, as the HUD does each frame.
func update(total_now: int, dead_now: int, dt: float, limit_now: int = 0) -> String:
	observe(total_now, dead_now, limit_now)
	tick(dt)
	return state

func is_lost() -> bool:
	return state == STATE_LOST

func text() -> String:
	return chip_text(total, dead, limit)
