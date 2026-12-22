class_name CFStealthAlarms
extends RefCounted
## Stealth and alarm rules for Counterfire: bodies near gunfire, and shots
## through a thin wall.
##
## Rule one, bodies found near gunfire. A dead soldier within 12 m of a place
## where shots were fired is noticed by the nearest living enemy within 8 m.
## That soldier's squad calls the alarm 3 s later, and the mission is loud for
## that side from then on. A body in deep cover, with no living enemy within
## 8 m, is never found and stays quiet.
##
## Rule two, shots through a wall. A round that passes through one thin wall
## loses 35 percent of its damage and lands with a quieter impact sound at the
## target. One wall only: a second wall stops the round as before.
##
## The SIM owns time and movement; this class owns the numbers and the state.
## The world feeds it every shot, every death of a soldier, and the living
## soldiers, once a tick.

## How close a body must be to a place where shots were fired, in metres.
const BODY_NEAR_SHOT_M := 12.0
## How close a living enemy must be to a body to notice it, in metres.
const ENEMY_NEAR_BODY_M := 8.0
## How long the enemy soldier stands over the body before the alarm is called.
const BODY_ALARM_DELAY_S := 3.0
## How long a shot position stays in memory, in seconds.
const SHOT_MEMORY_S := 12.0
## A quiet shot, from a suppressor, keeps no gunfire memory at all. The body
## ring drops from 12 m to zero and the enemy ring from 8 m to zero, so a man
## shot with a suppressor is never found through his own fire. The 3 s over the
## body and the 12 s shot memory stay as they are for every loud shot.
const SILENCED_BODY_NEAR_SHOT_M := 0.0
const SILENCED_ENEMY_NEAR_BODY_M := 0.0
## Weapons that stay loud even when the shooter carries a suppressor.
const ALWAYS_LOUD_WEAPONS: Array = ["rpg", "recoilless", "atgm"]
## Damage a round keeps after it passes one thin wall: 1 - 0.35.
const WALL_DAMAGE_LOSS := 0.35
const WALL_DAMAGE_MULT := 0.65
## Sound level of an impact that comes through a wall, against a clear hit.
const QUIET_IMPACT_LEVEL := 0.35
## Map scale used for the metre rules: 8 pixels to the metre.
const PX_PER_M := 8.0
## A wall thinner than this, on its thin side, counts as a thin wall. Interior
## timber and plaster partitions are 8 px thick; outer walls are 14 px.
const THIN_WALL_MAX_PX := 10.0

## Shot positions: {"pos": Vector2, "team": int, "t": float}.
var shots: Array = []
## Bodies: {"id": int, "pos": Vector2, "team": int, "t": float, "timer": float,
## "found": bool, "squad": int, "found_by": int}.
var bodies: Array = []
## Team -> true once that side's alarm has been called.
var loud: Dictionary = {}
## Team -> the squad that called the alarm, so a wiped squad can clear it.
var alarm_squad: Dictionary = {}

func _init() -> void:
	reset()

func reset() -> void:
	shots.clear()
	bodies.clear()
	loud = {CF.Team.US: false, CF.Team.INS: false}
	alarm_squad = {}

# --- Rule one: bodies and the alarm -------------------------------------------

static func px_of(metres: float) -> float:
	return metres * PX_PER_M

## Does this shot stay out of the alarm rule? A suppressor makes a shot quiet,
## except for a rocket or a missile, which is always loud.
static func shot_is_quiet(silenced: bool, weapon_id: String = "") -> bool:
	return silenced and not ALWAYS_LOUD_WEAPONS.has(weapon_id)

## Radius a body must lie within of gunfire to be found, in metres. Zero when
## the shot was quiet.
static func body_near_shot_m(quiet: bool) -> float:
	return SILENCED_BODY_NEAR_SHOT_M if quiet else BODY_NEAR_SHOT_M

## Radius a living enemy must be inside to find the body, in metres. Zero when
## the shot was quiet.
static func enemy_near_body_m(quiet: bool) -> float:
	return SILENCED_ENEMY_NEAR_BODY_M if quiet else ENEMY_NEAR_BODY_M

## A shot from this soldier: its position is now a place where shots were fired.
## A quiet shot leaves no place behind at all, so no body near it is ever found
## through it.
func note_shot(pos: Vector2, team: int, t: float, silenced: bool = false, weapon_id: String = "") -> void:
	if shot_is_quiet(silenced, weapon_id):
		return
	shots.append({"pos": pos, "team": team, "t": t})
	_expire_shots(t)

func _expire_shots(t: float) -> void:
	while not shots.is_empty() and t - float(shots[0]["t"]) > SHOT_MEMORY_S:
		shots.pop_front()

## Is this point within 12 m of a place where shots were fired?
func near_gunfire(pos: Vector2) -> bool:
	var reach: float = px_of(BODY_NEAR_SHOT_M)
	for sh in shots:
		if pos.distance_to(sh["pos"]) <= reach:
			return true
	return false

## A soldier died here. He is a body now, and the enemy may find him.
func note_body(pos: Vector2, team: int, t: float, id: int = -1) -> int:
	for b in bodies:
		if int(b["id"]) == id and id >= 0:
			return bodies.find(b)
	var body: Dictionary = {
		"id": id if id >= 0 else bodies.size(),
		"pos": pos, "team": team, "t": t,
		"timer": 0.0, "found": false, "squad": -1, "found_by": -1,
	}
	bodies.append(body)
	return bodies.size() - 1

func body_index(id: int) -> int:
	for i in bodies.size():
		if int(bodies[i]["id"]) == id:
			return i
	return -1

func body_state(id: int) -> Dictionary:
	var i := body_index(id)
	return bodies[i] if i >= 0 else {}

func found_count() -> int:
	var n: int = 0
	for b in bodies:
		if bool(b["found"]):
			n += 1
	return n

## The nearest living enemy of the body's team within 8 m, or an empty dictionary.
## enemies is an array of {"pos": Vector2, "team": int, "squad": int, "id": int}.
static func nearest_enemy_near(body: Dictionary, enemies: Array) -> Dictionary:
	var body_team: int = int(body["team"])
	var reach: float = px_of(ENEMY_NEAR_BODY_M)
	var best: Dictionary = {}
	var best_d: float = INF
	var bpos: Vector2 = body["pos"]
	for e in enemies:
		if int(e["team"]) == body_team:
			continue
		var d: float = bpos.distance_to(e["pos"])
		if d <= reach and d < best_d:
			best_d = d
			best = e
	return best

## One tick of the body watch. enemies is every living soldier in the battle as
## {"pos": Vector2, "team": int, "squad": int, "id": int}. Returns the teams
## whose alarm was called on this tick, in order.
func update(dt: float, t: float, enemies: Array) -> Array:
	_expire_shots(t)
	var raised: Array = []
	for b in bodies:
		if bool(b["found"]):
			continue
		var near_gun: bool = near_gunfire(b["pos"])
		var found: Dictionary = nearest_enemy_near(b, enemies) if near_gun else {}
		if found.is_empty():
			# Alone in deep cover, or no gunfire nearby: the timer starts over.
			b["timer"] = 0.0
			continue
		b["timer"] = float(b["timer"]) + dt
		if float(b["timer"]) + 0.001 >= BODY_ALARM_DELAY_S:
			var team: int = int(found["team"])
			b["found"] = true
			b["squad"] = int(found["squad"])
			b["found_by"] = int(found["id"])
			if not bool(loud.get(team, false)):
				loud[team] = true
				alarm_squad[team] = int(found["squad"])
				raised.append(team)
	return raised

## A squad with no living man left cannot keep its alarm up. enemies is every
## living soldier as {"pos": Vector2, "team": int, "squad": int, "id": int}.
## Returns the teams whose alarm was cleared on this tick, in order.
func update_alarm_squads(enemies: Array) -> Array:
	var cleared: Array = []
	for team in [CF.Team.US, CF.Team.INS]:
		if not bool(loud.get(team, false)):
			continue
		var squad: int = int(alarm_squad.get(team, -1))
		if squad < 0:
			continue
		var alive: bool = false
		for e in enemies:
			if int(e["team"]) == int(team) and int(e["squad"]) == squad:
				alive = true
				break
		if not alive:
			loud[int(team)] = false
			alarm_squad.erase(team)
			cleared.append(int(team))
	return cleared

## Is this side loud now?
func is_loud(team: int) -> bool:
	return bool(loud.get(team, false))

## Call an alarm outright, for a loud act other than a found body.
func call_alarm(team: int, squad: int = -1) -> bool:
	if bool(loud.get(team, false)):
		return false
	loud[team] = true
	alarm_squad[team] = squad
	return true

# --- Rule two: shots through a thin wall --------------------------------------

## Does this building part count as a thin wall: an inner partition, standing,
## with a thin side of 10 px or less?
static func is_thin_wall(part: Dictionary) -> bool:
	if part.is_empty():
		return false
	var kind := str(part.get("kind", ""))
	if kind != "wall":
		return false
	if bool(part.get("outer", false)):
		return false
	if bool(part.get("breached", false)):
		return false
	var r: Rect2 = part.get("rect", Rect2())
	var thin: float = minf(r.size.x, r.size.y)
	return thin > 0.0 and thin <= THIN_WALL_MAX_PX

## Damage after a round passes one thin wall.
static func wall_damage(amount: float) -> float:
	return amount * WALL_DAMAGE_MULT

## Sound level of an impact at the target, after the round passed a wall.
static func impact_level(passed_wall: bool) -> float:
	return QUIET_IMPACT_LEVEL if passed_wall else 1.0
