extends Character

enum State {
	IDLE,
	PATROL,
	INVESTIGATE,
	ALERT,
	RETURN,
	CHASE,
	SEARCH,
	ATTACK,
	RETREAT,
	DEAD,
}

const DAMAGE_COLOR = Color("ff0000")
const PARTIAL_DAMAGE_COLOR = Color(2.0, 2.0, 2.0)

const BULLET_SCALE = 0.2

const SMOKE_PARTICLES = preload("res://scenes/particles/muzzle_smoke.tscn")
const SPARK_PARTICLES = preload("res://scenes/particles/muzzle_sparks.tscn")

const STATUS_CONTAINER_CENTER_X = -20.0

const HEAD_POS_X = -6.0
const HEAD_POS_Y = -7.0
const HEAD_WIDTH = 12.0
const HEAD_HEIGHT = -7.0

const BODY_POS_X = -6.0
const BODY_POS_Y = 0.0
const BODY_WIDTH = 12.0
const BODY_HEIGHT = -14.0

const ANIM_REF_SPEED = 65.0
const ANIM_MIN_SCALE = 0.4
const ANIM_MAX_SCALE = 2.0
const ANIM_EXP = 0.34

const MAX_HEALTH = 100.0

const BASE_SPEED = 80.0
const RUN_SPEED = BASE_SPEED * 1.5
const PATROL_SPEED = 30.0
const JUMP_VELOCITY = -180.0

const DAMAGE_FLASH_DELAY = 0.04

const PATROL_WEAPON_TILT = 15.0
const WEAPON_ROTATION_SPEED = 10.0

const MAX_HEAT = 1.0
const SMOKE_BASE_ALPHA = 0.8
const SMOKE_FADE_SPEED = 6.0

const INV_DELAY = 1.0
const INV_MIN_MOVE_DIST = 20.0

const ALERT_DELAY = 0.3

const CHASE_DELAY = 3.5

const RETURN_DELAY = 3.5
const RETURN_DELAY_LONG = 8.0

const TURN_DELAY = 0.4

const ATTACK_DELAY = 0.7
const ATTACK_MAX_POS_DIFF = 180.0

const GRENADE_Y_TOLERANCE = 8.0

const HEADSHOT_MULTIPLIER = 2.0
const PARTIAL_DMG_MULTIPLIER = 0.5

const MAG_FADE_DURATION = 0.3
const MAG_MOVE_AMOUNT = 3.0

# walk particles
const PARTICLE_MAX_VEL = RUN_SPEED

@export var weapon_data: ItemData
@export var mag_data: ItemData
@export var ammo_data: ItemData

@export_group("Scenes")
@export var bullet_scene: PackedScene
@export var casing_scene: PackedScene
@export var muzzle_flash_scene: PackedScene

var state := State.PATROL
var target: CharacterBody2D = null
var threats: Array[Node2D] = []
var died := false

var health: float = MAX_HEALTH
var direction: int = 1
var speed := 0.0

var is_detecting := false
var is_aggroing := false
var in_aggro_area := false

var known_target_pos: Vector2
var bullet_origin_pos: Vector2
var in_los := false

# timers
var turn_time := 0.0

# weapon stuff
var kick_offset := 0.0
var desired_weapon_rotation: float = deg_to_rad(PATROL_WEAPON_TILT)

var muzzle_flash: Node2D
var smoke: CPUParticles2D
var heat := 0.0

# weapon stats
var weapon_ammo: int
var weapon_max_ammo: int
var weapon_damage: float
var weapon_fire_rate: float
var weapon_spread: float
var weapon_kick: float
var weapon_kick_recovery: float
var weapon_reload_time: float
var weapon_heat_per_shot: float
var weapon_cooling_rate: float
var weapon_effective_range: float
var weapon_max_range: float

var flipped: bool
var was_airborne := false

var mag_orig_pos: Vector2
var mag_anim_tween: Tween

# index 0: question mark, index 1: exclamation mark
var status_icons := [
	preload("res://assets/sprites/ui/icons/question mark.png"),
	preload("res://assets/sprites/ui/icons/exclamation mark.png"),
]

var sm := StateManager
var im := ItemManager
var om := OptionsManager
var rng := Random.rng

@onready var anim: AnimatedSprite2D = $AnimSprite

@onready var weapon: Node2D = $Weapon
@onready var weapon_sprite: Sprite2D = %"OZ-2"
@onready var weapon_muzzle: Marker2D = %"OZ-2"/Muzzle
@onready var weapon_ejection: Marker2D = %"OZ-2"/Ejection
@onready var weapon_mag: Sprite2D = %"OZ-2"/Magazine
@onready var weapon_los_ray: RayCast2D = $Weapon/WeaponLOSRay
@onready var weapon_shoot_timer: Timer = $Weapon/WeaponShootTimer
@onready var weapon_reload_timer: Timer = $Weapon/WeaponReloadTimer

@onready var status_container: VBoxContainer = $StatusContainer
@onready var status_icon: TextureRect = %StatusIcon
@onready var status_label: Label = %StatusLabel

@onready var wall_ray: RayCast2D = $WallRay
@onready var high_wall_ray: RayCast2D = $HighWallRay
@onready var ledge_ray: RayCast2D = $LedgeRay
@onready var los_ray: RayCast2D = $LOSRay

@onready var state_timer: Timer = $StateTimer

@onready var patrol_pos: Vector2 = global_position
@onready var weapon_rest_pos: Vector2 = weapon.position

@onready var weapon_muzzle_orig_pos: Vector2 = weapon_muzzle.position
@onready var weapon_ejection_orig_pos: Vector2 = weapon_ejection.position

@onready var walk_particles: GPUParticles2D = %WalkParticles
@onready var tilemap_ground: TileMapLayer = get_tree().get_first_node_in_group(
	"unique_tilemap_ground"
)


func _ready() -> void:
	# retrieve weapon stats and set them to the variables
	var stats: WeaponStats = weapon_data.type_data.weapon_stats
	weapon_damage = stats.damage
	weapon_max_ammo = stats.mag_size
	weapon_ammo = weapon_max_ammo
	weapon_fire_rate = stats.fire_rate

	sm.enemy_damage = weapon_damage

	# instantiate muzzle flash and smoke particles
	muzzle_flash = muzzle_flash_scene.instantiate()
	weapon.add_child(muzzle_flash)

	if om.get_option("particles"):
		smoke = SMOKE_PARTICLES.instantiate()
		weapon.add_child(smoke)

	# duplicate data
	weapon_data = weapon_data.duplicate(true)
	mag_data = mag_data.duplicate(true)
	ammo_data = ammo_data.duplicate(true)

	weapon_data.type_data.mag_attached = true

	# randomize starting weapon durability
	weapon_data.durability *= rng.randf_range(0.25, 0.75)
	mag_data.durability *= rng.randf_range(0.25, 0.75)

	walk_particles.amount = PARTICLE_AMOUNT_FAST

	# set weapon stats
	var weapon_stats: WeaponStats = weapon_data.type_data.weapon_stats
	weapon_spread = weapon_stats.hipfire_spread
	weapon_kick = weapon_stats.kick
	weapon_kick_recovery = weapon_stats.kick_recovery
	weapon_reload_time = weapon_stats.reload_time
	weapon_heat_per_shot = weapon_stats.heat
	weapon_cooling_rate = weapon_stats.cooling_rate
	weapon_effective_range = weapon_stats.effective_range
	weapon_max_range = weapon_stats.max_range

	anim.frame_changed.connect(on_anim_sprite_frame_changed.bind(anim, ["01", "02", "03"]))

	mag_orig_pos = weapon_mag.position

	weapon_sprite.data = weapon_data
	weapon_sprite.set_loaded(true)


func _process(_delta: float) -> void:
	# flip weapon if necessary
	flipped = direction < 0

	weapon_sprite.flip_v = flipped
	weapon_muzzle.position.y = -weapon_muzzle_orig_pos.y if flipped else weapon_muzzle_orig_pos.y
	weapon_ejection.position.y = -weapon_ejection_orig_pos.y if flipped else weapon_ejection_orig_pos.y
	weapon_mag.position.y = -mag_orig_pos.y if flipped else mag_orig_pos.y
	weapon_mag.flip_v = flipped


func _physics_process(delta: float) -> void:
	if was_airborne and is_on_floor():
		AudioManager.play("character_land", global_position)

	if is_on_floor():
		was_airborne = false

	# gravity
	if not is_on_floor():
		velocity.y += get_custom_gravity(velocity) * delta
		was_airborne = true

	_check_awareness()

	# rotate weapon smoothly
	weapon.rotation = lerp_angle(
		weapon.rotation,
		desired_weapon_rotation,
		1.0 - exp(-WEAPON_ROTATION_SPEED * delta),
	)

	# weapon kick
	kick_offset = move_toward(kick_offset, 0.0, weapon_kick_recovery * delta)
	weapon.position = weapon_rest_pos + kick_offset * Vector2.from_angle(weapon.rotation)

	# muzzle smoke logic
	heat = max(heat - weapon_cooling_rate * delta, 0.0)
	if om.get_option("particles"):
		smoke.emitting = true if heat > 0.0 else false

		smoke.modulate.a = lerp(
			smoke.modulate.a,
			smoothstep(0.0, SMOKE_BASE_ALPHA, heat),
			1.0 - exp(-SMOKE_FADE_SPEED * delta),
		)

	# make enemy retreat if threat enters detection area
	if _get_nearest_threat():
		_change_state(State.RETREAT)

	match state:
		State.IDLE:
			_state_idle()
		State.PATROL:
			_state_patrol()
		State.INVESTIGATE:
			_state_investigate()
		State.ALERT:
			_state_alert()
		State.RETURN:
			_state_return()
		State.CHASE:
			_state_chase()
		State.SEARCH:
			_state_search()
		State.ATTACK:
			_state_attack(delta)
		State.RETREAT:
			_state_retreat()
		State.DEAD:
			_state_dead(delta)

	# calculate x velocity
	var accel: float
	if direction == 0: # apply friction when not moving
		accel = GROUND_FRICTION if is_on_floor() else AIR_FRICTION
	else:
		accel = GROUND_ACCEL if is_on_floor() else AIR_ACCEL

		# makes turns faster
		if velocity.x != 0 and sign(velocity.x) != sign(direction):
			accel *= TURN_MULTIPLIER

	if state != State.DEAD:
		velocity.x = move_toward(velocity.x, direction * speed, accel * delta)

	move_and_slide()

	_walk_particles()


func take_damage(damage: float, hit_pos: Vector2, check_cursor := true) -> void:
	if state == State.DEAD:
		return

	AudioManager.play("character_hurt", global_position) # maybe change this sound later

	if state != State.ATTACK and state != State.CHASE:
		# delay changing state to end of frame so that bullet origin pos is correct
		(func() -> void:
			_change_state(State.ALERT)).call_deferred()

	var multiplier := 1.0
	var reticle_pos: Vector2 = get_local_mouse_position()

	# check if bullet hits enemy head
	if hit_pos.y <= global_position.y + HEAD_POS_Y:
		# check if cursor is on enemy head
		if check_cursor:
			if HEAD_POS_X <= reticle_pos.x and reticle_pos.x <= HEAD_POS_X + HEAD_WIDTH:
				if HEAD_POS_Y >= reticle_pos.y and reticle_pos.y >= HEAD_POS_Y + HEAD_HEIGHT:
					multiplier *= HEADSHOT_MULTIPLIER

	# check if reticle is not on body
	# split into variables because otherwise the if statement is too long lol
	var not_in_body_x: bool = (
		BODY_POS_X >= reticle_pos.x or reticle_pos.x >= BODY_POS_X + BODY_WIDTH
	)
	var not_in_body_y: bool = (
		BODY_POS_Y <= reticle_pos.y or reticle_pos.y <= BODY_POS_Y + BODY_HEIGHT
	)
	var tween := create_tween()
	if check_cursor and (not_in_body_x or not_in_body_y):
		multiplier *= PARTIAL_DMG_MULTIPLIER

		# flash white instead of red if only partial damage is applied
		tween.tween_property(anim, "modulate", PARTIAL_DAMAGE_COLOR, DAMAGE_FLASH_DELAY)
	else:
		# flash red if taking damage
		tween.tween_property(anim, "modulate", DAMAGE_COLOR, DAMAGE_FLASH_DELAY)
	tween.tween_property(anim, "modulate", Color("ffffff"), DAMAGE_FLASH_DELAY)

	health -= damage * multiplier

	if health <= 0:
		_change_state(State.DEAD)
		status_icon.visible = false

		# make enemy red when dead
		tween.tween_property(anim, "modulate", DAMAGE_COLOR, DAMAGE_FLASH_DELAY)


func set_target_pos(pos: Vector2) -> void:
	bullet_origin_pos = pos


func _set_run_anim(move_speed: float) -> void:
	anim.speed_scale = clamp(
		(move_speed / ANIM_REF_SPEED) ** ANIM_EXP,
		ANIM_MIN_SCALE,
		ANIM_MAX_SCALE,
	)
	anim.play("run")


func _change_state(new_state: State, long_delay := false) -> void:
	# make sure state is not changed to same state again
	if state == State.DEAD or state == new_state:
		return

	if state == State.RETREAT and new_state != State.DEAD and not threats.size() == 0:
		return

	state = new_state
	_enter_state(new_state, long_delay)


func _enter_state(new_state: State, long_delay: bool) -> void:
	match new_state:
		State.PATROL:
			speed = PATROL_SPEED

		State.INVESTIGATE, State.ALERT, State.ATTACK:
			# stop for a while when entering these states
			anim.play("idle")
			speed = 0.0

			status_icon.texture = status_icons[1] if state == State.ATTACK else status_icons[0]
			status_icon.play_anim()

			var pos_diff: float = global_position.x - known_target_pos.x

			match new_state:
				State.ATTACK:
					state_timer.start(ATTACK_DELAY)
					status_icon.can_fade = true
				State.INVESTIGATE:
					state_timer.start(INV_DELAY)
				State.ALERT:
					state_timer.start(ALERT_DELAY)

					pos_diff = global_position.x - bullet_origin_pos.x

			direction = 1 if pos_diff < 0 else -1
			_point_toward(direction)
		State.CHASE:
			if long_delay:
				state_timer.start(CHASE_DELAY)
			else:
				state_timer.stop()

		State.RETURN:
			speed = 0.0
			state_timer.start(RETURN_DELAY if not long_delay else RETURN_DELAY_LONG)

			if high_wall_ray.is_colliding():
				direction *= -1
				_point_toward(direction)


func _check_awareness() -> void:
	in_los = false

	# make sure enemy is not dead and player is detected
	if state == State.DEAD or not is_detecting or not target:
		return

	# get player los target pos and cast ray if enemy faces player
	# abs(poss_diff) > 3.0 prevents enemy losing sight if target jumps over enemy
	var target_pos: Vector2 = target.get_node("LOSTarget").global_position
	var pos_diff: float = global_position.x - target_pos.x
	if state != State.ATTACK and sign(pos_diff) == sign(direction) and abs(pos_diff) > 3.0:
		return

	los_ray.look_at(target_pos)
	los_ray.force_raycast_update()

	# make sure enemy has line of sight to player
	var ray_target: Object = los_ray.get_collider()
	if ray_target and ray_target.is_in_group("player"):
		# update known target position if still in line of sight
		known_target_pos = target_pos
		in_los = true

		if state != State.CHASE and state != State.ALERT and state != State.RETREAT:
			_change_state(State.ATTACK if is_aggroing else State.INVESTIGATE)
	else:
		in_los = false


func _state_idle() -> void:
	anim.play("idle")
	anim.speed_scale = 1.0


func _state_patrol() -> void:
	_set_run_anim(PATROL_SPEED)

	# flip necessary values
	if is_on_floor() and (wall_ray.is_colliding() or not ledge_ray.is_colliding()):
		direction *= -1
	_point_toward(direction)
	speed = PATROL_SPEED

	# tilt weapon
	# directly set weapon rotation because when enemy flips direction,
	# weapon should instantly flip too
	desired_weapon_rotation = deg_to_rad(
		PATROL_WEAPON_TILT if direction > 0 else 180.0 - PATROL_WEAPON_TILT
	)
	weapon.rotation = desired_weapon_rotation


func _state_investigate() -> void:
	if state_timer.is_stopped():
		# move towards known target position
		# known target position only updates when it is in detection area
		var pos_diff: float = _move_to(known_target_pos, BASE_SPEED, true)
		if pos_diff == 0.0:
			_change_state(State.RETURN)


func _state_alert() -> void:
	# alert state is same as investigate, but enemy will aggro on detection area entered
	if state_timer.is_stopped():
		# enemy is cautious, so slower movement
		var pos_diff: float = _move_to(bullet_origin_pos, PATROL_SPEED, true)
		if pos_diff == 0.0:
			_change_state(State.RETURN)
			return

		if is_detecting and in_los:
			_change_state(State.ATTACK)
			is_aggroing = true


func _state_return() -> void:
	if state_timer.is_stopped():
		# rotate weapon
		desired_weapon_rotation = deg_to_rad(
			PATROL_WEAPON_TILT if direction > 0 else 180.0 - PATROL_WEAPON_TILT
		)

		# move toward patrol position
		var pos_diff: float = _move_to(patrol_pos, PATROL_SPEED)
		if pos_diff == 0.0:
			_change_state(State.PATROL)

			# fade status icon
			status_icon.fade_timer.start()
			status_icon.can_fade = true


func _state_chase() -> void:
	if state_timer.time_left != 0.0:
		return

	var pos_diff: float = _move_to(known_target_pos, RUN_SPEED, true)

	if is_detecting and in_los:
		_change_state(State.ATTACK)
		is_aggroing = true

	if pos_diff == 0 and (not is_detecting or not in_los):
		_change_state(State.RETURN)
		# TODO: implement search state


func _state_search() -> void:
	pass


func _state_attack(delta: float) -> void:
	# chase target if outside detection range
	if not is_detecting:
		_change_state(State.CHASE)
		return

	var side: float = signf(target.global_position.x - global_position.x)
	if not in_los and side != direction:
		speed = 0.0
		anim.speed_scale = 1.0
		anim.play("idle")

		turn_time += delta
		if turn_time >= TURN_DELAY:
			turn_time = 0.0
			direction *= -1
			_point_toward(direction)
			known_target_pos = target.get_node("LOSTarget").global_position
		return

	turn_time = 0.0

	# rotate weapon towards target
	desired_weapon_rotation = (known_target_pos - global_position).angle()

	# after attack delay has passed
	if state_timer.is_stopped():
		# if target in aggro area and has line of sight, don't move
		# if not, move until target is in aggro area and in line of sight.
		var target_pos_diff: Vector2 = abs(global_position - known_target_pos)
		if in_los and target_pos_diff.x < ATTACK_MAX_POS_DIFF:
			# make sure weapon also has line of sight, otherwise enemy just shoots at ground
			# if weapon doesn't have line of sight, move towards known target pos
			weapon_los_ray.force_raycast_update()

			var ray_target: Object = weapon_los_ray.get_collider()
			if ray_target and ray_target.is_in_group("player"):
				speed = 0.0

				anim.speed_scale = 1.0
				anim.play("idle")
			else:
				_move_to(known_target_pos, BASE_SPEED)
		else:
			var pos_diff: float = _move_to(known_target_pos, BASE_SPEED)

			if pos_diff == 0.0 and not in_los:
				_change_state(State.RETURN, true)

		# fire weapon
		if weapon_shoot_timer.is_stopped():
			weapon_los_ray.force_raycast_update()
			var hit: Object = weapon_los_ray.get_collider()
			# also run the code when ammo == 0 so enemy can reload
			if in_los and hit and hit.is_in_group("player") or weapon_ammo == 0:
				_shoot()
				weapon_shoot_timer.start(weapon_fire_rate)


func _state_retreat() -> void:
	var threat: Node2D = _get_nearest_threat()
	if threat == null:
		speed = 0.0
		anim.speed_scale = 1.0
		anim.play("idle")

		if known_target_pos == Vector2.ZERO:
			_change_state(State.RETURN)
		else:
			_change_state(State.CHASE, true)
		return

	var move_direction: int = sign(global_position.x - threat.global_position.x)
	if move_direction == 0:
		move_direction = -direction
	_point_toward(move_direction)
	high_wall_ray.force_raycast_update()
	ledge_ray.force_raycast_update()

	if high_wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding()):
		# hold position, can't move away
		direction = -move_direction
		_point_toward(direction)
		desired_weapon_rotation = 0.0 if direction > 0 else PI

		speed = 0.0
		anim.speed_scale = 1.0
		anim.play("idle")

		# shoot at player if possible
		var target_offset: float = known_target_pos.x - global_position.x

		var can_shoot: bool = (
			is_detecting and in_los and signf(target_offset) == direction
			and absf(target_offset) < ATTACK_MAX_POS_DIFF
		)

		if not can_shoot:
			desired_weapon_rotation = 0.0 if direction > 0 else PI
			return

		desired_weapon_rotation = (known_target_pos - global_position).angle()

		weapon_los_ray.force_raycast_update()
		var ray_target: Object = weapon_los_ray.get_collider()
		if ray_target and ray_target.is_in_group("player") and weapon_shoot_timer.is_stopped():
			_shoot()
			weapon_shoot_timer.start(weapon_fire_rate)

		return

	var move_amount := Vector2.ONE * 10.0 * move_direction
	_move_to(global_position + move_amount, RUN_SPEED)


func _state_dead(delta: float) -> void:
	# if enemy is moving, quickly but smoothly stop
	velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)

	# once enemy has stopped, destroy node
	if velocity.x == 0.0 and is_on_floor():
		if not died:
			died = true
			anim.play("death")

			# hide weapon and drop a weapon item instead
			weapon.visible = false

			# set correct data
			ammo_data.count = weapon_ammo
			if weapon_ammo != 0:
				mag_data.container_items.append(ammo_data)
			weapon_data.container_items.append(mag_data)
			weapon_data.type_data.mag_attached = true

			im.drop_item(weapon_data, false, weapon.global_position)
		elif not anim.is_playing():
			var tween := create_tween()
			tween.tween_property(self, "modulate", Color("ffffff00"), 0.5)
			tween.finished.connect(queue_free)
			set_physics_process(false)


func _shoot() -> void:
	if weapon_ammo > 0 and weapon_reload_timer.is_stopped() and weapon_data.durability > 0.0:
		AudioManager.play(
			"weapon_" + weapon_data.id + "_fire",
			weapon_muzzle.global_position,
			0.0,
			0.1,
			&"Weapon",
		)
		status_label.hide_status_label()

		# spawn bullet
		var bullet_instance: CharacterBody2D = bullet_scene.instantiate()
		bullet_instance.type = bullet_instance.Types.ENEMY

		var spread_angle: float = deg_to_rad(rng.randf_range(-weapon_spread, weapon_spread))

		bullet_instance.global_position = weapon_muzzle.global_position
		bullet_instance.rotation = weapon.global_rotation + spread_angle
		bullet_instance.scale = Vector2(BULLET_SCALE, BULLET_SCALE)

		bullet_instance.effective_range = weapon_effective_range
		bullet_instance.max_range = weapon_max_range

		bullet_instance.caliber = weapon_data.type_data.caliber

		bullet_instance.add_collision_exception_with(self)

		get_tree().root.add_child(bullet_instance)

		# eject casing
		var casing_instance: RigidBody2D = casing_scene.instantiate()
		casing_instance.caliber = weapon_data.type_data.caliber
		get_tree().root.add_child(casing_instance)

		casing_instance.global_position = weapon_ejection.global_position

		casing_instance.add_collision_exception_with(self)
		casing_instance.eject(weapon.global_rotation)

		kick_offset = min(kick_offset + weapon_kick, weapon_kick * 2.0)

		weapon_ammo -= 1

		# smoke
		heat = min(heat + weapon_heat_per_shot, MAX_HEAT)
		if om.get_option("particles"):
			smoke.global_position = weapon_muzzle.global_position

		# muzzle flash
		muzzle_flash.fire(weapon_muzzle.global_position, weapon.global_rotation)

		# muzzle sparks
		if om.get_option("particles"):
			var spark_instance: CPUParticles2D = SPARK_PARTICLES.instantiate()
			spark_instance.position = muzzle_flash.position
			weapon.add_child(spark_instance)

		# deplete durability
		weapon_data.durability -= weapon_data.durability_rate
	elif weapon_ammo == 0 and weapon_reload_timer.is_stopped():
		weapon_reload_timer.start(weapon_reload_time)

		status_label.show_status_label("RELOADING")

		_unload_mag_anim()
		get_tree().create_timer(weapon_reload_time - MAG_FADE_DURATION).timeout.connect(
			_load_mag_anim
		)


func _move_to(pos: Vector2, move_speed: float, raise_weapon := false) -> float:
	var pos_diff: float = global_position.x - pos.x

	if abs(pos_diff) < 1.0:
		speed = 0.0
		anim.play("idle")
		return 0.0

	# moving horizontally
	_set_run_anim(move_speed)
	direction = 1 if pos_diff < 0 else -1
	speed = move_speed

	_point_toward(direction)

	# jump if necessary
	if wall_ray.is_colliding() and not high_wall_ray.is_colliding() and is_on_floor():
		AudioManager.play("character_jump", global_position)
		velocity.y = JUMP_VELOCITY

	# tilt weapon if needed
	if raise_weapon:
		desired_weapon_rotation = 0.0 if direction > 0 else PI

	return pos_diff


func _point_toward(point_direction: int) -> void:
	anim.flip_h = false
	wall_ray.target_position = abs(wall_ray.target_position)
	high_wall_ray.target_position = abs(high_wall_ray.target_position)
	ledge_ray.position.x = abs(ledge_ray.position.x)
	status_container.position.x = STATUS_CONTAINER_CENTER_X + 1.0

	if point_direction < 0:
		anim.flip_h = not anim.flip_h
		wall_ray.target_position *= -1
		high_wall_ray.target_position *= -1
		ledge_ray.position.x *= -1
		status_container.position.x = STATUS_CONTAINER_CENTER_X - 1.0


func _get_nearest_threat() -> Node2D:
	threats = threats.filter(
		func(node: Node2D) -> bool:
			return is_instance_valid(node),
	)

	var nearest: Node2D = null
	for threat in threats:
		if threat.global_position.y > global_position.y + GRENADE_Y_TOLERANCE:
			continue

		if (
			nearest == null
			or global_position.distance_to(threat.global_position)
			< global_position.distance_to(nearest.global_position)
		):
			nearest = threat
	return nearest


func _walk_particles() -> void:
	if not om.get_option("particles"):
		return

	# using speed variable might cause racing problems maybe
	# just get speed from velocity instead
	var move_speed: float = abs(velocity.x)
	if not is_on_floor() or move_speed <= PARTICLE_MIN_VEL:
		walk_particles.emitting = false
		return

	# retrieve color from custom data layer in ground tiles
	var local_pos: Vector2 = tilemap_ground.to_local(global_position)
	var tile_pos: Vector2i = tilemap_ground.local_to_map(local_pos)
	tile_pos.y += 1 # offset by 1 to get tile data BELOW the player

	var tile_data: TileData = tilemap_ground.get_cell_tile_data(tile_pos)
	var ground_color: Color
	if tile_data:
		ground_color = tile_data.get_custom_data("particle_color")
		var gradient: Gradient = walk_particles.process_material.color_ramp.gradient

		gradient.set_color(0, ground_color)
		gradient.set_color(1, ground_color)
		gradient.set_color(
			2,
			Color(ground_color.r * 0.7, ground_color.g * 0.7, ground_color.b * 0.7, 0.0),
		)

	var percent: float = move_speed / PARTICLE_MAX_VEL
	var target_amount: float
	if percent <= 0.4:
		target_amount = PARTICLE_AMOUNT_SLOW
	elif percent <= 0.8:
		target_amount = PARTICLE_AMOUNT_NORMAL
	else:
		target_amount = 1.0

	if walk_particles.amount_ratio != target_amount:
		walk_particles.amount_ratio = target_amount

	walk_particles.emitting = true
	walk_particles.process_material.direction = Vector3(-sign(velocity.x), -0.4, 0.0)


# maybe theres a more efficient way of doing this
# instead of copy pasting code from weapon.gd?
func _load_mag_anim() -> void:
	if state == State.DEAD:
		return
	weapon_ammo = weapon_max_ammo

	AudioManager.play("weapon_" + weapon_data.id + "_load", global_position)

	var mag: Sprite2D = weapon_sprite.get_node("./Magazine")
	mag.visible = true

	var orig_pos: float = -mag_orig_pos.y - MAG_MOVE_AMOUNT if flipped else mag_orig_pos.y + MAG_MOVE_AMOUNT
	var target_pos: float = -mag_orig_pos.y if flipped else mag_orig_pos.y
	mag.position.y = orig_pos
	mag.modulate.a = 0.0

	if mag_anim_tween:
		mag_anim_tween.kill()
	mag_anim_tween = create_tween()
	mag_anim_tween.set_parallel(true)

	mag_anim_tween.tween_property(mag, "position:y", target_pos, MAG_FADE_DURATION) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	mag_anim_tween.tween_property(mag, "modulate:a", 1.0, MAG_FADE_DURATION) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	mag_anim_tween.finished.connect(
		func() -> void:
			mag.visible = false
			weapon_sprite.set_loaded(true),
		CONNECT_ONE_SHOT,
	)


func _unload_mag_anim() -> void:
	AudioManager.play("weapon_" + weapon_data.id + "_unload", global_position)

	var mag: Sprite2D = weapon_sprite.get_node("./Magazine")
	weapon_sprite.set_loaded(false)
	mag.visible = true
	mag.modulate.a = 1.0

	if mag_anim_tween:
		mag_anim_tween.kill()
	mag_anim_tween = create_tween()
	mag_anim_tween.set_parallel(true)

	var target_pos: float = -mag_orig_pos.y - MAG_MOVE_AMOUNT if flipped else mag_orig_pos.y + MAG_MOVE_AMOUNT

	mag_anim_tween \
			.tween_property(mag, "position:y", target_pos, MAG_FADE_DURATION) \
			.set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_IN)
	mag_anim_tween.tween_property(mag, "modulate:a", 0.0, MAG_FADE_DURATION) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		is_detecting = true
		target = body


func _on_detection_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		is_detecting = false
		target = null

		is_aggroing = false

		# stop retreating if player leaves detection area
		# state change handled in retreat state logic
		threats.erase(body)


func _on_aggro_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		is_aggroing = true
		in_aggro_area = true


func _on_aggro_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		in_aggro_area = false


func _on_close_range_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_change_state(State.ATTACK) # there's probably a more efficient way to do this


# for hearing projectiles
func _on_bullet_hearing_area_body_entered(body: Node2D) -> void:
	# make sure projectile is above or same level as enemy, enemy cant hear anything below it
	# I STILL DONT UNDERSTAND WHY NEGATIVE Y IS UP IN GODOT AAAAAAAAHHHHHHHH
	if body.is_in_group("projectile") and body.global_position.y <= global_position.y:
		if state != State.ATTACK and state != State.CHASE:
			if body.type == body.Types.FRIENDLY:
				bullet_origin_pos = body.global_position
				_change_state(State.ALERT)


func _on_grenade_detection_area_body_entered(body: Node2D) -> void:
	if body is Grenade:
		threats.append(body)


func _on_grenade_detection_area_body_exited(body: Node2D) -> void:
	# enemy shouldn't retreat super far away, just far away enough that the grenade wouldn't deal damage
	threats.erase(body)
