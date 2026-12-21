class_name CFAttachmentEffects
extends RefCounted
## What a fitted attachment does to the player's view. One place only.
##
## Job 5 of docs/cf-attach-fix-order.md. The plan names parts; this file turns
## the optic part into two numbers and one name: the zoom step, the top camera
## zoom and the reticle. Nothing here changes a weapon stat, damage or accuracy.
##
## A scope pick is one step. The zoom and the reticle are read from the same
## table entry in one call, so a swap can never show the new zoom with the old
## reticle. There is no blur and no tween: a swap sets the numbers once and the
## frame after it draws with them.
##
## Cost stays flat between optics. The reticle texture is loaded once per id and
## kept in TEXTURES, so the second swap to the same optic loads no file, and the
## draw is one texture per frame whatever the scope.

## Optic part id -> zoom step and how the sight reads on the HUD.
## Iron sights and the red dot stay at 1.0: neither makes the view longer.
const OPTICS: Dictionary = {
	"optic_iron": {"zoom": 1.0, "reticle": "", "label": "IRON"},
	"optic_reddot": {"zoom": 1.0, "reticle": "reticle_optic_red_dot", "label": "RED DOT"},
	"optic_scope2": {"zoom": 2.0, "reticle": "reticle_optic_scope", "label": "2X"},
	"optic_scope4": {"zoom": 4.0, "reticle": "reticle_optic_scope4", "label": "4X"}
}

## The camera top zoom before an optic. Every other zoom clamp in main.gd used
## this number directly; it is now the base the optic multiplies.
const BASE_MAX_ZOOM: float = 2.25
## A hard top, so a 4X cannot push the camera past what the view can draw well.
const MAX_ZOOM_LIMIT: float = 9.0
## Reticle draw size at 1080 px wide, and the screen width it is drawn for.
const RETICLE_DRAW_PX: float = 128.0
const RETICLE_ART_PX: float = 1080.0
## No blur on the scope step, by design. Kept as a number so a test can hold it.
const BLUR: float = 0.0
## Reticle textures already loaded, by reticle id. Never cleared in a battle.
static var TEXTURES: Dictionary = {}
## How many files were loaded since the last reset. A test reads this.
static var LOADS: int = 0

## A part id that is not an optic has no effect at all.
static func is_optic(part_id: String) -> bool:
	return OPTICS.has(part_id)

## The zoom step for a part, 1.0 when the part is not an optic.
static func zoom_for(part_id: String) -> float:
	if not is_optic(part_id):
		return 1.0
	return float((OPTICS[part_id] as Dictionary)["zoom"])

## The reticle id for a part. "" means a plain cross.
static func reticle_for(part_id: String) -> String:
	if not is_optic(part_id):
		return ""
	return String((OPTICS[part_id] as Dictionary)["reticle"])

## The short label on the HUD, "" when the part is not an optic.
static func label_for(part_id: String) -> String:
	if not is_optic(part_id):
		return ""
	return String((OPTICS[part_id] as Dictionary)["label"])

## The camera top zoom with this optic, inside MAX_ZOOM_LIMIT.
static func max_zoom_for(part_id: String) -> float:
	return minf(BASE_MAX_ZOOM * zoom_for(part_id), MAX_ZOOM_LIMIT)

## The whole sight in one dictionary, read once per plan change:
## {optic, zoom, max_zoom, reticle, label, reticle_files, blur}.
static func sight_for(part_id: String) -> Dictionary:
	var optic: String = part_id if is_optic(part_id) else "optic_iron"
	var rid: String = reticle_for(optic)
	return {
		"optic": optic,
		"zoom": zoom_for(optic),
		"max_zoom": max_zoom_for(optic),
		"reticle": rid,
		"label": label_for(optic),
		"reticle_files": CFAttachments.reticle_files(optic) if rid != "" else [],
		"blur": BLUR
	}

## The sight for a plan, after the weapon check. A part the weapon cannot take
## never reaches the zoom table: the slot falls back to the weapon default.
static func sight_for_plan(weapon_id: String, pick: Dictionary) -> Dictionary:
	var optic: String = String(pick.get("optic", ""))
	if optic == "" or not CFAttachments.offers(weapon_id, "optic") or CFAttachments.part_slot(optic) != "optic":
		optic = CFAttachments.default_for(weapon_id, "optic")
	elif not CFAttachments.parts_for(weapon_id, "optic").has(optic):
		optic = CFAttachments.default_for(weapon_id, "optic")
	return sight_for(optic)

## The reticle texture for a sight, or null when it draws a plain cross.
## Loaded once per id: a later swap to the same optic loads no file.
static func reticle_texture(sight: Dictionary) -> Texture2D:
	var rid: String = String(sight.get("reticle", ""))
	if rid == "":
		return null
	if TEXTURES.has(rid):
		return TEXTURES[rid] as Texture2D
	var files: Array = sight.get("reticle_files", [])
	if files.is_empty():
		return null
	var path: String = String(files[0])
	if not ResourceLoader.exists(path):
		# The art branch is not merged yet: draw the plain cross.
		return null
	var tex: Texture2D = load(path) as Texture2D
	LOADS += 1
	TEXTURES[rid] = tex
	return tex

## Forget the cache. For tests only.
static func reset_cache() -> void:
	TEXTURES.clear()
	LOADS = 0

## The reticle size on screen for a viewport width, so it reads the same at
## 1080 wide and on a phone.
static func reticle_size(viewport_w: float) -> float:
	return RETICLE_DRAW_PX * clampf(viewport_w / RETICLE_ART_PX, 0.35, 2.0)
