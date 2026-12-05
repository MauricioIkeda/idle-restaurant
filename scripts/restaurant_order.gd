class_name RestaurantOrder
extends RefCounted
## Runtime data for one customer order. Never modify FoodData to track progress.

var id: int
var slot: int
var station: Station
var delivery_point: Marker3D
var food: FoodData
var sale_price: float
var available_after: float = 0.0

func _init(order_id: int, customer_slot: int, source: Station, destination: Marker3D) -> void:
	id = order_id
	slot = customer_slot
	station = source
	delivery_point = destination
	food = source.food_data
	sale_price = food.base_price
