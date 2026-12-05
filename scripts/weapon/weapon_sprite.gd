extends Sprite2D

@export var base_texture: Texture2D
@export var loaded_texture: Texture2D

var showing_loaded := false
var orig_offset := Vector2.ZERO
var muzzle_orig_pos := Vector2.ZERO

var im := ItemManager

@onready var muzzle: Marker2D = $Muzzle


func _ready() -> void:
	orig_offset = offset
	muzzle_orig_pos = muzzle.position
	im.attachment_loaded.connect(_refresh_texture)
	im.attachment_unloaded.connect(_refresh_texture)


func set_loaded(loaded: bool) -> void:
	showing_loaded = loaded
	_refresh_texture()


func _refresh_texture() -> void:
	if im.weapon_index == -1:
		return

	var weapon: ItemData = im.equipped_weapons[im.weapon_index]
	var new_texture: Texture2D = WeaponComposer.get_texture(weapon, showing_loaded)
	texture = new_texture

	var shift: Vector2 = texture.get_meta("origin", Vector2.ZERO)
	shift -= (texture.get_size() - base_texture.get_size()) / 2.0
	offset = orig_offset - shift

	# move muzzle marker2d to end of barrel if suppressor equipped
	muzzle.position.x = muzzle_orig_pos.x + _get_muzzle_shift(weapon, base_texture)


# calculates shift from attachment texture width
func _get_muzzle_shift(weapon: ItemData, base: Texture2D) -> float:
	var weapon_data: WeaponData = weapon.type_data
	var shift := 0.0

	for attachment: ItemData in weapon_data.attachments.values():
		var data: AttachmentData = attachment.type_data
		if data.type != AttachmentData.AttachmentType.MUZZLE:
			continue

		var right_edge: float = data.attach_point[weapon_data.weapon].x + data \
				.overlay_texture \
				.get_width()
		shift = max(shift, right_edge - base.get_width())

	return shift
