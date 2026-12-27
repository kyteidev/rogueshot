extends Node2D

const BASE_RADIUS = 48.0
const SHAKE_DURATION = 0.2

const FLASH_DURATION = 0.03
const LIGHT_FADE_DURATION = 0.08

var radius: float
var shake_strength: float

@onready var flash: Sprite2D = $Flash
@onready var light: PointLight2D = $Light


func _ready() -> void:
	scale = Vector2.ONE * (radius / BASE_RADIUS)
	for particle in get_children():
		if particle is CPUParticles2D:
			particle.emitting = true

	get_tree().create_timer(FLASH_DURATION).timeout.connect(flash.hide)
	create_tween().tween_property(light, "energy", 0.0, LIGHT_FADE_DURATION)

	_camera_shake()

	get_tree().create_timer(2.5).timeout.connect(queue_free)

	AudioManager.play("grenade_frag_explosion", global_position, 6.0)


func _camera_shake() -> void:
	var camera: Camera2D = get_tree().get_first_node_in_group("player_camera")
	if camera:
		camera.apply_shake(shake_strength)
