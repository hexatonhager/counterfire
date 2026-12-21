class_name CFAttachments
extends RefCounted
## Mission planning attachments for Counterfire.
## Six slots sit on the plan screen, in this order: optic, muzzle, underbarrel,
## magazine, stock and side rail. Every slot starts on its default part.
## Parts only record what the player carries. This data changes no weapon stat;
## the job that applies the parts will read CFAttachments from the world.
##
## Icon files come from art/cfplan/ and are named <part>_64.png and <part>_32.png,
## with _locked added for a locked part (optic_reddot_locked_64.png). A part with
## no file falls back to its plain text name, so the picker works before the art
## lands.

## Slot order on the plan screen.
const SLOT_IDS: Array[String] = ["optic", "muzzle", "under", "mag", "stock", "rail"]

## Slot id -> slot label and the parts it takes, default first.
const SLOTS: Dictionary = {
	"optic": {
		"label": "OPTIC",
		"parts": ["optic_iron", "optic_reddot", "optic_scope2", "optic_scope4"]
	},
	"muzzle": {
		"label": "MUZZLE",
		"parts": ["muzzle_none", "muzzle_suppressor", "muzzle_brake", "muzzle_comp"]
	},
	"under": {
		"label": "UNDERBARREL",
		"parts": ["under_grip", "under_bipod", "under_laser", "under_launcher"]
	},
	"mag": {
		"label": "MAGAZINE",
		"parts": ["mag_std", "mag_ext", "mag_drum"]
	},
	"stock": {
		"label": "STOCK",
		"parts": ["stock_none", "stock_light", "stock_heavy"]
	},
	"rail": {
		"label": "SIDE RAIL",
		"parts": ["rail_none", "rail_light", "rail_laser"]
	}
}

## Part id -> short name, place on the weapon and whether it starts locked.
const PARTS: Dictionary = {
	"optic_iron": {"name": "IRON SIGHT", "short": "IRON", "slot": "optic", "note": "Fixed battle sight. Always fitted.", "locked": false},
	"optic_reddot": {"name": "RED DOT", "short": "RED DOT", "slot": "optic", "note": "Wide view, fast pick up in a street fight.", "locked": true},
	"optic_scope2": {"name": "2X SCOPE", "short": "2X", "slot": "optic", "note": "Two times zoom. Good down a long road.", "locked": false},
	"optic_scope4": {"name": "4X SCOPE", "short": "4X", "slot": "optic", "note": "Four times zoom. Tight view, slow to swing.", "locked": true},

	"muzzle_none": {"name": "BARE MUZZLE", "short": "BARE", "slot": "muzzle", "note": "No muzzle part fitted.", "locked": false},
	"muzzle_suppressor": {"name": "SUPPRESSOR", "short": "SUPP", "slot": "muzzle", "note": "Quieter shot. The muzzle flash drops.", "locked": true},
	"muzzle_brake": {"name": "BRAKE", "short": "BRAKE", "slot": "muzzle", "note": "Less kick between shots, more blast beside you.", "locked": false},
	"muzzle_comp": {"name": "COMPENSATOR", "short": "COMP", "slot": "muzzle", "note": "Keeps the barrel down on a burst.", "locked": true},

	"under_grip": {"name": "VERTICAL GRIP", "short": "GRIP", "slot": "under", "note": "Steady hold for a long burst.", "locked": false},
	"under_bipod": {"name": "BIPOD", "short": "BIPOD", "slot": "under", "note": "Folds out to hold a line from cover.", "locked": true},
	"under_laser": {"name": "LASER", "short": "LASER", "slot": "under", "note": "A dot on the wall for the squad to read.", "locked": false},
	"under_launcher": {"name": "LAUNCHER", "short": "LAUNCH", "slot": "under", "note": "Hangs a grenade tube under the barrel.", "locked": true},

	"mag_std": {"name": "STANDARD MAG", "short": "STD", "slot": "mag", "note": "The normal magazine for this weapon.", "locked": false},
	"mag_ext": {"name": "EXTENDED MAG", "short": "EXT", "slot": "mag", "note": "Longer magazine, a slower reload.", "locked": false},
	"mag_drum": {"name": "DRUM MAG", "short": "DRUM", "slot": "mag", "note": "A full drum. Heavy on the swing.", "locked": true},

	"stock_none": {"name": "NO STOCK", "short": "NONE", "slot": "stock", "note": "Folded or removed. Light and quick.", "locked": false},
	"stock_light": {"name": "LIGHT STOCK", "short": "LIGHT", "slot": "stock", "note": "A light shoulder stock.", "locked": false},
	"stock_heavy": {"name": "HEAVY STOCK", "short": "HEAVY", "slot": "stock", "note": "A heavy stock for a steady aim.", "locked": true},

	"rail_none": {"name": "BARE RAIL", "short": "BARE", "slot": "rail", "note": "Nothing on the side rail.", "locked": false},
	"rail_light": {"name": "LIGHT", "short": "LIGHT", "slot": "rail", "note": "A small lamp for dark rooms and stairs.", "locked": false},
	"rail_laser": {"name": "RAIL LASER", "short": "LASER", "slot": "rail", "note": "A second laser on the side rail.", "locked": false}
}

## Icon folder, size pattern and the two sizes the artist draws.
const ICON_DIR: String = "res://art/cfplan"
const ICON_SIZES: Array[String] = ["64", "32"]

# ---------------------------------------------------------------- Art id sets
# One id set for the plan and the art branches. No id is renamed here: these
# tables point a plan slot or a plan optic at the file names the artists already
# use, so the plan screen and the weapon art cannot drift apart.
#
# Slot icons: branch art-cfatt, head 183bd67, folder art/cfatt, 96 and 48 px.
# Reticles: branch art-cf-reticles, head cb590dd, folder art/cfreticle, 128 and
# 64 px. The 4X reticle has no file on that branch yet; it is the art job on its
# own branch, so optic_scope4 is named in NO_RETICLE instead.

## Plan slot id -> the art-cfatt slot name.
const SLOT_ART: Dictionary = {
	"optic": "optic",
	"muzzle": "muzzle",
	"under": "underbarrel",
	"mag": "magazine",
	"stock": "stock",
	"rail": "side_rail"
}

const SLOT_ART_BRANCH: String = "art-cfatt"
const SLOT_ART_HEAD: String = "183bd67"
const SLOT_ART_DIR: String = "art/cfatt"
const SLOT_ART_SIZES: Array[String] = ["96", "48"]

## Plan optic part id -> the reticle id on art-cf-reticles. A part not in this
## table has no reticle, and NO_RETICLE must name it.
const RETICLE_FOR_PART: Dictionary = {
	"optic_iron": "reticle_optic_iron",
	"optic_reddot": "reticle_optic_red_dot",
	"optic_scope2": "reticle_optic_scope"
}

const RETICLE_BRANCH: String = "art-cf-reticles"
const RETICLE_HEAD: String = "cb590dd"
const RETICLE_DIR: String = "art/cfreticle"
const RETICLE_SIZES: Array[String] = ["128", "64"]

## Plan parts with no reticle art, and why. A part must be in one table or the
## other, never in both and never in neither.
const NO_RETICLE: Dictionary = {
	"optic_scope4": "No 4X reticle on art-cf-reticles; the 4X art is its own job."
}

## The art-cfatt slot name for a plan slot, or "" when the slot is unknown.
static func slot_art_name(slot: String) -> String:
	return String(SLOT_ART.get(slot, ""))

## The slot icon files, for example art/cfatt/optic_96.png and _48.png.
static func slot_art_files(slot: String) -> Array[String]:
	var out: Array[String] = []
	var n: String = slot_art_name(slot)
	if n == "":
		return out
	for s in SLOT_ART_SIZES:
		out.append("%s/%s_%s.png" % [SLOT_ART_DIR, n, s])
	return out

## The HUD state pip files for a slot, worn and empty at 32 px.
static func slot_pip_files(slot: String, state: String) -> String:
	var n: String = slot_art_name(slot)
	if n == "" or state not in ["worn", "empty"]:
		return ""
	return "%s/pip_%s_%s_32.png" % [SLOT_ART_DIR, n, state]

## The reticle id for a plan optic part, or "" when it has none.
static func reticle_id(part_id: String) -> String:
	return String(RETICLE_FOR_PART.get(part_id, ""))

## True when the part is named as having no reticle, with the reason why.
static func has_no_reticle(part_id: String) -> bool:
	return NO_RETICLE.has(part_id)

## The reticle files for a plan optic part, for example
## art/cfreticle/reticle_optic_iron_128.png. Empty when the part has none.
static func reticle_files(part_id: String) -> Array[String]:
	var out: Array[String] = []
	var rid: String = reticle_id(part_id)
	if rid == "":
		return out
	for s in RETICLE_SIZES:
		out.append("%s/%s_%s.png" % [RETICLE_DIR, rid, s])
	return out

## Plan optics that break the one id set: a part with both a reticle and a "no
## reticle" note, or with neither. Empty in a good build.
static func parts_without_id_rule() -> Array[String]:
	var out: Array[String] = []
	for p in parts("optic"):
		var has_one: bool = RETICLE_FOR_PART.has(p)
		var has_none: bool = NO_RETICLE.has(p)
		if has_one == has_none:
			out.append(p)
	return out

static func slot_ids() -> Array[String]:
	return SLOT_IDS.duplicate()

static func has_slot(slot: String) -> bool:
	return SLOTS.has(slot)

static func has_part(part_id: String) -> bool:
	return PARTS.has(part_id)

static func slot_label(slot: String) -> String:
	if not SLOTS.has(slot):
		return ""
	return String((SLOTS[slot] as Dictionary)["label"])

static func parts(slot: String) -> Array[String]:
	var out: Array[String] = []
	if not SLOTS.has(slot):
		return out
	for p in (SLOTS[slot] as Dictionary)["parts"]:
		out.append(String(p))
	return out

## The part a slot starts on: always the first one in its list.
static func default_choice(slot: String) -> String:
	var list: Array[String] = parts(slot)
	return list[0] if not list.is_empty() else ""

# --------------------------------------------- Per weapon part lists
# A weapon entry in CFWeapons may name the parts it takes in each slot. These
# helpers read that list and fall back to the full slot list when the weapon
# names none, which keeps every weapon that has no list exactly as it was.

## The parts a weapon offers in one slot. Empty means the weapon has no part
## in that slot, so the slot is hidden for that weapon.
static func parts_for(weapon_id: String, slot: String) -> Array[String]:
	var named: Variant = CFWeapons.attach_parts(weapon_id, slot)
	if named == null:
		return parts(slot)
	var out: Array[String] = []
	for p in (named as Array[String]):
		# A part named for the wrong slot is dropped, not shown in two slots.
		if part_slot(p) == slot:
			out.append(p)
	return out

## The part a slot starts on for this weapon: the first one it offers.
static func default_for(weapon_id: String, slot: String) -> String:
	var list: Array[String] = parts_for(weapon_id, slot)
	return list[0] if not list.is_empty() else ""

## True when this weapon offers at least one part in this slot.
static func offers(weapon_id: String, slot: String) -> bool:
	return not parts_for(weapon_id, slot).is_empty()

## The slots this weapon has a part for, in screen order.
static func slots_for(weapon_id: String) -> Array[String]:
	var out: Array[String] = []
	for slot in SLOT_IDS:
		if offers(weapon_id, slot):
			out.append(slot)
	return out

## Every part the weapon offers, all slots together.
static func all_parts_for(weapon_id: String) -> Array[String]:
	var out: Array[String] = []
	for slot in SLOT_IDS:
		for p in parts_for(weapon_id, slot):
			out.append(p)
	return out

## Move one step through the parts this weapon offers in a slot.
static func cycle_for(weapon_id: String, slot: String, part_id: String, step: int) -> String:
	var list: Array[String] = parts_for(weapon_id, slot)
	if list.is_empty():
		return ""
	var i: int = list.find(part_id)
	if i < 0:
		return list[0]
	return list[posmod(i + step, list.size())]

## Position of a part in the weapon's list for its slot, or -1.
static func index_for(weapon_id: String, slot: String, part_id: String) -> int:
	return parts_for(weapon_id, slot).find(part_id)

## A full choice set for one weapon: a part the weapon does not offer, or one
## from the wrong slot, falls back to the weapon default for that slot. A slot
## the weapon has no part for stays empty.
static func normalize_for(weapon_id: String, choice: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for slot in SLOT_IDS:
		var list: Array[String] = parts_for(weapon_id, slot)
		var want: String = String(choice.get(slot, ""))
		if not list.has(want):
			want = list[0] if not list.is_empty() else ""
		out[slot] = want
	return out

## Every slot on its weapon default.
static func defaults_for(weapon_id: String) -> Dictionary:
	return normalize_for(weapon_id, {})

## Every slot on its default part.
static func defaults() -> Dictionary:
	var out: Dictionary = {}
	for slot in SLOT_IDS:
		out[slot] = default_choice(slot)
	return out

## A full choice set: missing or unknown slots take their default, and a part
## that does not belong to its slot also falls back to the default.
static func normalize(choice: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for slot in SLOT_IDS:
		var want: String = String(choice.get(slot, ""))
		if not parts(slot).has(want):
			want = default_choice(slot)
		out[slot] = want
	return out

static func part_name(part_id: String) -> String:
	if not PARTS.has(part_id):
		return ""
	return String((PARTS[part_id] as Dictionary)["name"])

static func part_slot(part_id: String) -> String:
	if not PARTS.has(part_id):
		return ""
	return String((PARTS[part_id] as Dictionary)["slot"])

## Two-word label for narrow cells, such as the plan strip on the brief.
static func short_label(part_id: String) -> String:
	if not PARTS.has(part_id):
		return ""
	return String((PARTS[part_id] as Dictionary).get("short", ""))

static func part_note(part_id: String) -> String:
	if not PARTS.has(part_id):
		return ""
	return String((PARTS[part_id] as Dictionary)["note"])

## The short label for a cell, or NONE when the slot holds no part.
static func cell_label(part_id: String) -> String:
	return short_label(part_id) if part_id != "" else "NONE"

## The full label for a row, or NO PART when the slot holds no part.
static func row_label(part_id: String) -> String:
	return label(part_id) if part_id != "" else "NO PART"

static func is_locked(part_id: String) -> bool:
	if not PARTS.has(part_id):
		return false
	return bool((PARTS[part_id] as Dictionary)["locked"])

static func index_of(slot: String, part_id: String) -> int:
	return parts(slot).find(part_id)

## Move one step through a slot's parts, wrapping at both ends.
static func cycle(slot: String, part_id: String, step: int) -> String:
	var list: Array[String] = parts(slot)
	if list.is_empty():
		return ""
	var i: int = list.find(part_id)
	if i < 0:
		# An unknown current part shows the default rather than a surprise jump.
		return list[0]
	i = posmod(i + step, list.size())
	return list[i]

## File name for a part icon, for example optic_reddot_locked_64.png.
static func icon_file_name(part_id: String, icon_size: String = "64") -> String:
	if not PARTS.has(part_id):
		return ""
	var base: String = part_id + ("_locked" if is_locked(part_id) else "")
	return "%s_%s.png" % [base, icon_size]

static func icon_path(part_id: String, icon_size: String = "64") -> String:
	var f: String = icon_file_name(part_id, icon_size)
	return "" if f == "" else ICON_DIR + "/" + f

## True when the artist's PNG for this part is in the project.
static func has_icon(part_id: String, icon_size: String = "64") -> bool:
	var p: String = icon_path(part_id, icon_size)
	return p != "" and ResourceLoader.exists(p)

## The words a row shows for a part. With art, the name alone; without art the
## name is still shown, so this is the same text either way.
static func label(part_id: String) -> String:
	var n: String = part_name(part_id)
	return n if n != "" else "UNKNOWN"
