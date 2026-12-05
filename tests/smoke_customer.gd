extends SceneTree
## godot --headless --path . --script res://tests/smoke_customer.gd
## Deterministic state-machine test, independent of worker navigation.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/characters/customer.tscn") as PackedScene
	if scene == null:
		_fail("Customer scene could not be loaded")
		return
	var customer: RestaurantCustomer = scene.instantiate() as RestaurantCustomer
	customer.position = Vector3(0.0, 0.0, 3.35)
	root.add_child(customer)
	var food := FoodData.new()
	food.food_name = "Limonada"

	if not customer.is_empty() or customer.visible or customer.can_place_order():
		_fail("Customer must start outside the restaurant")
		return
	customer.begin_visit()
	customer.begin_visit()
	if customer.get_state() != RestaurantCustomer.State.ENTERING or customer.can_place_order() or not customer.visible:
		_fail("Customer may not order before arriving")
		return

	for i: int in range(120):
		customer.advance(1.0 / 60.0)
		if customer.can_place_order():
			break
	if not customer.can_place_order() or not is_equal_approx(customer.position.z, 3.35):
		_fail("Customer did not reach the service position")
		return

	customer.show_waiting(food)
	customer.begin_visit()
	if customer.get_state() != RestaurantCustomer.State.WAITING or customer.can_place_order():
		_fail("Duplicate visit or premature repeat order")
		return
	customer.show_assigned(food)
	customer.show_waiting(food)
	if customer.get_state() != RestaurantCustomer.State.WAITING:
		_fail("Failed order did not return to waiting")
		return
	customer.show_assigned(food)
	customer.show_served()
	customer.show_served()
	if customer.get_state() != RestaurantCustomer.State.EATING:
		_fail("Customer did not enter consumption state")
		return

	var departures: int = 0
	for i: int in range(180):
		if customer.advance(1.0 / 60.0):
			departures += 1
	if departures != 1 or not customer.is_empty() or customer.visible:
		_fail("Visit did not end exactly once")
		return
	customer.begin_visit()
	if customer.get_state() != RestaurantCustomer.State.ENTERING:
		_fail("Customer slot could not be reused")
		return
	print("PASS: arrival, unique order, retry, consumption, departure and slot reuse")
	quit(0)


func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)
