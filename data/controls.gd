class_name CFControls
extends RefCounted
## Controller remap. Every pad button the game uses belongs to one named action,
## and the player can put any action on any button. The bindings are plain data,
## saved with the player settings, so the same file can be moved to another game
## that keeps this action list.
##
## A button is a Godot JOY_BUTTON_* value. Defaults keep the layout the game has
## always had: the d-pad for the four moves, A to confirm, and B to go back or to
## close the civilian panel.

## The actions the pad drives, in listing order, with the label the settings
## screen shows and the button each one starts on.
const ACTIONS: Array = [
	{"id": "up", "label": "MOVE UP", "button": JOY_BUTTON_DPAD_UP},
	{"id": "down", "label": "MOVE DOWN", "button": JOY_BUTTON_DPAD_DOWN},
	{"id": "left", "label": "MOVE LEFT", "button": JOY_BUTTON_DPAD_LEFT},
	{"id": "right", "label": "MOVE RIGHT", "button": JOY_BUTTON_DPAD_RIGHT},
	{"id": "confirm", "label": "CONFIRM", "button": JOY_BUTTON_A},
	{"id": "back", "label": "BACK", "button": JOY_BUTTON_B},
	{"id": "close", "label": "CLOSE PANEL", "button": JOY_BUTTON_B},
]

## Plain names for the buttons a player is likely to use, so a settings row can
## read "A" or "D-PAD UP" instead of a number. An unknown value reads its number.
const BUTTON_NAMES: Dictionary = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "BACK",
	JOY_BUTTON_START: "START",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-PAD UP",
	JOY_BUTTON_DPAD_DOWN: "D-PAD DOWN",
	JOY_BUTTON_DPAD_LEFT: "D-PAD LEFT",
	JOY_BUTTON_DPAD_RIGHT: "D-PAD RIGHT",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
}

## The buttons the game can put an action on, in listing order, so a rebind row
## cycles the same set every time.
const BUTTONS: Array = [
	JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y,
	JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_BACK, JOY_BUTTON_START,
	JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
	JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK,
]

## The action ids in listing order.
static func action_ids() -> Array:
	var out: Array = []
	for a in ACTIONS:
		out.append(String((a as Dictionary)["id"]))
	return out

## The label a settings row shows for an action.
static func label(action: String) -> String:
	for a in ACTIONS:
		if String((a as Dictionary)["id"]) == action:
			return String((a as Dictionary)["label"])
	return action.to_upper()

## The default bindings, as a new game starts with them.
static func defaults() -> Dictionary:
	var out: Dictionary = {}
	for a in ACTIONS:
		out[String((a as Dictionary)["id"])] = int((a as Dictionary)["button"])
	return out

## One clean bindings dictionary from what a settings file held: every action is
## present, every value is a button the game lists, and an action the file does
## not name keeps its default. A bad value never takes a button away from the
## action that owns it.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = defaults()
	if not (raw is Dictionary):
		return out
	var src: Dictionary = raw
	for a in ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		var v: Variant = src.get(id, null)
		var b: int = -1
		if v is int or v is float:
			b = int(v)
		elif v is Array and not (v as Array).is_empty():
			b = int((v as Array)[0])
		if BUTTONS.has(b):
			out[id] = b
	return out

## The button an action sits on.
static func button_for(bindings: Dictionary, action: String) -> int:
	return int(bindings.get(action, -1))

## The plain name of a button, or its number when the game has no name for it.
static func button_name(button: int) -> String:
	return String(BUTTON_NAMES.get(button, str(button)))

## The action a pressed button asks for, or "" for a button the game does not
## use. When two actions share a button, the first in ACTIONS wins, which is why
## BACK is listed before CLOSE PANEL.
static func action_for_button(bindings: Dictionary, button: int) -> String:
	for a in ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		if int(bindings.get(id, -1)) == button:
			return id
	return ""

## The action an event asks for. Only pad buttons are remapped; keys keep their
## own fixed layout so a keyboard player is never locked out by a pad rebind.
static func action_for_event(bindings: Dictionary, event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		var b: InputEventJoypadButton = event
		if not b.pressed:
			return ""
		return action_for_button(bindings, b.button_index)
	return ""

## Put one action on one button. The button is taken from any other action that
## holds it, and the action that had it is left with the button this action gave
## up, so no action is ever left with no button at all.
static func rebind(bindings: Dictionary, action: String, button: int) -> Dictionary:
	if not action_ids().has(action) or not BUTTONS.has(button):
		return bindings.duplicate()
	var out: Dictionary = bindings.duplicate()
	var old: int = int(out.get(action, -1))
	for a in ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		if id != action and int(out.get(id, -1)) == button:
			out[id] = old
			break
	out[action] = button
	return out

## The next button in BUTTONS after the one the action sits on, so one settings
## row can cycle the whole list and wrap.
static func next_button(bindings: Dictionary, action: String, dir: int) -> int:
	var cur: int = button_for(bindings, action)
	var at: int = BUTTONS.find(cur)
	if at < 0:
		at = 0
	var n: int = BUTTONS.size()
	return int(BUTTONS[posmod(at + (1 if dir >= 0 else -1), n)])

## Every action with the button it holds now, in listing order, for a settings
## screen to draw one row each.
static func rows(bindings: Dictionary) -> Array:
	var out: Array = []
	for a in ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		var b: int = button_for(bindings, id)
		out.append({
			"id": id,
			"label": label(id),
			"button": b,
			"button_name": button_name(b),
		})
	return out
