class_name CFSupport
extends RefCounted
## Phase 3B support-weapon tuning. All values are for the 1280x720 Mansour Street map.

enum Diff { EASY = 0, NORMAL = 1, HARD = 2 }

const DIFF_NAMES: Array[String] = ["EASY", "NORMAL", "HARD"]

# On-map 3-man mortar team.
const MORTAR_MIN_RANGE: float = 140.0
const MORTAR_MAX_RANGE: float = 520.0
const MORTAR_SETUP_TIME: float = 2.0
const MORTAR_RELOAD_TIME: float = 3.2
const MORTAR_FLIGHT_SPEED: float = 160.0
const MORTAR_MIN_FLIGHT: float = 1.4
const MORTAR_MAX_FLIGHT: float = 3.8
const MORTAR_SCATTER: float = 13.0
const MORTAR_HE_RADIUS: float = 74.0
const MORTAR_HE_DAMAGE: float = 82.0
const MORTAR_SMOKE_RADIUS: float = 74.0
const MORTAR_SMOKE_LIFE: float = 11.5
const MORTAR_US_HE: int = 8
const MORTAR_US_SMOKE: int = 3
const MORTAR_INS_HE: int = 6
const MORTAR_INS_SMOKE: int = 2

# Off-board artillery fire mission.
const ARTY_CALL_DELAY: float = 4.2
const ARTY_COOLDOWN: float = 14.0
const ARTY_HE_SHOTS: int = 5
const ARTY_SMOKE_SHOTS: int = 3
const ARTY_SHOT_INTERVAL: float = 0.85
const ARTY_HE_RADIUS: float = 78.0
const ARTY_HE_DAMAGE: float = 88.0
const ARTY_SMOKE_RADIUS: float = 86.0
const ARTY_SMOKE_LIFE: float = 13.0
const ARTY_US_HE: int = 2
const ARTY_US_SMOKE: int = 1
const ARTY_INS_HE: int = 3
const ARTY_INS_SMOKE: int = 2
const WARN_LEAD: float = 1.7
const SMOKE_GRENADE_RADIUS: float = 66.0
const SMOKE_GRENADE_LIFE: float = 10.5
const SMOKE_GRENADE_RANGE: float = 185.0
const SMOKE_DRIFT: float = 3.2

# Ranging shots: first shells land off target, then walk in, then on target.
# With a spotter (line of sight to the target area) the ladder is tighter.
const HE_LADDER_SPOTTED: Array[float] = [74.0, 38.0, 7.0, 4.0, 3.0]
const HE_LADDER_UNSPOTTED: Array[float] = [98.0, 62.0, 26.0, 15.0, 9.0]
const SMOKE_LADDER_SPOTTED: Array[float] = [42.0, 7.0, 2.0]
const SMOKE_LADDER_UNSPOTTED: Array[float] = [64.0, 18.0, 8.0]

# Recon drone.
const DRONE_SPEED: float = 138.0
const DRONE_PATROL_RADIUS: float = 44.0
const DRONE_SPOT_RADIUS: float = 195.0
const DRONE_HP: float = 30.0
const DRONE_LIFE: float = 90.0
const DRONE_SHOOT_RANGE: float = 360.0
const DRONE_VEHICLE_RANGE: float = 430.0

# Air strike: one pass, long delay, allowed only when the mission permits it.
const AIR_CALL_DELAY: float = 7.0
const AIR_COOLDOWN: float = 30.0
const AIR_IMPACTS: int = 5
const AIR_IMPACT_RADIUS: float = 48.0
const AIR_IMPACT_DAMAGE: float = 60.0
const AIR_PASS_TIME: float = 2.4
const AIR_PASS_LENGTH: float = 1240.0
const AIR_US_BUDGET: int = 1

# AI support limits by difficulty. Higher difficulty calls more and smokes more.
static func ai_arty_limit(diff: int) -> int:
	match diff:
		Diff.EASY: return 1
		Diff.HARD: return 3
	return 2

static func ai_smoke_limit(diff: int) -> int:
	match diff:
		Diff.EASY: return 1
		Diff.HARD: return 2
	return 1

static func ai_mortar_shots(diff: int) -> int:
	match diff:
		Diff.EASY: return 2
		Diff.HARD: return 6
	return 4

static func ai_call_gap(diff: int) -> float:
	match diff:
		Diff.EASY: return 16.0
		Diff.HARD: return 7.0
	return 11.0

static func diff_name(diff: int) -> String:
	return DIFF_NAMES[clampi(diff, 0, 2)]
