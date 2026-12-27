class_name CFMaps
extends RefCounted
## Map table. The Test map keeps the original 1280x720 Mansour Street layout
## exactly. Old District (1920x1080), Twin Valley (2560x1440), Citadel Quarter
## (4096x3072) and Grand Citadel (4608x4096) are larger maps with room for 32
## units, vehicles, buildings and cover. At 16 px/m Grand Citadel is 288 x 256 m.

const TEST_ID: String = "test"
const DISTRICT_ID: String = "district"
const VALLEY_ID: String = "valley"
const CITADEL_ID: String = "citadel"
const GRAND_ID: String = "grand"
static var _cache: Dictionary = {}

static func all_ids() -> Array[String]:
	return [TEST_ID, DISTRICT_ID, VALLEY_ID, CITADEL_ID, GRAND_ID]

static func has_map(id: String) -> bool:
	return id in all_ids()

## The map a battle at this size really fights on. A map too small for 32 a side
## or a field army (big is false) moves to Old District. The picker, the
## briefing, the start guard and the simulation all read this one answer, so the
## number on the screen is the number the battle builds.
static func battle_map_id(map_id: String, size: int) -> String:
	var id: String = map_id if has_map(map_id) else TEST_ID
	if CF.normalize_battle_size(size) >= CF.SIZE_GRAND and not bool(get_map(id).get("big", false)):
		return DISTRICT_ID
	return id

static func map_name(id: String) -> String:
	match id:
		DISTRICT_ID:
			return "OLD DISTRICT"
		VALLEY_ID:
			return "TWIN VALLEY"
		CITADEL_ID:
			return "CITADEL QUARTER"
		GRAND_ID:
			return "GRAND CITADEL"
	return "TEST MAP"

static func map_subtitle(id: String) -> String:
	match id:
		DISTRICT_ID:
			return "AL-NOOR CLINIC"
		VALLEY_ID:
			return "RIDGE ROAD"
		CITADEL_ID:
			return "OLD SOUQ"
		GRAND_ID:
			return "FOUR QUARTERS"
	return "MANSOUR STREET"

static func map_desc(id: String) -> String:
	match id:
		DISTRICT_ID:
			return "A dense town district with a main road, clinic, apartments and market lanes. Room for 32 units and vehicles."
		VALLEY_ID:
			return "Two long ridges with an off-centre saddle and a fast, open valley road. Hills block sight and slow vehicles. Room for 32 units and vehicles."
		CITADEL_ID:
			return "A walled old quarter at 4096 x 3072: mosque, school, souq, depot, houses, courtyards, trees and rubble."
		GRAND_ID:
			return "A full city at 4608 x 4096 (288 x 256 m at 16 px/m): four quarters, 64 enterable buildings, 8 objectives, roads, courtyards, markets, trees and 420 covers. A river splits the city on the middle line, with a road bridge, a footbridge, a ford and one collapsed bank."
	return "The original 1280 x 720 street block. Bakery, market, four buildings and 26 covers. Kept exactly as it is."

static func map_size_text(id: String) -> String:
	var m: Dictionary = get_map(id)
	return "%d x %d  ·  %d UNIT SPOTS" % [int(m["width"]), int(m["height"]), int(m["capacity"])]

static func mode_name(mode: String) -> String:
	match mode:
		"attack":
			return "ATTACK"
		"defense":
			return "DEFENSE"
	return "FIREFIGHT"

static func mode_desc(mode: String) -> String:
	match mode:
		"attack":
			return "You defend. The AI attacks with its Firefight assault behaviour. Hold the line until the timer ends."
		"defense":
			return "You attack. The AI defends from cover and sends reinforcements to sectors under heavy fire."
	return "Both sides fight for the map. The AI uses its current Firefight behaviour."

static func side_name(side: int) -> String:
	return "US ARMY" if side == CF.Team.US else "INSURGENT CELL"

static func _cover(kind: String, x: float, y: float, w: float, h: float, low: bool, tall: bool, blocks_move: bool = true, tank_crush: bool = true) -> Dictionary:
	return {"kind": kind, "rect": Rect2(x, y, w, h), "low": low, "tall": tall, "blocks_move": blocks_move, "tank_crush": tank_crush}

static func _spawn_grid(xs: Array, ys: Array) -> Array:
	var out: Array = []
	for y in ys:
		for x in xs:
			out.append(Vector2(float(x), float(y)))
	return out

## One 8-man spawn block around an anchor. The 8 points average to the anchor.
static func _spawn_block(center: Vector2) -> Array:
	var out: Array = []
	for dy in [-14.0, 14.0]:
		for dx in [-24.0, -8.0, 8.0, 24.0]:
			out.append(Vector2(center.x + dx, center.y + dy))
	return out

static func _spawn_blocks(anchors: Array) -> Array:
	var out: Array = []
	for a in anchors:
		for p in _spawn_block(a as Vector2):
			out.append(p)
	return out

static func _palms(points: Array) -> Array:
	var out: Array = []
	for i in range(points.size()):
		out.append({"pos": points[i], "scale": 0.9 + 0.15 * float(i % 3)})
	return out

static func get_map(id: String) -> Dictionary:
	var key: String = id if has_map(id) else TEST_ID
	if _cache.has(key):
		return _cache[key]
	var md: Dictionary = {}
	match key:
		DISTRICT_ID:
			md = _district()
		VALLEY_ID:
			md = _valley()
		CITADEL_ID:
			md = _citadel()
		GRAND_ID:
			md = _grand()
		_:
			md = _test()
	_cache[key] = md
	return md

static func _test() -> Dictionary:
	return {
		"id": TEST_ID, "name": "TEST MAP", "subtitle": "MANSOUR STREET",
		"desc": map_desc(TEST_ID), "width": 1280.0, "height": 720.0, "capacity": 16, "big": false,
		"road_rect": Rect2(0.0, 310.0, 1280.0, 128.0),
		"us_spawn": Vector2(206.0, 592.0), "ins_spawn": Vector2(838.0, 390.0),
		"us_supply": CFFirstContact.US_SUPPLY, "ins_supply": CFFirstContact.INS_SUPPLY,
		"us_supply_pool": CFFirstContact.US_SUPPLY_POOL, "ins_supply_pool": CFFirstContact.INS_SUPPLY_POOL,
		"objectives": [
			{"name": "BAKERY", "pos": Vector2(588.0, 197.0), "radius": 150.0},
			{"name": "MARKET", "pos": Vector2(560.0, 570.0), "radius": 130.0}
		],
		"us_spawn_points": _spawn_grid([110, 170, 230, 290], [180, 470, 610, 680]),
		"ins_spawn_points": _spawn_grid([960, 1020, 1080, 1140], [140, 330, 470, 640]),
		"us_vehicle_spawns": [
			{"kind": "mbt", "pos": Vector2(152.0, 372.0), "facing": 0.0, "name": "Warhorse"},
			{"kind": "mrap", "pos": Vector2(240.0, 398.0), "facing": -0.08, "name": "Cougar"},
			{"kind": "apc", "pos": Vector2(212.0, 474.0), "facing": -0.15, "name": "Mule"}
		],
		"ins_vehicle_spawns": [
			{"kind": "technical_mg", "pos": Vector2(1092.0, 392.0), "facing": PI, "name": ""},
			{"kind": "technical_rocket", "pos": Vector2(1148.0, 470.0), "facing": PI, "name": ""},
			{"kind": "armored_car", "pos": Vector2(1070.0, 646.0), "facing": -2.95, "name": ""}
		],
		"us_mortar_pos": [Vector2(48.0, 512.0), Vector2(68.0, 524.0), Vector2(48.0, 534.0)],
		"ins_mortar_pos": [Vector2(1212.0, 506.0), Vector2(1192.0, 518.0), Vector2(1212.0, 528.0)],
		"hornet_pos": Vector2(872.0, 292.0), "fo_pos": Vector2(244.0, 634.0),
		"palms": CFFirstContact.palms(),
		"ground_patches": []
	}

static func _low_wall(x: float, y: float, w: float, h: float) -> Dictionary:
	return CFMapKit.prop("low_wall", x, y, w, h, true, false, true, false)

## Step 2 Old District redesign. Four tight urban blocks around the main road,
## a north-south market lane with a three-stall choke, a clinic forecourt in the
## middle, and a south bypass through the lower blocks. Every building uses one
## of four named floor plans. Guard posts mark the sectors the defenders hold.
static func _district() -> Dictionary:
	var props: Array = [
		# Market lane stalls: staggered choke, each leaves a 64-68 px passage.
		CFMapKit.prop("stall", 1048, 620, 64, 40, false, true, true, false),
		CFMapKit.prop("stall", 1048, 670, 64, 80, false, true, true, false),
		CFMapKit.prop("stall", 1112, 760, 68, 80, false, true, true, false),
		# Clinic walled forecourt (south gate at x900..960).
		_low_wall(820, 280, 200, 18),
		_low_wall(820, 298, 18, 154),
		_low_wall(1002, 298, 18, 154),
		_low_wall(820, 452, 80, 18),
		_low_wall(960, 452, 60, 18),
		# South-west corner shop walled yard (south gate at x386..436).
		_low_wall(350, 630, 110, 18),
		_low_wall(442, 648, 18, 154),
		_low_wall(350, 802, 36, 18),
		_low_wall(436, 802, 24, 18),
		# West blocks outer walls along the west edge.
		_low_wall(202, 80, 18, 160),
		_low_wall(202, 290, 18, 160),
		_low_wall(202, 630, 18, 190),
		_low_wall(202, 950, 18, 100),
		# West blocks lane-side walls.
		_low_wall(1030, 80, 18, 160),
		_low_wall(1030, 290, 18, 160),
		_low_wall(1030, 630, 18, 190),
		_low_wall(980, 950, 18, 100),
		# East blocks outer walls (clear of spawn points).
		_low_wall(1664, 290, 18, 150),
		_low_wall(1650, 630, 18, 114),
		_low_wall(1640, 950, 18, 100),
		# North outer wall with gates at x600..680, market lane x1040..1180, x1500..1580.
		_low_wall(0, 0, 600, 18),
		_low_wall(680, 0, 360, 18),
		_low_wall(1180, 0, 320, 18),
		_low_wall(1580, 0, 340, 18),
		# South outer wall corners.
		_low_wall(0, 1062, 480, 18),
		_low_wall(1640, 1062, 280, 18),
		# Middle alley wall faces on the south rows, with a 50 px gap at each door.
		_low_wall(220, 272, 50, 18),
		_low_wall(320, 272, 50, 18),
		_low_wall(370, 272, 50, 18),
		_low_wall(470, 272, 50, 18),
		_low_wall(564, 272, 40, 18),
		_low_wall(654, 272, 40, 18),
		_low_wall(694, 272, 28, 18),
		_low_wall(772, 272, 28, 18),
		_low_wall(1190, 272, 45, 18),
		_low_wall(1285, 272, 45, 18),
		_low_wall(1330, 272, 35, 18),
		_low_wall(1415, 272, 35, 18),
		_low_wall(1494, 272, 60, 18),
		_low_wall(1604, 272, 60, 18),
		# Street cover, kept to road edges and open shoulders.
		CFMapKit.prop("barrier", 340, 462, 90, 20, true, false),
		CFMapKit.prop("sandbags", 540, 462, 90, 20, true, false),
		CFMapKit.prop("car", 600, 470, 86, 40, false, true, true, false),
		CFMapKit.prop("barrier", 700, 606, 90, 20, true, false),
		CFMapKit.prop("crates", 900, 610, 44, 16, false, true, true, false),
		CFMapKit.prop("sandbags", 960, 606, 80, 20, true, false),
		CFMapKit.prop("car", 1180, 470, 86, 40, false, true, true, false),
		CFMapKit.prop("sandbags", 1260, 462, 90, 20, true, false),
		CFMapKit.prop("barrier", 1280, 606, 90, 20, true, false),
		CFMapKit.prop("barrier", 1400, 462, 90, 20, true, false),
		CFMapKit.prop("car", 1500, 470, 86, 40, false, true, true, false),
		CFMapKit.prop("barrier", 1710, 462, 90, 20, true, false),
		# South bypass shoulder cover.
		CFMapKit.prop("barrier", 900, 836, 90, 20, true, false),
		CFMapKit.prop("barrier", 1120, 936, 90, 20, true, false),
		CFMapKit.prop("barrier", 1420, 838, 90, 20, true, false)
	]
	return {
		"id": DISTRICT_ID, "name": "OLD DISTRICT", "subtitle": "AL-NOOR CLINIC",
		"desc": map_desc(DISTRICT_ID), "width": 1920.0, "height": 1080.0, "capacity": 32, "big": true,
		"road_rect": Rect2(0.0, 480.0, 1920.0, 120.0),
		"extra_roads": [
			Rect2(1040.0, 600.0, 140.0, 260.0),
			Rect2(200.0, 860.0, 1520.0, 72.0)
		],
		"us_spawn": Vector2(180.0, 500.0), "ins_spawn": Vector2(1740.0, 540.0),
		"us_supply": Vector2(120.0, 980.0), "ins_supply": Vector2(1800.0, 980.0),
		"us_supply_pool": 600, "ins_supply_pool": 480,
		"buildings": [
			# North-west block: six attached row houses on the north row, four on the south row.
			{"rect": Rect2(220, 80, 140, 160), "house_id": "house_01", "plan": "street_row_house", "name": "ROW HOUSE A1", "short": "ROW A1"},
			{"rect": Rect2(360, 80, 140, 160), "house_id": "house_02", "plan": "street_row_house", "name": "ROW HOUSE A2", "short": "ROW A2"},
			{"rect": Rect2(500, 80, 130, 160), "house_id": "house_03", "plan": "street_row_house", "name": "ROW HOUSE A3", "short": "ROW A3"},
			{"rect": Rect2(674, 80, 136, 160), "house_id": "house_01", "plan": "street_row_house", "name": "ROW HOUSE A4", "short": "ROW A4"},
			{"rect": Rect2(810, 80, 120, 160), "house_id": "house_02", "plan": "street_row_house", "name": "ROW HOUSE A5", "short": "ROW A5"},
			{"rect": Rect2(930, 80, 100, 160), "house_id": "apartment_block", "plan": "two_storey_block", "name": "NORTH BLOCK", "short": "N BLOCK"},
			{"rect": Rect2(220, 290, 150, 160), "house_id": "house_03", "plan": "street_row_house", "name": "ROW HOUSE B1", "short": "ROW B1"},
			{"rect": Rect2(370, 290, 150, 160), "house_id": "house_01", "plan": "street_row_house", "name": "ROW HOUSE B2", "short": "ROW B2"},
			{"rect": Rect2(564, 290, 130, 160), "house_id": "apartment_block", "plan": "two_storey_block", "name": "WEST BLOCK", "short": "W BLOCK"},
			{"rect": Rect2(694, 290, 106, 160), "house_id": "house_02", "plan": "street_row_house", "name": "ROW HOUSE B4", "short": "ROW B4"},
			{"rect": Rect2(860, 320, 120, 120), "house_id": "clinic", "plan": "two_storey_block", "name": "AL-NOOR CLINIC", "short": "CLINIC"},
			# North-east block: three buildings on the north row, three on the south row.
			{"rect": Rect2(1190, 80, 130, 160), "house_id": "house_02", "plan": "street_row_house", "name": "ROW HOUSE C1", "short": "ROW C1"},
			{"rect": Rect2(1320, 80, 130, 160), "house_id": "house_03", "plan": "street_row_house", "name": "ROW HOUSE C2", "short": "ROW C2"},
			{"rect": Rect2(1494, 80, 176, 160), "house_id": "apartment_block", "plan": "two_storey_block", "name": "EAST ROW BLOCK", "short": "E BLOCK"},
			{"rect": Rect2(1190, 290, 140, 160), "house_id": "house_01", "plan": "street_row_house", "name": "ROW HOUSE D1", "short": "ROW D1"},
			{"rect": Rect2(1330, 290, 120, 160), "house_id": "house_02", "plan": "courtyard_house", "name": "COURTYARD EAST", "short": "COURT EAST"},
			{"rect": Rect2(1494, 290, 170, 150), "house_id": "clinic", "plan": "two_storey_block", "name": "EAST CLINIC", "short": "CLINIC"},
			# South-west block: corner shop, row houses, courtyard house, and a yard block.
			{"rect": Rect2(220, 630, 130, 190), "house_id": "corner_shop", "plan": "corner_shop_yard", "name": "SOUTH CORNER SHOP", "short": "SHOP"},
			{"rect": Rect2(460, 630, 140, 190), "house_id": "house_01", "plan": "street_row_house", "name": "ROW HOUSE E1", "short": "ROW E1"},
			{"rect": Rect2(644, 630, 116, 190), "house_id": "house_02", "plan": "street_row_house", "name": "ROW HOUSE E2", "short": "ROW E2"},
			{"rect": Rect2(760, 630, 120, 190), "house_id": "house_03", "plan": "courtyard_house", "name": "COURTYARD SOUTH", "short": "COURT SOUTH"},
			{"rect": Rect2(924, 630, 106, 190), "house_id": "house_01", "plan": "street_row_house", "name": "ROW HOUSE E3", "short": "ROW E3"},
			{"rect": Rect2(500, 950, 170, 100), "house_id": "house_02", "plan": "street_row_house", "name": "SOUTH ROW W1", "short": "ROW W1"},
			{"rect": Rect2(670, 950, 160, 100), "house_id": "house_03", "plan": "street_row_house", "name": "SOUTH ROW W2", "short": "ROW W2"},
			{"rect": Rect2(830, 950, 150, 100), "house_id": "apartment_block", "plan": "two_storey_block", "name": "SOUTH YARD BLOCK", "short": "YARD BLOCK"},
			# South-east block: three buildings above the bypass, three below it.
			{"rect": Rect2(1190, 630, 140, 190), "house_id": "house_01", "plan": "street_row_house", "name": "ROW HOUSE F1", "short": "ROW F1"},
			{"rect": Rect2(1374, 630, 136, 190), "house_id": "apartment_block", "plan": "two_storey_block", "name": "SOUTH EAST BLOCK", "short": "SE BLOCK"},
			{"rect": Rect2(1510, 630, 140, 190), "house_id": "house_02", "plan": "street_row_house", "name": "ROW HOUSE F2", "short": "ROW F2"},
			{"rect": Rect2(1220, 950, 170, 100), "house_id": "house_03", "plan": "street_row_house", "name": "SOUTH ROW E1", "short": "ROW E1"},
			{"rect": Rect2(1390, 950, 160, 100), "house_id": "house_02", "plan": "street_row_house", "name": "SOUTH ROW E2", "short": "ROW E2"},
			{"rect": Rect2(1550, 950, 90, 100), "house_id": "house_01", "plan": "street_row_house", "name": "SOUTH ROW E3", "short": "ROW E3"}
		],
		"props": props,
		"covers": CFMapKit.covers_from_props(props),
		"objectives": [
			{"name": "CLINIC", "pos": Vector2(900.0, 380.0), "radius": 150.0},
			{"name": "MARKET LANE", "pos": Vector2(1110.0, 690.0), "radius": 150.0},
			{"name": "SOUTH BYPASS", "pos": Vector2(760.0, 896.0), "radius": 170.0}
		],
		"guard_posts": [
			{"id": 0, "name": "FORECOURT NORTH", "objective": 0, "pos": Vector2(830, 330), "radius": 120.0},
			{"id": 1, "name": "FORECOURT SOUTH", "objective": 0, "pos": Vector2(912, 476), "radius": 120.0},
			{"id": 2, "name": "LANE NORTH", "objective": 1, "pos": Vector2(1124, 632), "radius": 110.0},
			{"id": 3, "name": "LANE STALLS", "objective": 1, "pos": Vector2(1174, 755), "radius": 110.0},
			{"id": 4, "name": "LANE SOUTH", "objective": 1, "pos": Vector2(1136, 884), "radius": 120.0},
			{"id": 5, "name": "BYPASS WEST", "objective": 2, "pos": Vector2(700, 896), "radius": 150.0},
			{"id": 6, "name": "BYPASS CENTRE", "objective": 2, "pos": Vector2(840, 896), "radius": 150.0},
			{"id": 7, "name": "BYPASS EAST", "objective": 2, "pos": Vector2(980, 896), "radius": 150.0}
		],
		"us_spawn_anchors": [Vector2(110.0, 120.0), Vector2(110.0, 300.0), Vector2(100.0, 500.0), Vector2(110.0, 820.0)],
		"ins_spawn_anchors": [Vector2(1700.0, 105.0), Vector2(1630.0, 480.0), Vector2(1690.0, 780.0), Vector2(1860.0, 820.0)],
		"us_spawn_points": _spawn_blocks([Vector2(110.0, 120.0), Vector2(110.0, 300.0), Vector2(100.0, 500.0), Vector2(110.0, 820.0)]),
		"ins_spawn_points": _spawn_blocks([Vector2(1700.0, 105.0), Vector2(1630.0, 480.0), Vector2(1690.0, 780.0), Vector2(1860.0, 820.0)]),
		"us_vehicle_spawns": [
			{"kind": "mbt", "pos": Vector2(160.0, 540.0), "facing": 0.0, "name": "Warhorse"},
			{"kind": "mrap", "pos": Vector2(140.0, 620.0), "facing": -0.05, "name": "Cougar"},
			{"kind": "armored_car", "pos": Vector2(120.0, 700.0), "facing": -0.1, "name": "Puma"},
			{"kind": "mrap", "pos": Vector2(300.0, 896.0), "facing": 0.0, "name": "Nomad"}
		],
		"ins_vehicle_spawns": [
			{"kind": "mrap", "pos": Vector2(1760.0, 540.0), "facing": PI, "name": ""},
			{"kind": "mrap", "pos": Vector2(1800.0, 620.0), "facing": PI, "name": ""},
			{"kind": "armored_car", "pos": Vector2(1820.0, 700.0), "facing": -2.95, "name": ""}
		],
		"ins_extra_vehicle": {"kind": "technical_rocket", "pos": Vector2(1750.0, 1010.0), "facing": PI, "name": ""},
		"us_mortar_pos": [Vector2(70.0, 920.0), Vector2(92.0, 932.0), Vector2(70.0, 944.0)],
		"ins_mortar_pos": [Vector2(1850.0, 920.0), Vector2(1828.0, 932.0), Vector2(1850.0, 944.0)],
		"hornet_pos": Vector2(1740.0, 400.0), "fo_pos": Vector2(180.0, 760.0),
		"palms": _palms([Vector2(60, 80), Vector2(1058, 50), Vector2(1166, 50), Vector2(1880, 120), Vector2(50, 1040), Vector2(1885, 1040), Vector2(1100, 1010), Vector2(1170, 625)]),
		"ground_patches": [
			{"kind": "concrete", "rect": Rect2(800, 260, 240, 230)},
			{"kind": "concrete", "rect": Rect2(1470, 270, 220, 190)},
			{"kind": "concrete", "rect": Rect2(1035, 600, 150, 330)},
			{"kind": "dirt", "rect": Rect2(220, 840, 1360, 110)},
			{"kind": "sand", "rect": Rect2(340, 620, 130, 210)}
		]
	}

## Phase 6 new big map: Citadel Quarter at 4096 x 3072. A dense walled old
## quarter with four clear sectors, two main crossing roads, a mosque courtyard,
## school yard, old souq, depot yard, houses, fences, trees, containers and rubble.
static func _citadel() -> Dictionary:
	var covers: Array = [
		# Step 3 Citadel compound: thick outer wall (36 px) with two 30 px breach gaps,
		# inner wall ring (26 px), gatehouse towers and walled covered yard.
		_cover("low_wall", 1620, 1600, 322, 36, true, false, true, false),
		_cover("low_wall", 2158, 1600, 322, 36, true, false, true, false),
		_cover("low_wall", 1620, 2444, 860, 36, true, false, true, false),
		_cover("low_wall", 1620, 1636, 36, 364, true, false, true, false),
		_cover("low_wall", 1620, 2030, 36, 414, true, false, true, false),
		_cover("low_wall", 2444, 1636, 36, 364, true, false, true, false),
		_cover("low_wall", 2444, 2030, 36, 414, true, false, true, false),
		_cover("low_wall", 1850, 1830, 150, 26, true, false, true, false),
		_cover("low_wall", 2100, 1830, 150, 26, true, false, true, false),
		_cover("low_wall", 1850, 2224, 400, 26, true, false, true, false),
		_cover("low_wall", 1850, 1856, 26, 144, true, false, true, false),
		_cover("low_wall", 1850, 2030, 26, 194, true, false, true, false),
		_cover("low_wall", 2224, 1856, 26, 144, true, false, true, false),
		_cover("low_wall", 2224, 2030, 26, 194, true, false, true, false),
		_cover("low_wall", 1942, 1600, 58, 60, true, false, true, false),
		_cover("low_wall", 2100, 1600, 58, 60, true, false, true, false),
		_cover("low_wall", 1920, 1660, 18, 72, true, false, true, false),
		_cover("low_wall", 2162, 1660, 18, 72, true, false, true, false),
		_cover("low_wall", 1920, 1732, 80, 18, true, false, true, false),
		_cover("low_wall", 2100, 1732, 80, 18, true, false, true, false),
		# Compound approach cover: west, east and gate front staging cover outside the wall.
		_cover("sandbags", 1520, 1860, 90, 24, true, false),
		_cover("crates", 1540, 2140, 48, 44, false, true, true, false),
		_cover("barrier", 1470, 2260, 90, 20, true, false),
		_cover("drums", 1380, 2060, 58, 34, true, false),
		_cover("sandbags", 2500, 1870, 90, 24, true, false),
		_cover("barrier", 2520, 2280, 90, 20, true, false),
		# North-west: mosque courtyard walls and garden.
		_cover("low_wall", 540, 820, 180, 20, true, false, true, false),
		_cover("low_wall", 940, 820, 180, 20, true, false, true, false),
		_cover("low_wall", 520, 560, 20, 240, true, false, true, false),
		_cover("low_wall", 1040, 540, 20, 260, true, false, true, false),
		_cover("fence", 560, 180, 220, 18, true, false, true, false),
		_cover("tree", 1140, 220, 72, 72, false, true, true, false),
		_cover("tree", 1140, 390, 72, 72, false, true, true, false),
		_cover("tree", 1600, 420, 72, 72, false, true, true, false),
		_cover("tree", 1500, 560, 72, 72, false, true, true, false),
		_cover("tree", 1780, 600, 72, 72, false, true, true, false),
		_cover("planter", 660, 600, 90, 26, true, false),
		_cover("sandbags", 720, 710, 100, 24, true, false),
		_cover("planter", 980, 620, 54, 28, true, false),
		_cover("crates", 1060, 760, 46, 44, false, true, true, false),
		_cover("crates", 200, 350, 46, 42, false, true, true, false),
		_cover("barrier", 530, 250, 90, 20, true, false),
		_cover("planter", 540, 360, 54, 28, true, false),
		_cover("drums", 600, 420, 58, 34, true, false),
		_cover("dumpster", 1160, 200, 64, 40, false, true, true, false),
		_cover("car", 1150, 400, 86, 40, false, true, true, false),
		_cover("barrier", 1400, 430, 90, 20, true, false),
		_cover("sandbags", 1500, 300, 100, 24, true, false),
		_cover("dumpster", 200, 980, 64, 40, false, true, true, false),
		_cover("crates", 500, 1080, 48, 44, false, true, true, false),
		_cover("low_wall", 600, 1020, 160, 18, true, false, true, false),
		_cover("sandbags", 600, 1250, 100, 24, true, false),
		_cover("drums", 900, 1010, 58, 34, true, false),
		_cover("barrier", 1050, 1170, 90, 20, true, false),
		_cover("car", 1180, 1220, 86, 40, false, true, true, false),
		_cover("rubble", 1000, 1280, 120, 55, true, false, true, true),
		_cover("crates", 1520, 950, 46, 42, false, true, true, false),
		_cover("stall", 1540, 1020, 120, 68, false, true, true, false),
		_cover("planter", 1700, 1180, 54, 28, true, false),
		_cover("drums", 130, 1120, 58, 34, true, false),
		# North-east: school yard fences, police post, east houses.
		_cover("fence", 2220, 930, 260, 20, true, false, true, false),
		_cover("fence", 2680, 930, 220, 20, true, false, true, false),
		_cover("fence", 2220, 560, 20, 150, true, false, true, false),
		_cover("fence", 2220, 800, 20, 130, true, false, true, false),
		_cover("fence", 2840, 580, 20, 350, true, false, true, false),
		_cover("sandbags", 2340, 760, 100, 24, true, false),
		_cover("barrier", 2560, 840, 90, 20, true, false),
		_cover("crates", 2760, 620, 46, 44, false, true, true, false),
		_cover("planter", 2620, 720, 54, 28, true, false),
		_cover("drums", 2380, 610, 58, 34, true, false),
		_cover("rubble", 2700, 850, 110, 50, true, false, true, true),
		_cover("tree", 2880, 860, 72, 72, false, true, true, false),
		_cover("low_wall", 2780, 280, 160, 18, true, false, true, false),
		_cover("dumpster", 2700, 190, 64, 40, false, true, true, false),
		_cover("car", 2860, 480, 86, 40, false, true, true, false),
		_cover("barrier", 3100, 450, 90, 20, true, false),
		_cover("crates", 3000, 900, 46, 44, false, true, true, false),
		_cover("car", 3720, 600, 86, 40, false, true, true, false),
		_cover("drums", 3800, 780, 58, 34, true, false),
		_cover("dumpster", 3830, 1020, 64, 40, false, true, true, false),
		_cover("sandbags", 3440, 1240, 100, 24, true, false),
		_cover("planter", 3120, 860, 54, 28, true, false),
		_cover("barrier", 3000, 1280, 90, 20, true, false),
		_cover("dumpster", 3440, 850, 64, 40, false, true, true, false),
		_cover("crates", 2860, 1000, 48, 44, false, true, true, false),
		_cover("drums", 2900, 1220, 58, 34, true, false),
		_cover("car", 2700, 1160, 86, 40, false, true, true, false),
		_cover("barrier", 2470, 1260, 90, 20, true, false),
		_cover("sandbags", 2200, 1200, 100, 24, true, false),
		_cover("planter", 2820, 1320, 54, 28, true, false),
		_cover("rubble", 3000, 1310, 110, 55, true, false, true, true),
		_cover("tree", 2160, 160, 72, 72, false, true, true, false),
		_cover("tree", 2360, 160, 72, 72, false, true, true, false),
		_cover("tree", 2920, 180, 72, 72, false, true, true, false),
		_cover("tree", 3950, 240, 72, 72, false, true, true, false),
		_cover("tree", 3950, 920, 72, 72, false, true, true, false),
		_cover("tree", 3600, 1200, 72, 72, false, true, true, false),
		# South-west: old souq stalls, shops, clinic row and west garden.
		_cover("stall", 700, 2020, 120, 68, false, true, true, false),
		_cover("stall", 1040, 2020, 120, 68, false, true, true, false),
		_cover("stall", 700, 2210, 120, 68, false, true, true, false),
		_cover("stall", 1060, 2210, 120, 68, false, true, true, false),
		_cover("crates", 640, 2110, 48, 44, false, true, true, false),
		_cover("crates", 560, 2200, 48, 44, false, true, true, false),
		_cover("sandbags", 660, 1880, 100, 24, true, false),
		_cover("barrier", 1170, 1860, 90, 20, true, false),
		_cover("drums", 1180, 2010, 58, 34, true, false),
		_cover("dumpster", 210, 1940, 64, 40, false, true, true, false),
		_cover("low_wall", 640, 2300, 140, 18, true, false, true, false),
		_cover("car", 1200, 2280, 86, 40, false, true, true, false),
		_cover("rubble", 660, 1960, 110, 55, true, false, true, true),
		_cover("tree", 700, 2540, 72, 72, false, true, true, false),
		_cover("tree", 1180, 2540, 72, 72, false, true, true, false),
		_cover("tree", 1640, 2600, 72, 72, false, true, true, false),
		_cover("tree", 140, 2320, 72, 72, false, true, true, false),
		_cover("tree", 210, 2460, 72, 72, false, true, true, false),
		_cover("tree", 180, 1600, 72, 72, false, true, true, false),
		_cover("fence", 580, 2580, 18, 150, true, false, true, false),
		_cover("fence", 1140, 2590, 18, 140, true, false, true, false),
		_cover("planter", 1420, 2500, 54, 28, true, false),
		_cover("sandbags", 1240, 2520, 100, 24, true, false),
		_cover("barrier", 1680, 2560, 90, 20, true, false),
		_cover("dumpster", 1180, 2720, 64, 40, false, true, true, false),
		_cover("crates", 700, 2740, 48, 44, false, true, true, false),
		_cover("drums", 1260, 2760, 58, 34, true, false),
		_cover("dumpster", 640, 1700, 64, 40, false, true, true, false),
		_cover("car", 760, 1680, 86, 40, false, true, true, false),
		_cover("barrier", 960, 1700, 90, 20, true, false),
		_cover("sandbags", 1180, 1730, 100, 24, true, false),
		_cover("drums", 500, 1720, 58, 34, true, false),
		_cover("crates", 1350, 1680, 48, 44, false, true, true, false),
		_cover("planter", 1500, 1700, 54, 28, true, false),
		_cover("low_wall", 1220, 2080, 18, 120, true, false, true, false),
		_cover("sandbags", 100, 2120, 100, 24, true, false),
		_cover("barrier", 80, 1860, 20, 90, true, false, true, false),
		# South-east: depot warehouse, containers, yards and south houses.
		_cover("container", 2620, 2140, 180, 56, false, true, true, false),
		_cover("container", 3110, 1900, 56, 180, false, true, true, false),
		_cover("container", 2660, 2260, 180, 56, false, true, true, false),
		_cover("crates", 3020, 2100, 48, 44, false, true, true, false),
		_cover("crates", 2510, 2150, 48, 44, false, true, true, false),
		_cover("crates", 2860, 2240, 48, 44, false, true, true, false),
		_cover("barrier", 3300, 1900, 90, 20, true, false),
		_cover("sandbags", 2860, 1720, 100, 24, true, false),
		_cover("drums", 3220, 1960, 58, 34, true, false),
		_cover("dumpster", 3000, 2220, 64, 40, false, true, true, false),
		_cover("planter", 2520, 1620, 54, 28, true, false),
		_cover("rubble", 3000, 1680, 110, 55, true, false, true, true),
		_cover("car", 3200, 1760, 86, 40, false, true, true, false),
		_cover("dumpster", 3430, 1800, 64, 40, false, true, true, false),
		_cover("barrier", 3860, 1860, 90, 20, true, false),
		_cover("sandbags", 3420, 2080, 100, 24, true, false),
		_cover("crates", 3700, 2080, 48, 44, false, true, true, false),
		_cover("low_wall", 3440, 2140, 140, 20, true, false, true, false),
		_cover("low_wall", 3660, 2140, 140, 20, true, false, true, false),
		_cover("tree", 2100, 2540, 72, 72, false, true, true, false),
		_cover("tree", 2700, 2500, 72, 72, false, true, true, false),
		_cover("tree", 3400, 2470, 72, 72, false, true, true, false),
		_cover("tree", 3860, 2600, 72, 72, false, true, true, false),
		_cover("fence", 2500, 2560, 18, 140, true, false, true, false),
		_cover("fence", 3098, 2620, 18, 120, true, false, true, false),
		_cover("fence", 3388, 2560, 18, 140, true, false, true, false),
		_cover("dumpster", 2500, 2760, 64, 40, false, true, true, false),
		_cover("car", 2640, 2660, 86, 40, false, true, true, false),
		_cover("barrier", 2540, 2840, 90, 20, true, false),
		_cover("sandbags", 2920, 2820, 100, 24, true, false),
		_cover("crates", 3340, 2810, 48, 44, false, true, true, false),
		_cover("drums", 3760, 2820, 58, 34, true, false),
		_cover("planter", 3220, 2860, 54, 28, true, false),
		_cover("rubble", 3420, 2460, 110, 55, true, false, true, true),
		# Road shoulders and the crossroads approach.
		_cover("barrier", 1500, 1380, 90, 20, true, false),
		_cover("sandbags", 1680, 1380, 100, 24, true, false),
		_cover("barrier", 2300, 1380, 90, 20, true, false),
		_cover("sandbags", 2620, 1380, 100, 24, true, false),
		_cover("barrier", 3020, 1380, 90, 20, true, false),
		_cover("sandbags", 1400, 1600, 100, 24, true, false),
		_cover("barrier", 1820, 1580, 90, 20, true, false),
		_cover("barrier", 2190, 1580, 90, 20, true, false),
		_cover("sandbags", 2900, 1600, 100, 24, true, false),
		_cover("crates", 1200, 1600, 48, 44, false, true, true, false),
		_cover("low_wall", 1880, 900, 20, 100, true, false, true, false),
		_cover("low_wall", 2100, 1180, 20, 100, true, false, true, false)
	]
	var buildings_data: Array = [
		# North-west: mosque square, west houses, date press, bakery, clockmaker.
		{"rect": Rect2(560, 230, 440, 300), "house_id": "mosque", "name": "GRAND MOSQUE", "short": "MOSQUE"},
		{"rect": Rect2(250, 140, 260, 170), "house_id": "house_02", "name": "WEST HOUSE", "short": "WEST HOUSE"},
		{"rect": Rect2(1240, 170, 320, 210), "house_id": "apartment_block", "name": "NORTH APARTMENTS", "short": "APARTMENTS"},
		{"rect": Rect2(220, 1030, 270, 190), "house_id": "house_03", "name": "DATE PRESS", "short": "PRESS"},
		{"rect": Rect2(1220, 960, 260, 170), "house_id": "corner_shop", "name": "NORTH BAKERY", "short": "BAKERY"},
		{"rect": Rect2(1560, 110, 240, 160), "house_id": "house_02", "name": "CLOCKMAKER", "short": "CLOCKMAKER"},
		# North-east: school, teacher house, police post, east row.
		{"rect": Rect2(2260, 250, 460, 300), "house_id": "school", "name": "CITADEL SCHOOL", "short": "SCHOOL"},
		{"rect": Rect2(3050, 220, 300, 200), "house_id": "house_01", "name": "TEACHER'S HOUSE", "short": "HOUSE"},
		{"rect": Rect2(3420, 250, 340, 230), "house_id": "police_post", "name": "POLICE POST", "short": "POLICE"},
		{"rect": Rect2(3480, 900, 320, 210), "house_id": "apartment_block", "name": "EAST APARTMENTS", "short": "APARTMENTS"},
		{"rect": Rect2(2530, 980, 260, 170), "house_id": "corner_shop", "name": "LANTERN SHOP", "short": "SHOP"},
		{"rect": Rect2(2960, 1020, 250, 170), "house_id": "house_02", "name": "EAST HOUSE", "short": "HOUSE"},
		{"rect": Rect2(3240, 540, 240, 150), "house_id": "house_03", "name": "CARPENTER", "short": "CARPENTER"},
		# South-west: old souq, shops, clinic and south houses.
		{"rect": Rect2(300, 1800, 320, 220), "house_id": "apartment_block", "name": "SOUTH BLOCK", "short": "BLOCK"},
		{"rect": Rect2(880, 1780, 280, 180), "house_id": "corner_shop", "name": "SPICE SHOP", "short": "SPICE"},
		{"rect": Rect2(1240, 1820, 280, 190), "house_id": "house_01", "name": "OLD HOUSE", "short": "HOUSE"},
		{"rect": Rect2(260, 2560, 280, 190), "house_id": "house_03", "name": "POTTER'S HOUSE", "short": "POTTER"},
		{"rect": Rect2(820, 2540, 300, 200), "house_id": "clinic", "name": "SOUTH CLINIC", "short": "CLINIC"},
		{"rect": Rect2(1360, 2560, 260, 180), "house_id": "house_02", "name": "GARDEN HOUSE", "short": "GARDEN"},
		# South-east: depot warehouse, depot row, gate shop and east clinic.
		{"rect": Rect2(2600, 1760, 480, 310), "house_id": "warehouse", "name": "DEPOT WAREHOUSE", "short": "WAREHOUSE"},
		{"rect": Rect2(3500, 1800, 320, 220), "house_id": "apartment_block", "name": "DEPOT APARTMENTS", "short": "APARTMENTS"},
		{"rect": Rect2(2180, 2520, 290, 190), "house_id": "house_01", "name": "SOUTH HOUSE", "short": "HOUSE"},
		{"rect": Rect2(2820, 2580, 270, 180), "house_id": "corner_shop", "name": "GATE SHOP", "short": "SHOP"},
		{"rect": Rect2(3480, 2540, 300, 200), "house_id": "clinic", "name": "EAST CLINIC", "short": "CLINIC"},
		{"rect": Rect2(3120, 2540, 260, 180), "house_id": "house_03", "name": "DEPOT HOUSE", "short": "DEPOT HOUSE"},
		# Citadel compound: outer-ring buildings against the perimeter wall opening onto the yard,
		# plus the two-storey flat-roof command block against the inner ring.
		{"rect": Rect2(1680, 1636, 220, 100), "house_id": "house_01", "plan": "street_row_house", "name": "COMPOUND NORTH-WEST ROW", "short": "NW ROW"},
		{"rect": Rect2(2200, 1636, 220, 100), "house_id": "apartment_block", "plan": "two_storey_block", "name": "COMPOUND NORTH-EAST BLOCK", "short": "NE BLOCK"},
		{"rect": Rect2(1680, 2344, 160, 100), "house_id": "corner_shop", "plan": "corner_shop_yard", "name": "COMPOUND CORNER SHOP", "short": "COMPOUND SHOP"},
		{"rect": Rect2(1890, 2344, 250, 100), "house_id": "house_02", "plan": "courtyard_house", "name": "COMPOUND COURTYARD HOUSE", "short": "COURT HOUSE"},
		{"rect": Rect2(2180, 2344, 220, 100), "house_id": "house_03", "plan": "street_row_house", "name": "COMPOUND SOUTH-EAST ROW", "short": "SE ROW"},
		{"rect": Rect2(1900, 2044, 300, 180), "house_id": "apartment_block", "plan": "command_block", "name": "CITADEL COMMAND BLOCK", "short": "COMMAND"}
	]
	return {
		"id": CITADEL_ID, "name": "CITADEL QUARTER", "subtitle": "OLD SOUQ",
		"desc": map_desc(CITADEL_ID), "width": 4096.0, "height": 3072.0, "capacity": 32, "big": true,
		"road_rect": Rect2(0.0, 1420.0, 4096.0, 160.0),
		"extra_roads": [
			Rect2(0.0, 720.0, 1580.0, 100.0), Rect2(2500.0, 720.0, 1596.0, 100.0),
			Rect2(0.0, 2350.0, 1580.0, 100.0), Rect2(2500.0, 2350.0, 1596.0, 100.0),
			Rect2(2000.0, 1580.0, 100.0, 170.0),
			Rect2(1770.0, 1750.0, 560.0, 60.0), Rect2(1770.0, 2270.0, 560.0, 60.0),
			Rect2(1770.0, 1810.0, 60.0, 460.0), Rect2(2270.0, 1810.0, 60.0, 460.0)
		],
		"us_spawn": Vector2(200.0, 1500.0), "ins_spawn": Vector2(3900.0, 1500.0),
		"us_supply": Vector2(160.0, 2880.0), "ins_supply": Vector2(3930.0, 2880.0),
		"us_supply_pool": 760, "ins_supply_pool": 640,
		"buildings": buildings_data,
		"covers": covers,
		"objectives": [
			{"name": "MOSQUE", "pos": Vector2(790.0, 620.0), "radius": 220.0},
			{"name": "SCHOOL", "pos": Vector2(2490.0, 620.0), "radius": 230.0},
			{"name": "CITADEL COMPOUND", "pos": Vector2(2050.0, 1950.0), "radius": 230.0},
			{"name": "DEPOT", "pos": Vector2(2740.0, 2220.0), "radius": 230.0}
		],
		"guard_posts": [
			{"id": 0, "name": "GATEHOUSE", "objective": 2, "pos": Vector2(2050, 1645), "radius": 140.0},
			{"id": 1, "name": "COMMAND STAIR WEST", "objective": 2, "pos": Vector2(1944, 2091), "radius": 140.0},
			{"id": 2, "name": "COMMAND STAIR EAST", "objective": 2, "pos": Vector2(2156, 2091), "radius": 140.0},
			{"id": 3, "name": "WALL WEST NORTH", "objective": 2, "pos": Vector2(1638, 1850), "radius": 140.0},
			{"id": 4, "name": "WALL WEST SOUTH", "objective": 2, "pos": Vector2(1638, 2220), "radius": 140.0},
			{"id": 5, "name": "WALL EAST NORTH", "objective": 2, "pos": Vector2(2462, 1850), "radius": 140.0},
			{"id": 6, "name": "WALL EAST SOUTH", "objective": 2, "pos": Vector2(2462, 2220), "radius": 140.0},
			{"id": 7, "name": "WALL NORTH", "objective": 2, "pos": Vector2(1780, 1618), "radius": 140.0},
			{"id": 8, "name": "WALL SOUTH", "objective": 2, "pos": Vector2(2280, 2462), "radius": 140.0}
		],
		"compound": {
			"name": "CITADEL COMPOUND",
			"center": Vector2(2050.0, 1950.0),
			"outer_bounds": Rect2(1620, 1600, 860, 880),
			"outer_thickness": 36.0,
			"outer_walls": [
				Rect2(1620, 1600, 322, 36), Rect2(2158, 1600, 322, 36), Rect2(1620, 2444, 860, 36),
				Rect2(1620, 1636, 36, 364), Rect2(1620, 2030, 36, 414),
				Rect2(2444, 1636, 36, 364), Rect2(2444, 2030, 36, 414)
			],
			"inner_bounds": Rect2(1850, 1830, 400, 420),
			"inner_thickness": 26.0,
			"inner_walls": [
				Rect2(1850, 1830, 150, 26), Rect2(2100, 1830, 150, 26), Rect2(1850, 2224, 400, 26),
				Rect2(1850, 1856, 26, 144), Rect2(1850, 2030, 26, 194),
				Rect2(2224, 1856, 26, 144), Rect2(2224, 2030, 26, 194)
			],
			"breaches": [
				{"id": "west", "name": "WEST BREACH", "gap_width": 30.0, "outer_gap": Rect2(1620, 2000, 36, 30), "inner_gap": Rect2(1850, 2000, 26, 30), "approach": Vector2(1480, 2120), "yard_point": Vector2(1730, 2015)},
				{"id": "east", "name": "EAST BREACH", "gap_width": 30.0, "outer_gap": Rect2(2444, 2000, 36, 30), "inner_gap": Rect2(2224, 2000, 26, 30), "approach": Vector2(2530, 2220), "yard_point": Vector2(2360, 2015)}
			],
			"gatehouse": {
				"towers": [Rect2(1942, 1600, 58, 60), Rect2(2100, 1600, 58, 60)],
				"gate_rect": Rect2(2000, 1600, 100, 60),
				"yard_rect": Rect2(1938, 1660, 224, 72),
				"yard_walls": [Rect2(1920, 1660, 18, 72), Rect2(2162, 1660, 18, 72), Rect2(1920, 1732, 80, 18), Rect2(2100, 1732, 80, 18)],
				"approach": Vector2(2050, 1500),
				"inner_gate": Rect2(2000, 1830, 100, 26)
			},
			"command_block": {"name": "CITADEL COMMAND BLOCK", "rect": Rect2(1900, 2044, 300, 180), "plan": "command_block", "roof": "flat", "stairs": [Vector2(1944, 2091), Vector2(2156, 2091)]},
			"service_road": [Rect2(1770, 1750, 560, 60), Rect2(1770, 2270, 560, 60), Rect2(1770, 1810, 60, 460), Rect2(2270, 1810, 60, 460)],
			"access_road": Rect2(2000, 1580, 100, 170)
		},
		"us_spawn_anchors": [Vector2(170.0, 420.0), Vector2(170.0, 1180.0), Vector2(170.0, 2060.0), Vector2(180.0, 2740.0)],
		"ins_spawn_anchors": [Vector2(3920.0, 420.0), Vector2(3910.0, 1180.0), Vector2(3920.0, 2060.0), Vector2(3910.0, 2740.0)],
		"us_spawn_points": _spawn_blocks([Vector2(170.0, 420.0), Vector2(170.0, 1180.0), Vector2(170.0, 2060.0), Vector2(180.0, 2740.0)]),
		"ins_spawn_points": _spawn_blocks([Vector2(3920.0, 420.0), Vector2(3910.0, 1180.0), Vector2(3920.0, 2060.0), Vector2(3910.0, 2740.0)]),
		"us_vehicle_spawns": [
			{"kind": "mbt", "pos": Vector2(200.0, 1500.0), "facing": 0.0, "name": "Warhorse"},
			{"kind": "mrap", "pos": Vector2(320.0, 1320.0), "facing": -0.05, "name": "Cougar"},
			{"kind": "armored_car", "pos": Vector2(340.0, 1700.0), "facing": -0.08, "name": "Puma"},
			{"kind": "mrap", "pos": Vector2(890.0, 1650.0), "facing": -0.05, "name": "Nomad"}
		],
		"ins_vehicle_spawns": [
			{"kind": "mrap", "pos": Vector2(3900.0, 1500.0), "facing": PI, "name": ""},
			{"kind": "mrap", "pos": Vector2(3840.0, 1320.0), "facing": PI, "name": ""},
			{"kind": "armored_car", "pos": Vector2(3840.0, 1700.0), "facing": -PI * 0.5, "name": ""}
		],
		"ins_extra_vehicle": {"kind": "technical_mg", "pos": Vector2(3300.0, 1660.0), "facing": PI, "name": ""},
		"us_mortar_pos": [Vector2(90.0, 2960.0), Vector2(112.0, 2972.0), Vector2(90.0, 2984.0)],
		"ins_mortar_pos": [Vector2(3980.0, 2960.0), Vector2(3958.0, 2972.0), Vector2(3980.0, 2984.0)],
		"hornet_pos": Vector2(3600.0, 1320.0), "fo_pos": Vector2(500.0, 2800.0),
		"palms": _palms([Vector2(530, 560), Vector2(1090, 560), Vector2(620, 880), Vector2(1060, 880), Vector2(560, 1780), Vector2(1200, 1740), Vector2(1180, 2360), Vector2(3120, 1660), Vector2(2500, 2520), Vector2(3140, 2320), Vector2(3400, 2180), Vector2(3660, 2480), Vector2(200, 2440), Vector2(2100, 2500), Vector2(3800, 1300), Vector2(300, 1400), Vector2(1300, 1400), Vector2(2650, 1400), Vector2(3450, 1400)]),
		"trees": [
			{"pos": Vector2(130, 520), "scale": 1.0}, {"pos": Vector2(520, 110), "scale": 0.9}, {"pos": Vector2(980, 110), "scale": 1.05},
			{"pos": Vector2(1420, 110), "scale": 0.95}, {"pos": Vector2(1780, 760), "scale": 1.0}, {"pos": Vector2(1820, 1080), "scale": 0.9},
			{"pos": Vector2(2140, 120), "scale": 1.0}, {"pos": Vector2(2300, 200), "scale": 0.9}, {"pos": Vector2(3000, 150), "scale": 1.0},
			{"pos": Vector2(3980, 560), "scale": 0.95}, {"pos": Vector2(3960, 1280), "scale": 1.0}, {"pos": Vector2(3960, 2320), "scale": 0.9},
			{"pos": Vector2(2260, 2800), "scale": 1.0}, {"pos": Vector2(2720, 2820), "scale": 0.95}, {"pos": Vector2(1480, 2820), "scale": 1.0},
			{"pos": Vector2(620, 2880), "scale": 0.9}, {"pos": Vector2(1480, 620), "scale": 0.95}
		],
		"env_props": [
			{"sheet": "checkpoint_booth", "key": "booth", "pos": Vector2(2140, 1340), "scale": 0.5, "rot": 0.0},
			{"sheet": "traffic_controls", "key": "signpost", "pos": Vector2(2250, 1390), "scale": 0.5, "rot": 0.0},
			{"sheet": "street_furniture", "key": "bus_stop", "pos": Vector2(1080, 1630), "scale": 0.5, "rot": 0.0},
			{"sheet": "traffic_controls", "key": "antenna_mast", "pos": Vector2(2240, 90), "scale": 0.45, "rot": 0.0},
			{"sheet": "traffic_controls", "key": "sat_dish_pole", "pos": Vector2(3160, 110), "scale": 0.45, "rot": 0.0},
			{"sheet": "traffic_controls", "key": "traffic_light_intact", "pos": Vector2(1760, 1390), "scale": 0.5, "rot": 0.0},
			{"sheet": "traffic_controls", "key": "traffic_light_damaged", "pos": Vector2(2560, 1380), "scale": 0.5, "rot": 0.0},
			{"sheet": "traffic_controls", "key": "traffic_light_down", "pos": Vector2(3200, 1400), "scale": 0.5, "rot": 0.4},
			{"sheet": "street_clutter", "key": "trash_bags", "pos": Vector2(1010, 1660), "scale": 0.5, "rot": 0.0},
			{"sheet": "street_clutter", "key": "bench", "pos": Vector2(520, 1740), "scale": 0.5, "rot": 0.0},
			{"sheet": "street_clutter", "key": "cart", "pos": Vector2(560, 1860), "scale": 0.5, "rot": 0.2},
			{"sheet": "street_clutter", "key": "gas_cylinder", "pos": Vector2(3080, 2200), "scale": 0.5, "rot": 0.0},
			{"sheet": "palms", "key": "palm_a", "pos": Vector2(1520, 1700), "scale": 0.5, "rot": 0.0}
		],
		"sector_labels": [
			{"text": "MOSQUE SQUARE", "pos": Vector2(610, 900)},
			{"text": "CITADEL SCHOOL", "pos": Vector2(2230, 1010)},
			{"text": "OLD SOUQ", "pos": Vector2(560, 1680)},
			{"text": "DEPOT YARD", "pos": Vector2(2760, 2500)},
			{"text": "CITADEL COMPOUND", "pos": Vector2(2030, 2790)}
		],
		"ground_patches": [
			{"kind": "cobblestone", "rect": Rect2(520, 560, 600, 300)},
			{"kind": "grass", "rect": Rect2(1080, 100, 480, 620)},
			{"kind": "concrete", "rect": Rect2(2180, 580, 700, 420)},
			{"kind": "grass", "rect": Rect2(2860, 580, 340, 360)},
			{"kind": "cobblestone", "rect": Rect2(520, 1740, 760, 620)},
			{"kind": "grass", "rect": Rect2(100, 2240, 420, 680)},
			{"kind": "concrete", "rect": Rect2(2320, 1640, 820, 700)},
			{"kind": "concrete", "rect": Rect2(3360, 2180, 580, 520)},
			{"kind": "dirt", "rect": Rect2(720, 1600, 440, 200)},
			{"kind": "grass", "rect": Rect2(160, 90, 480, 320)},
			{"kind": "cobblestone", "rect": Rect2(1740, 1280, 560, 520)},
			{"kind": "cobblestone", "rect": Rect2(1656, 1636, 788, 808)},
			{"kind": "concrete", "rect": Rect2(1876, 1856, 348, 368)}
		]
	}

static func _valley() -> Dictionary:
	var hills: Array = [
		{"name": "NORTH RIDGE", "kind": "ridge", "rect": Rect2(0, 60, 2560, 360), "height": 1.0, "blocks_sight": true, "vehicle_slow": 0.55},
		{"name": "SOUTH RIDGE", "kind": "ridge", "rect": Rect2(0, 1020, 2560, 360), "height": 1.0, "blocks_sight": true, "vehicle_slow": 0.55},
		{"name": "WEST HIGH SHELF", "kind": "shelf", "rect": Rect2(0, 420, 300, 420), "height": 0.55, "blocks_sight": true, "vehicle_slow": 0.75},
		{"name": "SADDLE", "kind": "saddle", "rect": Rect2(860, 700, 180, 160), "height": 0.30, "blocks_sight": false, "vehicle_slow": 1.0}
	]
	var barriers: Array = [
		Rect2(340, 400, 220, 40), Rect2(590, 400, 570, 40), Rect2(1260, 400, 840, 40), Rect2(2130, 400, 430, 40),
		Rect2(340, 1000, 480, 40), Rect2(850, 1000, 930, 40), Rect2(1880, 1000, 680, 40)
	]
	var covers: Array = [
		# US start pocket on the high west shelf: 4 covers, open to the east.
		_cover("low_wall", 30, 500, 20, 160, true, false, true, false),
		_cover("sandbags", 80, 380, 100, 24, true, false),
		_cover("crates", 260, 860, 48, 44, false, true, true, false),
		_cover("crates", 260, 510, 48, 44, false, true, true, false),
		# INS start pocket low in the east valley: 8 covers, open to the west.
		_cover("low_wall", 2510, 805, 18, 160, true, false, true, false),
		_cover("sandbags", 2330, 650, 100, 24, true, false),
		_cover("sandbags", 2220, 875, 100, 24, true, false),
		_cover("crates", 2260, 820, 48, 44, false, true, true, false),
		_cover("crates", 2260, 910, 48, 44, false, true, true, false),
		_cover("drums", 2180, 810, 58, 34, true, false),
		_cover("barrier", 2450, 940, 90, 20, true, false),
		_cover("barrier", 2200, 940, 90, 20, true, false),
		# Saddle dip: a few rocks and shoulder cover, road kept clear.
		_cover("rubble", 840, 600, 70, 46, false, true, true, false),
		_cover("rubble", 960, 590, 80, 48, false, true, true, false),
		_cover("rubble", 860, 840, 78, 46, false, true, true, false),
		_cover("rubble", 1050, 855, 58, 42, false, true, true, false),
		_cover("sandbags", 890, 650, 90, 20, true, false),
		_cover("barrier", 1010, 812, 90, 20, true, false),
		_cover("crates", 1110, 600, 48, 44, false, true, true, false),
		_cover("drums", 750, 870, 58, 34, true, false),
		# Valley clinic dip: cover behind the clinic.
		_cover("sandbags", 1560, 460, 100, 24, true, false),
		_cover("crates", 1650, 440, 48, 44, false, true, true, false),
		_cover("barrier", 1780, 460, 90, 20, true, false),
		_cover("low_wall", 1880, 520, 18, 100, true, false, true, false),
		_cover("drums", 1550, 610, 58, 34, true, false),
		_cover("crates", 1870, 625, 48, 44, false, true, true, false),
		_cover("sandbags", 1650, 820, 100, 24, true, false),
		_cover("barrier", 1800, 810, 90, 20, true, false),
		# West road shop dip.
		_cover("crates", 350, 900, 48, 44, false, true, true, false),
		_cover("dumpster", 660, 840, 64, 40, false, true, true, false),
		_cover("drums", 660, 920, 58, 34, true, false),
		# East farmhouse dip near the low spawn.
		_cover("sandbags", 2020, 480, 100, 24, true, false),
		_cover("crates", 2310, 520, 48, 44, false, true, true, false),
		_cover("rubble", 2310, 572, 70, 46, false, true, true, false),
		# Saddle house yard.
		_cover("crates", 1090, 900, 48, 44, false, true, true, false),
		_cover("barrier", 1200, 980, 90, 20, true, false),
		# North ridge objective cover.
		_cover("sandbags", 1290, 320, 100, 24, true, false),
		_cover("barrier", 1500, 330, 90, 20, true, false),
		_cover("crates", 1630, 310, 48, 44, false, true, true, false),
		_cover("crates", 1640, 230, 48, 44, false, true, true, false),
		_cover("low_wall", 1700, 270, 18, 100, true, false, true, false),
		_cover("drums", 1440, 350, 58, 34, true, false),
		_cover("sandbags", 1360, 80, 100, 24, true, false),
		_cover("barrier", 1560, 80, 90, 20, true, false),
		_cover("rubble", 1680, 150, 70, 46, false, true, true, false),
		_cover("crates", 1280, 345, 48, 44, false, true, true, false),
		# South ridge objective cover.
		_cover("sandbags", 900, 1060, 100, 24, true, false),
		_cover("barrier", 1280, 1080, 90, 20, true, false),
		_cover("crates", 1320, 1180, 48, 44, false, true, true, false),
		_cover("drums", 1300, 1280, 58, 34, true, false),
		_cover("low_wall", 920, 1160, 18, 100, true, false, true, false),
		_cover("rubble", 960, 1300, 70, 46, false, true, true, false),
		_cover("sandbags", 1120, 1050, 100, 24, true, false),
		_cover("barrier", 1280, 1130, 90, 20, true, false),
		_cover("crates", 880, 1100, 48, 44, false, true, true, false),
		_cover("barrier", 1040, 1320, 90, 20, true, false),
		# Dead-end yard 1 (north-west valley, open east).
		_cover("rubble", 420, 460, 140, 30, true, false, true, false),
		_cover("rubble", 420, 590, 140, 30, true, false, true, false),
		_cover("rubble", 420, 490, 30, 100, true, false, true, false),
		# Dead-end yard 2 (south valley, open north).
		_cover("rubble", 1500, 880, 30, 110, true, false, true, false),
		_cover("rubble", 1610, 880, 30, 110, true, false, true, false),
		_cover("rubble", 1500, 960, 140, 30, true, false, true, false)
	]
	var us_anchors: Array = [Vector2(110, 500), Vector2(190, 540), Vector2(120, 640), Vector2(190, 700)]
	var ins_anchors: Array = [Vector2(2360, 840), Vector2(2440, 850), Vector2(2380, 910), Vector2(2470, 900)]
	return {
		"id": VALLEY_ID, "name": "TWIN VALLEY", "subtitle": "RIDGE ROAD",
		"desc": map_desc(VALLEY_ID), "width": 2560.0, "height": 1440.0, "capacity": 32, "big": true,
		"road_rect": Rect2(0.0, 680.0, 2560.0, 120.0),
		"hills": hills, "ridge_barriers": barriers,
		"us_spawn": Vector2(150.0, 580.0), "ins_spawn": Vector2(2420.0, 880.0),
		"us_supply": Vector2(110.0, 920.0), "ins_supply": Vector2(2480.0, 660.0),
		"us_supply_pool": 720, "ins_supply_pool": 600,
		"buildings": [
			{"rect": Rect2(1620, 500, 220, 150), "house_id": "clinic", "name": "VALLEY CLINIC", "short": "CLINIC"},
			{"rect": Rect2(420, 820, 220, 150), "house_id": "corner_shop", "name": "ROAD SHOP", "short": "SHOP"},
			{"rect": Rect2(1140, 830, 220, 150), "house_id": "house_01", "name": "SADDLE HOUSE", "short": "SADDLE HOUSE"},
			{"rect": Rect2(2060, 500, 240, 160), "house_id": "house_01", "name": "EAST FARMHOUSE", "short": "FARMHOUSE"},
			{"rect": Rect2(1320, 130, 280, 160), "house_id": "apartment_block", "name": "NORTH RIDGE APARTMENTS", "short": "APARTMENTS"},
			{"rect": Rect2(330, 150, 240, 160), "house_id": "house_01", "name": "NORTH FARMHOUSE", "short": "FARMHOUSE"},
			{"rect": Rect2(2130, 140, 240, 140), "house_id": "clinic", "name": "NORTH CLINIC", "short": "CLINIC"},
			{"rect": Rect2(1010, 1100, 260, 170), "house_id": "house_01", "name": "SOUTH FARMHOUSE", "short": "FARMHOUSE"},
			{"rect": Rect2(1960, 1120, 280, 160), "house_id": "apartment_block", "name": "SOUTH LOOKOUT", "short": "LOOKOUT"},
			{"rect": Rect2(280, 1120, 240, 160), "house_id": "corner_shop", "name": "SOUTH-WEST SHOP", "short": "SHOP"}
		],
		"covers": covers,
		"objectives": [
			{"name": "SADDLE", "pos": Vector2(950.0, 780.0), "radius": 170.0},
			{"name": "VALLEY CLINIC", "pos": Vector2(1730.0, 610.0), "radius": 190.0},
			{"name": "NORTH RIDGE", "pos": Vector2(1540.0, 300.0), "radius": 200.0},
			{"name": "SOUTH RIDGE", "pos": Vector2(1140.0, 1170.0), "radius": 200.0}
		],
		"valley_ways": [
			{"id": "north_west_ramp", "name": "NORTH WEST RAMP", "kind": "infantry", "gap": Rect2(560, 400, 30, 40), "start": Vector2(575, 520), "target": Vector2(575, 300)},
			{"id": "north_east_ramp", "name": "NORTH EAST RAMP", "kind": "infantry", "gap": Rect2(2100, 400, 30, 40), "start": Vector2(2115, 520), "target": Vector2(2115, 300)},
			{"id": "south_west_ramp", "name": "SOUTH WEST RAMP", "kind": "infantry", "gap": Rect2(820, 1000, 30, 40), "start": Vector2(835, 880), "target": Vector2(835, 1150)},
			{"id": "north_centre_pass", "name": "NORTH CENTRE PASS", "kind": "vehicle", "gap": Rect2(1160, 400, 100, 40), "start": Vector2(1210, 620), "target": Vector2(1210, 260)},
			{"id": "south_east_pass", "name": "SOUTH EAST PASS", "kind": "vehicle", "gap": Rect2(1780, 1000, 100, 40), "start": Vector2(1830, 880), "target": Vector2(1830, 1150)}
		],
		"valley_dead_ends": [
			{"name": "WEST YARD DEAD END", "start": Vector2(500, 550), "target": Vector2(900, 250)},
			{"name": "SOUTH YARD DEAD END", "start": Vector2(1570, 920), "target": Vector2(1830, 1150)}
		],
		"valley_sight": {
			"north_ridge": Vector2(1400, 385), "south_ridge": Vector2(1400, 1055), "valley_floor": Vector2(1400, 740),
			"north_ridge_line": Vector2(1400, 320), "south_ridge_line": Vector2(1400, 1100)
		},
		"us_spawn_anchors": us_anchors, "ins_spawn_anchors": ins_anchors,
		"us_spawn_points": _spawn_blocks(us_anchors), "ins_spawn_points": _spawn_blocks(ins_anchors),
		"us_vehicle_spawns": [
			{"kind": "mbt", "pos": Vector2(330.0, 740.0), "facing": 0.0, "name": "Warhorse"},
			{"kind": "mrap", "pos": Vector2(360.0, 860.0), "facing": -0.05, "name": "Cougar"},
			{"kind": "armored_car", "pos": Vector2(330.0, 950.0), "facing": -0.1, "name": "Puma"},
			{"kind": "mrap", "pos": Vector2(240.0, 900.0), "facing": -0.15, "name": "Nomad"}
		],
		"ins_vehicle_spawns": [
			{"kind": "mrap", "pos": Vector2(2380.0, 720.0), "facing": PI, "name": ""},
			{"kind": "mrap", "pos": Vector2(2480.0, 720.0), "facing": PI, "name": ""},
			{"kind": "armored_car", "pos": Vector2(2440.0, 610.0), "facing": -2.95, "name": ""}
		],
		"ins_extra_vehicle": {"kind": "technical_mg", "pos": Vector2(2280.0, 730.0), "facing": PI, "name": ""},
		"us_mortar_pos": [Vector2(90, 830), Vector2(112, 842), Vector2(90, 854)],
		"ins_mortar_pos": [Vector2(2160, 900), Vector2(2182, 912), Vector2(2160, 924)],
		"hornet_pos": Vector2(1980, 620), "fo_pos": Vector2(220, 1180),
		"palms": _palms([Vector2(600, 560), Vector2(700, 580), Vector2(1400, 560), Vector2(1980, 560), Vector2(2520, 560), Vector2(700, 940), Vector2(1400, 940), Vector2(1980, 940), Vector2(620, 100), Vector2(1850, 100), Vector2(620, 1340), Vector2(1850, 1340)]),
		"sector_labels": [
			{"text": "NORTH RIDGE", "pos": Vector2(1100, 110)},
			{"text": "WEST HIGH SHELF", "pos": Vector2(150, 380)},
			{"text": "SADDLE", "pos": Vector2(950, 640)},
			{"text": "VALLEY ROAD", "pos": Vector2(1500, 700)},
			{"text": "SOUTH RIDGE", "pos": Vector2(1450, 1350)}
		],
		"ground_patches": [
			{"kind": "grass", "rect": Rect2(0, 60, 2560, 360)},
			{"kind": "grass", "rect": Rect2(0, 1020, 2560, 360)},
			{"kind": "dirt", "rect": Rect2(0, 420, 300, 420)},
			{"kind": "dirt", "rect": Rect2(820, 590, 360, 330)},
			{"kind": "sand", "rect": Rect2(1520, 440, 420, 420)},
			{"kind": "dirt", "rect": Rect2(320, 800, 380, 250)},
			{"kind": "sand", "rect": Rect2(1980, 440, 440, 440)},
			{"kind": "sand", "rect": Rect2(1380, 820, 440, 260)}
		]
	}

# ---------------------------------------------------------------------------
# Phase 7: Grand Citadel at 8192 x 8192 (512 x 512 m at 16 px/m).
# A 4x4 grid of city blocks split by six full-length roads. Four quarters hold
# 140 enterable buildings, 8 objectives, 12 open courtyards and about 900 covers.
# ---------------------------------------------------------------------------
static func _grand_grid_add(grid: Dictionary, idx: int, r: Rect2) -> void:
	var x0: int = int(floor(r.position.x / 128.0))
	var x1: int = int(floor((r.end.x - 0.001) / 128.0))
	var y0: int = int(floor(r.position.y / 128.0))
	var y1: int = int(floor((r.end.y - 0.001) / 128.0))
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var key: Vector2i = Vector2i(cx, cy)
			if not grid.has(key):
				grid[key] = []
			(grid[key] as Array).append(idx)

static func _grand_grid_add_point(grid: Dictionary, idx: int, p: Vector2) -> void:
	var key: Vector2i = Vector2i(int(floor(p.x / 128.0)), int(floor(p.y / 128.0)))
	if not grid.has(key):
		grid[key] = []
	(grid[key] as Array).append(idx)

static func _grand_grid_rect_hit(grid: Dictionary, rects: Array, q: Rect2) -> bool:
	var x0: int = int(floor(q.position.x / 128.0))
	var x1: int = int(floor((q.end.x - 0.001) / 128.0))
	var y0: int = int(floor(q.position.y / 128.0))
	var y1: int = int(floor((q.end.y - 0.001) / 128.0))
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var bucket: Variant = grid.get(Vector2i(cx, cy))
			if bucket is Array:
				for idx in (bucket as Array):
					if q.intersects(rects[int(idx)] as Rect2):
						return true
	return false

static func _grand_grid_point_hit(grid: Dictionary, points: Array, q: Rect2) -> bool:
	var x0: int = int(floor(q.position.x / 128.0))
	var x1: int = int(floor((q.end.x - 0.001) / 128.0))
	var y0: int = int(floor(q.position.y / 128.0))
	var y1: int = int(floor((q.end.y - 0.001) / 128.0))
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var bucket: Variant = grid.get(Vector2i(cx, cy))
			if bucket is Array:
				for idx in (bucket as Array):
					if q.has_point(points[int(idx)] as Vector2):
						return true
	return false

## Cover dimensions and flags by kind. Horizontal rotates long covers for
## vertical placement on roadsides and in narrow gaps.
static func _grand_dims(kind: String, horizontal: bool) -> Array:
	match kind:
		"low_wall":
			return [140.0, 20.0, true, false, true, false] if horizontal else [20.0, 140.0, true, false, true, false]
		"fence":
			return [140.0, 16.0, true, false, true, false] if horizontal else [16.0, 140.0, true, false, true, false]
		"sandbags":
			return [100.0, 24.0, true, false, true, true] if horizontal else [24.0, 100.0, true, false, true, true]
		"barrier":
			return [90.0, 20.0, true, false, true, true] if horizontal else [20.0, 90.0, true, false, true, true]
		"crates":
			return [48.0, 44.0, false, true, true, false]
		"drums":
			return [58.0, 34.0, true, false, true, true] if horizontal else [34.0, 58.0, true, false, true, true]
		"planter":
			return [54.0, 28.0, true, false, true, true] if horizontal else [28.0, 54.0, true, false, true, true]
		"dumpster":
			return [64.0, 40.0, false, true, true, false] if horizontal else [40.0, 64.0, false, true, true, false]
		"car":
			return [86.0, 40.0, false, true, true, false] if horizontal else [40.0, 86.0, false, true, true, false]
		"container":
			return [180.0, 56.0, false, true, true, false] if horizontal else [56.0, 180.0, false, true, true, false]
		"stall":
			return [120.0, 68.0, false, true, true, false]
		"tree":
			return [72.0, 72.0, false, true, true, false]
		"rubble":
			return [110.0, 55.0, true, false, true, true] if horizontal else [55.0, 110.0, true, false, true, true]
	return [90.0, 20.0, true, false, true, true]

static func _grand_try_kind(ctx: Dictionary, kind: String, cx: float, cy: float, horizontal: bool) -> bool:
	var d: Array = _grand_dims(kind, horizontal)
	return _grand_try_cover(ctx, kind, cx, cy, float(d[0]), float(d[1]), bool(d[2]), bool(d[3]), bool(d[4]), bool(d[5]))

static func _grand_try_cover(ctx: Dictionary, kind: String, cx: float, cy: float, w: float, h: float, low: bool, tall: bool, blocks_move: bool = true, tank_crush: bool = true) -> bool:
	var covers: Array = ctx["covers"]
	if covers.size() >= int(ctx["limit"]):
		return false
	var r: Rect2 = Rect2(cx - w * 0.5, cy - h * 0.5, w, h)
	if r.position.x < 54.0 or r.position.y < 54.0 or r.end.x > 8138.0 or r.end.y > 8138.0:
		return false
	if r.intersects(Rect2(0.0, 0.0, 246.0, 8192.0)) or r.intersects(Rect2(7946.0, 0.0, 246.0, 8192.0)):
		return false
	for road in (ctx["roads"] as Array):
		if r.grow(2.0).intersects(road as Rect2):
			return false
	if ctx.has("river_zone") and r.grow(2.0).intersects(ctx["river_zone"] as Rect2):
		return false
	for nz in (ctx.get("no_cover_zones", []) as Array):
		if r.intersects(nz as Rect2):
			return false
	if _grand_grid_rect_hit(ctx["bgrid"], ctx["brects"], r.grow(30.0)):
		return false
	if _grand_grid_point_hit(ctx["dgrid"], ctx["doors"], r.grow(14.0)):
		return false
	if _grand_grid_rect_hit(ctx["grid"], ctx["crects"], r.grow(13.0)):
		return false
	var spawn_q: Rect2 = r.grow(56.0)
	for p in (ctx["spawns"] as Array):
		if spawn_q.has_point(p as Vector2):
			return false
	var obj_q: Rect2 = r.grow(10.0)
	for op in (ctx["obj_pos"] as Array):
		if obj_q.has_point(op as Vector2):
			return false
	var idx: int = covers.size()
	covers.append(_cover(kind, r.position.x, r.position.y, w, h, low, tall, blocks_move, tank_crush))
	(ctx["crects"] as Array).append(r)
	_grand_grid_add(ctx["grid"], idx, r)
	return true

static func _grand_landmark_covers(ctx: Dictionary, cen: Vector2, hw: float, hh: float, style: String) -> void:
	var cx: float = cen.x
	var cy: float = cen.y
	if style == "park":
		_grand_try_kind(ctx, "low_wall", cx - 30.0, cy - 170.0, true)
		_grand_try_kind(ctx, "low_wall", cx + 130.0, cy + 170.0, true)
		_grand_try_kind(ctx, "tree", cx - 150.0, cy - 110.0, true)
		_grand_try_kind(ctx, "tree", cx + 150.0, cy - 100.0, true)
		_grand_try_kind(ctx, "tree", cx - 140.0, cy + 120.0, true)
		_grand_try_kind(ctx, "tree", cx + 160.0, cy + 130.0, true)
		_grand_try_kind(ctx, "planter", cx - 55.0, cy - 155.0, true)
		_grand_try_kind(ctx, "planter", cx + 45.0, cy + 165.0, true)
		_grand_try_kind(ctx, "sandbags", cx - 60.0, cy + 175.0, true)
		_grand_try_kind(ctx, "crates", cx + 80.0, cy - 170.0, true)
		_grand_try_kind(ctx, "planter", cx + 190.0, cy + 20.0, false)
		_grand_try_kind(ctx, "sandbags", cx - 190.0, cy + 30.0, false)
		return
	var k_n1: String = "barrier"
	var k_n2: String = "sandbags"
	var k_s1: String = "planter"
	var k_s2: String = "crates"
	var k_corner: String = "tree"
	match style:
		"mosque":
			k_n1 = "low_wall"; k_n2 = "sandbags"; k_s1 = "planter"; k_s2 = "crates"; k_corner = "tree"
		"bazaar":
			k_n1 = "stall"; k_n2 = "crates"; k_s1 = "stall"; k_s2 = "drums"; k_corner = "stall"
		"depot":
			k_n1 = "container"; k_n2 = "crates"; k_s1 = "barrier"; k_s2 = "drums"; k_corner = "container"
		"clinic":
			k_n1 = "sandbags"; k_n2 = "planter"; k_s1 = "crates"; k_s2 = "barrier"; k_corner = "tree"
		"station":
			k_n1 = "barrier"; k_n2 = "crates"; k_s1 = "dumpster"; k_s2 = "sandbags"; k_corner = "car"
		"gate":
			k_n1 = "barrier"; k_n2 = "sandbags"; k_s1 = "low_wall"; k_s2 = "drums"; k_corner = "crates"
		"souq":
			k_n1 = "stall"; k_n2 = "stall"; k_s1 = "crates"; k_s2 = "drums"; k_corner = "planter"
	_grand_try_kind(ctx, k_n1, cx - hw * 0.48, cy - hh - 68.0, true)
	_grand_try_kind(ctx, k_n2, cx + hw * 0.44, cy - hh - 66.0, true)
	_grand_try_kind(ctx, k_s1, cx + hw * 0.46, cy + hh + 68.0, true)
	_grand_try_kind(ctx, k_s2, cx - hw * 0.44, cy + hh + 66.0, true)
	_grand_try_kind(ctx, k_corner, cx - hw * 0.74, cy - hh - 96.0, true)
	_grand_try_kind(ctx, k_corner, cx + hw * 0.74, cy + hh + 98.0, true)

static func _grand_point_free(ctx: Dictionary, p: Vector2, margin: float) -> bool:
	if p.x < 50.0 or p.y < 50.0 or p.x > 8142.0 or p.y > 8142.0:
		return false
	if p.x < 252.0 or p.x > 7940.0:
		return false
	for road in (ctx["roads"] as Array):
		if (road as Rect2).grow(12.0).has_point(p):
			return false
	if ctx.has("river_zone") and (ctx["river_zone"] as Rect2).grow(20.0).has_point(p):
		return false
	for nz in (ctx.get("no_cover_zones", []) as Array):
		if (nz as Rect2).grow(10.0).has_point(p):
			return false
	if _grand_grid_rect_hit(ctx["bgrid"], ctx["brects"], Rect2(p - Vector2(margin, margin), Vector2(margin * 2.0, margin * 2.0))):
		return false
	if _grand_grid_rect_hit(ctx["grid"], ctx["crects"], Rect2(p - Vector2(margin, margin), Vector2(margin * 2.0, margin * 2.0))):
		return false
	for op in (ctx["obj_pos"] as Array):
		if p.distance_to(op as Vector2) < 50.0:
			return false
	return true

## Every field army spawn column line keeps a 96 px clear lane (48 px each side of
## the line), so no building wall stands in the lane a squad forms up in. The lane
## is 6 m at 16 px/m, wider than the 32 px spawn block it holds.
const SPAWN_LANE: float = 96.0

## The four US and four INS column x values, from CFWorldScenario._army_anchor.
static func _grand_column_x(ww: float) -> Array:
	var rows: int = int(ceil(float(CF.SQUADS_ARMY) / 4.0))
	var cols: int = int(ceil(float(CF.SQUADS_ARMY) / float(maxi(1, rows))))
	var out: Array = []
	for c in range(cols):
		out.append(90.0 + float(c) * 70.0)
		out.append(ww - 90.0 - float(c) * 70.0)
	return out

## The raw field army anchors before any snap, 32 a side.
static func _grand_army_anchors(ww: float, hh: float) -> Array:
	var rows: int = int(ceil(float(CF.SQUADS_ARMY) / 4.0))
	var cols: int = int(ceil(float(CF.SQUADS_ARMY) / float(maxi(1, rows))))
	var out: Array = []
	for c in range(cols):
		for r0 in range(rows):
			var y: float = 120.0 + (hh - 240.0) * (float(r0) / float(maxi(1, rows - 1)))
			out.append(Vector2(90.0 + float(c) * 70.0, clampf(y, 90.0, hh - 90.0)))
			out.append(Vector2(ww - 90.0 - float(c) * 70.0, clampf(y, 90.0, hh - 90.0)))
	return out

## Move every building clear of the spawn column lanes and open the raw anchor
## cells. US lanes push a building east, INS lanes push it west, so no building
## crosses the map to clear a lane.
static func _grand_clear_spawn_columns(blds: Array, ww: float) -> void:
	var lanes: Array = _grand_column_x(ww)
	for i in range(blds.size()):
		var b: Dictionary = blds[i]
		var r: Rect2 = b["rect"]
		for xv0 in lanes:
			var xv: float = float(xv0)
			var lane0: float = xv - SPAWN_LANE * 0.5
			var lane1: float = xv + SPAWN_LANE * 0.5
			if r.end.x <= lane0 or r.position.x >= lane1:
				continue
			if xv < ww * 0.5:
				r.position.x = lane1
			else:
				r.position.x = lane0 - r.size.x
		b["rect"] = r

static func _grand() -> Dictionary:
	# Footprint 4608 x 4096 (288 x 256 m at 16 px/m). Four quarters, the river on
	# the centre line x=2304, four crossings, buildings at their own real sizes and
	# a thinner city: about 64 buildings and 420 covers.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 101007
	var ww: float = 4608.0
	var hh: float = 4096.0
	var main_road: Rect2 = Rect2(0.0, 2018.0, ww, 160.0)
	var extra_roads: Array = [
		Rect2(0.0, 998.0, ww, 80.0), Rect2(0.0, 3188.0, ww, 80.0),
		Rect2(839.0, 0.0, 80.0, hh), Rect2(2239.0, 0.0, 160.0, hh), Rect2(3659.0, 0.0, 80.0, hh)
	]
	var roads: Array = [main_road]
	for er in extra_roads:
		roads.append(er)
	# River on the centre line. Water x2124..2484 (360 px wide), banks 60 px each
	# side x2064..2544. Centre x2304 is the middle of the 4608 px map.
	var river_water_rect: Rect2 = Rect2(2124.0, 0.0, 360.0, hh)
	var river_bank_w: Rect2 = Rect2(2064.0, 0.0, 60.0, hh)
	var river_bank_e: Rect2 = Rect2(2484.0, 0.0, 60.0, hh)
	var river_corridor: Rect2 = Rect2(2064.0, 0.0, 480.0, hh)
	var river_approaches: Array = [
		Rect2(1604.0, 1938.0, 520.0, 320.0), Rect2(2484.0, 1938.0, 540.0, 320.0),
		Rect2(1624.0, 968.0, 500.0, 140.0), Rect2(2484.0, 968.0, 500.0, 140.0),
		Rect2(1584.0, 3068.0, 540.0, 320.0), Rect2(2484.0, 3068.0, 540.0, 320.0),
		Rect2(1624.0, 1410.0, 500.0, 130.0), Rect2(2484.0, 1410.0, 500.0, 130.0)
	]
	var river_lanes: Array = [
		Rect2(1604.0, 968.0, 1400.0, 140.0), Rect2(1604.0, 1410.0, 1400.0, 130.0),
		Rect2(1604.0, 1938.0, 1400.0, 320.0), Rect2(1584.0, 3068.0, 1420.0, 320.0)
	]
	var crossing_defs: Array = [
		{"id": "footbridge", "name": "NORTH FOOTBRIDGE", "kind": "footbridge", "gap": Rect2(2124.0, 985.0, 360.0, 96.0), "width": 96.0, "deck": Rect2(2064.0, 985.0, 480.0, 96.0), "start": Vector2(1874.0, 1033.0), "target": Vector2(2774.0, 1033.0), "west_approach": Rect2(1624.0, 968.0, 500.0, 140.0), "east_approach": Rect2(2484.0, 968.0, 500.0, 140.0), "vehicle": false, "infantry": true, "vehicle_slow": 1.0},
		{"id": "collapsed_bank", "name": "NORTH COLLAPSED BANK", "kind": "collapsed_bank", "gap": Rect2(2124.0, 1427.0, 360.0, 96.0), "width": 96.0, "deck": Rect2(2064.0, 1427.0, 480.0, 96.0), "start": Vector2(1874.0, 1475.0), "target": Vector2(2774.0, 1475.0), "west_approach": Rect2(1624.0, 1410.0, 500.0, 130.0), "east_approach": Rect2(2484.0, 1410.0, 500.0, 130.0), "vehicle": false, "infantry": true, "vehicle_slow": 1.0},
		{"id": "road_bridge", "name": "MAIN ROAD BRIDGE", "kind": "road_bridge", "gap": Rect2(2124.0, 2018.0, 360.0, 160.0), "width": 160.0, "deck": Rect2(2064.0, 2018.0, 480.0, 160.0), "start": Vector2(1874.0, 2098.0), "target": Vector2(2774.0, 2098.0), "west_approach": Rect2(1604.0, 1938.0, 520.0, 320.0), "east_approach": Rect2(2484.0, 1938.0, 540.0, 320.0), "vehicle": true, "infantry": true, "vehicle_slow": 1.0},
		{"id": "ford", "name": "SOUTH FORD", "kind": "ford", "gap": Rect2(2124.0, 3148.0, 360.0, 160.0), "width": 160.0, "deck": Rect2(2064.0, 3148.0, 480.0, 160.0), "start": Vector2(1874.0, 3228.0), "target": Vector2(2774.0, 3228.0), "west_approach": Rect2(1584.0, 3068.0, 540.0, 320.0), "east_approach": Rect2(2484.0, 3068.0, 540.0, 320.0), "vehicle": true, "infantry": true, "vehicle_slow": 0.40}
	]
	# Water bands for men: open at the 96 px footbridge (y 985..1081) and at the
	# 96 px collapsed bank (y 1427..1523).
	var river_nav_inf: Array = [
		Rect2(2124.0, 0.0, 360.0, 985.0), Rect2(2124.0, 1081.0, 360.0, 346.0), Rect2(2124.0, 1523.0, 360.0, 495.0),
		Rect2(2124.0, 2178.0, 360.0, 970.0), Rect2(2124.0, 3308.0, 360.0, 788.0)
	]
	var river_nav_tank: Array = [
		Rect2(2124.0, 0.0, 360.0, 2018.0), Rect2(2124.0, 2178.0, 360.0, 970.0), Rect2(2124.0, 3308.0, 360.0, 788.0)
	]
	# Quarter grid: columns 630 / 1180 / 1180 / 620 with the roads in the gaps,
	# rows 700 / 900 / 900 / 620. Cells stay wide enough for real buildings.
	var col_x: Array = [209.0, 1019.0, 2439.0, 3779.0]
	var col_w: Array = [630.0, 1180.0, 1180.0, 620.0]
	var row_y: Array = [208.0, 1078.0, 2218.0, 3268.0]
	var row_h: Array = [700.0, 900.0, 900.0, 620.0]
	# cols, rows, skipped cell index per block in row-major order.
	var block_specs: Array = [
		[1, 2, 0], [2, 2, 3], [2, 2, 0], [1, 2, 1],
		[1, 2, 1], [2, 2, 2], [2, 2, 3], [1, 2, 1],
		[1, 2, 0], [2, 2, 0], [2, 2, 2], [1, 2, 0],
		[1, 2, 1], [2, 2, 3], [2, 2, 0], [1, 2, 1]
	]
	var landmark_defs: Dictionary = {
		"1,0,0": {"name": "CITADEL GATEHOUSE", "short": "GATE", "house": "police_post", "w": 410.0, "h": 260.0, "style": "gate"},
		"1,1,1": {"name": "GRAND MOSQUE", "short": "MOSQUE", "house": "mosque", "w": 470.0, "h": 300.0, "style": "mosque"},
		"1,2,1": {"name": "GRAND BAZAAR HALL", "short": "BAZAAR", "house": "warehouse", "w": 500.0, "h": 300.0, "style": "bazaar"},
		"1,3,0": {"name": "BAZAAR CLINIC", "short": "CLINIC", "house": "clinic", "w": 430.0, "h": 275.0, "style": "clinic"},
		"2,0,1": {"name": "SOUTH SOUQ HALL", "short": "SOUQ", "house": "warehouse", "w": 420.0, "h": 270.0, "style": "souq"},
		"2,2,1": {"name": "DEPOT WAREHOUSE", "short": "DEPOT", "house": "warehouse", "w": 500.0, "h": 310.0, "style": "depot"},
		"2,3,1": {"name": "RIVERSIDE STATION", "short": "STATION", "house": "police_post", "w": 440.0, "h": 285.0, "style": "station"}
	}
	var type_defs: Array = [
		["HOUSE", "HOUSE", "house_01"], ["HOUSE", "HOUSE", "house_02"], ["SHOP", "SHOP", "corner_shop"],
		["APARTMENTS", "APTS", "apartment_block"], ["CLINIC", "CLINIC", "clinic"], ["BLOCK", "BLOCK", "apartment_block"],
		["STORE", "STORE", "corner_shop"], ["WORKSHOP", "WORK", "house_03"], ["HOUSE", "HOUSE", "house_03"],
		["HOUSE", "HOUSE", "house_02"], ["SHOP", "SHOP", "corner_shop"], ["WORKSHOP", "WORK", "house_03"]
	]
	var buildings_data: Array = []
	var skipped: Array = []
	var landmark_centers: Dictionary = {}
	var features: Array = []
	var reg_counter: int = 1
	for bi in range(16):
		var brow: int = bi / 4
		var bcol: int = bi % 4
		var spec: Array = block_specs[bi]
		var cols: int = int(spec[0])
		var rows: int = int(spec[1])
		var skip: int = int(spec[2])
		var bx: float = float(col_x[bcol])
		var by: float = float(row_y[brow])
		var bw: float = float(col_w[bcol])
		var bh: float = float(row_h[brow])
		var cw: float = bw / float(cols)
		var ch: float = bh / float(rows)
		var interior: bool = brow >= 1 and brow <= 2 and bcol >= 1 and bcol <= 2
		var qword: String = "HEIGHT"
		if bcol >= 2 and brow <= 1:
			qword = "BAZAAR"
		elif bcol <= 1 and brow >= 2:
			qword = "GARDEN"
		elif bcol >= 2 and brow >= 2:
			qword = "RIVER"
		for idx in range(cols * rows):
			var cr: int = idx / cols
			var cc: int = idx % cols
			var center: Vector2 = Vector2(bx + (float(cc) + 0.5) * cw, by + (float(cr) + 0.5) * ch)
			var cell_rect: Rect2 = Rect2(bx + float(cc) * cw, by + float(cr) * ch, cw, ch)
			if idx == skip:
				var garden: bool = brow == 2 and bcol == 1 and idx == 0
				skipped.append({"rect": cell_rect, "center": center, "garden": garden, "brow": brow, "bcol": bcol})
				if garden:
					landmark_centers["GARDEN PARK"] = center
					features.append({"center": center, "hw": 0.0, "hh": 0.0, "style": "park"})
				continue
			var lm_key: String = "%d,%d,%d" % [brow, bcol, idx]
			if landmark_defs.has(lm_key):
				var lm: Dictionary = landmark_defs[lm_key]
				var lw: float = float(lm["w"])
				var lh: float = float(lm["h"])
				var lrect: Rect2 = Rect2(center.x - lw * 0.5, center.y - lh * 0.5, lw, lh)
				var lname: String = String(lm["name"])
				buildings_data.append({"rect": lrect, "house_id": String(lm["house"]), "name": lname, "short": String(lm["short"])})
				landmark_centers[lname] = center
				features.append({"center": center, "hw": lw * 0.5, "hh": lh * 0.5, "style": String(lm["style"])})
				continue
			var w: float = 370.0
			var h: float = 225.0
			if interior:
				w = 350.0 + rng.randf_range(0.0, 55.0)
				h = 205.0 + rng.randf_range(0.0, 45.0)
			elif brow == 0 or brow == 3:
				w = 345.0 + rng.randf_range(0.0, 42.0)
				h = 190.0 + rng.randf_range(0.0, 40.0)
			elif bcol == 0 or bcol == 3:
				w = 332.0 + rng.randf_range(0.0, 32.0)
				h = 195.0 + rng.randf_range(0.0, 40.0)
			else:
				w = 320.0 + rng.randf_range(0.0, 30.0)
				h = 185.0 + rng.randf_range(0.0, 40.0)
			# Keep every building its own real size: shrink only to fit the cell.
			w = minf(w, cw - 150.0)
			h = minf(h, ch - 110.0)
			var jx: float = minf(24.0, maxf(0.0, (cw - w) * 0.5 - 12.0))
			var jy: float = minf(30.0, maxf(0.0, (ch - h) * 0.5 - 12.0))
			var bc: Vector2 = center + Vector2(rng.randf_range(-jx, jx), rng.randf_range(-jy, jy))
			var td: Array = type_defs[rng.randi_range(0, type_defs.size() - 1)]
			var tname: String = "%s %s %02d" % [qword, String(td[0]), reg_counter]
			var tshort: String = "%s %02d" % [String(td[1]), reg_counter]
			buildings_data.append({"rect": Rect2(bc.x - w * 0.5, bc.y - h * 0.5, w, h), "house_id": String(td[2]), "name": tname, "short": tshort})
			reg_counter += 1
	var brects: Array = []
	var doors: Array = []
	for b0 in buildings_data:
		var br: Rect2 = (b0 as Dictionary)["rect"]
		brects.append(br)
		doors.append(Vector2(br.position.x + br.size.x * 0.5, br.position.y))
		doors.append(Vector2(br.position.x + br.size.x * 0.5, br.end.y))
	var us_anchors: Array = [Vector2(170.0, 310.0), Vector2(170.0, 1350.0), Vector2(170.0, 2600.0), Vector2(170.0, 3790.0)]
	var ins_anchors: Array = [Vector2(4438.0, 310.0), Vector2(4438.0, 1350.0), Vector2(4438.0, 2600.0), Vector2(4438.0, 3790.0)]
	var us_spawn_points: Array = _spawn_blocks(us_anchors)
	var ins_spawn_points: Array = _spawn_blocks(ins_anchors)
	var spawn_pts: Array = []
	for p in us_spawn_points:
		spawn_pts.append(p)
	for p in ins_spawn_points:
		spawn_pts.append(p)
	var objectives: Array = [
		{"name": "GRAND BAZAAR", "pos": landmark_centers["GRAND BAZAAR HALL"], "radius": 250.0},
		{"name": "BAZAAR CLINIC", "pos": landmark_centers["BAZAAR CLINIC"], "radius": 220.0},
		{"name": "DEPOT YARD", "pos": landmark_centers["DEPOT WAREHOUSE"], "radius": 250.0},
		{"name": "RIVERSIDE STATION", "pos": landmark_centers["RIVERSIDE STATION"], "radius": 220.0},
		{"name": "GRAND MOSQUE", "pos": landmark_centers["GRAND MOSQUE"], "radius": 250.0},
		{"name": "CITADEL GATE", "pos": landmark_centers["CITADEL GATEHOUSE"], "radius": 220.0},
		{"name": "GARDEN PARK", "pos": landmark_centers["GARDEN PARK"], "radius": 250.0},
		{"name": "SOUTH SOUQ", "pos": landmark_centers["SOUTH SOUQ HALL"], "radius": 220.0}
	]
	var obj_pos: Array = []
	for o in objectives:
		obj_pos.append((o as Dictionary)["pos"])
	# Keep buildings out of the river, its banks, the approaches and lanes.
	var kept_buildings: Array = []
	for b0 in buildings_data:
		var r0: Rect2 = (b0 as Dictionary)["rect"]
		var wet: bool = r0.intersects(river_corridor)
		if not wet:
			for ar0 in river_lanes:
				if r0.intersects(ar0 as Rect2):
					wet = true
					break
		if not wet:
			kept_buildings.append(b0)
	buildings_data = kept_buildings
	# Fill back to 64 buildings in free city gaps with compact river-row houses.
	var rep_rects: Array = []
	for b1 in buildings_data:
		rep_rects.append((b1 as Dictionary)["rect"])
	var rep_sizes: Array = [Vector2(210.0, 140.0), Vector2(180.0, 120.0), Vector2(150.0, 104.0), Vector2(126.0, 90.0), Vector2(108.0, 78.0)]
	var rep_house: Array = ["house_01", "house_02", "house_03", "corner_shop"]
	var rep_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rep_rng.seed = 515051
	var rep_attempts: int = 0
	var rep_counter: int = 1
	while buildings_data.size() < 64 and rep_attempts < 60000:
		rep_attempts += 1
		var rsz: Vector2 = rep_sizes[rep_attempts % rep_sizes.size()]
		var rcx: float = rep_rng.randf_range(240.0, ww - 240.0)
		var rcy: float = rep_rng.randf_range(120.0, hh - 130.0)
		var cand: Rect2 = Rect2(rcx - rsz.x * 0.5, rcy - rsz.y * 0.5, rsz.x, rsz.y)
		if cand.position.x < 214.0 or cand.position.y < 96.0 or cand.end.x > ww - 214.0 or cand.end.y > hh - 96.0:
			continue
		if cand.grow(10.0).intersects(river_corridor):
			continue
		var rep_blocked: bool = false
		for ar1 in river_lanes:
			if cand.grow(8.0).intersects(ar1 as Rect2):
				rep_blocked = true
				break
		if not rep_blocked:
			for ar2 in river_approaches:
				if cand.grow(8.0).intersects(ar2 as Rect2):
					rep_blocked = true
					break
		if not rep_blocked:
			for rd in roads:
				if cand.grow(8.0).intersects(rd as Rect2):
					rep_blocked = true
					break
		if not rep_blocked:
			for oldr in rep_rects:
				if cand.grow(22.0).intersects(oldr as Rect2):
					rep_blocked = true
					break
		if not rep_blocked:
			for sp in spawn_pts:
				if cand.grow(40.0).has_point(sp as Vector2):
					rep_blocked = true
					break
		if not rep_blocked:
			for xv1 in _grand_column_x(ww):
				var lane1: Rect2 = Rect2(float(xv1) - SPAWN_LANE * 0.5, 0.0, SPAWN_LANE, hh)
				if cand.grow(8.0).intersects(lane1):
					rep_blocked = true
					break
		if not rep_blocked:
			for lm_c in landmark_centers.values():
				if cand.grow(16.0).has_point(lm_c as Vector2):
					rep_blocked = true
					break
		if rep_blocked:
			continue
		buildings_data.append({"rect": cand, "house_id": String(rep_house[rep_counter % rep_house.size()]), "name": "RIVER ROW HOUSE %02d" % rep_counter, "short": "HOUSE"})
		rep_rects.append(cand)
		rep_counter += 1
	_grand_clear_spawn_columns(buildings_data, ww)
	brects.clear()
	doors.clear()
	for b2 in buildings_data:
		var br2: Rect2 = (b2 as Dictionary)["rect"]
		brects.append(br2)
		doors.append(Vector2(br2.position.x + br2.size.x * 0.5, br2.position.y))
		doors.append(Vector2(br2.position.x + br2.size.x * 0.5, br2.end.y))
	var covers: Array = []
	# The 64 raw field army anchors keep a clear 96 px pocket, so no cover blocks
	# the cell a squad anchor lands in before the snap.
	var anchor_pockets: Array = []
	for ap in _grand_army_anchors(ww, hh):
		var av: Vector2 = ap as Vector2
		anchor_pockets.append(Rect2(av.x - SPAWN_LANE * 0.5, av.y - SPAWN_LANE * 0.5, SPAWN_LANE, SPAWN_LANE))
	var ctx: Dictionary = {
		"covers": covers, "crects": [], "brects": brects, "roads": roads, "spawns": spawn_pts,
		"obj_pos": obj_pos, "doors": doors, "limit": 420, "grid": {}, "bgrid": {}, "dgrid": {},
		"river_zone": river_corridor, "no_cover_zones": river_approaches + anchor_pockets
	}
	for bi in range(brects.size()):
		_grand_grid_add(ctx["bgrid"], bi, brects[bi] as Rect2)
	for di in range(doors.size()):
		_grand_grid_add_point(ctx["dgrid"], di, doors[di] as Vector2)
	# Curated crossing covers: near (west) approach form-up cover and far (east)
	# bank lip cover at every crossing, with broken-ground rubble.
	var curated_covers: Array = []
	for cx0 in crossing_defs:
		var cd0: Dictionary = cx0 as Dictionary
		var dk0: Rect2 = cd0["deck"] as Rect2
		var dy0: float = dk0.position.y
		var dh0: float = dk0.size.y
		curated_covers.append(_cover("sandbags", 1684.0, dy0 - 60.0, 100.0, 24.0, true, false))
		curated_covers.append(_cover("barrier", 1684.0, dy0 + dh0 + 40.0, 90.0, 20.0, true, false))
		# A narrow deck sits inside a road band, so its form-up cover stands clear
		# of the asphalt instead of on the shoulder.
		var crate_dy: float = -105.0 if dh0 < 60.0 else -58.0
		var lip_dy: float = 40.0 if dh0 < 60.0 else 25.0
		curated_covers.append(_cover("crates", 1824.0, dy0 + crate_dy, 48.0, 44.0, false, true, true, false))
		curated_covers.append(_cover("sandbags", 2514.0, dy0 - 45.0, 100.0, 24.0, true, false))
		curated_covers.append(_cover("barrier", 2514.0, dy0 + dh0 + lip_dy, 90.0, 20.0, true, false))
		curated_covers.append(_cover("rubble", 2644.0, dy0 + dh0 + 30.0, 110.0, 55.0, true, false, true, false))
	for cc in curated_covers:
		var ccd: Dictionary = cc as Dictionary
		var cidx: int = covers.size()
		covers.append(ccd)
		var ccr: Rect2 = ccd["rect"] as Rect2
		(ctx["crects"] as Array).append(ccr)
		_grand_grid_add(ctx["grid"], cidx, ccr)
	# Curated landmark covers and the open Garden Park.
	for f in features:
		var fd: Dictionary = f
		_grand_landmark_covers(ctx, fd["center"], float(fd["hw"]), float(fd["hh"]), String(fd["style"]))
	# Covers along building fronts, kept clear of doorways.
	var kinds_common: Array = ["barrier", "sandbags", "crates", "dumpster", "car", "planter", "drums", "low_wall", "stall", "rubble", "container", "fence"]
	for bi in range(buildings_data.size()):
		var br: Rect2 = (buildings_data[bi] as Dictionary)["rect"]
		var k1: String = String(kinds_common[(bi * 3) % kinds_common.size()])
		var k2: String = String(kinds_common[(bi * 5 + 2) % kinds_common.size()])
		var k3: String = String(kinds_common[(bi * 7 + 5) % kinds_common.size()])
		var d1: Array = _grand_dims(k1, true)
		var d2: Array = _grand_dims(k2, true)
		var d3: Array = _grand_dims(k3, true)
		_grand_try_kind(ctx, k1, br.position.x + br.size.x * 0.27, br.position.y - float(d1[1]) * 0.5 - 40.0, true)
		_grand_try_kind(ctx, k2, br.position.x + br.size.x * 0.73, br.end.y + float(d2[1]) * 0.5 + 40.0, true)
		if bi % 2 == 0:
			_grand_try_kind(ctx, k3, br.position.x + br.size.x * 0.76, br.position.y - float(d3[1]) * 0.5 - 42.0, true)
		else:
			_grand_try_kind(ctx, k3, br.position.x + br.size.x * 0.24, br.end.y + float(d3[1]) * 0.5 + 42.0, true)
	# Open courtyards: stalls, trees, planters and low walls.
	var courtyard_kinds: Array = ["stall", "crates", "tree", "planter", "sandbags", "drums", "low_wall", "fence", "barrier", "rubble", "dumpster", "container"]
	for si in range(skipped.size()):
		var sk: Dictionary = skipped[si]
		if bool(sk["garden"]):
			continue
		var sr: Rect2 = sk["rect"]
		for ai in range(14):
			var kk: String = String(courtyard_kinds[(si * 5 + ai * 3) % courtyard_kinds.size()])
			var px: float = rng.randf_range(sr.position.x + 62.0, sr.end.x - 62.0)
			var py: float = rng.randf_range(sr.position.y + 62.0, sr.end.y - 62.0)
			_grand_try_kind(ctx, kk, px, py, rng.randf() < 0.5)
	# Road shoulders: covers sit outside the asphalt so vehicles keep full lanes.
	var h_kinds: Array = ["barrier", "sandbags", "car", "drums", "crates", "planter", "low_wall", "dumpster", "stall", "rubble"]
	var v_kinds: Array = ["barrier", "sandbags", "low_wall", "drums", "crates", "planter", "fence", "dumpster", "car", "rubble"]
	var h_roads: Array = [Rect2(0.0, 998.0, ww, 80.0), main_road, Rect2(0.0, 3188.0, ww, 80.0)]
	var v_roads: Array = [Rect2(839.0, 0.0, 80.0, hh), Rect2(2239.0, 0.0, 160.0, hh), Rect2(3659.0, 0.0, 80.0, hh)]
	var v_spans: Array = [[839.0, 919.0], [2239.0, 2399.0], [3659.0, 3739.0]]
	var h_spans: Array = [[998.0, 1078.0], [2018.0, 2178.0], [3188.0, 3268.0]]
	for ri in range(h_roads.size()):
		var hr: Rect2 = h_roads[ri]
		var hx: float = 320.0
		var hi: int = 0
		while hx < ww - 332.0:
			var skip_x: bool = false
			for vs in v_spans:
				if hx > float(vs[0]) - 80.0 and hx < float(vs[1]) + 80.0:
					skip_x = true
			if not skip_x:
				var hk: String = String(h_kinds[(ri * 4 + hi * 3) % h_kinds.size()])
				var hd: Array = _grand_dims(hk, true)
				var hy: float = (hr.position.y - float(hd[1]) * 0.5 - 9.0) if hi % 2 == 0 else (hr.end.y + float(hd[1]) * 0.5 + 9.0)
				_grand_try_kind(ctx, hk, hx, hy, true)
			hx += 270.0
			hi += 1
	for ri in range(v_roads.size()):
		var vr: Rect2 = v_roads[ri]
		var vy: float = 260.0
		var vi: int = 0
		while vy < hh - 182.0:
			var skip_y: bool = false
			for hs in h_spans:
				if vy > float(hs[0]) - 80.0 and vy < float(hs[1]) + 80.0:
					skip_y = true
			if not skip_y:
				var vk: String = String(v_kinds[(ri * 4 + vi * 3) % v_kinds.size()])
				var vd: Array = _grand_dims(vk, false)
				var vx: float = (vr.position.x - float(vd[0]) * 0.5 - 9.0) if vi % 2 == 0 else (vr.end.x + float(vd[0]) * 0.5 + 9.0)
				_grand_try_kind(ctx, vk, vx, vy, false)
			vy += 275.0
			vi += 1
	# Fill the remaining courtyards and gaps to 420 covers.
	var scatter_kinds: Array = ["tree", "planter", "crates", "drums", "barrier", "sandbags", "dumpster", "car", "low_wall", "fence", "stall", "rubble", "container"]
	var attempts: int = 0
	while covers.size() < 420 and attempts < 30000:
		attempts += 1
		var skind: String = String(scatter_kinds[(attempts * 7 + rng.randi_range(0, 4)) % scatter_kinds.size()])
		var sx: float = rng.randf_range(236.0, ww - 246.0)
		var sy: float = rng.randf_range(90.0, hh - 92.0)
		_grand_try_kind(ctx, skind, sx, sy, rng.randf() < 0.5)
	# Ground patches: landmark plazas plus converted open courtyards.
	var patches: Array = []
	var patch_defs: Array = [
		["cobblestone", landmark_centers["GRAND MOSQUE"], Vector2(520.0, 420.0)],
		["cobblestone", landmark_centers["GRAND BAZAAR HALL"], Vector2(540.0, 430.0)],
		["concrete", landmark_centers["DEPOT WAREHOUSE"], Vector2(540.0, 430.0)],
		["grass", landmark_centers["GARDEN PARK"], Vector2(560.0, 420.0)],
		["concrete", landmark_centers["BAZAAR CLINIC"], Vector2(470.0, 400.0)],
		["concrete", landmark_centers["RIVERSIDE STATION"], Vector2(470.0, 400.0)],
		["concrete", landmark_centers["CITADEL GATEHOUSE"], Vector2(500.0, 400.0)],
		["cobblestone", landmark_centers["SOUTH SOUQ HALL"], Vector2(470.0, 400.0)]
	]
	for pd in patch_defs:
		var psz: Vector2 = pd[2]
		var pcen: Vector2 = pd[1]
		patches.append({"kind": String(pd[0]), "rect": Rect2(pcen.x - psz.x * 0.5, pcen.y - psz.y * 0.5, psz.x, psz.y)})
	var skip_kinds: Array = ["concrete", "grass", "cobblestone", "dirt"]
	for si in range(skipped.size()):
		var sk: Dictionary = skipped[si]
		if bool(sk["garden"]):
			continue
		var sr: Rect2 = sk["rect"]
		patches.append({"kind": String(skip_kinds[si % skip_kinds.size()]), "rect": sr.grow(-36.0)})
	# Broken ground on the far (east) side of every crossing and the near form-up aprons.
	for cx1 in crossing_defs:
		var cd1: Dictionary = cx1 as Dictionary
		var dk1: Rect2 = cd1["deck"] as Rect2
		patches.append({"kind": "dirt", "rect": Rect2(2544.0, dk1.position.y - 100.0, 460.0, dk1.size.y + 220.0)})
		patches.append({"kind": "sand", "rect": Rect2(1604.0, dk1.position.y - 100.0, 460.0, dk1.size.y + 220.0)})
	# Decorative palms and trees: guaranteed roadside rows plus open courtyard spots.
	var palm_points: Array = []
	var tree_points: Array = []
	for gy in [150.0, 500.0, 950.0, 1400.0, 2098.0, 2700.0, 3300.0, 3800.0]:
		palm_points.append(Vector2(90.0, float(gy)))
		palm_points.append(Vector2(ww - 96.0, float(gy)))
	# Guaranteed tree rows on the top and bottom margins, clear of roads.
	for gx in [420.0, 700.0, 1180.0, 1500.0, 1900.0, 2600.0, 3000.0, 3400.0, 3900.0, 4200.0]:
		for gyy in [62.0, hh - 62.0]:
			var tp0: Vector2 = Vector2(float(gx), float(gyy))
			if _grand_point_free(ctx, tp0, 26.0):
				tree_points.append(tp0)
	for f in features:
		var fd: Dictionary = f
		var fc: Vector2 = fd["center"]
		var fhw: float = float(fd["hw"])
		var fhh: float = float(fd["hh"])
		var pts: Array = [
			Vector2(fc.x - fhw - 84.0, fc.y - fhh - 84.0), Vector2(fc.x + fhw + 84.0, fc.y - fhh - 84.0),
			Vector2(fc.x - fhw - 84.0, fc.y + fhh + 84.0), Vector2(fc.x + fhw + 84.0, fc.y + fhh + 84.0)
		]
		for pi in range(pts.size()):
			var pp: Vector2 = pts[pi]
			if _grand_point_free(ctx, pp, 30.0):
				if (pi + int(fc.x)) % 2 == 0:
					palm_points.append(pp)
				else:
					tree_points.append(pp)
	for sk in skipped:
		var sr: Rect2 = sk["rect"]
		var spts: Array = [
			Vector2(sr.position.x + 46.0, sr.position.y + 46.0), Vector2(sr.end.x - 46.0, sr.position.y + 46.0),
			Vector2(sr.position.x + 46.0, sr.end.y - 46.0), Vector2(sr.end.x - 46.0, sr.end.y - 46.0)
		]
		for si in range(spts.size()):
			var sp0: Vector2 = spts[si]
			if _grand_point_free(ctx, sp0, 28.0):
				if si % 2 == 0:
					tree_points.append(sp0)
				else:
					palm_points.append(sp0)
	for bi in range(16):
		var brow2: int = bi / 4
		var bcol2: int = bi % 4
		var bx2: float = float(col_x[bcol2])
		var by2: float = float(row_y[brow2])
		var bw2: float = float(col_w[bcol2])
		var bh2: float = float(row_h[brow2])
		var cpts: Array = [Vector2(bx2 + 28.0, by2 + 28.0), Vector2(bx2 + bw2 - 28.0, by2 + 28.0), Vector2(bx2 + 28.0, by2 + bh2 - 28.0), Vector2(bx2 + bw2 - 28.0, by2 + bh2 - 28.0)]
		for ci in range(cpts.size()):
			var cp0: Vector2 = cpts[ci]
			if _grand_point_free(ctx, cp0, 26.0):
				if (ci + bi) % 2 == 0:
					tree_points.append(cp0)
				else:
					palm_points.append(cp0)
	if tree_points.size() > 52:
		tree_points.resize(52)
	if palm_points.size() > 46:
		palm_points.resize(46)
	var palms: Array = []
	for i in range(palm_points.size()):
		palms.append({"pos": palm_points[i], "scale": 0.9 + 0.15 * float(i % 3)})
	var trees: Array = []
	for i in range(tree_points.size()):
		trees.append({"pos": tree_points[i], "scale": 0.9 + 0.1 * float(i % 4)})
	var env_props: Array = [
		{"sheet": "checkpoint_booth", "key": "booth", "pos": Vector2(1700.0, 1985.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "checkpoint_booth", "key": "booth", "pos": Vector2(2700.0, 1975.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "signpost", "pos": Vector2(800.0, 960.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "signpost", "pos": Vector2(3700.0, 960.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "street_furniture", "key": "bus_stop", "pos": Vector2(1200.0, 1985.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "street_furniture", "key": "bus_stop", "pos": Vector2(3200.0, 1995.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "antenna_mast", "pos": Vector2(1850.0, 960.0), "scale": 0.45, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "sat_dish_pole", "pos": Vector2(1350.0, 990.0), "scale": 0.45, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "traffic_light_intact", "pos": Vector2(2190.0, 1990.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "traffic_light_damaged", "pos": Vector2(2400.0, 2010.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "traffic_light_intact", "pos": Vector2(825.0, 2200.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "traffic_light_damaged", "pos": Vector2(3705.0, 1985.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "traffic_controls", "key": "traffic_light_down", "pos": Vector2(2200.0, 3200.0), "scale": 0.5, "rot": 0.4},
		{"sheet": "street_clutter", "key": "trash_bags", "pos": Vector2(1400.0, 2140.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "street_clutter", "key": "bench", "pos": Vector2(1600.0, 2900.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "street_clutter", "key": "cart", "pos": Vector2(500.0, 2800.0), "scale": 0.5, "rot": 0.2},
		{"sheet": "street_clutter", "key": "gas_cylinder", "pos": Vector2(2400.0, 2400.0), "scale": 0.5, "rot": 0.0},
		{"sheet": "palms", "key": "palm_a", "pos": Vector2(1500.0, 2600.0), "scale": 0.5, "rot": 0.0}
	]
	var sector_labels: Array = [
		{"text": "CITADEL HEIGHTS", "pos": Vector2(524.0, 700.0)},
		{"text": "GRAND BAZAAR", "pos": Vector2(3000.0, 700.0)},
		{"text": "GARDEN QUARTER", "pos": Vector2(524.0, 3400.0)},
		{"text": "RIVERSIDE DEPOT", "pos": Vector2(3000.0, 3400.0)},
		{"text": "NORTH ROAD", "pos": Vector2(1000.0, 1008.0)},
		{"text": "SOUTH ROAD", "pos": Vector2(1000.0, 3228.0)},
		{"text": "WEST ROAD", "pos": Vector2(829.0, 1600.0)},
		{"text": "EAST ROAD", "pos": Vector2(3649.0, 1600.0)},
		{"text": "CITADEL GATE", "pos": Vector2(1600.0, 1990.0)},
		{"text": "US NEAR BANK", "pos": Vector2(2304.0, 2800.0)},
		{"text": "MAIN ROAD BRIDGE", "pos": Vector2(2304.0, 1970.0)},
		{"text": "NORTH FOOTBRIDGE", "pos": Vector2(2304.0, 968.0)},
		{"text": "SOUTH FORD", "pos": Vector2(2304.0, 3140.0)},
		{"text": "COLLAPSED BANK", "pos": Vector2(2304.0, 1420.0)},
		{"text": "INS FAR BANK", "pos": Vector2(2900.0, 2800.0)}
	]
	return {
		"id": GRAND_ID, "name": "GRAND CITADEL", "subtitle": "FOUR QUARTERS",
		"desc": map_desc(GRAND_ID), "width": ww, "height": hh, "capacity": 32, "big": true,
		"road_rect": main_road, "extra_roads": extra_roads,
		"us_spawn": Vector2(200.0, 2098.0), "ins_spawn": Vector2(4408.0, 2098.0),
		"us_supply": Vector2(170.0, 3960.0), "ins_supply": Vector2(4438.0, 3960.0),
		"us_supply_pool": 920, "ins_supply_pool": 800,
		"buildings": buildings_data, "covers": covers, "objectives": objectives,
		"us_spawn_anchors": us_anchors, "ins_spawn_anchors": ins_anchors,
		"us_spawn_points": us_spawn_points, "ins_spawn_points": ins_spawn_points,
		"us_vehicle_spawns": [
			{"kind": "mbt", "pos": Vector2(200.0, 2098.0), "facing": 0.0, "name": "Warhorse"},
			{"kind": "mrap", "pos": Vector2(340.0, 2053.0), "facing": 0.0, "name": "Cougar"},
			{"kind": "armored_car", "pos": Vector2(340.0, 2143.0), "facing": 0.0, "name": "Puma"},
			{"kind": "mrap", "pos": Vector2(1000.0, 2078.0), "facing": 0.0, "name": "Nomad"}
		],
		"ins_vehicle_spawns": [
			{"kind": "mrap", "pos": Vector2(4408.0, 2098.0), "facing": PI, "name": ""},
			{"kind": "mrap", "pos": Vector2(4264.0, 2053.0), "facing": PI, "name": ""},
			{"kind": "armored_car", "pos": Vector2(4264.0, 2143.0), "facing": PI, "name": ""}
		],
		"ins_extra_vehicle": {"kind": "technical_mg", "pos": Vector2(4050.0, 2078.0), "facing": PI, "name": ""},
		"us_mortar_pos": [Vector2(90.0, 3900.0), Vector2(112.0, 3912.0), Vector2(90.0, 3924.0)],
		"ins_mortar_pos": [Vector2(4518.0, 3900.0), Vector2(4496.0, 3912.0), Vector2(4518.0, 3924.0)],
		"hornet_pos": Vector2(4100.0, 2098.0), "fo_pos": Vector2(170.0, 3760.0),
		"palms": palms, "trees": trees, "env_props": env_props,
		"sector_labels": sector_labels, "ground_patches": patches,
		"river": {"center_x": 2304.0, "water": river_water_rect, "banks": [river_bank_w, river_bank_e], "corridor": river_corridor, "approaches": river_approaches},
		"crossings": crossing_defs,
		"river_nav_inf": river_nav_inf, "river_nav_tank": river_nav_tank,
		"ford_rects": [Rect2(2064.0, 3148.0, 480.0, 160.0)]
	}
