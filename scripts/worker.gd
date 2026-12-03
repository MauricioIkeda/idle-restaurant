class_name Worker
extends CharacterBody3D

@export var move_speed: float = 2.5
@export var teste_target: Marker3D

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	velocity.x = 0.0
	velocity.z = 0.0
	
	if teste_target != null:
		var direction: Vector3 = (teste_target.global_position - global_position)

		direction.y = 0.0
		
		var distance: float = direction.length()
		
		if distance > 0.05:
			direction = direction.normalized()
			
			var speed: float = minf(move_speed, distance / delta)
		
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		
	move_and_slide()
