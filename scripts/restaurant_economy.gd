class_name RestaurantEconomy
extends Node
## Tracks the local economy; the save store persists its committed state.

signal changed(balance: float, sales: int)

var _balance: float = 0.0
var _sales: int = 0
var _total_spent: float = 0.0

func initialize(starting_coins: float) -> void:
	_balance = maxf(starting_coins, 0.0)
	_sales = 0
	_total_spent = 0.0
	changed.emit(_balance, _sales)

func can_afford(cost: float) -> bool:
	return is_finite(cost) and cost >= 0.0 and _balance >= cost

func try_spend(cost: float) -> bool:
	if not can_afford(cost):
		return false
	_balance -= cost
	_total_spent += cost
	changed.emit(_balance, _sales)
	return true

func get_total_spent() -> float:
	return _total_spent

func record_sale(price: float) -> void:
	if not is_finite(price) or price < 0.0:
		push_warning("Invalid sale price")
		return
	_balance += price
	_sales += 1
	changed.emit(_balance, _sales)

func get_balance() -> float:
	return _balance

func get_sales() -> int:
	return _sales


func restore_totals(balance: float, sales: int, spent: float) -> void:
	# Called only by progression during startup, after full save validation.
	_balance = balance
	_sales = sales
	_total_spent = spent
	changed.emit(_balance, _sales)
