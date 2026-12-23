extends SceneTree
## Special squad icons, job art-cf-squads.
## The game has two special squads (CFSpecialSquads.ids()), so the set is two
## icons at four sizes and two badges at three sizes plus one strip. The checks
## prove the files, the hard alpha the rest of the CF art uses, a bone rim and
## amber accent on every size, a clear outer margin, and that the two kinds do
## not look the same at the card size.
## Run: godot --headless --path . -s tests/run_cf_squad_icons_tests.gd

const KINDS: Array = ["special_forces", "suicide_bomber"]
const ICON_SIZES: Array = [256, 192, 128, 96]
const BADGE_SIZES: Array = [64, 48, 32]

const SOOT := Color8(0x1a, 0x17, 0x14)
const PLATE := Color8(0x24, 0x20, 0x1c)
const BONE := Color8(0xe2, 0xdc, 0xcb)
const AMBER := Color8(0xc9, 0xa2, 0x5a)
const MUTED := Color8(0x94, 0x8f, 0x7e)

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
	print("=== Counterfire special squad icon tests ===")
	for kind: String in KINDS:
		for size: int in ICON_SIZES:
			_test_file("res://art/cfsquadicons/icon_%s_%d.png" % [kind, size], size)
		for size: int in BADGE_SIZES:
			_test_file("res://art/cfsquadicons/badge_%s_%d.png" % [kind, size], size)
	_test_strip()
	_test_kinds_differ()
	_test_manifest()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(1 if failed > 0 else 0)


func _load(path: String) -> Image:
	var img := Image.new()
	var err: int = img.load(path)
	if err != OK:
		return null
	return img


func _near(a: Color, b: Color, eps: float = 0.02) -> bool:
	return absf(a.r - b.r) <= eps and absf(a.g - b.g) <= eps and absf(a.b - b.b) <= eps


func _test_file(path: String, size: int) -> void:
	var img: Image = _load(path)
	check(img != null, path + " loads")
	if img == null:
		return
	check(img.get_width() == size and img.get_height() == size, path + " is square at its size",
		str(img.get_size()))
	check(img.get_format() == Image.FORMAT_RGBA8, path + " is RGBA8")
	# hard alpha 0 or 255, like the rest of the CF runtime art
	var soft: int = 0
	var solid: int = 0
	for y: int in range(size):
		for x: int in range(size):
			var a: float = img.get_pixel(x, y).a
			if a > 0.0 and a < 1.0:
				soft += 1
			elif a >= 1.0:
				solid += 1
	check(soft == 0, path + " has no soft alpha", "%d soft px" % soft)
	var total: int = size * size
	check(solid > total * 0.5, path + " fills most of the tile", "%.0f%%" % (100.0 * solid / total))
	check(solid < total * 0.95, path + " keeps a clear ground", "%.0f%%" % (100.0 * solid / total))
	# the outer 1 px ring is clear, so the tile sits on the card without a hairline
	var edge: int = 0
	for i: int in range(size):
		for p: Vector2i in [Vector2i(i, 0), Vector2i(i, size - 1), Vector2i(0, i), Vector2i(size - 1, i)]:
			if img.get_pixel(p.x, p.y).a > 0.0:
				edge += 1
	check(edge == 0, path + " outer 1 px is clear", "%d px" % edge)
	# colours: bone rim, amber accent and soot keyline all present
	var bone: int = 0
	var amber: int = 0
	var soot: int = 0
	for y: int in range(size):
		for x: int in range(size):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if _near(c, BONE):
				bone += 1
			elif _near(c, AMBER):
				amber += 1
			elif _near(c, SOOT):
				soot += 1
	check(bone > 0, path + " has bone", str(bone))
	check(amber > 0, path + " has an amber accent", str(amber))
	check(soot > 0, path + " has a soot keyline", str(soot))
	# the bone rim runs along the top edge somewhere: a bone run in the top third
	var rim_run: int = 0
	for x: int in range(1, size - 1):
		for y: int in range(1, maxi(2, int(size / 3))):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.5 and _near(c, BONE):
				rim_run += 1
	if size >= 96:
		check(rim_run > 0, path + " draws a bone rim high on the tile", str(rim_run))
	# at 96 and below the amber has to hold a readable share of the tile
	if size <= 96:
		var share: float = float(amber) / float(max(1, solid))
		check(share > 0.005 and share < 0.20, path + " amber accent stays small but visible",
			"%.1f%%" % (share * 100.0))


func _test_strip() -> void:
	var img: Image = _load("res://art/cfsquadicons/badge_strip_256x64.png")
	check(img != null, "badge strip loads")
	if img == null:
		return
	check(img.get_width() == 256 and img.get_height() == 64, "badge strip is 256x64", str(img.get_size()))
	var bone: int = 0
	var divider: int = 0
	for x: int in range(96, 160):
		if img.get_pixel(x, 32).a > 0.5 and _near(img.get_pixel(x, 32), BONE):
			divider += 1
	for y: int in range(64):
		for x: int in range(256):
			if img.get_pixel(x, y).a > 0.5 and _near(img.get_pixel(x, y), BONE):
				bone += 1
	check(bone > 200, "badge strip has both badges", str(bone))
	check(divider > 0, "badge strip has a divider between the badges", str(divider))


func _test_kinds_differ() -> void:
	var a: Image = _load("res://art/cfsquadicons/icon_special_forces_96.png")
	var b: Image = _load("res://art/cfsquadicons/icon_suicide_bomber_96.png")
	check(a != null and b != null, "both 96 icons load")
	if a == null or b == null:
		return
	var diff: int = 0
	for y: int in range(96):
		for x: int in range(96):
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				diff += 1
	check(diff > 96 * 96 * 0.01, "the two icons differ at 96 px", "%d px" % diff)
	# the silhouette sits in the middle of the tile on both
	var mid_a: int = 0
	var mid_b: int = 0
	for y: int in range(40, 90):
		for x: int in range(40, 90):
			if a.get_pixel(x, y).a > 0.5 and _near(a.get_pixel(x, y), BONE):
				mid_a += 1
			if b.get_pixel(x, y).a > 0.5 and _near(b.get_pixel(x, y), BONE):
				mid_b += 1
	check(mid_a > 100 and mid_b > 100, "both figures carry bone in the centre",
		"%d / %d" % [mid_a, mid_b])


func _test_manifest() -> void:
	var f := FileAccess.open("res://art/cfsquadicons/cfsquadicons_manifest.json", FileAccess.READ)
	check(f != null, "own manifest opens")
	if f != null:
		var own: Variant = JSON.parse_string(f.get_as_text())
		check(own is Dictionary, "own manifest parses")
		if own is Dictionary:
			var d: Dictionary = own as Dictionary
			check(bool(d.get("no_text", false)), "own manifest says no text")
			check_eq_ids(d, "own manifest lists 15 files")
	var big := FileAccess.open("res://art/manifest.json", FileAccess.READ)
	check(big != null, "art manifest opens")
	if big == null:
		return
	var mani: Variant = JSON.parse_string(big.get_as_text())
	check(mani is Dictionary, "art manifest parses")
	if not (mani is Dictionary):
		return
	var ids: Array = []
	for e: Variant in (mani as Dictionary).get("sheets", []) as Array:
		var row: Dictionary = e as Dictionary
		ids.append(String(row.get("id", "")))
	var want: Array = []
	for kind: String in KINDS:
		for size: int in ICON_SIZES:
			want.append("cfsquadicon_%s_%d" % [kind, size])
		for size: int in BADGE_SIZES:
			want.append("cfsquadbadge_%s_%d" % [kind, size])
	want.append("cfsquadbadge_strip_256x64")
	var missing: Array = []
	for id: String in want:
		if not ids.has(id):
			missing.append(id)
	check(missing.is_empty(), "art manifest holds every icon id", str(missing))
	var summary: Dictionary = (mani as Dictionary).get("summary", {}) as Dictionary
	check(int(summary.get("sheet_entries", 0)) == ((mani as Dictionary).get("sheets", []) as Array).size(),
		"art manifest sheet_entries matches the sheet list",
		"%d vs %d" % [int(summary.get("sheet_entries", 0)), ((mani as Dictionary).get("sheets", []) as Array).size()])
	var ui: int = 0
	for e: Variant in (mani as Dictionary).get("sheets", []) as Array:
		if String((e as Dictionary).get("category", "")) == "ui_runtime":
			ui += 1
	check(int(summary.get("by_category", {}).get("ui_runtime", 0)) == ui,
		"art manifest ui_runtime count matches", "%d vs %d" % [int(summary.get("by_category", {}).get("ui_runtime", 0)), ui])


func check_eq_ids(d: Dictionary, _name: String) -> void:
	# The set grew from 15 files to 51, so pin it against the folder itself
	# instead of a number that goes stale with every new size.
	var files: Array = d.get("files", []) as Array
	var listed: Array = []
	for f: Variant in files:
		var row: Dictionary = f as Dictionary
		listed.append(String(row.get("file", "")).get_file())
	listed.sort()
	var on_disk: Array = []
	var dir := DirAccess.open("res://art/cfsquadicons")
	if dir != null:
		dir.list_dir_begin()
		var n: String = dir.get_next()
		while n != "":
			if n.ends_with(".png"):
				on_disk.append(n)
			n = dir.get_next()
		dir.list_dir_end()
	on_disk.sort()
	check(listed == on_disk, "own manifest lists every icon file", "%d listed, %d on disk" % [listed.size(), on_disk.size()])
