class_name CFPickerInput
extends RefCounted
## Pre-match force picker input: keys, pad buttons and the left stick, so a
## player on a phone with a pad can pick a force and start with no mouse.
## Audit item C3 took this out of main.gd; the behaviour is the same and
## main.gd keeps thin wrappers with the old names.


## Returns true when the picker used the event.
static func input(main: Node, event: InputEvent) -> bool:
	if main.screen != "menu" or main.menu_page != "custom_loadout":
		return false
	var action: String = CFLoadoutNav.action_for(event, main.settings.pad_bindings if main.settings != null else {})
	if action == "":
		if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) < CFLoadoutNav.STICK_DEADZONE:
			main._stick_armed = true
		return false
	if event is InputEventKey and (event as InputEventKey).echo:
		# A held key repeats: the second copy would confirm or start again.
		return false
	if event is InputEventJoypadMotion:
		# One step per stick push: the stick arms again only after it centres.
		if not main._stick_armed:
			return false
		main._stick_armed = false
	return action(main, action)


## A finger drag, a wheel turn or a mouse drag over the row list scrolls it, so
## a phone can reach a row the list does not fit. Returns true when the event
## moved the list and must not reach the battle.
static func drag(main: Node, event: InputEvent) -> bool:
	if main.screen != "menu" or main.menu_page != "custom_loadout" or main.loadout_attach_open:
		return false
	var count: int = main.loadout_slots.size()
	if count <= 0:
		return false
	var vp: Vector2 = Vector2(main.screen_size)
	var band: Rect2 = CFGameUI.loadout_list_band(vp, count)
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			# A press on the rows starts a drag. A tap still selects its row.
			if band.has_point(t.position):
				main.loadout_drag_pointer = t.index
				main.loadout_drag_px = 0.0
		elif t.index == main.loadout_drag_pointer:
			main.loadout_drag_pointer = -1
			main.loadout_drag_px = 0.0
		return false
	if event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index != main.loadout_drag_pointer:
			return false
		# A finger moving up the glass moves the list to later rows.
		return drag_by(main, -d.relative.y)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed or not band.has_point(mb.position):
			return false
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			return rows(main, -1)
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return rows(main, 1)
		return false
	return false

## Moves the list by a drag of this many pixels. Positive moves to later rows.
## The pixels that do not fill a whole row ride on to the next drag event.
static func drag_by(main: Node, moved_px: float) -> bool:
	var count: int = main.loadout_slots.size()
	var step: float = CFGameUI.loadout_row_step(Vector2(main.screen_size), count)
	main.loadout_drag_px += moved_px
	var whole: int = CFLoadoutNav.drag_rows(main.loadout_drag_px, step)
	if whole == 0:
		return false
	main.loadout_drag_px -= float(whole) * step
	return rows(main, whole)

## Moves the first visible row by a whole number of rows, and brings the focus
## along when the drag would leave it outside the window.
static func rows(main: Node, delta: int) -> bool:
	var count: int = main.loadout_slots.size()
	var vp: Vector2 = Vector2(main.screen_size)
	var vis: int = CFGameUI.loadout_visible_rows(vp)
	var moved: Dictionary = CFLoadoutNav.drag_window(main.loadout_scroll_first, delta, main.loadout_slot_index, vis, count)
	if int(moved["first"]) == main.loadout_scroll_first and int(moved["focus"]) == main.loadout_slot_index:
		return false
	main.loadout_scroll_first = int(moved["first"])
	main.loadout_slot_index = int(moved["focus"])
	main.loadout_last_index = main.loadout_slot_index
	main.play_ui_sound()
	return true

## One picker action: up and down move the row focus and wrap, left and right
## change the focused squad and wrap, confirm takes the squad and starts the
## battle from the last row, back leaves the picker and keeps the old choice.
static func action(main: Node, action: String) -> bool:
	if main.loadout_slots.is_empty():
		return false
	var count: int = main.loadout_slots.size()
	# With the attachment panel open the pad reads the panel first: back closes
	# it, confirm keeps the picks, and left and right change the first slot.
	if main.loadout_attach_open:
		var open_kind: String = String(main.loadout_choices[clampi(main.loadout_attach_slot, 0, maxi(0, main.loadout_choices.size() - 1))]) if not main.loadout_choices.is_empty() else ""
		var open_slots: Array = CFSquadAttachments.slots_for(open_kind)
		match action:
			"back", "confirm":
				main.loadout_attach_open = false
				main.play_ui_sound()
				return true
			"left", "right":
				if not open_slots.is_empty():
					main._handle_ui({"action": "loadout_attach_pick", "data": [String(open_slots[0]), -1 if action == "left" else 1], "rect": Rect2()}, Vector2.ZERO)
				return true
		return false
	match action:
		"up":
			main.loadout_slot_index = CFLoadoutNav.step(main.loadout_slot_index, -1, count)
			main.play_ui_sound()
		"down":
			main.loadout_slot_index = CFLoadoutNav.step(main.loadout_slot_index, 1, count)
			main.play_ui_sound()
		"left", "right":
			var dir: int = -1 if action == "left" else 1
			main._handle_ui({"action": "loadout_step", "data": [main.loadout_slot_index, dir], "rect": Rect2()}, Vector2.ZERO)
		"confirm":
			main.loadout_dirty = true
			main.play_ui_sound("ui_confirm")
			if CFLoadoutNav.starts_battle(main.loadout_slot_index, count):
				main._handle_ui({"action": "custom_start", "data": null, "rect": Rect2()}, Vector2.ZERO)
				return true
		"back":
			# BACK from the picker returns to map select, where the old brief's
			# BACK went.
			main.menu_page = "custom_map" if main.loadout_context == "custom" else "existing"
			main.play_ui_sound()
		_:
			return false
	main.loadout_last_index = main.loadout_slot_index
	return true
