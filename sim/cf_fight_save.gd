class_name CFFightSave
extends RefCounted

## Mid-fight save. One record holds a whole running battle: the world settings,
## every man, every squad, every vehicle, the placed mines and the reinforcement
## reserve, so a fight can stop and start again on the spot.
##
## This is its own file and its own format. The end of mission record in
## sim/cf_save.gd is not touched, so every old save keeps loading exactly as it
## did. A fight record that does not match this build is refused whole.
##
## The reserve rule travels with the record: the shelf plan, the men still held
## back, the men already landed and the wave clock are all in the file, so a
## loaded fight never grows a second reserve.

const PATH: String = "user://cf_fight.save"
const FORMAT: int = 1
const MAX_BYTES: int = 8 * 1024 * 1024
## The record is binary turned into text, so every number comes back as the
## same number bit for bit. A text record would round the floats, and a fight
## that starts a hand's width off is not the same fight.
const MAGIC: String = "CFFIGHT1:"

const MSG_MISSING: String = "NO SAVED FIGHT TO RESUME"
const MSG_VERSION: String = "THAT FIGHT IS FROM ANOTHER BUILD. START A NEW FIGHT."
const MSG_BROKEN: String = "THAT FIGHT SAVE IS DAMAGED."

## World fields the record does not carry: the map and the men are carried on
## their own, and the rest is rebuilt from the seed and the positions.
const WORLD_SKIP: Array = [
	"buildings", "building", "covers", "soldiers", "units",
	"vehicles", "civilians", "nav_inf", "nav_tank", "_spot_grid", "stats",
]

## Building fields the record does not carry: the map builds the same house from
## the same seed, so only what a fight changes is worth the bytes.
const BUILDING_SKIP: Array = [
	"rect", "rooms", "stairs", "core", "objects", "_blockers", "_dirty",
	"_blockers_cache",
]

## Property types a record may hold. Everything else is left out of the record
## and counted, so a new runtime field never breaks an old record.
const PLAIN_TYPES: Array = [
	TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING,
	TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_COLOR,
]

# ---------------------------------------------------------------------------
# Capture
# ---------------------------------------------------------------------------

## The whole fight as plain data. read() of this answer restores it.
static func capture(world: SimWorld) -> Dictionary:
	var men: Array = []
	var cars: Array = []
	var squads: Array = []
	var count: Array = [0]
	for s in world.soldiers:
		men.append(_props_of(s, count))
	for v in world.vehicles:
		cars.append(_props_of(v, count))
	for u in world.units:
		squads.append(_plain_copy(u, count))
	var blds: Array = []
	for b in world.buildings:
		blds.append(_props_of(b, count, BUILDING_SKIP))
	var shots: Array = []
	for p in world.projectiles:
		shots.append(_props_of(p, count))
	return {
		"format": FORMAT,
		"game_version": SimWorld.SAVE_GAME_VERSION,
		"map_id": world.map_id,
		"seed": world.seed_value,
		"tick": world.tick,
		"battle_size": world.battle_size,
		"mode": world.mode,
		"player_side": world.player_side,
		"world": world.save_state(),
		"world_vars": _props_of(world, count, WORLD_SKIP),
		"buildings": blds,
		"shots": shots,
		"rng_seed": world.rng.seed,
		"rng_state": world.rng.state,
		"soldiers": men,
		"vehicles": cars,
		"squads": squads,
		"wave_reserve": world.wave_reserve.duplicate(),
		"wave_initial": world.wave_initial.duplicate(),
		"wave_landed": world.wave_landed.duplicate(),
		"wave_timed": world.wave_timed,
		"wave_timed_at": world.wave_timed_at,
		"wave_timed_done": world.wave_timed_done,
		"dropped_fields": int(count[0]),
	}

## Write the running fight. True when the file was written.
static func write(world: SimWorld, path: String = PATH) -> bool:
	if world == null:
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(MAGIC + Marshalls.raw_to_base64(var_to_bytes(capture(world))))
	f.close()
	return true

# ---------------------------------------------------------------------------
# Read
# ---------------------------------------------------------------------------

## Read a fight record and say what it is. status is "ok", "missing",
## "version" or "broken"; state is the record itself, empty unless "ok".
static func read(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _result("missing", MSG_MISSING)
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _result("broken", MSG_BROKEN)
	if f.get_length() > MAX_BYTES:
		f.close()
		return _result("broken", MSG_BROKEN)
	var text: String = f.get_as_text()
	f.close()
	if not text.begins_with(MAGIC):
		return _result("broken", MSG_BROKEN)
	var parsed: Variant = bytes_to_var(Marshalls.base64_to_raw(text.substr(MAGIC.length())))
	if parsed == null:
		return _result("broken", MSG_BROKEN)
	if not (parsed is Dictionary):
		return _result("broken", MSG_BROKEN)
	var state: Dictionary = parsed
	if not SimWorld.is_plain_save_data(state):
		return _result("broken", MSG_BROKEN)
	if int(state.get("format", -1)) != FORMAT:
		return _result("version", MSG_VERSION)
	if String(state.get("game_version", "")) != SimWorld.SAVE_GAME_VERSION:
		return _result("version", MSG_VERSION)
	for key in ["world", "soldiers", "vehicles", "squads"]:
		if not (state.get(key) is Dictionary or state.get(key) is Array):
			return _result("broken", MSG_BROKEN)
	return {"status": "ok", "message": "", "state": state}

## True when a fight record exists. read() says if it is usable.
static func has_fight(path: String = PATH) -> bool:
	return FileAccess.file_exists(path)

## Drop the record, called when the saved fight is finished.
static func clear(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

## The line the RESUME FIGHT button shows under its label.
static func summary(state: Dictionary) -> String:
	var wd: Dictionary = state.get("world", {})
	var map_name: String = String(wd.get("map_name", "SAVED FIGHT"))
	if map_name == "":
		map_name = "SAVED FIGHT"
	var secs: int = int(state.get("tick", 0)) / 30
	return "%s  ·  %d:%02d in  ·  pick up where you left off" % [map_name, secs / 60, secs % 60]

# ---------------------------------------------------------------------------
# Restore
# ---------------------------------------------------------------------------

## Put a record back into a world built with the same seed, map and loadout.
## answers {"ok": bool, "reason": String}. A record that does not fit the world
## it is given is refused whole and the world is left as it was built.
static func restore(world: SimWorld, state: Dictionary) -> Dictionary:
	if world == null:
		return {"ok": false, "reason": "no world"}
	if state.is_empty():
		return {"ok": false, "reason": "no record"}
	if state.has("seed") and int(state.get("seed", 0)) != world.seed_value:
		return {"ok": false, "reason": "the record is for a fight with seed %d and this one has %d" % [int(state.get("seed", 0)), world.seed_value]}
	var men: Array = state.get("soldiers", [])
	var cars: Array = state.get("vehicles", [])
	var squads: Array = state.get("squads", [])
	if men.size() != world.soldiers.size():
		return {"ok": false, "reason": "the record holds %d men and this fight has %d" % [men.size(), world.soldiers.size()]}
	if cars.size() != world.vehicles.size():
		return {"ok": false, "reason": "the record holds %d vehicles and this fight has %d" % [cars.size(), world.vehicles.size()]}
	if squads.size() != world.units.size():
		return {"ok": false, "reason": "the record holds %d squads and this fight has %d" % [squads.size(), world.units.size()]}
	var wd: Dictionary = state.get("world", {})
	if not world.load_state(wd):
		return {"ok": false, "reason": "the world part of the record did not load"}
	# Cover, stance and sight are built from the map and the men's positions. That
	# runs before the record goes back in, so no restored value is overwritten.
	world._refresh_all_cover_and_stance(0.0)
	world._refresh_spotting()
	world._refresh_unit_spot_state(0.0)
	var skipped: int = 0
	if world.buildings.size() != (state.get("buildings", []) as Array).size() and state.has("buildings"):
		return {"ok": false, "reason": "the record holds %d houses and this map has %d" % [(state.get("buildings", []) as Array).size(), world.buildings.size()]}
	var bld_state: Array = state.get("buildings", [])
	for i in range(bld_state.size()):
		var bd: Dictionary = bld_state[i]
		var b: CFBuilding = world.buildings[i]
		skipped += _set_props(b, bd)
		b._dirty = true
	# Rounds in the air are part of the fight: a man under a burst keeps his
	# head down, so a load without them walks a man who should be pinned.
	var shots: Array = state.get("shots", [])
	world.projectiles.clear()
	for sh in shots:
		var q: CFProjectile = CFProjectile.new()
		_set_props(q, sh)
		world.projectiles.append(q)
	var wv: Dictionary = state.get("world_vars", {})
	if not wv.is_empty():
		skipped += _set_props(world, wv)
	if state.has("rng_seed"):
		world.rng.seed = int(state.get("rng_seed", 0))
		world.rng.state = int(state.get("rng_state", 0))
	for i in range(men.size()):
		var rec: Dictionary = men[i]
		var s: CFSoldier = world.soldiers[i]
		if int(rec.get("id", -1)) != s.id:
			return {"ok": false, "reason": "man %d is out of order" % i}
		skipped += _set_props(s, rec)
	for i in range(cars.size()):
		var rec2: Dictionary = cars[i]
		var v: CFVehicle = world.vehicles[i]
		skipped += _set_props(v, rec2)
	for i in range(squads.size()):
		var rec3: Dictionary = squads[i]
		var u: Dictionary = world.units[i]
		if int(rec3.get("id", -1)) != int(u.get("id", -2)):
			return {"ok": false, "reason": "squad %d is out of order" % i}
		for k in (rec3 as Dictionary).keys():
			u[k] = (rec3 as Dictionary)[k]
	world.wave_reserve = _int_dict(state.get("wave_reserve", {}))
	world.wave_initial = _int_dict(state.get("wave_initial", {}))
	world.wave_landed = _int_dict(state.get("wave_landed", {}))
	world.wave_timed = bool(state.get("wave_timed", false))
	world.wave_timed_at = float(state.get("wave_timed_at", 0.0))
	world.wave_timed_done = bool(state.get("wave_timed_done", false))
	return {"ok": true, "reason": "", "skipped_fields": skipped}

# ---------------------------------------------------------------------------
# Plain data helpers
# ---------------------------------------------------------------------------

## Every plain script property of one object, by name, as the record keeps it.
static func _props_of(obj: Object, count: Array, skip: Array = []) -> Dictionary:
	var out: Dictionary = {}
	for p in obj.get_property_list():
		var usage: int = int(p.get("usage", 0))
		if (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var pname: String = String(p.get("name", ""))
		if skip.has(pname):
			continue
		if pname == "":
			continue
		var value: Variant = obj.get(pname)
		var plain: Variant = _to_plain(value)
		if plain == null and value != null:
			count[0] = int(count[0]) + 1
			continue
		out[pname] = plain
	return out

## Set the stored properties back. Returns how many names the object no longer
## has, which is how a record from another build shows up here.
static func _set_props(obj: Object, rec: Dictionary) -> int:
	var have: Dictionary = {}
	for p in obj.get_property_list():
		if (int(p.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			have[String(p.get("name", ""))] = true
	var missing: int = 0
	for k in (rec as Dictionary).keys():
		var name: String = String(k)
		if not have.has(name):
			missing += 1
			continue
		obj.set(name, _from_plain(rec[k], obj.get(name)))
	return missing

## A value the record can hold, or null when the record cannot hold it.
static func _to_plain(value: Variant) -> Variant:
	if value == null:
		return null
	var t: int = typeof(value)
	if PLAIN_TYPES.has(t):
		return value
	if t == TYPE_PACKED_VECTOR2_ARRAY:
		var out: Array = []
		for v in (value as PackedVector2Array):
			out.append(v)
		return out
	if t == TYPE_PACKED_INT32_ARRAY:
		var out2: Array = []
		for n in (value as PackedInt32Array):
			out2.append(n)
		return out2
	if t == TYPE_ARRAY:
		var out3: Array = []
		for item in (value as Array):
			var p: Variant = _to_plain(item)
			if p == null and item != null:
				return null
			out3.append(p)
		return out3
	if t == TYPE_DICTIONARY:
		var out4: Dictionary = {}
		for k in (value as Dictionary).keys():
			if not (k is String or k is int or k is float or k is bool):
				return null
			var p2: Variant = _to_plain((value as Dictionary)[k])
			if p2 == null and (value as Dictionary)[k] != null:
				return null
			out4[k] = p2
		return out4
	return null

## A stored value back in the type the property already holds.
static func _from_plain(value: Variant, current: Variant) -> Variant:
	# A typed array keeps its type: the stored plain array is assigned into a
	# copy of the current one, so an Array[int] stays an Array[int].
	if current is Array and value is Array:
		var out0: Array = (current as Array).duplicate()
		out0.clear()
		out0.assign(value)
		return out0
	if current is PackedVector2Array and value is Array:
		var out: PackedVector2Array = PackedVector2Array()
		for v in (value as Array):
			if v is Vector2:
				out.append(v)
		return out
	if current is PackedInt32Array and value is Array:
		var out2: PackedInt32Array = PackedInt32Array()
		for n in (value as Array):
			if n is int or n is float:
				out2.append(int(n))
		return out2
	if current is Vector2 and value is Vector2:
		return value
	if current is float and (value is int or value is float):
		return float(value)
	if current is int and (value is int or value is float):
		return int(value)
	if current is bool and value is bool:
		return value
	if current is String and value is String:
		return value
	return value

static func _plain_copy(value: Variant, count: Array) -> Dictionary:
	var out: Dictionary = {}
	if not (value is Dictionary):
		return out
	for k in (value as Dictionary).keys():
		var plain: Variant = _to_plain((value as Dictionary)[k])
		if plain == null and (value as Dictionary)[k] != null:
			count[0] = int(count[0]) + 1
			continue
		out[String(k)] = plain
	return out

static func _int_dict(value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (value is Dictionary):
		return out
	for k in (value as Dictionary).keys():
		var v: Variant = (value as Dictionary)[k]
		if v is int or v is float:
			out[int(k)] = int(v)
	return out

static func _result(status: String, message: String) -> Dictionary:
	return {"status": status, "message": message, "state": {}}
