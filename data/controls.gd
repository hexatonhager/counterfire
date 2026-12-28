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
## screen shows and the button each one starts on. The keyboard has its own
## table below (KEY_ACTIONS), with the same shape.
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

## The desktop keys the battle drives, in listing order, with the label the
## settings screen shows and the key each one starts on. A key is a Godot
## KEY_* value. The digits, Escape, Enter and the zoom keys keep their fixed
## place, so a player can never take a key the game needs to get back out.
const KEY_ACTIONS: Array = [
	{"id": "pause", "label": "PAUSE", "key": KEY_SPACE},
	{"id": "suppress", "label": "SUPPRESS", "key": KEY_S},
	{"id": "rally", "label": "RALLY", "key": KEY_R},
	{"id": "resupply", "label": "RESUPPLY", "key": KEY_A},
	{"id": "hold", "label": "HOLD", "key": KEY_O},
	{"id": "prone", "label": "PRONE", "key": KEY_P},
	{"id": "hold_fire", "label": "HOLD FIRE", "key": KEY_H},
	{"id": "fire_mode", "label": "FIRE MODE", "key": KEY_F},
	{"id": "support", "label": "FIRE SUPPORT", "key": KEY_M},
	{"id": "mine", "label": "LAY MINE", "key": KEY_V},
	{"id": "ied", "label": "LAY IED", "key": KEY_I},
	{"id": "clear", "label": "CLEAR ORDNANCE", "key": KEY_C},
]

## The keys a rebind row can put an action on, in listing order: the letters and
## the space bar. Escape, Enter, the digits and the zoom keys are left out on
## purpose, so no rebind can lock the player out of the screens.
const KEYS: Array = [
	KEY_A, KEY_B, KEY_C, KEY_D, KEY_E, KEY_F, KEY_G, KEY_H, KEY_I, KEY_J,
	KEY_K, KEY_L, KEY_M, KEY_N, KEY_O, KEY_P, KEY_Q, KEY_R, KEY_S, KEY_T,
	KEY_U, KEY_V, KEY_W, KEY_X, KEY_Y, KEY_Z, KEY_SPACE,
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

## The action a pad event asks for. Keys have their own table (KEY_ACTIONS) and
## their own lookup (key_action_for), so a pad rebind never moves a key.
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

## The one short line a swap puts on the settings page: the button this action
## holds now and the action that took the button it gave up, so a player who
## rebinds sees where the button they lost went. Empty when the rebind put the
## action on a button no other action held, since nothing moved.
static func swap_note(before: Dictionary, after: Dictionary, action: String) -> String:
	if not action_ids().has(action):
		return ""
	var now: int = int(after.get(action, -1))
	var was: int = int(before.get(action, -1))
	if now == was or now < 0 or was < 0:
		return ""
	for a in ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		if id != action and int(before.get(id, -1)) == now and int(after.get(id, -1)) == was:
			return "%s ON %s  \u00b7  %s TOOK %s" % [label(action), button_name(now), label(id), button_name(was)]
	return ""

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

# ---------------------------------------------------------------------------
# Desktop keyboard
# ---------------------------------------------------------------------------

## The keyboard action ids in listing order.
static func key_ids() -> Array:
	var out: Array = []
	for a in KEY_ACTIONS:
		out.append(String((a as Dictionary)["id"]))
	return out

## The label a settings row shows for a keyboard action.
static func key_label(action: String) -> String:
	for a in KEY_ACTIONS:
		if String((a as Dictionary)["id"]) == action:
			return String((a as Dictionary)["label"])
	return action.to_upper()

## The keyboard layout a new game starts with.
static func key_defaults() -> Dictionary:
	var out: Dictionary = {}
	for a in KEY_ACTIONS:
		out[String((a as Dictionary)["id"])] = int((a as Dictionary)["key"])
	return out

## One clean keyboard layout from what a settings file held: every action is
## present, every value is a key the game lists, and an action the file does not
## name keeps its default.
static func clean_keys(raw: Variant) -> Dictionary:
	var out: Dictionary = key_defaults()
	if not (raw is Dictionary):
		return out
	var src: Dictionary = raw
	for a in KEY_ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		var v: Variant = src.get(id, null)
		var k: int = -1
		if v is int or v is float:
			k = int(v)
		if KEYS.has(k):
			out[id] = k
	return out

## The key an action sits on.
static func key_for(bindings: Dictionary, action: String) -> int:
	return int(bindings.get(action, -1))

## The plain name of a key, so a row reads "SPACE" or "S" instead of a number.
static func key_name(key: int) -> String:
	var s: String = OS.get_keycode_string(key)
	if s == "":
		return str(key)
	return s.to_upper()

## The action a pressed key asks for, or "" for a key the game does not use.
## When two actions share a key, the first in KEY_ACTIONS wins.
static func key_action_for(bindings: Dictionary, key: int) -> String:
	for a in KEY_ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		if int(bindings.get(id, -1)) == key:
			return id
	return ""

## Put one action on one key. The key is taken from any other action that holds
## it, and that action is left with the key this one gave up, so no action is
## ever left with no key at all.
static func key_rebind(bindings: Dictionary, action: String, key: int) -> Dictionary:
	if not key_ids().has(action) or not KEYS.has(key):
		return bindings.duplicate()
	var out: Dictionary = bindings.duplicate()
	var old: int = int(out.get(action, -1))
	for a in KEY_ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		if id != action and int(out.get(id, -1)) == key:
			out[id] = old
			break
	out[action] = key
	return out

## Every keyboard action with the key it holds now, in listing order, for a
## settings screen to draw one row each.
static func key_rows(bindings: Dictionary) -> Array:
	var out: Array = []
	for a in KEY_ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		var k: int = key_for(bindings, id)
		out.append({
			"id": id,
			"label": key_label(id),
			"key": k,
			"key_name": key_name(k),
		})
	return out
