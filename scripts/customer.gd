class_name RestaurantCustomer
extends Node3D
## Visual customer slot. The task manager owns the order and its lifecycle.

@onready var _label: Label3D = $OrderLabel

func show_waiting(food: FoodData) -> void:
	show()
	_label.text = "%s\nAguardando" % food.food_name

func show_assigned(food: FoodData) -> void:
	_label.text = "%s\nEm preparo" % food.food_name

func show_served() -> void:
	_label.text = "Servido!"
