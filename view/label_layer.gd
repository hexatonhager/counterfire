extends Node2D
## Sector names. They used to be drawn by the ground layer, so every roof hid a
## district name. They now have their own layer, added after the building and
## cover layers, so a name reads above the roofs and above the cover props it
## sits on. Units still draw above the names.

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

const LABEL_PX: int = 28
const LABEL_INK: Color = Color(0.88, 0.82, 0.66, 0.30)

## The names this map draws. A map that names its sectors in the map table uses
## those. A map with none falls back to the objectives the player already sees on
## the minimap and in the objective row, so no place is invented and no map data
## changes. Each fallback name sits centred above its objective ring.
func labels_for(md: Dictionary) -> Array:
	var out: Array = []
	for sl in (md.get("sector_labels", []) as Array):
		out.append(sl)
	if not out.is_empty():
		return out
	var f: Font = CFTheme.F_COND_BOLD
	for ob in (md.get("objectives", []) as Array):
		var od: Dictionary = ob
		var txt: String = String(od.get("name", ""))
		if txt == "":
			continue
		var p: Vector2 = od["pos"]
		var rad: float = float(od.get("radius", 120.0))
		var w: float = CFTheme.text_w(f, txt, LABEL_PX)
		out.append({"text": txt, "pos": Vector2(p.x - w * 0.5, p.y - rad - 8.0)})
	return out

func _draw() -> void:
	if world == null:
		return
	if String(world.map_id) == CFMaps.TEST_ID:
		return
	var md: Dictionary = CFMaps.get_map(String(world.map_id))
	for sl in labels_for(md):
		var sd: Dictionary = sl
		var spos: Vector2 = sd["pos"]
		CFTheme.text(self, CFTheme.F_COND_BOLD, spos, String(sd["text"]), LABEL_PX, LABEL_INK)
