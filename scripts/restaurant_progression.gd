class_name RestaurantProgression
extends Node
## Purchases and progression state; the balance Resource is never modified.

signal changed
@export var balance_config: RestaurantBalance

var _stations: Array[Station] = []
var _workers: Array[WorkerBrain] = []
var _economy: RestaurantEconomy
var _tasks: TaskManager
var _worker_count: int = 1
var _customer_count: int = 1
var _production_tier: int = 0
var _initialized: bool = false


func setup(stations: Array[Station], workers: Array[WorkerBrain], economy: RestaurantEconomy, tasks: TaskManager, customer_count: int, sandbox: bool = false) -> bool:
	if _initialized or balance_config == null or not balance_config.is_valid_for(stations.size(), workers.size(), customer_count):
		push_error("Invalid restaurant progression configuration")
		return false
	_stations = stations
	_workers = workers
	_economy = economy
	_tasks = tasks
	_worker_count = workers.size() if sandbox else 1
	_customer_count = customer_count if sandbox else 1
	for i: int in range(_stations.size()):
		var initial_level: int = 1 if i == 0 or sandbox else 0
		_stations[i].configure_progression(initial_level, balance_config.station_max_levels[i], balance_config.level_profit_growth)
	for i: int in range(_workers.size()):
		_set_worker_active(i, i < _worker_count)
	_initialized = true
	_economy.initialize(0.0 if sandbox else balance_config.starting_coins)
	changed.emit()
	return true


func station_cost(index: int) -> float:
	var station: Station = _stations[index]
	if not station.is_unlocked():
		return balance_config.station_unlock_costs[index]
	return ceilf(balance_config.station_level_costs[index] * pow(balance_config.level_price_growth, station.get_level() - 1))


func station_requirement_met(index: int) -> bool:
	return index == 0 or _stations[index - 1].get_level() >= balance_config.station_required_levels[index]


func can_buy_station(index: int) -> bool:
	if not _initialized or index < 0 or index >= _stations.size():
		return false
	var station: Station = _stations[index]
	if station.get_level() >= station.get_max_level():
		return false
	if not station.is_unlocked() and not station_requirement_met(index):
		return false
	return _economy.can_afford(station_cost(index))


func buy_station(index: int) -> bool:
	if not can_buy_station(index) or not _economy.try_spend(station_cost(index)):
		return false
	_stations[index].set_level(_stations[index].get_level() + 1)
	changed.emit()
	return true


func can_hire() -> bool:
	return _initialized and _worker_count < _workers.size() and _economy.can_afford(balance_config.worker_costs[_worker_count])


func hire_worker() -> bool:
	if not can_hire() or not _economy.try_spend(balance_config.worker_costs[_worker_count]):
		return false
	_set_worker_active(_worker_count, true)
	_worker_count += 1
	_tasks.set_capacity(_worker_count, _customer_count)
	changed.emit()
	return true


func can_add_customer() -> bool:
	return _initialized and _customer_count < balance_config.customer_costs.size() and _economy.can_afford(balance_config.customer_costs[_customer_count])


func add_customer() -> bool:
	if not can_add_customer() or not _economy.try_spend(balance_config.customer_costs[_customer_count]):
		return false
	_customer_count += 1
	_tasks.set_capacity(_worker_count, _customer_count)
	changed.emit()
	return true


func can_upgrade_production() -> bool:
	return _initialized and _production_tier < balance_config.production_upgrade_costs.size() and _economy.can_afford(balance_config.production_upgrade_costs[_production_tier])


func upgrade_production() -> bool:
	if not can_upgrade_production() or not _economy.try_spend(balance_config.production_upgrade_costs[_production_tier]):
		return false
	_production_tier += 1
	for station: Station in _stations:
		station.set_production_multiplier(pow(balance_config.production_upgrade_multiplier, _production_tier))
	changed.emit()
	return true


func get_stations() -> Array[Station]:
	return _stations.duplicate()


func get_worker_count() -> int:
	return _worker_count


func get_customer_count() -> int:
	return _customer_count


func get_production_tier() -> int:
	return _production_tier


func _set_worker_active(index: int, active: bool) -> void:
	var worker: Worker = _workers[index].get_parent() as Worker
	worker.stop_moving()
	worker.visible = active
	worker.navigation_agent.avoidance_enabled = active
	worker.collision_layer = 2 if active else 0
	worker.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
