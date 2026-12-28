class_name GrenadeData
extends ItemTypeData

enum Type {
	NONE,
	FRAG,
	SMOKE,
	FLASHBANG,
}

@export var icon: Texture2D
@export var grenade_scene: PackedScene
@export var type: Type
@export var damage: float
@export var fuse_time: float
@export var blast_radius: float
@export var throw_speed: float
@export var camera_shake: float
@export var duration: float
