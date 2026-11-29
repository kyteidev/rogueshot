extends Control

const ATTACHMENT_SLOT_SCENE = preload("res://scenes/inventory/attachment_slot.tscn")

var sm := StateManager

@onready var weapon_texture: TextureRect = %WeaponTexture
@onready var weapon_name_label: Label = %WeaponNameLabel

@onready var equipment_layout: TextureRect = %EquipmentLayout
@onready var equipment_container: Control = %EquipmentContainer
@onready var attachment_container: Control = %AttachmentContainer


func _ready() -> void:
	visible = false
	equipment_layout.visible = true
	equipment_container.visible = true

	# remove debug slots
	for slot in attachment_container.get_children():
		slot.queue_free()


func show_weapon_info(weapon: ItemData) -> void:
	# generate slots
	var attachment_anchors: Dictionary[AttachmentData.AttachmentType, Vector2] = weapon \
			.type_data \
			.attachment_anchors
	for slot: AttachmentData.AttachmentType in attachment_anchors.keys():
		var attachment_slot: AttachmentSlot = ATTACHMENT_SLOT_SCENE.instantiate()
		attachment_slot.slot_type = slot
		attachment_slot.global_position = attachment_anchors[slot]
		attachment_container.add_child(attachment_slot)

	sm.weapon_info_shown = true

	visible = true
	equipment_layout.visible = false
	equipment_container.visible = false

	weapon_texture.texture = weapon.icon
	weapon_name_label.text = weapon.name

	sm.weapon_info_panel_toggled.emit(true)


func hide_weapon_info() -> void:
	# remove slots on hide
	for slot in attachment_container.get_children():
		slot.queue_free()

	sm.weapon_info_shown = false

	visible = false
	equipment_layout.visible = true
	equipment_container.visible = true

	sm.weapon_info_panel_toggled.emit(false)


func _on_back_button_pressed() -> void:
	hide_weapon_info()
