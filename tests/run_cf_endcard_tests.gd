extends SceneTree
## End of mission card suite: the sixteen files, their sizes, the nine slice
## flat centres, the win and fail bands differing in colour, the rule tiling
## with no seam, the shield marks, the manifest rows and the doc.
## Run: godot --headless --path . -s tests/run_cf_endcard_tests.gd

const DIR := "res://art/cfendcard/"
const SLICES: Array = [
	{"id": "endcard_panel_9slice", "file": "endcard_panel_9slice_384x384.png", "w": 384, "h": 384, "m": 40},
	{"id": "endcard_band_win_9slice", "file": "endcard_band_win_9slice_640x96.png", "w": 640, "h": 96, "m": 28},
	{"id": "endcard_band_fail_9slice", "file": "endcard_band_fail_9slice_640x96.png", "w": 640, "h": 96, "m": 28},
	{"id": "endcard_reason_9slice", "file": "endcard_reason_9slice_512x112.png", "w": 512, "h": 112, "m": 20},
	{"id": "endcard_pay_9slice", "file": "endcard_pay_9slice_448x64.png", "w": 448, "h": 64, "m": 14},
	{"id": "endcard_button_9slice", "file": "endcard_button_9slice_256x72.png", "w": 256, "h": 72, "m": 16},
	{"id": "endcard_button_hover_9slice", "file": "endcard_button_hover_9slice_256x72.png", "w": 256, "h": 72, "m": 16},
	{"id": "endcard_button_secondary_9slice", "file": "endcard_button_secondary_9slice_256x72.png", "w": 256, "h": 72, "m": 16},
	{"id": "endcard_button_secondary_hover_9slice", "file": "endcard_button_secondary_hover_9slice_256x72.png", "w": 256, "h": 72, "m": 16},
]
const RULE := {"id": "endcard_rule_512x8", "file": "endcard_rule_512x8.png", "w": 512, "h": 8}
const BADGES: Array = [
	"endcard_badge_win_128.png", "endcard_badge_win_96.png", "endcard_badge_win_64.png",
	"endcard_badge_fail_128.png", "endcard_badge_fail_96.png", "endcard_badge_fail_64.png",
]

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


func check_eq(a: Variant, b: Variant, name: String) -> void:
	check(a == b, name, "%s vs %s" % [str(a), str(b)])


func _initialize() -> void:
	print("=== Counterfire end of mission card tests ===")
	for e in SLICES:
		_test_slice(e)
	_test_rule()
	for b in BADGES:
		_test_badge(b)
	_test_bands()
	_test_manifest()
	_test_doc()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)


func _load(file: String) -> Image:
	var img := Image.new()
	var err: int = img.load(DIR + file)
	check(err == OK, "file loads " + file)
	return img


func _test_slice(e: Dictionary) -> void:
	var id: String = String(e["id"])
	var img: Image = _load(String(e["file"]))
	if img.is_empty():
		return
	check(img.get_width() == int(e["w"]) and img.get_height() == int(e["h"]),
		"%s is %dx%d" % [id, int(e["w"]), int(e["h"])],
		"%dx%d" % [img.get_width(), img.get_height()])
	check(img.detect_alpha() != Image.ALPHA_NONE, "has an alpha channel " + id)
	# the inside of the border is one flat colour, so a stretch cannot show a seam
	var m: int = int(e["m"])
	var ref: Color = img.get_pixel(m + 1, img.get_height() / 2)
	var flat: bool = true
	for y: int in range(m, img.get_height() - m):
		for x: int in range(m, img.get_width() - m):
			var c: Color = img.get_pixel(x, y)
			if not c.is_equal_approx(ref):
				flat = false
				break
		if not flat:
			break
	check(flat, "%s is flat inside margin %d" % [id, m])
	check(ref.a > 0.85, "%s centre is solid" % id, "%.2f" % ref.a)
	# the outer edge is the soot frame, not a bright line
	var edge: Color = img.get_pixel(0, img.get_height() / 2)
	check(edge.r < 0.16 and edge.g < 0.16 and edge.b < 0.16, "outer edge is soot " + id)


func _test_rule() -> void:
	var img: Image = _load(String(RULE["file"]))
	if img.is_empty():
		return
	check(img.get_width() == int(RULE["w"]) and img.get_height() == int(RULE["h"]), "rule is 512x8")
	# the hairline runs edge to edge, so the half pixel row stays continuous
	var y: int = img.get_height() / 2
	var left: Color = img.get_pixel(0, y)
	var right: Color = img.get_pixel(img.get_width() - 1, y)
	check(left.a > 0.4 and right.a > 0.4, "rule touches both edges", "%.2f %.2f" % [left.a, right.a])
	var mid: Color = img.get_pixel(img.get_width() / 2, y)
	check(mid.a > 0.2, "rule centre hairline is drawn", "%.2f" % mid.a)
	# the amber tick sits at each end, so a stretch does not repeat it mid row
	var w: int = img.get_width()
	check(img.get_pixel(2, y).r > img.get_pixel(2, y).b + 0.1, "rule left tick is amber")
	check(img.get_pixel(w - 3, y).r > img.get_pixel(w - 3, y).b + 0.1, "rule right tick is amber")
	# thin sheet: nothing but the rule row band is painted
	check(img.get_pixel(w / 2, 0).a < 0.05 and img.get_pixel(w / 2, img.get_height() - 1).a < 0.05,
		"rule keeps clear top and bottom rows")


func _test_badge(file: String) -> void:
	var img: Image = _load(file)
	if img.is_empty():
		return
	var s: int = 128 if file.ends_with("128.png") else (96 if file.ends_with("96.png") else 64)
	check(img.get_width() == s and img.get_height() == s, "%s is %d" % [file, s])
	check(img.detect_alpha() != Image.ALPHA_NONE, "%s has an alpha channel" % file)
	check(img.get_pixel(0, 0).a < 0.05, "%s corner is clear" % file)
	# the shield fills the middle with a strong body colour
	var mid: Color = img.get_pixel(s / 2, s / 2)
	check(mid.a > 0.8, "%s centre is solid" % file, "%.2f" % mid.a)
	var body: Color = img.get_pixel(s / 2, int(s * 0.42))
	if file.contains("_win_"):
		check(body.r > body.b + 0.15, "%s win body is warm" % file, str(body))
	else:
		check(body.r > body.g and body.r > body.b, "%s fail body is red" % file, str(body))


func _test_bands() -> void:
	var win: Image = _load("endcard_band_win_9slice_640x96.png")
	var fail: Image = _load("endcard_band_fail_9slice_640x96.png")
	if win.is_empty() or fail.is_empty():
		return
	var cw: Color = win.get_pixel(320, 48)
	var cf: Color = fail.get_pixel(320, 48)
	check(cw.r > cw.b + 0.15, "win band centre is amber", str(cw))
	check(cf.r > cf.g + 0.15 and cf.g > cf.b, "fail band centre is red", str(cf))
	check(not cw.is_equal_approx(cf), "win and fail bands are different colours")
	# the left cap is darker than the body, and it stays inside the border
	var cap_w: Color = win.get_pixel(2, 48)
	check(cap_w.r < cw.r, "band left cap is darker than the body")


func _test_manifest() -> void:
	var f := FileAccess.open(DIR + "endcard_manifest.json", FileAccess.READ)
	check(f != null, "set manifest opens")
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	check(data is Dictionary, "set manifest parses")
	if not (data is Dictionary):
		return
	var dict: Dictionary = data as Dictionary
	check(bool(dict.get("no_text", true)) == true, "set manifest says no text")
	check_eq(str(dict.get("set", "")), "cf_endcard", "set manifest names the set")
	var files: Array = dict.get("files", []) as Array
	check_eq(files.size(), 16, "set manifest lists 16 files")
	for row: Variant in files:
		var entry: Dictionary = row as Dictionary
		var p: String = str(entry.get("path", ""))
		var img: Image = Image.new()
		check(img.load("res://" + p) == OK, "set manifest file exists " + p)
		check(int(entry.get("w", 0)) == img.get_width() and int(entry.get("h", 0)) == img.get_height(),
			"set manifest size matches " + p)
	# the project manifest carries every sheet as ui runtime
	var mf := FileAccess.open("res://art/manifest.json", FileAccess.READ)
	check(mf != null, "art manifest opens")
	if mf == null:
		return
	var m: Dictionary = JSON.parse_string(mf.get_as_text()) as Dictionary
	var ids: Dictionary = {}
	for s: Variant in m.get("sheets", []) as Array:
		ids[str((s as Dictionary).get("id", ""))] = s
	for e in SLICES:
		var id: String = String(e["id"])
		check(ids.has(id), "art manifest lists " + id)
		if ids.has(id):
			var row: Dictionary = ids[id] as Dictionary
			check_eq(str(row.get("file", "")), "cfendcard/" + String(e["file"]), "art manifest file " + id)
			check_eq(str(row.get("category", "")), "ui_runtime", "art manifest category " + id)
	check(ids.has("endcard_rule_512x8"), "art manifest lists endcard_rule_512x8")
	for b in BADGES:
		check(ids.has(b.get_basename()), "art manifest lists " + b.get_basename())
	var summary: Dictionary = m.get("summary", {}) as Dictionary
	check_eq(int(summary.get("sheet_entries", 0)), (m.get("sheets", []) as Array).size(), "summary sheet count matches")


func _test_doc() -> void:
	var f := FileAccess.open("res://docs/art-cf-endcard.md", FileAccess.READ)
	check(f != null, "doc opens")
	if f == null:
		return
	var text: String = f.get_as_text()
	for e in SLICES:
		check(text.contains(String(e["file"])), "doc names " + String(e["file"]))
	check(text.contains("no text"), "doc states the no text rule")
	check(text.contains("40 px"), "doc states the panel border")
	check(text.contains("wiring"), "doc says what game code still has to do")
