class_name CFMines
extends RefCounted
## Phase 3C mine, IED and engineer tuning. Values are for the 1280x720 map.

enum Kind { AV_MINE = 0, AP_IED = 1 }
enum Diff { EASY = 0, NORMAL = 1, HARD = 2 }

const KIND_AV: String = "av_mine"
const KIND_AP: String = "ap_ied"
const KIND_NAMES: Dictionary = {"av_mine": "ANTI-VEHICLE MINE", "ap_ied": "ANTI-PERSONNEL IED"}

# Engineer kits and placement.
const AV_MINES_PER_ENGINEER: int = 3
const IEDS_PER_ENGINEER: int = 3
const PLACE_RANGE: float = 68.0
const PLACE_COOLDOWN: float = 0.8
const MINE_MIN_SPACING: float = 18.0

# Detection and clearing.
const ENGINEER_DETECT_RADIUS: float = 96.0
const RECON_SPOT_RADIUS: float = 150.0
const ENGINEER_CLEAR_RADIUS: float = 36.0
const CLEAR_TIME: float = 2.0
const OBJECTIVE_RANGE: float = 70.0
const HINT_RADIUS: float = 112.0

# Anti-vehicle mine.
const AV_TRIGGER_RADIUS: float = 21.0
const AV_DAMAGE: float = 78.0
const AV_TRACK_DAMAGE: float = 34.0
const AV_ENGINE_DAMAGE: float = 20.0
const AV_BLAST_RADIUS: float = 46.0

# Anti-personnel IED.
const AP_TRIGGER_RADIUS: float = 14.0
const AP_DIRECT_DAMAGE: float = 75.0
const AP_BLAST_DAMAGE: float = 52.0
const AP_BLAST_RADIUS: float = 52.0

# Counterplay against known minefields.
const MINE_SLOW_RADIUS: float = 82.0
const MINE_SLOW_FACTOR: float = 0.55
const MINE_AVOID_RADIUS: float = 58.0
const MINE_AVOID_MARGIN: float = 34.0

## AI mine allowance per team and difficulty.
static func ai_mine_limit(diff: int) -> int:
	match diff:
		Diff.EASY: return 1
		Diff.HARD: return 5
	return 3

static func ai_clear_radius(diff: int) -> float:
	match diff:
		Diff.EASY: return 130.0
		Diff.HARD: return 360.0
	return 240.0

static func ai_first_place_delay(diff: int) -> float:
	match diff:
		Diff.EASY: return 7.0
		Diff.HARD: return 2.0
	return 4.0

static func ai_place_gap(diff: int) -> float:
	match diff:
		Diff.EASY: return 12.0
		Diff.HARD: return 4.0
	return 7.0

static func kind_name(kind: String) -> String:
	return String(KIND_NAMES.get(kind, "MINE"))

static func kind_short(kind: String) -> String:
	return "IED" if kind == KIND_AP else "AV MINE"
