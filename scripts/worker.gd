class_name Worker
extends CharacterBody3D

signal destination_reached
signal destination_unreachable

@export var move_speed: float = 2.5
@export var rotation_speed: float = 10.0
@export var test_target: Marker3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

var _is_moving: bool = false
var _target_initialized: bool = false
var _waiting_for_avoidance: bool = false


func _ready() -> void:
	destination_reached.connect(_on_destination_reached)
	destination_unreachable.connect(_on_destination_unreachable)

	navigation_agent.velocity_computed.connect(
		_on_velocity_computed
	)

	navigation_agent.max_speed = move_speed


func _physics_process(delta: float) -> void:
	_waiting_for_avoidance = false

	if not is_on_floor():
		velocity += get_gravity() * delta

	velocity.x = 0.0
	velocity.z = 0.0

	if is_navigation_ready():
		if not _target_initialized and test_target != null:
			move_to(test_target.global_position)
			_target_initialized = true

		if _is_moving:
			_update_navigation(delta)

		if navigation_agent.avoidance_enabled:
			_waiting_for_avoidance = _is_moving

			navigation_agent.velocity = Vector3(
				velocity.x,
				0.0,
				velocity.z
			)

			if _waiting_for_avoidance:
				return

	_apply_movement()


# Public movement interface

func is_navigation_ready() -> bool:
	var map: RID = navigation_agent.get_navigation_map()
	return map.is_valid() and NavigationServer3D.map_get_iteration_id(map) != 0

func move_to(destination: Vector3) -> void:
	navigation_agent.target_position = destination
	_is_moving = true


func stop_moving() -> void:
	_is_moving = false

	velocity.x = 0.0
	velocity.z = 0.0

	navigation_agent.velocity = Vector3.ZERO


func is_moving() -> bool:
	return _is_moving


# Navigation

func _update_navigation(delta: float) -> void:
	if navigation_agent.is_navigation_finished():
		_finish_movement()
		return

	var next_position: Vector3 = (
		navigation_agent.get_next_path_position()
	)

	var direction: Vector3 = next_position - global_position
	direction.y = 0.0

	var distance: float = direction.length()
	var speed: float = minf(move_speed, distance / delta)

	direction = direction.normalized()

	velocity.x = direction.x * speed
	velocity.z = direction.z * speed


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	if not _waiting_for_avoidance:
		return

	_waiting_for_avoidance = false

	if _is_moving:
		velocity.x = safe_velocity.x
		velocity.z = safe_velocity.z
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	_apply_movement()


# Physical movement

func _apply_movement() -> void:
	move_and_slide()

	if _is_moving:
		_update_rotation(
			get_physics_process_delta_time()
		)


func _update_rotation(delta: float) -> void:
	var direction: Vector3 = get_real_velocity()
	direction.y = 0.0

	if direction.length_squared() < 0.01:
		return

	var target_angle: float = atan2(
		-direction.x,
		-direction.z
	)

	var weight: float = 1.0 - exp(
		-rotation_speed * delta
	)

	rotation.y = lerp_angle(
		rotation.y,
		target_angle,
		weight
	)


# Movement events

func _finish_movement() -> void:
	stop_moving()

	if navigation_agent.is_target_reached():
		destination_reached.emit()
	else:
		destination_unreachable.emit()


func _on_destination_reached() -> void:
	if test_target != null:
		print(name, ": Cheguei ao destino!")


func _on_destination_unreachable() -> void:
	if test_target != null:
		print(name, ": Nao consegui chegar ao destino!")
