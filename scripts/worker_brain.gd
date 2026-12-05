class_name WorkerBrain
extends Node
## Executes one assigned order at a time. The TaskManager owns reservations.

signal order_completed(order: RestaurantOrder)
signal order_failed(order: RestaurantOrder)
signal state_changed(previous: int, current: int)

enum State {
	IDLE,
	MOVING_TO_STATION,
	PRODUCING,
	MOVING_TO_COUNTER,
	DELIVERING,
	RETRY_WAIT,
	PARKING,
}

@export var trip_timeout: float = 20.0
@export var delivery_time: float = 0.4
@export var retry_delay: float = 1.0

@onready var _worker: Worker = get_parent() as Worker
@onready var _timer: Timer = $ActionTimer
@onready var _status: Label3D = $"../StatusLabel"
@onready var _item: MeshInstance3D = $"../HandPoint/CarriedItem"
@onready var _progress: Label3D = $"../ProductionProgress"

var _state: State = State.IDLE
var _order: RestaurantOrder
var _idle_point: Marker3D
var _trip_elapsed: float = 0.0
var _idle_elapsed: float = 0.0
var _park_requested: bool = false
var _configured: bool = false


func _ready() -> void:
	_worker.destination_reached.connect(_on_destination_reached)
	_worker.destination_unreachable.connect(_on_destination_unreachable)
	_timer.timeout.connect(_on_action_timeout)
	_item.hide()
	_status.hide()
	_progress.hide()


func configure(idle_point: Marker3D) -> void:
	_idle_point = idle_point
	_configured = true
	_status.show()
	_set_state(State.IDLE)


func can_accept_order() -> bool:
	return _configured and _order == null and (_state == State.IDLE or _state == State.PARKING) and _worker.is_navigation_ready()


func accept_order(order: RestaurantOrder) -> bool:
	if not can_accept_order() or order == null or not is_instance_valid(order.station) or not is_instance_valid(order.delivery_point) or order.food == null:
		return false
	_worker.stop_moving()
	_order = order
	_park_requested = false
	_begin_trip(State.MOVING_TO_STATION, order.station.get_interaction_position())
	return true


func _physics_process(delta: float) -> void:
	if not _configured:
		return

	match _state:
		State.PRODUCING:
			_update_production_progress()
		State.IDLE:
			# Move away from the delivery area when no work is available.
			_idle_elapsed += delta
			if not _park_requested and _idle_elapsed >= 0.5 and is_instance_valid(_idle_point) and _worker.is_navigation_ready():
				_park_requested = true
				_begin_trip(State.PARKING, _idle_point.global_position)
		State.MOVING_TO_STATION, State.MOVING_TO_COUNTER, State.PARKING:
			_trip_elapsed += delta
			if _trip_elapsed >= trip_timeout:
				if _state == State.PARKING:
					_worker.stop_moving()
					_set_state(State.IDLE)
				else:
					_fail_order()


func _begin_trip(next_state: State, destination: Vector3) -> void:
	_trip_elapsed = 0.0
	_set_state(next_state)
	_worker.move_to(destination)


func _on_destination_reached() -> void:
	match _state:
		State.MOVING_TO_STATION:
			_set_state(State.PRODUCING)
			_timer.start(_order.station.get_production_time())
			_update_production_progress()
		State.MOVING_TO_COUNTER:
			_set_state(State.DELIVERING)
			_timer.start(maxf(delivery_time, 0.05))
		State.PARKING:
			_set_state(State.IDLE)


func _on_destination_unreachable() -> void:
	match _state:
		State.MOVING_TO_STATION, State.MOVING_TO_COUNTER:
			_fail_order()
		State.PARKING:
			_set_state(State.IDLE)


func _on_action_timeout() -> void:
	match _state:
		State.PRODUCING:
			if not is_instance_valid(_order.delivery_point):
				_fail_order()
				return
			_item.material_override = _order.station.station_material
			_item.show()
			_begin_trip(State.MOVING_TO_COUNTER, _order.delivery_point.global_position)
		State.DELIVERING:
			var delivered: RestaurantOrder = _order
			_order = null
			_item.hide()
			_set_state(State.IDLE)
			order_completed.emit(delivered)
		State.RETRY_WAIT:
			_set_state(State.IDLE)


func _fail_order() -> void:
	if _order == null:
		return
	_worker.stop_moving()
	_timer.stop()
	var failed: RestaurantOrder = _order
	_order = null
	_item.hide()
	_set_state(State.RETRY_WAIT)
	_timer.start(maxf(retry_delay, 0.05))
	order_failed.emit(failed)


func _set_state(next_state: State) -> void:
	var previous: State = _state
	_state = next_state
	_progress.visible = _state == State.PRODUCING

	var action: String = ""
	match _state:
		State.IDLE:
			_idle_elapsed = 0.0
			action = "Aguardando tarefa"
		State.MOVING_TO_STATION:
			action = "Indo preparar"
		State.PRODUCING:
			action = "Preparando"
		State.MOVING_TO_COUNTER:
			action = "Transportando"
		State.DELIVERING:
			action = "Entregando"
		State.RETRY_WAIT:
			action = "Recuperando"
		State.PARKING:
			action = "Voltando à espera"

	var food_name: String = ""
	if _order != null:
		food_name = _order.food.food_name + "\n"
	_status.text = food_name + action

	if previous != _state:
		state_changed.emit(previous, _state)


func _update_production_progress() -> void:
	var fraction: float = clampf(1.0 - _timer.time_left / maxf(_timer.wait_time, 0.05), 0.0, 1.0)
	var filled: int = clampi(floori(fraction * 10.0), 0, 10)
	_progress.text = "%s%s %d%%" % ["■".repeat(filled), "□".repeat(10 - filled), floori(fraction * 100.0)]
