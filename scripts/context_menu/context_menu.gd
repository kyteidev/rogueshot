extends Control

var menu_size := Vector2.ZERO

var im := ItemManager
var sm := StateManager

var button_count: int = 0

@onready var button_scene: PackedScene = preload(
	"res://scenes/context_menu/context_menu_button.tscn"
)

@onready var tooltip: PanelContainer = get_node("../Tooltip")


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		# toggle visibility if RMB pressed
		if event.button_index == 2:
			if not im.hovered_item or im.context_menu_item.overlay.visible:
				return

			global_position = get_global_mouse_position()
			visible = not visible
			im.context_menu_open = visible

			if visible:
				var item_type: ItemData.ItemType = im.context_menu_item.data.type
				var item_capabilities: Variant = ItemData.CAPABILITIES.get(item_type)
				if not item_capabilities:
					item_capabilities = ItemData.CAPABILITIES.get(ItemData.ItemType.DEFAULT)
				_load_buttons(item_capabilities)

				tooltip.hide_tooltip()
			else:
				_unload_buttons()
		# hide if LMB pressed
		elif visible and event.button_index == 1:
			# check if mouse is not hovering over context menu
			# mouse entered signal doesnt work???
			var mouse_pos: Vector2 = get_global_mouse_position()
			if not (
				(mouse_pos.x >= global_position.x) and (mouse_pos.y >= global_position.y)
				and (mouse_pos.x <= global_position.x + menu_size.x)
				and (mouse_pos.y <= global_position.y + menu_size.y)
			):
				visible = false
				im.context_menu_open = false
				_unload_buttons()


func _load_buttons(capabilities: int) -> void:
	# load buttons for each menu type
	button_count = 0
	var button_size: Vector2

	for action_name: String in ItemData.Capability:
		var action: ItemData.Capability = ItemData.Capability[action_name]
		if (capabilities & action) == 0:
			continue

		var button: Button = button_scene.instantiate()
		var button_text: String = action_name.capitalize()
		button.id = action_name.to_lower()

		# matching button text here doesn't matter; button names can't have duplicates here
		match button_text:
			"Equip":
				if im.context_menu_item.data in im.equipped_items.values():
					button_text = "Unequip"
			"Split":
				if im.context_menu_item.data.count == 1:
					button.disabled = true
			"Unload":
				if im.context_menu_item.data.container_items.size() == 0:
					button.disabled = true

		button.text = button_text

		add_child(button)
		button.pressed.connect(
			func() -> void:
				_button_functions(button.id),
		)

		button_count += 1
		button_size = button.size

	# additional buttons
	if sm.weapon_info_shown and im.context_menu_item.data.type == ItemData.ItemType.ATTACHMENT:
		if im.context_menu_item.data in im.info_panel_shown_weapon.type_data.attachments.values():
			_add_button(&"unequip_attachment", "Unequip")

	# calculate size of context menu
	menu_size.x = button_size.x
	menu_size.y = button_size.y * button_count


func _unload_buttons() -> void:
	var buttons: Array[Node] = get_children()
	for button in buttons:
		button.queue_free()

	if im.hovered_item == null:
		im.context_menu_item = null
	im.context_menu_open = false


func _add_button(id: StringName, text: String) -> void:
	var button: Button = button_scene.instantiate()
	button.text = text
	button.id = id

	add_child(button)
	button.pressed.connect(
		func() -> void:
			_button_functions(button.id),
	)

	button_count += 1


func _button_functions(button_id: StringName) -> void:
	if not im.context_menu_item:
		return

	match button_id:
		# idk why i have a separate context_menu_item :sob:
		# this works so im not gonna touch this
		# hovered_item is InventoryItem and context_menu_item is ItemData
		&"equip":
			im.context_menu_item.equip_item()
		&"unequip":
			im.context_menu_item.unequip_item()
		&"unload":
			im.context_menu_item.unload_items()
		&"split":
			im.context_menu_item.split_stack()
		&"modify":
			var inventory: CanvasLayer = get_tree().get_first_node_in_group("unique_inventory")
			var weapon_info: Control = inventory.get_node("./InventoryContainer/WeaponInfo")
			weapon_info.show_weapon_info(im.context_menu_item.data)
		&"drop":
			im.drop_item(im.context_menu_item.data)
		&"unequip_attachment":
			im.context_menu_item.unequip_attachment(im.info_panel_shown_weapon)
			im.context_menu_item.unequip_item()

	# hide context menu after action is done
	visible = false
	_unload_buttons()
	im.hovered_item = null
