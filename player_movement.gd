extends CharacterBody3D

signal movement_state_changed(state: String, speed_ratio: float)

@export var walk_speed: float = 4.5
@export var sprint_speed: float = 8.0
@export var acceleration: float = 12.0
@export var gravity: float = 9.8

var current_state: String = "idle"

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var is_moving := direction.length() > 0.01
	var is_sprinting := is_moving and Input.is_action_pressed("sprint")
	var target_speed := sprint_speed if is_sprinting else walk_speed

	var target_vx := direction.x * target_speed if is_moving else 0.0
	var target_vz := direction.z * target_speed if is_moving else 0.0

	velocity.x = lerp(velocity.x, target_vx, acceleration * delta)
	velocity.z = lerp(velocity.z, target_vz, acceleration * delta)

	move_and_slide()

	var new_state := "idle"
	if is_moving:
		new_state = "sprint" if is_sprinting else "walk"

	var speed_ratio: float = clamp(Vector2(velocity.x, velocity.z).length() / sprint_speed, 0.0, 1.0)
	if new_state != current_state or new_state != "idle":
		current_state = new_state
		movement_state_changed.emit(current_state, speed_ratio)
