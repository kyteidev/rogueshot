extends Camera2D

const SMOOTHNESS = 3
const SHAKE_FADE = 5.0
const ZOOM_SPEED_WEIGHT = 3.0

var shake_strength := 0.0

var look_offset := Vector2.ZERO
var look_target := Vector2.ZERO

var sm := StateManager
var om := OptionsManager
var rng := Random.rng

@onready var player: CharacterBody2D = $"../Player"


func _physics_process(delta: float) -> void:
	position = position.lerp(player.global_position, delta * SMOOTHNESS)

	look_offset = lerp(look_offset, look_target, 1.0 - exp(-ZOOM_SPEED_WEIGHT * delta))

	var shake := Vector2.ZERO
	if om.get_option("camera_shake") and shake_strength > 0:
		shake_strength = lerp(shake_strength, 0.0, SHAKE_FADE * delta)
		shake = _get_random_offset()

	offset = shake + look_offset


func apply_shake(amount: float) -> void:
	shake_strength += amount


func _get_random_offset() -> Vector2:
	return Vector2(
		rng.randf_range(-shake_strength, shake_strength),
		rng.randf_range(-shake_strength, shake_strength),
	)
