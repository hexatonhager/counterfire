extends SceneTree
## Jump bar layout cache suite, audit item C2. The bar used to build its layout
## anew every frame; now the layout is cached and rebuilt only when its inputs
## change, and a changed list still shows on the frame the caller reads it.
## Run: godot --headless --path . -s res://tests/run_cf_jump_layout_cache_tests.gd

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
	print("=== Counterfire jump bar layout cache tests ===")
	var vp: Vector2 = Vector2(1280, 720)
	var ui: CFGameUI = CFGameUI.new()

	# 1. The cache holds while the inputs hold.
	var a: Dictionary = ui.jump_layout(vp, 4, 8)
	check(ui.jump_layout_builds == 1, "the first call builds the layout", str(ui.jump_layout_builds))
	for i in range(600):
		var same: Dictionary = ui.jump_layout(vp, 4, 8)
		if not is_same(same, a):
			check(false, "a repeat call hands back the same layout", "frame " + str(i))
			break
	check(ui.jump_layout_builds == 1, "601 frames on one list build the layout once", str(ui.jump_layout_builds))

	# 2. The cached layout is the same layout the builder makes.
	var fresh: Dictionary = CFGameUI.big_battle_jump_layout(vp, 4, 8)
	check(is_same(a, ui.jump_layout(vp, 4, 8)), "the cache keeps returning the cached dict")
	check(a["rows"] == fresh["rows"] and a["per_row"] == fresh["per_row"], "cached rows and per-row match a fresh build", "%s vs %s" % [str(a["rows"]), str(fresh["rows"])])
	check(Vector2(a["button_size"]) == Vector2(fresh["button_size"]), "cached button size matches a fresh build")
	check(a["buttons"].size() == fresh["buttons"].size(), "cached button count matches a fresh build", "%d vs %d" % [a["buttons"].size(), fresh["buttons"].size()])
	var same_rect: bool = true
	for i in range(a["buttons"].size()):
		if Rect2(a["buttons"][i]) != Rect2(fresh["buttons"][i]):
			same_rect = false
	check(same_rect, "every cached button rect matches a fresh build")

	# 3. A squad list edit lands on the frame it happens.
	var b: Dictionary = ui.jump_layout(vp, 3, 8)
	check(ui.jump_layout_builds == 2, "a shorter squad list rebuilds", str(ui.jump_layout_builds))
	check(b["buttons"].size() == 3 + 8 + 1, "the layout read right after the edit has the new count", str(b["buttons"].size()))
	check(a["buttons"].size() != b["buttons"].size(), "the old layout is not handed back after an edit")
	var c: Dictionary = ui.jump_layout(vp, 5, 8)
	check(c["buttons"].size() == 5 + 8 + 1, "a longer squad list lands at once too", str(c["buttons"].size()))
	check(ui.jump_layout_builds == 3, "three list changes built three layouts", str(ui.jump_layout_builds))

	# 4. Sectors and viewport changes rebuild.
	ui.jump_layout(vp, 5, 6)
	check(ui.jump_layout_builds == 4, "a sector count change rebuilds", str(ui.jump_layout_builds))
	ui.jump_layout(Vector2(844, 390), 5, 6)
	check(ui.jump_layout_builds == 5, "a viewport change rebuilds", str(ui.jump_layout_builds))
	var phone: Dictionary = ui.jump_layout(Vector2(844, 390), 4, 8)
	check(Vector2(phone["button_size"]) != Vector2(fresh["button_size"]), "the phone viewport gets its own layout", "%s vs %s" % [str(phone["button_size"]), str(fresh["button_size"])])

	# 5. Cost, measured here: one cached frame against one built frame.
	var n: int = 20000
	var t0: int = Time.get_ticks_usec()
	for i in range(n):
		CFGameUI.big_battle_jump_layout(vp, 4, 8)
	var build_us: int = Time.get_ticks_usec() - t0
	ui = CFGameUI.new()
	ui.jump_layout(vp, 4, 8)
	t0 = Time.get_ticks_usec()
	for i in range(n):
		ui.jump_layout(vp, 4, 8)
	var cache_us: int = Time.get_ticks_usec() - t0
	print("COST: build %d us, cached %d us per frame over %d frames" % [build_us / n, cache_us / n, n])
	print("COST: %d builds for %d frames" % [ui.jump_layout_builds, n])
	check(build_us > 0, "the built frame cost was measured", str(build_us))
	check(cache_us * 2 < build_us, "a cached frame is less than half the built frame cost", "%d vs %d us" % [cache_us, build_us])

	# 6. The HUD draws through the cache.
	var src: String = CFUiSource.text()
	check(src.contains("var lay: Dictionary = jump_layout(Vector2(w, h), squads.size(), sector_n)") or src.contains("var lay: Dictionary = v.jump_layout(Vector2(w, h), squads.size(), sector_n)"), "the jump bar draws the cached layout")
	check(not src.contains("var lay: Dictionary = big_battle_jump_layout("), "the jump bar no longer builds it every frame")

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	ui.free()
	quit(0 if failed == 0 else 1)
