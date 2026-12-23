extends SceneTree
## Briefing panel frame suite: the four files, their sizes, the border weight at
## the nine slice edges, the plate fill in the middle, the amber corner cuts and
## the manifest rows.
## Run: godot --headless --path . -s tests/run_cf_briefpanel_tests.gd

const SHEETS: Array = [
	{"id": "briefpanel_9slice", "file": "briefpanel/panel_9slice.png", "w": 96, "h": 96, "slice": true, "kind": "plate"},
	{"id": "briefpanel_header_9slice", "file": "briefpanel/header_9slice.png", "w": 96, "h": 32, "slice": true, "kind": "amber"},
	{"id": "briefpanel_edge_1280", "file": "briefpanel/panel_edge_1280.png", "w": 612, "h": 436, "slice": false, "kind": "plate"},
	{"id": "briefpanel_edge_1080", "file": "briefpanel/panel_edge_1080.png", "w": 612, "h": 364, "slice": false, "kind": "plate"},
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
	print("=== Counterfire briefing panel frame tests ===")
	for e in SHEETS:
		_test_sheet(e)
	_test_manifest()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _lum(c: Color) -> float:
	return (c.r + c.g + c.b) / 3.0 * 255.0

func _test_sheet(e: Dictionary) -> void:
	var id: String = e["id"]
	var img: Image = Image.new()
	var err: int = img.load("res://art/" + String(e["file"]))
	check(err == OK, "file loads " + id)
	if err != OK:
		return
	check(img.get_width() == int(e["w"]) and img.get_height() == int(e["h"]),
		"size is %dx%d %s" % [int(e["w"]), int(e["h"]), id],
		"%dx%d" % [img.get_width(), img.get_height()])
	check(img.detect_alpha() != Image.ALPHA_NONE, "has an alpha channel " + id)
	# The outer ring is the soot edge, so the frame sits on any screen.
	var edge: Color = img.get_pixel(0, int(e["h"]) / 2)
	check(_lum(edge) < 40.0, "outer edge is soot " + id, "%.1f" % _lum(edge))
	# An amber corner cut sits inside the 8 px corner square.
	var amber_found: bool = false
	var cx: int = 0
	while cx < 9:
		var cy: int = 0
		while cy < 9:
			var c: Color = img.get_pixel(cx, cy)
			if c.r > c.g and c.g > c.b and c.r > 0.6:
				amber_found = true
			cy += 1
		cx += 1
	check(amber_found, "corner cut is amber " + id)
	var mid: Color = img.get_pixel(int(e["w"]) / 2, int(e["h"]) / 2)
	if String(e["kind"]) == "amber":
		check(_lum(mid) > 100.0, "middle is the amber bar " + id, "%.1f" % _lum(mid))
	else:
		check(_lum(mid) < 60.0, "middle is a dark plate " + id, "%.1f" % _lum(mid))
	if bool(e["slice"]):
		# A nine slice repeats its middle: inside the border the centre column
		# stays in one tone band, so a stretched edge never shows a seam.
		var border: int = 16 if String(e["kind"]) == "plate" else 8
		var lo: float = 999.0
		var hi: float = -1.0
		var y: int = border
		while y < int(e["h"]) - border:
			var l: float = _lum(img.get_pixel(int(e["w"]) / 2, y))
			lo = min(lo, l)
			hi = max(hi, l)
			y += 1
		check(hi - lo < 40.0, "centre column is a flat band " + id, "%.1f..%.1f" % [lo, hi])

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
	for e in SHEETS:
		var id: String = e["id"]
		check(ids.has(id), "manifest lists " + id)
		if not ids.has(id):
			continue
		var s: Dictionary = ids[id]
		check(s.get("file", "") == String(e["file"]), "manifest file for " + id, str(s.get("file", "")))
		var sz: Array = s.get("size_px", [])
		check(sz.size() == 2 and int(sz[0]) == int(e["w"]) and int(sz[1]) == int(e["h"]),
			"manifest size for " + id, str(sz))
		check(s.get("category", "") == "ui_runtime", "manifest category for " + id)
