extends Sprite2D

@export var player_weapon := true
@export var base_texture: Texture2D
@export var loaded_texture: Texture2D

var data: ItemData

var showing_loaded := false
var orig_offset := Vector2.ZERO
var muzzle_orig_pos := Vector2.ZERO

var im := ItemManager

@onready var muzzle: Marker2D = $Muzzle
@onready var magazine: Sprite2D = $Magazine


func _ready() -> void:
	orig_offset = offset
	muzzle_orig_pos = muzzle.position

	magazine.visible = false

	if player_weapon:
		im.attachment_loaded.connect(_refresh_texture.unbind(1))
		im.attachment_unloaded.connect(_refresh_texture.unbind(1))


func set_loaded(loaded: bool) -> void:
	showing_loaded = loaded
	_refresh_texture()


func _refresh_texture() -> void:
	if player_weapon and im.weapon_index == -1:
		return

	var weapon: ItemData = im.equipped_weapons[im.weapon_index] if player_weapon else data
	var new_texture: Texture2D = WeaponComposer.get_texture(weapon, showing_loaded)
	texture = new_texture

	var shift: Vector2 = texture.get_meta("origin", Vector2.ZERO)
	shift -= (texture.get_size() - base_texture.get_size()) / 2.0
	offset = orig_offset - shift

	# move muzzle marker2d to end of barrel if suppressor equipped
	muzzle.position.x = muzzle_orig_pos.x + _get_muzzle_shift(weapon)


# calculates shift from attachment texture width
func _get_muzzle_shift(weapon: ItemData) -> float:
	var weapon_data: WeaponData = weapon.type_data
	var shift := 0.0

	for attachment: ItemData in weapon_data.attachments.values():
		var attachment_data: AttachmentData = attachment.type_data
		if attachment_data.type != AttachmentData.AttachmentType.MUZZLE:
			continue

		var tip_distance: float = attachment_data.overlay_texture.get_width() - attachment_data \
				.origin_point \
				.x
		shift = max(shift, tip_distance)

	return shift
