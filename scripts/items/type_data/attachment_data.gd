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
