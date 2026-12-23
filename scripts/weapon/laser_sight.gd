class_name LaserSight
extends Node2D

const COLLISION_MASK = 1

var start: Vector2
var end: Vector2
var hit := false
var data: LaserData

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
		return

	draw_line(start, end, Color(data.laser_color, data.laser_alpha), 1.0)
	if hit:
		draw_rect(Rect2(end - Vector2.ONE * 0.75, Vector2.ONE * 1.5), data.laser_color)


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
	var length: float = get_viewport_rect().size.length()

	ray.global_position = laser_origin
	ray.target_position = direction * length
	ray.force_raycast_update()

	start = laser_origin
	hit = ray.is_colliding()
	end = ray.get_collision_point() if hit else laser_origin + direction * length

	data = laser_data
	show()
	queue_redraw()
