class_name Reticle
extends Node2D

enum Style {
	DEFAULT,
	CROSS,
	T_SHAPE,
	RED_DOT,
}

const ZOOM_MARGIN = 20.0 # px from edge for zoom to activate
const ZOOM_SPEED = 300.0

const STEPS: int = 128
const RECOIL_SPEED = 3.0
const GAP_RECOVERY_SPEED = 10.0

const BASE_COLOR = Color("ffffff")
const INEFFECTIVE_COLOR = Color("#ffb49e")
const USELESS_COLOR = Color("#ff2e8a")

const LINE_THICKNESS = 1.5

const LINE_LENGTH = 5.0
const DOT_LINE_GAP = 2.0

@export var player: CharacterBody2D
@export var camera: Camera2D

var sm := StateManager
var im := ItemManager
var rng := Random.rng
var tween: Tween

var look_target := Vector2.ZERO

var style := Style.DEFAULT
var reload_time := 0.0

# spread stuff idk
var gap: float = 0.0
var target_gap: float = 0.0

# recoil stuff
var recoil_offset := Vector2.ZERO
var recoil_velocity := Vector2.ZERO

var stiffness := 0.0
var damping := 0.0

@onready var ring: TextureProgressBar = $ReloadRing
@onready var weapon: Node2D = player.get_node("./Weapon")


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	ring.max_value = STEPS
	ring.position = -ring.texture_progress.get_size() / 2.0 # center reticle

	visible = true


func _process(delta: float) -> void:
	if sm.is_input_locked():
		visible = false
		_reset_zoom()
		return
	visible = true

	var spring_force: Vector2 = -stiffness * recoil_offset
	var damping_force: Vector2 = -damping * recoil_velocity

	recoil_velocity += (spring_force + damping_force) * delta
	recoil_offset += recoil_velocity * delta
	global_position = get_global_mouse_position() + recoil_offset

	if im.weapon_index != -1:
		var dist_to_weapon: float = global_position.distance_to(
			weapon.weapon_muzzle.global_position
		)
		target_gap = dist_to_weapon * tan(
			deg_to_rad(weapon.current_spread * weapon.get_spread_multiplier())
		)

		sm.reticle_distance = dist_to_weapon
	else:
		target_gap = 0.0
	gap = lerp(gap, target_gap, 1.0 - exp(-GAP_RECOVERY_SPEED * delta))

	queue_redraw()

	_update_look_target(delta)


func _draw() -> void:
	if sm.reloading:
		return

	var line_color: Color = BASE_COLOR
	if im.weapon_index != -1:
		if sm.reticle_distance >= sm.max_range:
			line_color = USELESS_COLOR
		elif sm.reticle_distance >= sm.effective_range:
			line_color = INEFFECTIVE_COLOR

	if not sm.ads:
		_draw_cross(line_color)
	else:
		match style:
			Style.DEFAULT:
				_draw_cross(line_color)
			Style.CROSS:
				_draw_cross(line_color)
				_draw_center_dot(Color.RED)
			Style.T_SHAPE:
				_draw_t_shape(line_color)
				_draw_center_dot(Color.RED)
			Style.RED_DOT:
				_draw_dot_brackets(line_color)
				_draw_center_dot(Color.RED)


func apply_recoil(weapon_rotation: float, h_recoil_amount: float, v_recoil_amount: float) -> void:
	var v_direction := Vector2(cos(weapon_rotation), sin(weapon_rotation))
	var h_direction := Vector2(-v_direction.y, v_direction.x)
	var impulse: Vector2 = (v_direction * v_recoil_amount) + (
		h_direction * rng.randf_range(-h_recoil_amount, h_recoil_amount)
	)

	recoil_velocity += impulse


func start_reload() -> void:
	# prevent duplicate reloads
	if tween and tween.is_running():
		return

	sm.reloading = true

	ring.visible = true
	ring.value = STEPS

	# smoothly fill up ring progress bar
	tween = create_tween()
	tween.tween_method(_set_ring, 0.0, 1.0, reload_time)
	tween.finished.connect(_finish_reload)


func cancel_reload() -> void:
	if tween:
		tween.kill()

		# fixes issue where ring and reticle is null when scene is initialized for some reason
		# KEEP INSIDE IF STATEMENT
		_finish_reload()


func _update_look_target(delta: float) -> void:
	# max magnification is 1.0 if optic doesnt have magnification
	if not sm.ads or not sm.optic_attached or sm.max_magnification == 1.0:
		_reset_zoom()
		return

	var viewport_size: Vector2 = get_viewport_rect().size
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()

	# which edge side the reticle is on
	var direction := Vector2.ZERO
	if mouse_pos.x <= ZOOM_MARGIN:
		direction.x = -1.0
	elif mouse_pos.x >= viewport_size.x - ZOOM_MARGIN:
		direction.x = 1.0
	if mouse_pos.y <= ZOOM_MARGIN:
		direction.y = -1.0
	elif mouse_pos.y >= viewport_size.y - ZOOM_MARGIN:
		direction.y = 1.0

	if direction != Vector2.ZERO:
		look_target += direction.normalized() * ZOOM_SPEED * delta

	var max_offset: Vector2 = viewport_size / 2.0 / camera.zoom
	look_target = look_target.clamp(-max_offset, max_offset)
	camera.look_target = look_target


func _strength_factor(value: float) -> float:
	var x: float = clamp((abs(value) - ZOOM_MARGIN) / (1.0 - ZOOM_MARGIN), 0.0, 1.0)
	return sign(value) * smoothstep(0.0, 1.0, x)


func _set_ring(tick: float) -> void:
	ring.value = tick * STEPS


func _finish_reload() -> void:
	ring.visible = false
	sm.reloading = false


func _reset_zoom() -> void:
	look_target = Vector2.ZERO
	camera.look_target = Vector2.ZERO


func _draw_center_dot(dot_color: Color) -> void:
	var rect_size: Vector2 = Vector2.ONE * LINE_THICKNESS
	var rect := Rect2(Vector2.ZERO - (rect_size / 2), rect_size)
	draw_rect(rect, dot_color)


func _draw_cross(line_color: Color) -> void:
	# top, bottom, left, right
	draw_line(Vector2(0.0, -gap), Vector2(0.0, -gap - LINE_LENGTH), line_color, LINE_THICKNESS)
	draw_line(Vector2(0.0, gap), Vector2(0.0, gap + LINE_LENGTH), line_color, LINE_THICKNESS)
	draw_line(Vector2(-gap, 0.0), Vector2(-gap - LINE_LENGTH, 0.0), line_color, LINE_THICKNESS)
	draw_line(Vector2(gap, 0.0), Vector2(gap + LINE_LENGTH, 0.0), line_color, LINE_THICKNESS)


func _draw_t_shape(line_color: Color) -> void:
	draw_line(Vector2(0.0, gap), Vector2(0.0, gap + LINE_LENGTH), line_color, LINE_THICKNESS)
	draw_line(Vector2(-gap, 0.0), Vector2(-gap - LINE_LENGTH, 0.0), line_color, LINE_THICKNESS)
	draw_line(Vector2(gap, 0.0), Vector2(gap + LINE_LENGTH, 0.0), line_color, LINE_THICKNESS)


func _draw_dot_brackets(line_color: Color) -> void:
	var origin: float = DOT_LINE_GAP + gap
	var dest: float = max(LINE_LENGTH / 2.0, origin)
	var tick_length := 2.0

	# left bracket
	draw_line(Vector2(-origin, -dest), Vector2(-origin, dest), line_color, LINE_THICKNESS)

	draw_line(
		Vector2(-origin, -dest),
		Vector2(-origin + tick_length, -dest),
		line_color,
		LINE_THICKNESS,
	)
	draw_line(
		Vector2(-origin, dest),
		Vector2(-origin + tick_length, dest),
		line_color,
		LINE_THICKNESS,
	)

	# right bracket
	draw_line(Vector2(origin, -dest), Vector2(origin, dest), line_color, LINE_THICKNESS)

	draw_line(
		Vector2(origin, -dest),
		Vector2(origin - tick_length, -dest),
		line_color,
		LINE_THICKNESS,
	)
	draw_line(
		Vector2(origin, dest),
		Vector2(origin - tick_length, dest),
		line_color,
		LINE_THICKNESS,
	)
