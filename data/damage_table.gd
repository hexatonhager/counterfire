class_name CFDamageTable
extends RefCounted
## One damage and armour table for the whole game. Rows are damage types,
## columns are armour classes, each cell is the multiplier a hit takes against
## that class. The table lives in data/damage_armor_table.csv as a plain file a
## designer can edit without touching code: a new damage type is a new row and a
## new armour class is a new column.
##
## A pair the table does not know falls back to the default row and the default
## column, never to zero. The default multiplier is 1.0, so a hit is never
## silently thrown away.

const PATH: String = "res://data/damage_armor_table.csv"
## The row an unknown damage type reads, and the column an unknown armour class
## reads.
const DEFAULT_DAMAGE: String = "bullet"
const DEFAULT_ARMOR: String = "soft_body"
## The multiplier of a pair that is missing in both.
const DEFAULT_MULT: float = 1.0

## The cause words the game already passes around, read as the damage types of
## the table. A cause this map does not know reads as the default row.
const CAUSE_TYPES: Dictionary = {
	"bullet": "bullet", "rifle": "bullet", "carbine": "bullet", "smg": "bullet",
	"mp5": "bullet", "ak": "bullet", "m4": "bullet", "pistol": "bullet",
	"test_bullet": "bullet",
	"mg": "heavy_bullet", "hmg": "heavy_bullet", "saw": "heavy_bullet",
	"pkm": "heavy_bullet", "heavy_bullet": "heavy_bullet",
	"dmr": "sniper_bullet", "sniper": "sniper_bullet", "svd": "sniper_bullet",
	"sniper_bullet": "sniper_bullet",
	"atgm": "missile", "missile": "missile",
	"rpg": "rocket", "rocket": "rocket", "rocket_pod": "rocket", "heat": "rocket",
	"blast": "explosion", "explosion": "explosion", "shell": "explosion",
	"cannon": "explosion", "ied": "explosion", "mine": "explosion",
	"grenade": "explosion", "bomb": "explosion", "test_blast": "explosion",
	"c4": "c4", "satchel": "c4", "demo": "c4",
	"fire": "fire", "molotov": "fire", "burn": "fire", "burning": "fire",
	"fall": "fall", "collapse": "fall",
	"crush": "crush", "tracked": "crush", "runover": "crush",
	"bash": "bash", "melee": "bash", "kick": "bash",
	"blade": "blade", "knife": "blade", "machete": "blade",
	"gas": "gas", "smoke": "gas", "tear_gas": "gas",
	"script": "script", "bleedout": "script",
}

## The vehicle kinds of the game read as armour classes.
const VEHICLE_ARMOR: Dictionary = {
	"mbt": "tank",
	"mrap": "mrap",
	"apc": "heavy",
	"armored_car": "medium",
	"technical_mg": "light",
	"technical_rocket": "light",
	"t72b3": "tank", "ztz99a": "tank", "leopard2a7": "tank",
	"tigr": "mrap", "mengshi": "mrap", "dingo": "mrap",
	"btr82a": "medium", "zbl08": "medium", "amx10rc": "medium",
}

## The parsed table, kept once per run.
static var _cache: Dictionary = {}

## The table as {damage_types: Array, armor_classes: Array, cells: Dictionary},
## read from the plain file.
static func table() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	_cache = parse(FileAccess.get_file_as_string(PATH))
	return _cache

## Read a table text in the file shape. Every line starting with # is a note,
## the first other line is the header, the rest are rows of the same length. A
## short or long row is dropped rather than read as a wrong number.
static func parse(text: String) -> Dictionary:
	var damage_types: Array = []
	var armor_classes: Array = []
	var cells: Dictionary = {}
	var header_done: bool = false
	for raw_line in text.split("\n"):
		var line: String = raw_line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts: PackedStringArray = line.split(",")
		if not header_done:
			header_done = true
			for i in range(1, parts.size()):
				armor_classes.append(parts[i].strip_edges())
			continue
		var type_id: String = String(parts[0]).strip_edges()
		if type_id == "":
			continue
		var row: Dictionary = {}
		for i in range(1, parts.size()):
			if i - 1 >= armor_classes.size():
				break
			var value: String = String(parts[i]).strip_edges()
			row[String(armor_classes[i - 1])] = value.to_float() if value != "" else 1.0
		# A row keeps only the cells of the header columns.
		if row.size() != armor_classes.size():
			continue
		cells[type_id] = row
		damage_types.append(type_id)
	return {"damage_types": damage_types, "armor_classes": armor_classes, "cells": cells}

static func reload() -> Dictionary:
	_cache = {}
	return table()

static func damage_types() -> Array:
	return table()["damage_types"]

static func armor_classes() -> Array:
	return table()["armor_classes"]

static func has_damage_type(id: String) -> bool:
	return (table()["cells"] as Dictionary).has(id)

static func has_armor_class(id: String) -> bool:
	return (table()["armor_classes"] as Array).has(id)

## The damage type a cause word reads as. An unknown cause reads as the default
## row, never as something empty.
static func damage_type_for_cause(cause: String) -> String:
	var key: String = cause.strip_edges().to_lower()
	return String(CAUSE_TYPES.get(key, DEFAULT_DAMAGE))

## The armour class of a soldier: special forces men read as their own class,
## every other man as a soft body.
static func armor_class_for_soldier(s: CFSoldier) -> String:
	if s != null and bool(s.is_special_forces):
		return "special_forces"
	return "soft_body"

## The armour class of a vehicle kind. An unknown kind reads as the light class.
static func armor_class_for_vehicle(kind: String) -> String:
	return String(VEHICLE_ARMOR.get(kind, "light"))

## The multiplier of one damage type against one armour class. An unknown type
## reads the default row, an unknown class the default column, and a pair that
## is missing in both reads DEFAULT_MULT. The answer is never zero unless the
## table says zero.
static func multiplier(damage_type: String, armor_class: String) -> float:
	return multiplier_in(table(), damage_type, armor_class)

## The same lookup on a table a caller already holds, so a test or a tool can
## read the shipped file or one it built from text.
static func multiplier_in(t: Dictionary, damage_type: String, armor_class: String) -> float:
	var cells: Dictionary = t.get("cells", {})
	var classes: Array = t.get("armor_classes", [])
	if cells.is_empty() or classes.is_empty():
		return DEFAULT_MULT
	var type_id: String = damage_type if cells.has(damage_type) else DEFAULT_DAMAGE
	var armor_id: String = armor_class if classes.has(armor_class) else DEFAULT_ARMOR
	var row: Dictionary = cells.get(type_id, {})
	if row.has(armor_id):
		return float(row[armor_id])
	return DEFAULT_MULT

## The multiplier of a cause word against an armour class.
static func multiplier_for_cause(cause: String, armor_class: String) -> float:
	return multiplier(damage_type_for_cause(cause), armor_class)

## The damage a hit of one cause does to a soldier, after the table.
static func soldier_damage(amount: float, cause: String, s: CFSoldier) -> float:
	return amount * multiplier_for_cause(cause, armor_class_for_soldier(s))

## The damage a hit of one cause does to a vehicle of one kind, after the table.
static func vehicle_damage(amount: float, cause: String, kind: String) -> float:
	return amount * multiplier_for_cause(cause, armor_class_for_vehicle(kind))

## A check of the file, for the docs and the tests: every pair has a number,
## every row has every column, and the defaults are there.
static func validate() -> Dictionary:
	var t: Dictionary = table()
	var types: Array = t["damage_types"]
	var classes: Array = t["armor_classes"]
	var missing: Array = []
	var cells: Dictionary = t["cells"]
	for type_id in types:
		var row: Dictionary = cells[type_id]
		for class_id in classes:
			if not row.has(class_id) or typeof(row[class_id]) != TYPE_FLOAT:
				missing.append("%s/%s" % [type_id, class_id])
	return {
		"damage_types": types,
		"armor_classes": classes,
		"pairs": types.size() * classes.size(),
		"missing": missing,
		"has_default_damage": cells.has(DEFAULT_DAMAGE),
		"has_default_armor": classes.has(DEFAULT_ARMOR),
		"ok": missing.is_empty() and cells.has(DEFAULT_DAMAGE) and classes.has(DEFAULT_ARMOR),
	}
