class_name CFProjectile
extends RefCounted
## A real projectile with a path. Bullets, coax rounds, rockets and tank shells.

var id: int = 0
var team: int = 0
var owner_soldier_id: int = -1
var owner_unit_id: int = -1
var owner_vehicle_id: int = -1
var kind: String = "bullet"      # bullet | coax | rocket | shell
var weapon_id: String = "carbine"
var pos: Vector2 = Vector2.ZERO
var prev_pos: Vector2 = Vector2.ZERO
var dir: Vector2 = Vector2.RIGHT
var speed: float = 1000.0
var remaining: float = 400.0
var traveled: float = 0.0
var total_range: float = 400.0
var damage_min: float = 30.0
var damage_max: float = 45.0
var alive: bool = true
var near_miss_done: bool = false
var manual_fire: bool = false
var supp_power: float = 0.0
var path_id: int = 0
var target_vehicle_id: int = -1
var target_pos: Vector2 = Vector2.ZERO
var has_target_pos: bool = false
var top_attack: bool = false
var fire_and_forget: bool = false
var homing: bool = false
var module_override: String = ""
## True once this round has passed one thin wall. A second wall stops it.
var passed_wall: bool = false
## True when the round came through a wall, so its impact is quieter.
var quiet_impact: bool = false
