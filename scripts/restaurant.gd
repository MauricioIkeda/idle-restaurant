extends Node3D
## Wires the prototype's fixed worker assignments and observes deliveries.

@onready var _delivery_label: Label = $HUD/DeliveryCount

var _delivery_count: int = 0


func _ready() -> void:
	_assign($NavigationRegion3D/World/Worker as Worker, $NavigationRegion3D/World/Station2 as Station, $NavigationRegion3D/World/DeliveryPoint as Marker3D)
	_assign($NavigationRegion3D/World/Worker2 as Worker, $NavigationRegion3D/World/Station as Station, $NavigationRegion3D/World/DeliveryPoint2 as Marker3D)
	_assign($NavigationRegion3D/World/Worker3 as Worker, $NavigationRegion3D/World/Station3 as Station, $NavigationRegion3D/World/DeliveryPoint3 as Marker3D)
	_update_delivery_label()


func _assign(worker: Worker, station: Station, point: Marker3D) -> void:
	var brain: WorkerBrain = worker.get_node("Brain") as WorkerBrain
	brain.food_delivered.connect(_on_food_delivered)
	brain.configure(station, point)


func _on_food_delivered(_food: FoodData) -> void:
	_delivery_count += 1
	_update_delivery_label()


func _update_delivery_label() -> void:
	_delivery_label.text = "Entregas: %d" % _delivery_count
