class_name Grenade
extends RigidBody2D

const SCALE = 0.5
const FRAG_PARTICLES = preload("res://scenes/particles/grenades/frag_explosion.tscn")
const SMOKE_PARTICLES = preload("res://scenes/particles/grenades/smoke_particles.tscn")

var data: GrenadeData

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	sprite.scale = Vector2.ONE * SCALE
	collision.scale = Vector2.ONE * SCALE


func throw(grenade_data: GrenadeData, velocity: Vector2, thrower: Character) -> void:
	AudioManager.play("grenade_throw", global_position, -10.0)

	data = grenade_data
	linear_velocity = velocity
	angular_velocity = signf(velocity.x) * 12.0
	add_collision_exception_with(thrower)

	await get_tree().create_timer(data.fuse_time, false).timeout
	explode()


func explode() -> void:
	if data.type == GrenadeData.Type.SMOKE:
		var smoke_particles: Node2D = SMOKE_PARTICLES.instantiate()
		smoke_particles.radius = data.blast_radius
		smoke_particles.duration = data.duration
		smoke_particles.global_position = global_position
		get_tree().root.add_child(smoke_particles)
		queue_free()
		return

	# frag grenade logic
	for body in get_tree().get_nodes_in_group("damageable"):
		var distance: float = global_position.distance_to(body.global_position)
		if distance <= data.blast_radius:
			# also check if anything is in the way
			# collision mask 6 is world nodes like walls and stuff
			# also character origin is at bottom, so add a small upwards offset for ray
			var ray := PhysicsRayQueryParameters2D.create(
				global_position,
				body.global_position + Vector2(0.0, -4.0),
				1 << 5,
			)
			var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
			if hit and hit.collider != body:
				continue

			var falloff: float = lerpf(1.0, 0.15, distance / data.blast_radius)
			body.take_damage(data.damage * falloff, global_position, false)

	var particles: Node2D = FRAG_PARTICLES.instantiate()
	particles.radius = data.blast_radius
	particles.shake_strength = data.camera_shake
	particles.global_position = global_position
	get_tree().root.add_child(particles)

	queue_free()
