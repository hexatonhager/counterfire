extends SceneTree
## C3 step 2: the force picker's input lives in ui/cf_picker_input.gd and
## main.gd keeps thin wrappers with the old names. Behaviour is covered by
## run_cf_picker_input_tests, run_cf_picker_row_tests and run_cf_picker_focus_tests;
## this suite checks the split itself so the file cannot creep back.

var checks: int = 0
var failures: int = 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func _init() -> void:
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	var picker_src: String = FileAccess.get_file_as_string("res://ui/cf_picker_input.gd")
	var main_lines: int = main_src.split("\n").size()
	check(main_lines < 3700, "main.gd is under 3,700 lines (%d)" % main_lines)
	check(picker_src.contains("class_name CFPickerInput"), "the picker file carries its class name")
	check(picker_src.contains("static func input(main: Node, event: InputEvent) -> bool"), "the picker takes the input event")
	check(picker_src.contains("static func action(main: Node, action: String) -> bool"), "the picker takes one action")
	check(picker_src.contains("CFLoadoutNav.action_for(event, main.settings.pad_bindings"), "the picker reads the nav table with the remap")
	check(picker_src.contains("CFLoadoutNav.STICK_DEADZONE"), "the picker keeps the stick deadzone")
	check(picker_src.contains("main._stick_armed = false"), "one step per stick push is kept")
	check(picker_src.contains("event as InputEventKey).echo"), "the held key guard is kept")
	check(main_src.contains("return CFPickerInput.input(self, event)"), "main sends the event to the picker")
	check(main_src.contains("return CFPickerInput.action(self, action)"), "main sends the action to the picker")
	check(not main_src.contains("CFLoadoutNav.starts_battle("), "the start row rule moved out of main.gd")
	check(main_src.contains("_picker_input(event)"), "the menu still calls the wrapper")
	print("CHECKS: %d FAILURES: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
