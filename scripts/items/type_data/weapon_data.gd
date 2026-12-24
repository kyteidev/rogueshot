class_name WeaponData
extends ItemTypeData

# greatest id: 4
enum Weapon {
	NONE = 0,
	GL18 = 1,
	OZ1 = 3,
	OZ2 = 2,
	OBR276 = 4,
}

@export var weapon: Weapon
@export var caliber: AmmoData.Caliber
@export var weapon_stats: WeaponStats
@export var weapon_scene: PackedScene
@export var loaded_icon: Texture2D
@export var mag_attached := false
@export var round_chambered := false
@export var total_ammo: int:
	set(value):
		total_ammo = value
		# SET AMMO COUNT IN MAG TO BE value - 1 if round_chambered else 0
@export var jammed := false
@export var attachments: Dictionary[AttachmentData.AttachmentType, ItemData]
## position of attachment slot in weapon info panel
@export var attachment_anchors: Dictionary[AttachmentData.AttachmentType, Vector2]
## position of attachment on weapon texture
@export var attachment_mounts: Dictionary[AttachmentData.AttachmentType, Vector2]
