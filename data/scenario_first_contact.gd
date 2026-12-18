class_name CFFirstContact
extends RefCounted
## Scenario data for "First Contact - Mansour Street" (Phase 1: infantry core).
## The battle is 6 US Army soldiers against 6 insurgents. The Warhorse tank from
## Phase 0 can be switched on for the combined-arms variant.
## All names, places and layouts are original.

const TITLE: String = "FIRST CONTACT"
const PLACE: String = "MANSOUR STREET"
const BUILDING_NAME: String = "AL-SALAM BAKERY"
const BUILDING_RECT: Rect2 = Rect2(470.0, 118.0, 236.0, 158.0)
const ROAD_Y0: float = 310.0
const ROAD_Y1: float = 438.0

const US_FACTION: String = "us_army"
const INS_FACTION: String = "insurgents"
const US_SUPPLY: Vector2 = Vector2(128.0, 664.0)
const INS_SUPPLY: Vector2 = Vector2(1012.0, 686.0)
const US_SUPPLY_POOL: int = 480
const INS_SUPPLY_POOL: int = 360

## 6-man US Army fireteam. Entries carry their faction, role flags and weapons.
const US_ROSTER: Array = [
	{"name": "Marcus Hale", "rank": "SGT", "role": "Team Leader", "weapon": "carbine", "leader": true, "faction": "us_army", "actor": "usa_squad_leader"},
	{"name": "Elias Ward", "rank": "CPL", "role": "Machine Gunner", "weapon": "saw", "faction": "us_army", "actor": "usa_auto_rifleman"},
	{"name": "Jonah Price", "rank": "SPC", "role": "Marksman", "weapon": "m14", "faction": "us_army", "actor": "usa_team_leader"},
	{"name": "Owen Mercer", "rank": "SPC", "role": "Combat Medic", "weapon": "mp5", "medic": true, "medkits": 3, "faction": "us_army", "actor": "usa_combat_medic"},
	{"name": "Theo Larkin", "rank": "PFC", "role": "Rifleman", "weapon": "carbine", "faction": "us_army", "actor": "usa_rifleman"},
	{"name": "Diego Salas", "rank": "PFC", "role": "Combat Engineer", "weapon": "carbine", "engineer": true, "faction": "us_army", "actor": "usa_grenadier"}
]

## 6-man insurgent cell (Red Cell).
const INS_ROSTER: Array = [
	{"name": "Rashid Karim", "rank": "EMIR", "role": "Cell Leader", "weapon": "ak", "leader": true, "faction": "insurgents", "actor": "ins_leader"},
	{"name": "Tariq Nasser", "rank": "", "role": "Machine Gunner", "weapon": "pkm", "faction": "insurgents", "actor": "ins_lmg_gunner"},
	{"name": "Sami Aziz", "rank": "", "role": "Rocket Gunner", "weapon": "rpg", "faction": "insurgents", "actor": "ins_rpg_gunner"},
	{"name": "Faris Halabi", "rank": "", "role": "Rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"},
	{"name": "Nabil Mansour", "rank": "", "role": "Sapper", "weapon": "ak", "engineer": true, "faction": "insurgents", "actor": "ins_rifleman_2"},
	{"name": "Yusuf Darwish", "rank": "", "role": "Cell Medic", "weapon": "ak", "medic": true, "medkits": 3, "faction": "insurgents", "actor": "ins_rpg_loader"}
]

## Cover layout. Each entry is a low wall/barrier (protects, does not block sight),
## or a tall object (blocks sight and bullets), with original art per kind.
static func cover_layout() -> Array:
	return [
		# West: US deployment yard.
		{"kind": "barrier", "rect": Rect2(292.0, 520.0, 20.0, 92.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "sandbags", "rect": Rect2(166.0, 618.0, 106.0, 24.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "drums", "rect": Rect2(138.0, 560.0, 34.0, 58.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "crates", "rect": Rect2(88.0, 452.0, 46.0, 42.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "planter", "rect": Rect2(382.0, 590.0, 54.0, 28.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},

		# South-central market.
		{"kind": "barrier", "rect": Rect2(448.0, 486.0, 92.0, 20.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "barrier", "rect": Rect2(566.0, 548.0, 20.0, 84.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "low_wall", "rect": Rect2(508.0, 640.0, 100.0, 18.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": false},
		{"kind": "crates", "rect": Rect2(632.0, 610.0, 48.0, 44.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "car", "rect": Rect2(716.0, 512.0, 86.0, 40.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "drums", "rect": Rect2(694.0, 462.0, 58.0, 34.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "planter", "rect": Rect2(746.0, 640.0, 54.0, 28.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},

		# North of the road, around the bakery.
		{"kind": "dumpster", "rect": Rect2(382.0, 214.0, 64.0, 40.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "planter", "rect": Rect2(348.0, 334.0, 48.0, 24.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "barrier", "rect": Rect2(552.0, 340.0, 88.0, 20.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "crates", "rect": Rect2(724.0, 196.0, 46.0, 42.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},

		# East: insurgent side.
		{"kind": "sandbags", "rect": Rect2(756.0, 366.0, 102.0, 24.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "low_wall", "rect": Rect2(894.0, 392.0, 102.0, 20.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": false},
		{"kind": "stall", "rect": Rect2(836.0, 214.0, 58.0, 66.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "crates", "rect": Rect2(760.0, 270.0, 48.0, 40.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "car", "rect": Rect2(890.0, 524.0, 86.0, 40.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "barrier", "rect": Rect2(800.0, 466.0, 86.0, 20.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": true},
		{"kind": "dumpster", "rect": Rect2(930.0, 598.0, 64.0, 40.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},

		# North-east: alley cover.
		{"kind": "low_wall", "rect": Rect2(812.0, 150.0, 106.0, 18.0), "low": true, "tall": false, "blocks_move": true, "tank_crush": false},
		{"kind": "crates", "rect": Rect2(942.0, 168.0, 44.0, 42.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false},
		{"kind": "dumpster", "rect": Rect2(756.0, 92.0, 58.0, 36.0), "low": false, "tall": true, "blocks_move": true, "tank_crush": false}
	]

## Decorative palm trees. Purely visual, placed where units do not walk.
static func palms() -> Array:
	return [
		{"pos": Vector2(50.0, 70.0), "scale": 1.0},
		{"pos": Vector2(428.0, 74.0), "scale": 0.9},
		{"pos": Vector2(1232.0, 596.0), "scale": 1.05},
		{"pos": Vector2(1228.0, 72.0), "scale": 0.95},
		{"pos": Vector2(-70.0, 590.0), "scale": 1.0},
		{"pos": Vector2(1360.0, 540.0), "scale": 1.0}
	]
