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
var _active_workers: int = 0
var _active_customers: int = 0


func setup(stations: Array[Station], workers: Array[WorkerBrain], customers: Array[RestaurantCustomer], points: Array[Marker3D], initial_workers: int = 1, initial_customers: int = 1) -> void:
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
	set_capacity(initial_workers, initial_customers)
	_emit_counts()


func _physics_process(delta: float) -> void:
	if not _configured:
		return
	_clock += delta
	for slot: int in range(_active_customers):
		var customer: RestaurantCustomer = _customers[slot]
		if customer.advance(delta):
			_slot_available_at[slot] = _clock + customer_return_delay
		if _slot_busy[slot] or _clock < _slot_available_at[slot]:
			continue
		if customer.is_empty():
			customer.begin_visit()
		elif customer.can_place_order():
			_enqueue_customer_order(slot)
	_dispatch()


func _enqueue_customer_order(slot: int) -> void:
	if _slot_busy[slot] or not _customers[slot].can_place_order():
		return
	# Deterministic varied demand makes this prototype easy to test.
	var unlocked: Array[Station] = []
	for candidate: Station in _stations:
		if is_instance_valid(candidate) and candidate.is_unlocked() and candidate.food_data != null:
			unlocked.append(candidate)
	if unlocked.is_empty():
		_slot_available_at[slot] = _clock + 1.0
		return
	var station: Station = unlocked[(_next_id - 1 + floori(float(_next_id - 1) / 4.0)) % unlocked.size()]
	var order := RestaurantOrder.new(_next_id, slot, station, _delivery_points[slot])
	_next_id += 1
	_slot_busy[slot] = true
	_pending.append(order)
	_customers[slot].show_waiting(order.food)
	_emit_counts()


func _dispatch() -> void:
	for index: int in range(_active_workers):
		var brain: WorkerBrain = _workers[index]
		if not is_instance_valid(brain) or not brain.can_accept_order():
			continue
		for i: int in range(_pending.size()):
			var order: RestaurantOrder = _pending[i]
			if order.available_after > _clock or _station_owner.has(order.station) or not order.station.is_unlocked():
				continue
			# Reserve before starting the task. A station has at most one owner.
			_station_owner[order.station] = order.id
			_assigned[order.id] = brain
			order.sale_price = order.station.get_sale_price()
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


func set_capacity(workers: int, customers: int) -> void:
	# Capacity is monotonic for the lifetime of this restaurant.
	_active_workers = clampi(workers, _active_workers, _workers.size())
	_active_customers = clampi(customers, _active_customers, _customers.size())
	for i: int in range(_customers.size()):
		if i >= _active_customers:
			_customers[i].hide()


func get_active_worker_count() -> int:
	return _active_workers


func get_active_customer_count() -> int:
	return _active_customers
