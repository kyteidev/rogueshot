extends Node2D

const BASE_RADIUS = 56.0
const BASE_AMOUNT = 140

const SMOKE_GROW_TIME = 1.2

var radius: float = BASE_RADIUS
var duration: float = 10.0

@onready var particles: CPUParticles2D = $CPUParticles2D


func _ready() -> void:
	var area_ratio: float = (radius / BASE_RADIUS) ** 2
	particles.amount = maxi(1, roundi(BASE_AMOUNT * area_ratio))
	particles.emission_sphere_radius = 4.0
	particles.emitting = true

	var tween := create_tween()
	tween.tween_property(particles, "emission_sphere_radius", radius, SMOKE_GROW_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(duration, false).timeout
	particles.emitting = false

	await get_tree().create_timer(particles.lifetime, false).timeout
	queue_free()
