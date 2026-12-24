extends SceneTree
## Selection ring suite: a runtime ui piece has no anchor, so the ring needs the
## cell centre as its draw point. The old code read the key straight off the
## piece, which threw "Invalid access to property or key 'anchor'" on every frame
## with a selected soldier and lost the art ring, and the same read sat unused in
## the HUD. Both now ask CFArt.ui_anchor.
## Run: godot --headless --path . -s tests/run_cf_ring_anchor_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

## Find the node that draws the soldiers, by its script.
func _dynamic_layer() -> Node:
	for n in get_root().find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s != null and String(s.resource_path).ends_with("view/dynamic_layer.gd"):
			return n
	return null

func test_piece() -> void:
	var p: Dictionary = CFArt.ui_runtime("selected", "selection_rings")
	check(not p.is_empty(), "the selected ring piece loads from the art sheet")
	check(p.has("texture") and p.has("region") and p.has("cell"), "the piece carries a texture, a region and a cell", str(p.keys()))
	check(not p.has("anchor"), "a runtime ui piece has no anchor, which is why the ring was lost", str(p.keys()))
	var cell: Vector2 = p["cell"]
	check(CFArt.ui_anchor(p) == cell * 0.5, "the ring anchor is the cell centre", str(CFArt.ui_anchor(p)))
	check(CFArt.ui_anchor(p) == Vector2(64, 64), "the 128 px ring anchors at (64, 64)", str(CFArt.ui_anchor(p)))

func test_anchor() -> void:
	check(CFArt.ui_anchor({"anchor": Vector2(2, 3), "cell": Vector2(10, 10)}) == Vector2(2, 3), "a piece that names an anchor keeps it")
	check(CFArt.ui_anchor({"cell": Vector2(20, 8)}) == Vector2(10, 4), "a piece with no anchor uses its cell centre")
	check(CFArt.ui_anchor({}) == Vector2(32, 32), "an empty piece still gives a point to draw around")

func test_draw() -> void:
	main._to_menu()
	main._start_mission("first_contact")
	main.world.ai_enabled = false
	var layer: Node = _dynamic_layer()
	check(layer != null, "the battle has its soldier layer")
	if layer == null:
		return
	# The ring path ran off the piece before; it now runs to the end. A draw call
	# outside _draw reports an error but does not stop the function, so the return
	# value says whether the anchor path was reached.
	var drawn: bool = bool(layer.call("_draw_ring", "selected", Vector2(40, 40), 0.42, 0.0, Color.WHITE))
	check(drawn, "the selected ring draws to the end of its path")
	var src: String = FileAccess.get_file_as_string("res://view/dynamic_layer.gd")
	check(src.contains("CFArt.ui_anchor(p)"), "the soldier layer draws the ring on the shared anchor")
	check(not src.contains("-p[\"anchor\"]"), "the soldier layer no longer reads an anchor off the piece")
	var ui_src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(ui_src.contains("CFArt.ui_anchor(p)"), "the HUD ring uses the same anchor")
	check(not ui_src.contains("-p[\"anchor\"]"), "the HUD ring no longer reads an anchor off the piece")
	var art_src: String = FileAccess.get_file_as_string("res://art/art_layer.gd")
	check(art_src.contains("static func ui_anchor("), "the anchor rule lives in one place")

func _initialize() -> void:
	print("=== Counterfire selection ring tests ===")
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	main.shot_mode = false
	test_piece()
	test_anchor()
	test_draw()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit()
