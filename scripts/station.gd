class_name Station
extends Node3D

@export var food_data: FoodData
@export var station_material: Material

@onready var model: MeshInstance3D = $Model
@onready var interaction_point: Marker3D = $InteractivePoint

func _ready() -> void:
	if station_material != null:
		model.material_override = station_material
	
	if food_data == null:
		return
	
	print("Food: ", food_data.food_name)
	print("Price: ", food_data.base_price)
	print("Production time: ", food_data.production_time)


func get_interaction_position() -> Vector3:
	return interaction_point.global_position
