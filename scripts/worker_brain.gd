class_name WorkerBrain
extends Node
## Controls a worker's behavior without implementing its locomotion.

signal food_delivered(food: FoodData)
signal state_changed(previous: int, current: int)

enum State {
	IDLE,
	MOVING_TO_STATION,
	PRODUCING,
	MOVING_TO_COUNTER,
	DELIVERING,
	RETRY_WAIT,
}

@export var trip_timeout: float = 20.0
@export var delivery_time: float = 0.4
@export var retry_delay: float = 1.0

@onready var _worker: Worker = get_parent() as Worker
@onready var _timer: Timer = $ActionTimer
@onready var _status: Label3D = $"../StatusLabel"
@onready var _item: MeshInstance3D = $"../HandPoint/CarriedItem"

var _state: State = State.IDLE
var _station: Station
var _delivery_point: Marker3D
var _trip_elapsed: float = 0.0
var _carried_food: FoodData


func _ready() -> void:
	_worker.destination_reached.connect(_on_destination_reached)
	_worker.destination_unreachable.connect(_on_destination_unreachable)
	_timer.timeout.connect(_on_action_timeout)
	_item.hide()
	_status.hide()


func configure(station: Station, delivery_point: Marker3D) -> void:
	_timer.stop()
	_worker.stop_moving()
	_station = station
	_delivery_point = delivery_point
	_carried_food = null
	_item.hide()
	_status.show()
	_set_state(State.IDLE)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_station) or not is_instance_valid(_delivery_point):
		return
	if _station.food_data == null:
		return

	match _state:
		State.IDLE:
			if _worker.is_navigation_ready():
				_begin_trip(State.MOVING_TO_STATION, _station.get_interaction_position())
		State.MOVING_TO_STATION, State.MOVING_TO_COUNTER:
			_trip_elapsed += delta
			if _trip_elapsed >= trip_timeout:
				_retry_trip()


func _begin_trip(next_state: State, destination: Vector3) -> void:
	_trip_elapsed = 0.0
	_set_state(next_state)
	_worker.move_to(destination)


func _on_destination_reached() -> void:
	match _state:
		State.MOVING_TO_STATION:
			_set_state(State.PRODUCING)
			_timer.start(maxf(_station.food_data.production_time, 0.05))
		State.MOVING_TO_COUNTER:
			_set_state(State.DELIVERING)
			_timer.start(maxf(delivery_time, 0.05))


func _on_destination_unreachable() -> void:
	if _state == State.MOVING_TO_STATION or _state == State.MOVING_TO_COUNTER:
		_retry_trip()


func _on_action_timeout() -> void:
	match _state:
		State.PRODUCING:
			_carried_food = _station.food_data
			_item.material_override = _station.station_material
			_item.show()
			_begin_trip(State.MOVING_TO_COUNTER, _delivery_point.global_position)
		State.DELIVERING:
			var delivered_food: FoodData = _carried_food
			_carried_food = null
			_item.hide()
			_set_state(State.IDLE)
			if delivered_food != null:
				food_delivered.emit(delivered_food)
		State.RETRY_WAIT:
			_set_state(State.IDLE)


func _retry_trip() -> void:
	_worker.stop_moving()
	_timer.stop()
	# The prototype discards an undelivered item and restarts the cycle.
	_carried_food = null
	_item.hide()
	_set_state(State.RETRY_WAIT)
	_timer.start(maxf(retry_delay, 0.05))


func _set_state(next_state: State) -> void:
	var previous: State = _state
	_state = next_state

	var action: String = ""
	match _state:
		State.IDLE:
			action = "Aguardando"
		State.MOVING_TO_STATION:
			action = "Indo preparar"
		State.PRODUCING:
			action = "Preparando"
		State.MOVING_TO_COUNTER:
			action = "Transportando"
		State.DELIVERING:
			action = "Entregando"
		State.RETRY_WAIT:
			action = "Tentando novamente"

	var food_name: String = ""
	if is_instance_valid(_station) and _station.food_data != null:
		food_name = _station.food_data.food_name + "\n"
	_status.text = food_name + action

	if previous != _state:
		state_changed.emit(previous, _state)
