class_name CFBodyAlarm
extends RefCounted
## A body in sight raises the alarm.
##
## From Jameson's queued list: a soldier who walks within sight of a body that
## fell in the last 30 seconds puts his squad on alert for 20 seconds. The squad
## moves to the kill spot instead of carrying on with its old task.
## Rules:
## - once per squad per body,
## - a wall blocks the sight of the body,
## - the alert does not fire through walls and does not stack.
##
## The player's own squads are not moved by this rule unless Jameson says yes:
## that would take an order out of the player's hands. Set ALERT_PLAYER_SQUADS
## to true only after that yes.

## A body counts as fresh for this many seconds after the man falls.
const WINDOW_S: float = 30.0
## How long a squad stays alert after it sees the body.
const ALERT_S: float = 20.0
## Sight range to a body, in metres. 18 m is 144 px at the 8 px map scale.
const SIGHT_M: float = 18.0
const PX_PER_M: float = 8.0
const SIGHT_PX: float = SIGHT_M * PX_PER_M
## Close enough to the kill spot: the squad stops there and watches.
const ARRIVE_PX: float = 40.0
## Player-owned squads stay under the player's orders unless this is turned on.
const ALERT_PLAYER_SQUADS: bool = false

static func fresh(age_s: float) -> bool:
	return age_s >= 0.0 and age_s <= WINDOW_S

static func in_sight(dist_px: float) -> bool:
	return dist_px <= SIGHT_PX

static func alert_until(now: float) -> float:
	return now + ALERT_S

static func is_alert(now: float, until: float) -> bool:
	return now < until

static func rule_line() -> String:
	return "A body in sight within 30 s puts the squad alert for 20 s at the kill spot"
