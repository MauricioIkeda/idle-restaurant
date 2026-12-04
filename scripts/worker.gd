class_name Worker
extends CharacterBody3D

@export var move_speed: float = 2.5
@export var test_target: Marker3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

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
	
func _update_navigation(delta: float) -> void:
	if navigation_agent.is_navigation_finished():
		return
		
	var next_position: Vector3 = navigation_agent.get_next_path_position()
	
	var direction: Vector3 = next_position - global_position
	direction.y = 0.0
	
	var distance: float = direction.length()
	var speed: float = minf(move_speed, distance / delta)
	
	direction = direction.normalized()
	
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
