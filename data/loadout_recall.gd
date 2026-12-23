class_name CFLoadoutRecall
extends RefCounted
## The last force the player took into a battle on each map.
##
## The picker remembers, per map, the squads, the scopes and gear, and the
## points those picks spent. When the picker opens again on that map the force
## comes back as it was, so a player who plays the same map twice does not pick
## it all again. A plain CLEAR word puts the default force back and forgets the
## map's own force.
##
## The store sits in the game settings next to the saved loadouts, so it is
## written with the same ConfigFile save. An old save with no map loadouts loads
## as an empty store and the picker opens on the default force, as before.

## The key a map's force is kept under.
static func recall_key(map_id: String) -> String:
	return String(map_id)

## True when the settings hold a force for this map.
static func has(settings: CFGameSettings, map_id: String) -> bool:
	if settings == null:
		return false
	return settings.map_loadouts.has(recall_key(map_id))

## The stored force for a map, cleaned: the squad ids and the attachment entries.
## A map with no force gives an empty dictionary.
static func stored(settings: CFGameSettings, map_id: String) -> Dictionary:
	if not has(settings, map_id):
		return {}
	var raw: Variant = settings.map_loadouts[recall_key(map_id)]
	if not (raw is Dictionary):
		return {}
	var src: Dictionary = raw
	var choices: Array = []
	var raw_choices: Variant = src.get("choices", [])
	if raw_choices is Array:
		for id in (raw_choices as Array):
			choices.append(String(id))
	var attachments: Array = []
	var raw_att: Variant = src.get("attachments", [])
	if raw_att is Array:
		for row in (raw_att as Array):
			var clean: Dictionary = {}
			if row is Dictionary:
				for slot in (row as Dictionary).keys():
					clean[String(slot)] = String((row as Dictionary)[slot])
			attachments.append(clean)
	return {
		"choices": choices,
		"attachments": attachments,
		"spend": int(src.get("spend", 0)),
		"key": String(src.get("key", "")),
	}

## Keep the force of one map. The spend is worked out from the picks, so the
## store never carries a number of its own. The force key (side, mode and battle
## size) rides along, so the force only comes back on the picker it was fought
## on: a map fought as Attack does not fill the Defense picker.
static func save(settings: CFGameSettings, map_id: String, choices: Array, attachments: Array, force_key: String = "") -> bool:
	if settings == null:
		return false
	var clean_choices: Array = []
	for id in choices:
		clean_choices.append(String(id))
	var clean_att: Array = []
	for row in attachments:
		var clean: Dictionary = {}
		if row is Dictionary:
			for slot in (row as Dictionary).keys():
				clean[String(slot)] = String((row as Dictionary)[slot])
		clean_att.append(clean)
	settings.map_loadouts[recall_key(map_id)] = {
		"choices": clean_choices,
		"attachments": clean_att,
		"spend": CFSquadBudget.spend_choices(clean_choices),
		"key": force_key,
	}
	return settings.save_to()

## Forget one map's force.
static func clear(settings: CFGameSettings, map_id: String) -> bool:
	if settings == null:
		return false
	settings.map_loadouts.erase(recall_key(map_id))
	return settings.save_to()

## True when the picker takes the map's remembered force. A loadout the player
## saved for this side, mode and battle size is their own choice and wins, so a
## map force only fills a picker the player has not saved.
static func should_restore(settings: CFGameSettings, map_id: String, has_saved_loadout: bool) -> bool:
	if has_saved_loadout:
		return false
	return has(settings, map_id)

## The force the picker opens on for this map. A stored force is read against
## this picker's own slots and default force, so a map opened at another battle
## size still gives a force that fits it: rows the store does not name, and
## kinds this picker does not offer, come from the default force.
## "restored" says whether a stored force was used at all.
static func restore(settings: CFGameSettings, map_id: String, slot_list: Array, defaults: Array, force_key: String = "") -> Dictionary:
	var base: Array = CFLoadouts.validate_choices(slot_list, defaults, defaults)
	var out: Dictionary = {
		"choices": base,
		"attachments": CFSquadAttachments.validate_all(slot_list, base, []),
		"restored": false,
		"spend": CFSquadBudget.spend(slot_list, base),
	}
	if not has(settings, map_id):
		return out
	var store: Dictionary = stored(settings, map_id)
	# A force kept by a picker of another side, mode or battle size stays there.
	var kept_key: String = String(store.get("key", ""))
	if kept_key != "" and force_key != "" and kept_key != force_key:
		return out
	var picks: Array = CFLoadouts.validate_choices(slot_list, store.get("choices", []), defaults)
	var attaches: Array = CFSquadAttachments.validate_all(slot_list, picks, store.get("attachments", []))
	out["choices"] = picks
	out["attachments"] = attaches
	out["restored"] = true
	out["spend"] = CFSquadBudget.spend_with_attachments(slot_list, picks, attaches)
	return out

## The line the picker shows beside the clear word.
static func status_text(spend_points: int) -> String:
	return "LAST FORCE FOR THIS MAP  ·  %d POINTS" % spend_points

## The word that puts the default force back.
static func clear_word() -> String:
	return "CLEAR"
