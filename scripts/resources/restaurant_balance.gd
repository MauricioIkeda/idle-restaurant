class_name RestaurantBalance
extends Resource
## Tunable economy for the starter restaurant. Index 0 is the initial unlock.

@export var starting_coins: float = 6.0
@export var station_unlock_costs: Array[float] = [0.0, 100.0, 550.0]
@export var station_level_costs: Array[float] = [10.0, 35.0, 120.0]
@export var station_required_levels: Array[int] = [0, 5, 5]
@export var station_max_levels: Array[int] = [25, 25, 25]
@export var worker_costs: Array[float] = [0.0, 30.0, 180.0]
@export var customer_costs: Array[float] = [0.0, 13.0, 175.0]
@export var production_upgrade_costs: Array[float] = [75.0, 350.0]
@export var level_price_growth: float = 1.2
@export var level_profit_growth: float = 1.08
@export var production_upgrade_multiplier: float = 2.0

func is_valid_for(station_count: int, worker_count: int, customer_count: int) -> bool:
	if station_unlock_costs.size() != station_count or station_level_costs.size() != station_count or station_required_levels.size() != station_count or station_max_levels.size() != station_count:
		return false
	if worker_costs.size() != worker_count or customer_costs.size() != customer_count:
		return false
	if starting_coins < 0.0 or level_price_growth < 1.0 or level_profit_growth < 1.0 or production_upgrade_multiplier < 1.0:
		return false
	for values in [station_unlock_costs, station_level_costs, worker_costs, customer_costs, production_upgrade_costs]:
		for value: float in values:
			if not is_finite(value) or value < 0.0:
				return false
	for i: int in range(station_count):
		if station_max_levels[i] < 1 or station_required_levels[i] < 0:
			return false
		if i > 0 and station_required_levels[i] > station_max_levels[i - 1]:
			return false
	return true
