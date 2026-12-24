class_name CFSave
extends RefCounted

## Beta save: one record, written when a mission ends. The main menu CONTINUE
## reads it back and opens the same end of mission card. There is no mid fight
## save: the record holds the mission end state only, and nothing here changes
## the save format itself. SimWorld owns reading and writing a record.

const PATH: String = "user://cf_continue.save"

const MSG_MISSING: String = "NO SAVED GAME TO CONTINUE"
const MSG_VERSION: String = "THAT SAVE IS FROM ANOTHER VERSION. START A NEW MISSION."
const MSG_BROKEN: String = "THAT SAVE IS DAMAGED. START A NEW MISSION."

## Write the record for this world at path. True when the file was written.
static func save_continue(world: SimWorld, path: String = PATH) -> bool:
	if world == null:
		return false
	return bool(world.save_game(path))

## True when a record exists. Thin on purpose: read() says if it is usable.
static func has_continue(path: String = PATH) -> bool:
	return FileAccess.file_exists(path)

## Read the record at path, check it, and say what it is.
## status is "ok", "missing", "version" or "broken". message is a plain line
## the menu can show. state is the record itself, empty unless status is "ok".
static func read(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _result("missing", MSG_MISSING)
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _result("broken", MSG_BROKEN)
	if f.get_length() > SimWorld.SAVE_MAX_BYTES:
		f.close()
		return _result("broken", MSG_BROKEN)
	var text: String = f.get_as_text()
	f.close()
	# The same two refusals SimWorld.load_game makes: text tags that build
	# objects, and a parsed value that is not plain data.
	if text.contains("Object(") or text.contains("Resource(") or text.contains("ExtResource"):
		return _result("broken", MSG_BROKEN)
	var parsed: Variant = str_to_var(text)
	if not (parsed is Dictionary):
		return _result("broken", MSG_BROKEN)
	var state: Dictionary = parsed
	if not SimWorld.is_plain_save_data(state):
		return _result("broken", MSG_BROKEN)
	if not version_ok(state):
		return _result("version", MSG_VERSION)
	return {"status": "ok", "message": "", "state": state}

## The one version guard. A record from another save version, or from another
## game version, is refused whole. Both are written by SimWorld.save_state.
static func version_ok(state: Dictionary) -> bool:
	if int(state.get("save_version", -1)) != SimWorld.SAVE_VERSION:
		return false
	return String(state.get("game_version", "")) == SimWorld.SAVE_GAME_VERSION

## The line the CONTINUE button shows under its label.
static func summary(state: Dictionary) -> String:
	var name: String = String(state.get("mission_name", ""))
	if name == "":
		name = String(state.get("map_name", "SAVED MISSION"))
	var res: String = String(state.get("result", ""))
	if res == "":
		return "%s  ·  pick up at the end card" % name
	return "%s  ·  %s  ·  pick up at the end card" % [name, res]

static func _result(status: String, message: String) -> Dictionary:
	return {"status": status, "message": message, "state": {}}
