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
	_show_sale_feedback(order)


func _on_economy_changed(balance: float, sales: int) -> void:
	_balance_label.text = "Moedas: %.2f" % balance
	_delivery_label.text = "Entregas: %d" % sales
	_purchase_hud.refresh()


func _on_queue_changed(waiting: int, active: int) -> void:
	_queue_label.text = "Pedidos: %d na fila | %d em andamento" % [waiting, active]


func _show_sale_feedback(order: RestaurantOrder) -> void:
	if not is_instance_valid(order.delivery_point):
		return
	var label := Label3D.new()
	label.text = "+%.2f" % order.sale_price
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.006
	label.outline_size = 10
	label.modulate = Color(1.0, 0.87, 0.25, 1.0)
	add_child(label)
	label.global_position = order.delivery_point.global_position + Vector3(0, 1.3, 0)
	var animation := label.create_tween().set_parallel(true)
	animation.tween_property(label, "global_position", label.global_position + Vector3(0, 1.2, 0), 0.9)
	animation.tween_property(label, "modulate:a", 0.0, 0.55).set_delay(0.35)
	animation.chain().tween_callback(label.queue_free)
