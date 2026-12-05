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
@export var compatible: Array[WeaponData.Weapon]
@export var attach_point: Dictionary[WeaponData.Weapon, Vector2i]
