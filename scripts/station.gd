class_name Station
extends Node3D

@export var food_data: FoodData
@export var station_material: Material

@onready var model: MeshInstance3D = $Model
@onready var interaction_point: Marker3D = $InteractivePoint

var _level: int = 1
var _max_level: int = 25
var _profit_growth: float = 1.08
var _production_multiplier: float = 1.0
var _label: Label3D
var _locked_material: StandardMaterial3D


func _ready() -> void:
	_locked_material = StandardMaterial3D.new()
	_locked_material.albedo_color = Color(0.48, 0.48, 0.48)
	_label = Label3D.new()
	_label.position = Vector3(0, 1.18, 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 32
	_label.pixel_size = 0.005
	_label.outline_size = 8
	add_child(_label)
	_refresh_visuals()


func configure_progression(level: int, max_level: int, profit_growth: float) -> void:
	_max_level = maxi(1, max_level)
	_profit_growth = maxf(1.0, profit_growth)
	set_level(level)


func set_level(level: int) -> void:
	_level = clampi(level, 0, _max_level)
	_refresh_visuals()


func get_level() -> int:
	return _level


func get_max_level() -> int:
	return _max_level


func is_unlocked() -> bool:
	return _level > 0


func get_sale_price() -> float:
	if not is_unlocked() or food_data == null:
		return 0.0
	var milestone: float = 1.0
	if _level >= 10:
		milestone *= 2.0
	if _level >= 25:
		milestone *= 2.0
	return snappedf(food_data.base_price * pow(_profit_growth, _level - 1) * milestone, 0.01)


func set_production_multiplier(multiplier: float) -> void:
	_production_multiplier = maxf(1.0, multiplier)


func get_production_time() -> float:
	if food_data == null:
		return 0.05
	return maxf(food_data.production_time / _production_multiplier, 0.05)


func get_interaction_position() -> Vector3:
	return interaction_point.global_position


func _refresh_visuals() -> void:
	if _label == null:
		return
	model.material_override = station_material if is_unlocked() else _locked_material
	var food_name: String = food_data.food_name if food_data != null else "Estação"
	_label.text = "%s | Nv. %d" % [food_name, _level] if is_unlocked() else "%s\nBloqueado" % food_name
