class_name CFBomberTarget
extends RefCounted
## Target pick for the suicide bomber. A player bomber waits where he starts
## until the player picks the spot he will blow up. The pick snaps to one grid
## cell, the cell and the blast radius are drawn while the player aims, Escape
## or right click cancels and sends no order.
##
## The cell is the fine navigation cell, 10 px on Citadel Quarter. The blast
## radius is the one the sim uses for the charge, so the circle on the map is
## the circle that hurts.

const REQUIRES_PICK: bool = true

## Fine navigation cell, same size as CFNavGrid.CELL.
const CELL_PX: float = 10.0

## The nominal cell is 10 px, so a cell centre sits 5 px off the tap. A tap
## inside this many px of the centre counts as on the centre.
const CENTER_SNAP_PX: float = 0.0

const LABEL: String = "BOMBER TARGET"

## Fallback radius for the draw when the charge value cannot be read.
const BOMBER_BLAST_RADIUS_DEFAULT: float = 95.0

## Grid size in whole cells for a map of this size.
static func cells(world_size: Vector2) -> Vector2i:
	return Vector2i(maxi(1, int(ceil(world_size.x / CELL_PX))), maxi(1, int(ceil(world_size.y / CELL_PX))))

## The grid cell a world point falls in, in whole cells.
static func cell_index(pos: Vector2, world_size: Vector2) -> Vector2i:
	var n: Vector2i = cells(world_size)
	return Vector2i(
		clampi(int(floor(pos.x / CELL_PX)), 0, n.x - 1),
		clampi(int(floor(pos.y / CELL_PX)), 0, n.y - 1))

## The whole cell as a world rect, so the draw shows the full square.
static func cell_rect(pos: Vector2, world_size: Vector2) -> Rect2:
	var c: Vector2i = cell_index(pos, world_size)
	return Rect2(Vector2(float(c.x) * CELL_PX, float(c.y) * CELL_PX), Vector2(CELL_PX, CELL_PX))

## The cell centre, which is the point the bomber walks to.
static func cell_center(pos: Vector2, world_size: Vector2) -> Vector2:
	return cell_rect(pos, world_size).get_center()

## Blast radius in metres, read from the charge the sim uses.
static func blast_radius() -> float:
	return CFSpecialSquads.BOMBER_BLAST_RADIUS_PX

## Blast damage, read from the charge the sim uses.
static func blast_damage() -> float:
	return CFSpecialSquads.BOMBER_BLAST_DAMAGE

## One line the HUD shows while the player aims.
static func hint() -> String:
	return "BOMBER TARGET: tap the map to pick the cell he walks to. The square is the cell and the circle is the blast, %d m and %d damage. ESC or right click cancels and sends no order." % [int(blast_radius()), int(blast_damage())]

## One line after a pick lands.
static func set_text(c: Vector2i) -> String:
	return "%s SET  ·  CELL %d,%d  ·  BLAST %d m" % [LABEL, c.x, c.y, int(blast_radius())]
