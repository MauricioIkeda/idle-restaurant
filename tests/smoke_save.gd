extends SceneTree
## Isolated save round-trip and recovery test.
## godot --headless --path . --script res://tests/smoke_save.gd

var _prefix: String


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_prefix = "user://test_save_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var scene: PackedScene = load("res://scenes/restaurants/restaurant.tscn") as PackedScene
	if scene == null:
		_fail("Restaurant scene could not load")
		return
	var first: Node = _open_restaurant(scene)
	var progression: RestaurantProgression = first.get_node("Progression") as RestaurantProgression
	var economy: RestaurantEconomy = first.get_node("Economy") as RestaurantEconomy

	# Synthetic credit is test-only; purchases exercise the real autosave path.
	economy.record_sale(5000.0)
	for i: int in range(4):
		if not progression.buy_station(0):
			_fail("Could not buy prerequisite levels")
			return
	if not progression.buy_station(1) or not progression.hire_worker() or not progression.add_customer():
		_fail("Could not buy unlocks")
		return
	var previous: Dictionary = progression.snapshot()
	if not progression.upgrade_production():
		_fail("Could not buy production upgrade")
		return
	var expected: Dictionary = progression.snapshot()
	var invalid: Dictionary = expected.duplicate(true)
	invalid["workers"] = 999
	if progression.validate_snapshot(invalid):
		_fail("Invalid capacity accepted")
		return
	invalid = expected.duplicate(true)
	invalid["station_levels"] = [1, 1, 0]
	if progression.validate_snapshot(invalid):
		_fail("Invalid unlock prerequisites accepted")
		return
	first.free()

	var second: Node = _open_restaurant(scene)
	progression = second.get_node("Progression") as RestaurantProgression
	var tasks: TaskManager = second.get_node("TaskManager") as TaskManager
	if not _same_progress(expected, progression.snapshot()) or tasks.get_active_worker_count() != 2 or tasks.get_active_customer_count() != 2:
		_fail("Round-trip or restored capacity mismatch")
		return
	if not is_equal_approx(progression.get_stations()[0].get_production_time(), 2.5):
		_fail("Production multiplier not restored")
		return
	second.free()

	# Damage only the newest checkpoint. The other slot must remain usable.
	var latest: int = _latest_slot()
	if latest < 0:
		_fail("Missing save checkpoints")
		return
	var damaged := FileAccess.open(_path(latest), FileAccess.WRITE)
	if damaged == null:
		_fail("Could not create damaged checkpoint fixture")
		return
	damaged.store_string("{incomplete")
	damaged.close()
	var third: Node = _open_restaurant(scene)
	progression = third.get_node("Progression") as RestaurantProgression
	if not _same_progress(previous, progression.snapshot()):
		_fail("Fallback checkpoint did not restore previous purchase")
		return

	# A future schema must not be overwritten by this version.
	var future := FileAccess.open(_path(latest), FileAccess.WRITE)
	if future == null:
		_fail("Could not create future-schema fixture")
		return
	future.store_string(JSON.stringify({"version": 99, "generation": 1000, "state": expected}))
	future.close()
	var store := RestaurantSaveStore.new(_prefix)
	store.load_latest(progression.validate_snapshot)
	if not store.is_blocked() or store.write_state(previous, progression.validate_snapshot):
		_fail("Future save was not protected")
		return
	third.free()
	_cleanup()
	print("PASS: purchases persisted, exact progress restored, invalid data rejected, backup recovered, newer schema protected")
	quit(0)


func _open_restaurant(scene: PackedScene) -> Node:
	var restaurant: Node = scene.instantiate()
	restaurant.set("save_prefix", _prefix)
	root.add_child(restaurant)
	return restaurant


func _same_progress(expected: Dictionary, actual: Dictionary) -> bool:
	for key: String in ["balance", "total_spent"]:
		if not is_equal_approx(float(expected[key]), float(actual[key])):
			return false
	for key: String in ["sales", "workers", "customers", "production_tier"]:
		if int(expected[key]) != int(actual[key]):
			return false
	return expected["station_levels"] == actual["station_levels"]


func _latest_slot() -> int:
	var latest: int = -1
	var generation: int = 0
	for slot: int in range(2):
		var file := FileAccess.open(_path(slot), FileAccess.READ)
		if file == null:
			continue
		var data: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if data is Dictionary and int(data.get("generation", 0)) > generation:
			generation = int(data["generation"])
			latest = slot
	return latest


func _path(slot: int) -> String:
	return "%s_%d.json" % [_prefix, slot]


func _cleanup() -> void:
	for slot: int in range(2):
		if FileAccess.file_exists(_path(slot)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_path(slot)))


func _fail(message: String) -> void:
	_cleanup()
	push_error("FAIL: " + message)
	quit(1)
