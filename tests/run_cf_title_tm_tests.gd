extends SceneTree
## Counterfire trademark mark tests (branch freebuff/cf-title-tm):
##  - one constant holds the mark, written as an escape, so no source file holds
##    the literal symbol;
##  - the four visible places show the brand with the mark exactly once: the main
##    menu title, the pause header, the mission select header, the debrief header;
##  - the mark never reaches a package name, node name, file name, folder name,
##    project setting, catalogue or API string.
##
## Run: godot --headless --path . -s tests/run_cf_title_tm_tests.gd

## The mark, as an escape. The literal symbol is never written in this file, so
## the walk below may use one constant for it.
const TM := "\u2122"
## Plain names that must never carry the mark.
const PLAIN := "COUNTERFIRE"

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire title mark tests ===")
	test_constant()
	test_visible_places()
	test_source_wiring()
	test_walk()
	print("CHECKS: %d   FAILURES: %d" % [passed + failed, failed])
	for f in failures:
		print("FAILED: ", f)
	quit(0 if failed == 0 else 1)

func test_constant() -> void:
	check(CFTitleMark.TM == TM, "the constant holds the mark")
	check(CFTitleMark.NAME == PLAIN, "the plain name is the game name", CFTitleMark.NAME)
	check(CFTitleMark.BRAND == PLAIN + TM, "the brand is the name plus the mark", CFTitleMark.BRAND)
	check(CFTitleMark.shows_mark_once(CFTitleMark.BRAND), "the brand shows the mark once", CFTitleMark.BRAND)
	check(CFTitleMark.brand() == CFTitleMark.BRAND, "the brand helper returns the brand line")

func test_visible_places() -> void:
	var brand := CFTitleMark.brand()
	check(brand.begins_with(PLAIN), "the menu title starts with the name", brand)
	check(CFTitleMark.shows_mark_once(brand), "the main menu title shows the mark once", brand)
	# The menu title is the brand and nothing else, so the big word on the title
	# screen carries the mark.
	check(brand == PLAIN + TM, "the menu title is the plain name with the mark", brand)
	var pause := CFTitleMark.pause_line("03:12", "SINGLE PLAYER")
	check(pause.begins_with(CFTitleMark.BRAND), "the pause header starts with the brand", pause)
	check(CFTitleMark.shows_mark_once(pause), "the pause header shows the mark once", pause)
	check(pause.contains("TACTICAL CLOCK") and pause.contains("03:12"), "the pause header keeps its clock", pause)
	var missions := CFTitleMark.mission_header()
	check(missions.begins_with(CFTitleMark.BRAND), "the mission select header starts with the brand", missions)
	check(CFTitleMark.shows_mark_once(missions), "the mission select header shows the mark once", missions)
	check(missions.contains("MISSIONS"), "the mission select header keeps its page name", missions)
	var report := CFTitleMark.report_header("MISSION  /  FIRST CONTACT")
	check(report.begins_with(CFTitleMark.BRAND), "the debrief header starts with the brand", report)
	check(CFTitleMark.shows_mark_once(report), "the debrief header shows the mark once", report)
	check(report.contains("AFTER-ACTION REPORT"), "the debrief header keeps its report line", report)
	check(report.contains("FIRST CONTACT"), "the debrief header keeps the mission it is given", report)
	# A mark written twice is caught.
	check(not CFTitleMark.shows_mark_once(PLAIN + TM + TM), "a doubled mark is not shown once")

func test_source_wiring() -> void:
	var path := "res://ui/game_ui.gd"
	check(FileAccess.file_exists(path), "the UI script is there")
	var src := FileAccess.get_file_as_string(path)
	check(src.contains("CFTitleMark.brand()"), "the menu title draws the brand helper")
	check(src.contains("CFTitleMark.pause_line("), "the pause header uses the pause line")
	check(src.contains("CFTitleMark.mission_header()"), "the mission select header uses its header")
	check(src.contains("CFTitleMark.report_header("), "the debrief header uses its header")
	# The two menu titles are each drawn twice, once as a dark shadow and once in
	# the real colour, so the brand helper is called four times. The small brand
	# labels on the battle HUD are outside this job and stay as they are.
	check(src.count("CFTitleMark.brand()") == 4, "both drawn menu titles, shadow and real, use the brand", str(src.count("CFTitleMark.brand()")))

## The mark must not be anywhere but in visible words built by the helper.
func test_walk() -> void:
	var bad_names: Array = []
	var bad_files: Array = []
	_walk("res://", bad_names, bad_files)
	check(bad_names.is_empty(), "no folder or file name holds the mark", str(bad_names))
	check(bad_files.is_empty(), "no source, scene, data or settings file holds the mark", str(bad_files))
	# The helper is the only place the escape builds the mark, and it does it from
	# an escape, so this very scan can look for the literal symbol.
	var helper := FileAccess.get_file_as_string("res://ui/cf_title_mark.gd")
	check(helper.contains("CFTitleMark"), "the helper script is there")
	check(not helper.contains(TM), "the helper writes the mark as an escape, not the symbol")
	# Project settings and package strings stay plain.
	var proj := FileAccess.get_file_as_string("res://project.godot")
	check(not proj.contains(TM), "project settings hold no mark")
	check(proj.contains("config/name="), "the project still has its name setting")

func _walk(dir: String, bad_names: Array, bad_files: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name == "." or name == ".." or name == ".git" or name == ".godot":
			name = d.get_next()
			continue
		var full := dir.path_join(name)
		if d.current_is_dir():
			if name.contains(TM):
				bad_names.append(full)
			_walk(full, bad_names, bad_files)
		else:
			if name.contains(TM):
				bad_names.append(full)
			var ext := name.get_extension().to_lower()
			if ext in ["gd", "tscn", "tres", "cfg", "json", "md", "txt", "godot", "import", "uid", "svg", "csv"]:
				if FileAccess.get_file_as_string(full).contains(TM):
					bad_files.append(full)
		name = d.get_next()
	d.list_dir_end()
