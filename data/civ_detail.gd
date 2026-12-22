class_name CFCivDetail
extends RefCounted
## The small civilian panel under the top bar chip.
##
## A tap on the chip opens it. It shows the mission's saved, lost and allowed
## civilians, each with its number, and the mission limit. It closes on a tap
## outside it, on Escape and on pad B, and no key reaches the battle while it is
## open.
##
## Plain boxes and text only. No art, no icons: the drawn fallback is the panel.

const PANEL_W_100: float = 300.0
const PANEL_W_130: float = 360.0
const PAD_100: float = 14.0
const PAD_130: float = 18.0
const TITLE_H_100: float = 30.0
const TITLE_H_130: float = 38.0
const ROW_H_100: float = 26.0
const ROW_H_130: float = 32.0
const VALUE_GAP_100: float = 18.0
const VALUE_GAP_130: float = 24.0
## Space between the chip and the panel, and the least space to a screen edge.
const GAP_TO_CHIP: float = 8.0
const MARGIN: float = 8.0

const TITLE: String = "CIVILIANS IN THIS MISSION"

static func scale_for(viewport: Vector2) -> float:
	return CFCivHud.font_scale(viewport)

static func panel_w(scale: float) -> float:
	return PANEL_W_130 if scale >= 1.3 else PANEL_W_100

static func pad(scale: float) -> float:
	return PAD_130 if scale >= 1.3 else PAD_100

static func title_h(scale: float) -> float:
	return TITLE_H_130 if scale >= 1.3 else TITLE_H_100

static func row_h(scale: float) -> float:
	return ROW_H_130 if scale >= 1.3 else ROW_H_100

static func title_px(scale: float) -> int:
	return 20 if scale >= 1.3 else 15

static func row_px(scale: float) -> int:
	return 18 if scale >= 1.3 else 14

## The four numbers, in the order the panel shows them. ALLOWED is the civilians
## the mission started with, the number the chip counts down from. The mission
## limit is the one the mission fails past, so it is shown as its own row and as
## NONE when the mission has no limit.
static func rows(total: int, dead: int, limit: int) -> Array:
	var t: int = maxi(0, total)
	var d: int = maxi(0, mini(dead, t))
	var out: Array = []
	out.append({"label": "SAVED", "value": str(CFCivHud.alive(t, d))})
	out.append({"label": "LOST", "value": str(dead)})
	out.append({"label": "ALLOWED", "value": str(t)})
	out.append({"label": "MISSION LIMIT", "value": str(limit) if limit > 0 else "NONE"})
	return out

## Panel height from its title and its rows.
static func panel_h(scale: float, count: int) -> float:
	return pad(scale) * 2.0 + title_h(scale) + row_h(scale) * float(maxi(1, count))

## Under the chip, right edges lined up, and always inside the screen.
static func panel_rect(viewport: Vector2, chip: Rect2, count: int, scale: float) -> Rect2:
	var w: float = panel_w(scale)
	var h: float = panel_h(scale, count)
	var x: float = chip.end.x - w
	x = clampf(x, MARGIN, maxf(MARGIN, viewport.x - MARGIN - w))
	var y: float = chip.end.y + GAP_TO_CHIP
	y = clampf(y, MARGIN, maxf(MARGIN, viewport.y - MARGIN - h))
	return Rect2(x, y, w, h)

## The panel area including a little slack, so a tap on its edge counts as a tap
## on the panel and not as a tap on the battle behind it.
static func touch_rect(panel: Rect2) -> Rect2:
	return panel.grow(4.0)

static func title_rect(panel: Rect2, scale: float) -> Rect2:
	var p: float = pad(scale)
	return Rect2(panel.position.x + p, panel.position.y + p, panel.size.x - p * 2.0, title_h(scale))

static func row_rects(panel: Rect2, count: int, scale: float) -> Array:
	var p: float = pad(scale)
	var top: float = panel.position.y + p + title_h(scale)
	var out: Array = []
	for i in range(maxi(0, count)):
		out.append(Rect2(panel.position.x + p, top + row_h(scale) * float(i), panel.size.x - p * 2.0, row_h(scale)))
	return out

## Escape and pad B close the panel.
static func key_closes(key: int) -> bool:
	return key == KEY_ESCAPE

static func pad_closes(button: int) -> bool:
	return button == JOY_BUTTON_B

## Every key and pad button is spent on the panel while it is open: the close
## keys close it, anything else does nothing and never reaches the battle.
const RESULT_CLOSE: String = "close"
const RESULT_SWALLOW: String = "swallow"
const RESULT_BODY: String = "body"

static func key_result(key: int) -> String:
	return RESULT_CLOSE if key_closes(key) else RESULT_SWALLOW

static func pad_result(button: int) -> String:
	return RESULT_CLOSE if pad_closes(button) else RESULT_SWALLOW

## A tap inside the panel is a tap on its body, so the panel keeps it and the
## battle behind it never sees it. A tap anywhere else closes the panel.
static func tap_result(touch: Vector2, panel: Rect2) -> String:
	return RESULT_BODY if touch_rect(panel).has_point(touch) else RESULT_CLOSE
