extends SceneTree
## Unused art suite: the 32 art PNGs that no code names and the art manifest
## does not list are check sheets that show a screen at 1080 and 1280 for a doc.
## The docs keep the picture, the phone build does not carry it.
## The list is kept by hand on purpose: art that code builds a path for at run
## time (the squad marks, the chip states) must never go in it.
## Run: godot --headless --path . -s res://tests/run_cf_unused_art_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

const SHEETS: Array = [
	"art/cfcivchipbar/civbar_live_1080.png",
	"art/cfcivchipbar/civbar_live_1280.png",
	"art/cfcivchipbar/civbar_longest_1080.png",
	"art/cfcivchipbar/civbar_longest_1280.png",
	"art/cfcivchipbar/civbar_lost_1080.png",
	"art/cfcivchipbar/civbar_lost_1280.png",
	"art/cfcivchipbar/civbar_zero_1080.png",
	"art/cfcivchipbar/civbar_zero_1280.png",
	"art/cfcivchipbar/civchip_live_1080.png",
	"art/cfcivchipbar/civchip_live_1280.png",
	"art/cfcivchipbar/civchip_lost_1080.png",
	"art/cfcivchipbar/civchip_lost_1280.png",
	"art/cfcivchipbar/civchip_sizes_1to1.png",
	"art/cfcivfailbanner/marks/civilian_48.png",
	"art/cfcivsafebanner/marks/civilian_48.png",
	"art/cfcivsafebanner/read_apart_18px.png",
	"art/cfslimcheck/slim_1080_font100.png",
	"art/cfslimcheck/slim_1080_font130.png",
	"art/cfslimcheck/slim_1280_font100.png",
	"art/cfslimcheck/slim_1280_font130.png",
	"art/cfsquadpicker/picker_1080_font100.png",
	"art/cfsquadpicker/picker_1080_font100_real.png",
	"art/cfsquadpicker/picker_1080_font130.png",
	"art/cfsquadpicker/picker_1080_font130_real.png",
	"art/cfsquadpicker/picker_1280_font100.png",
	"art/cfsquadpicker/picker_1280_font100_real.png",
	"art/cfsquadpicker/picker_1280_font130.png",
	"art/cfsquadpicker/picker_1280_font130_real.png",
	"art/cfsquadsheet/sqsheet_1080_font130_m32.png",
	"art/cfsquadsheet/sqsheet_1080_font130_m48.png",
	"art/cfsquadsheet/sqsheet_1280_font100_m32.png",
	"art/cfsquadsheet/sqsheet_1280_font100_m48.png",
]

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _code_text() -> String:
	var all: String = ""
	for path in ["res://art/manifest.json", "res://art/game_manifest.json"]:
		if FileAccess.file_exists(path):
			all += FileAccess.get_file_as_string(path)
	var dirs: Array = ["res://data", "res://ui", "res://sim", "res://game", "res://scenes"]
	for d in dirs:
		var files: Array = []
		_scan_text(d, files)
		for f in files:
			all += FileAccess.get_file_as_string(String(f))
	return all

func _scan_text(dir_path: String, out: Array) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while name != "":
		if not name.begins_with("."):
			var full: String = dir_path.path_join(name)
			if dir.current_is_dir():
				_scan_text(full, out)
			elif name.get_extension() in ["gd", "tscn", "tres"]:
				out.append(full)
		name = dir.get_next()
	dir.list_dir_end()

func _exclude_filter() -> String:
	var src: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	var i: int = src.find("exclude_filter=\"")
	if i < 0:
		return ""
	var start: int = i + "exclude_filter=\"".length()
	var end: int = src.find("\"", start)
	return src.substr(start, end - start) if end > start else ""

func _initialize() -> void:
	print("=== Counterfire unused art tests ===")
	var code: String = _code_text()
	var excluded: Array = _exclude_filter().split(",")
	var missing: Array = []
	var named: Array = []
	var shipped: Array = []
	var total: int = 0
	for p0 in SHEETS:
		var p: String = String(p0)
		if not FileAccess.file_exists("res://" + p):
			missing.append(p)
			continue
		if code.contains(p) or code.contains(p.get_file()):
			named.append(p)
		if not excluded.has(p):
			shipped.append(p)
		total += FileAccess.get_file_as_bytes("res://" + p).size()
	check(SHEETS.size() == 32, "the sheet list holds 32 files", str(SHEETS.size()))
	check(missing.is_empty(), "every sheet is still on disk", ", ".join(missing))
	check(named.is_empty(), "no sheet is named in code or the manifest", ", ".join(named))
	check(shipped.is_empty(), "no sheet ships in the Android pack", ", ".join(shipped))
	check(_exclude_filter().contains("tests/*"), "the filter still drops the test folder")
	check(_exclude_filter().contains("*.md"), "the filter still drops markdown")
	print("SHEETS: ", SHEETS.size(), "  BYTES KEPT OUT: ", total)
	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
