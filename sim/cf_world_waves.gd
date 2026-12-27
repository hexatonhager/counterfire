class_name CFWorldWaves
extends RefCounted
## Reinforcement waves (buffy, 3120). One area of sim_world.gd, taken out the way
## the C3 split took out the other areas.
##
## A wave is men held back off the map at the start and sent in later as new
## men. The reserve comes from the armour shelf, so a battle with no reserve
## plays exactly as it does today. The Test map never holds a reserve, and a
## shelf only applies at grand and field army.
##
## A held man is alive and on the roster but not on the field. His squad stands
## at the entry point behind his own spawn, and is_effective() is false, so the
## casualty, surrender, strength and end checks skip him until his wave lands.
## If his side loses before the wave lands, he is simply not counted (buffy).
##
## The AI side sends its reserve when its field strength falls to the trigger
## fraction of what it started with. A timed shelf sends both reserves at its
## set second. The player sends his own reserve with the WAVE button.

## The AI sends its wave when this share of its starting field strength is left.
const TRIGGER_FRACTION: float = 0.62
## How far behind the home spawn a reserve waits, in map units.
const RESERVE_BACK: float = 150.0
## Men of one wave are spread this far apart when they enter.
const ENTRY_SPREAD: float = 22.0
## How long the parity door waits after a landing, in ticks (buffy, 3736).
## Two reserves that land on the same wave tick give one big push instead of
## two waves, so the other side's door opens only once the landing is this old.
const DOOR_GRACE_TICKS: int = 600

## The tick each side's reserve last landed on, for the parity door grace. It
## lives here so the save format does not change; a loaded fight starts the
## grace afresh.
static var _landed_tick: Dictionary = {}

## The armour shelf this battle carries, from the player's loadout.
static func shelf_option(w: SimWorld) -> String:
	if w.player_loadout.size() > 4:
		return String(w.player_loadout[4])
	return ""

## The point a reserve waits at and enters from: behind its own home spawn.
static func entry_point(w: SimWorld, team: int) -> Vector2:
	var md: Dictionary = CFMaps.get_map(w.map_id)
	var home: Vector2 = md["us_spawn"] if team == CF.Team.US else md["ins_spawn"]
	var centre: Vector2 = Vector2(float(md["width"]) * 0.5, float(md["height"]) * 0.5)
	var away: Vector2 = home - centre
	if away.length() < 1.0:
		away = Vector2.LEFT if team == CF.Team.US else Vector2.RIGHT
	return CFWorldWounds._clamp_soldier_world(w, home + away.normalized() * RESERVE_BACK, 24.0)

## Hold the shelf's reserve back at the start of a battle. Called once, after the
## forces are spawned.
static func setup(w: SimWorld) -> void:
	w.wave_reserve.clear()
	w.wave_initial.clear()
	w.wave_timed = false
	w.wave_timed_at = 0.0
	w.wave_timed_done = false
	w.wave_landed.clear()
	for team in [CF.Team.US, CF.Team.INS]:
		_landed_tick.erase(_tick_key(w, int(team)))
	if not CFLoadouts.wave_allowed(w.battle_size, w.map_id):
		return
	var shelf: String = shelf_option(w)
	if shelf == "":
		return
	w.wave_timed = CFLoadouts.wave_timed_for(shelf)
	w.wave_timed_at = CFLoadouts.wave_timed_at(shelf)
	for team in [CF.Team.US, CF.Team.INS]:
		var squads: int = CFLoadouts.wave_reserve_for(shelf, int(team))
		if squads > 0:
			_hold_team(w, int(team), squads)
	# The opening count is the men on the field after both reserves are held.
	# Then both sides use the same trigger share of the same field size.
	var counts: Dictionary = w.living_counts()
	w.wave_initial[CF.Team.US] = int(counts["us_men"])
	w.wave_initial[CF.Team.INS] = int(counts["ins_men"])

## Put the last squads of a side, never the commander's own squad, into the
## reserve at the entry point.
static func _hold_team(w: SimWorld, team: int, squads: int) -> void:
	var ids: Array[int] = CFWorldScenario.team_squad_ids(w, team)
	if ids.is_empty():
		return
	var keep: int = CFWorldScenario.player_unit_id(w) if w.player_side == team else -1
	var picked: Array = []
	for i in range(ids.size() - 1, -1, -1):
		if picked.size() >= squads:
			break
		if int(ids[i]) == keep:
			continue
		picked.append(int(ids[i]))
	if picked.is_empty():
		return
	var entry: Vector2 = entry_point(w, team)
	var held: int = 0
	for uid_v in picked:
		var uid: int = int(uid_v)
		var unit: Dictionary = w.units[uid]
		var n: int = 0
		for mid in unit["member_ids"]:
			var s: CFSoldier = w.soldiers[int(mid)]
			if not s.alive:
				continue
			s.wave_held = true
			s.pos = entry
			s.has_move_target = false
			s.move_target = entry
			s.path = PackedVector2Array()
			s.path_index = 0
			s.moving = false
			s.stuck_time = 0.0
			s.wave_entry = entry
			n += 1
		if n > 0:
			unit["wave_held"] = true
			unit["order_pos"] = entry
			unit["has_order"] = false
			unit["holding"] = true
			held += n
	w.wave_reserve[team] = held

## One tick of the wave clock. Cheap: it returns at once while no reserve waits.
static func update(w: SimWorld, _dt: float) -> void:
	if w.wave_reserve.is_empty():
		return
	if w.wave_timed and not w.wave_timed_done and w.time >= w.wave_timed_at:
		w.wave_timed_done = true
		for team_v in w.wave_reserve.keys():
			if int(w.wave_reserve.get(team_v, 0)) > 0:
				send(w, int(team_v))
	# Every AI-controlled side sends its reserve on the same rule. A US side
	# that the AI commands sends its reserve the same way the INS side does;
	# only a human player's reserve waits for the WAVE button.
	var counts: Dictionary = w.living_counts()
	# Parity door: a reserve that has already landed on one side opens the
	# other side's door, but only once that landing is DOOR_GRACE_TICKS old.
	# Snapshot it before this tick's sends, so a send through the 62 percent
	# door opens the other side's door a later tick, never this one.
	var door_other: Dictionary = {
		CF.Team.US: _door_open(w, CF.Team.INS),
		CF.Team.INS: _door_open(w, CF.Team.US)
	}
	for team in [CF.Team.US, CF.Team.INS]:
		if int(w.wave_reserve.get(team, 0)) <= 0:
			continue
		if not w.ai_controls_team(int(team)):
			continue
		var field: int = int(counts["us_men"]) if int(team) == CF.Team.US else int(counts["ins_men"])
		var start: int = int(w.wave_initial.get(int(team), 0))
		if start > 0 and float(field) <= float(start) * TRIGGER_FRACTION:
			send(w, int(team))
		elif not w.wave_timed and bool(door_other[int(team)]):
			# A timed shelf lands both reserves on the clock and nothing else, so
			# the parity door never opens a reserve before its own second.
			send(w, int(team))

## Send one side's reserve in as new men. Returns how many men entered.
static func send(w: SimWorld, team: int) -> int:
	if int(w.wave_reserve.get(team, 0)) <= 0:
		return 0
	var md: Dictionary = CFMaps.get_map(w.map_id)
	var entry: Vector2 = entry_point(w, team)
	var target: Vector2 = md["us_spawn"] if team == CF.Team.US else md["ins_spawn"]
	var facing: float = 0.0 if team == CF.Team.US else PI
	var count: int = 0
	var squads: Array = []
	for uid in range(w.units.size()):
		var unit: Dictionary = w.units[uid]
		if not bool(unit.get("wave_held", false)):
			continue
		if int(unit["team"]) != team:
			continue
		var here: int = 0
		for mid in unit["member_ids"]:
			var s: CFSoldier = w.soldiers[int(mid)]
			if not s.wave_held:
				continue
			if not s.alive:
				# A dead man is not a reserve: he never lands, never counts, and
				# never opens the other side's parity door.
				s.wave_held = false
				continue
			s.wave_held = false
			var side: Vector2 = Vector2(0.0, (float(here) - 1.5) * ENTRY_SPREAD)
			s.pos = CFWorldWounds._clamp_soldier_world(w, entry + side, 24.0)
			s.move_target = target
			s.has_move_target = true
			s.path = w.nav_inf.find_path(s.pos, target) if w.nav_inf != null else PackedVector2Array()
			s.path_index = 0
			s.moving = true
			s.stuck_time = 0.0
			s.facing = facing
			s.assigned_spot = -1
			s.in_cover = false
			here += 1
		unit["wave_held"] = false
		if here > 0:
			count += here
			squads.append(uid)
	if count <= 0:
		w.wave_reserve[team] = 0
		return 0
	for uid_v in squads:
		w.issue_move_order(int(uid_v), target, facing, 0.88)
	w.wave_reserve[team] = 0
	w.wave_landed[team] = int(w.wave_landed.get(team, 0)) + count
	_landed_tick[_tick_key(w, team)] = w.tick
	w._emit_event({
		"type": "wave_landed",
		"team": "us" if team == CF.Team.US else "ins",
		"count": count,
		"pos": entry
	})
	return count

## The key that keeps one battle's landing tick apart from another's.
static func _tick_key(w: SimWorld, team: int) -> String:
	return "%d:%d" % [w.get_instance_id(), team]

## Whether the parity door for this side is open: the other side's reserve has
## landed and that landing is at least DOOR_GRACE_TICKS old.
static func _door_open(w: SimWorld, landed_team: int) -> bool:
	if int(w.wave_landed.get(landed_team, 0)) <= 0:
		return false
	var key: String = _tick_key(w, landed_team)
	if not _landed_tick.has(key):
		# Landed before this module saw it, as after a load: open at once.
		return true
	return w.tick - int(_landed_tick[key]) >= DOOR_GRACE_TICKS

## How many of a side's men are still held off the map.
static func held(w: SimWorld, team: int) -> int:
	return int(w.wave_reserve.get(team, 0))

## How many men of one unit are still held off the map. A held squad is alive
## and on the roster, so the squad cards and the jump bar keep showing it.
static func unit_held(w: SimWorld, uid: int) -> int:
	if uid < 0 or uid >= w.units.size():
		return 0
	var unit: Dictionary = w.units[uid]
	var n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[int(mid)]
		if s.alive and s.wave_held:
			n += 1
	return n

## The player's own reserve, for the WAVE button.
static func player_held(w: SimWorld) -> int:
	return held(w, w.player_side)

## Send the player's reserve now. Returns how many men entered.
static func player_send(w: SimWorld) -> int:
	return send(w, w.player_side)
