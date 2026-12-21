extends Control

const ATTACHMENT_SLOT_SCENE = preload("res://scenes/ui/inventory/attachment_slot.tscn")

var sm := StateManager
var im := ItemManager

var shown_weapon: ItemData:
	set(value):
		shown_weapon = value
		im.info_panel_shown_weapon = value

@onready var weapon_texture: TextureRect = %WeaponTexture
@onready var weapon_name_label: Label = %WeaponNameLabel

@onready var equipment_layout: TextureRect = %EquipmentLayout
@onready var equipment_container: Control = %EquipmentContainer
@onready var attachment_container: Control = %AttachmentContainer
@onready var equipment_label: Label = %EquipmentLabel

@onready var container_view: VBoxContainer = %ContainerView


func _ready() -> void:
	visible = false
	equipment_layout.visible = true
	equipment_container.visible = true
	equipment_label.visible = true

	# remove debug slots
	for slot in attachment_container.get_children():
		slot.queue_free()


func show_weapon_info(weapon: ItemData) -> void:
	# clear possible existing slots from another weapon
	hide_weapon_info()
	print(weapon.id)
	# generate slots
	var attachment_anchors: Dictionary[AttachmentData.AttachmentType, Vector2] = weapon \
			.type_data \
			.attachment_anchors
	for slot: AttachmentData.AttachmentType in attachment_anchors.keys():
		var attachment_slot: AttachmentSlot = ATTACHMENT_SLOT_SCENE.instantiate()
		attachment_slot.slot_type = slot
		attachment_slot.global_position = attachment_anchors[slot]
		print(attachment_anchors[slot])
		attachment_container.add_child(attachment_slot)

		# takes into account 1px border (1.5px in godot after scaling)
		var bounds := {
			"pos": attachment_slot.global_position + Vector2(1.5, 1.5),
			"size": attachment_slot.size - Vector2.ONE * 3.0,
		}
		im.attachment_slot_bounds[slot] = bounds

	sm.weapon_info_shown = true

	visible = true
	equipment_layout.visible = false
	equipment_container.visible = false
	equipment_label.visible = false
	container_view.visible = false

	weapon_texture.texture = weapon.icon
	weapon_name_label.text = weapon.name

	shown_weapon = weapon

	sm.weapon_info_panel_toggled.emit(true)


func hide_weapon_info() -> void:
	# remove slots on hide
	for slot in attachment_container.get_children():
		slot.queue_free()

	sm.weapon_info_shown = false

	visible = false
	if sm.showing_container:
		container_view.visible = true
	else:
		equipment_layout.visible = true
		equipment_container.visible = true
		equipment_label.visible = true

	sm.weapon_info_panel_toggled.emit(false)

	shown_weapon = null
	im.attachment_slot_bounds = { }


func _on_back_button_pressed() -> void:
	hide_weapon_info()
