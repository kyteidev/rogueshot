class_name AttachmentSlot
extends TextureRect

@export var slot_type: AttachmentData.AttachmentType

var mouse_hovered := false
var prev_hovered := false

var im := ItemManager

@onready var highlight: TextureRect = $Hightlight
@onready var weapon_info: Control = get_node("../../")


func _ready() -> void:
	highlight.visible = false


func _process(_delta: float) -> void:
	# check mouse hover
	var mouse_pos: Vector2 = get_global_mouse_position()
	if (
		mouse_pos.x >= global_position.x and mouse_pos.y >= global_position.y
		and mouse_pos.x <= global_position.x + size.x and mouse_pos.y <= global_position.y + size.y
	):
		mouse_hovered = true
	else:
		mouse_hovered = false

	_update_hover_visuals()


func _update_hover_visuals() -> void:
	if (
		mouse_hovered and im.dragging_item
		and im.dragged_item.data.type == ItemData.ItemType.ATTACHMENT
		and slot_type == im.dragged_item.data.type_data.type
		and im.info_panel_shown_weapon.type_data.weapon in im.dragged_item.data.type_data.compatible
	):
		if not prev_hovered:
			prev_hovered = true

			# keep this here for logic for replacing already present attachment with dragged one
			im.hovered_attachment_slot = slot_type

			# check if slot is already occupied
			if (
				slot_type in weapon_info.shown_weapon.type_data.attachments.keys()
				and not im.dragged_item.data.type_data.attached
			):
				highlight.visible = false
				return

			highlight.visible = true
	else:
		if prev_hovered:
			prev_hovered = false

			highlight.visible = false
			im.hovered_attachment_slot = -1
