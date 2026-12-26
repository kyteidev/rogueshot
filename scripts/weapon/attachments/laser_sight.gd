class_name LaserSight
extends Node2D

const COLLISION_MASK = 1
const FADE_STEPS = 32
const GLOW = 2.5

var start_pos: Vector2
var end_pos: Vector2
var hit := false
var data: LaserData
var fade_length: float

var ray := RayCast2D.new()


func _ready() -> void:
	top_level = true
	z_index = 1
	visible = false

	ray.enabled = false
	ray.collision_mask = COLLISION_MASK
	add_child(ray)


# draws the laser beam
func _draw() -> void:
	if not data:
		visible = false
		return

	var points := PackedVector2Array()
	var colors := PackedColorArray()

	for i in FADE_STEPS + 1:
		var point: Vector2 = start_pos.lerp(end_pos, float(i) / FADE_STEPS)
		points.append(point)
		colors.append(_glow(_alpha_at(point)))

	draw_polyline_colors(points, colors, 1.0)

	if hit:
		draw_rect(Rect2(end_pos - Vector2.ONE * 0.75, Vector2.ONE * 1.5), _glow(_alpha_at(end_pos)))


func update_beam(
	weapon_pivot: Vector2,
	laser_origin: Vector2,
	direction: Vector2,
	laser_data: LaserData,
	exclude: RID,
) -> void:
	ray.add_exception_rid(exclude)

	# hide laser if weapon pivot point is in a wall or something
	ray.global_position = weapon_pivot
	ray.target_position = laser_origin - weapon_pivot
	ray.force_raycast_update()
	if ray.is_colliding():
		visible = false
		return

	# laser stops at viewport boundaries, no need to render beyong that
	var length: float = minf(get_viewport_rect().size.length(), laser_data.max_range)
	fade_length = length

	ray.global_position = laser_origin
	ray.target_position = direction * length
	ray.force_raycast_update()

	start_pos = laser_origin
	hit = ray.is_colliding()
	end_pos = ray.get_collision_point() if hit else laser_origin + direction * length

	data = laser_data
	show()
	queue_redraw()


func _alpha_at(point: Vector2) -> float:
	if not data.falloff:
		return data.laser_alpha

	var offset: float = clampf(start_pos.distance_to(point) / fade_length, 0.0, 1.0)
	return data.laser_alpha * data.falloff.sample_baked(offset)


func _glow(alpha: float) -> Color:
	return Color(data.laser_color * GLOW, alpha)
