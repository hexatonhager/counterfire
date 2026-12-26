class_name CFMapKit
extends RefCounted
## Shared map construction records. A prop owns its cover flags. The simulation
## still reads a flat cover list, built here from the prop list, so no existing
## cover, spot or path code needs a new shape.
##
## Road speed is built and off by default. A map opts in with "road_speed": true;
## no map opts in yet. The final balance pass turns the switch on after the maps
## are re-pinned. The multiplier applies while a unit's centre is on a drawn road
## rectangle.

const ROAD_INFANTRY_MULT: float = 1.10
const ROAD_VEHICLE_MULT: float = 1.18

## One prop record. The cover flags live under "cover", owned by this prop.
## Map layout code places props; cover is not a second independent object.
static func prop(kind: String, x: float, y: float, w: float, h: float, low: bool, tall: bool, blocks_move: bool = true, tank_crush: bool = true) -> Dictionary:
	return {
		"kind": kind,
		"rect": Rect2(x, y, w, h),
		"cover": {
			"low": low,
			"tall": tall,
			"blocks_move": blocks_move,
			"tank_crush": tank_crush
		}
	}

## Flatten the prop-owned cover records into the runtime cover list the
## simulation already uses. Each cover keeps its prop index.
static func covers_from_props(props: Array) -> Array:
	var out: Array = []
	for i in range(props.size()):
		var p: Dictionary = props[i] as Dictionary
		var cv: Dictionary = p.get("cover", {}) as Dictionary
		out.append({
			"kind": String(p["kind"]),
			"rect": p["rect"],
			"low": bool(cv.get("low", false)),
			"tall": bool(cv.get("tall", true)),
			"blocks_move": bool(cv.get("blocks_move", true)),
			"tank_crush": bool(cv.get("tank_crush", true)),
			"prop_id": i
		})
	return out

## The opt-in switch. Off by default on every map while the road speed ships
## built but unused. The final balance pass turns it on after the maps are
## re-pinned.
static func road_speed_enabled(md: Dictionary) -> bool:
	return bool(md.get("road_speed", false))

## Roads a map draws: the main road plus any extra roads. Empty when a map has
## none.
static func road_rects(md: Dictionary) -> Array:
	var out: Array = []
	var main_raw: Variant = md.get("road_rect", null)
	if main_raw is Rect2:
		var main: Rect2 = main_raw as Rect2
		if main.size.x > 0.0 and main.size.y > 0.0:
			out.append(main)
	for er in (md.get("extra_roads", []) as Array):
		if er is Rect2:
			out.append(er as Rect2)
	return out
