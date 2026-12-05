class_name ProgressionHUD
extends Control
## Generates a compact, responsive purchase panel without owning game state.

var _progression: RestaurantProgression
var _station_buttons: Array[Button] = []
var _hire: Button
var _customer: Button
var _speed: Button


func setup(progression: RestaurantProgression) -> void:
	_progression = progression
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 12.0
	panel.offset_right = -12.0
	panel.offset_top = -246.0
	panel.offset_bottom = -12.0
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	margin.add_child(rows)
	var title := Label.new()
	title.text = "Melhore seu restaurante"
	title.add_theme_font_size_override("font_size", 26)
	rows.add_child(title)
	var stations := HBoxContainer.new()
	stations.add_theme_constant_override("separation", 6)
	rows.add_child(stations)
	for i: int in range(progression.get_stations().size()):
		var button: Button = _make_button(stations)
		button.pressed.connect(_buy_station.bind(i))
		_station_buttons.append(button)
	var upgrades := HBoxContainer.new()
	upgrades.add_theme_constant_override("separation", 6)
	rows.add_child(upgrades)
	_customer = _make_button(upgrades)
	_hire = _make_button(upgrades)
	_speed = _make_button(upgrades)
	_customer.pressed.connect(_add_customer)
	_hire.pressed.connect(_hire_worker)
	_speed.pressed.connect(_upgrade_speed)
	refresh()


func refresh() -> void:
	if _progression == null:
		return
	var stations: Array[Station] = _progression.get_stations()
	var config: RestaurantBalance = _progression.balance_config
	for i: int in range(stations.size()):
		var station: Station = stations[i]
		var button: Button = _station_buttons[i]
		var food_name: String = station.food_data.food_name
		if station.get_level() >= station.get_max_level():
			button.text = "%s | Nv. %d\nMáximo" % [food_name, station.get_level()]
		elif not station.is_unlocked():
			if _progression.station_requirement_met(i):
				button.text = "%s\nAbrir: %.0f" % [food_name, _progression.station_cost(i)]
			else:
				button.text = "%s\nExige Nv. %d anterior" % [food_name, config.station_required_levels[i]]
		else:
			button.text = "%s | Nv. %d\nMelhorar: %.0f" % [food_name, station.get_level(), _progression.station_cost(i)]
		button.disabled = not _progression.can_buy_station(i)
	var workers: int = _progression.get_worker_count()
	var customers: int = _progression.get_customer_count()
	var tier: int = _progression.get_production_tier()
	_hire.text = "Equipe: %d/%d\nContratar: %.0f" % [workers, config.worker_costs.size(), config.worker_costs[workers]] if workers < config.worker_costs.size() else "Equipe completa"
	_customer.text = "Clientes: %d/%d\nAdicionar: %.0f" % [customers, config.customer_costs.size(), config.customer_costs[customers]] if customers < config.customer_costs.size() else "Lotação máxima"
	_speed.text = "Produção x%.0f\nMelhorar: %.0f" % [pow(config.production_upgrade_multiplier, tier), config.production_upgrade_costs[tier]] if tier < config.production_upgrade_costs.size() else "Produção x%.0f\nMáximo" % pow(config.production_upgrade_multiplier, tier)
	_hire.disabled = not _progression.can_hire()
	_customer.disabled = not _progression.can_add_customer()
	_speed.disabled = not _progression.can_upgrade_production()


func _make_button(parent: Control) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 72)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(button)
	return button


func _buy_station(index: int) -> void:
	_progression.buy_station(index)


func _add_customer() -> void:
	_progression.add_customer()


func _hire_worker() -> void:
	_progression.hire_worker()


func _upgrade_speed() -> void:
	_progression.upgrade_production()
