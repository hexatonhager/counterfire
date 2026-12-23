extends SceneTree
## Duplicate art suite: no two PNGs under art/ may hold the same bytes.
## Audit item B3. Run: godot --headless --path . -s res://tests/run_cf_dup_art_tests.gd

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

func _sha256(path: String) -> String:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

func _png_paths(dir_path: String, out: Array) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while name != "":
		if not name.begins_with("."):
			var full: String = dir_path.path_join(name)
			if dir.current_is_dir():
				_png_paths(full, out)
			elif name.get_extension() == "png":
				out.append(full)
		name = dir.get_next()
	dir.list_dir_end()

func _initialize() -> void:
	print("=== Counterfire duplicate art tests ===")
	var paths: Array = []
	_png_paths("res://art", paths)
	var by_hash: Dictionary = {}
	for p0 in paths:
		var p: String = String(p0)
		var h: String = _sha256(p)
		if not by_hash.has(h):
			by_hash[h] = []
		(by_hash[h] as Array).append(p)
	var groups: Array = []
	for h in by_hash.keys():
		var g: Array = by_hash[h]
		if g.size() > 1:
			g.sort()
			groups.append(", ".join(g))
	groups.sort()
	check(groups.is_empty(), "no two art PNGs hold the same bytes", " | ".join(groups))
	check(paths.size() > 0, "the art scan finds PNG files", str(paths.size()))

	var hooks: String = FileAccess.get_file_as_string("res://data/cf_art_hooks.gd")
	check(not hooks.contains("safebanner_1280_font100_allkept_m48.png"), "the hook does not name the removed 1280 alias")
	check(not hooks.contains("safebanner_1080_font130_allkept_m48.png"), "the hook does not name the removed 1080 alias")
	var gen: String = FileAccess.get_file_as_string("res://tools/art_cf_civ_safe_banner/gen_safe.py")
	check(not gen.contains("safebanner_%s_allkept_m48.png"), "the safe banner tool no longer writes the alias")

	print("ART PNGS: ", paths.size(), "  DISTINCT BYTES: ", by_hash.size())
	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
