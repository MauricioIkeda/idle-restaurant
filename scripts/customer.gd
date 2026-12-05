class_name RestaurantCustomer
extends Node3D
## One reusable customer slot with a short, unobstructed approach lane.

enum State { EMPTY, ENTERING, READY, WAITING, ASSIGNED, EATING, LEAVING }

@export var walk_speed: float = 1.8
@export var entrance_offset: Vector3 = Vector3(0.0, 0.0, 1.15)
@export var eating_time: float = 0.8

@onready var _label: Label3D = $OrderLabel
@onready var _model: MeshInstance3D = $Model

var _state: State = State.EMPTY
var _service_position: Vector3
var _entrance_position: Vector3
var _eat_remaining: float = 0.0


func _ready() -> void:
	_service_position = position
	_entrance_position = position + entrance_offset
	position = _entrance_position
	hide()


func is_empty() -> bool:
	return _state == State.EMPTY


func can_place_order() -> bool:
	return _state == State.READY


func get_state() -> State:
	return _state


func begin_visit() -> void:
	if not is_empty():
		return
	position = _entrance_position
	_state = State.ENTERING
	_label.text = "Chegando"
	show()


# Called exactly once per physics tick by the task manager.
# Returns true when this visit has fully ended.
func advance(delta: float) -> bool:
	match _state:
		State.ENTERING:
			if _walk_to(_service_position, delta):
				_state = State.READY
				_label.text = "Fazendo pedido"
		State.EATING:
			_eat_remaining -= delta
			if _eat_remaining <= 0.0:
				_state = State.LEAVING
				_label.text = "Até logo!"
		State.LEAVING:
			if _walk_to(_entrance_position, delta):
				_state = State.EMPTY
				hide()
				return true
	return false


func show_waiting(food: FoodData) -> void:
	if _state != State.READY and _state != State.ASSIGNED:
		return
	_state = State.WAITING
	_label.text = "%s\nAguardando" % food.food_name


func show_assigned(food: FoodData) -> void:
	if _state != State.WAITING:
		return
	_state = State.ASSIGNED
	_label.text = "%s\nEm preparo" % food.food_name


func show_served() -> void:
	if _state != State.ASSIGNED:
		return
	_state = State.EATING
	_eat_remaining = maxf(eating_time, 0.0)
	_label.text = "Servido!"


func _walk_to(target: Vector3, delta: float) -> bool:
	var direction: Vector3 = target - position
	if direction.length_squared() > 0.0001:
		rotation.y = atan2(-direction.x, -direction.z)
	position = position.move_toward(target, maxf(walk_speed, 0.1) * delta)
	# A subtle walking bounce; the root remains on the floor.
	_model.position.y = 0.55 + absf(sin(Time.get_ticks_msec() * 0.016)) * 0.045
	if position.distance_squared_to(target) <= 0.000001:
		position = target
		_model.position.y = 0.55
		return true
	return false
