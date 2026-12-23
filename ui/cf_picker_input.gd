class_name CFPickerInput
extends RefCounted
## Pre-match force picker input: keys, pad buttons and the left stick, so a
## player on a phone with a pad can pick a force and start with no mouse.
## Audit item C3 moved this out of main.gd; the behaviour is the same and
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
			main.menu_page = "custom_briefing" if main.loadout_context == "custom" else "existing"
			main.play_ui_sound()
		_:
			return false
	main.loadout_last_index = main.loadout_slot_index
	return true
