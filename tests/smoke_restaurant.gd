extends SceneTree
## Run after editor import:
## godot --headless --path . --script res://tests/smoke_restaurant.gd

var _ids: Dictionary = {}
var _expected_balance: float = 0.0
var _duplicate_sale: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/restaurants/restaurant.tscn") as PackedScene
	if scene == null:
		_fail("Restaurant scene could not be loaded")
		return
	var restaurant: Node = scene.instantiate()
	restaurant.set("sandbox_mode", true)
	root.add_child(restaurant)
	var tasks: TaskManager = restaurant.get_node("TaskManager") as TaskManager
	var economy: RestaurantEconomy = restaurant.get_node("Economy") as RestaurantEconomy
	tasks.sale_completed.connect(_observe_sale)

	# At the default 60 Hz this allows 60 seconds of simulation.
	for frame: int in range(3600):
		await physics_frame
		var active: int = tasks.get_active_count()
		if active != tasks.get_reserved_station_count():
			_fail("Active orders and station reservations diverged")
			return
		if active + tasks.get_pending_count() > 3:
			_fail("More orders than customer slots")
			return
		if _duplicate_sale:
			_fail("Order was sold more than once")
			return
		if economy.get_sales() != _ids.size() or not is_equal_approx(economy.get_balance(), _expected_balance):
			_fail("Economy does not match completed orders")
			return
		if economy.get_sales() >= 6:
			print("PASS: %d unique deliveries, balance %.2f" % [economy.get_sales(), economy.get_balance()])
			quit(0)
			return

	_fail("Timed out before six completed deliveries")


func _observe_sale(order: RestaurantOrder) -> void:
	if _ids.has(order.id):
		_duplicate_sale = true
		return
	_ids[order.id] = true
	_expected_balance += order.sale_price


func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
