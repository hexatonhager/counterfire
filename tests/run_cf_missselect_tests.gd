extends SceneTree
## Mission select backdrop suite: the three files, their sizes, the darkness of
## the band the mission rows sit on, the horizon light, and the manifest ids.
## Run: godot --headless --path . -s tests/run_cf_missselect_tests.gd

const BGS: Array = [
	{"w": 1280, "h": 720, "id": "missselect_bg_1280"},
	{"w": 1920, "h": 1080, "id": "missselect_bg_1920"},
	{"w": 960, "h": 540, "id": "missselect_bg_960"},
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

func _initialize() -> void:
	print("=== Counterfire mission select backdrop tests ===")
	for e in BGS:
		_test_file(e)
	_test_manifest()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _load(e: Dictionary) -> Image:
	var path: String = "res://art/missselect/bg_%d.png" % int(e["w"])
	var img: Image = Image.new()
	var err: int = img.load(path)
	if err != OK:
		return null
	return img

func _bright(img: Image, x0: float, y0: float, x1: float, y1: float) -> float:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var sx: int = max(1, int(w / 160))
	var sy: int = max(1, int(h / 90))
	var total: float = 0.0
	var n: int = 0
	var x: int = int(x0 * w)
	while x < int(x1 * w):
		var y: int = int(y0 * h)
		while y < int(y1 * h):
			var c: Color = img.get_pixel(x, y)
			total += (c.r + c.g + c.b) / 3.0 * 255.0
			n += 1
			y += sy
		x += sx
	return total / max(1, n)

func _test_file(e: Dictionary) -> void:
	var tag: String = "%dx%d" % [int(e["w"]), int(e["h"])]
	var img: Image = _load(e)
	check(img != null, "file loads " + tag)
	if img == null:
		return
	check(img.get_width() == int(e["w"]) and img.get_height() == int(e["h"]),
		"size is " + tag, "%dx%d" % [img.get_width(), img.get_height()])
	check(img.get_format() == Image.FORMAT_RGB8 or img.get_format() == Image.FORMAT_RGBA8,
		"format is 8 bit colour " + tag)

	# The mission rows sit on the left 30 per cent. That band must stay dark.
	var left: float = _bright(img, 0.0, 0.08, 0.30, 0.95)
	check(left < 40.0, "left band is dark " + tag, "%.1f" % left)
	# The horizon band carries the only strong light, so it reads above the sky.
	var sky: float = _bright(img, 0.35, 0.02, 0.95, 0.30)
	var horizon: float = _bright(img, 0.35, 0.44, 0.95, 0.55)
	check(horizon > sky + 4.0, "horizon is brighter than the sky " + tag,
		"sky %.1f horizon %.1f" % [sky, horizon])
	# The bottom band under the deploy row is dark too.
	var bottom: float = _bright(img, 0.32, 0.86, 0.95, 0.99)
	check(bottom < 40.0, "bottom band is dark " + tag, "%.1f" % bottom)
	# No fully white pixels: nothing in the picture should fight a bone label.
	var max_lum: float = 0.0
	var x: int = 0
	while x < img.get_width():
		var y: int = 0
		while y < img.get_height():
			var c: Color = img.get_pixel(x, y)
			max_lum = max(max_lum, (c.r + c.g + c.b) / 3.0 * 255.0)
			y += max(1, int(img.get_height() / 90))
		x += max(1, int(img.get_width() / 160))
	check(max_lum < 140.0, "no bright white in the picture " + tag, "%.1f" % max_lum)

	# The road leads into the town: the centre bottom is not pure soot flat.
	var road: float = _bright(img, 0.50, 0.80, 0.72, 0.95)
	var corner: float = _bright(img, 0.02, 0.95, 0.12, 0.99)
	check(road >= corner - 6.0, "road reads above the near corner " + tag,
		"road %.1f corner %.1f" % [road, corner])

func _test_manifest() -> void:
	var f: FileAccess = FileAccess.open("res://art/manifest.json", FileAccess.READ)
	check(f != null, "manifest opens")
	if f == null:
		return
	var m: Dictionary = JSON.parse_string(f.get_as_text())
	check(m.has("sheets"), "manifest has sheets")
	if not m.has("sheets"):
		return
	var ids: Dictionary = {}
	for s in m["sheets"]:
		ids[s.get("id", "")] = s
	for e in BGS:
		var id: String = e["id"]
		check(ids.has(id), "manifest lists " + id)
		if ids.has(id):
			var s: Dictionary = ids[id]
			check(s.get("file", "") == "missselect/bg_%d.png" % int(e["w"]),
				"manifest file for " + id, str(s.get("file", "")))
			var sz: Array = s.get("size_px", [])
			check(sz.size() == 2 and int(sz[0]) == int(e["w"]) and int(sz[1]) == int(e["h"]),
				"manifest size for " + id, str(sz))
			check(s.get("category", "") == "ui_runtime", "manifest category for " + id)
