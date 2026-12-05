extends Node3D
## Composes restaurant services and forwards their events to the HUD.

@export var sandbox_mode: bool = false

@onready var _world: Node3D = $NavigationRegion3D/World
@onready var _tasks: TaskManager = $TaskManager
@onready var _economy: RestaurantEconomy = $Economy
@onready var _progression: RestaurantProgression = $Progression
@onready var _purchase_hud: ProgressionHUD = $HUD/ProgressionPanel
@onready var _delivery_label: Label = $HUD/DeliveryCount
@onready var _balance_label: Label = $HUD/Balance
@onready var _queue_label: Label = $HUD/QueueCount


func _ready() -> void:
	var stations: Array[Station] = [
		_world.get_node("Station") as Station,
		_world.get_node("Station2") as Station,
		_world.get_node("Station3") as Station,
	]
	var workers: Array[WorkerBrain] = [
		_world.get_node("Worker/Brain") as WorkerBrain,
		_world.get_node("Worker2/Brain") as WorkerBrain,
		_world.get_node("Worker3/Brain") as WorkerBrain,
	]
	var customers: Array[RestaurantCustomer] = [
		_world.get_node("Customer") as RestaurantCustomer,
		_world.get_node("Customer2") as RestaurantCustomer,
		_world.get_node("Customer3") as RestaurantCustomer,
	]
	var points: Array[Marker3D] = [
		_world.get_node("DeliveryPoint") as Marker3D,
		_world.get_node("DeliveryPoint2") as Marker3D,
		_world.get_node("DeliveryPoint3") as Marker3D,
	]
	var idle_points: Array[Marker3D] = [
		_world.get_node("IdlePoint") as Marker3D,
		_world.get_node("IdlePoint2") as Marker3D,
		_world.get_node("IdlePoint3") as Marker3D,
	]
	for i: int in range(workers.size()):
		workers[i].configure(idle_points[i])

	if not _progression.setup(stations, workers, _economy, _tasks, customers.size(), sandbox_mode):
		return
	_purchase_hud.setup(_progression)
	_progression.changed.connect(_purchase_hud.refresh)
	_tasks.sale_completed.connect(_on_sale_completed)
	_tasks.queue_changed.connect(_on_queue_changed)
	_economy.changed.connect(_on_economy_changed)
	_on_economy_changed(_economy.get_balance(), _economy.get_sales())
	_tasks.setup(stations, workers, customers, points, _progression.get_worker_count(), _progression.get_customer_count())


func _on_sale_completed(order: RestaurantOrder) -> void:
	_economy.record_sale(order.sale_price)


func _on_economy_changed(balance: float, sales: int) -> void:
	_balance_label.text = "Moedas: %.2f" % balance
	_delivery_label.text = "Entregas: %d" % sales
	_purchase_hud.refresh()


func _on_queue_changed(waiting: int, active: int) -> void:
	_queue_label.text = "Pedidos: %d na fila | %d em andamento" % [waiting, active]
