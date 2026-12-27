extends Node2D
## Sector names. They used to be drawn by the ground layer, so every roof hid a
## district name. They now have their own layer, added after the building layer,
## so a name reads above the roofs it sits on.

var world: RefCounted = null
var _drawn_map: String = ""

func _ready() -> void:
	pass

func refresh(world_ref: RefCounted) -> void:
	world = world_ref
	if world == null:
		return
	var mid: String = String(world.map_id)
	if mid != _drawn_map:
		_drawn_map = mid
		queue_redraw()

func _draw() -> void:
	if world == null:
		return
	if String(world.map_id) == CFMaps.TEST_ID:
		return
	var md: Dictionary = CFMaps.get_map(String(world.map_id))
	for sl in (md.get("sector_labels", []) as Array):
		var sd: Dictionary = sl
		var spos: Vector2 = sd["pos"]
		CFTheme.text(self, CFTheme.F_COND_BOLD, spos, String(sd["text"]), 28, Color(0.88, 0.82, 0.66, 0.20))
