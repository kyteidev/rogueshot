extends CanvasLayer

const HEALTH_BAR_DELAY = 0.5

const EQUIPPED_WEAPON_COLOR = Color("759cea")
const BASE_WEAPON_COLOR = Color("fdf1ff")
const WEAPON_SCALE = 2.0

const FADE_DURATION = 0.1

const DAMAGE_VIGNETTE_CURVE = 4.0

@export var player: CharacterBody2D
@export var enemy: CharacterBody2D

var sm := StateManager
var im := ItemManager
var om := OptionsManager

var displayed_health_loss := 100.0

var action_hint_visible := false

var health_tween: Tween

var slots: Array[TextureRect]

@onready var ammo_mag_container: HBoxContainer = $AmmoMagContainer
@onready var ammo_label: Label = $AmmoMagContainer/AmmoContainer/AmmoLabel
@onready var mag_label: Label = $AmmoMagContainer/MagContainer/MagLabel

@onready var health_bar_container: CanvasGroup = $HealthBarContainer
@onready var health_bar_bounds: ColorRect = $HealthBarContainer/Bounds
@onready var health_bar: TextureProgressBar = $HealthBarContainer/HealthBar
@onready var health_loss_bar: TextureProgressBar = $HealthBarContainer/HealthLossBar
@onready var health_bar_text: Label = $HealthBarContainer/HealthBar/HealthBarText
@onready var health_timer: Timer = $HealthBarContainer/HealthBarOutline/HealthBarTimer

@onready var equipped_weapons_container: MarginContainer = %EquippedWeaponsContainer
@onready var primary_weapon: TextureRect = %Primary
@onready var secondary_weapon: TextureRect = %Secondary
@onready var melee_weapon: TextureRect = %Melee
@onready var grenade_1: TextureRect = %Grenade1
@onready var grenade_2: TextureRect = %Grenade2

@onready var primary_weapon_keybind: Label = %PrimaryKeybindLabel
@onready var secondary_weapon_keybind: Label = %SecondaryKeybindLabel
@onready var melee_keybind: Label = %MeleeKeybindLabel
@onready var grenade_1_keybind: Label = %Grenade1KeybindLabel
@onready var grenade_2_keybind: Label = %Grenade2KeybindLabel

@onready var action_hint_label: Label = $ActionHint

@onready var player_weapon: Node2D = player.get_node("./Weapon")

@onready var damage_vignette: ColorRect = %DamageVignette

# DEBUG
@onready var debug_enemy_state_label: Label = $DebugEnemyStateLabel


func _ready() -> void:
	slots = [primary_weapon, secondary_weapon, melee_weapon, grenade_1, grenade_2]
	visible = true

	equipped_weapons_container.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	equipped_weapons_container.offset_left = equipped_weapons_container.offset_right

	for slot: TextureRect in slots:
		slot.material = slot.material.duplicate()

	# connect signals for cursor enter and exit
	ammo_mag_container.mouse_entered.connect(
		func() -> void:
			_fade_out(ammo_mag_container),
	)
	ammo_mag_container.mouse_exited.connect(
		func() -> void:
			_fade_in(ammo_mag_container),
	)

	health_bar_bounds.mouse_entered.connect(
		func() -> void:
			_fade_out(health_bar_container, true),
	)
	health_bar_bounds.mouse_exited.connect(
		func() -> void:
			_fade_in(health_bar_container, true),
	)

	equipped_weapons_container.mouse_entered.connect(
		func() -> void:
			_fade_out(equipped_weapons_container),
	)
	equipped_weapons_container.mouse_exited.connect(
		func() -> void:
			_fade_in(equipped_weapons_container),
	)

	# signals for equipped weapon display
	im.weapon_equipped.connect(_update_weapon_textures)
	im.attachment_loaded.connect(_signal_update_textures)
	im.attachment_unloaded.connect(_signal_update_textures)
	im.mag_loaded.connect(_signal_update_textures)
	im.mag_unloaded.connect(_signal_update_textures)


func _process(delta: float) -> void:
	_update_ammo_mag_display()
	_update_health_bar(delta)
	_update_equipped_weapons_display()

	# hide action hint label if in inventory
	action_hint_label.visible = (
		action_hint_visible
		if not get_tree() \
				.get_first_node_in_group("unique_inventory") \
				.visible
		else false
	)

	# update damage vignette
	var vignette_target_opacity: float = (1.0 - sm.health / sm.max_health) ** DAMAGE_VIGNETTE_CURVE
	vignette_target_opacity *= 0.5 # scale to 0.5 opacity
	damage_vignette.set_instance_shader_parameter("vignette_opacity", vignette_target_opacity)

	# DEBUG SECTION
	if enemy:
		debug_enemy_state_label.text = "ENEMY: %s" % enemy.State.keys()[enemy.state]


func update_hint_label(shown: bool, keybind_name: String = "", hint_text: String = "") -> void:
	action_hint_visible = shown
	if not shown:
		return

	var keybind: String = om.get_option(keybind_name)
	action_hint_label.text = "[%s] %s" % [keybind, hint_text]


func _update_ammo_mag_display() -> void:
	# update ammo info
	var ammo_text := "%s/%s"
	ammo_label.text = ammo_text % [sm.ammo, sm.max_ammo]

	# update mag info
	mag_label.text = str(sm.mags)

	# hide ammo and mag label if no weapons equipped
	ammo_mag_container.visible = (
		(im.equipped_weapons[0] != null or im.equipped_weapons[1] != null) and im.weapon_index != -1
	)


func _update_health_bar(delta: float) -> void:
	# update health info
	health_bar.value = sm.health
	health_bar_text.text = "%.1f/%.1f" % [sm.health, sm.max_health]

	# delay the health loss bar
	if sm.lost_health:
		sm.lost_health = false
		health_timer.start(HEALTH_BAR_DELAY)

	if sm.health >= displayed_health_loss:
		displayed_health_loss = sm.health
	elif health_timer.is_stopped():
		displayed_health_loss = lerpf(displayed_health_loss, sm.health, 1.0 - exp(-10.0 * delta))

		# snap to value if close enough
		if absf(displayed_health_loss - sm.health) < 0.1:
			displayed_health_loss = sm.health

	health_loss_bar.value = displayed_health_loss


func _update_equipped_weapons_display() -> void:
	# update equipped weapon display
	for i in slots.size():
		var item_color: Color = EQUIPPED_WEAPON_COLOR if im.weapon_index == i else BASE_WEAPON_COLOR
		slots[i].material.set("shader_parameter/shade_color", item_color)
		slots[i].visible = im.equipped_weapons[i] != null

	# update keybind
	primary_weapon_keybind.text = om.get_option("weapon_primary")
	secondary_weapon_keybind.text = om.get_option("weapon_secondary")
	melee_keybind.text = om.get_option("weapon_melee")
	grenade_1_keybind.text = om.get_option("weapon_grenade1")
	grenade_2_keybind.text = om.get_option("weapon_grenade2")


func _signal_update_textures(target_weapon: ItemData) -> void:
	if target_weapon in im.equipped_weapons:
		_update_weapon_textures()


func _update_weapon_textures() -> void:
	for i in slots.size():
		var target_weapon: ItemData = im.equipped_weapons[i]
		if target_weapon == null:
			continue

		var weapon_icon: TextureRect = slots[i]
		if i in [0, 1]:
			var mag_attached: bool = target_weapon.type_data.mag_attached
			weapon_icon.texture = WeaponComposer.get_texture(target_weapon, mag_attached, false)
		else:
			weapon_icon.texture = target_weapon.icon
		weapon_icon.custom_minimum_size = weapon_icon.texture.get_size() * WEAPON_SCALE


func _fade_in(node: Variant, self_modulate := false) -> void:
	var tween := create_tween()
	tween.tween_property(
		node,
		"self_modulate" if self_modulate else "modulate",
		Color("ffffff"),
		FADE_DURATION,
	)


func _fade_out(node: Variant, self_modulate := false) -> void:
	var tween := create_tween()
	tween.tween_property(
		node,
		"self_modulate" if self_modulate else "modulate",
		Color("ffffff00"),
		FADE_DURATION,
	)
