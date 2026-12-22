class_name CFCivFail
extends RefCounted
## The mission-fail end panel for too many civilians lost. It is the fail plate
## from the art set art/cfcivfailbanner: title MISSION FAILED, the count lost and
## the mission limit in one line, and the reason under it. The panel shows once,
## holds on the map, and the battle goes straight from it to the menu: a failed
## mission gets no after-action report, no stars and no reward.

const TITLE: String = "MISSION FAILED"

## Why the mission failed, in plain words.
const REASON: String = "CIVILIAN LOSS LIMIT PASSED"

## The longer reason the panel shows under the plate.
const REASON_LINE: String = "THE MISSION LIMIT FOR CIVILIANS WAS PASSED. CIVILIANS ARE NOT A TARGET."

const HINT: String = "ENTER OR ESC RETURNS TO THE MAIN MENU"

## True when this world ended on the civilian loss limit.
static func is_fail(world: RefCounted) -> bool:
	if world == null:
		return false
	if String(world.get("result")) == "":
		return false
	return bool(world.get("civilian_failed"))

## The line the plate carries: the dead count and the limit.
static func count_line(dead: int, limit: int) -> String:
	return "TOO MANY CIVILIANS DIED  ·  %d LOST, LIMIT %d" % [maxi(0, dead), maxi(0, limit)]

## The one line the fail plate carries: the reason in plain words, then the
## count and the limit. The in-battle plate and the end panel both use it, so
## the player sees the same plate and the same line.
static func summary_line(dead: int, limit: int) -> String:
	return banner_text(dead, limit)

## The summary the end panel reads out, reason first and count second.
static func summary_lines(dead: int, limit: int) -> Array:
	return [REASON, count_line(dead, limit)]

## The one banner line, shown once, with the count, the limit and the reason.
static func banner_text(dead: int, limit: int) -> String:
	return "%s  ·  %d CIVILIANS LOST, LIMIT %d" % [REASON, maxi(0, dead), maxi(0, limit)]

## The reason line under the plate.
static func reason_line() -> String:
	return REASON_LINE
