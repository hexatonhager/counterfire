class_name CFBomberAiPick
extends RefCounted
## The AI side picks a bomber spot with the same rules the player does.
##
## The spot is one whole navigation cell, the middle of the cell, so the enemy
## bomber blows up on a cell centre and the circle on the map is the circle that
## hurts. Out of the enemy positions the pick takes the nearest one he can walk
## to, so a pick never goes through a wall. A cell whose blast would catch his
## own side is only taken when nothing else can be reached.

## How many near cells the pick tries to walk to before it gives up on reach.
const TRY_CELLS: int = 6

## Snap an enemy position to the cell the AI bomber will walk to.
static func cell_for(pos: Vector2, world_size: Vector2) -> Vector2:
	return CFBomberTarget.cell_center(pos, world_size)

## The cell index of an enemy position, for the log line.
static func index_for(pos: Vector2, world_size: Vector2) -> Vector2i:
	return CFBomberTarget.cell_index(pos, world_size)

## True when a living friend stands inside the blast of this cell.
static func friend_in_blast(cell: Vector2, friend_points: Array, radius: float) -> bool:
	for p in friend_points:
		if cell.distance_to(p) <= radius:
			return true
	return false

## Every enemy point as a cell centre, nearest to the bomber first, one entry per
## cell. A cell two enemies share is one cell to the bomber.
static func cells_from(bomber_pos: Vector2, enemy_points: Array, world_size: Vector2) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for p in enemy_points:
		var v: Vector2 = p
		var c: Vector2 = cell_for(v, world_size)
		var key: Vector2i = index_for(v, world_size)
		if seen.has(key):
			continue
		seen[key] = true
		out.append(c)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return bomber_pos.distance_to(a) < bomber_pos.distance_to(b))
	return out

## Pick one cell. reachable(cell) must be true when the bomber can walk to that
## cell from where he stands, and false when a wall or a closed door blocks it.
## Answers {"cell", "index", "reachable", "friends_in_blast", "reason"}.
## reason is "CLEAR" for a cell with a free walk and no friend in the blast,
## "FRIENDS_IN_BLAST" when only covered cells could be reached, "NO_REACH" when
## nothing could be reached and the nearest cell is used anyway, and "NO_TARGET"
## when there is no enemy left.
static func choose(bomber_pos: Vector2, enemy_points: Array, world_size: Vector2,
		reachable: Callable, friend_points: Array, radius: float) -> Dictionary:
	var cells: Array = cells_from(bomber_pos, enemy_points, world_size)
	if cells.is_empty():
		return {"cell": Vector2.ZERO, "index": Vector2i.ZERO, "reachable": false,
			"friends_in_blast": false, "reason": "NO_TARGET"}
	var tried: int = 0
	for c in cells:
		if tried >= TRY_CELLS:
			break
		var cell: Vector2 = c
		if not bool(reachable.call(cell)):
			continue
		tried += 1
		if not friend_in_blast(cell, friend_points, radius):
			return {"cell": cell, "index": index_for(cell, world_size), "reachable": true,
				"friends_in_blast": false, "reason": "CLEAR"}
	# No clear cell could be reached. Take the nearest cell a walk exists to.
	for c in cells.slice(0, TRY_CELLS):
		var cell2: Vector2 = c
		if bool(reachable.call(cell2)):
			return {"cell": cell2, "index": index_for(cell2, world_size), "reachable": true,
				"friends_in_blast": friend_in_blast(cell2, friend_points, radius),
				"reason": "FRIENDS_IN_BLAST"}
	# Nothing could be walked to: keep the old rule and head for the nearest cell.
	var first: Vector2 = cells[0]
	return {"cell": first, "index": index_for(first, world_size), "reachable": false,
		"friends_in_blast": friend_in_blast(first, friend_points, radius),
		"reason": "NO_REACH"}

## One line for the log, so a pick can be read back.
static func log_line(pick: Dictionary) -> String:
	var idx: Vector2i = pick.get("index", Vector2i.ZERO)
	return "AI BOMBER PICK  ·  CELL %d,%d  ·  %s" % [idx.x, idx.y, String(pick.get("reason", ""))]
