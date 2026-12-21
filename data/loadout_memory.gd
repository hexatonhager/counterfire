class_name CFLoadoutMemory
extends RefCounted
## Remembers the attachment set the player last took into each mission type.
## A mission type is the mission id ("first_contact", "valley_push", ...); a
## custom game with no mission id uses the key "custom".
##
## The plan screen opens on the set saved for the mission it is about to start,
## and saves that set again when the mission starts. A mission type with nothing
## saved yet opens on the plain defaults.
##
## Stored in CFGameSettings.plan_memory and written to the settings file, so the
## pick survives an app restart. Nothing here changes a weapon stat.

## Key used when there is no mission id, such as a custom game.
const CUSTOM_KEY: String = "custom"

## One key per mission type. An empty id falls back to the custom key.
static func key_for(mission_id: String) -> String:
	var k: String = mission_id.strip_edges()
	return k if k != "" else CUSTOM_KEY

## True when this mission type has a set saved.
static func has_saved(settings: CFGameSettings, mission_id: String) -> bool:
	if settings == null:
		return false
	return settings.plan_memory.has(key_for(mission_id))

## The set the plan screen opens on: the saved set for this mission type, made
## safe for the parts open now, or the plain defaults when nothing is saved.
## An id this build does not know, or a part that is no longer open, falls back
## to the slot default.
static func recall(settings: CFGameSettings, mission_id: String) -> Dictionary:
	if settings == null:
		return CFAttachments.defaults()
	var key: String = key_for(mission_id)
	if not settings.plan_memory.has(key):
		return CFAttachments.defaults()
	var raw: Variant = settings.plan_memory[key]
	if not (raw is Dictionary):
		return CFAttachments.defaults()
	var clean: Dictionary = settings.sanitize_attachments(raw as Dictionary)
	return CFAttachments.normalize(clean)

## Save the set for this mission type and write the settings file. The set is
## sanitized first, so a locked or unknown part is never stored. Returns true
## when the file was written.
static func remember(settings: CFGameSettings, mission_id: String, choice: Dictionary) -> bool:
	if settings == null:
		return false
	var key: String = key_for(mission_id)
	settings.plan_memory[key] = settings.sanitize_attachments(CFAttachments.normalize(choice))
	return settings.save_to()

## Drop the set for one mission type and write the file. Used by tests and by a
## reset of the plan screen.
static func forget(settings: CFGameSettings, mission_id: String) -> bool:
	if settings == null:
		return false
	var key: String = key_for(mission_id)
	if not settings.plan_memory.has(key):
		return false
	settings.plan_memory.erase(key)
	return settings.save_to()
