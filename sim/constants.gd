class_name CF
extends RefCounted
## Shared constants for the Counterfire simulation and view.

const WORLD_W: float = 1280.0
const WORLD_H: float = 720.0
const TICK_RATE: int = 60
const DT: float = 1.0 / 60.0
const BUILDING_WALL: float = 14.0
const BREACH_HALF_WIDTH: float = 28.0

enum Team { US = 0, INS = 1 }
enum Stance { STAND = 0, CROUCH = 1, PRONE = 2 }
enum BuildingState { INTACT = 0, SCARRED = 1, DAMAGED = 2, PARTIALLY_COLLAPSED = 3, RUINED = 4, GROUND_CLEARED = 5 }

const UNIT_ALPHA: int = 0
const UNIT_WARHORSE: int = 1
const UNIT_RED_CELL: int = 2
const UNIT_HORNET: int = 3
const UNIT_MORTAR: int = 4
const UNIT_MORTAR_INS: int = 5

## Phase 5 battle sizes. Duels keep 1 man per side, skirmish keeps the classic
## 6 vs 6, grand battles put 4 squads of 8 on each side of a big map, and a
## field army puts 32 squads of up to 12 men on each side of a big map.
const SIZE_DUEL: int = 1
const SIZE_SKIRMISH: int = 6
const SIZE_GRAND: int = 32
const SIZE_ARMY: int = 384

## Squads a side and men in a squad, by battle size. Every scale rule reads
## these, so a new tier is one row here and one case in each match below.
const SQUADS_GRAND: int = 4
const SQUADS_ARMY: int = 32
const SQUAD_MEN_GRAND: int = 8
const SQUAD_MEN_ARMY: int = 12

static func normalize_battle_size(n: int) -> int:
	if n >= SIZE_ARMY:
		return SIZE_ARMY
	if n >= SIZE_GRAND:
		return SIZE_GRAND
	if n == SIZE_DUEL:
		return SIZE_DUEL
	return SIZE_SKIRMISH

static func battle_size_name(n: int) -> String:
	match normalize_battle_size(n):
		SIZE_DUEL:
			return "DUEL  ·  1 VS 1"
		SIZE_ARMY:
			return "FIELD ARMY  ·  384 VS 384"
		SIZE_GRAND:
			return "BIG BATTLE  ·  32 VS 32"
	return "SKIRMISH  ·  6 VS 6"

static func battle_size_desc(n: int) -> String:
	match normalize_battle_size(n):
		SIZE_DUEL:
			return "One soldier on each side. Quick and simple."
		SIZE_ARMY:
			return "32 squads of up to 12 men a side with vehicles. A long battle."
		SIZE_GRAND:
			return "32 vs 32: 4 squads of 8 per side with vehicles."
	return "The classic Alpha Squad vs Red Cell battle."

## Squads one side fields at this battle size.
static func squad_count_for_size(n: int) -> int:
	match normalize_battle_size(n):
		SIZE_ARMY:
			return SQUADS_ARMY
		SIZE_GRAND:
			return SQUADS_GRAND
	return 1

## Men one squad holds at this battle size.
static func men_per_squad_for_size(n: int) -> int:
	match normalize_battle_size(n):
		SIZE_ARMY:
			return SQUAD_MEN_ARMY
		SIZE_GRAND:
			return SQUAD_MEN_GRAND
		SIZE_DUEL:
			return 1
	return SIZE_SKIRMISH

## Men one side may put on the field at this battle size.
static func men_per_side_for_size(n: int) -> int:
	return squad_count_for_size(n) * men_per_squad_for_size(n)

## Unit ids a field army uses. Squad 0 of each side keeps the ids the rest of
## the game already knows, and the other squads fill a block above the mortar
## teams, so no unit id is a gap and every list that walks the units stays
## simple. Mortar teams keep 4 and 5, and 3 stays reserved.
const ARMY_US_SQUAD_BASE: int = 6
const ARMY_INS_SQUAD_BASE: int = 37
const ARMY_UNIT_COUNT: int = 68

static func army_squad_unit_id(team: int, i: int) -> int:
	if team == Team.US:
		return UNIT_ALPHA if i == 0 else ARMY_US_SQUAD_BASE + i - 1
	return UNIT_RED_CELL if i == 0 else ARMY_INS_SQUAD_BASE + i - 1

static func army_squad_ids(team: int) -> Array[int]:
	var out: Array[int] = []
	for i in range(SQUADS_ARMY):
		out.append(army_squad_unit_id(team, i))
	return out

## Which side and which squad index a field army unit id belongs to, or -1.
static func army_squad_index(uid: int) -> int:
	if uid == UNIT_ALPHA or uid == UNIT_RED_CELL:
		return 0
	if uid >= ARMY_US_SQUAD_BASE and uid < ARMY_US_SQUAD_BASE + SQUADS_ARMY - 1:
		return uid - ARMY_US_SQUAD_BASE + 1
	if uid >= ARMY_INS_SQUAD_BASE and uid < ARMY_INS_SQUAD_BASE + SQUADS_ARMY - 1:
		return uid - ARMY_INS_SQUAD_BASE + 1
	return -1

const TEAM_COLORS: Array[Color] = [Color("#58c4e3"), Color("#e8624c")]
const TEAM_NAMES: Array[String] = ["US ARMY", "INSURGENT CELL"]

static func angle_diff(target: float, current: float) -> float:
	return wrapf(target - current, -PI, PI)

static func stance_name(stance: int) -> String:
	match stance:
		Stance.STAND:
			return "STANDING"
		Stance.CROUCH:
			return "CROUCHED"
		Stance.PRONE:
			return "PRONE"
	return "UNKNOWN"

static func building_state_name(state: int) -> String:
	match state:
		BuildingState.INTACT:
			return "INTACT"
		BuildingState.SCARRED:
			return "SCARRED"
		BuildingState.DAMAGED:
			return "DAMAGED"
		BuildingState.PARTIALLY_COLLAPSED:
			return "PARTIALLY COLLAPSED"
		BuildingState.RUINED:
			return "RUINED"
		BuildingState.GROUND_CLEARED:
			return "GROUND CLEARED"
	return "UNKNOWN"

static func building_state_short(state: int) -> String:
	match state:
		BuildingState.INTACT:
			return "INTACT"
		BuildingState.SCARRED:
			return "SCARRED"
		BuildingState.DAMAGED:
			return "DAMAGED"
		BuildingState.PARTIALLY_COLLAPSED:
			return "PART. COLLAPSED"
		BuildingState.RUINED:
			return "RUINED"
		BuildingState.GROUND_CLEARED:
			return "GROUND CLEAR"
	return "UNKNOWN"

## Art/icon key for the six states. The art library has five roof-state columns and
## six damage_icons rows; ground cleared uses the ruined roof plus the cleared overlay.
static func building_state_key(state: int) -> String:
	match state:
		BuildingState.INTACT:
			return "intact"
		BuildingState.SCARRED:
			return "scarred"
		BuildingState.DAMAGED:
			return "damaged"
		BuildingState.PARTIALLY_COLLAPSED:
			return "partially_collapsed"
		BuildingState.RUINED:
			return "ruined"
		BuildingState.GROUND_CLEARED:
			return "ruined"
	return "intact"

static func clamp_to_world(p: Vector2, margin: float = 20.0) -> Vector2:
	return Vector2(clampf(p.x, margin, WORLD_W - margin), clampf(p.y, margin, WORLD_H - margin))
