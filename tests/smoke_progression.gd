extends SceneTree
## godot --headless --path . --script res://tests/smoke_progression.gd

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/restaurants/restaurant.tscn") as PackedScene
	if scene == null:
		_fail("Restaurant could not be loaded")
		return
	var restaurant: Node = scene.instantiate()
	restaurant.set("persistence_enabled", false)
	root.add_child(restaurant)
	var progression: RestaurantProgression = restaurant.get_node("Progression") as RestaurantProgression
	var economy: RestaurantEconomy = restaurant.get_node("Economy") as RestaurantEconomy
	var tasks: TaskManager = restaurant.get_node("TaskManager") as TaskManager
	var stations: Array[Station] = progression.get_stations()
	if stations.size() != 3 or stations[0].get_level() != 1 or stations[1].is_unlocked() or stations[2].is_unlocked():
		_fail("Incorrect initial station levels")
		return
	if tasks.get_active_worker_count() != 1 or tasks.get_active_customer_count() != 1 or not is_equal_approx(economy.get_balance(), 6.0):
		_fail("Incorrect initial capacity or balance")
		return
	if progression.buy_station(0) or progression.buy_station(1) or progression.hire_worker() or progression.add_customer() or progression.upgrade_production():
		_fail("Unaffordable purchase succeeded")
		return
	for frame: int in range(1800):
		await physics_frame
		if economy.get_sales() > 0:
			break
	if economy.get_sales() != 1 or not is_equal_approx(economy.get_balance(), 12.0):
		_fail("First real lemonade sale did not credit six coins")
		return
	if not progression.buy_station(0) or stations[0].get_level() != 2 or not is_equal_approx(economy.get_balance(), 2.0) or not is_equal_approx(stations[0].get_sale_price(), 6.48):
		_fail("First level purchase or price scaling failed")
		return

	# Seed a sale only inside this test to exercise expensive purchase boundaries.
	economy.record_sale(20000.0)
	if progression.buy_station(1):
		_fail("Station prerequisite was bypassed")
		return
	for i: int in range(3):
		if not progression.buy_station(0):
			_fail("Could not reach prerequisite level")
			return
	if not progression.buy_station(1) or stations[1].get_level() != 1:
		_fail("Burger station unlock failed")
		return
	if progression.buy_station(2):
		_fail("Pizza prerequisite was bypassed")
		return
	for i: int in range(4):
		if not progression.buy_station(1):
			_fail("Could not reach burger prerequisite")
			return
	if not progression.buy_station(2) or stations[2].get_level() != 1:
		_fail("Pizza station unlock failed")
		return
	if not progression.hire_worker() or not progression.hire_worker() or progression.hire_worker() or tasks.get_active_worker_count() != 3:
		_fail("Worker capacity purchase or cap failed")
		return
	if not progression.add_customer() or not progression.add_customer() or progression.add_customer() or tasks.get_active_customer_count() != 3:
		_fail("Customer capacity purchase or cap failed")
		return
	if not progression.upgrade_production() or not progression.upgrade_production() or progression.upgrade_production():
		_fail("Production upgrade cap failed")
		return
	if not is_equal_approx(stations[0].get_production_time(), 1.25):
		_fail("Production upgrade not applied")
		return
	if not is_equal_approx(economy.get_balance() + economy.get_total_spent(), 20012.0):
		_fail("Purchase accounting mismatch")
		return
	print("PASS: real first sale, level pricing, unlock requirements, capacity limits and spending")
	quit(0)


func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
