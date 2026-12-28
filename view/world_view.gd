class_name CFWorldView
extends Node2D
## World-space camera and layer coordinator. Static layers cache themselves.

const GroundLayer = preload("res://view/ground_layer.gd")
const CoverLayer = preload("res://view/cover_layer.gd")
const BuildingLayer = preload("res://view/building_layer.gd")
const LabelLayer = preload("res://view/label_layer.gd")
const DynamicLayer = preload("res://view/dynamic_layer.gd")

var ground: Node2D
var building_layer: Node2D
var label_layer: Node2D
var cover_layer: Node2D
var dynamic_layer: Node2D

func _ready() -> void:
	ground = GroundLayer.new()
	ground.name = "GroundLayer"
	add_child(ground)
	building_layer = BuildingLayer.new()
	building_layer.name = "BuildingLayer"
	add_child(building_layer)
	cover_layer = CoverLayer.new()
	cover_layer.name = "CoverLayer"
	add_child(cover_layer)
	# Sector names ride above the roofs and above the cover props, under the units.
	label_layer = LabelLayer.new()
	label_layer.name = "LabelLayer"
	add_child(label_layer)
	dynamic_layer = DynamicLayer.new()
	dynamic_layer.name = "DynamicLayer"
	add_child(dynamic_layer)

func refresh(world: RefCounted, overlay: Dictionary, viewport_size: Vector2, cam_center: Vector2, zoom: float, anim_t: float) -> void:
	# Manual camera: world units -> logical viewport coordinates.
	position = viewport_size * 0.5 - cam_center * zoom
	scale = Vector2(zoom, zoom)
	ground.refresh(world)
	cover_layer.refresh(world)
	building_layer.refresh(world, int(overlay.get("selected_building_index", -1)))
	label_layer.refresh(world)
	dynamic_layer.set_data(world, overlay, anim_t)
