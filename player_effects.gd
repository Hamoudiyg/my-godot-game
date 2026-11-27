extends Node3D

@export var vignette_shader_rect: ColorRect
@export var walk_step_interval: float = 0.5
@export var sprint_step_interval: float = 0.28

var _current_state: String = "idle"
var _speed_ratio: float = 0.0
var _step_timer: float = 0.0
var _effect_intensity: float = 0.0

func on_movement_state_changed(state: String, speed_ratio: float) -> void:
	_current_state = state
	_speed_ratio = speed_ratio

func _process(delta: float) -> void:
	var target_intensity := 0.0
	if _current_state == "sprint":
		target_intensity = 1.0
	elif _current_state == "walk":
		target_intensity = 0.35 * _speed_ratio

	_effect_intensity = lerp(_effect_intensity, target_intensity, 8.0 * delta)

	if vignette_shader_rect and vignette_shader_rect.material is ShaderMaterial:
		var mat := vignette_shader_rect.material as ShaderMaterial
		mat.set_shader_parameter("intensity", _effect_intensity)

	if _current_state in ["walk", "sprint"]:
		var interval := sprint_step_interval if _current_state == "sprint" else walk_step_interval
		_step_timer += delta
		if _step_timer >= interval:
			_step_timer = 0.0
			_trigger_step_effect()
	else:
		_step_timer = 0.0

func _trigger_step_effect() -> void:
	# هنا تشغّل صوت الخطوة أو نبضة تأثير محلية دون لمس كود الحركة
	pass
