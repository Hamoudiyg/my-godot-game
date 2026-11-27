extends Node3D

@export var player_path: NodePath
@export var camera_path: NodePath = NodePath("Camera3D")

@export var mouse_sensitivity: float = 0.0025
@export var min_pitch_deg: float = -80.0
@export var max_pitch_deg: float = 80.0

@export var base_fov: float = 75.0
@export var sprint_fov: float = 86.0
@export var fov_lerp_speed: float = 10.0

@export var walk_bob_frequency: float = 8.0
@export var sprint_bob_frequency: float = 13.0
@export var walk_bob_amplitude: float = 0.04
@export var sprint_bob_amplitude: float = 0.08

var _player: CharacterBody3D
var _camera: Camera3D

var _current_state: String = "idle"
var _speed_ratio: float = 0.0
var _bob_time: float = 0.0
var _base_camera_pos: Vector3
var _shake_strength: float = 0.0

func _ready() -> void:
	if player_path != NodePath():
		_player = get_node_or_null(player_path) as CharacterBody3D
	if _player == null and get_parent() is CharacterBody3D:
		_player = get_parent() as CharacterBody3D

	_camera = get_node_or_null(camera_path) as Camera3D
	if _camera:
		_camera.fov = base_fov
		_base_camera_pos = _camera.position

	if _player and _player.has_signal("movement_state_changed"):
		_player.movement_state_changed.connect(on_movement_state_changed)

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var yaw_delta: float = -event.relative.x * mouse_sensitivity
		var pitch_delta: float = -event.relative.y * mouse_sensitivity

		if _player:
			_player.rotate_y(yaw_delta)
		else:
			rotate_y(yaw_delta)

		rotation.x = clamp(
			rotation.x + pitch_delta,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)

	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func on_movement_state_changed(state: String, speed_ratio: float) -> void:
	_current_state = state
	_speed_ratio = speed_ratio

func add_camera_shake(amount: float) -> void:
	_shake_strength = max(_shake_strength, amount)

func _process(delta: float) -> void:
	if _camera == null:
		return

	# 1. تغيير FOV بسلاسة حسب الركض
	var target_fov: float = sprint_fov if _current_state == "sprint" else base_fov
	_camera.fov = lerp(_camera.fov, target_fov, fov_lerp_speed * delta)

	# 2. حساب تمايل المشي/الركض (Head Bob)
	var bob_offset := Vector3.ZERO
	if _current_state in ["walk", "sprint"] and _speed_ratio > 0.05:
		var is_sprint: bool = _current_state == "sprint"
		var freq: float = sprint_bob_frequency if is_sprint else walk_bob_frequency
		var amp: float = sprint_bob_amplitude if is_sprint else walk_bob_amplitude

		_bob_time += delta * freq * clamp(_speed_ratio, 0.3, 1.2)
		bob_offset.y = sin(_bob_time * 2.0) * amp
		bob_offset.x = cos(_bob_time) * (amp * 0.5)
	else:
		_bob_time = lerp(_bob_time, 0.0, 6.0 * delta)

	# 3. اهتزاز الكاميرا (للتأثيرات أو الضربات)
	var shake_offset := Vector3.ZERO
	if _shake_strength > 0.001:
		shake_offset = Vector3(
			randf_range(-1.0, 1.0) * _shake_strength,
			randf_range(-1.0, 1.0) * _shake_strength,
			0.0
		)
		_shake_strength = lerp(_shake_strength, 0.0, 10.0 * delta)
	else:
		_shake_strength = 0.0

	var target_pos: Vector3 = _base_camera_pos + bob_offset + shake_offset
	_camera.position = _camera.position.lerp(target_pos, 14.0 * delta)
