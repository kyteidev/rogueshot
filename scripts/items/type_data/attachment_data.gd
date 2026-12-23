class_name AttachmentData
extends ItemTypeData

enum AttachmentType {
	OPTIC,
	MUZZLE,
	STOCK,
	TACTICAL,
}

@export var overlay_texture: Texture2D
@export var type: AttachmentType
@export var type_data: AttachmentTypeData
## relative to the texture's top left position
@export var origin_point: Vector2
@export var compatible: Array[WeaponData.Weapon]
## if attached to weapon
@export var attached := false
## weapon this attachment is attached to
@export var attached_to: ItemData

# attachment stat multipliers
@export_group("Multipliers")
@export var damage_multiplier := 1.0
@export var range_multiplier := 1.0
@export var hipfire_spread_multiplier := 1.0
@export var ads_spread_multiplier := 1.0
@export var spread_recovery_multiplier := 1.0
@export var kick_multiplier := 1.0
@export var h_recoil_multiplier := 1.0
@export var v_recoil_multiplier := 1.0
@export var ads_time_multiplier := 1.0
@export var sound_multiplier := 1.0
@export var muzzle_flash_multiplier := 1.0
@export var smoke_multiplier := 1.0
