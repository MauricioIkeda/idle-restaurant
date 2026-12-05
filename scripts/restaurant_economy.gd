class_name RestaurantEconomy
extends Node
## In-memory economy. Persistence and large-number support come later.

signal changed(balance: float, sales: int)

var _balance: float = 0.0
var _sales: int = 0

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
