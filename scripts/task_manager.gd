class_name TaskManager
extends Node
## Owns the queue, customer slots and exclusive station reservations.

signal queue_changed(waiting: int, active: int)
signal sale_completed(order: RestaurantOrder)

@export var customer_return_delay: float = 1.5
@export var failed_order_delay: float = 2.0

var _stations: Array[Station] = []
var _workers: Array[WorkerBrain] = []
var _customers: Array[RestaurantCustomer] = []
var _delivery_points: Array[Marker3D] = []
var _pending: Array[RestaurantOrder] = []
var _assigned: Dictionary = {}
var _station_owner: Dictionary = {}
var _slot_busy: Array[bool] = []
var _slot_available_at: Array[float] = []
var _clock: float = 0.0
var _next_id: int = 1
var _configured: bool = false


func setup(stations: Array[Station], workers: Array[WorkerBrain], customers: Array[RestaurantCustomer], points: Array[Marker3D]) -> void:
	if _configured:
		return
	if stations.is_empty() or customers.size() != points.size():
		push_error("TaskManager: invalid restaurant configuration")
		return
	_stations = stations
	_workers = workers
	_customers = customers
	_delivery_points = points
	for brain: WorkerBrain in _workers:
		brain.order_completed.connect(_on_order_completed.bind(brain))
		brain.order_failed.connect(_on_order_failed.bind(brain))
	for i: int in range(_customers.size()):
		_slot_busy.append(false)
		_slot_available_at.append(float(i) * 0.25)
	_configured = true
	_emit_counts()


func _physics_process(delta: float) -> void:
	if not _configured:
		return
	_clock += delta
	for slot: int in range(_customers.size()):
		if not _slot_busy[slot] and _clock >= _slot_available_at[slot]:
			_enqueue_customer_order(slot)
	_dispatch()


func _enqueue_customer_order(slot: int) -> void:
	# Deterministic varied demand makes this prototype easy to test.
	var station: Station = _stations[(_next_id - 1 + int((_next_id - 1) / 4.0)) % _stations.size()]
	if not is_instance_valid(station) or station.food_data == null:
		_slot_available_at[slot] = _clock + 1.0
		return
	var order := RestaurantOrder.new(_next_id, slot, station, _delivery_points[slot])
	_next_id += 1
	_slot_busy[slot] = true
	_pending.append(order)
	_customers[slot].show_waiting(order.food)
	_emit_counts()


func _dispatch() -> void:
	for brain: WorkerBrain in _workers:
		if not is_instance_valid(brain) or not brain.can_accept_order():
			continue
		for i: int in range(_pending.size()):
			var order: RestaurantOrder = _pending[i]
			if order.available_after > _clock or _station_owner.has(order.station):
				continue
			# Reserve before starting the task. A station has at most one owner.
			_station_owner[order.station] = order.id
			_assigned[order.id] = brain
			if not brain.accept_order(order):
				_station_owner.erase(order.station)
				_assigned.erase(order.id)
				continue
			_pending.remove_at(i)
			_customers[order.slot].show_assigned(order.food)
			_emit_counts()
			break


func _on_order_completed(order: RestaurantOrder, brain: WorkerBrain) -> void:
	if not _release_assignment(order, brain):
		return
	_slot_busy[order.slot] = false
	_slot_available_at[order.slot] = _clock + customer_return_delay
	_customers[order.slot].show_served()
	sale_completed.emit(order)
	_emit_counts()


func _on_order_failed(order: RestaurantOrder, brain: WorkerBrain) -> void:
	if not _release_assignment(order, brain):
		return
	order.available_after = _clock + failed_order_delay
	_pending.append(order)
	_customers[order.slot].show_waiting(order.food)
	_emit_counts()


func _release_assignment(order: RestaurantOrder, brain: WorkerBrain) -> bool:
	if order == null or _assigned.get(order.id) != brain:
		return false
	_assigned.erase(order.id)
	if _station_owner.get(order.station) == order.id:
		_station_owner.erase(order.station)
	return true


func _emit_counts() -> void:
	queue_changed.emit(_pending.size(), _assigned.size())


func get_pending_count() -> int:
	return _pending.size()


func get_active_count() -> int:
	return _assigned.size()


func get_reserved_station_count() -> int:
	return _station_owner.size()
