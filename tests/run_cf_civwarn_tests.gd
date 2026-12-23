extends SceneTree
## Civilian and collateral warning suite: the eleven files, their sizes, the nine
## slice flat centres, the lost and limit bands differing, the stamp rim, the
## hatch tiling with no seam, the two marks, the manifest rows and the doc.
## Run: godot --headless --path . -s tests/run_cf_civwarn_tests.gd

const DIR := "res://art/cfcivwarn/"
const SLICES: Array = [
	{"id": "civwarn_band_9slice", "file": "civwarn_band_9slice_640x72.png", "w": 640, "h": 72, "m": 24},
	{"id": "civwarn_band_limit_9slice", "file": "civwarn_band_limit_9slice_640x72.png", "w": 640, "h": 72, "m": 24},
	{"id": "civwarn_stamp_9slice", "file": "civwarn_stamp_9slice_512x160.png", "w": 512, "h": 160, "m": 32},
]
const RULE := {"id": "civwarn_rule_512x8", "file": "civwarn_rule_512x8.png", "w": 512, "h": 8}
const HATCH := {"id": "civwarn_hatch_64x64", "file": "civwarn_hatch_64x64.png", "w": 64, "h": 64}
const MARKS: Array = [
	{"file": "civwarn_mark_lost_128.png", "size": 128, "limit": false},
	{"file": "civwarn_mark_lost_96.png", "size": 96, "limit": false},
	{"file": "civwarn_mark_lost_64.png", "size": 64, "limit": false},
	{"file": "civwarn_mark_limit_128.png", "size": 128, "limit": true},
	{"file": "civwarn_mark_limit_96.png", "size": 96, "limit": true},
	{"file": "civwarn_mark_limit_64.png", "size": 64, "limit": true},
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
	print("=== Counterfire civilian warning art tests ===")
	for e in SLICES:
		_test_slice(e)
	_test_rule()
	_test_hatch()
	for m in MARKS:
		_test_mark(m)
	_test_bands_differ()
	_test_stamp_centre()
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
	var ref: Color = img.get_pixel(m + 2, img.get_height() / 2)
	var flat: bool = true
	for y: int in range(m, img.get_height() - m):
		for x: int in range(m, img.get_width() - m):
			if img.get_pixel(x, y) != ref:
				flat = false
				break
		if not flat:
			break
	check(flat, "flat slice centre " + id)
	# the border must carry ink on all four sides, so no edge is empty
	var top: int = 0
	for x: int in range(0, img.get_width(), 3):
		if img.get_pixel(x, 1).a > 0.2:
			top += 1
	check(top > 10, "top edge is inked " + id)


func _test_rule() -> void:
	var img: Image = _load(String(RULE["file"]))
	if img.is_empty():
		return
	check_eq(img.get_size(), Vector2i(512, 8), "rule is 512 by 8")
	check(img.detect_alpha() != Image.ALPHA_NONE, "rule has an alpha channel")
	# both ends are the same solid tick, so tiling in x shows no step
	var left: Color = img.get_pixel(1, 4)
	var right: Color = img.get_pixel(510, 4)
	check(left == right, "rule ends match", "%s vs %s" % [str(left), str(right)])
	check(left.a > 0.5, "rule end test tick is solid")
	# the hairline runs the whole width somewhere on the row
	var lit: int = 0
	for x: int in range(8, 504):
		if img.get_pixel(x, 4).a > 0.2:
			lit += 1
	check(lit > 400, "rule hairline runs across", str(lit))


func _test_hatch() -> void:
	var img: Image = _load(String(HATCH["file"]))
	if img.is_empty():
		return
	check_eq(img.get_size(), Vector2i(64, 64), "hatch is 64 by 64")
	check(img.detect_alpha() != Image.ALPHA_NONE, "hatch has an alpha channel")
	var wrap_x: float = 0.0
	var wrap_y: float = 0.0
	var inside: float = 0.0
	var n: int = 0
	for i: int in range(64):
		wrap_x += absf(_val(img.get_pixel(63, i)) - _val(img.get_pixel(0, i)))
		wrap_y += absf(_val(img.get_pixel(i, 63)) - _val(img.get_pixel(i, 0)))
		inside += absf(_val(img.get_pixel(32, i)) - _val(img.get_pixel(31, i)))
		n += 1
	wrap_x /= float(n)
	wrap_y /= float(n)
	inside /= float(n)
	check(wrap_x <= inside * 2.0 + 0.05, "hatch wraps in x (edge %.3f, inside %.3f)" % [wrap_x, inside])
	check(wrap_y <= inside * 2.0 + 0.05, "hatch wraps in y (edge %.3f, inside %.3f)" % [wrap_y, inside])


func _val(c: Color) -> float:
	return (c.a + c.r + c.g + c.b) / 4.0


func _test_mark(e: Dictionary) -> void:
	var img: Image = _load(String(e["file"]))
	if img.is_empty():
		return
	var size: int = int(e["size"])
	check_eq(img.get_size(), Vector2i(size, size), "mark is %d square" % size)
	check(img.detect_alpha() != Image.ALPHA_NONE, "mark has an alpha channel " + String(e["file"]))
	# a mark is mostly clear: the ink is a ring and a bar, well under half the box
	var ink: int = 0
	for y: int in range(size):
		for x: int in range(size):
			if img.get_pixel(x, y).a > 0.4:
				ink += 1
	var share: float = float(ink) / float(size * size)
	check(share > 0.05 and share < 0.55, "mark reads as a ring not a block (%.2f ink)" % share)
	# the mark is red family: red above green on the inked pixels
	var r: float = 0.0
	var g: float = 0.0
	for y: int in range(size):
		for x: int in range(size):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.4:
				r += c.r
				g += c.g
	check(r > g, "mark is red ink " + String(e["file"]))


func _test_bands_differ() -> void:
	var lost: Image = _load("civwarn_band_9slice_640x72.png")
	var limit: Image = _load("civwarn_band_limit_9slice_640x72.png")
	if lost.is_empty() or limit.is_empty():
		return
	var diff: int = 0
	for y: int in range(lost.get_height()):
		for x: int in range(lost.get_width()):
			if lost.get_pixel(x, y) != limit.get_pixel(x, y):
				diff += 1
	check(diff > 400, "lost and limit bands are different states", str(diff))
	# the limit band has amber in it, the lost band does not
	var lost_amber: int = _count_near(lost, Color(0.79, 0.64, 0.35))
	var limit_amber: int = _count_near(limit, Color(0.79, 0.64, 0.35))
	check(limit_amber > 20, "limit band carries amber limit ticks", str(limit_amber))
	check_eq(lost_amber, 0, "lost band has no amber")


func _count_near(img: Image, c: Color) -> int:
	var n: int = 0
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var p: Color = img.get_pixel(x, y)
			if p.a > 0.4 and absf(p.r - c.r) < 0.06 and absf(p.g - c.g) < 0.06 and absf(p.b - c.b) < 0.06:
				n += 1
	return n


func _test_stamp_centre() -> void:
	var img: Image = _load("civwarn_stamp_9slice_512x160.png")
	if img.is_empty():
		return
	# the centre is clear, so the mission draws its own word on top
	var ink: int = 0
	for y: int in range(40, 120, 2):
		for x: int in range(40, 472, 2):
			if img.get_pixel(x, y).a > 0.2:
				ink += 1
	check_eq(ink, 0, "stamp centre is clear for the word")
	# the rim is inked on all four sides
	check(_row_ink(img, 2) > 300, "stamp top rim is inked")
	check(_row_ink(img, 157) > 300, "stamp bottom rim is inked")
	var col: int = 0
	for y: int in range(0, img.get_height(), 3):
		if img.get_pixel(2, y).a > 0.2:
			col += 1
	check(col > 40, "stamp left rim is inked")


func _row_ink(img: Image, y: int) -> int:
	var n: int = 0
	for x: int in range(img.get_width()):
		if img.get_pixel(x, y).a > 0.2:
			n += 1
	return n


func _test_manifest() -> void:
	var f := FileAccess.open(DIR + "civwarn_manifest.json", FileAccess.READ)
	check(f != null, "set manifest opens")
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	check(data is Dictionary, "set manifest parses")
	if not (data is Dictionary):
		return
	var dict: Dictionary = data as Dictionary
	check_eq(str(dict.get("set", "")), "cf_civwarn", "set manifest names the set")
	check(bool(dict.get("no_text", false)), "set manifest states the no text rule")
	var layouts: Array = dict.get("layouts", []) as Array
	check(layouts.has("1280x720") and layouts.has("1080x608"), "set manifest lists both layouts")
	var files: Array = dict.get("files", []) as Array
	check_eq(files.size(), 11, "set manifest lists all eleven sheets")
	for row: Variant in files:
		var entry: Dictionary = row as Dictionary
		var p: String = str(entry.get("path", ""))
		var img := Image.new()
		check(img.load("res://" + p) == OK, "set manifest file exists " + p)
		check(int(entry.get("w", 0)) == img.get_width() and int(entry.get("h", 0)) == img.get_height(),
			"set manifest size matches " + p)
		check(bool(entry.get("no_text", false)), "set manifest row says no text " + p)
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
			check_eq(str(row.get("file", "")), "cfcivwarn/" + String(e["file"]), "art manifest file " + id)
			check_eq(str(row.get("category", "")), "ui_runtime", "art manifest category " + id)
	check(ids.has("civwarn_rule_512x8"), "art manifest lists civwarn_rule_512x8")
	check(ids.has("civwarn_hatch_64x64"), "art manifest lists civwarn_hatch_64x64")
	for mk in MARKS:
		check(ids.has(String(mk["file"]).get_basename()), "art manifest lists " + String(mk["file"]).get_basename())
	var summary: Dictionary = m.get("summary", {}) as Dictionary
	check_eq(int(summary.get("sheet_entries", 0)), (m.get("sheets", []) as Array).size(), "summary sheet count matches")


func _test_doc() -> void:
	var f := FileAccess.open("res://docs/art-cf-civwarn.md", FileAccess.READ)
	check(f != null, "doc opens")
	if f == null:
		return
	var text: String = f.get_as_text()
	for e in SLICES:
		check(text.contains(String(e["file"])), "doc names " + String(e["file"]))
	check(text.contains("civwarn_hatch_64x64.png"), "doc names the hatch tile")
	check(text.contains("No text"), "doc states the no text rule")
	check(text.contains("24 px"), "doc states the band border")
	check(text.contains("32 px"), "doc states the stamp border")
	check(text.contains("wiring"), "doc says what game code still has to do")
