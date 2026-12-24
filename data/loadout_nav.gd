class_name CFLoadoutNav
extends RefCounted
## Keys, pad buttons and the left stick for the pre-match force picker.
##
## The picker is used on a phone with a pad as well as with a mouse, so the
## navigation lives here as small pure functions the tests can drive, and the
## screen calls them from `main.gd`.

## How far the left stick must move before it counts as a push.
const STICK_DEADZONE: float = 0.55

## The one action an event asks for: "up", "down", "left", "right", "confirm",
## "back", or "" for anything else. Pad buttons follow the remap in `bindings`
## (CFControls); an empty set uses the default pad layout. Keys keep their fixed
## layout.
static func action_for(event: InputEvent, bindings: Dictionary = {}) -> String:
	if event is InputEventKey:
		var k: InputEventKey = event
		if not k.pressed or k.echo:
			return ""
		match k.keycode:
			KEY_UP, KEY_W:
				return "up"
			KEY_DOWN, KEY_S:
				return "down"
			KEY_LEFT, KEY_A:
				return "left"
			KEY_RIGHT, KEY_D:
				return "right"
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				return "confirm"
			KEY_ESCAPE, KEY_BACKSPACE:
				return "back"
		return ""
	if event is InputEventJoypadButton:
		var use: Dictionary = bindings if not bindings.is_empty() else CFControls.defaults()
		var a: String = CFControls.action_for_event(use, event)
		if a == "close":
			return ""
		return a
	if event is InputEventJoypadMotion:
		var j: InputEventJoypadMotion = event
		return stick_action(j.axis, j.axis_value)
	return ""

## Left stick: up and down move the row focus, left and right change the squad.
static func stick_action(axis: int, value: float) -> String:
	if absf(value) < STICK_DEADZONE:
		return ""
	if axis == JOY_AXIS_LEFT_Y:
		return "down" if value > 0.0 else "up"
	if axis == JOY_AXIS_LEFT_X:
		return "right" if value > 0.0 else "left"
	return ""

## Focus moves one row, and wraps at both ends.
static func step(index: int, dir: int, count: int) -> int:
	if count <= 0:
		return 0
	return posmod(index + dir, count)

## Confirm on the last row takes the force into the battle, so the picker works
## end to end with no mouse.
static func starts_battle(index: int, count: int) -> bool:
	return count > 0 and index >= count - 1

## How many rows of the picker list fit between two edges, at the smallest row
## height the list uses. A list with more rows than this scrolls.
static func visible_rows(list_top: float, list_bottom: float, gap: float, min_row_h: float) -> int:
	var step: float = maxf(1.0, min_row_h + gap)
	return maxi(1, int(floor((list_bottom - list_top + gap) / step)))

## The first visible row for a focused row, so the focused row always stays
## inside the visible rows. The window follows the focus one row at a time and
## stops at both ends, so a wrapped focus lands back at the top of the list.
static func window_first(focus: int, visible: int, count: int) -> int:
	if count <= 0:
		return 0
	var vis: int = clampi(visible, 1, count)
	return clampi(focus - vis + 1, 0, count - vis)

## A first visible row kept inside the list. A finger drag moves this row on its
## own, without the focus.
static func scroll_first(first: int, visible: int, count: int) -> int:
	if count <= 0:
		return 0
	var vis: int = clampi(visible, 1, count)
	return clampi(first, 0, maxi(0, count - vis))

## The first visible row for a list that scrolls by hand and by focus: the saved
## row, pulled back only when the focused row would sit outside the window.
static func view_first(first: int, focus: int, visible: int, count: int) -> int:
	if count <= 0:
		return 0
	var vis: int = clampi(visible, 1, count)
	var top: int = scroll_first(first, vis, count)
	if focus < top:
		return clampi(focus, 0, maxi(0, count - vis))
	if focus >= top + vis:
		return clampi(focus - vis + 1, 0, maxi(0, count - vis))
	return top

## Rows a finger drag of this many pixels moves the list. One row per row step,
## and the leftover pixels ride on to the next drag event.
static func drag_rows(moved_px: float, row_step: float) -> int:
	if row_step <= 0.0:
		return 0
	return int(moved_px / row_step)

## The window and the focus after a drag, as `first` and `focus`. The window
## moves by the dragged rows and the focus comes along only when it would be
## left outside, so the focused row is always one of the drawn rows.
static func drag_window(first: int, rows: int, focus: int, visible: int, count: int) -> Dictionary:
	if count <= 0:
		return {"first": 0, "focus": 0}
	var vis: int = clampi(visible, 1, count)
	var top: int = scroll_first(first + rows, vis, count)
	var keep: int = clampi(focus, top, mini(count - 1, top + vis - 1))
	return {"first": top, "focus": keep}
