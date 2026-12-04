class_name Worker
extends CharacterBody3D

signal destination_reached
signal destination_unreachable

@export var move_speed: float = 2.5
@export var test_target: Marker3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

var _is_moving: bool = false
var _target_initialized: bool = false

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	velocity.x = 0.0
	velocity.z = 0.0
	
	var map: RID = navigation_agent.get_navigation_map()
	
	if NavigationServer3D.map_get_iteration_id(map) != 0:
		if not _target_initialized and test_target != null:
			move_to(test_target.global_position)
			_target_initialized = true
			
		if _target_initialized:
			_update_navigation(delta)
			
	move_and_slide()

func move_to(destination: Vector3) -> void:
	navigation_agent.target_position = destination
	_is_moving = true
	
func _update_navigation(delta: float) -> void:
	if navigation_agent.is_navigation_finished():
		_finish_movement()
		return
		
	var next_position: Vector3 = navigation_agent.get_next_path_position()
	
	var direction: Vector3 = next_position - global_position
	direction.y = 0.0
	
	var distance: float = direction.length()
	var speed: float = minf(move_speed, distance / delta)
	
	direction = direction.normalized()
	
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	
func _finish_movement() -> void:
	_is_moving = false
	
	velocity.x = 0.0
	velocity.z = 0.0
	
	if navigation_agent.is_target_reached():
		destination_reached.emit()
	else:
		destination_unreachable.emit()
		
func _ready() -> void:
	destination_reached.connect(_on_destination_reached)
	destination_unreachable.connect(_on_destination_unreachable)

func _on_destination_reached() -> void:
	print(name, ": Cheguei ao destino!")

func _on_destination_unreachable() -> void:
	print(name, ": Nao consegui chegar ao destino!")
