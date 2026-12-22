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
## "back", or "" for anything else.
static func action_for(event: InputEvent) -> String:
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
		var b: InputEventJoypadButton = event
		if not b.pressed:
			return ""
		match b.button_index:
			JOY_BUTTON_DPAD_UP:
				return "up"
			JOY_BUTTON_DPAD_DOWN:
				return "down"
			JOY_BUTTON_DPAD_LEFT:
				return "left"
			JOY_BUTTON_DPAD_RIGHT:
				return "right"
			JOY_BUTTON_A:
				return "confirm"
			JOY_BUTTON_B:
				return "back"
		return ""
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
